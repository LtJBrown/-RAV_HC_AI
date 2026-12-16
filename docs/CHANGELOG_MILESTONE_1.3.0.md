# Milestone 1.3.0 — Tactical command behaviors

## Added
- Objective assessments now identify the highest-contribution usable hostile last-known track for each objective.
- Tactical posture decisions now use explicit weighted force-ratio thresholds and attack-track confidence.
- DEFEND planning assigns groups to distinct geometric defensive-ring slots.
- ATTACK planning uses the selected last-known hostile contact position when its confidence is sufficient.
- REINFORCE uses the objective centre; HOLD preserves existing task positions.
- Added `rav_fnc_getObjectiveTaskPosition` to resolve posture-specific destinations.
- Added `rav_fnc_applyTacticalPosture` to manage group behavior, combat mode, speed, and formation.
- Existing assignments are updated when the objective's posture changes, including waypoint refresh when a new destination is within 50 m of the old destination.
- Attack-track retargeting has a bounded 120-second debounce.
- Assignment release, cancellation, and terminal failure restore captured group settings when safe.
- Added the optional eighth objective-registration argument for defensive-ring radius.

## Important limits
- Defensive placement is geometric and uses only a basic water check; it is not terrain/cover/LOS analysis.
- ATTACK does not command specific enemy entities, coordinate fire support, use artillery, or task aviation.
- Force ratio is a coarse unit-count / weighted-contact heuristic.
- These source changes have not been compiled with Addon Builder or tested in Arma 3.
