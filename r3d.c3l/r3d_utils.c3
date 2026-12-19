/* r3d_utils.c3 -- R3D Utility Module.
 *
 * Copyright (c) 2026 Le Juez Victor
 *
 * This software is provided 'as-is', without any express or implied warranty.
 * For conditions of distribution and use, see accompanying LICENSE file.
 */
module r3d;

import std::math;
import raylib6;

// ----------------------------------------
// UTILS: Default Texture Retrieval Functions
// ----------------------------------------

<*
 Retrieves a default white texture.

 This texture is fully white (1,1,1,1), useful for default material properties.

 @return `a white texture`
*>
extern fn RLTexture2D get_texture_white() @cname("R3D_GetTextureWhite");

<*
 Retrieves a default black texture.

 This texture is fully black (0,0,0,1), useful for masking or default values.

 @return `a black texture`
*>
extern fn RLTexture2D get_texture_black() @cname("R3D_GetTextureBlack");

<*
 Retrieves a default normal map texture.

 This texture represents a neutral normal map (0.5, 0.5, 1.0), which applies no normal variation.

 @return `a neutral normal texture`
*>
extern fn RLTexture2D get_texture_normal() @cname("R3D_GetTextureNormal");

// ----------------------------------------
// UTILS: Render Texture Retrieval Functions
// ----------------------------------------

<*
 Retrieves the buffer containing the scene's albedo.

 This texture is an RGB10_A2 texture containing the linear albedo
 of the opaque surfaces, the alpha channel is unused.

 Only opaque surfaces and decals write it, it is zero on the background.

 The texture has the size of the viewport capacity, only the part
 matching the last render size is valid.

 The format field is set to R8G8B8A8, raylib has no RGB10_A2 format.

 @param viewport : `viewport to get the buffer from, null for the default one`
 @return `the albedo buffer texture`
*>
extern fn RLTexture2D get_buffer_albedo(R3DViewport* viewport) @cname("R3D_GetBufferAlbedo");

<*
 Retrieves the buffer containing the scene's normal data.

 This texture stores octahedral-compressed world space normals
 using two 16-bit per-channel RG components.

 You can find the decoding functions in 'shaders/include/lib/math.glsl'.

 Only opaque surfaces and decals write it, it is zero on the background.

 The texture has the size of the viewport capacity, only the part
 matching the last render size is valid.

 @param viewport : `viewport to get the buffer from, null for the default one`
 @return `the normal buffer texture`
*>
extern fn RLTexture2D get_buffer_normal(R3DViewport* viewport) @cname("R3D_GetBufferNormal");

<*
 Retrieves the buffer containing the scene's material properties.

 This texture is an RGBA8 texture containing the occlusion (R),
 the roughness (G), the metalness (B) and the specular (A)
 of the opaque surfaces.

 Only opaque surfaces and decals write it, it is zero on the background.

 The texture has the size of the viewport capacity, only the part
 matching the last render size is valid.

 @param viewport : `viewport to get the buffer from, null for the default one`
 @return `the ORM buffer texture`
*>
extern fn RLTexture2D get_buffer_orm(R3DViewport* viewport) @cname("R3D_GetBufferORM");

<*
 Retrieves the final depth buffer.

 This texture is an R16F texture containing the linear depth,
 the distance from the camera along the view axis, between
 the near and far clipping planes.

 The texture is intended for post-processing effects outside of R3D
 that require access to linear depth information.

 The texture has the size of the viewport capacity, only the part
 matching the last render size is valid.

 @param viewport : `viewport to get the buffer from, null for the default one`
 @return `the final depth buffer texture (R16F, linear depth)`
*>
extern fn RLTexture2D get_buffer_depth(R3DViewport* viewport) @cname("R3D_GetBufferDepth");

<*
 Retrieves the buffer containing the motion of each pixel since the previous frame.

 This texture is an RG16F texture containing the motion in screen UV,
 the position of a pixel on the previous frame is its UV minus its velocity.
 It is rendered with TAA, or when enabled with set_velocity_enabled().

 Only opaque surfaces write it, the other pixels hold 65504 and only move
 with the camera, their motion can be found from their depth and the camera matrices.

 The texture has the size of the viewport capacity, only the part
 matching the last render size is valid.

 The format field is set to R32, raylib has no RG16F format.

 @param viewport : `viewport to get the buffer from, null for the default one`
 @return `the velocity buffer texture, with an id of 0 if the last render did not produce it`
*>
extern fn RLTexture2D get_buffer_velocity(R3DViewport* viewport) @cname("R3D_GetBufferVelocity");

// ----------------------------------------
// UTILS: Camera Matrices Retrieval Functions
// ----------------------------------------

<*
 Retrieves the view matrix.

 This matrix represents the camera's transformation from world space to view space.
 It is updated at the last call to begin().

 @return `the current view matrix`
*>
extern fn Mat4 get_matrix_view() @cname("R3D_GetMatrixView");

<*
 Retrieves the inverse view matrix.

 This matrix transforms coordinates from view space back to world space.
 It is updated at the last call to begin().

 @return `the current inverse view matrix`
*>
extern fn Mat4 get_matrix_inv_view() @cname("R3D_GetMatrixInvView");

<*
 Retrieves the projection matrix.

 This matrix defines the transformation from view space to clip space.
 It is updated at the last call to begin().

 @return `the current projection matrix`
*>
extern fn Mat4 get_matrix_projection() @cname("R3D_GetMatrixProjection");

<*
 Retrieves the inverse projection matrix.

 This matrix transforms coordinates from clip space back to view space.
 It is updated at the last call to begin().

 @return `the current inverse projection matrix`
*>
extern fn Mat4 get_matrix_inv_projection() @cname("R3D_GetMatrixInvProjection");

<*
 Retrieves the view-projection matrix.

 This matrix represents the transformation from world space to clip space.
 It is updated at the last call to begin().

 @return `the current view-projection matrix`
*>
extern fn Mat4 get_matrix_view_projection() @cname("R3D_GetMatrixViewProjection");
