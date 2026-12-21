/* r3d_probe.c3 -- R3D Probe Module.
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
// ENUM TYPES
// ========================================

<*
 How the capture of a probe is updated when it is pushed.

 Whatever the mode, a probe that was never captured is entirely captured first.
*>
enum R3DProbeUpdate : int
{
	NONE,       // Keeps the last capture.
	FULL,       // Captures everything during this frame.
	SLICED,     // Spreads the capture over several frames, one face per frame. Once started, it goes on by itself as long as the probe is pushed.
}

// ========================================
// STRUCT TYPES
// ========================================

<*
 Captures the light around a point, used as ambient light and reflections inside a box.

 The box should match the room or the area seen by the probe. Where several boxes overlap
 the smallest one takes over, so a large probe can cover what is left by more precise ones.
 Elsewhere, the ambient light of the environment is used.
*>
struct R3DProbe
{
	R3DAmbientFlags flags;  // Captured components, set by load_probe() (read only)
	uint handle;            // Internal probe handle (read only)
	Vec3 position;          // Center of the box, in world space
	Quat rotation;          // Orientation of the box (default: identity)
	Vec3 size;              // Full size of the box
	Vec3 capture_offset;    // Offset from the center to the captured point, in the space of the box (default: zero)
	float blend;            // Distance over which the light fades outside of the box (default: 0.5)
	float energy;           // Brightness of the light given to the scene, ignored by the captures (default: 1.0)
	float near_plane;       // Nearest distance seen by the capture (default: 0.05)
	float far_plane;        // Farthest distance seen by the capture (default: 1000.0)
	R3DLayer cull_mask;     // Layers visible to the capture (default: LAYER_ALL)
	int bounces;            // Number of light bounces, each one costs a capture (default: 1)
	bool box_projection;    // Projects the reflections on the box, so that they match the walls of a room (default: true)
	bool interior;          // Leaves the background and the ambient map out of the capture (default: false)
	bool shadows;           // Includes the shadows in the capture (default: true)
}

// ========================================
// PUBLIC API
// ========================================

<*
 Loads a probe, see R3DProbe for the default values of its other settings.

 @param flags : `what the probe captures, a single capture is used for both components`
 @param position : `center of the box, in world space`
 @param size : `full size of the box`
 @return `an invalid probe on failure, see is_probe_valid(). Probes and ambient maps share the same limits: 1024 with illumination, 42 with reflections`
*>
extern fn R3DProbe load_probe(R3DAmbientFlags flags, Vec3 position, Vec3 size) @cname("R3D_LoadProbe");

<*
 Unloads a probe and its captured data.

 @param probe : `probe to unload`
*>
extern fn void unload_probe(R3DProbe probe) @cname("R3D_UnloadProbe");

<*
 Returns whether the probe is loaded.

 @param probe : `probe to check`
 @return `true if the probe is loaded`
*>
extern fn bool is_probe_valid(R3DProbe probe) @cname("R3D_IsProbeValid");
