# RAV_HC_AI

**Revamped Artificial Leader** — a compatibility-first Arma 3 AI commander framework informed by NR6-HAL.

## Current development status — 1.2.1 objective lifecycle hardening

RAV is a modular, server-authoritative AI command framework. This is an active development build, not a complete NR6-HAL replacement and not a production-verified release.

### Implemented source systems
- Server-side initialization, bounded strategic scheduler, logging, read-only diagnostics, and group snapshots.
- Objective registration/removal with priority, group capacity, assignment range, and configurable arrival radius.
- Stable mission-local group keys and persistent objective-assignment records.
- Objective planning that reserves capacity across commander cycles and avoids repeatedly reassigning groups that already have a task.
- Task lifecycle verification: arrival, objective removal, objective movement, player takeover, group loss, and locality loss/return.
- RAV-owned waypoint integrity: restores a missing RAV waypoint, prevents duplicate tagged waypoints, and removes only RAV-tagged MOVE waypoints during cleanup.
- Stuck-route detection with two bounded waypoint retries, combat deferral, terminal failure state, and retry cooldown.
- Mission-script API for manually releasing a group's RAV objective assignment.
- Friendly force snapshots, contact reporting, AI-observed reconnaissance, contact classification/fusion/expiry, and conservative tactical posture recommendations.
- Automatic reinforcement requests based on objective threat and local friendly-force ratio; dispatch uses mission-registered reserves only.
- Existing ground transport registration and passenger movement state machine.
- Supply point stock ledgers, prioritized stock requests, ground supply-delivery tasking, failed-delivery reconciliation, and explicit stock-backed service calls.
- On-demand diagnostics including objective assignment state counts and integrity warnings.

### Important limitations
- The NR6-HAL compatibility addon remains a scaffold; legacy module classes, `NR6_fnc_*` entry points, and legacy globals are not mapped yet.
- Headless-client locality handoff is not implemented. Groups that leave server locality enter `WAIT_LOCALITY`; RAV will not remote-command them.
- Player-containing groups are excluded from autonomous tasking. A player joining an assigned group causes RAV to release that assignment when safe cleanup is possible.
- Reconnaissance uses Arma AI target knowledge and last-known positions; it is not a magical sensor.
- Tactical postures influence scoring and task selection but do not yet implement complete combat doctrine, artillery control, air tasking, or combined-arms coordination.
- Reinforcements require mission-registered reserve groups; the system does not spawn new units.
- Transport uses existing registered ground vehicles and crews. It does not spawn vehicles, teleport passengers, perform air transport, or guarantee route/path success.
- Supply deliveries currently track inventory movement between supply points; they do not create physical cargo objects. Explicit service calls are narrow adapters and are not automatic field resupply.
- Vehicle AMMO service uses Arma's `setVehicleAmmo 1` after validation; compatibility with all modded vehicle ammunition systems must be tested.
- No PBO compilation or in-game runtime validation has been completed.

## Requirements
- Arma 3 (server and client versions should match).
- CBA_A3.
- Arma 3 Tools / Addon Builder for packaging PBOs.

## Repository layout
- `addons/rav_main`: base addon declaration.
- `addons/rav_core`: initialization, state, scheduler, logging, diagnostics, and group snapshots.
- `addons/rav_commander`: objectives, intelligence, assessments, tactical decisions, planning, and assignment lifecycle.
- `addons/rav_reinforcements`: reserve registration and reinforcement request/dispatch lifecycle.
- `addons/rav_transport`: existing ground transport asset and passenger request state machine.
- `addons/rav_logistics`: supply stock, requests, ground delivery, recovery, and explicit service adapters.
- `addons/rav_compat`: reserved for future NR6-HAL mission-facing compatibility.
- `docs`: architecture, APIs, roadmap, and test plans.

## Packaging
Build each folder inside `addons` as its own PBO with Arma 3 Tools Addon Builder. Preserve each `$PBOPREFIX$` file and use its exact value as the PBO prefix. Place resulting PBOs in the mod's `addons` directory. See `docs/ADDON_BUILDER_GUIDE.md`.

## Server setup
Load RAV_HC_AI and CBA_A3 on the dedicated server and clients. CBA_A3 must load before RAV. Start on a disposable test mission. Strategic state is server-authoritative; mission authors retain control of mission-wide `CfgRemoteExec` policy.

## Registering objectives

```sqf
[
    "OBJ_ALPHA",
    west,
    getMarkerPos "obj_alpha",
    75,      // priority: 0-100
    2,       // maximum assigned groups
    10000,   // maximum assignment range in metres
    125      // arrival radius in metres
] call rav_fnc_registerObjective;
```

Existing missions using the original six arguments remain compatible; the seventh arrival-radius argument is optional and defaults to 100 metres.

Remove an objective with:

```sqf
"OBJ_ALPHA" call rav_fnc_unregisterObjective;
```

Release a group's RAV assignment without removing the objective:

```sqf
[group myAIUnit] call rav_fnc_releaseAssignment;
```

The server performs cleanup. If the group is not server-local at release time, cleanup is deferred until locality returns.

## Explicit supply-point services

Mission scripts may apply stocked services to server-local targets within 30 m of a registered supply point:

```sqf
["MAIN_DEPOT", vehicle myAIUnit, "FUEL"] call rav_fnc_serviceAtSupplyPoint;
["MAIN_DEPOT", vehicle myAIUnit, "AMMO"] call rav_fnc_serviceAtSupplyPoint;
["MAIN_DEPOT", group myAIUnit, "MEDICAL"] call rav_fnc_serviceAtSupplyPoint;
```

Each successful action consumes one stock unit. AMMO/FUEL apply to vehicles; MEDICAL applies to groups. REPAIR supports vehicles or groups. These are explicit service actions, not automatic battlefield resupply.

## Diagnostics

On the server, run:

```sqf
[] call rav_fnc_runDiagnostics;
```

The result is returned as a HashMap and stored in `missionNamespace` as `rav_last_diagnostics`. Diagnostics are read-only and do not replace runtime testing.

## Validation status

This package includes static source/configuration checks and ZIP integrity checks. No Addon Builder PBO build, Arma startup test, dedicated-server test, or mission regression test has been completed. Do not treat this package as a verified playable release.
