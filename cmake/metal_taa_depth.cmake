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
file(WRITE "${OUTPUT}" "${source}")
