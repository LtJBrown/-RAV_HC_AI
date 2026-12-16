# Milestone 1.2.0 — Objective task lifecycle

## Implemented
- Stable group keys that survive leader changes and avoid relying on display group names.
- Persistent assignment records in `rav_commander_assignments`.
- Objective capacity reservations retained across scheduler cycles.
- Planner avoids assigning a second objective to groups with an active, arrived, locality-waiting, or pending-release record.
- Optional seventh objective argument for arrival/completion radius; existing six-argument calls remain valid.
- Arrival state retains the group as a garrison and consumes objective capacity. A group that leaves the radius is tasked back to the objective.
- Objective position changes over 150 m update the tracked waypoint. Objective removal or side change cancels the task.
- Player takeover releases the assignment; destroyed/empty groups fail it.
- Non-server-local groups enter WAIT_LOCALITY and are not remote-commanded. The reservation remains until locality returns or the assignment is otherwise invalidated.
- Stalled routes are retried twice after 240 seconds without progress. The timer is deferred while the group is in COMBAT. After retries are exhausted, the assignment fails and cannot retry the same objective for 300 seconds.
- Mission-script release API: `[group myAIUnit] call rav_fnc_releaseAssignment;`.
- Diagnostics report active, arrived, locality-waiting, and failed assignment counts and flag invalid active records.

## Validation boundary
Static checks and ZIP validation only. No PBO compilation or Arma runtime test has been performed. In particular, route-progress thresholds, waypoint cleanup during mission-side waypoint edits, and locality migration must be tested in Arma.
