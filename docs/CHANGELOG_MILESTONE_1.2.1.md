# Milestone 1.2.1 — Objective lifecycle hardening

## Implemented
- Changed RAV waypoint cleanup to identify managed waypoints by the reserved `RAV_HC_AI_OBJECTIVE` name rather than a potentially stale waypoint index, position, or type.
- Made objective waypoint issuance idempotent: it removes prior RAV-tagged MOVE waypoints before issuing one new RAV task.
- Added automatic restoration when an ACTIVE assignment's RAV waypoint has been removed, without consuming a stuck-route retry; restoration is deferred while the group is in COMBAT.
- Preserved the 150 m objective movement threshold by checking whether a waypoint still matches the last committed target position.
- Fixed failed waypoint restoration/retry branches so they clear group assignment variables and do not continue into progress/retry processing during the same cycle.
- Counted `CANCEL_PENDING` assignments against objective capacity until locality-safe cleanup completes.
- Added lifecycle counters for pending release/cancellation, recovered waypoints, cancellation, and release outcomes.
- Expanded diagnostics for duplicate objective IDs, assignment/group identity mismatches, active waypoint count/integrity, stale group objective markers, and pending lifecycle states.
- Updated README, lifecycle documentation, roadmap, and regression steps.

## Validation boundary
Static source/configuration checks and ZIP integrity checks only. No PBO compilation, Arma VM execution, or in-game test has been completed. Runtime validation is still required for waypoint command behavior, mission-side waypoint editing, locality migration, and actual AI path progress.
