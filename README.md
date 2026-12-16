# RAV_HC_AI
**Revamped Artificial Leader** — a compatibility-first Arma 3 AI commander modernization project informed by NR6-HAL.

## Current status — 1.1.0 system diagnostics development build

Included systems:
- Server-side core initialization, bounded strategic scheduler, and on-demand state diagnostics.
- Mission objective registration and removal.
- Friendly force assessment.
- Objective assignment using priority, distance, and capacity limits.
- Mission-fed intelligence contact reporting with expiry.
- Automatic AI-observed hostile contact reporting using Arma target knowledge.
- Side-scoped intelligence so each commander evaluates reports available to its own side.
- Contact classification for infantry, armor, aircraft, naval, ground vehicles, and static weapons.
- Multi-source contact fusion using observer-specific position uncertainty.
- Category- and uncertainty-weighted objective threat estimates.
- Coarse objective threat and friendly-defense estimates.
- DEFEND, REINFORCE, ATTACK, and HOLD planning recommendations.
- Basic MOVE waypoint execution for eligible server-local AI-only groups.

**This is an early development build, not a complete NR6-HAL replacement and not yet verified in-game.** Automatic reconnaissance and initial multi-source intelligence fusion are implemented using server-local AI knowledge. It is not a magical sensor: only contacts known to eligible friendly AI groups are reported, and positions use Arma last-known target knowledge. Player groups and headless-client-local groups are not sensor sources yet. Tactical postures currently influence assignment scoring; they do not yet implement full combat doctrine.

## Requirements
- Arma 3 (server and client versions should match).
- CBA_A3.
- Arma 3 Tools / Addon Builder for packaging PBOs.

Build and package the addons with Arma 3 Tools Addon Builder.

## Repository layout
- `addons/rav_main`: base addon declaration.
- `addons/rav_core`: initialization, state, diagnostics, scheduler, and group snapshot.
- `addons/rav_commander`: objectives, intelligence contacts, assessments, tactical recommendations, assignment, and waypoint execution.
- `addons/rav_compat`: reserved for NR6-HAL mission-facing compatibility; compatibility is not implemented yet.
- `addons/rav_transport`: transport asset registration, request queue, and transport state machine.
- `addons/rav_reinforcements`: planned reinforcement system scaffold.
- `docs`: architecture, audit, roadmap, integration, and test notes.
- `tests`: planned mission-based regression scenarios.

## Packaging
Use Arma 3 Tools **Addon Builder** to build each folder inside `addons` as its own PBO. Preserve the `$PBOPREFIX$` file from each addon folder and use the included prefix value. The resulting PBOs belong in the mod's `addons` directory. See `docs/ADDON_BUILDER_GUIDE.md` for the packaging workflow.

## Server setup
Load the resulting mod on the dedicated server and all clients. CBA_A3 must load before RAV_HC_AI. Start testing on a disposable mission before using it in a live operation.

The core currently starts its commander loop on the server. Mission authors retain control of mission-wide `CfgRemoteExec` policy. Headless-client locality handoff is not implemented.

## Validation status
The source tree and addon registration have been reviewed for expected file placement. No PBO build, Arma startup test, dedicated-server test, or mission regression test has been completed. Do not treat this package as a production-ready release.

- Registered reserve pools with role tags and priority.
- Mission-defined supply points with side-owned AMMO, FUEL, REPAIR, and MEDICAL stock.
- Physical stock delivery between supply points using existing registered ground transport assets.
- Prioritized, expiring supply requests with atomic inventory fulfillment.
- Queued, expiring reinforcement requests.
- Side- and role-compatible reserve selection and dispatch.
- Explicit reserve release and lifecycle tracking.
- Registered existing transport vehicles with side, role, capacity, and priority.
- Ground transport requests with pickup, boarding, transit, and disembarkation phases.
- Supply point stock ledgers and prioritized supply requests.
- Physical supply convoy tasking between registered supply points.
- Failed-delivery inventory reconciliation with explicit refund or write-off decisions.
- On-demand integrity diagnostics for objectives, reserves, transport assets, supply stock, and delivery records.
- Queued AI group transport requests with pickup and destination positions.
- Server-side transport phases for pickup, boarding, transit, and disembarkation.
- Manual transport asset release with an onboard-passenger safety check.
- Vehicle-loss, request-expiry, and boarding-timeout failure states.

## Current limitations
Supply delivery currently moves inventory records between points; it does not create physical cargo objects or automatically repair/rearm/refuel units or vehicles. A vehicle/crew locality loss after stock reservation requires mission-side recovery and inventory reconciliation.

Transport is ground-vehicle focused and uses existing registered assets. It does not spawn vehicles, teleport passengers, perform threat-aware route planning, or automatically recover stranded groups. Passenger groups and transport assets must be server-local AI. Air transport, headless-client handoff, supply delivery, and in-game validation remain future work.

## Logistics recovery

Failed deliveries that still hold reserved stock require an explicit server-side decision. Use `rav_fnc_reconcileSupplyDelivery` with `RETURN_TO_SOURCE` to refund the original active source point, or `MARK_LOST` to write off the reserved stock. Review `docs/LOGISTICS_RECOVERY.md` before using this in a live mission.

## Diagnostics
Run `[] call rav_fnc_runDiagnostics;` on the server to inspect registered mission state. See `docs/DIAGNOSTICS.md`. The check is read-only and does not replace in-game testing.

## Next development priorities
1. Compile every addon with Arma 3 Tools Addon Builder and resolve config/script errors.
2. Run singleplayer, hosted multiplayer, and dedicated-server regression missions.
3. Validate supply convoy movement, inventory transfer, and recovery.
4. Add physical cargo loading and vehicle service adapters.
5. Add headless-client locality handoff and NR6-HAL mission/module compatibility adapters.
