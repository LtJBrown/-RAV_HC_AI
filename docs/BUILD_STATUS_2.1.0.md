# Build Status — 2.1.0 Weapon and Platform Intelligence

## Baseline
- Live GitHub `main` checked at commit `8e97a8f2b8726eaf2be161d2c9ebcc276307c24d` (2026-12-17T00:19:38Z).
- The live tree registered `assessCombatAssetReadiness` and `clearCombatSupportEngagement` in `addons/rav_commander/config.cpp` and referenced both in the combat-support lifecycle, but did not contain either source file.

## Included in this patch
- `fnc_analyzeCombatPlatform.sqf` — vehicle/turret/weapon/magazine/ammo profile.
- `fnc_assessCombatAssetReadiness.sqf` — restored missing readiness implementation and role-aware loaded-ammo gating.
- `fnc_clearCombatSupportEngagement.sqf` — restored the locality-guarded cease-fire/focus cleanup used by release and stale-target handling.
- Commander CfgFunctions registration for the analyzer.
- Core/mod version metadata set to 2.1.0.
- Platform intelligence smoke test and documentation.

## Validation
- Patch ZIP integrity and manifest parity: passed.
- SQF/config structural checks: passed.
- CfgFunctions/source parity for the patch: all 43 commander registrations now have matching source files, including the two restored missing sources and the new analyzer.
- Internal reference check: new readiness function calls the new platform analyzer; existing calls now resolve to a source implementation.
- Addon Builder compilation: not performed.
- Arma startup/dedicated-server/runtime tests: not performed.

## Limitations
- The analyzer profiles turret magazines, not aircraft pylon stores.
- AI ammo usage flags are indicative config metadata, not proof of effectiveness or compatibility for every third-party mod.
- No actual live-fire tests were performed in this environment.
