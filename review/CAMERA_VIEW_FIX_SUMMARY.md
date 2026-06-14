# Camera View Fix Summary

Date: 2026-06-14

Scope:

- Rebalanced the shared orthographic camera to a steeper top-down angle so tall graybox walls and tree canopy do not dominate the screen.
- Pulled back `Shot_SmallGarden`, `Shot_CremationApproach`, and `Shot_CremationHall` to keep the player, route, doorway, and landmarks readable at the same time.
- Reduced and raised the starfruit canopy volumes. The trunk and tree collision remain intact, while canopy pieces now fade more aggressively when they block the player.
- Reclassified several camera-side wall segments as cutaway walls, especially the Crossroad guide wall, the near porch wall, and the south entrance jamb in the cremation hall.
- Shortened the cremation hall equipment-side wall so the hall no longer reads like a closed box from the active shot.

No screenshots or videos were regenerated for this pass.

Verification:

- `portal_round_trip_test`: pass
- `corridor_garden_return_test`: pass
- `tree_occlusion_test`: pass
- `wall_visibility_test`: pass
- `wall_expansion_state_test`: pass
- `full_route_test`: pass
- `collision_regression_test`: pass
- `scale_clearance_test`: pass
- `door_clearance_test`: pass
- `interaction_clearance_test`: pass

Summary JSON:

- `review/TEST_RESULTS/view_fix_summary.json`
