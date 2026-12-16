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

## Milestone 0.7 — Ground transport management (source implemented; runtime validation pending)
- [x] Register existing server-local transport vehicles with side, role, capacity, and priority.
- [x] Queue AI-only passenger group requests with pickup and destination positions.
- [x] Select a compatible asset and dispatch it to pickup.
- [x] Verify boarding, transit, and disembarkation phases.
- [x] Track request expiry, vehicle loss, and boarding timeout.
- [ ] Validate vehicle pathing, boarding, and disembarkation in Arma.
- [ ] Add threat-aware route and landing-zone selection.
- [ ] Add air transport and headless-client locality handoff.

## Milestone 0.8 — Logistics stock and requests (source implemented; runtime validation pending)
- [x] Side-owned supply points and stock ledgers.
- [x] AMMO, FUEL, REPAIR, and MEDICAL stock categories.
- [x] Prioritized, expiring supply requests with atomic fulfillment.
- [ ] Physical delivery through ground/air transport.
- [ ] Asset resupply and service-state adapters.
- [ ] Consumption, replenishment, and mod-specific logistics integration.

## Milestone 0.9 — Physical supply delivery (source implemented; runtime validation pending)
- [x] Connect supply requests to registered ground transport assets.
- [x] Reserve source inventory when a compatible vehicle is dispatched.
- [x] Move the vehicle to source and destination supply points.
- [x] Credit destination inventory only after arrival.
- [x] Track asset loss/locality failure and expose manual recovery state.
- [ ] Validate convoy pathing and delivery completion in Arma.
- [ ] Add physical cargo loading and vehicle service adapters.
- [ ] Add automatic recovery/reconciliation and threat-aware route planning.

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


## Milestone 1.0 — Logistics operations hardening (source implemented; runtime validation pending)
- [x] Explicit failed-delivery stock reconciliation: return to source or mark lost.
- [x] Prevent automatic expiry refunds when the source point no longer exists or is inactive.
- [x] Prevent expiry cleanup from releasing a transport asset owned by a different task.
- [x] Preserve transport asset loss state during manual reconciliation.
- [ ] Validate failure/recovery paths and inventory accounting in Arma.
- [ ] Validate all addon load-order combinations with Addon Builder.
- [ ] Add physical cargo objects and vehicle service adapters in a later milestone.


## Milestone 1.1 — System diagnostics (source implemented; runtime validation pending)
- [x] On-demand server-side state integrity audit.
- [x] Objective, reserve, transport, supply-point, and delivery checks.
- [x] RPT warning output and missionNamespace result record.
- [ ] Validate diagnostic output against clean and intentionally damaged test missions.
- [ ] Add automated regression harness after Arma runtime test environment is available.


## Milestone 1.1.1 — Code and packaging hardening
- [x] Register the diagnostics function in CfgFunctions.
- [x] Correct transport/logistics function paths and logistics PBO prefix.
- [x] Start server initialization from the post-init function after function compilation.
- [x] Reconcile README implementation claims with current source limitations.
- [ ] Compile PBOs with Arma 3 Tools Addon Builder.
- [ ] Run clean, damaged-state, and dedicated-server regression missions.

## Milestone 1.1.2 — Operational behavior completion (source implemented; runtime validation pending)
- [x] Generate reinforcement requests from objective threat and friendly force ratio.
- [x] Deduplicate automatic requests and apply retry cooldown.
- [x] Dispatch through existing registered reserve lifecycle.
- [x] Add explicit stock-backed vehicle/group service adapter.
- [x] Validate side, locality, proximity, target state, and stock before service.
- [ ] Add automated Arma regression scenarios for automatic request thresholds and cooldown.
- [ ] Validate service actions on vanilla and modded vehicles in dedicated multiplayer.
- [ ] Add physical cargo objects and actual vehicle/infantry rearm adapters where supported.
