# Scale Changelog

| Object | Before | After | Reason | Collision | Portal | Camera |
|---|---:|---:|---|---|---|---|
| Global wall scale | Low `0.86 m`, room `2.35 m`, hall `3.05 m` | Low `1.05 m`, room `2.75 m`, hall `4.0 m` | Align with real rail/wall/hall heights | Wall collision follows rebuilt wall sizes | No direct | Camera sizes recalibrated |
| Player | Capsule approx `0.44 m` diameter, `0.92 m` height | `0.68 m` diameter, `1.75 m` height | Establish human reference | Yes | Portal debug/height adjusted | Yes |
| EarRoom | `4.4 x 4.0 m` | `3.6 x 4.2 m` | Make room small and wrapped | Floor/wall collisions rebuilt | Ear/Corridor portal kept at door plane | Shot size `5.8` |
| RearDormCorridor | `11.6 x 2.5 m` | `11.6 x 1.85 m` | Narrow real corridor | Ledger table narrowed after clearance test | Corridor/Garden portal unchanged in flow | Shot size `7.8` |
| SmallGarden | `8.0 x 7.1 m` | `8.6 x 9.8 m` | Open garden without becoming plaza | Floor and boundaries rebuilt | Garden/Crossroad portal moved to new exit | Shot size `9.8` |
| Crossroad | `2.9 x 3.5 m` room-like area | `3.0 x 3.2 m` turn/compression | Convert from room/pinch into turn | New turn walls and guide walls | Portal moved to `x=9.50` for porch | Shared approach shot |
| CremationHallEntrance | `3.0 x 3.5 m` | `3.2 x 3.4 m` porch | Build thick industrial porch | Piers/walls/threshold rebuilt | Hall portal moved to `x=11.66` | Shared approach shot |
| CremationHallInterior | `8.2 x 6.9 x 3.05 m` | `9.2 x 11.0 x 4.0 m` | Hall must be largest work volume | Floor, walls, prop collisions rebuilt | Entrance/Hall portal moved to door plane | Shot size `10.2` |
| Starfruit tree | Smaller crown and short trunk | Trunk `0.48 m` diameter, `2.1 m` high; crown about `5.4 m` | Landmark scale and occlusion fade | Tree collision preserved | No | Occlusion radius adjusted |
| Furnace | `2.15 x 1.58 x 1.80 m` | `2.20 x 2.90 x 2.60 m` | Industrial furnace believable vs human | Collision on body/platform | No | Hall shot recalibrated |
| Mortuary table | `2.36 x 0.92 x 0.52 m` | `2.12 x 0.78 x 0.82 m` | Match table height and width | Collision preserved | No | Interaction point moved to side |
| Ledger table | `1.15 x 0.44 x 0.82 m` | `0.92 x 0.22 x 0.82 m` | Remove corridor bottleneck | Collision preserved, smaller | No | No |
