# Build Status — RAV_HC_AI 2.0.1 Combat Engagement Hardening

## Baseline
- GitHub `main` checked at commit `c050aba75cebaf33f5bd3a00872b9157d2543722` (2026-12-16T23:58:23Z).
- The local 2.0.0 source tree was derived from this 1.9.0 baseline and patched with direct-fire execution.

## Included
- Shared live target assessment for acquisition and retained engagement validation.
- Immediate target-focus clearing when target/operator/vehicle/knowledge/visibility/range/role constraints fail.
- Target-switch cooldown preserved only if the old engagement remains fully valid; same-target orders refresh after their reissue interval.
- Engagement object-reference cleanup on request release and deferred locality recovery.
- Diagnostics for invalid ENGAGING target/operator/vehicle references, including malformed reference types.
- Expanded combat smoke-test coverage and corrected tactical-doctrine documentation for direct-fire capability.

## Validation
- 95 SQF/config/header files passed structural delimiter, string, and comment checks.
- Seven addon configurations were checked.
- All 70 `CfgFunctions` registrations matched 70 SQF function sources (including the non-empty `preInit` and `postInit` registration blocks).
- All 66 distinct internal `rav_fnc_*` references resolved to a source function.
- All seven addon prefix files were present; all five configured function roots matched their PBO prefixes after normalizing leading virtual-path slashes.
- Version metadata: `mod.cpp` 2.0.1; core pre-init and XEH pre-init 2.0.1-dev.
- Patch comparison: 3 new implementation/documentation files, 14 modified files, no removals; release manifest included as an additional patch file.
- ZIP integrity and patch-manifest parity: verified after packaging.
- Addon Builder compilation: not performed.
- Arma startup, dedicated-server, turret, target-switch, cease-fire and live-fire tests: not performed.

## Safe-use notes
- Live fire remains controlled by `rav_combat_support_live_fire`; set false to disable orders while retaining support staging and diagnostics.
- A target can be retained only while it remains a valid hostile entity that the same assigned operator still knows and can currently see.
- Coordinate-only contacts cannot trigger direct fire; only entity references retained from the automatic AI sensor pipeline are eligible.
- This patch improves engagement lifecycle reliability; it does not guarantee vehicle AI weapon selection or mod-specific weapon behavior.
