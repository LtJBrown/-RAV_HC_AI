# RAV HC AI Architecture

## Runtime authority
- Server owns strategic state, objective assignment and commander cycle scheduling.
- A Headless Client may be assigned bounded AI execution workloads in a later phase, but does not become the source of strategic truth.
- The machine local to a group performs local AI commands. The system must detect and respond to locality changes.
- Clients receive presentation/status data only; clients do not author strategic state.

## Planned decision pipeline
1. **Observe** — collect known enemy reports, own forces, objective ownership, supply and transport availability.
2. **Normalize** — convert legacy globals and objects into validated internal records.
3. **Assess** — estimate force balance, threat, readiness, distance, terrain and objective priority.
4. **Plan** — produce candidate tasks with explicit preconditions, priority and expiry.
5. **Allocate** — reserve groups and support assets without double-booking.
6. **Dispatch** — issue commands on the locality owner through narrow functions.
7. **Verify** — monitor waypoint/task progress, timeout and detect stuck or invalid assignments.
8. **Recover** — cancel, replan, release reservations or request transport as appropriate.
9. **Report** — publish compact status updates for players and diagnostics.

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
