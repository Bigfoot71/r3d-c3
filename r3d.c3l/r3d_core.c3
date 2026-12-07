/* r3d_core.c3 -- R3D Core Module.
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
 Configuration hints used to customize R3D before initialization.

 Hints must be set via set_hint() before calling init().
 Any hint not explicitly set falls back to its default value.

 Some hints may be clamped internally, accordingly to hardware limits.
*>
enum R3DHint : int
{
	MESH_VERTEX_BUFFER_CAPACITY,    // Initial vertex capacity of the global VBO. Default: 65'536
	MESH_INDEX_BUFFER_CAPACITY,     // Initial index capacity of the global EBO. Default: 131'072
	MESH_STREAMING_CAPACITY,        // Initial capacity for tracking freed mesh slots, relevant only for meshes loaded/unloaded at runtime. Default: 128
	DRAW_CALL_CAPACITY,             // Initial capacity of the CPU-side draw call list. Default: 1024
	PROBE_ILLUMINATION_MAX_ACTIVE,  // Max illumination probes rendered simultaneously. Default: 32
	PROBE_REFLECTION_MAX_ACTIVE,    // Max reflection probes rendered simultaneously. Default: 8
	SHADOW_DIR_SIZE,                // Directional light shadow map size (px). Default: 4096
	SHADOW_SPOT_SIZE,               // Spot light shadow map size (px). Default: 2048
	SHADOW_OMNI_SIZE,               // Omni light shadow map size (px). Default: 2048
	IBL_IRRADIANCE_SIZE,            // Irradiance cubemap face size, shared by ambient IBL and probes (px). Default: 32
	IBL_PREFILTER_SIZE,             // Prefiltered cubemap face size, shared by ambient IBL and probes (px). Default: 128
	IBL_IRRADIANCE_QUALITY,         // Face size of the source level integrated into irradiance maps, ambient IBL and probes (px). Cost grows with its square. Default: 16
	IBL_PREFILTER_SAMPLES,          // Samples per texel when generating prefiltered maps, ambient IBL and probes. Default: 64
	DEFAULT_VIEWPORT_WIDTH,         // Capacity width of the default viewport (px), 0 = largest monitor. Default: 0
	DEFAULT_VIEWPORT_HEIGHT,        // Capacity height of the default viewport (px), 0 = largest monitor. Default: 0
	COUNT,                          // Sentinel, not a valid hint
}

// ========================================
// PUBLIC API
// ========================================

<*
 Sets a configuration hint.

 Must be called before init(), the window does not need to exist yet.
 Texture sizes are limited to the GPU maximum during init().

 @param hint : `the hint to configure`
 @param value : `the value to assign to the hint`
*>
extern fn void set_hint(R3DHint hint, int value) @cname("R3D_SetHint");

<*
 Returns the effective value of a hint.

 @param hint : `the hint to query`
 @return `the effective value of the hint`
*>
extern fn int get_hint(R3DHint hint) @cname("R3D_GetHint");

<*
 Initializes the rendering engine.

 Creates the default viewport, whose capacity is the size of the largest
 monitor unless overridden with the DEFAULT_VIEWPORT_* hints.

 @return `true if the initialization is successful`
*>
extern fn bool init() @cname("R3D_Init");

<*
 Closes the rendering engine and deallocates all resources.

 This function shuts down the rendering system and frees all allocated memory,
 including the resources associated with the created lights.
*>
extern fn void close() @cname("R3D_Close");

<*
 Sets the default texture filtering mode.

 This function defines the default texture filter that will be applied to all subsequently
 loaded textures, including those used in materials, sprites, and other resources.

 If a trilinear or anisotropic filter is selected, mipmaps will be automatically generated
 for the textures, but they will not be generated when using nearest or bilinear filtering.

 The default texture filter mode is `RLTextureFilter.TRILINEAR`.

 @param filter : `the texture filtering mode to be applied by default`
*>
extern fn void set_texture_filter(RLTextureFilter filter) @cname("R3D_SetTextureFilter");

<*
 Sets the default texture wrap mode.

 This function only affects textures that are loaded manually for material maps.
 Textures loaded automatically during model import will use the wrap mode
 defined in the model file itself.

 The default texture wrap mode is `RLTextureWrap.CLAMP`.

 @param wrap : `the texture wrap mode to apply by default`
*>
extern fn void set_texture_wrap(RLTextureWrap wrap) @cname("R3D_SetTextureWrap");
