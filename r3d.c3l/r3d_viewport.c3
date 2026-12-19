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
	TAA,    // Temporal AA. Accumulates jittered frames, smooths edges and shading aliasing, can ghost on fast motion. Upscales itself with R3DUpscaleMode.NEAREST.
}

<*
 Quality presets for anti-aliasing.

 Presets adjust internal algorithm parameters (e.g. edge detection,
 search steps, thresholds). Higher presets increase quality and GPU cost.

 Presets have no effect on the TAA.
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
 How the image is placed when the render size and the output rectangle have different shapes.

 Has no effect while the render size follows the output rectangle (0x0).
*>
enum R3DAspectMode : int
{
	EXPAND, // Fills the whole output rectangle. The camera uses the output shape, so the scene is not distorted, only the pixels are stretched.
	KEEP,   // Keeps the shape of the render size, centered in the output rectangle with empty bars on the sides (letterboxing).
}

<*
 Upscaling/filtering methods for rendering output.

 Applied when the render size is smaller than the output rectangle.

 With the TAA, NEAREST is replaced by a temporal upscaling, the TAA accumulates
 at the output size and recovers its details. The other modes upscale after the TAA.
*>
enum R3DUpscaleMode : int
{
	NEAREST,    // Nearest-neighbor upscaling: very fast, but produces blocky pixels. Temporal upscaling with the TAA.
	LINEAR,     // Bilinear upscaling: very fast, smoother than nearest, but can appear blurry.
	BICUBIC,    // Bicubic upscaling: slower, smoother, and less blurry than linear.
	FSR,        // AMD FSR 1 (EASU + RCAS): edge adaptive and sharpened.
}

<*
 Downscaling/filtering methods for rendering output.

 Applied when the render size is larger than the output rectangle.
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

 A viewport owns everything specific to one view of the scene:
 its render targets, its history, its presentation settings and its environment.

 A default viewport is created by init(). Every function taking a viewport
 accepts null to refer to it. Create additional viewports when rendering
 several independent views in the same frame (split-screen, etc).

 Three sizes are involved when rendering with a viewport:

 - Capacity: the memory allocated by load_viewport().
   It is the largest image the viewport can render, and never changes.
 - Render size: the number of pixels actually rendered, set with
   set_render_size(). It can change at any time, without reallocation.
 - Output rectangle: the area of the screen or texture where the
   image is displayed, given to begin_pro().

 By default the render size is 0x0, which means "same as the output rectangle":
 the image is rendered at exactly the size it is displayed.

 When the render size is different, end() resizes the image to the output rectangle:
 - Smaller render size: upscaled with the upscale mode (faster, less sharp).
 - Larger render size: downscaled with the downscale mode (supersampling, sharper, slower).

 A render size larger than the capacity is reduced to fit in it, keeping its shape.
*>
typedef R3DViewport = void;

// ========================================
// STRUCT TYPES
// ========================================

<*
 Presentation settings of a viewport.

 See the sizes section of the R3DViewport description for the render size.
*>
struct R3DViewportSettings
{
	int render_width;                           // Rendered width in pixels, 0 with render_height to follow the output rectangle (default: 0)
	int render_height;                          // Rendered height in pixels, 0 with render_width to follow the output rectangle (default: 0)
	R3DAspectMode aspect_mode;                  // Placement when the render size and the output have different shapes (default: EXPAND)
	R3DUpscaleMode upscale_mode;                // Filter used when the render size is smaller than the output (default: NEAREST)
	R3DDownscaleMode downscale_mode;            // Filter used when the render size is larger than the output (default: NEAREST)
	R3DAntiAliasingMode anti_aliasing_mode;     // Anti-aliasing mode (default: NONE)
	R3DAntiAliasingPreset anti_aliasing_preset; // Anti-aliasing quality preset (default: MEDIUM)
	R3DOutputMode output_mode;                  // Buffer presented by end() (default: SCENE)
	bool velocity;                              // Renders the velocity buffer even without temporal effect (default: false)
}

// ========================================
// CONSTANTS
// ========================================

<*
 Default viewport settings.
*>
const R3DViewportSettings VIEWPORT_SETTINGS_BASE = {
	.render_width         = 0,
	.render_height        = 0,
	.aspect_mode          = EXPAND,
	.upscale_mode         = NEAREST,
	.downscale_mode       = NEAREST,
	.anti_aliasing_mode   = NONE,
	.anti_aliasing_preset = MEDIUM,
	.output_mode          = SCENE,
	.velocity             = false,
};

// ========================================
// PUBLIC API
// ========================================

<*
 Creates a viewport with the given capacity.

 The capacity is the largest render size the viewport supports, it cannot be changed afterwards.
 To render larger images, create a new viewport. It may be slightly rounded up internally.
 Targets are allocated on first use.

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
 Gets the render size, 0x0 when it follows the output rectangle.

 @param viewport : `the viewport, null for the default one`
 @param width : `pointer to store the render width`
 @param height : `pointer to store the render height`
*>
extern fn void get_render_size(R3DViewport* viewport, int* width, int* height) @cname("R3D_GetRenderSize");

<*
 Sets the number of pixels to render.

 Give 0x0 to render at the size of the output rectangle (default).
 Otherwise both values must be greater than zero.

 To render at a fraction of the output, compute the size from it:
 `r3d::set_render_size(viewport, (int)(output_width * 0.75f), (int)(output_height * 0.75f));`

 @param viewport : `the viewport, null for the default one`
 @param width : `the render width, 0 with height to follow the output rectangle`
 @param height : `the render height, 0 with width to follow the output rectangle`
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
 Sets the aspect mode, used when the render size and the output rectangle have different shapes.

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

<*
 Tells if the velocity buffer is requested without temporal effect.

 @param viewport : `the viewport, null for the default one`
 @return `true if the velocity buffer is enabled`
*>
extern fn bool is_velocity_enabled(R3DViewport* viewport) @cname("R3D_IsVelocityEnabled");

<*
 Renders the velocity buffer even without temporal effect.

 The velocity is the motion of each pixel since the previous frame, readable by the screen
 shaders (e.g. for a motion blur) and with get_buffer_velocity().
 The TAA always renders it, this setting is only needed without it.

 It costs an extra target written by the opaque surfaces, and keeps the previous state
 of the skinned meshes, instance buffers and objects identified with set_motion_key().
 Disabled by default.

 @param viewport : `the viewport, null for the default one`
 @param enabled : `true to render the velocity buffer`
*>
extern fn void set_velocity_enabled(R3DViewport* viewport, bool enabled) @cname("R3D_SetVelocityEnabled");
