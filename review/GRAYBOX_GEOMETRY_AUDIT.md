# Graybox Geometry Audit

Rule used: any normal-mode visible geometry must answer what it is, why it is here, whether it has collision, and whether it should remain.

| Node Path | Room | Current Name | Geometry Type | Intended Meaning | Gameplay Function | Has Collision | Runtime Visible | Decision | Reason |
|---|---|---|---|---|---|---|---|---|---|
| Rooms/EarRoom/Visuals/Floor/EarRoom_Floor | EarRoom | EarRoom_Floor | Box | Room floor | Architecture | Yes | Current/preview | Keep | Defines small room footprint |
| Rooms/EarRoom/Visuals/MainWalls/EarRoom_BedBackWall | EarRoom | EarRoom_BedBackWall | Box | Bed background wall | MainBackgroundWall | Yes | Current | Keep | Anchors room composition |
| Rooms/EarRoom/Visuals/MainWalls/EarRoom_WorkDeskWall | EarRoom | EarRoom_WorkDeskWall | Box | Desk side wall | NearCutawayWall | Yes | Hidden when current | Keep | Cutaway side boundary |
| Rooms/EarRoom/Visuals/TransitionWalls/EarRoom_DoorFrame_LeftPier | EarRoom | EarRoom_DoorFrame_LeftPier | Box | Door pier | TransitionWall | Yes | Current/crossing | Keep | Shows wall thickness |
| Rooms/EarRoom/Visuals/Props/EarRoom_Bed | EarRoom | EarRoom_Bed | Box | Bed | Prop | Yes | Current | Keep | Human-scale furniture |
| Rooms/EarRoom/Visuals/Props/EarRoom_WorkDesk | EarRoom | EarRoom_WorkDesk | Box | Desk | Prop | Yes | Current | Keep | Interaction and scale cue |
| Rooms/RearDormCorridor/Visuals/Floor/RearCorridor_Floor | RearDormCorridor | RearCorridor_Floor | Box | Long corridor floor | Architecture | Yes | Current | Keep | Establishes narrow route |
| Rooms/RearDormCorridor/Visuals/MainWalls/RearCorridor_DormWall_Left/Mid/Right | RearDormCorridor | Dorm wall segments | Box | Continuous dorm wall | MainBackgroundWall | Yes | Current | Keep | Makes corridor long and readable |
| Rooms/RearDormCorridor/Visuals/MainWalls/RearCorridor_OuterRailing_Left/Mid | RearDormCorridor | Outer railing | Box | Low corridor edge | NearCutawayWall | Yes | Hidden when current | Keep | Boundary, avoids high wall pipe |
| Rooms/RearDormCorridor/Visuals/Props/RearCorridor_NarrowLedgerTable | RearDormCorridor | Narrow ledger table | Box | Handover ledger table | Prop | Yes | Current | Keep | Narrowed to preserve path |
| Rooms/SmallGarden/Visuals/Floor/Garden_StoneFloor | SmallGarden | Garden_StoneFloor | Box | Courtyard floor | Architecture | Yes | Current | Keep | Defines garden scale |
| Rooms/SmallGarden/Visuals/MainWalls/Garden_*LowWall | SmallGarden | Garden low walls | Box | Low boundary walls | Main/Transition/NearCutaway | Yes | Current/cutaway | Keep | Replaces random tall blockers |
| Rooms/SmallGarden/Visuals/DecorativeElements/StarfruitTree/Garden_StarfruitTree_Trunk | SmallGarden | Tree trunk | Cylinder | Starfruit tree trunk | Prop landmark | No visual collision; separate collision exists | Current | Keep | Landmark and scale cue |
| Rooms/SmallGarden/Visuals/DecorativeElements/StarfruitTree/Garden_StarfruitTree_NearCanopy | SmallGarden | Near canopy | Sphere | Camera-side canopy | Occluder prop | No | Current, fades | Keep | Fades when blocking player |
| Rooms/SmallGarden/Collisions/PropCollisions/Garden_StarfruitTree_TreeCollision | SmallGarden | Tree collision | Box collision | Tree planter/trunk collision | GameplayBoundary | Yes | Debug only | Keep | Collision remains while canopy fades |
| Rooms/Crossroad/Visuals/Floor/Crossroad_TurnFloor | Crossroad | Crossroad_TurnFloor | Box | Turn floor | Architecture | Yes | Current | Keep | Compression/turn area |
| Rooms/Crossroad/Visuals/MainWalls/Crossroad_TurnWall_Far | Crossroad | Turn wall | Box | Far turn wall | TurnWall | Yes | Current | Keep | Explains direction change |
| Rooms/Crossroad/Visuals/MainWalls/Crossroad_TurnWall_NearCutaway | Crossroad | Near cutaway wall | Box | Low near wall | NearCutawayWall | Yes | Hidden when current | Keep | Avoids player occlusion |
| Rooms/Crossroad/Visuals/TransitionWalls/Crossroad_CremationApproach_*Pier | Crossroad | Approach piers | Box | Preview porch piers | TransitionWall | Yes | Current/adjacent | Keep | Connects to entrance without shot change |
| Rooms/CremationHallEntrance/Visuals/Floor/CremationEntrance_PorchFloor | CremationHallEntrance | Porch floor | Box | Porch floor | Architecture | Yes | Current | Keep | Establishes depth |
| Rooms/CremationHallEntrance/Visuals/TransitionWalls/CremationEntrance_DoorFrame_*Pier | CremationHallEntrance | Door piers | Box | Industrial door frame | TransitionWall | Yes | Current/crossing | Keep | Gives real door thickness |
| Rooms/CremationHallEntrance/Visuals/TransitionWalls/CremationEntrance_DoorLintel | CremationHallEntrance | Door lintel | Box | Door header | TransitionWall | No | Current | Keep | Shows height without blocking |
| Rooms/CremationHallInterior/Visuals/Floor/CremationHall_Floor | CremationHallInterior | Hall floor | Box | Work hall floor | Architecture | Yes | Current | Keep | Largest room footprint |
| Rooms/CremationHallInterior/Visuals/MainWalls/CremationHall_FurnaceFunctionalWall | CremationHallInterior | Functional wall | Box | Furnace back wall | FunctionalWall | Yes | Current | Keep | Supports furnace/pipes |
| Rooms/CremationHallInterior/Visuals/MainWalls/CremationHall_NearCutawayWall | CremationHallInterior | Near wall | Box | Camera-side wall | NearCutawayWall | Yes | Hidden when current | Keep | Cutaway language |
| Rooms/CremationHallInterior/Shared/CremationHall_FurnaceBody | CremationHallInterior | Furnace body | Box | Furnace | Prop/functional equipment | Yes | Current | Keep | Main work object |
| Rooms/CremationHallInterior/Shared/CremationHall_Chimney | CremationHallInterior | Chimney | Cylinder | Furnace chimney | Functional equipment | No | Current | Keep | Valid cylinder |
| Rooms/CremationHallInterior/Shared/CremationHall_MortuaryTable | CremationHallInterior | Mortuary table | Box | Body table | Prop | Yes | Current | Keep | Human-scale work relationship |
| Rooms/CremationHallInterior/Shared/CremationHall_WorkTable | CremationHallInterior | Work table | Box | Work table | Prop | Yes | Current | Keep | Supports workflow |
| Rooms/CremationHallInterior/Shared/CremationHall_ControlEquipment | CremationHallInterior | Control equipment | Box | Controls | Functional prop | Yes | Current | Keep | Equipment relationship |
| ScaleDebug/* | Global | Scale debug geometry | Box/Capsule/Label3D | 1 m grid, human, labels | DebugOnly | No | Hidden by default | Keep | F11 review only |
| RoomBoundaryDebug/*, CollisionDebug/*, ShotAnchorDeadZoneDebug/* | Global | Debug geometry | Box | Portal/collision/shot debug | DebugOnly | No | Hidden by default | Keep | F5/F7/F8 review only |
