# Changelog — RAV_HC_AI 2.0.1 Combat Engagement Hardening

## Added
- `rav_fnc_assessCombatSupportTarget`: shared, read-only validator for target hostility, role/category, operator/vehicle locality and occupancy, AI knowledge, range, and current VIEW visibility.

## Changed
- Combat execution now revalidates the retained target and exact operator/vehicle platform on every cycle.
- A target-switch cooldown is honored only while the old target remains fully valid. Invalid old targets are cleared immediately.
- Engagement object references are removed on request release and deferred locality cleanup.
- Diagnostics validate retained target identity, target life state, operator, and vehicle for ENGAGING requests, and now type-check corrupted object references before running object commands.
- Smoke test covers null-target rejection, bounded order telemetry, stale-engagement counters, and release cleanup.

## Compatibility
- Existing contact reporting and mission request APIs remain compatible.
- Existing missions can continue to disable live fire with `rav_combat_support_live_fire = false`.
- No existing files were removed.

## Validation boundary
Static checks and ZIP integrity are performed for this patch. Addon Builder compilation and Arma runtime tests are not performed in this environment.
