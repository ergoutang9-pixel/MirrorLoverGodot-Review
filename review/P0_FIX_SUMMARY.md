# P0 Portal Camera Visibility Fix Summary

Date: 2026-06-15

Scope:

- Reworked Portal control so Room handoff is authoritative through Portal settled events, not Room Trigger overlap during crossing.
- Added explicit Portal engagement, lateral aperture checks, direction data, and handoff hysteresis.
- Changed camera transition from position-driven `blend_t` to independent time-driven `camera_transition_t`.
- Removed per-frame full presentation reinitialization during Portal control.
- Preserved camera focus continuity by avoiding repeated Dead Zone reset during Portal transition.
- Removed the second camera tween after Portal settled; final room state is committed without starting another zoom.
- Replaced broad `Current / Adjacent / Hidden` behavior with single-owner visibility states: `Current`, `NextPreview`, `PreviousTrace`, and `Hidden`.
- Stable room state now shows only one complete room. Previous and next rooms are hidden unless a Portal is actively engaged.
- Cutaway walls now apply only to the current visibility owner, not both crossing rooms.
- Portal lighting now emphasizes only the current owner; preview and trace states stay dim.
- DebugUI now reports visibility owner, Portal engagement, lateral distance, camera transition progress, current room count, preview room, and previous trace room.

No screenshots or videos were generated for this pass.
