/* r3d_draw.c3 -- R3D Draw Module.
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
// C3 MACROS
// ========================================

<*
 Begins a rendering session using the given raylib camera, then calls [block].
 Rendering will end after [block] has finished.

 The camera is converted internally to an R3DCamera.
*>
macro void @rendering(RLCamera3D camera ;@body)
{
	begin(camera);
	defer end();
	@body();
}

<*
 Begins a rendering session using the given R3D camera, then calls [block].
 Rendering will end after [block] has finished.

 This entry point provides access to R3D-specific camera features such as
 layer masks, custom near/far clipping planes and quaternion-based orientation.
*>
macro void @rendering_ex(R3DCamera camera ;@body)
{
	begin_ex(camera);
	defer end();
	@body();
}

<*
 Begins a rendering session with full control over the output, then calls [block].
 Rendering will end after [block] has finished.

 The scene is rendered into the given viewport (null for the default one), then
 presented into `output_rect` of `target` (zero-initialized for the default framebuffer,
 zero width or height for the whole target).
*>
macro void @rendering_pro(R3DViewport* viewport, R3DCamera camera, RLRenderTexture target, RLRectangle output_rect ;@body)
{
	begin_pro(viewport, camera, target, output_rect);
	defer end();
	@body();
}

<*
 Begins the capture of probes outside of a frame, then calls [block].
 The probes are captured after [block] has finished.

 Push them with R3DProbeUpdate.NONE afterwards to use them in a frame.

 @param env : `environment to capture (background, ambient and fog), null for the default viewport's one`
 @param probes : `probes to capture, they also light each other`
*>
macro void @capturing_probes(R3DEnvironment* env, R3DProbe[] probes ;@body)
{
	begin_probes(env, probes.ptr, (int)probes.len);
	defer end_probes();
	@body();
}

<*
 Begins a cluster of draw calls, then calls [block].
 The cluster will end after [block] has finished.

 All draw calls submitted in [block] are first tested against the cluster AABB.
 If the cluster fails the scene/shadow frustum test, none of the contained
 objects are tested or drawn.

 Clusters can be nested: a cluster is only tested when its parent is visible.
 Instanced draws have no bounds of their own, a cluster is the way to cull them.

 @param aabb : `world space bounds of the cluster, a zero AABB is never culled`
*>
macro void @cluster(RLBoundingBox aabb ;@body)
{
	begin_cluster(aabb);
	defer end_cluster();
	@body();
}

// ========================================
// PUBLIC API
// ========================================

<*
 Begins a rendering session using the given raylib camera.

 Rendering output is directed to the default framebuffer.

 The given Camera3D is converted internally to an R3DCamera. Since raylib
 cameras do not store near/far clipping planes, the converted camera uses the
 current rlgl culling distances for those values.

 @param camera : `camera used to render the scene`
*>
extern fn void begin(RLCamera3D camera) @cname("R3D_Begin");

<*
 Begins a rendering session using an R3D camera.

 Rendering output is directed to the default framebuffer.

 This entry point provides access to R3D-specific camera features such as
 layer masks, custom near/far clipping planes and quaternion-based orientation.

 @param camera : `camera used to render the scene`
*>
extern fn void begin_ex(R3DCamera camera) @cname("R3D_BeginEx");

<*
 Begins a rendering session with full control over the output.

 The camera is used as-is, including its near/far clipping planes and layer mask.

 The scene is rendered into the given viewport, at a render size derived from
 the output rectangle and the viewport settings, then presented into
 `output_rect` of `target` during end().

 @param viewport : `viewport to render with, null for the default one`
 @param camera : `camera used to render the scene`
 @param target : `render target, zero-initialized for the default framebuffer`
 @param output_rect : `area of the target to present into (top-left origin), zero width or height for the whole target`
*>
extern fn void begin_pro(R3DViewport* viewport, R3DCamera camera, RLRenderTexture target, RLRectangle output_rect) @cname("R3D_BeginPro");

<*
 Ends the current rendering session.

 This function is the one that actually performs the full
 rendering of the described scene. It carries out culling,
 sorting, shadow rendering, scene rendering, and screen /
 post-processing effects.
*>
extern fn void end() @cname("R3D_End");

<*
 Begins the capture of probes outside of a frame, to bake static ones in advance.

 Submit the lights and draw calls to capture between begin_probes() and end_probes(),
 then push the probes with R3DProbeUpdate.NONE to use them in a frame.

 Directional shadows are rendered around each probe, within the range of the light.

 @param env : `environment to capture (background, ambient and fog), null for the default viewport's one`
 @param probes : `probes to capture, they also light each other`
 @param count : `number of probes`
*>
extern fn void begin_probes(R3DEnvironment* env, R3DProbe* probes, int count) @cname("R3D_BeginProbes");

<*
 Captures the probes given to begin_probes().
*>
extern fn void end_probes() @cname("R3D_EndProbes");

<*
 Begins a cluster of draw calls.

 All draw calls submitted until the matching end_cluster() are first
 tested against the cluster AABB. If the cluster fails the scene/shadow
 frustum test, none of the contained objects are tested or drawn.

 Clusters can be nested: a cluster is only tested when its parent is
 visible, so a hierarchy culls large parts of a scene in a few tests.
 Instanced draws have no bounds of their own, a cluster is the way to cull them.

 @param aabb : `world space bounds of the cluster, a zero AABB is never culled`
*>
extern fn void begin_cluster(RLBoundingBox aabb) @cname("R3D_BeginCluster");

<*
 Ends the current cluster.

 The following draw calls belong to the parent cluster, if any.
*>
extern fn void end_cluster() @cname("R3D_EndCluster");

<*
 Queues a light to be rendered for the current frame, without shadows.

 The light is submitted for rendering during end(), and must be pushed
 again on every frame between begin() and end() to remain visible.

 @param light : `the light data to submit (see R3DLight)`
*>
extern fn void push_light(R3DLight light) @cname("R3D_PushLight");

<*
 Queues a light to be rendered for the current frame, with an associated shadow map.

 The light is submitted for rendering during end(), and must be pushed
 again on every frame between begin() and end() to remain visible.

 The shadow map is rendered again when update_shadow is true, and the first time it is pushed,
 so static lights can always pass false. If the light is out of view, the update waits
 until it is visible again (except for directional lights), so there is no need to check it.

 @param light : `the light data to submit (see R3DLight)`
 @param map : `the shadow map to associate with this light for this frame`
 @param update_shadow : `whether the shadow map should be re-rendered this frame. If false, the previously rendered content is reused instead`
*>
extern fn void push_light_ex(R3DLight light, R3DShadowMap map, bool update_shadow) @cname("R3D_PushLightEx");

<*
 Queues a probe to light the current frame.

 Must be pushed again on every frame between begin() and end() to remain active.

 The requested update is done even if the probe is off-screen. The other probes pushed in
 the frame light the capture, as long as they have already been captured themselves.

 Static probes can also be captured in advance, see begin_probes().

 @param probe : `the probe data to submit (see R3DProbe)`
 @param update : `how its capture is updated. With NONE a static probe is captured once, when it is pushed for the first time`
*>
extern fn void push_probe(R3DProbe probe, R3DProbeUpdate update) @cname("R3D_PushProbe");

<*
 Identifies the object of the next draw command, for its motion.

 When the velocity is rendered (TAA or set_velocity_enabled()), the motion of an object is found by comparing its transform
 with the one drawn with the same key on the previous frame. Without a key, the transform is
 assumed unchanged, which suits static objects. Skinning and instance buffers move by themselves.

 The key applies to the next draw_*() call only, 0 means no key.
 A key must be unique among the draws of a frame, the address of the object is a natural choice.
 Ignored when the velocity is not rendered.

 @param key : `identifier of the object, stable from frame to frame`
*>
extern fn void set_motion_key(ulong key) @cname("R3D_SetMotionKey");

<*
 Queues a mesh draw command with position and uniform scale.

 The command is executed during end().

 @param mesh : `mesh to draw`
 @param material : `material to apply`
 @param position : `world-space position`
 @param scale : `uniform scale`
*>
extern fn void draw_mesh(R3DMesh mesh, R3DMaterial material, Vec3 position, float scale) @cname("R3D_DrawMesh");

<*
 Queues a mesh draw command with position, rotation and non-uniform scale.

 The command is executed during end().

 @param mesh : `mesh to draw`
 @param material : `material to apply`
 @param position : `world-space position`
 @param rotation : `orientation`
 @param scale : `non-uniform scale`
*>
extern fn void draw_mesh_ex(R3DMesh mesh, R3DMaterial material, Vec3 position, Quat rotation, Vec3 scale) @cname("R3D_DrawMeshEx");

<*
 Queues a mesh draw command using a full transform matrix.

 The command is executed during end().

 @param mesh : `mesh to draw`
 @param material : `material to apply`
 @param transform : `full transform matrix`
*>
extern fn void draw_mesh_pro(R3DMesh mesh, R3DMaterial material, Mat4 transform) @cname("R3D_DrawMeshPro");

<*
 Queues an instanced mesh draw command.

 Draws multiple instances using the provided instance buffer.
 Does nothing if the number of instances is <= 0.

 The command is executed during end().

 @param mesh : `mesh to draw`
 @param material : `material to apply`
 @param instances : `instance buffer`
 @param count : `number of instances to draw`
*>
extern fn void draw_mesh_instanced(R3DMesh mesh, R3DMaterial material, R3DInstanceBuffer instances, int count) @cname("R3D_DrawMeshInstanced");

<*
 Queues an instanced mesh draw command with an instance range.

 Draws 'count' instances starting at 'offset' in the instance buffer.
 Both 'offset' and 'count' are clamped to stay within [0, instances.capacity]:
   - offset is clamped to [0, capacity]
   - count is clamped to [0, capacity - offset]
 Does nothing if the resulting count is <= 0.

 The command is executed during end().

 @param mesh : `mesh to draw`
 @param material : `material to apply`
 @param instances : `instance buffer`
 @param offset : `starting offset in the instance buffer`
 @param count : `number of instances to draw`
*>
extern fn void draw_mesh_instanced_ex(R3DMesh mesh, R3DMaterial material, R3DInstanceBuffer instances, int offset, int count) @cname("R3D_DrawMeshInstancedEx");

<*
 Queues an instanced mesh draw command with an instance range and an additional transform.

 Draws 'count' instances starting at 'offset' in the instance buffer.
 Both 'offset' and 'count' are clamped to stay within [0, instances.capacity]:
   - offset is clamped to [0, capacity]
   - count is clamped to [0, capacity - offset]
 Does nothing if the resulting count is <= 0.
 The transform is applied to all instances.

 The command is executed during end().

 @param mesh : `mesh to draw`
 @param material : `material to apply`
 @param instances : `instance buffer`
 @param offset : `starting offset in the instance buffer`
 @param count : `number of instances to draw`
 @param transform : `transform applied to all instances`
*>
extern fn void draw_mesh_instanced_pro(R3DMesh mesh, R3DMaterial material, R3DInstanceBuffer instances, int offset, int count, Mat4 transform) @cname("R3D_DrawMeshInstancedPro");

<*
 Queues a model draw command with position and uniform scale.

 The command is executed during end().

 @param model : `model to draw`
 @param position : `world-space position`
 @param scale : `uniform scale`
*>
extern fn void draw_model(R3DModel model, Vec3 position, float scale) @cname("R3D_DrawModel");

<*
 Queues a model draw command with position, rotation and non-uniform scale.

 The command is executed during end().

 @param model : `model to draw`
 @param position : `world-space position`
 @param rotation : `orientation`
 @param scale : `non-uniform scale`
*>
extern fn void draw_model_ex(R3DModel model, Vec3 position, Quat rotation, Vec3 scale) @cname("R3D_DrawModelEx");

<*
 Queues a model draw command using a full transform matrix.

 The command is executed during end().

 @param model : `model to draw`
 @param transform : `full transform matrix`
*>
extern fn void draw_model_pro(R3DModel model, Mat4 transform) @cname("R3D_DrawModelPro");

<*
 Queues an instanced model draw command.

 Draws multiple instances using the provided instance buffer.
 Does nothing if the number of instances is <= 0.

 The command is executed during end().

 @param model : `model to draw`
 @param instances : `instance buffer`
 @param count : `number of instances to draw`
*>
extern fn void draw_model_instanced(R3DModel model, R3DInstanceBuffer instances, int count) @cname("R3D_DrawModelInstanced");

<*
 Queues an instanced model draw command with an instance range.

 Draws 'count' instances starting at 'offset' in the instance buffer.
 Both 'offset' and 'count' are clamped to stay within [0, instances.capacity]:
   - offset is clamped to [0, capacity]
   - count is clamped to [0, capacity - offset]
 Does nothing if the resulting count is <= 0.

 The command is executed during end().

 @param model : `model to draw`
 @param instances : `instance buffer`
 @param offset : `starting offset in the instance buffer`
 @param count : `number of instances to draw`
*>
extern fn void draw_model_instanced_ex(R3DModel model, R3DInstanceBuffer instances, int offset, int count) @cname("R3D_DrawModelInstancedEx");

<*
 Queues an instanced model draw command with an instance range and an additional transform.

 Draws 'count' instances starting at 'offset' in the instance buffer.
 Both 'offset' and 'count' are clamped to stay within [0, instances.capacity]:
   - offset is clamped to [0, capacity]
   - count is clamped to [0, capacity - offset]
 Does nothing if the resulting count is <= 0.
 The transform is applied to all instances.

 The command is executed during end().

 @param model : `model to draw`
 @param instances : `instance buffer`
 @param offset : `starting offset in the instance buffer`
 @param count : `number of instances to draw`
 @param transform : `transform applied to all instances`
*>
extern fn void draw_model_instanced_pro(R3DModel model, R3DInstanceBuffer instances, int offset, int count, Mat4 transform) @cname("R3D_DrawModelInstancedPro");

<*
 Queues an animated model draw command.

 Uses the provided animation player to compute the pose.

 The command is executed during end().

 @param model : `model to draw`
 @param player : `animation player providing the pose`
 @param position : `world-space position`
 @param scale : `uniform scale`
*>
extern fn void draw_animated_model(R3DModel model, R3DAnimationPlayer player, Vec3 position, float scale) @cname("R3D_DrawAnimatedModel");

<*
 Queues an animated model draw command with position, rotation and non-uniform scale.

 Uses the provided animation player to compute the pose.

 The command is executed during end().

 @param model : `model to draw`
 @param player : `animation player providing the pose`
 @param position : `world-space position`
 @param rotation : `orientation`
 @param scale : `non-uniform scale`
*>
extern fn void draw_animated_model_ex(R3DModel model, R3DAnimationPlayer player, Vec3 position, Quat rotation, Vec3 scale) @cname("R3D_DrawAnimatedModelEx");

<*
 Queues an animated model draw command using a full transform matrix.

 The command is executed during end().

 @param model : `model to draw`
 @param player : `animation player providing the pose`
 @param transform : `full transform matrix`
*>
extern fn void draw_animated_model_pro(R3DModel model, R3DAnimationPlayer player, Mat4 transform) @cname("R3D_DrawAnimatedModelPro");

<*
 Queues an instanced animated model draw command.

 Draws multiple animated instances using the provided instance buffer.
 Does nothing if the number of instances is <= 0.

 The command is executed during end().

 @param model : `model to draw`
 @param player : `animation player providing the pose`
 @param instances : `instance buffer`
 @param count : `number of instances to draw`
*>
extern fn void draw_animated_model_instanced(R3DModel model, R3DAnimationPlayer player, R3DInstanceBuffer instances, int count) @cname("R3D_DrawAnimatedModelInstanced");

<*
 Queues an instanced animated model draw command with an instance range.

 Draws 'count' animated instances starting at 'offset' in the instance buffer.
 Both 'offset' and 'count' are clamped to stay within [0, instances.capacity]:
   - offset is clamped to [0, capacity]
   - count is clamped to [0, capacity - offset]
 Does nothing if the resulting count is <= 0.

 The command is executed during end().

 @param model : `model to draw`
 @param player : `animation player providing the pose`
 @param instances : `instance buffer`
 @param offset : `starting offset in the instance buffer`
 @param count : `number of instances to draw`
*>
extern fn void draw_animated_model_instanced_ex(R3DModel model, R3DAnimationPlayer player, R3DInstanceBuffer instances, int offset, int count) @cname("R3D_DrawAnimatedModelInstancedEx");

<*
 Queues an instanced animated model draw command with an instance range and an additional transform.

 Draws 'count' animated instances starting at 'offset' in the instance buffer.
 Both 'offset' and 'count' are clamped to stay within [0, instances.capacity]:
   - offset is clamped to [0, capacity]
   - count is clamped to [0, capacity - offset]
 Does nothing if the resulting count is <= 0.
 The transform is applied to all instances.

 The command is executed during end().

 @param model : `model to draw`
 @param player : `animation player providing the pose`
 @param instances : `instance buffer`
 @param offset : `starting offset in the instance buffer`
 @param count : `number of instances to draw`
 @param transform : `transform applied to all instances`
*>
extern fn void draw_animated_model_instanced_pro(R3DModel model, R3DAnimationPlayer player, R3DInstanceBuffer instances, int offset, int count, Mat4 transform) @cname("R3D_DrawAnimatedModelInstancedPro");

<*
 Queues a decal draw command with position and uniform scale.

 The command is executed during end().

 @param decal : `decal to draw`
 @param position : `world-space position`
 @param scale : `uniform scale`
*>
extern fn void draw_decal(R3DDecal decal, Vec3 position, float scale) @cname("R3D_DrawDecal");

<*
 Queues a decal draw command with position, rotation and non-uniform scale.

 The command is executed during end().

 @param decal : `decal to draw`
 @param position : `world-space position`
 @param rotation : `orientation`
 @param scale : `non-uniform scale`
*>
extern fn void draw_decal_ex(R3DDecal decal, Vec3 position, Quat rotation, Vec3 scale) @cname("R3D_DrawDecalEx");

<*
 Queues a decal draw command using a full transform matrix.

 The command is executed during end().

 @param decal : `decal to draw`
 @param transform : `full transform matrix`
*>
extern fn void draw_decal_pro(R3DDecal decal, Mat4 transform) @cname("R3D_DrawDecalPro");

<*
 Queues an instanced decal draw command.

 Draws multiple instances using the provided instance buffer.
 Does nothing if the number of instances is <= 0.

 The command is executed during end().

 @param decal : `decal to draw`
 @param instances : `instance buffer`
 @param count : `number of instances to draw`
*>
extern fn void draw_decal_instanced(R3DDecal decal, R3DInstanceBuffer instances, int count) @cname("R3D_DrawDecalInstanced");

<*
 Queues an instanced decal draw command with an instance range.

 Draws 'count' instances starting at 'offset' in the instance buffer.
 Both 'offset' and 'count' are clamped to stay within [0, instances.capacity]:
   - offset is clamped to [0, capacity]
   - count is clamped to [0, capacity - offset]
 Does nothing if the resulting count is <= 0.

 The command is executed during end().

 @param decal : `decal to draw`
 @param instances : `instance buffer`
 @param offset : `starting offset in the instance buffer`
 @param count : `number of instances to draw`
*>
extern fn void draw_decal_instanced_ex(R3DDecal decal, R3DInstanceBuffer instances, int offset, int count) @cname("R3D_DrawDecalInstancedEx");

<*
 Queues an instanced decal draw command with an instance range and an additional transform.

 Draws 'count' instances starting at 'offset' in the instance buffer.
 Both 'offset' and 'count' are clamped to stay within [0, instances.capacity]:
   - offset is clamped to [0, capacity]
   - count is clamped to [0, capacity - offset]
 Does nothing if the resulting count is <= 0.
 The transform is applied to all instances.

 The command is executed during end().

 @param decal : `decal to draw`
 @param instances : `instance buffer`
 @param offset : `starting offset in the instance buffer`
 @param count : `number of instances to draw`
 @param transform : `transform applied to all instances`
*>
extern fn void draw_decal_instanced_pro(R3DDecal decal, R3DInstanceBuffer instances, int offset, int count, Mat4 transform) @cname("R3D_DrawDecalInstancedPro");
