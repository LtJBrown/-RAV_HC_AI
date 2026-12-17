# RAV_HC_AI

**Revamped Artificial Leader** — a compatibility-first Arma 3 AI commander framework informed by NR6-HAL.

## Current development status — 2.0.1 combat engagement hardening

RAV is a modular, server-authoritative AI command framework. This is an active development build, not a complete NR6-HAL replacement and not a production-verified release.

### Implemented source systems
- Server-side initialization, bounded strategic scheduler, logging, read-only diagnostics, and group snapshots.
- Objective registration/removal with priority, group capacity, assignment range, configurable arrival radius, and configurable defensive-ring radius.
- Stable mission-local group keys and persistent objective-assignment records.
- Objective planning that reserves capacity across commander cycles and avoids repeatedly reassigning groups that already have a task.
- Task lifecycle verification: arrival, objective removal, objective movement, player takeover, group loss, and locality loss/return.
- RAV-owned waypoint integrity: restores a missing RAV waypoint, prevents duplicate tagged waypoints, and removes only RAV-tagged MOVE waypoints during cleanup.
- Adaptive assignment movement monitoring using leader displacement and distance-to-task progress, with mounted/long-route timeouts and explicit movement states.
- Combat-aware movement pauses that preserve telemetry and grant a fresh grace window after contact.
- One terrain-adjusted lateral recovery waypoint for a stalled assignment; the original tactical task is restored after the detour, with existing retries and cooldown as fallback.
- Mission-script API for manually releasing a group's RAV objective assignment.
- Friendly force snapshots, contact reporting, AI-observed reconnaissance, contact classification/fusion/expiry, and confidence-weighted objective threat assessment with a selected last-known attack track.
- Actionable DEFEND / REINFORCE / ATTACK / HOLD doctrine: defenders occupy separated ring positions, reinforcements concentrate at the objective, attacks move toward a confidence-weighted last-known hostile track, and hold tasks preserve their current position. Existing assignments are posture-updated and retasked with a 120-second attack-track retarget debounce.
- Group-level tactical settings (behavior, combat mode, speed, and formation) are applied per posture and restored when an assignment is released or cancelled.
- Coordinated objective elements: strongest group is assigned ASSAULT, second group SUPPORT, remaining groups RESERVE; defensive groups are divided into SECURITY/DEFENDER elements; reinforcement groups are divided into ANCHOR/RESERVE elements.
- Role-specific destinations: assault groups stage short of the hostile last-known track, support groups receive lateral support positions, reserves receive staggered staging positions, and reinforcement reserves occupy an inner staging ring.
- Terrain-aware task-position selection scores a bounded set of nearby land candidates for water exclusion, terrain slope, nearby buildings/trees/bushes/rocks/walls, relative elevation, road exposure, near-building clearance, and role-specific spacing from the last-known hostile track.
- Cached terrain-position results with a bounded mission cache, per-commander-cycle query metrics, and diagnostic reporting for candidate evaluation/rejection counts.
- Sampled approach-corridor scoring from each group's current position to candidate objective destinations, using terrain gradient, water crossings, road exposure, and visibility from side-scoped hostile last-known tracks.
- Bounded lateral route alternatives when a direct approach corridor receives a high risk score; alternatives retain terrain scoring and a distance penalty to avoid arbitrary detours.
- Dedicated SUPPORT overwatch candidate selection with terrain scoring and approximate `checkVisibility` evaluation against the selected hostile last-known track.
- Bounded 45-second approach-route cache and 90-second overwatch cache, with hard entry limits and diagnostic counters.
- Route-recovery planning is globally capped at three candidate-planning calls per commander cycle; additional stalled groups use the existing waypoint retry fallback.
- Coordinated ATTACK movement phases: SUPPORT_DEPLOYMENT, ASSAULT_ADVANCE, and RESERVE_COMMIT. Assault elements hold at their current rally position until the support element reaches its assigned overwatch point or the 300-second support setup timeout expires.
- Reserve elements hold at their staggered staging points until the assault reaches the tracked target area or the 420-second assault phase timeout expires; committed reserves move to a staggered second line behind the assault.
- Role-aware group and waypoint settings: ASSAULT uses the attack posture, SUPPORT uses controlled limited-speed settings, and RESERVE uses a measured normal-speed posture. Role changes are applied without replacing the saved original group settings.
- Persistent per-objective attack movement state and diagnostics for phase changes, support readiness/timeouts, assault release, and reserve commitment.
- Persistent objective-operation picture with UNASSIGNED, DEPLOYING, CONSOLIDATING, ON_STATION, ATTACKING, CONTESTED, and WAIT_LOCALITY phases, including role counts and threat/force-balance trends.
- Automatic reinforcement requests based on objective threat and local friendly-force ratio; dispatch uses mission-registered reserves only.
- Mission-registered combined-arms support assets with ARMOR, ANTI_ARMOR, ANTI_AIR, MECHANIZED, and GENERAL roles.
- Manual support-request API plus automatic requests generated from recent side-scoped ARMORED, AIR, and GROUND_VEHICLE intelligence tracks when a compatible asset is registered.
- Priority-based support asset allocation, terrain-aware staging positions, sampled approach-risk selection, and DEPLOYING / ON_STATION / WAIT_LOCALITY lifecycle tracking.
- Controlled direct-fire execution against live entities carried by fresh AI_SENSOR contacts, with readiness, role/category, operator AI-group knowledge (queried with `knowsAbout`), current visibility, and range checks.
- Retained engagements are revalidated every commander cycle; target/operator/platform changes clear stale focus immediately, target-switch cooldown is honored only while the prior target remains valid, and same-target orders are refreshed after their reissue interval.
- Safe support release with tagged-waypoint cleanup and restoration of the support group's original behavior, combat mode, speed, formation, and previous current waypoint.
- Mutual-exclusion checks prevent a registered combat-support group from also being assigned as a reserve, transport crew, or ordinary objective group.
- Existing ground transport registration and passenger movement state machine.
- Supply point stock ledgers, prioritized stock requests, ground supply-delivery tasking, failed-delivery reconciliation, and explicit stock-backed service calls.
- On-demand diagnostics including objective assignment state counts, coordinated-role integrity, objective-operation phases, retained combat-engagement validation, and warnings.

### Important limitations
- The NR6-HAL compatibility addon remains a scaffold; legacy module classes, `NR6_fnc_*` entry points, and legacy globals are not mapped yet.
- Headless-client locality handoff is not implemented. Groups that leave server locality enter `WAIT_LOCALITY`; RAV will not remote-command them.
- Player-containing groups are excluded from autonomous tasking. A player joining an assigned group causes RAV to release that assignment when safe cleanup is possible.
- Reconnaissance uses Arma AI target knowledge and last-known positions; it is not a magical sensor.
- Tactical doctrine remains bounded. Approach evaluation and stalled-route recovery sample straight-line corridor segments; they are not engine pathfinding, road-network routing, or a guarantee that AI can traverse the route. The route-risk visibility model treats hostile last-known contact coordinates as approximate observation points; it does not inspect live hostile positions. SUPPORT selects a candidate with approximate line of sight to the last-known track, but this is not an actual enemy sighting, fire-control solution, suppressive-fire command, or guarantee of weapon effectiveness. Ballistics, optics, weather, firing arcs, artillery, CAS, and air tasking are not implemented. When no suitable candidate is found, RAV falls back to a terrain-adjusted support position and records the no-LOS result. Combined-arms support now includes bounded direct-fire orders from registered local AI vehicle assets, but not artillery missions, CAS, aviation tasking, weapon-specific ammunition classification, or HC handoff.
- Objective-operation phases describe RAV tasking/progress only. They do not infer capture, ownership, or mission completion; mission logic remains responsible for those states.
- Terrain sampling is bounded to 17 candidates per uncached request and cached for 30 minutes; first-time selection can still add server work when many groups receive new or changed tasks.
- Reinforcements require mission-registered reserve groups; the system does not spawn new units.
- Transport uses existing registered ground vehicles and crews. It does not spawn vehicles, teleport passengers, perform air transport, or guarantee route/path success.
- Supply deliveries currently track inventory movement between supply points; they do not create physical cargo objects. Explicit service calls are narrow adapters and are not automatic field resupply.
- Vehicle AMMO service uses Arma's `setVehicleAmmo 1` after validation; compatibility with all modded vehicle ammunition systems must be tested.
- Coordinated attack phases are tasking gates, not fire-control or suppression automation. SUPPORT is considered ready when it reaches its assigned overwatch destination; this does not prove that it has visual contact with an enemy. Timeouts intentionally release the next element if the preceding element cannot report ready.
- No PBO compilation or in-game runtime validation has been completed.

## Combined-arms support assets (1.9.0)

Register existing AI groups on the server. Vehicle-oriented roles require at least one living crew member inside a vehicle; all registered groups must be server-local and AI-only.

```sqf
["BLUFOR_TANK_1", group tankCrewLeader, "ARMOR", 70, 2500] call rav_fnc_registerCombatAsset;
["BLUFOR_AA_1", group aaCrewLeader, "ANTI_AIR", 85, 4000] call rav_fnc_registerCombatAsset;
```

Manual request example (target position must be a known/last-known intelligence coordinate):

```sqf
["REQ_OBJ_ALPHA_AA", "OBJ_ALPHA", "ANTI_AIR", _knownTrackPosition, "TRACK_001", 90, 1800] call rav_fnc_requestCombatSupport;
```

Release or unregister:

```sqf
["REQ_OBJ_ALPHA_AA", "Mission no longer requires support", "COMPLETE"] call rav_fnc_releaseCombatSupport;
["BLUFOR_AA_1"] call rav_fnc_unregisterCombatAsset;
```

Automatic request generation maps ARMORED contacts to ANTI_ARMOR assets, AIR contacts to ANTI_AIR assets, and GROUND_VEHICLE contacts to ARMOR assets. It creates no request when no compatible registered asset exists. Support assets are only moved to a selected support/staging position; actual weapons employment remains under normal Arma AI behavior and mission logic.

## Requirements
- Arma 3 (server and client versions should match).
- CBA_A3.
- Arma 3 Tools / Addon Builder for packaging PBOs.

## Repository layout
- `addons/rav_main`: base addon declaration.
- `addons/rav_core`: initialization, state, scheduler, logging, diagnostics, and group snapshots.
- `addons/rav_commander`: objectives, intelligence, assessments, tactical decisions, assignment lifecycle, coordinated element roles, and objective-operation tracking.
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
    125,     // arrival radius in metres
    200      // defensive ring radius in metres
] call rav_fnc_registerObjective;
```

Existing six-argument objective calls remain compatible. The seventh argument sets arrival radius (25–500 m, default 100 m); the eighth sets defensive-ring radius (50–600 m, default 150 m).

Remove an objective with:

```sqf
"OBJ_ALPHA" call rav_fnc_unregisterObjective;
```

Release a group's RAV assignment without removing the objective:

```sqf
[group myAIUnit] call rav_fnc_releaseAssignment;
```

The server performs cleanup. If the group is not server-local at release time, cleanup is deferred until locality returns.

## Objective operation status

RAV publishes a server-side operational picture for each active objective:

```sqf
private _operations = missionNamespace getVariable ["rav_objective_operations", createHashMap];
private _mainAO = _operations getOrDefault ["OBJ_ALPHA", createHashMap];

if (count _mainAO > 0) then {
    diag_log format [
        "OBJ_ALPHA phase=%1 posture=%2 assigned=%3 active=%4 arrived=%5 roles=%6",
        _mainAO getOrDefault ["phase", "UNKNOWN"],
        _mainAO getOrDefault ["posture", "HOLD"],
        _mainAO getOrDefault ["assignedGroups", 0],
        _mainAO getOrDefault ["activeGroups", 0],
        _mainAO getOrDefault ["arrivedGroups", 0],
        _mainAO getOrDefault ["roleCounts", createHashMap]
    ];
};
```

Operation phases describe RAV's tasking state; they do not replace mission ownership/capture logic.

## Terrain-aware tactical positioning

Terrain selection is performed by `rav_fnc_selectTacticalPosition` and is automatically used by the coordinated objective-position resolver. The selector considers nearby land candidates, local slope, terrain cover objects, relative elevation, and road exposure.

Approach routing uses `rav_fnc_evaluateApproachRoute` to score a small set of terrain samples between a group's current position and candidate destination. If the direct corridor is high-risk, the resolver tests two lateral endpoint alternatives. This does not call the Arma path planner and does not guarantee AI pathability.

ATTACK/SUPPORT tasking uses `rav_fnc_selectOverwatchPosition` to evaluate a bounded set of terrain-adjusted positions against the hostile last-known coordinate using `checkVisibility`. The result is an approximate observation/overwatch position, not a guarantee that an actual hostile unit is visible or can be engaged.

Metrics for terrain selection, approach sampling, route-cache hits, overwatch candidates, and cache sizes are published in `terrainPositioning` and in the read-only diagnostics result under `counts.terrainPositioningStats`. Run `tests/terrain_positioning_smoke.sqf` and `tests/approach_overwatch_smoke.sqf` in a disposable mission.

## Coordinated attack movement (1.8.0)

ATTACK objectives use a three-phase movement sequence. `SUPPORT_DEPLOYMENT` holds the ASSAULT element at its current position while SUPPORT moves to its assigned overwatch point. When SUPPORT reaches that point, or after a 300-second setup timeout, the phase advances to `ASSAULT_ADVANCE`. RESERVE elements remain at their staging positions during this phase. Once the assault group reaches within 350 m of the selected hostile last-known track (or its assigned standoff destination is reached), the phase advances to `RESERVE_COMMIT`. A 420-second assault timeout provides a fallback if the assault cannot report arrival.

The state is available server-side through:

```sqf
private _states = missionNamespace getVariable ["rav_attack_movement_states", createHashMap];
private _state = _states getOrDefault ["OBJ_ALPHA", createHashMap];
```

The decision record in `rav_tactical_decisions` also contains `movementPhase`, `supportReady`, `supportRequired`, `supportReadyCount`, `supportTimedOut`, `assaultReleased`, `reserveCommitted`, and `movementPhaseReason`. The objective-operation picture publishes the same phase and support/reserve summary. These phases coordinate movement only; they do not represent suppression, fire superiority, confirmed enemy visibility, objective capture, or combat effectiveness.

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


## Combined-arms combat execution (2.0.0)

RAV can now issue bounded direct-fire support orders from an ON_STATION registered vehicle asset, but only against live entity references carried by a fresh AI_SENSOR contact. The assigned weapon operator's AI group must know the target (`knowsAbout` threshold; Arma evaluates unit knowledge at group scope), and the target must be currently visible through the VIEW visibility check, it must be hostile, category-compatible with the asset role, and within the configured role/range limit. Coordinate-only mission reports do not supply object references and cannot trigger fire orders. `rav_combat_support_live_fire` defaults to `true`; set it to `false` to disable RAV direct-fire orders while retaining asset deployment and diagnostics. This system does not issue artillery missions, CAS, aircraft flight tasking, or remote commands to non-local groups.

Asset readiness is split into deployability and engagement readiness. An asset may be able to deploy but not engage due to ammunition, crew, fuel, damage, or weapon-operator limitations. Readiness and engagement status are available through `rav_core_state` and the read-only diagnostics. Run `tests/combat_execution_smoke.sqf` in a disposable mission; live fire is opt-in for that test only.

## Validation status

This package includes static source/configuration checks and ZIP integrity checks. No Addon Builder PBO build, Arma startup test, dedicated-server test, or mission regression test has been completed for this development build. Do not treat this package as a verified playable release.
