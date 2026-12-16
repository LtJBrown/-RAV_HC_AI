# Build status — 1.3.0 Tactical Command Behaviors

## Git baseline
- Live GitHub `main` was checked at commit `c56ff026ded7b3e8e04eb32347422da6c13b1e49` (`Add files via upload`, 2026-12-16 21:30:03 UTC).
- The live tree contained 120 entries and included the 1.2.0/1.2.1 objective assignment lifecycle source files. This pass uses that verified source baseline.
- The 1.3.0 package has not been pushed to GitHub.

## Implemented in this pass
- Confidence-weighted target selection in objective assessment.
- Force-ratio / target-confidence tactical posture decisions.
- Distinct defensive-ring task positions and attack-track task positions.
- Per-posture group and waypoint behavior, combat mode, speed, and formation settings.
- Dynamic posture updates for existing assignments, with forced waypoint refresh on posture change even when the destination is nearby.
- Attack retarget debounce and objective-centre movement handling.
- Group-setting restoration on assignment release and cleanup.
- Eighth optional objective-registration argument for defensive-ring radius.
- Corrected core runtime version metadata to `1.3.0-dev`.
- Corrected group waypoint bookkeeping after a stalled-route retry.

## Static validation
- 67 SQF/config/header files scanned, including 52 SQF files.
- 49 addon function source files matched to 49 CfgFunctions registrations.
- All 45 distinct internal `rav_fnc_*` references resolved.
- All 7 addon prefix/config function paths matched.
- No duplicate function registrations.
- Balanced delimiters and terminated strings/comments across the scanned source/config files.
- `mod.cpp` and core runtime development version metadata are aligned at 1.3.0 / 1.3.0-dev.
- ZIP archive integrity verified after packaging.

## Not performed
- Arma 3 Tools Addon Builder PBO compilation.
- SQF VM execution or Arma config parser validation.
- Singleplayer, hosted multiplayer, dedicated-server, or headless-client tests.

This is a source development package, not a compiled or runtime-verified mod release.
