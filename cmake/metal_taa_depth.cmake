# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# The portable resolve consumes reversed depth. Native Metal stores forward
# depth. Convert at the tile load, keeping the portable catalog unchanged.
file(READ "${INPUT}" source)
string(REGEX MATCHALL "currentDeviceDepth[.]read[(]uint2[(][a-zA-Z]+[)], 0[)][.]x" reads "${source}")
list(LENGTH reads count)
if(NOT count EQUAL 1 OR NOT source MATCHES "texture2d<float> currentDeviceDepth ")
    message(FATAL_ERROR "Unexpected Metal temporal depth binding in ${INPUT}")
endif()
string(REPLACE "texture2d<float> currentDeviceDepth " "depth2d<float, access::read> currentDeviceDepth " source "${source}")
string(REGEX REPLACE "spvDescriptorSet0[.]currentDeviceDepth[.]read[(]uint2[(]([a-zA-Z]+)[)], 0[)][.]x"
    "clamp(1.0f - spvDescriptorSet0.currentDeviceDepth.read(uint2(\\1)), 1.0e-6f, 1.0f)" source "${source}")
if(source MATCHES "currentDeviceDepth[.]read[^;]+[.]x")
    message(FATAL_ERROR "Failed to specialize ${INPUT}")
endif()
# Metal accepts only RGBA16Float scenes here. Keep the 10x10 colour
# tile at source precision (800 bytes), expanding each tap before math.
# Depth, moments, reprojection and history calculations remain float.
if(INPUT MATCHES "temporal_resolve_comp_spv[.]msl$")
    function(specialize_resolve old new expected)
        string(REPLACE "${old}" "" removed "${source}")
        string(LENGTH "${source}" before)
        string(LENGTH "${removed}" after)
        string(LENGTH "${old}" width)
        math(EXPR delta "${before} - ${after} - ${expected} * ${width}")
        if(NOT delta EQUAL 0)
            message(FATAL_ERROR "Unexpected Metal resolve layout at ${old}")
        endif()
        string(REPLACE "${old}" "${new}" packed "${source}")
        set(source "${packed}" PARENT_SCOPE)
    endfunction()
    specialize_resolve("spvUnsafeArray<float4, 100>& tileColor" "spvUnsafeArray<half4, 100>& tileColor" 2)
    specialize_resolve("spvUnsafeArray<float4, 100> tileColor;" "spvUnsafeArray<half4, 100> tileColor;" 1)
    specialize_resolve("float3 c = tileColor[index].xyz;" "float3 c = float3(tileColor[index].xyz);" 1)
    specialize_resolve("((threadgroup float*)&tileColor[tileIndex])[3u]" "float(tileColor[tileIndex].w)" 1)
    specialize_resolve("tileColor[i] = spvDescriptorSet0.currentColor.read(uint2(q), 0);"
              "tileColor[i] = half4(spvDescriptorSet0.currentColor.read(uint2(q), 0));" 1)
    # Gather at the texel intersection. The clamp sampler replicates edge
    # texels. Restore row-major order before the original FP32 interpolation.
    specialize_resolve("int2 base = int2(baseFloat);\n    " "" 1)
    specialize_resolve([[int2 hi = int2(pc.extent) - int2(1);
    float d00 = previousLinearDepth.read(uint2(clamp(base, int2(0), hi)), 0).x;
    float d10 = previousLinearDepth.read(uint2(clamp(base + int2(1, 0), int2(0), hi)), 0).x;
    float d01 = previousLinearDepth.read(uint2(clamp(base + int2(0, 1), int2(0), hi)), 0).x;
    float d11 = previousLinearDepth.read(uint2(clamp(base + int2(1), int2(0), hi)), 0).x;]]
    [[float2 uv = (baseFloat + 1.0f) / float2(pc.extent);
    float4 depths = previousLinearDepth.gather(nearestSampler, uv);
    float d00 = depths.w, d10 = depths.z, d01 = depths.x, d11 = depths.y;]] 1)
    # Metal uses the shared quality preset. Only the upper flash-mask
    # bytes change per frame. Import the preset rather than copying values.
    file(STRINGS "${CMAKE_CURRENT_LIST_DIR}/../src/engine/render/ral/core/ral_taa_resolve.h"
        preset REGEX "^#define WIRED_TAA_(QUALITY_FLAGS|HISTORY_WEIGHT) ")
    list(LENGTH preset count)
    if(NOT count EQUAL 2)
        message(FATAL_ERROR "Missing Metal resolve defaults")
    endif()
    list(JOIN preset "\n" definitions)
    string(PREPEND source "${definitions}\n")
    specialize_resolve("pc.qualityFlags & " "WIRED_TAA_QUALITY_FLAGS & " 4)
    specialize_resolve("pc.historyWeight" "WIRED_TAA_HISTORY_WEIGHT" 1)
    # The clamped best pixel is safe to read even with invalid motion.
    # Issue both reads together. When best == px, both paths yield the
    # same center velocity. Invalid or non-finite neighbors still fall back.
    specialize_resolve([[    if (((WIRED_TAA_QUALITY_FLAGS & 2u) == 0u) || all(best == px))
    {
        return centerVelocity;
    }
    float v = motionValidity.read(uint2(best), 0).x;
    if (!(v > 0.0))
    {
        return centerVelocity;
    }
    float2 dv = motionVelocity.read(uint2(best), 0).xy;
    float2 param_1 = dv;
    return select(centerVelocity, dv, bool2(finite2(param_1)));]]
    [[    if ((WIRED_TAA_QUALITY_FLAGS & 2u) == 0u) return centerVelocity;
    float v = motionValidity.read(uint2(best), 0).x;
    float2 dv = motionVelocity.read(uint2(best), 0).xy;
    return select(centerVelocity, dv, bool2((v > 0.0f) & finite2(dv)));]] 1)
    # Read RGBA16Float at storage precision. Arithmetic and history stay FP32.
    specialize_resolve("texture2d<float> currentColor" "texture2d<half> currentColor" 5)
    specialize_resolve("return currentColor.read(uint2(bounded), 0);"
              "return float4(currentColor.read(uint2(bounded), 0));" 1)
endif()
file(WRITE "${OUTPUT}" "${source}")
