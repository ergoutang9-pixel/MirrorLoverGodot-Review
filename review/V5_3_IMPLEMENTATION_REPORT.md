# V5.3 Continuous Architecture Graybox Report

## Scope

This build keeps the v5.2 camera, Portal, lighting continuity, and interaction fixes, then reorganizes the prologue graybox around structural architecture instead of independent room platforms.

## Modified Files

- `scripts/diorama_stage.gd`
- `scripts/diorama_camera_rig.gd`
- `scripts/diorama_room.gd`
- `scripts/door_state_3d.gd`
- `scripts/shot_director.gd`

## Structural Changes

- Added root layers: `Architecture`, `Zones`, `Interactions`, `NPCs`, `StoryTriggers`, and `CameraSystem`.
- `Zones` now contains logical `DioramaRoom` nodes named as `*Zone`; zone floor/wall groups no longer own structural meshes.
- `Architecture/Unit_A_DormWing` owns the ear room, shared dorm rear wall, rear corridor floor, corridor railing, and fixed structural collisions.
- `Architecture/Unit_B_CourtyardApproach` owns courtyard floor pieces, west old wall, office back wall, dogleg path, and courtyard boundary collisions.
- `Architecture/Unit_C_CremationBuilding` owns the porch apron, hall doorway, cremation hall shell, functional furnace wall, and functional floor slabs.
- `Architecture/SharedThresholds` owns shared doorway/threshold details that should remain visible as structural cuts.

## Removed Legacy Platform Pattern

These old platform/preview structures are no longer generated:

- `Garden_StoneFloor`
- `Crossroad_TurnFloor`
- `Crossroad_GardenToPorch_ContinuousPaving`
- `CremationEntrance_PorchFloor`
- `CremationEntrance_CrossroadPavingOverlap`
- `CremationHall_Floor`
- `CremationHall_EntryBufferFloor`
- `CremationHall_SideWorkBandFloor`
- `PreviousAdjacent`
- `NextAdjacent`
- obsolete preview nodes such as `GardenExitPreview_Floor`, `EntranceDoorframePreview`, `HallFirstLayerFloor`, and `FurnaceCornerPreview`

## Shared Boundary Owners

- Ear room to rear corridor shared wall: `Unit_A_DormWing`.
- Ear room door lintel/threshold/door state: `SharedThresholds/Unit_A_EarRoomDoor`.
- Corridor to courtyard exit beam: `SharedThresholds/Unit_A_CorridorGardenThreshold`.
- Courtyard to dogleg threshold: `SharedThresholds/Unit_B_CourtyardGates`.
- Dogleg to cremation porch approach piers: `SharedThresholds/Unit_B_DoglegToCremation`.
- Porch to cremation hall doorway: `SharedThresholds/Unit_C_OuterDoorway` and `SharedThresholds/Unit_C_HallDoorway`.

## Door, Camera, Cutaway, Lighting

- Ear room door now uses `DoorRoot -> DoorPivot -> DoorLeafMesh + DoorCollision`; door tween rotates the pivot instead of rotating leaf/collision around their own centers.
- Logic zone changes now use `set_logic_zone_context(..., preserve_camera_state = true)` and preserve focus anchor, yaw, zoom, and camera velocity.
- Exploration focus no longer blends toward room center; it uses player position, movement lead, and composition hint.
- Yaw/zoom limits are now based on spatial units rather than individual rooms.
- Cutaway fading uses explicit wall groups such as `near_wall_yaw_*`, `far_wall`, `foreground_occluder`, `door_threshold`, and `structural_always_visible`.
- Fade materials are cached and reused instead of creating a fresh `StandardMaterial3D` every frame.
- Immediate `DioramaRoom.set_light_ratio()` now applies energy directly and keeps the lights root visible.

## Connection Notes

- Ear room to corridor remains continuous at the shared door threshold around `x=-8.60, z=-2.45`.
- Corridor to courtyard remains continuous around `x=0.24, z=0.58`.
- Courtyard to dogleg remains continuous around `x=6.20, z=3.45`.
- Dogleg to porch remains continuous around `x=9.60, z=3.05`.
- Porch to hall remains continuous around `x=11.66, z=3.05`.
- Full round-trip route from ear room to furnace and back passed without camera jumps or route failure.

## Verification

Passed in Godot 4.6.3 console with explicit `--log-file`:

- `MIRROR_LOVER_ARCHITECTURE_LAYER_TEST`
- `MIRROR_LOVER_UNIT_A_STRUCTURE_TEST`
- `MIRROR_LOVER_UNIT_B_STRUCTURE_TEST`
- `MIRROR_LOVER_UNIT_C_STRUCTURE_TEST`
- `MIRROR_LOVER_CAMERA_FOCUS_PRESERVE_TEST`
- `MIRROR_LOVER_CUTAWAY_MATERIAL_CACHE_TEST`
- `MIRROR_LOVER_LIGHT_RATIO_IMMEDIATE_TEST`
- `MIRROR_LOVER_SAME_UNIT_PORTAL_LOGIC_ONLY_TEST`
- `MIRROR_LOVER_INTERIOR_CAMERA_POLICY_TEST`
- `MIRROR_LOVER_DYNAMIC_OCCLUSION_ROTATION_TEST`
- `MIRROR_LOVER_ADJACENT_PREVIEW_DISABLED_TEST`
- `MIRROR_LOVER_DOOR_INTERACTION_COLLISION_TEST`
- `MIRROR_LOVER_LIGHTING_CONTINUITY_TEST`
- `MIRROR_LOVER_SPATIAL_CONNECTION_TEST`
- `MIRROR_LOVER_CAMERA_STATE_ACROSS_THRESHOLD_TEST`
- `MIRROR_LOVER_SINGLE_ACTIVE_CAMERA_TEST`
- `MIRROR_LOVER_DOOR_STATE_AND_VISIBILITY_TEST`
- `MIRROR_LOVER_GARDEN_PORCH_CONTINUITY_TEST`
- `MIRROR_LOVER_CREMATION_HALL_SPATIAL_UNIT_TEST`
- `MIRROR_LOVER_ROUND_TRIP_REGRESSION_TEST`

## Known Limits

- Headless screenshot export cannot capture viewport textures with the dummy renderer in this environment; `_update_capture()` now fails cleanly with `CAPTURE_FAIL no_viewport_texture` instead of throwing repeated script errors.
- This is still a graybox. It validates structure ownership and route continuity, not final art readability.
- The old capture preset names that include the word `Preview` are legacy review labels only; the actual preview mesh generation path has been removed.
