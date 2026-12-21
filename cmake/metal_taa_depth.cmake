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
    function(pack_tile old new expected)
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
    pack_tile("spvUnsafeArray<float4, 100>& tileColor" "spvUnsafeArray<half4, 100>& tileColor" 2)
    pack_tile("spvUnsafeArray<float4, 100> tileColor;" "spvUnsafeArray<half4, 100> tileColor;" 1)
    pack_tile("float3 c = tileColor[index].xyz;" "float3 c = float3(tileColor[index].xyz);" 1)
    pack_tile("((threadgroup float*)&tileColor[tileIndex])[3u]" "float(tileColor[tileIndex].w)" 1)
    pack_tile("tileColor[i] = spvDescriptorSet0.currentColor.read(uint2(q), 0);"
              "tileColor[i] = half4(spvDescriptorSet0.currentColor.read(uint2(q), 0));" 1)
endif()
file(WRITE "${OUTPUT}" "${source}")
