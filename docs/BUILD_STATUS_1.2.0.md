# Build status — 1.2.0 Objective Task Lifecycle

## Baseline
- The live GitHub `main` source was inspected at commit `df52c336ec6232fac14c62328318143c45e78629` on 2026-12-16. That remote tree contained the 1.1.2 automatic reinforcement-need generation and explicit supply-point service adapter, but did not yet contain the 1.2.0 objective assignment lifecycle files.
- The 1.2.0 objective lifecycle implementation was added in the local development workspace on top of that 1.1.2 source baseline. It was not present on GitHub `main` at the time of the audit.
- The repository's pre-build README and `mod.cpp` still identified the project as 1.1.1; this package reconciles the declared version to 1.2.0.

## Added in 1.2.0
- Stable mission-local group keys for objective assignment records.
- Safe RAV waypoint creation and guarded cleanup helpers.
- Persistent objective assignment HashMap with lifecycle states.
- Capacity accounting across commander cycles.
- Arrival/garrison tracking and reassignment if a group leaves the objective radius.
- Objective movement and unregistration handling.
- Player takeover and group-loss cleanup.
- WAIT_LOCALITY handling without remote commands or HC claims.
- Stuck-route timer, COMBAT deferral, two retries, failure state, and 300-second same-objective retry cooldown.
- Manual mission API to release one group's assignment.
- Diagnostics and regression-test documentation for assignment state.

## Static validation performed
- SQF source file and CfgFunctions registration inventory.
- Matching `class functionName {}` registrations to `fnc_functionName.sqf` files.
- CfgFunctions addon paths and `$PBOPREFIX$` consistency.
- Delimiter-balance scan that ignores SQF strings and comments.
- Duplicate function registration scan.
- ZIP integrity test.

## Not performed
- Arma 3 Tools Addon Builder PBO compilation.
- Arma config parser startup test.
- SQF runtime execution/lint under the Arma VM.
- Singleplayer, hosted multiplayer, dedicated-server, or headless-client scenario testing.
- Validation against third-party mods' waypoint scripts or HC locality migration behavior.

This is a substantial source implementation pass, but it remains an uncompiled development package until the listed Arma-side tests are performed.
