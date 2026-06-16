# Spatial Camera Automation

These checks are run through environment variables on the Godot main scene:

- `MIRROR_LOVER_PORTAL_TEST=1`: bidirectional portal round-trip and door jitter test.
- `MIRROR_LOVER_CORRIDOR_GARDEN_TEST=1`: corridor to garden and back.
- `MIRROR_LOVER_TREE_OCCLUSION_TEST=1`: starfruit tree occlusion fade and recovery.
- `MIRROR_LOVER_WALL_VISIBILITY_TEST=1`: near wall cutaway visibility route.
- `MIRROR_LOVER_ROUTE_TEST=1`: full route from EarRoom to CremationHallInterior.
- `MIRROR_LOVER_EAR_ROOM_CORRIDOR_CONTINUITY_TEST=1`: EarRoom and RearDormCorridor stay visible and connected through the real doorway.
- `MIRROR_LOVER_GARDEN_PORCH_CONTINUITY_TEST=1`: SmallGarden, Crossroad, and CremationHallEntrance stay visible as one outdoor unit with continuous paving.
- `MIRROR_LOVER_CREMATION_HALL_SPATIAL_UNIT_TEST=1`: entrance buffer, hall work area, furnace, register, table, and side work band exist in one hall unit.
- `MIRROR_LOVER_PORTAL_NO_WHOLE_ROOM_VISIBILITY_SWITCH_TEST=1`: activating each logical room does not hide complete room geometry.
- `MIRROR_LOVER_CAMERA_STATE_ACROSS_THRESHOLD_TEST=1`: yaw, zoom, and pan survive a threshold handoff.
- `MIRROR_LOVER_SINGLE_ACTIVE_CAMERA_TEST=1`: exactly one Camera3D exists and is current.
- `MIRROR_LOVER_DOOR_STATE_AND_VISIBILITY_TEST=1`: the ear-room door state machine toggles visual/collision state while both connected spaces remain visible.
- `MIRROR_LOVER_OCCLUSION_ROTATION_REGRESSION_TEST=1`: rotation changes keep garden cutaway walls hidden and structural/occluder groups intact.

All tests run on `res://scenes/diorama_stage.tscn` with Godot 4.6.3.
