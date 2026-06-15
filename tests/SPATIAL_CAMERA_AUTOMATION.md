# Spatial Camera Automation

These checks are run through environment variables on the Godot main scene:

- `MIRROR_LOVER_PORTAL_TEST=1`: bidirectional portal round-trip and door jitter test.
- `MIRROR_LOVER_CORRIDOR_GARDEN_TEST=1`: corridor to garden and back.
- `MIRROR_LOVER_TREE_OCCLUSION_TEST=1`: starfruit tree occlusion fade and recovery.
- `MIRROR_LOVER_WALL_VISIBILITY_TEST=1`: near wall cutaway visibility route.
- `MIRROR_LOVER_ROUTE_TEST=1`: full route from EarRoom to CremationHallInterior.

All tests run on `res://scenes/diorama_stage.tscn` with Godot 4.6.3.
