# Build Status — 1.9.0 Combined-Arms Support Coordination

## Baseline
- Live GitHub `main` checked at commit `659f1807ed092c9952e5a714be26815d47fefff9` (2026-12-16T23:43:38Z).
- Baseline source is the uploaded 1.8.0 coordinated attack movement branch.

## Included
- Combat support asset registry and role tags.
- Manual and intelligence-driven support request APIs.
- Role/priority/distance-aware asset allocation.
- Terrain-aware staging and bounded sampled route-risk evaluation.
- Request state tracking, locality waits, expiry, loss, release, and unregister handling.
- Commander pipeline, diagnostics, README, roadmap, doctrine, and test-plan integration.

## Validation
- SQF/config/header source files scanned for balanced delimiters, closed strings, and comment structure.
- CfgFunctions registrations matched to function source files.
- Internal `rav_fnc_*` references checked against registrations.
- Addon prefix paths checked.
- Patch ZIP integrity and manifest file list checked.
- Addon Builder compilation: not performed.
- Arma startup/dedicated-server tests: not performed.
