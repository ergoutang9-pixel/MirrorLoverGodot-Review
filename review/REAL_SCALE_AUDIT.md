# Real Scale Audit

Baseline frozen before this round:

- Commit: `222a086 baseline_before_scale_wall_graybox_cleanup`
- Branch: `baseline_before_scale_wall_graybox_cleanup`
- Unit rule: `1 Godot world unit = 1 metre`
- Reference human: `1.75 m`
- Player capsule target: `0.68 m` diameter, `1.75 m` height

| Room | Current Bounds | Target Bounds | Clear Walking Width | Door Width / Height | Player-to-Room Ratio | Main Prop Dimensions | Problem | Action |
|---|---:|---:|---:|---:|---|---|---|---|
| EarRoom | `3.6 x 4.2 x 2.75 m` | `3.2-3.8 x 3.8-4.8 x 2.6-2.9 m` | `~0.95-1.10 m` | `1.08 x ~2.18 m` | Human reads as full-size, room remains small | Bed `2.02 x 0.92 x 0.48 m`; desk `1.10 x 0.72 x 0.78 m` | Previous room was slightly oversized and door frame did not clearly express wall thickness | Rescaled room, renamed all visible parts, kept door piers/lintel/threshold as TransitionWall |
| RearDormCorridor | `11.6 x 1.85 x 2.75 m` | `1.50-2.00 m` clear corridor width | Main path `~1.35 m`; ledger bottleneck fixed | Ear door `1.08 m`; garden gate `1.85 m` | Human width makes corridor narrow but passable | Ledger table `0.92 x 0.22 x 0.82 m`; rail height `1.05 m` | Old route and table created a too-tight diagonal pinch | Corridor kept narrow; ledger table became a wall-side narrow table; route follows real gate opening |
| SmallGarden | `8.6 x 9.8 x 1.05 m walls` | `7.5-10 x 8-12 m` | Main garden path `1.4-1.8 m` | Garden exit `~1.70 m`; corridor gate `1.85 m` | Human makes garden open but not plaza-like | Trunk diameter `0.48 m`; crown about `5.4 m`; planter `1.95 m` | Old garden read as loose props and oversized blockers | Rebuilt low boundaries, tree planter, bench, water trough, drainage, two readable exits |
| Crossroad | `3.0 x 3.2 x 2.75 m` | Turn area `2.2-3.0 m`; path `1.4-1.8 m` | `~1.45-1.60 m` | Approach to porch `~1.55 m` | Human is mostly visible; space compresses without becoming a room | Drainage turn and work sign only | Old Crossroad was a small room/pillar pinch | Rebuilt as Garden exit + turn wall + guide wall + porch piers; no column maze |
| CremationHallEntrance | `3.2 x 3.4 x 2.75 m` | Porch depth `2.0-3.5 m`; industrial door `1.2-1.6 x 2.2-2.6 m` | Door front turning area `>1.8 x 1.8 m` | Hall door `~1.50 x 2.45 m` | Human fits under heavy porch | Outer step `1.55 m`; piers/lintel/threshold rebuilt | Previous entrance read as isolated pillars | Rebuilt as full porch: outer piers, inner door frame, lintel, threshold, side thickness |
| CremationHallInterior | `9.2 x 11.0 x 4.0 m` | `8-11 x 9-13 x 3.5-5.0 m` | Equipment circulation `~1.2-2.7 m` | Industrial entrance `~1.50 x 2.45 m` | Human reads correctly against large work hall | Furnace `2.2 x 2.9 x 2.6 m`; mortuary table `2.12 x 0.78 x 0.82 m`; work table `1.80 x 0.72 x 0.86 m` | Old hall was too compact and had temporary rain/steam/roof markers | Rebuilt as largest volume; furnace/table/workbench/drainage form a clear work relationship |

Camera scale notes:

- Camera orthographic sizes were recalibrated after scale changes. The route tests confirmed the player, route, next exit, and local landmarks remain readable.
- Overview size was increased to cover the larger continuous map.
- Door and prop interaction points were moved outside collision volumes after the scale pass.
