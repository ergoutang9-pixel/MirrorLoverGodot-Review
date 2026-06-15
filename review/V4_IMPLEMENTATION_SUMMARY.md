# Prologue Presentation v4 Implementation Summary

Baseline commit: `d12044c Sync company camera garden updates`

Branch: `feature/prologue-presentation-v4`

## Scope

- Added high-angle exploration camera controls on the single existing `Camera3D`.
- Added yaw rotation, limited zoom, limited manual pan, smooth recenter, camera shake, and camera state save/restore.
- Added lightweight camera zones and dialogue anchors for the prologue route.
- Added a bottom formal dialogue panel with portrait/name/text/choices.
- Added ambient bark text that does not interrupt exploration.
- Added invisible furnace voice mode using the same bottom dialogue panel with no portrait and no speaker name.
- Added a single `TransitionOverlay` for fade, dip, and flash-to-black behavior.
- Added the furnace voice, blast, and accident-state sequence inside the existing cremation hall.

## Controls

- Right mouse drag: rotate camera yaw.
- Mouse wheel: zoom in/out.
- Middle mouse drag: pan camera.
- `I/J/K/L`: keyboard camera pan.
- `C` or `Home`: smooth recenter.
- `E`: interact with nearby prologue markers.

## Interaction Hooks

- Corridor duty board / ledger: Xiao Wu formal dialogue.
- Cremation hall mortuary table: Lao Zhang formal dialogue.
- Cremation hall furnace marker: furnace voice, blast, accident state, and recovery.
- Garden tree / bench / locked office marker: ambient bark.

## Notes

- Portal, RoomManager, and current graybox room topology were preserved.
- Ordinary spatial transitions still use continuous portal flow, not black screen.
- Furnace accident uses the same hall geometry and toggles the existing `BeforeState` / `AfterState`.
- No screenshots, videos, ZIP files, or cache artifacts were added.
