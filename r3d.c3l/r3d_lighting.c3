/* r3d_lighting.c3 -- R3D Lighting Module.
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
 Types of lights supported by the rendering engine.

 Each light type has different behaviors and use cases.
*>
enum R3DLightType : int
{
	DIR,    // Directional light, affects the entire scene with parallel rays.
	SPOT,   // Spot light, emits light in a cone shape.
	OMNI,   // Omni light, emits light in all directions from a single point.
}

// ========================================
// STRUCTS TYPES
// ========================================

<*
 Describes a light source.
*>
struct R3DLight
{
	Vec3 position;          // Light position (spot/omni)
	Vec3 direction;         // Light direction (spot/dir)
	RLColor color;          // Light color
	float energy;           // Light intensity/brightness multiplier
	float specular;         // Specular reflection intensity multiplier
	float range;            // Maximum distance (spot/omni)
	float falloff;          // Distance falloff factor (spot/omni)
	float inner_cut_off;    // Spot light inner cutoff angle (degrees)
	float outer_cut_off;    // Spot light outer cutoff angle (degrees)
	float fog_energy;       // Volumetric fog energy multiplier
	R3DLightType type;      // Light type (directional/spot/omni)
}

<*
 Represents an allocated shadow map for a light.
*>
struct R3DShadowMap
{
	uint handle;            // Internal shadow map handle (read only)
	int size;               // Size of the map in pixels, per face for omni lights (read only)
	float softness;         // Blur radius of the shadow edges, in world units (default: 0.03)
	float opacity;          // Shadow opacity factor (default: 1.0)
	float depth_bias;       // Constant depth bias, in world units
	float slope_bias;       // Depth bias added on surfaces at grazing angles to the light, in world units
	R3DLayer cull_mask;     // Layers considered when culling shadow casters for this map
	R3DLightType type;      // Light type this shadow map was allocated for
}

// ========================================
// PUBLIC API
// ========================================

// ----------------------------------------
// LIGHTING: Lights Functions
// ----------------------------------------

<*
 Creates a directional light.

 @param dir : `light direction`
 @param color : `light color`
 @param energy : `light intensity/brightness multiplier`
 @return `newly created directional light`
*>
extern fn R3DLight create_dir_light(Vec3 dir, RLColor color, float energy) @cname("R3D_CreateDirLight");

<*
 Creates a spot light, with default inner/outer cutoff angles of 22.5/45 degrees.

 @param pos : `light position`
 @param dir : `light direction`
 @param range : `maximum distance`
 @param color : `light color`
 @param energy : `light intensity/brightness multiplier`
 @return `newly created spot light`
*>
extern fn R3DLight create_spot_light(Vec3 pos, Vec3 dir, float range, RLColor color, float energy) @cname("R3D_CreateSpotLight");

<*
 Creates an omnidirectional (point) light.

 @param pos : `light position`
 @param range : `maximum distance`
 @param color : `light color`
 @param energy : `light intensity/brightness multiplier`
 @return `newly created omni light`
*>
extern fn R3DLight create_omni_light(Vec3 pos, float range, RLColor color, float energy) @cname("R3D_CreateOmniLight");

// ----------------------------------------
// LIGHTING: Shadow Functions
// ----------------------------------------

<*
 Loads a shadow map for a type of light.

 Shadow maps share texture pages, see the SHADOW_PAGE_SIZE hint. Good starting points are
 4096 for directional lights, 2048 for spots, and 1024 for omni lights which use six faces.

 @param type : `type of the lights it will be pushed with, see push_light_ex()`
 @param size : `size in pixels, per face for omni lights, rounded up to a power of two`
 @return `loaded shadow map, invalid on failure (size not in the range of a page, or no more room), see is_shadow_map_valid()`
*>
extern fn R3DShadowMap load_shadow_map(R3DLightType type, int size) @cname("R3D_LoadShadowMap");

<*
 Unloads a shadow map.

 @param shadow_map : `shadow map to unload`
*>
extern fn void unload_shadow_map(R3DShadowMap shadow_map) @cname("R3D_UnloadShadowMap");

<*
 Returns whether the shadow map is loaded.

 @param shadow_map : `shadow map to check`
 @return `true if the shadow map is loaded`
*>
extern fn bool is_shadow_map_valid(R3DShadowMap shadow_map) @cname("R3D_IsShadowMapValid");

// ----------------------------------------
// LIGHTING: Light Helper Functions
// ----------------------------------------

<*
 Draws the area of influence of the light in 3D space.

 This function visualizes the area affected by a light in 3D space.
 It draws the light's influence, such as the cone for spotlights or the volume for omni-lights.
 This function is only relevant for spotlights and omni-lights.

 This function should be called while using the default 3D rendering mode of raylib,
 not with r3d's rendering mode. It uses raylib's 3D drawing functions to render the light's shape.

 @param light : `the light to visualize (see R3DLight)`
*>
extern fn void draw_light_debug(R3DLight light) @cname("R3D_DrawLightDebug");
