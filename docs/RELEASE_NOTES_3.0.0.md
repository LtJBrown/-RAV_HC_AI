# RAV HC AI 3.0.0 — Release and capability summary

## What RAV is

RAV (Revamped Artificial Leader) is a modular, server-authoritative Arma 3 AI commander framework informed by NR6-HAL. It observes server-visible AI groups and AI-reported contacts, maintains objective tasks, coordinates registered support/reserve/transport assets, and exposes mission-side state and diagnostics. It is not yet a drop-in replacement for NR6-HAL.

## Implemented source systems

### Core and scheduling
- CBA-driven pre-init/post-init and server startup.
- Server-authoritative strategic state and a bounded commander scheduler (15-second cycle by default).
- Group snapshots, timestamped RPT logging, and read-only integrity diagnostics.
- No headless-client command handoff; groups that become non-local are tracked in locality-wait states rather than remote-commanded.

### Reconnaissance and objective command
- Server-side force snapshots and AI-observed hostile contacts.
- Contact classification, fusion, confidence/age handling, and expiry; decisions use known/last-known positions rather than hidden live enemy coordinates.
- Objective registration with side, priority, group capacity, assignment range, arrival radius, and defensive-ring radius.
- DEFEND / REINFORCE / ATTACK / HOLD posture decisions using threat, force ratio, and contact confidence.
- Persistent group assignment records, capacity reservations, arrival verification, objective removal/movement handling, player-takeover protection, locality waits, waypoint repair, retries, and release/cancel cleanup.
- Coordinated elements: ATTACK uses ASSAULT/SUPPORT/RESERVE; DEFEND uses SECURITY/DEFENDER; REINFORCE uses ANCHOR/RESERVE; HOLD uses GARRISON.
- ATTACK movement phases gate assault movement on support staging and reserve commitment on assault progress, with bounded timeout fallbacks.
- Terrain-aware positions, sampled approach-risk scoring, approximate overwatch visibility, bounded caches, and stalled-route recovery planning.
- A persistent objective-operation picture reports tasking phases and counts. It does not declare capture, ownership, or mission completion.

### Combined-arms support and combat execution
- Mission-registered AI support groups with ARMOR, ANTI_ARMOR, ANTI_AIR, MECHANIZED, and GENERAL roles.
- Manual and intelligence-driven support requests; same-side role/priority/distance allocation and terrain-aware staging.
- Bounded direct-fire support orders against live entity references from fresh AI_SENSOR contacts only when the target is hostile, visible, known to the assigned local weapon operator, within range, and role-compatible.
- Target claims/handoffs reduce duplicate assignments; retained engagements are revalidated and stale target/operator/vehicle focus is cleared.
- Mission control `rav_combat_support_live_fire` can disable RAV-issued direct-fire orders while leaving deployment/reporting intact.

### Recovery and asset readiness
- Mission-registered recovery platforms and repair/service points.
- Recovery profiles for CarX/TankX and configured modded vehicle classes/simulations.
- CarX uses the native tow-parent path; TankX uses the tracked rope/winch path. Nonstandard simulations require an explicit profile or custom handler.
- Recovery flow includes crew evacuation, recovery movement, service/repair, crew replacement/restoration, and return-to-available checks.
- Recovery and modded-vehicle physics must be tested against the mission's actual vehicle mods.

### Reinforcements
- Registration of existing server-local AI-only reserve groups.
- Prioritized, expiring reinforcement requests and automatic need generation from objective threat/force balance.
- Dispatch selects compatible same-side reserves; mission scripts must supply the reserve groups. RAV does not spawn replacements.

### Ground transport
- Registration of existing server-local transport vehicles and their AI crews, with side, role, capacity, and priority.
- Passenger request queue and state machine: `QUEUED -> TO_PICKUP -> BOARDING -> EN_ROUTE -> DISEMBARKING -> COMPLETE`.
- Expiry, vehicle/crew loss, boarding timeout, manual release, and tagged waypoint cleanup.
- No spawning, teleporting, airlift, or guarantee of route/path success.

### Logistics and supply command-and-control
- Side-owned supply points with AMMO, FUEL, REPAIR, and MEDICAL stock ledgers.
- Prioritized, expiring point-level stock requests with atomic fulfillment.
- Physical depot-to-point delivery tasks using already registered ground transport assets and crews. Stock is reserved at dispatch and credited to the destination only after delivery.
- 3.0.0 priority-aware supply planning. Default role weights: FORWARD 60, FOB 50, DEFAULT 30, DEPOT 5; shortage severity adds up to 40 points. Weights and stock targets are configurable.
- Pending-stock commitment accounting prevents the automated planner from repeatedly allocating the same unreserved depot surplus to multiple destinations.
- Readiness reporting includes point targets/shortages, pending outbound commitments, reserved shipments, projected available stock, and delivery lifecycle totals.
- Per-phase delivery watchdog (default 30 minutes; configurable between 60 seconds and 6 hours). A timed-out convoy fails but retains its stock reservation and transport ownership until physical recovery and explicit reconciliation.
- Failed deliveries can be reconciled as `RETURN_TO_SOURCE` or `MARK_LOST`. These operations must reflect what actually happened to the cargo.
- Explicit stock-backed service adapter supports vehicle ammo/fuel/repair and group repair/medical within 30 m of a supply point. It is not automatic field resupply; vehicle AMMO currently uses Arma `setVehicleAmmo 1` and may need mod-specific adapters.

## Mission setup — high-level

Load CBA and RAV on the server and clients. Register objectives, reserve groups, combat-support groups, recovery platforms, transport vehicles, and supply points from server-side mission setup. For automated logistics, configure role stock targets and ensure each side has active stocked source points plus registered transport assets. The examples and exact function signatures are in the repository README and milestone docs.

## Important limitations

- `rav_compat` is only a scaffold. Legacy NR6-HAL module classes, `NR6_fnc_*` entry points, and legacy globals are not mapped; this is not a drop-in NR6-HAL replacement.
- No headless-client locality handoff is implemented. Non-local groups wait; RAV does not remote-command them.
- Reconnaissance is based on Arma AI knowledge and last-known contacts, not a global sensor or hidden enemy positions.
- Terrain/approach/overwatch calculations are bounded heuristics, not engine pathfinding, robust road routing, or guaranteed line of sight/fire solutions.
- Objective-operation phases reflect RAV's tasking state only, not objective capture/ownership.
- Reinforcement, transport, combat-support, and logistics movement use mission-registered units/vehicles. RAV does not spawn vehicles, crews, reserve groups, stock, or cargo objects.
- Supply deliveries move logical ledger quantities between supply points. They do not instantiate physical cargo objects.
- Artillery tasking, CAS, aviation tasking/air transport, and HC handoff are not implemented.
- Modded vehicle turret, ammunition, rope/PhysX, and repair behavior need compatibility testing.

## Validation status

The GitHub source and addon registrations were inspected and static patch checks are included with this maintenance overlay. No Arma Addon Builder compilation, game startup, dedicated-server session, real convoy movement, live-fire test, or mod-compatibility matrix has been completed here. Treat 3.0.0 as a source milestone pending in-game validation, not as a runtime-certified release.
