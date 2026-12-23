// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RAL_WEBGPU_RENDERER_MODULE_H
#define WIRED_RAL_WEBGPU_RENDERER_MODULE_H

#include "ral_webgpu_product.h"
#include "ral_webgpu_atmosphere.h"
#include "ral_webgpu_sky.h"
#include "ral_webgpu_weather.h"
#include "ral_atmosphere.h"
#include "ral_display_visibility.h"
#include "tr_public.h"

#ifdef __cplusplus
extern "C" {
#endif

#define RAL_WEBGPU_RENDERER_MODULE_SCHEMA_VERSION 10u

typedef struct {
	uint32_t schemaVersion;
	ralBackendType_t backendType;
	uint64_t moduleGeneration;
	uint64_t frameGeneration;
	renderSubmissionReceipt_t frontend;
	ralWebGpuProductFrameReceipt_t product;
	ralDisplayVisibilityPlan_t displayVisibility;
	ralAtmospherePlanReceipt_t atmosphere;
	ralWebGpuSkyReceipt_t skyExecution;
	ralWebGpuSkyRadianceReceipt_t skyRadianceExecution;
	ralSkyGpuTelemetryReceipt_t skyGpuTelemetry;
	ralWebGpuAtmosphereReceipt_t atmosphereExecution;
	ralAtmosphereWeatherReceipt_t weather;
	ralWebGpuWeatherReceipt_t weatherExecution;
	qboolean presented;
	qboolean ready;
} ralWebGpuRendererModuleFrameReceipt_t;

void wired_webgpu_canvas_depth( int depth );
Q_EXPORT ralWebGpuAsyncStatus_t WiredWebGpu_RendererPoll( void );
Q_EXPORT qboolean WiredWebGpu_GetFrameReceipt(
	ralWebGpuRendererModuleFrameReceipt_t *outReceipt );
Q_EXPORT qboolean RalWebGpu_RendererModuleFrameReceiptExact(
	const ralWebGpuRendererModuleFrameReceipt_t *a,
	const ralWebGpuRendererModuleFrameReceipt_t *b );
/* 0: scene suite, 1: cold UI, 2: resident world before its first scene. */
Q_EXPORT int WiredWebGpu_RendererSmokeBegin( int uiOnly );
Q_EXPORT int WiredWebGpu_UiSmokeFrame( int transition );
Q_EXPORT int WiredWebGpu_UiSmokePoll( void );
Q_EXPORT int WiredWebGpu_RendererSmokePoll( void );
Q_EXPORT int WiredWebGpu_RendererResize( uint32_t width, uint32_t height );
Q_EXPORT int WiredWebGpu_RendererFailureStage( void );

#ifdef __cplusplus
}
#endif

#endif
