# RAV HC AI 3.3.0 — Independent Commander Instances

## Added
- Three independent server-side commander instances: BLUFOR, OPFOR, Independent.
- Side-local context storage for all RAV missionNamespace subsystem variables.
- Initial side partitioning of objectives, intelligence contacts, assignments,
  combat assets, tracked-vehicle recovery assets, reserve groups, transport vehicles, and supply points, including their queued request ledgers.
- Independent per-side cycle interval, startup delay, debug flag, callsign,
  enable state, next-cycle time, cycle counter, and execution status.
- Side-scoped group snapshots and side-filtered objective pipeline.
- Runtime routing for objective/contact/combat-asset/recovery-asset/reserve/transport/supply
  registration APIs.
- `rav_fnc_withCommanderInstance` for direct per-side mission scripting.
- A smoke test for side-context isolation and persistence.

## Changed
- The shared single commander server loop is replaced by a side-aware scheduler.
- Native Commander Settings modules now select a side and configure only that
  side's scheduling/debug settings.
- Native Eden bootstrap completion is signaled only after all placed modules
  have been applied, preventing the scheduler from initializing too early.

## Architecture
The three decision cycles are logically independent and execute sequentially
on the server. SQF missionNamespace state is switched into one side context for
the duration of its cycle, then restored. Containers are deep-copied at initial
partition time and state references are swapped for each cycle to avoid repeated
full deep copies.

## Known limitations
- No headless-client locality handoff.
- No artillery/CAS/aircraft tasking added in this version.
- Side-owned ledgers accessed directly by external mission scripts must be
  accessed inside `rav_fnc_withCommanderInstance` after initialization.
- Runtime and PBO verification is outstanding.
