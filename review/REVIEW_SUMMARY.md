# MirrorLover Spatial Camera Review

## Summary

This build replaces instant room-trigger camera switching with a three-layer spatial presentation system:

- Room topology keeps the six existing physical graybox rooms and their collision/trigger responsibilities.
- RoomPortal3D owns bidirectional portal crossing state, signed distance, hysteresis, settled room handoff, and blend values.
- ShotDirector owns active shot selection, portal camera blending, movement look-ahead, dead-zone follow, room visibility, cutaway walls, light ratios, and tree occlusion fading.

No new rooms, story beats, interactions, or art direction were added. The current continuous 3D graybox is preserved.

## Room / Shot Mapping

- EarRoom -> Shot_EarRoom
- RearDormCorridor -> Shot_RearCorridor
- SmallGarden -> Shot_SmallGarden
- Crossroad -> Shot_CremationApproach
- CremationHallEntrance -> Shot_CremationApproach
- CremationHallInterior -> Shot_CremationHall

Crossroad and CremationHallEntrance share Shot_CremationApproach, so that transition no longer performs a full camera swap.

## Portals

Implemented five bidirectional portals:

- Portal_EarRoom_Corridor
- Portal_Corridor_Garden
- Portal_Garden_Crossroad
- Portal_Crossroad_CremationEntrance
- Portal_CremationEntrance_Hall

Each portal reports SETTLED_A, APPROACHING_FROM_A, CROSSING_A_TO_B, SETTLED_B, APPROACHING_FROM_B, and CROSSING_B_TO_A. The strict portal test verifies final SETTLED_A/B and blend 0/1 across 40 cases.

## Occlusion And Walls

The starfruit tree is split into StarfruitTree/Trunk/FarCanopy/NearCanopy/LowBranches plus TreeCollision. NearCanopy and LowBranches are camera_occluder participants and fade smoothly while Trunk/FarCanopy/TreeCollision remain present.

Wall visuals are grouped as main, transition, and cutaway wall lists per room. Current-room cutaway walls are hidden during normal shots and portal blends while collision bodies remain intact.

## Debug UI

Debug UI now shows Current Room, Active Shot, Active Portal, Portal State, Room A/B, Signed Distance, Blend T, Movement Direction, Look Ahead Offset, Dead Zone State, Camera Control Owner, Occluder Count/Names, and Hall State. F5/F7/F8/F9 toggles expose portal, collision, shot/dead-zone, and overview debug views.

## Test Results

All logs are in review/TEST_RESULTS.

- portal_round_trip_test.log: PASS, 40 cases.
- corridor_garden_return_test.log: PASS.
- tree_occlusion_test.log: PASS, NearCanopy/LowBranches fade to alpha 0.30 and recover.
- wall_visibility_test.log: PASS.
- full_route_test.log: PASS.
- capture_screenshots.log: 14 screenshots saved.
- video logs: 4 real movement recordings saved and converted to MP4.

## Media

Screenshots are in review/SCREENSHOTS. Videos are in review/VIDEOS:

- 01_full_route_45s.mp4
- 02_garden_return_25s.mp4
- 03_tree_occlusion.mp4
- 04_wall_occlusion.mp4

## Environment

- Godot version: 4.6.3 stable
- Main scene: res://scenes/diorama_stage.tscn
- Project file: project.godot

## How To Run

Startup check:

```powershell
& "$env:USERPROFILE\Documents\Godot_4.6.3\Godot_v4.6.3-stable_win64_console.exe" --headless --path "C:\Users\Administrator\Documents\镜中情人\MIRRORLOVER" --scene "res://scenes/diorama_stage.tscn" --quit-after 120
```

Example automated test:

```powershell
$env:MIRROR_LOVER_PORTAL_TEST='1'
& "$env:USERPROFILE\Documents\Godot_4.6.3\Godot_v4.6.3-stable_win64_console.exe" --headless --path "C:\Users\Administrator\Documents\镜中情人\MIRRORLOVER" --scene "res://scenes/diorama_stage.tscn" --quit-after 12000
```

## Known Remaining Notes

This remains a procedural graybox review build. Occlusion fading is tuned for the current generated meshes and camera angle; future authored art should keep NearCanopy/LowBranches or equivalent foreground pieces in camera_occluder.
