# Diorama Scene Review Rules

These rules are the baseline for every Godot diorama room.

## Core Rule

Do not judge a room only by whether it technically works. Judge whether the player can immediately read the playable space.

Every room needs a room-specific balance of:

- wall height
- camera size
- camera room-center weight
- exterior wall fade timing
- minimum wall opacity
- cut-rim softness
- room light fade timing

Do not use one global wall/camera profile for every scene.

Room meshes are not a transition tool. Do not use room-level `visible = false` to hide or reveal spaces during movement. Keep the diorama geometry resident and let black ambient light plus room lights create the void.

## Room Profiles

### Narrow Passage

Examples: rear corridor, short connector, stair landing.

- Walls must be low.
- Camera should stay closer to the player.
- Exterior walls should begin fading early.
- Minimum wall opacity should be very low.
- Avoid tall wall-mounted props that become black slabs.

The player must never feel that they are walking inside a black slit.

### Small Room

Examples: branch room, storage room, small side office.

- Walls should be lower than a normal room.
- Camera should not be too centered on the room.
- Wall fade should start early, but not as aggressively as a corridor.
- Interior blockers use dither fade, not character silhouette.

### Standard Room

Examples: Li's room, office, workroom.

- Walls can be medium height.
- Camera can favor the room center, but still leave the player readable.
- Wall fade should be moderate.
- Furniture can carry volume, but tall pieces need dither fade.

### Large Space

Examples: courtyard, large hall.

- Walls should not tower over the playable ground.
- Camera can show more of the whole room.
- Wall fade can happen later and remain slightly more visible.
- The space should feel open, not empty.

## Cut Edge Rule

When an exterior wall fades, show a subtle cut rim or soft shadow band. This keeps the stage-box edge readable and prevents the wall from feeling like it was deleted by a debug toggle.

## Lighting Transition Rule

The world background and ambient light must stay pure black. Room transitions are driven by Light3D energy, not by hiding models.

When the player enters a new room, tween the previous room lights to zero and tween the new room lights to their cached default energy over about 0.5 seconds. Room visuals and light nodes should remain enabled; darkness comes from lack of illumination.

Light tweens must start from current light energy. Do not set an active room to zero before tweening it back up, because that causes a visible flicker at doors.

Each room needs its own visual layer and light cull mask. A room's meshes should only receive that room's lights. The player can receive all room light layers so they remain readable in transition.

## Adjacent Space Preview Rule

Rooms should not end as a pure black hole at every door. Show a readable preview slab of the adjacent space, but do not reveal the full inactive room.

This preview belongs to the current active room. Use dim floor planes, low edge hints, and one small prop at most, so the player can read "there is a place over there" without losing the room-based stage cut.

The preview must respond to movement. When the player is far from the doorway, only a shallow hint is visible. As the player approaches the doorway, the revealed depth and width should gradually increase. The exposed part must feel like a real piece of the neighboring space, not a decorative tile pasted onto the void.

The visual language should favor an art-directed boundary-slab unfold over a literal visibility reveal. Do not make the doorway extrude a narrow tunnel. A wider slab, aligned with the current room edge, should unfold outward from the shared boundary. The doorway keeps a thin threshold or wall-thickness hint first; then the slab floor and side edges extend outward together; only after that should far edges and small props appear.

Preview props and far edges should fade through material alpha. Do not reveal them with hard `visible` threshold switches.

## Entry Unfold Rule

Entering a new room can have a subtle unfold beat only when it does not fight the lighting transition. The default room transition should prioritize light fade and camera continuity over moving or scaling the room model.

Keep this quiet: do not rotate the camera, do not swing the whole world, and do not delay player control. Avoid a self-contained animation that simply plays after the trigger fires.

## Camera Continuity Rule

The CameraRig must not jump to a new room position during a room transition. Room changes update the camera target only. The rig moves from its current real position toward the target through continuous smoothing in `_process`.

Room trigger overlap should resolve by choosing the overlapping room whose center is closest to the player. Do not choose by array order. Use a short switch cooldown to avoid door jitter.

## Failure Cases

Fix the scene if any of these happen:

- The player is squeezed into a black gap.
- A wall or tall prop dominates more screen area than the playable floor.
- A corridor reads as two dark slabs with a thin line between them.
- A wall suddenly disappears with no opacity transition.
- Hidden or faded walls still cast large black shadows.
- A far wall blocks the destination before the player reaches it.
- A whole room pops in or out through `visible` changes.
- A room remains visible in black because of emission instead of lights.
- The camera assigns its position directly during a room transition.
- Lights from one room illuminate another room's meshes.
- A newly active room flashes dark before fading up.
- Door overlap selects rooms by array order.
- A doorway leads into absolute black with no readable hint of the next playable space.
- A doorway preview stays the same size even when the player walks close to it.
- A doorway preview looks like a loose floor sticker instead of part of the next space.
- A doorway preview reveals floor without the door threshold or side-wall thickness growing with it.
- A preview prop appears through a hard `visible` threshold instead of alpha fade.
- A doorway preview looks like a narrow tongue extruded from the door instead of a wider slab aligned to the room boundary.
- A preview slice shows so much of the next room that it feels like the room culling is broken.
- A room entry animation feels like the world is rotating or the player lost control.
- A new room finishes unfolding before the player's entrance movement visually justifies it.
