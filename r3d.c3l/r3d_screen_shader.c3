/* r3d_screen_shader.c3 -- R3D Screen Shader Module.
 *
 * Copyright (c) 2026 Le Juez Victor
 *
 * This software is provided 'as-is', without any express or implied warranty.
 * For conditions of distribution and use, see accompanying LICENSE file.
 */
module r3d;

import raylib6;

// ========================================
// OPAQUE TYPES
// ========================================

typedef R3DScreenShader = void;
typedef R3DScreenBuffer = void;

// ========================================
// ENUM TYPES
// ========================================

<*
 Screen shader execution stage.

 Screen shaders are custom fullscreen post-processing passes inserted at
 specific points of the frame.

 The OPAQUE stage runs after the opaque surfaces and the background, before
 fog and forward rendering (unlit opaque and blended surfaces). There the
 image matches the geometry buffers.

 The SCENE stage runs before built-in post-processing and receives
 scene-referred HDR linear color. It is an advanced stage: effects
 may affect bloom, auto exposure, and all later passes.

 The POST stage runs after built-in HDR post-processing, but before output
 conversion. It still receives scene-referred HDR linear color.

 The OUTPUT stage runs after tonemapping/output conversion, but before
 anti-aliasing. It receives display-referred LDR color and is suitable for
 most artistic image effects.

 The FINAL stage runs after anti-aliasing and the scaling to the output size,
 at the output resolution. It receives the final display-referred image and
 is suitable for overlays, grain, scanlines, sharpening, fades, and debug visualization.
*>
enum R3DScreenShaderStage : int
{
	OPAQUE, // After opaque surfaces and background, before fog and forward rendering.
	SCENE,  // Before built-in post-processing; advanced HDR scene stage.
	POST,   // After built-in HDR post-processing, before output conversion.
	OUTPUT, // After output conversion, before anti-aliasing.
	FINAL,  // After anti-aliasing and scaling, at the output resolution.
	COUNT,  // Number of screen shader stages.
}

<*
 Resolution of a screen buffer, relative to the render size of the viewport.
*>
enum R3DScreenBufferScale : int
{
	FULL,       // Render resolution.
	HALF,       // Half of the render resolution.
	QUARTER,    // Quarter of the render resolution.
	EIGHTH,     // Eighth of the render resolution.
}

<*
 Pixel format of a screen buffer.
*>
enum R3DScreenBufferFormat : int
{
	RGBA16F,    // HDR color with alpha.
	RGBA8,      // LDR color with alpha.
	R11G11B10F, // Compact HDR color, alpha reads as 1.
	R16F,       // Single channel, e.g. a mask or a distance.
	RG16F,      // Two channels, e.g. a vector.
	R8,         // Single channel in [0, 1], low precision.
}

// ========================================
// FLAG TYPES
// ========================================

<*
 Options of a screen buffer.
*>
bitstruct R3DScreenBufferFlags : uint
{
	bool mipmaps;   // Mipmaps generated after each write, readable with SampleBufferLod().
	bool nearest;   // Nearest filtering instead of linear, the nearest level too with mipmaps.
}

// ========================================
// PUBLIC API
// ========================================

<*
 Loads a screen shader from a file.

 The shader must define a single entry point:
 `void fragment()`. Any other entry point, such as `vertex()`,
 or any varyings will be ignored.

 @param file_path : `path to the shader source file`
 @return `pointer to the loaded screen shader, or NULL on failure`
*>
extern fn R3DScreenShader* load_screen_shader(ZString file_path) @cname("R3D_LoadScreenShader");

<*
 Loads a screen shader from a source code string in memory.

 The shader must define a single entry point:
 `void fragment()`. Any other entry point, such as `vertex()`,
 or any varyings will be ignored.

 @param code : `null-terminated shader source code`
 @return `pointer to the loaded screen shader, or NULL on failure`
*>
extern fn R3DScreenShader* load_screen_shader_from_memory(ZString code) @cname("R3D_LoadScreenShaderFromMemory");

<*
 Creates an alias of an existing screen shader.

 The alias shares the same compiled program as the original but holds its own
 independent uniform and sampler state. Typical use cases include pre-configuring
 aliases for distinct effects (e.g. different convolution kernels), or running
 the same shader multiple times in a post-process chain with different parameters
 at each pass.

 Uniform and sampler state is copied from the original at the moment this
 function is called, not from the shader source defaults. Any values set
 on the original after compilation but before this call will be reflected
 in the alias; values set afterward will not.

 The alias does not own the program. Always unload all aliases before
 unloading the original, or the alias program references become dangling.

 @param shader : `the original screen shader to alias`
 @return `pointer to the alias, or NULL on failure`
*>
extern fn R3DScreenShader* load_screen_shader_alias(R3DScreenShader* shader) @cname("R3D_LoadScreenShaderAlias");

<*
 Unloads and destroys a screen shader.

 The shader is removed from the chains of all viewports.

 If the shader owns its program shaders (i.e. it was created with load_screen_shader
 or load_screen_shader_from_memory), they are deleted. Aliases created from this
 shader via load_screen_shader_alias must be unloaded beforehand, as they
 share the same programs and will be left with dangling references.

 @param shader : `screen shader to unload, ignored if null`
*>
extern fn void unload_screen_shader(R3DScreenShader* shader) @cname("R3D_UnloadScreenShader");

<*
 Sets a uniform value for the current frame.

 Once a uniform is set, it remains valid for the all frames.
 If an uniform is set multiple times during the same frame,
 the last value defined before end() is used.

 Supported types:
 bool, int, float,
 ivec2, ivec3, ivec4,
 vec2, vec3, vec4,
 mat2, mat3, mat4

 Arrays of these types are supported, 'name' sets
 every element from a tightly packed array,
 'name[i]' sets the element i.

 Matrices are read column by column without
 padding, float[9] for a mat3, float[4] for a mat2.

 Boolean values are read as 4 bytes.

 @param shader : `target screen shader. May be NULL. In that case, the call is ignored and a warning is logged`
 @param name : `name of the uniform; must not be NULL`
 @param value : `pointer to the uniform value; must not be NULL`
*>
extern fn void set_screen_shader_uniform(R3DScreenShader* shader, ZString name, void* value) @cname("R3D_SetScreenShaderUniform");

<*
 Sets a texture sampler for the current frame.

 Once a sampler is set, it remains valid for all frames.
 If a sampler is set multiple times during the same frame,
 the last value defined before end() is used.

 Supported samplers:
 sampler1D, sampler2D, sampler3D, samplerCube

 @param shader : `target screen shader. May be NULL. In that case, the call is ignored and a warning is logged`
 @param name : `name of the sampler uniform; must not be NULL`
 @param texture : `texture to bind to the sampler`
*>
extern fn void set_screen_shader_sampler(R3DScreenShader* shader, ZString name, RLTexture texture) @cname("R3D_SetScreenShaderSampler");

<*
 Sets the screen shader chain of a viewport for a given stage.

 Screen shaders are executed in the order provided, there is no limit
 on their number. Each viewport has its own chains.

 Shader pointers are copied internally, so the original array may be modified
 or freed after the call. null entries are allowed and skipped.

 Calling this function replaces the previous chain for the selected stage.
 To clear a stage, pass `shaders = null` or `count = 0`.

 @param viewport : `viewport to configure, null for the default one`
 @param stage : `screen shader stage to configure`
 @param shaders : `array of pointers to R3DScreenShader objects`
 @param count : `number of shaders in the array`
*>
extern fn void set_screen_shader_chain(R3DViewport* viewport, R3DScreenShaderStage stage, R3DScreenShader** shaders, int count) @cname("R3D_SetScreenShaderChain");

<*
 Sets where a screen shader writes.

 By default (null), a screen shader writes into the scene. With a buffer,
 it writes into this buffer at the buffer resolution, and leaves the scene
 untouched. The written buffer can then be read by the next shaders with
 set_screen_shader_buffer.

 The output belongs to the shader instance, an alias can write elsewhere.

 @param shader : `target screen shader, ignored if null`
 @param buffer : `buffer to write into, null for the scene`
*>
extern fn void set_screen_shader_output(R3DScreenShader* shader, R3DScreenBuffer* buffer) @cname("R3D_SetScreenShaderOutput");

<*
 Binds a screen buffer to a sampler2D of a screen shader.

 Works like set_screen_shader_sampler, the sampler reads the buffer
 of the viewport being rendered. Use the SampleBuffer() and FetchBuffer()
 helpers to read it.

 Reading the buffer the shader writes gives its content before the pass,
 e.g. the previous frame, or the previous pass of an iterative blur.

 @param shader : `target screen shader, ignored if null`
 @param name : `name of a sampler2D uniform; must not be null`
 @param buffer : `buffer to bind, null to unbind`
*>
extern fn void set_screen_shader_buffer(R3DScreenShader* shader, ZString name, R3DScreenBuffer* buffer) @cname("R3D_SetScreenShaderBuffer");

<*
 Creates a screen buffer, a render target for screen shaders.

 A buffer is only a description, each viewport allocates its own texture,
 at its capacity, the first time a pass uses the buffer in this viewport.

 The content is kept until it is written again: reading a buffer before
 writing it in a frame gives the previous frame. It starts at zero, and
 is reset to zero when the render size of the viewport changes.

 @param scale : `resolution relative to the render size`
 @param format : `pixel format`
 @param flags : `options of the buffer, {} for none`
 @return `pointer to the new buffer, or null on failure`
*>
extern fn R3DScreenBuffer* load_screen_buffer(R3DScreenBufferScale scale, R3DScreenBufferFormat format, R3DScreenBufferFlags flags) @cname("R3D_LoadScreenBuffer");

<*
 Unloads a screen buffer.

 Its textures are released in all viewports, and it is unbound
 from all the screen shaders using it as output or input.

 @param buffer : `buffer to unload, ignored if null`
*>
extern fn void unload_screen_buffer(R3DScreenBuffer* buffer) @cname("R3D_UnloadScreenBuffer");
