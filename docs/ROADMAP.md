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
- [x] Basic objective task verification and recovery (see milestone 1.2.0).

## Milestone 0.6 — Reinforcement management (source implemented; runtime validation pending)
- [x] Explicit reserve registration and roles.
- [x] Queued, expiring reinforcement requests.
- [x] Side-, role-, locality-, and player-safe reserve selection.
- [x] Dispatch and explicit release lifecycle.
- [x] Automatic reinforcement need calculation from objective threat (milestone 1.1.2).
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
- [x] Initial explicit stock-backed vehicle/group service adapter (milestone 1.1.2); advanced/mod-specific service adapters remain future work.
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


## Milestone 1.2.0 — Objective assignment lifecycle (source implemented; runtime validation pending)
- [x] Persist assignments across commander cycles and reserve objective capacity.
- [x] Prevent duplicate objective tasking for already assigned groups.
- [x] Add stable mission-local group identity keys.
- [x] Track assignment states: ACTIVE, ARRIVED, WAIT_LOCALITY, FAILED, CANCELLED, RELEASE_PENDING, and RELEASED.
- [x] Complete assignments on arrival while retaining the group as an objective garrison.
- [x] Retask a group when its registered objective moves more than 150 m.
- [x] Cancel assignments when objectives are removed or change side.
- [x] Release assignments when a player joins the group or a mission script explicitly releases it.
- [x] Detect stalled movement, defer retry timers while the group is in COMBAT, and allow two waypoint retries before failure.
- [x] Apply a five-minute cooldown before retrying a failed assignment to the same objective.
- [x] Add assignment-state diagnostics and a configurable objective arrival radius.
- [ ] Validate every state transition in Arma singleplayer, hosted multiplayer, and dedicated-server missions.
- [ ] Validate waypoint ownership cleanup when mission scripts add/delete waypoints during active assignments.


## Milestone 1.2.1 — Objective lifecycle hardening
- [x] Make RAV waypoint cleanup robust to waypoint-index changes and mission-side waypoint movement.
- [x] Enforce one tagged RAV MOVE waypoint per managed group when issuing or restoring an objective task.
- [x] Restore externally deleted RAV waypoints without consuming stuck-route retries.
- [x] Ensure failed waypoint restoration/retry paths clear RAV assignment markers and remain terminal for the cooldown.
- [x] Retain objective capacity while cancellation cleanup is waiting for locality.
- [x] Expand diagnostics for duplicate objectives, assignment identity, active waypoint integrity, and pending lifecycle states.
- [ ] Validate waypoint deletion/movement, locality changes, and failure cleanup in Arma.


## Milestone 1.3.0 — Tactical command behaviors (source implemented; runtime validation pending)
- [x] Select a confidence-weighted last-known hostile attack track per objective.
- [x] Use local force ratio and target confidence to choose DEFEND / REINFORCE / ATTACK / HOLD.
- [x] Assign separate defensive-ring positions to groups covering the same objective.
- [x] Send ATTACK assignments toward a usable last-known hostile track.
- [x] Apply posture-specific group behavior, combat mode, speed, and formation.
- [x] Re-evaluate and update existing assignments when posture changes.
- [x] Debounce repeated attack-track retasking and preserve HOLD positions.
- [x] Restore original group settings when assignments are safely released or cancelled.
- [x] Add optional defensive-ring radius to objective registration.
- [ ] Calibrate force-ratio thresholds and ring placement in Arma singleplayer and dedicated multiplayer.
- [ ] Add terrain-aware defensive position selection and combined-arms coordination.


## Milestone 1.4.0 — Coordinated objective operations (source implemented; runtime validation pending)
- [x] Coordinate assigned groups by objective and posture using stable group keys.
- [x] Rank assault elements by living strength with a modest mounted-group capability bonus.
- [x] Assign ATTACK roles: ASSAULT, SUPPORT, and RESERVE.
- [x] Assign DEFEND roles: SECURITY and DEFENDER.
- [x] Assign REINFORCE roles: ANCHOR and RESERVE.
- [x] Generate role-specific attack support and reinforcement staging positions.
- [x] Publish persistent objective-operation phases and assignment/role counts.
- [x] Track threat and force-ratio changes between commander cycles.
- [x] Add diagnostics for invalid roles and operation records.
- [ ] Validate multi-group role stability and waypoint behavior in Arma.
- [ ] Replace geometric support/ring placements with terrain-aware position selection.
- [ ] Add explicit fire-support, artillery, aviation, and combined-arms execution adapters.


## Milestone 1.5.0 — Terrain-aware tactical positioning (source implemented; runtime validation pending)
- [x] Add a bounded candidate selector for preferred tactical destinations.
- [x] Reject water candidates and terrain slopes above the configured 45 percent ceiling.
- [x] Score cover from terrain buildings, trees, bushes, rocks, walls, and bunkers.
- [x] Include relative elevation and road-exposure terms in the role-specific score.
- [x] Retain last-known hostile-track spacing for assault, support, and reserve elements.
- [x] Add a 30-minute result cache with a 256-entry cap.
- [x] Expose per-cycle positioning metrics in commander state and read-only diagnostics.
- [x] Add a mission-side terrain-positioning smoke test and update coordinated-operation expectations.
- [ ] Validate candidate quality across flat, mountainous, forested, urban, and coastal terrains.
- [ ] Measure server cost with 10, 25, and 50 assigned groups on a dedicated server.
- [ ] Add pathability and line-of-sight checks only after profiling the terrain selector in-game.


## Milestone 1.6.0 — Approach and overwatch planning
- [x] Score sampled approach corridors for terrain gradient, water, road exposure, and known-track visibility.
- [x] Test two bounded lateral endpoint alternatives when the direct corridor is high-risk.
- [x] Select terrain-adjusted ATTACK/SUPPORT overwatch candidates using approximate visibility to last-known tracks.
- [x] Bound route and overwatch caches and expose performance/quality counters to diagnostics.
- [x] Add a server-side smoke test for route scoring, LOS fallback, and cache behavior.
- [ ] Validate route pathability and AI movement on flat, forest, urban, mountainous, and coastal maps.
- [ ] Profile checkVisibility and route scoring at 10, 25, and 50 assigned groups on a dedicated server.
- [ ] Validate SUPPORT line-of-sight behavior against actual units and building/vegetation LODs in Arma.


## Milestone 1.7.0 — Adaptive movement and route recovery (source implemented; runtime validation pending)
- [x] Assess route progress using leader displacement and distance-to-task change.
- [x] Use longer grace periods for mounted groups and long-distance assignments.
- [x] Pause stall timers during COMBAT without losing combat-pause telemetry.
- [x] Select a bounded lateral recovery waypoint for stalled groups using terrain-adjusted positions and two-leg route-risk scores.
- [x] Cap route-recovery planning at three requests per commander cycle.
- [x] Restore the original objective destination after the intermediate recovery point is reached.
- [x] Preserve existing waypoint retry and terminal cooldown fallback when no recovery route is suitable.
- [x] Add diagnostics and a movement recovery smoke test.
- [ ] Validate recovery on blocked roads, steep terrain, urban clutter, and narrow passages in Arma.
- [ ] Validate COMBAT pause/resume timing with real AI engagement behavior.


## Milestone 1.8 — Coordinated attack movement (source implemented; runtime validation pending)
- [x] Add SUPPORT_DEPLOYMENT, ASSAULT_ADVANCE, and RESERVE_COMMIT phases per active ATTACK objective.
- [x] Hold assault elements until support reaches its assigned overwatch position or the 300-second safety timeout expires.
- [x] Keep reserves staged until assault reaches the target area or the 420-second assault timeout expires.
- [x] Move committed reserves to staggered second-line positions behind the assault.
- [x] Apply role-aware ATTACK group and waypoint settings.
- [x] Publish attack movement state and diagnostics.
- [ ] Validate phase transitions, timeout behavior, player insertion, combat pauses, and locality changes on a dedicated server.
- [ ] Calibrate timeouts and distances across infantry, mechanized, and mixed force compositions.


## Milestone 1.9 — Combined-arms support asset coordination (source implemented; runtime validation pending)
- [x] Register existing server-local AI combat-support groups by explicit role.
- [x] Queue mission-defined and intelligence-driven support requests.
- [x] Allocate compatible same-side assets by role, priority, and distance.
- [x] Select terrain-adjusted staging positions and score sampled approach risk.
- [x] Track deployment, stationing, locality wait, release, expiry, and loss states.
- [x] Prevent registered support groups from also being assigned as reserves, transport crews, or ordinary objective groups.
- [x] Add diagnostics and a mission smoke test.
- [ ] Validate vehicle crew locality, modded vehicle roles, and request recovery in Arma.
- [ ] Add actual artillery, aviation, and fire-support execution adapters in later milestones.


## Milestone 2.0.0 — Combined-arms combat execution (source implemented; runtime validation pending)
- [x] Separate combat-asset deployability from engagement readiness.
- [x] Preserve bounded live hostile entity references from the automatic AI sensor pipeline.
- [x] Require the assigned weapon operator to independently know the hostile entity.
- [x] Require current VIEW visibility, role/category compatibility, and range before issuing direct-fire orders.
- [x] Issue bounded `doTarget`/`doFire` orders to the selected local weapon operator.
- [x] Add per-asset target cooldowns and a three-order-per-cycle limit.
- [x] Add mission-level live-fire disable switch, diagnostics, and a smoke test that defaults fire off.
- [ ] Validate vehicle turrets, gunner/commander assignment, ammo reporting, and target knowledge across vanilla/RHS/CUP vehicles.
- [ ] Validate anti-air target selection and weapon behavior with dedicated test missions.
- [ ] Implement separate artillery and aviation fire-support adapters after their mission-specific interface contracts are defined.


## Milestone 2.0.1 — Combat engagement hardening
- [x] Centralize live target validation for current and retained targets.
- [x] Clear a previous engagement immediately when its target, operator, vehicle, knowledge, visibility, range, or role compatibility becomes invalid.
- [x] Preserve target-switch cooldown only while the old engagement remains valid.
- [x] Clear retained object references on request release and deferred locality cleanup.
- [x] Diagnose ENGAGING records missing valid target/operator/vehicle references.
- [ ] Validate target switching, turret operator changes, and cease-fire behavior in Arma on dedicated server.
