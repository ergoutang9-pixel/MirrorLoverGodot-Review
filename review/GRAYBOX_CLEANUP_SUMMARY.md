# Graybox Cleanup Summary

Scope completed:

- Kept the existing CharacterBody3D player, Room topology, RoomPortal3D state machine, ShotDirector, RoomManager, floor/collision separation, and continuous 3D map.
- Rebuilt scale around `1 unit = 1 metre` and a `1.75 m` human.
- Added hidden `ScaleDebug` with `OneMeterGrid`, `ReferenceHuman_175cm`, `OneMeterCube`, and `DimensionLabels`; F11 toggles it.
- Converted vague visible blocks into semantic architecture/props: door piers, lintels, thresholds, railings, low walls, turn walls, porch piers, furnace body, chimney, service platform, mortuary table, work table, drainage.
- Removed/avoided this round's banned additions: no final art/material pass, no rain, no steam marker, no fire, no new room, no new story interaction, no final character.
- Preserved collision and adjusted props where real human clearance proved too tight.

Major fixes:

- EarRoom is now small and wrapped, with a readable thick door wall.
- RearDormCorridor is narrow and long; the ledger table no longer blocks the main walking line.
- SmallGarden opens up around the starfruit tree while remaining courtyard-sized.
- Crossroad is a turn/compression space, not a room or pillar maze.
- CremationHallEntrance is a full porch with outer and inner wall thickness.
- CremationHallInterior is the largest space; furnace, table, drainage, workbench, control equipment, and Lao Zhang read as a work arrangement.
- Crossroad and Entrance share `Shot_CremationApproach`.
- Current / Adjacent / Hidden behavior remains centralized in ShotDirector; near cutaway walls are hidden for the current room, adjacent rooms show preview groups only.

Risk notes:

- This round changed real scale and therefore many route points, portals, and camera sizes. All required automated tests were rerun after adjustment.
- The "Before_After" screenshots are generated from the current implementation and the frozen baseline commit is preserved for true before comparison.
