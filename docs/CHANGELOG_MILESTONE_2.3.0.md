# Changelog — 2.3.0 Combat Engagement Coordination

## Added
- Added side-scoped, per-cycle target claims across registered combat-support requests.
- Added deterministic request ordering using request priority, asset priority, role fit, and engagement continuity.
- Added claim arbitration, duplicate-target prevention, and higher-score target handoff with stale engagement cleanup.
- Added muzzle-specific weapon engagement-envelope evaluation using Arma `compatibleMagazines [weapon, muzzle]`, loaded ammunition, and per-mode AI range preference fields.
- Added telemetry for target claims, duplicate targets avoided, handoffs, no-unique-target outcomes, weapon-envelope checks/rejections, and unknown-config fallbacks.
- Added a no-live-fire smoke test for claim arbitration and weapon-envelope fallbacks.

## Changed
- Updated direct-fire support execution to consider other valid known entities when a higher-priority support asset already owns a target claim. Added muzzle-aware range telemetry without forcing Arma AI to switch weapons.
- Updated commander telemetry and version metadata to 2.3.0.

## Removed
- None.

## Validation
- Static SQF/configuration checks and patch ZIP/manifest checks only.
- Arma 3 Tools Addon Builder compilation and dedicated-server runtime tests have not been performed.
