# Development Roadmap

## Milestone 0 — Baseline and project scaffold
- [x] Audit branch layouts and project metadata.
- [x] Create independent modular addon project scaffold.
- [x] Define server-authority and compatibility principles.
- [ ] Package all addons with Arma 3 Tools Addon Builder locally.
- [ ] Import and compare upstream modular configs and source changes.

## Milestone 0.4 — Autonomous reconnaissance (source implemented; runtime validation pending)
- [x] Query Arma AI target knowledge from server-local friendly AI groups.
- [x] Use last-known target positions instead of live hostile coordinates.
- [x] Scope automatic contacts to the observing side.
- [x] Expire contacts that are not refreshed.
- [ ] Validate detection, stale-contact decay, and multiplayer locality in Arma.
- [ ] Add contact fusion and classification.

## Milestone 1 — Compatibility and initialization
- [ ] Map public NR6 module classes.
- [ ] Map `NR6_fnc_*` entry points and legacy globals.
- [ ] Add safe initialization ordering and version diagnostics.
- [ ] Create minimal mission proving old modules initialize.

## Milestone 2 — Core command pipeline
- [x] Intelligence snapshot.
- [x] Initial contact classification and multi-source report fusion.
- [x] Force readiness snapshot.
- [ ] Objective model.
- [x] Initial task planning and reservation.
- [ ] Locality-aware dispatch.
- [ ] Task verification and recovery.

## Milestone 0.6 — Reinforcement management (source implemented; runtime validation pending)
- [x] Explicit reserve registration and roles.
- [x] Queued, expiring reinforcement requests.
- [x] Side-, role-, locality-, and player-safe reserve selection.
- [x] Dispatch and explicit release lifecycle.
- [ ] Automatic reinforcement need calculation from objective threat.
- [ ] Headless-client reserve handoff and deployment verification.

## Milestone 3 — Transport and logistics
- [ ] Unified ground/air transport state machine.
- [ ] Boarding/disembarking verification.
- [ ] Safe LZ and route AA-threat checks.
- [ ] Timeout, asset loss and passenger loss recovery.
- [ ] Ammunition/fuel/repair/medical support logic.

## Milestone 4 — Reinforcements and air operations
- [ ] Need-based force selection.
- [ ] Aircraft role detection.
- [ ] Ammo-aware RTB.
- [ ] Modded artillery ammunition classification.
- [ ] Integration tests for RHS/CUP/SOG/Unsung where available.

## Milestone 5 — Optimization and release
- [ ] Profile server/HC workloads.
- [ ] Reduce repeated terrain/object scans.
- [ ] Deterministic SQFC build pipeline.
- [ ] Dedicated server test matrix.
- [ ] Migration guide and release packaging.
