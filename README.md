# Mirror Lover Godot - Public Review Snapshot

This repository is a public code-review snapshot of the Godot 4 prototype for "Mirror Lover".

It intentionally contains only the files needed to review the current graybox and runtime logic:

- `project.godot`
- `scenes/`
- `scripts/`
- `shaders/`
- `tests/`
- Godot icon metadata

It intentionally excludes private story documents, production notes, large art assets, recordings, logs, and local run artifacts.

## Main Scene

Open the project with Godot 4.6 and run:

```text
res://scenes/diorama_stage.tscn
```

The current review focus is:

- `scripts/diorama_stage.gd`
- `scripts/diorama_camera_rig.gd`
- `scripts/shot_director.gd`
- `scripts/room_portal_3d.gd`
- `scripts/diorama_room_manager.gd`
- `scripts/diorama_player.gd`

Please review movement, camera follow, portal handoff, room/zone state, collision boundaries, and whether any system is controlling the same behavior twice.
