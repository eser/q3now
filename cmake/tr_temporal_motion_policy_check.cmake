# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Wired Engine contributors

if(NOT DEFINED ROOT)
	message(FATAL_ERROR "ROOT is required")
endif()

file(READ "${ROOT}/src/engine/render/renderer/tr_temporal_motion.c" MOTION)
file(READ "${ROOT}/src/engine/render/renderer/tr_temporal_input.c" INPUT)
file(READ "${ROOT}/src/engine/render/frontend/render_temporal_entity.c" CACHE)
file(READ "${ROOT}/src/engine/render/renderer/tr_main.c" MAIN)
file(READ "${ROOT}/src/engine/render/renderer/tr_local.h" LOCAL)
file(READ "${ROOT}/src/engine/render/ral/backends/vulkan/renderer/vk_backend.c" BACKEND)
file(READ "${ROOT}/src/engine/render/ral/backends/vulkan/renderer/vk.c" VK)
file(READ "${ROOT}/CMakeLists.txt" BUILD)

function(require_text haystack needle label)
	string(FIND "${${haystack}}" "${needle}" pos)
	if(pos EQUAL -1)
		message(FATAL_ERROR "missing ${label}: ${needle}")
	endif()
endfunction()

function(forbid_text haystack needle label)
	string(FIND "${${haystack}}" "${needle}" pos)
	if(NOT pos EQUAL -1)
		message(FATAL_ERROR "forbidden ${label}: ${needle}")
	endif()
endfunction()

require_text(INPUT "R_TemporalEntityCacheStageCamera" "camera receipt staging")
require_text(INPUT "R_TemporalProjectionApply" "live projection jitter")
string(FIND "${INPUT}" "R_TemporalEntityCacheStageCamera" stage_pos)
string(FIND "${INPUT}" "R_TemporalProjectionApply" jitter_pos)
if(stage_pos GREATER jitter_pos)
	message(FATAL_ERROR "camera receipt must be staged before live projection jitter")
endif()

require_text(VK "proj[5] = -p[5]" "single Vulkan Y flip")
require_text(VK "myGlMultMatrix( vk_world.modelview_transform, proj, mvp )" "Vulkan P*V order")
require_text(VK "static void get_viewport(VkViewport *viewport, Vk_Depth_Range depth_range)" "standard viewport helper")
require_text(VK "viewport->height = (float)r.extent.height" "standard positive-height viewport")
string(FIND "${VK}" "static void get_viewport(VkViewport *viewport, Vk_Depth_Range depth_range)" viewport_pos)
string(FIND "${VK}" "viewport->height = (float)r.extent.height" viewport_height_pos)
if(viewport_height_pos LESS viewport_pos)
	message(FATAL_ERROR "positive viewport height must belong to standard get_viewport")
endif()
require_text(MAIN "glMatrix[0] = or->axis[0][0]" "Q3 model axis layout")
require_text(MAIN "glMatrix[12] = or->origin[0]" "Q3 model origin layout")
require_text(MAIN "myGlMultMatrix( glMatrix, viewParms->world.modelMatrix, or->modelMatrix )" "Q3 V*M order")

require_text(CACHE "a->hModel == b->hModel" "model handle compatibility")
require_text(CACHE "a->modelToken == b->modelToken" "model object compatibility")
require_text(CACHE "a->modelDataToken == b->modelDataToken" "model data compatibility")
require_text(CACHE "a->modelType == b->modelType" "model type compatibility")
require_text(CACHE "a->modelTopology == b->modelTopology" "model topology compatibility")
require_text(LOCAL "MOD_BAD,\n\tMOD_BRUSH,\n\tMOD_MESH," "stable MOD_BRUSH numeric prefix")
require_text(MOTION "#define TEMPORAL_MOTION_MOD_BRUSH_MODEL_TYPE 1u" "host-pure MOD_BRUSH pin")
require_text(MOTION "#define TEMPORAL_MOTION_MOD_MESH_MODEL_TYPE 2u" "host-pure MOD_MESH pin")

# This bounded leaf remains receipt-only. Runtime integration may consume the
# pure classifier once, but must not introduce alternate view-state inputs.
forbid_text(MOTION "backEnd.viewParms" "live backend view dependency")
forbid_text(MOTION "view->projectionMatrix" "live frontend projection dependency")
forbid_text(BACKEND "R_TemporalMotion" "runtime backend integration")
require_text(VK "R_TemporalMotionClassify( &facts )" "single pure Vulkan motion classification")
require_text(VK "if ( stage->tessFlags & TESS_ENV ) return qtrue;" "Vulkan reports vertex-shader environment mapping (tcGen reset to TCGEN_BAD) as environmentMapped")
require_text(VK "R_TemporalEntityPoseRigid( &entity->temporalReceipt )" "Vulkan admits MD3 rigid motion through the shared rigid-pose rule")
string(REGEX MATCHALL "R_TemporalMotion[A-Za-z0-9_]*[ \t\r\n]*\\(" vk_motion_calls "${VK}")
list(LENGTH vk_motion_calls vk_motion_call_count)
if(NOT vk_motion_call_count EQUAL 1)
	message(FATAL_ERROR "expected exactly one pure Vulkan motion classifier call, found ${vk_motion_call_count}")
endif()

require_text(BUILD "AUX_SOURCE_DIRECTORY(src/engine/render/ral/backends/vulkan/renderer RENDERER_VK_SRCS)" "production renderer ownership")
require_text(BUILD "ADD_EXECUTABLE(tr_temporal_motion_test" "focused host target")
# The guarantee: host tests compile the PRODUCTION source, never a copy of it.
# A test-local fork would drift from the renderer silently and then certify the
# fork instead of the shipping code.
#
# This used to be spelled "the path appears exactly once in CMakeLists.txt",
# which measured the wrong thing. Seven targets now list
# src/engine/render/renderer/tr_temporal_motion.c — and that is the desired state: seven
# tests exercising ONE production file. Counting occurrences made growth in
# test coverage read as a policy violation.
#
# What actually matters is that no tests/ copy exists to compile instead. Test
# DRIVERS under tests/ (tr_temporal_motion_test.c and friends) are a different
# thing and are expected.
if(EXISTS "${ROOT}/tests/tr_temporal_motion.c")
	message(FATAL_ERROR
		"tests/tr_temporal_motion.c exists — host tests must compile the "
		"production src/engine/render/renderer/tr_temporal_motion.c, not a copy that can "
		"drift from it")
endif()

string(REGEX MATCHALL "src/engine/render/renderer/tr_temporal_motion\\.c" motion_sources "${BUILD}")
list(LENGTH motion_sources motion_source_count)
if(motion_source_count LESS 1)
	message(FATAL_ERROR
		"no host-test target compiles src/engine/render/renderer/tr_temporal_motion.c; "
		"the contracts would be testing nothing")
endif()

message(STATUS "Temporal motion source policy contract: ok")
