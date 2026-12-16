# RAV HC AI Architecture

## Runtime authority
- Server owns strategic state, objective assignment and commander cycle scheduling.
- A Headless Client may be assigned bounded AI execution workloads in a later phase, but does not become the source of strategic truth.
- The machine local to a group performs local AI commands. The system must detect and respond to locality changes.
- Clients receive presentation/status data only; clients do not author strategic state.

## Runtime decision pipeline
1. **Observe** — collect known enemy reports, own forces, objective ownership, supply and transport availability.
2. **Normalize** — convert legacy globals and objects into validated internal records.
3. **Assess** — estimate force balance, threat, readiness, distance, terrain and objective priority.
4. **Plan** — produce candidate tasks with explicit preconditions, priority and expiry.
5. **Allocate** — reserve groups and support assets without double-booking; retained objective assignments consume capacity across cycles.
6. **Dispatch** — issue commands only to server-local, AI-only groups through the objective-waypoint helper.
7. **Verify** — track arrival, objective movement, group/player changes, locality, and route progress.
8. **Recover** — retry a stalled route twice, defer while the group is in combat, then fail with a cooldown; allow explicit release and objective-removal cleanup.
9. **Report** — publish task-state counts and integrity warnings through diagnostics.

## Core data contracts
- `RAV_IntelSnapshot`: timestamp, side, known contacts and confidence/age metadata.
- `RAV_ForceSnapshot`: groups, role, strength, readiness, position, locality owner.
- `RAV_Objective`: stable ID, position, value, owner, contested state, threat estimate.
- `RAV_Task`: task ID, type, target, assigned group IDs, priority, created/expiry timestamps, state.
- `RAV_TransportRequest`: passenger group, pickup, drop-off, threat envelope, transport class, deadline, state.

## Transport state machine (planned)
`REQUESTED -> VALIDATING -> ASSET_RESERVED -> MOVING_TO_PICKUP -> BOARDING -> TRANSIT -> DISEMBARKING -> VERIFYING -> RTB -> COMPLETE`

Failure states: `ABORTED`, `TIMED_OUT`, `ASSET_LOST`, `PASSENGER_LOST`, `NO_SAFE_LZ`. Every transition must have a timeout and cleanup/release action.

## Compatibility adapter
The `rav_compat` addon will map legacy mission-facing module classes, variables and function names into the new internal contracts. The adapter must not duplicate strategic logic.


## Objective assignment records

`rav_commander_assignments` is a missionNamespace HashMap keyed by stable RAV group keys. Records retain the group, side, objective ID, target position, state, owned waypoint index, progress timestamp, distance baseline, retry count, and terminal reason/timestamp. ACTIVE, ARRIVED, and WAIT_LOCALITY assignments reserve objective capacity. ARRIVED groups remain assigned as local garrisons until released or invalidated.

The commander never sends remote commands to a headless client. A group that becomes non-local enters WAIT_LOCALITY and retains its reservation. Assignment processing resumes if the group returns to server locality.


## Tactical posture execution (1.3.0 source)
- Objective assessment selects the strongest confidence-weighted last-known hostile contact track within the objective threat radius.
- Decision thresholds select DEFEND, REINFORCE, ATTACK, or HOLD using estimated local force ratio and track confidence.
- DEFEND uses distinct ring slots; REINFORCE uses the objective centre; ATTACK uses the selected contact's last-known position; HOLD preserves an existing assignment position.
- Posture application changes group behavior, combat mode, speed, and formation. Original settings are retained and restored when cleanup is safe.
- The commander retasks existing assignments on posture/target changes; attack-track retargeting is debounced to avoid excessive route churn.
- These behaviors are geometric/coarse and require Arma runtime calibration.


## Coordinated objective operations (1.4.0)
- Active assignments are grouped by objective and ranked deterministically by living strength, with a small capability bonus when the group has mounted personnel.
- ATTACK operations assign ASSAULT, SUPPORT, and RESERVE roles; DEFEND operations assign SECURITY and DEFENDER roles; REINFORCE operations assign ANCHOR and RESERVE roles.
- Role-specific destinations are generated separately from the objective posture decision. Waypoint changes are server-local, tagged, and bounded by retask debounce rules.
- `rav_objective_operations` stores an operational phase and counts for each active objective. Phases describe tasking progress only; they do not change ownership or capture state.


## Terrain-aware task positioning (1.5.0)
- The coordinated role resolver produces a preferred destination from objective geometry and the side's last-known intelligence picture.
- `rav_fnc_selectTacticalPosition` evaluates at most 17 nearby land candidates, rejecting water and sampled slopes above 45 percent.
- Candidate scoring uses nearby terrain cover objects, relative elevation, road exposure, near-building clearance, preferred-position distance, and role-specific spacing from the last-known hostile track.
- Results are cached for 30 minutes with a 256-entry cap. Per-cycle evaluation and cache metrics are available in commander state and read-only diagnostics.
- This is a bounded position heuristic, not LOS analysis, ballistics, or road/path routing.


## Approach and overwatch planning (1.6.0)
- `rav_fnc_evaluateApproachRoute` samples a straight-line corridor (3–6 samples), estimating terrain gradient, water crossings, road exposure, and visibility from up to three side-scoped hostile last-known tracks.
- The objective-position resolver compares the direct corridor with two lateral endpoint alternatives when direct route risk is high. It uses a bounded endpoint adjustment, not the Arma path planner.
- `rav_fnc_selectOverwatchPosition` evaluates up to seven candidate preferences for ATTACK/SUPPORT groups, combining terrain score and `checkVisibility` to a ground-height approximation of the selected last-known hostile coordinate.
- Route and overwatch caches are separately bounded and visible through diagnostics. Both outputs are heuristics; runtime testing is still needed for AI pathability, LOS quality, and server cost.
