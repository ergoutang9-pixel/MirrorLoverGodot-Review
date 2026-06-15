# Wall Expansion Audit

Wall rule: walls are kept when they explain space, connection, function, route, or composition. Current rooms hide near cutaway walls; adjacent rooms show only preview groups; farther rooms are hidden.

| Node Path | Room | Wall Type | Supported Shot | Visible When | Hidden When | Collision Path | Spatial Purpose | Decision |
|---|---|---|---|---|---|---|---|---|
| Visuals/MainWalls/EarRoom_BedBackWall | EarRoom | MainBackgroundWall | Shot_EarRoom | EarRoom current | Never hidden as main wall | Collisions/VisibleWallCollisions/EarRoom_BedBackWall_Collision | Bed/back wall anchor | Keep |
| Visuals/MainWalls/EarRoom_WorkDeskWall | EarRoom | NearCutawayWall | Shot_EarRoom | Adjacent/crossing as needed | EarRoom current | Collisions/VisibleWallCollisions/EarRoom_WorkDeskWall_Collision | Side boundary without blocking camera | Keep cutaway |
| Visuals/MainWalls/EarRoom_DoorSideCutawayWall | EarRoom | NearCutawayWall | Shot_EarRoom | Adjacent/crossing as needed | EarRoom current | Collisions/VisibleWallCollisions/EarRoom_DoorSideCutawayWall_Collision | Cutaway side boundary | Keep cutaway |
| Visuals/TransitionWalls/EarRoom_DoorFrame_LeftPier/RightPier | EarRoom | TransitionWall | Shot_EarRoom / Shot_RearCorridor | EarRoom current and portal crossing | Hidden only if room hidden | Matching collision bodies | Door thickness and connection | Keep |
| Visuals/MainWalls/RearCorridor_DormWall_Left/Mid/Right | RearDormCorridor | MainBackgroundWall | Shot_RearCorridor | Corridor current | Room hidden | Matching collision bodies | Continuous dorm wall, corridor length | Keep |
| Visuals/MainWalls/RearCorridor_OuterRailing_Left/Mid | RearDormCorridor | NearCutawayWall | Shot_RearCorridor | Adjacent/crossing | Corridor current | Matching collision bodies | Low outside edge and boundary | Keep cutaway |
| Visuals/MainWalls/Garden_CorridorGateWall_Left | SmallGarden | TransitionWall | Shot_SmallGarden | Garden current | Room hidden | Matching collision body | Shows return gate to corridor | Keep |
| Visuals/MainWalls/Garden_NorthLowWall | SmallGarden | MainBackgroundWall | Shot_SmallGarden | Garden current | Room hidden | Matching collision body | Courtyard far edge | Keep |
| Visuals/MainWalls/Garden_SouthNearCutawayLowWall | SmallGarden | NearCutawayWall | Shot_SmallGarden | Adjacent/crossing | Garden current | Matching collision body | Camera-side low wall | Keep cutaway |
| Visuals/MainWalls/Garden_CrossroadGateWall_North/South | SmallGarden | Transition/PreviewOccluderWall | Shot_SmallGarden / Shot_CremationApproach | Garden current and Crossroad adjacent | Room hidden | Matching collision bodies | Shows exit while hiding farther space | Keep |
| Visuals/MainWalls/Crossroad_GardenExit_ReturnWall | Crossroad | TransitionWall | Shot_CremationApproach | Crossroad current | Room hidden | Matching collision body | Shows return to garden | Keep |
| Visuals/MainWalls/Crossroad_TurnWall_Far | Crossroad | TurnWall | Shot_CremationApproach | Crossroad current | Room hidden | Matching collision body | Explains 90-degree turn | Keep |
| Visuals/MainWalls/Crossroad_TurnWall_NearCutaway | Crossroad | NearCutawayWall | Shot_CremationApproach | Adjacent/crossing | Crossroad current | Matching collision body | Prevents foreground occlusion | Keep cutaway |
| Visuals/TransitionWalls/Crossroad_CremationApproach_* | Crossroad | TransitionWall | Shot_CremationApproach | Crossroad/Entrance current and crossing | Far room hidden | Matching collision bodies | Keeps approach continuous with porch | Keep |
| Visuals/MainWalls/CremationEntrance_PorchNorthWall | CremationHallEntrance | MainBackgroundWall | Shot_CremationApproach | Entrance current | Room hidden | Matching collision body | Porch background wall | Keep |
| Visuals/MainWalls/CremationEntrance_PorchSouthNearCutawayWall | CremationHallEntrance | NearCutawayWall | Shot_CremationApproach | Adjacent/crossing | Entrance current | Matching collision body | Foreground porch wall | Keep cutaway |
| Visuals/TransitionWalls/CremationEntrance_OuterWall_*Pier | CremationHallEntrance | TransitionWall | Shot_CremationApproach | Entrance/Crossroad current | Room hidden | Matching collision bodies | Outer porch thickness | Keep |
| Visuals/TransitionWalls/CremationEntrance_DoorFrame_*Pier | CremationHallEntrance | TransitionWall | Shot_CremationApproach / Shot_CremationHall | Entrance current and hall preview | Room hidden | Matching collision bodies | Industrial door thickness | Keep |
| Visuals/MainWalls/CremationHall_FurnaceFunctionalWall | CremationHallInterior | FunctionalWall | Shot_CremationHall | Hall current | Room hidden | Matching collision body | Supports furnace and pipes | Keep |
| Visuals/MainWalls/CremationHall_EquipmentSideWall | CremationHallInterior | MainBackgroundWall | Shot_CremationHall | Hall current | Room hidden | Matching collision body | Side equipment wall | Keep |
| Visuals/MainWalls/CremationHall_NearCutawayWall | CremationHallInterior | NearCutawayWall | Shot_CremationHall | Adjacent/crossing | Hall current | Matching collision body | Cutaway front wall | Keep cutaway |
| Visuals/TransitionWalls/CremationHall_EntranceWall_NorthJamb/SouthJamb | CremationHallInterior | TransitionWall | Shot_CremationHall / Shot_CremationApproach | Hall current and crossing | Room hidden | Matching collision bodies | Keeps entrance as return path | Keep |
