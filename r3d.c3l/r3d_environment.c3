/* r3d_environment.c3 -- R3D Environment Module.
 *
 * Copyright (c) 2026 Le Juez Victor
 *
 * This software is provided 'as-is', without any express or implied warranty.
 * For conditions of distribution and use, see accompanying LICENSE file.
 */
module r3d;

import std::math;
import raylib6;

// ========================================
// ENUMS TYPES
// ========================================

<*
 How the bloom glow is blended with the scene.
*>
enum R3DBloom : int
{
	DISABLED,   // No bloom effect applied
	MIX,        // Linear interpolation blend between scene and bloom
	ADDITIVE,   // Additive blending, intensifying bright regions
	SCREEN,     // Screen blending for softer highlight enhancement
}

<*
 How the fog thickens with distance.
*>
enum R3DFog : int
{
	DISABLED,   // No fog effect
	LINEAR,     // Linear density increase between start and end distances
	EXP2,       // Exponential squared density (exp2), more realistic
	EXP,        // Simple exponential density increase
}

<*
 Depth of field modes.
*>
enum R3DDoF : int
{
	DISABLED,   // No depth of field effect
	ENABLED,    // Depth of field enabled with focus point and blur
}

<*
 Tone mapping curves.
*>
enum R3DTonemap : int
{
	LINEAR,     // Direct linear mapping (no compression)
	REINHARD,   // Reinhard operator, balanced HDR compression
	FILMIC,     // Film-like response curve
	ACES,       // Academy Color Encoding System (cinematic standard)
	AGX,        // Modern algorithm preserving highlights and shadows
	COUNT,      // Internal: number of tonemap modes
}

// ========================================
// STRUCT TYPES
// ========================================

<*
 Background behind the scene: a color or a skybox.

 NOTE: A transparent background works, but blurring effects like bloom or DoF
 fade at the edges of objects instead of blending with what is behind.
*>
struct R3DEnvBackground
{
	RLColor color;      // Background color, used when there is no skybox (default: GRAY)
	float energy;       // Brightness of the background (default: 1.0)
	float sky_blur;     // Blurs the skybox [0-1], cheap (default: 0.0)
	R3DCubemap sky;     // Skybox, none if zeroed (default: none)
	Quat rotation;      // Skybox rotation (default: identity)
}

<*
 Ambient light, the base light received everywhere, even in shadow.

 NOTE: An ambient map generated from the skybox gives much more natural lighting than a plain color.
*>
struct R3DEnvAmbient
{
	RLColor color;      // Ambient color, used when there is no ambient map (default: BLACK)
	float energy;       // Brightness of the ambient light (default: 1.0)
	R3DAmbientMap map;  // Lighting and reflections taken from an environment (default: none)
}

<*
 Screen space ambient occlusion (SSAO).

 Darkens corners, crevices and contacts between objects, where the ambient light hardly reaches.

 NOTE: Only the ambient light is darkened, so the effect is subtle in scenes lit mostly by lights.
*>
struct R3DEnvSSAO
{
	int slice_count;          // Directions searched per pixel, more = less noise, slower (default: 4)
	int step_count;           // Samples per direction, more = catches small details, slower (default: 3)
	float radius;             // Reach of the occlusion in world units (default: 1.0)
	float thin_compensation;  // Lightens the occlusion behind thin objects like poles or foliage [0-1] (default: 0.0)
	float intensity;          // Strength of the darkening, 0 = none (default: 1.0)
	float power;              // Contrast of the occlusion, higher = darker and tighter, but shows more noise (default: 1.0)
	int denoise_passes;       // Smoothing passes, more = smoother but blurrier, 0 = none (default: 2)
	bool enabled;             // Enables SSAO (default: false)
}

<*
 Screen space global illumination (SSGI).

 Light bouncing off visible surfaces onto their surroundings, like a red wall tinting
 the floor, with the ambient occlusion that goes with it.

 NOTE: Only what is on screen can bounce light. Can be combined with SSAO for small contact shadows.
*>
struct R3DEnvSSGI
{
	int slice_count;          // Directions searched per pixel, more = less noise, slower (default: 4)
	float edge_fade;          // Fades the effect near the screen edges, where light sources leave the screen (default: 0.1)
	float distance_falloff;   // How fast bounced light and occlusion fade with distance, higher = shorter reach (default: 1.0)
	float normal_rejection;   // Stops light from passing through the back of surfaces, 0 = off, 1 = full (default: 0.0)
	float intensity;          // Brightness of the bounced light, dark scenes may need much higher values (default: 1.0)
	float ao_intensity;       // Strength of the ambient occlusion, 0 = none (default: 1.0)
	float ao_power;           // Contrast of the occlusion, higher = darker and tighter (default: 1.0)
	int blur_passes;          // Blur passes [0-8], more = softer, more natural light but blurrier occlusion, 0 = none (default: 4)
	bool enabled;             // Enables SSGI (default: false)
}

<*
 Screen space reflections (SSR).

 Reflections of the visible scene on smooth surfaces, like wet floors or polished metal.

 NOTE: Objects off screen or hidden behind others cannot appear in the reflections.
*>
struct R3DEnvSSR
{
	int max_iterations;   // Search steps per reflection, more = reaches further, slower (default: 64)
	float thickness;      // Assumed thickness of objects, too low leaves holes, too high gives wrong reflections (default: 0.5)
	float edge_fade;      // Fades the reflections near the screen edges [0-1] (default: 0.25)
	bool enabled;         // Enables SSR (default: false)
}

<*
 Distance fog, objects fade into a color as they get farther.
*>
struct R3DEnvFog
{
	R3DFog mode;          // How the fog thickens with distance (default: DISABLED)
	RLColor color;        // Fog color (default: WHITE)
	float start;          // Linear mode: distance where the fog begins (default: 1.0)
	float end;            // Linear mode: distance where the fog is full (default: 50.0)
	float density;        // Exponential modes: fog thickness (default: 0.05)
	float sky_affect;     // How much the fog covers the sky [0-1] (default: 0.5)
}

<*
 Volumetric fog, fog lit by the scene lights, showing light shafts.

 NOTE: More expensive than the distance fog, raise step_size or lower length to speed it up.
*>
struct R3DEnvVolumetricFog
{
	float scattering_density;   // Light reflected by the fog, higher = brighter fog and more visible light shafts (default: 0.01)
	float absorption_density;   // Light absorbed by the fog, higher = darker and thicker fog (default: 0.03)
	RLColor scattering_color;   // Color of the lit fog (default: WHITE)
	float anisotropy;           // 0 = lit evenly, >0 = brighter when looking toward lights, <0 = away from them (default: 0.5)
	RLColor emission_color;     // Color the fog glows by itself, without lights (default: WHITE)
	float emission_energy;      // Brightness of that glow, 0 = none (default: 0.0)
	float sky_affect;           // How much the fog covers the sky [0-1] (default: 0.5)
	float length;               // Distance covered by the fog, in world units (default: 50.0)
	float step_size;            // Distance between samples, smaller = better quality, slower (default: 1.0)
	bool enabled;               // Enables the volumetric fog (default: false)
}

<*
 Depth of field (DoF), blurs what is out of focus, like a camera lens.
*>
struct R3DEnvDoF
{
	R3DDoF mode;           // Enables the depth of field (default: DISABLED)
	float focus_point;     // Distance in focus, from the camera (default: 10.0)
	float focus_scale;     // Depth of the sharp zone, lower = shallower (default: 1.0)
	float near_scale;      // Blur in front of the focus, 0 = none, 1 = same as behind (default: 1.0)
	float max_blur_size;   // Maximum blur size, like the lens aperture (default: 20.0)
}

<*
 Bloom, glow around bright areas like lights, emissive objects or the sun.

 NOTE: Works best with HDR values above 1, like emissive materials with a high energy.
*>
struct R3DEnvBloom
{
	R3DBloom mode;          // How the glow is blended with the scene (default: DISABLED)
	float intensity;        // Strength of the glow (default: 0.25)
	float radius;           // Reach of the widest glow, as a fraction of the image height (default: 0.25)
	float scatter;          // Share of the light going to the wide glows [0-1], lower = tighter (default: 0.5)
	float threshold;        // Brightness from which areas glow (default: 0.0)
	float soft_threshold;   // Smoothness of that threshold [0-1] (default: 0.5)
}

<*
 Auto exposure, adjusts the brightness to the scene, like eyes adapting to light or darkness.

 NOTE: The adaptation is tracked per viewport, render a viewport using it at most once per frame.
*>
struct R3DEnvAutoExposure
{
	float min_ev;                   // Darkest scene brightness compensated, in EV stops (default: -1.0)
	float max_ev;                   // Brightest scene brightness compensated, in EV stops (default:  1.0)
	float exposure_compensation;    // Extra brightness in EV stops, +1 = twice as bright (default: 0.0)
	float adaptation_to_bright;     // Time in seconds to adapt to a brighter scene (default: 0.5)
	float adaptation_to_dark;       // Time in seconds to adapt to a darker scene, usually slower (default: 1.0)
	bool enabled;                   // Enables auto exposure (default: false)
}

<*
 Tone mapping, converts the scene colors to the range the screen can show.

 NOTE: ACES or AGX are good choices for realistic rendering.
*>
struct R3DEnvTonemap
{
	R3DTonemap mode;    // Tone mapping curve (default: LINEAR)
	float exposure;     // Brightness multiplier applied before the curve (default: 1.0)
	float white;        // Brightness shown as pure white, unused by AGX (default: 1.0)
}

<*
 Color grading, final color adjustments applied after all other effects.
*>
struct R3DEnvColorGrading
{
	float brightness;    // Overall brightness, 1 = unchanged (default: 1.0)
	float contrast;      // Contrast between dark and bright areas, 1 = unchanged (default: 1.0)
	float saturation;    // Color intensity, 0 = grayscale, 1 = unchanged (default: 1.0)
}

<*
 All the rendering settings of a viewport, start from ENVIRONMENT_BASE.
*>
struct R3DEnvironment
{
	R3DEnvBackground   background;      // Background color or skybox
	R3DEnvAmbient      ambient;         // Ambient light
	R3DEnvSSAO         ssao;            // Screen space ambient occlusion
	R3DEnvSSGI         ssgi;            // Screen space global illumination
	R3DEnvSSR          ssr;             // Screen space reflections
	R3DEnvFog          fog;             // Distance fog
	R3DEnvVolumetricFog volumetric_fog; // Volumetric fog
	R3DEnvDoF          dof;             // Depth of field
	R3DEnvBloom        bloom;           // Bloom
	R3DEnvAutoExposure auto_exposure;   // Auto exposure
	R3DEnvTonemap      tonemap;         // Tone mapping
	R3DEnvColorGrading color_grading;   // Color grading
}

// ========================================
// CONSTANTS
// ========================================

<*
 Default background: gray color, no sky.
*>
const R3DEnvBackground ENV_BACKGROUND_BASE = {
	.color    = rl::GRAY,
	.energy   = 1.0f,
	.sky_blur = 0.0f,
	.sky      = {},
	.rotation = { 0.0f, 0.0f, 0.0f, 1.0f },
};

<*
 Default ambient light: black, no ambient map.
*>
const R3DEnvAmbient ENV_AMBIENT_BASE = {
	.color  = rl::BLACK,
	.energy = 1.0f,
	.map    = {},
};

<*
 Default SSAO settings, disabled.
*>
const R3DEnvSSAO ENV_SSAO_BASE = {
	.slice_count       = 4,
	.step_count        = 3,
	.radius            = 1.0f,
	.thin_compensation = 0.0f,
	.intensity         = 1.0f,
	.power             = 1.0f,
	.denoise_passes    = 2,
	.enabled           = false,
};

<*
 Default SSGI settings, disabled.
*>
const R3DEnvSSGI ENV_SSGI_BASE = {
	.slice_count      = 4,
	.edge_fade        = 0.1f,
	.distance_falloff = 1.0f,
	.normal_rejection = 0.0f,
	.intensity        = 1.0f,
	.ao_intensity     = 1.0f,
	.ao_power         = 1.0f,
	.blur_passes      = 4,
	.enabled          = false,
};

<*
 Default SSR settings, disabled.
*>
const R3DEnvSSR ENV_SSR_BASE = {
	.max_iterations = 64,
	.thickness      = 0.5f,
	.edge_fade      = 0.25f,
	.enabled        = false,
};

<*
 Default fog settings, disabled.
*>
const R3DEnvFog ENV_FOG_BASE = {
	.mode       = DISABLED,
	.color      = rl::WHITE,
	.start      = 1.0f,
	.end        = 50.0f,
	.density    = 0.05f,
	.sky_affect = 0.5f,
};

<*
 Default volumetric fog settings, disabled.
*>
const R3DEnvVolumetricFog ENV_VOLUMETRIC_FOG_BASE = {
	.scattering_density = 0.01f,
	.absorption_density = 0.03f,
	.scattering_color   = rl::WHITE,
	.anisotropy         = 0.5f,
	.emission_color     = rl::WHITE,
	.emission_energy    = 0.0f,
	.sky_affect         = 0.5f,
	.length             = 50.0f,
	.step_size          = 1.0f,
	.enabled            = false,
};

<*
 Default depth of field settings, disabled.
*>
const R3DEnvDoF ENV_DOF_BASE = {
	.mode          = DISABLED,
	.focus_point   = 10.0f,
	.focus_scale   = 1.0f,
	.near_scale    = 1.0f,
	.max_blur_size = 20.0f,
};

<*
 Default bloom settings, disabled.
*>
const R3DEnvBloom ENV_BLOOM_BASE = {
	.mode           = DISABLED,
	.intensity      = 0.25f,
	.radius         = 0.25f,
	.scatter        = 0.5f,
	.threshold      = 0.0f,
	.soft_threshold = 0.5f,
};

<*
 Default auto exposure settings, disabled.
*>
const R3DEnvAutoExposure ENV_AUTO_EXPOSURE_BASE = {
	.min_ev                = -1.0f,
	.max_ev                =  1.0f,
	.exposure_compensation = 0.0f,
	.adaptation_to_bright  = 0.5f,
	.adaptation_to_dark    = 1.0f,
	.enabled               = false,
};

<*
 Default tone mapping: linear, exposure 1.
*>
const R3DEnvTonemap ENV_TONEMAP_BASE = {
	.mode     = LINEAR,
	.exposure = 1.0f,
	.white    = 1.0f,
};

<*
 Default color grading: neutral.
*>
const R3DEnvColorGrading ENV_COLOR_GRADING_BASE = {
	.brightness = 1.0f,
	.contrast   = 1.0f,
	.saturation = 1.0f,
};

<*
 Default environment configuration.

 Every effect at its default value, used by new viewports.
 Use this as a starting point for custom configurations.
*>
const R3DEnvironment ENVIRONMENT_BASE = {
	.background     = ENV_BACKGROUND_BASE,
	.ambient        = ENV_AMBIENT_BASE,
	.ssao           = ENV_SSAO_BASE,
	.ssgi           = ENV_SSGI_BASE,
	.ssr            = ENV_SSR_BASE,
	.fog            = ENV_FOG_BASE,
	.volumetric_fog = ENV_VOLUMETRIC_FOG_BASE,
	.dof            = ENV_DOF_BASE,
	.bloom          = ENV_BLOOM_BASE,
	.auto_exposure  = ENV_AUTO_EXPOSURE_BASE,
	.tonemap        = ENV_TONEMAP_BASE,
	.color_grading  = ENV_COLOR_GRADING_BASE,
};

// ========================================
// PUBLIC API
// ========================================

<*
 Returns the environment of a viewport, for direct read/write access.

 Changes apply to the next renders of this viewport.

 @param viewport : `viewport to access, null for the default one`
 @return `pointer to the R3DEnvironment of the viewport`
*>
extern fn R3DEnvironment* get_environment(R3DViewport* viewport) @cname("R3D_GetEnvironment");

<*
 Replaces the whole environment of a viewport.

 @param viewport : `viewport to configure, null for the default one`
 @param env : `environment to copy, ignored if null`
*>
extern fn void set_environment(R3DViewport* viewport, R3DEnvironment* env) @cname("R3D_SetEnvironment");

<*
 Returns the background and skybox settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the background and skybox settings`
*>
extern fn R3DEnvBackground get_background(R3DViewport* viewport) @cname("R3D_GetBackground");

<*
 Sets the background and skybox settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param background : `the background and skybox settings`
*>
extern fn void set_background(R3DViewport* viewport, R3DEnvBackground background) @cname("R3D_SetBackground");

<*
 Returns the ambient lighting settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the ambient lighting settings`
*>
extern fn R3DEnvAmbient get_ambient(R3DViewport* viewport) @cname("R3D_GetAmbient");

<*
 Sets the ambient lighting settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param ambient : `the ambient lighting settings`
*>
extern fn void set_ambient(R3DViewport* viewport, R3DEnvAmbient ambient) @cname("R3D_SetAmbient");

<*
 Returns the screen space ambient occlusion settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the screen space ambient occlusion settings`
*>
extern fn R3DEnvSSAO get_ssao(R3DViewport* viewport) @cname("R3D_GetSSAO");

<*
 Sets the screen space ambient occlusion settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param ssao : `the screen space ambient occlusion settings`
*>
extern fn void set_ssao(R3DViewport* viewport, R3DEnvSSAO ssao) @cname("R3D_SetSSAO");

<*
 Returns the screen space global illumination settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the screen space global illumination settings`
*>
extern fn R3DEnvSSGI get_ssgi(R3DViewport* viewport) @cname("R3D_GetSSGI");

<*
 Sets the screen space global illumination settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param ssgi : `the screen space global illumination settings`
*>
extern fn void set_ssgi(R3DViewport* viewport, R3DEnvSSGI ssgi) @cname("R3D_SetSSGI");

<*
 Returns the screen space reflections settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the screen space reflections settings`
*>
extern fn R3DEnvSSR get_ssr(R3DViewport* viewport) @cname("R3D_GetSSR");

<*
 Sets the screen space reflections settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param ssr : `the screen space reflections settings`
*>
extern fn void set_ssr(R3DViewport* viewport, R3DEnvSSR ssr) @cname("R3D_SetSSR");

<*
 Returns the fog settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the fog settings`
*>
extern fn R3DEnvFog get_fog(R3DViewport* viewport) @cname("R3D_GetFog");

<*
 Sets the fog settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param fog : `the fog settings`
*>
extern fn void set_fog(R3DViewport* viewport, R3DEnvFog fog) @cname("R3D_SetFog");

<*
 Returns the volumetric fog settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the volumetric fog settings`
*>
extern fn R3DEnvVolumetricFog get_volumetric_fog(R3DViewport* viewport) @cname("R3D_GetVolumetricFog");

<*
 Sets the volumetric fog settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param volumetric_fog : `the volumetric fog settings`
*>
extern fn void set_volumetric_fog(R3DViewport* viewport, R3DEnvVolumetricFog volumetric_fog) @cname("R3D_SetVolumetricFog");

<*
 Returns the depth of field settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the depth of field settings`
*>
extern fn R3DEnvDoF get_dof(R3DViewport* viewport) @cname("R3D_GetDoF");

<*
 Sets the depth of field settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param dof : `the depth of field settings`
*>
extern fn void set_dof(R3DViewport* viewport, R3DEnvDoF dof) @cname("R3D_SetDoF");

<*
 Returns the bloom settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the bloom settings`
*>
extern fn R3DEnvBloom get_bloom(R3DViewport* viewport) @cname("R3D_GetBloom");

<*
 Sets the bloom settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param bloom : `the bloom settings`
*>
extern fn void set_bloom(R3DViewport* viewport, R3DEnvBloom bloom) @cname("R3D_SetBloom");

<*
 Returns the auto exposure settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the auto exposure settings`
*>
extern fn R3DEnvAutoExposure get_auto_exposure(R3DViewport* viewport) @cname("R3D_GetAutoExposure");

<*
 Sets the auto exposure settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param auto_exposure : `the auto exposure settings`
*>
extern fn void set_auto_exposure(R3DViewport* viewport, R3DEnvAutoExposure auto_exposure) @cname("R3D_SetAutoExposure");

<*
 Returns the tone mapping settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the tone mapping settings`
*>
extern fn R3DEnvTonemap get_tonemap(R3DViewport* viewport) @cname("R3D_GetTonemap");

<*
 Sets the tone mapping settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param tonemap : `the tone mapping settings`
*>
extern fn void set_tonemap(R3DViewport* viewport, R3DEnvTonemap tonemap) @cname("R3D_SetTonemap");

<*
 Returns the color grading settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @return `the color grading settings`
*>
extern fn R3DEnvColorGrading get_color_grading(R3DViewport* viewport) @cname("R3D_GetColorGrading");

<*
 Sets the color grading settings of a viewport.

 @param viewport : `the viewport, null for the default one`
 @param color_grading : `the color grading settings`
*>
extern fn void set_color_grading(R3DViewport* viewport, R3DEnvColorGrading color_grading) @cname("R3D_SetColorGrading");
