/* r3d_viewport.c3 -- R3D Viewport Module.
 *
 * Copyright (c) 2026 Le Juez Victor
 *
 * This software is provided 'as-is', without any express or implied warranty.
 * For conditions of distribution and use, see accompanying LICENSE file.
 */
module r3d;

import raylib6;

// ========================================
// ENUMS TYPES
// ========================================

<*
 Anti-aliasing modes used during rendering.

 Anti-aliasing reduces visible jagged edges (aliasing artifacts)
 in the final rendered image.
*>
enum R3DAntiAliasingMode : int
{
    NONE,   // No anti-aliasing. Best performance, visible jagged edges.
    FXAA,   // Fast Approximate AA. Smooths edges efficiently but may appear blurry.
    SMAA,   // Subpixel Morphological AA. Sharper than FXAA, moderate performance cost.
}

<*
 Quality presets for anti-aliasing.

 Presets adjust internal algorithm parameters (e.g. edge detection,
 search steps, thresholds). Higher presets increase quality and GPU cost.
*>
enum R3DAntiAliasingPreset : int
{
    LOW,      // Performance-oriented preset with reduced quality.
    MEDIUM,   // Balanced quality/performance preset.
    HIGH,     // High quality preset with increased GPU cost.
    ULTRA,    // Maximum quality preset, highest performance cost.
    COUNT,    // Number of presets (not a valid preset value).
}

<*
 Aspect ratio handling modes for rendering.
*>
enum R3DAspectMode : int
{
    EXPAND, // Stretches the fixed render size to fill the output rectangle.
    KEEP,   // Preserves the fixed render size aspect ratio, adding empty gaps if necessary.
}

<*
 Upscaling/filtering methods for rendering output.

 Applied when the output rectangle is larger than the render size.
*>
enum R3DUpscaleMode : int
{
    NEAREST,    // Nearest-neighbor upscaling: very fast, but produces blocky pixels.
    LINEAR,     // Bilinear upscaling: very fast, smoother than nearest, but can appear blurry.
    BICUBIC,    // Bicubic upscaling: slower, smoother, and less blurry than linear.
    LANCZOS,    // Lanczos-2 upscaling: preserves more fine details, but is the most expensive.
}

<*
 Downscaling/filtering methods for rendering output.

 Applied when the output rectangle is smaller than the render size.
*>
enum R3DDownscaleMode : int
{
    NEAREST,    // Nearest-neighbor downscaling: very fast, but produces aliasing.
    LINEAR,     // Bilinear filtering. Fast, may show moire on high-frequency content.
    RGSS,       // 4-sample supersampling. Reduces aliasing and moire, low cost. Recommended default.
    PDSS,       // 16-sample supersampling. Better color accuracy than RGSS, higher cost.
}

<*
 Defines the buffer presented by end().

 Nothing will be output if the requested target has not been created / used.
*>
enum R3DOutputMode : int
{
    SCENE,
    ALBEDO,
    NORMAL,
    ORM,
    RADIANCE,
    SPECULAR,
    SSAO,
    SSIL,
    SSGI,
    SSR,
    BLOOM,
    DOF,
}

// ========================================
// OPAQUE TYPES
// ========================================

<*
 Opaque viewport handle.

 A viewport owns everything specific to a rendering like its render targets,
 its history, its presentation settings and its environment.

 Its targets are allocated once at a fixed capacity. Each frame only renders
 into the part of them matching the render size, which is derived from the
 output rectangle given to begin_pro().

 A default viewport is created by init(). Every function taking a viewport
 accepts null to refer to it. Create additional viewports when rendering
 several independent views in the same frame (split-screen, etc).
*>
typedef R3DViewport = void;

// ========================================
// STRUCT TYPES
// ========================================

<*
 Presentation settings of a viewport.

 The render size is either relative to the output rectangle (render_scale),
 or fixed when render_width and render_height are both greater than zero.
 It is always limited to the viewport capacity.
*>
struct R3DViewportSettings
{
    float render_scale;                         // Render size relative to the output rectangle (default: 1.0f)
    int render_width;                           // Fixed render width, 0 to use render_scale (default: 0)
    int render_height;                          // Fixed render height, 0 to use render_scale (default: 0)
    R3DAspectMode aspect_mode;                  // Aspect handling, only used with a fixed render size (default: EXPAND)
    R3DUpscaleMode upscale_mode;                // Filter used when the render size is smaller than the output (default: NEAREST)
    R3DDownscaleMode downscale_mode;            // Filter used when the render size is larger than the output (default: NEAREST)
    R3DAntiAliasingMode anti_aliasing_mode;     // Anti-aliasing mode (default: NONE)
    R3DAntiAliasingPreset anti_aliasing_preset; // Anti-aliasing quality preset (default: MEDIUM)
    R3DOutputMode output_mode;                  // Buffer presented by end() (default: SCENE)
}

// ========================================
// CONSTANTS
// ========================================

<*
 Default viewport settings.
*>
const R3DViewportSettings VIEWPORT_SETTINGS_BASE = {
    .render_scale         = 1.0f,
    .render_width         = 0,
    .render_height        = 0,
    .aspect_mode          = EXPAND,
    .upscale_mode         = NEAREST,
    .downscale_mode       = NEAREST,
    .anti_aliasing_mode   = NONE,
    .anti_aliasing_preset = MEDIUM,
    .output_mode          = SCENE,
};

// ========================================
// PUBLIC API
// ========================================

<*
 Creates a viewport with the given capacity.

 The capacity is the maximum render size, it cannot be changed afterwards.
 It may be slightly rounded up internally. Targets are allocated on first use.

 @param capacity_width : `maximum render width, in pixels`
 @param capacity_height : `maximum render height, in pixels`
 @return `the new viewport, or null on failure`
*>
extern fn R3DViewport* load_viewport(int capacity_width, int capacity_height) @cname("R3D_LoadViewport");

<*
 Destroys a viewport and its render targets.

 Must not be called between begin*() and end().
 null (the default viewport) is ignored.

 @param viewport : `the viewport to destroy`
*>
extern fn void unload_viewport(R3DViewport* viewport) @cname("R3D_UnloadViewport");

<*
 Gets the capacity of a viewport, in pixels.

 @param viewport : `the viewport, null for the default one`
 @param width : `pointer to store the capacity width`
 @param height : `pointer to store the capacity height`
*>
extern fn void get_viewport_capacity(R3DViewport* viewport, int* width, int* height) @cname("R3D_GetViewportCapacity");

<*
 Gets a pointer to the settings of a viewport.

 Modifications take effect on the next end().

 @param viewport : `the viewport, null for the default one`
 @return `pointer to the viewport settings`
*>
extern fn R3DViewportSettings* get_viewport_settings(R3DViewport* viewport) @cname("R3D_GetViewportSettings");

<*
 Replaces all the settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param settings : `the settings to copy`
*>
extern fn void set_viewport_settings(R3DViewport* viewport, R3DViewportSettings* settings) @cname("R3D_SetViewportSettings");

<*
 Gets the render scale, relative to the output rectangle.

 @param viewport : `the viewport, null for the default one`
 @return `the render scale`
*>
extern fn float get_render_scale(R3DViewport* viewport) @cname("R3D_GetRenderScale");

<*
 Sets the render scale, relative to the output rectangle (e.g. 0.5 or 2.0).

 Only used while no fixed render size is set.

 @param viewport : `the viewport, null for the default one`
 @param scale : `the render scale`
*>
extern fn void set_render_scale(R3DViewport* viewport, float scale) @cname("R3D_SetRenderScale");

<*
 Gets the fixed render size, zero if the render scale is used.

 @param viewport : `the viewport, null for the default one`
 @param width : `pointer to store the render width`
 @param height : `pointer to store the render height`
*>
extern fn void get_render_size(R3DViewport* viewport, int* width, int* height) @cname("R3D_GetRenderSize");

<*
 Sets a fixed render size, or zero to use the render scale again.

 @param viewport : `the viewport, null for the default one`
 @param width : `the render width`
 @param height : `the render height`
*>
extern fn void set_render_size(R3DViewport* viewport, int width, int height) @cname("R3D_SetRenderSize");

<*
 Gets the anti-aliasing mode.

 @param viewport : `the viewport, null for the default one`
 @return `the current R3DAntiAliasingMode`
*>
extern fn R3DAntiAliasingMode get_anti_aliasing_mode(R3DViewport* viewport) @cname("R3D_GetAntiAliasingMode");

<*
 Sets the anti-aliasing mode.

 @param viewport : `the viewport, null for the default one`
 @param mode : `the desired R3DAntiAliasingMode`
*>
extern fn void set_anti_aliasing_mode(R3DViewport* viewport, R3DAntiAliasingMode mode) @cname("R3D_SetAntiAliasingMode");

<*
 Gets the anti-aliasing quality preset.

 @param viewport : `the viewport, null for the default one`
 @return `the current R3DAntiAliasingPreset`
*>
extern fn R3DAntiAliasingPreset get_anti_aliasing_preset(R3DViewport* viewport) @cname("R3D_GetAntiAliasingPreset");

<*
 Sets the anti-aliasing quality preset.

 Changing the preset may trigger a shader compilation the first time.

 @param viewport : `the viewport, null for the default one`
 @param preset : `the desired R3DAntiAliasingPreset`
*>
extern fn void set_anti_aliasing_preset(R3DViewport* viewport, R3DAntiAliasingPreset preset) @cname("R3D_SetAntiAliasingPreset");

<*
 Gets the aspect mode.

 @param viewport : `the viewport, null for the default one`
 @return `the current R3DAspectMode`
*>
extern fn R3DAspectMode get_aspect_mode(R3DViewport* viewport) @cname("R3D_GetAspectMode");

<*
 Sets the aspect mode, only used with a fixed render size.

 @param viewport : `the viewport, null for the default one`
 @param mode : `the desired R3DAspectMode`
*>
extern fn void set_aspect_mode(R3DViewport* viewport, R3DAspectMode mode) @cname("R3D_SetAspectMode");

<*
 Gets the upscaling filter.

 @param viewport : `the viewport, null for the default one`
 @return `the current R3DUpscaleMode`
*>
extern fn R3DUpscaleMode get_upscale_mode(R3DViewport* viewport) @cname("R3D_GetUpscaleMode");

<*
 Sets the upscaling filter.

 @param viewport : `the viewport, null for the default one`
 @param mode : `the desired R3DUpscaleMode`
*>
extern fn void set_upscale_mode(R3DViewport* viewport, R3DUpscaleMode mode) @cname("R3D_SetUpscaleMode");

<*
 Gets the downscaling filter.

 @param viewport : `the viewport, null for the default one`
 @return `the current R3DDownscaleMode`
*>
extern fn R3DDownscaleMode get_downscale_mode(R3DViewport* viewport) @cname("R3D_GetDownscaleMode");

<*
 Sets the downscaling filter.

 @param viewport : `the viewport, null for the default one`
 @param mode : `the desired R3DDownscaleMode`
*>
extern fn void set_downscale_mode(R3DViewport* viewport, R3DDownscaleMode mode) @cname("R3D_SetDownscaleMode");

<*
 Gets the output mode.

 @param viewport : `the viewport, null for the default one`
 @return `the current R3DOutputMode`
*>
extern fn R3DOutputMode get_output_mode(R3DViewport* viewport) @cname("R3D_GetOutputMode");

<*
 Sets the output mode.

 Nothing is presented if the requested buffer has not been rendered.

 @param viewport : `the viewport, null for the default one`
 @param mode : `the desired R3DOutputMode`
*>
extern fn void set_output_mode(R3DViewport* viewport, R3DOutputMode mode) @cname("R3D_SetOutputMode");
