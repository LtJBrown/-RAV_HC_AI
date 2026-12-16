# Build Status — 1.6.0 Approach and Overwatch Planning

## Baseline
- Live GitHub `main` checked at commit `b27e7c2972dde3ef7a2b89844247e4c87d956fc5` (2026-12-16T22:46:56Z).
- The 1.5.0 local package was verified against GitHub blob IDs for the README, mod metadata, commander configuration, terrain selector, position resolver, commander pipeline, diagnostics, tactical doctrine, and test plan before editing.

## Included
- Sampled approach-corridor risk evaluator using terrain gradient, water crossings, road exposure, and up to three side-scoped hostile last-known tracks.
- Lateral endpoint alternatives when the direct route score crosses the configured risk threshold.
- Overwatch candidate selection using terrain scoring and approximate `checkVisibility` to the selected last-known track.
- Bounded route and overwatch caches with new diagnostics and per-cycle telemetry.
- Integration into initial task planning, assignment recovery, and coordinated-operation retasking.
- Server-side approach/overwatch smoke test and updated documentation.

## Validation
- 60 SQF files passed string/comment/delimiter structural checks.
- 7 addon `config.cpp` files and 7 component headers passed structural checks.
- 54 CfgFunctions registrations matched 54 function source files.
- 50 distinct internal `rav_fnc_*` references resolved to registered functions.
- All 7 addon PBO prefixes were present; all configured function paths matched their prefix-derived virtual paths.
- Core pre-init versions and `mod.cpp` metadata were reconciled to 1.6.0.
- Patch manifest: 6 added files (including the manifest), 16 modified files, 0 removed files.
- Patch ZIP integrity: verified after packaging.
- Addon Builder compilation: not performed in this environment.
- Arma startup, singleplayer, dedicated-server, locality, terrain suitability, and performance tests: not performed.

## Runtime cautions
- Approach scoring samples a straight-line corridor. It is not engine pathfinding, road-network routing, or a guarantee that AI can traverse the selected waypoint.
- Visibility is approximated from ground-height estimates of hostile last-known tracks; no live hostile entity position is queried.
- Overwatch selection does not establish actual enemy presence, suppression, weapon range, ballistic clearance, or a firing solution.
- Profile performance on dense terrain with 10, 25, and 50 assigned groups before use on a live server.
