# Build Status — 1.8.0 Coordinated Attack Movement

## Baseline
- Live GitHub `main` baseline: `d1ef2673603c00e65bb0de53d1b99874495630c3` (2026-12-16T23:30:11Z).
- The local baseline source was checked against GitHub blob IDs for assignment processing, objective coordination, commander cycle, commander config, diagnostics, both pre-init entry points, and mod metadata.

## Included
- Per-objective attack movement phase state: SUPPORT_DEPLOYMENT, ASSAULT_ADVANCE, RESERVE_COMMIT.
- Assault elements hold at their current position until support is confirmed at its assigned destination or 300 seconds elapse.
- Reserve elements remain at staging until assault reaches the target area or the 420-second assault timeout expires.
- Reserves move to staggered second-line positions after commitment.
- Role-aware group posture and waypoint speed/combat settings for ASSAULT, SUPPORT, and RESERVE.
- Assignment processing respects the assault support-deployment hold and cancels incompatible route-recovery detours.
- Objective-operation telemetry and read-only diagnostics for attack movement state.
- Server-side smoke test using existing mission groups; no test units are spawned.

## Validation
- 80 SQF/config/header files passed structural delimiter, string, and comment checks.
- 57 function source files matched: 55 standard CfgFunctions registrations plus the two special `preInit`/`postInit` registrations.
- 53 distinct internal `rav_fnc_*` references resolved; no unknown references.
- All 7 addon `$PBOPREFIX$` values matched their configured virtual function paths.
- Version metadata reconciled to 1.8.0; patch manifest enumerates the exact changed files only.
- Patch archive integrity and archive-to-manifest path parity checked after packaging.
- Arma Addon Builder compilation and runtime tests not performed in this environment.

- Follow-up review hardened attack-track-change handling, forced waypoint refresh on role/phase changes, and applied role-specific settings during retry/recovery waypoint issuance.
- Follow-up static review also confirmed target-key invalidation for changed hostile tracks and corrected the smoke-test synthetic target identity.
- Support readiness is blocked while its route-recovery detour is active; assault proximity is ignored while the assault element is on a detour. Attack phase state is cleaned when objectives are removed/deactivated. Waypoint-role metadata forces the proper role settings after locality returns.
- Diagnostics now compare each active assignment's stored waypoint role with its current operation role; the smoke test restores a shallow copy of any pre-existing phase-state map.
