# RAV_HC_AI

**Revamped Artificial Leader** — a compatibility-first Arma 3 AI commander framework informed by NR6-HAL.

## Current development status — 1.1.1 code and packaging hardening

RAV is a modular, server-authoritative AI command framework. This is an early development build, not a complete NR6-HAL replacement and not a production-ready release.

### Implemented source systems
- Server-side initialization, bounded strategic scheduler, logging, and read-only diagnostics.
- Mission objective registration/removal and objective threat/defense assessment.
- Friendly force snapshots and basic objective assignment for eligible server-local AI-only groups.
- Mission-fed hostile contact reporting, AI-observed contact scanning, contact classification, fusion, and expiry.
- Conservative DEFEND, REINFORCE, ATTACK, and HOLD recommendations.
- Basic MOVE waypoint execution for eligible groups.
- Explicit reinforcement reserve registration, queued requests, dispatch, and release lifecycle.
- Existing ground transport registration and passenger movement state machine.
- Supply point stock ledgers, prioritized stock requests, ground supply-delivery tasking, and explicit failed-delivery reconciliation.
- On-demand diagnostics for objectives, reserves, transport assets, supply points, and delivery records.

### Important limitations
- The NR6-HAL compatibility addon is a scaffold; legacy module classes, `NR6_fnc_*` entry points, and legacy globals are not mapped yet.
- Headless-client locality handoff is not implemented. Only server-local AI groups and vehicles can be commanded.
- Player-containing groups are excluded from autonomous tasking and automatic reconnaissance.
- Reconnaissance uses Arma AI target knowledge and last-known positions; it is not a magical sensor.
- Tactical postures influence planning/assignment; they do not implement full combat doctrine, artillery control, air tasking, or combined-arms behavior.
- Reinforcements require mission-registered reserve groups and explicit requests; automatic need-based generation is not implemented.
- Transport uses existing registered ground vehicles and crews. It does not spawn vehicles, teleport passengers, perform air transport, or guarantee route/path success.
- Supply deliveries move inventory records between supply points using ground transport. They do not create physical cargo objects or automatically refuel, rearm, repair, or heal assets.
- Failed deliveries with reserved stock require an explicit `RETURN_TO_SOURCE` or `MARK_LOST` decision.
- No PBO compilation or in-game runtime validation has been completed.

## Requirements
- Arma 3 (server and client versions should match).
- CBA_A3.
- Arma 3 Tools / Addon Builder for packaging PBOs.

## Repository layout
- `addons/rav_main`: base addon declaration.
- `addons/rav_core`: initialization, state, scheduler, logging, diagnostics, and group snapshots.
- `addons/rav_commander`: objectives, intelligence, assessments, tactical recommendations, assignment, and waypoint execution.
- `addons/rav_reinforcements`: reserve registration and reinforcement request/dispatch lifecycle.
- `addons/rav_transport`: existing ground transport asset and passenger request state machine.
- `addons/rav_logistics`: supply stock, requests, ground delivery, and recovery.
- `addons/rav_compat`: reserved for future NR6-HAL mission-facing compatibility.
- `docs`: architecture, APIs, roadmap, and test plans.

## Packaging
Build each folder inside `addons` as its own PBO with Arma 3 Tools Addon Builder. Preserve each `$PBOPREFIX$` file and use its exact value as the PBO prefix. Place resulting PBOs in the mod's `addons` directory. See `docs/ADDON_BUILDER_GUIDE.md`.

## Server setup
Load RAV_HC_AI and CBA_A3 on the dedicated server and clients. CBA_A3 must load before RAV. Start on a disposable test mission. Strategic state is server-authoritative; mission authors retain control of mission-wide `CfgRemoteExec` policy.

## Diagnostics
On the server, run:

```sqf
[] call rav_fnc_runDiagnostics;
```

The result is returned as a HashMap and stored in `missionNamespace` as `rav_last_diagnostics`. Diagnostics are read-only and do not replace runtime testing.

## Validation status
Static source/config checks and ZIP integrity checks are performed for this package. No Addon Builder PBO build, Arma startup test, dedicated-server test, or mission regression test has been completed. Do not treat this package as a verified playable release.

## Explicit supply-point service
Mission scripts may apply stocked services to a server-local friendly vehicle or group within 30 m of a registered supply point:

```sqf
["MAIN_DEPOT", vehicle player, "FUEL"] call rav_fnc_serviceAtSupplyPoint;
["MAIN_DEPOT", group player, "MEDICAL"] call rav_fnc_serviceAtSupplyPoint;
```

The target must be server-local and same-side as the supply point. Each successful service consumes one stock unit. AMMO and FUEL apply to vehicles; REPAIR applies to vehicles or groups; MEDICAL applies to groups. The service call is explicit and does not automatically service player assets.

## Automatic reinforcement requests
The commander now creates deduplicated reinforcement requests when an objective has a meaningful reported threat and its estimated local force ratio falls below the configured threshold. It dispatches only registered, eligible reserves; it does not spawn units. Automatic requests have a five-minute retry cooldown after terminal completion/failure.
