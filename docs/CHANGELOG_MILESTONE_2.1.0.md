# Changelog — 2.1.0 Weapon and Platform Intelligence

## Added
- Added `rav_fnc_analyzeCombatPlatform` to profile occupied vehicle turrets, operator roles, weapon classes, loaded magazines, ammo counts, and ammo-config target usage flags.
- Restored `rav_fnc_assessCombatAssetReadiness`, which was registered and called by the live support pipeline but missing as a source file in the GitHub baseline.
- Restored `rav_fnc_clearCombatSupportEngagement`, which was registered and called by combat-support release/execution paths but missing as a source file in the GitHub baseline.
- Separated deploy readiness from engagement readiness and added explicit reasons for missing operator, weapons, ammunition, or known role-compatible ammo.
- Added a platform-intelligence smoke test and documentation.

## Compatibility
- Uses actual turret/magazine state and config data, not vehicle classname heuristics.
- Unknown or incomplete modded ammo profiles are reported as unknown; they are not rejected solely because `aiAmmoUsageFlags` is absent.
- This milestone does not inspect aircraft pylon stores or alter combat engagement order logic.
