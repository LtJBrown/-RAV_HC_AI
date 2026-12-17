# RAV HC AI 3.3.0 — Independent Side Commanders

## What changed

RAV now creates three separate commander instances on the authoritative server:

- `str west` — BLUFOR
- `str east` — OPFOR
- `str resistance` — Independent

Each instance owns its own commander state image. The state image includes objectives, force snapshots, observed contacts, tactical decisions, assignments, combat assets and requests, tracked-vehicle recovery assets, reserve groups and requests, transport assets and requests, supply points and requests, stock ledgers, deliveries, recovery records, operation status, caches, and diagnostics. At the first initialization pass, mission-wide Eden registrations are split by side into the corresponding state image.

The existing RAV tactical pipeline is reused, but it executes once per side with that side's group snapshot and objective list. The scheduler is server-serialized; it does not try to execute SQF in parallel. Each side has its own `nextCycleAt`, cycle interval, startup delay, debug setting, enabled state, callsign, cycle counter, and last-cycle timestamp. One side's cycle does not reuse another side's missionNamespace state.

## Eden configuration

Place a **RAV Independent Side Commander** for each side you want to customize. With no Commander modules present, all three side instances default to enabled. A Commander module can enable/disable its side and set its callsign.

Place a **RAV Commander Settings** module for each configured side. Its settings are now side-specific:

- Cycle interval: 5–300 seconds (default 15).
- Side startup delay: 0–3600 seconds (default 0).
- Debug output: independent per side.

The RAV Core module remains a mission-wide master enable and global startup delay. Disabling Core pauses all three instances. Disabling one Side Commander pauses only that side.

Objectives, combat assets, reserves, transports, and supply points continue to be placed and synchronized as in 3.2.0. They are assigned to their declared or detected side and loaded into that side's state image.

## Mission scripting

`rav_fnc_registerObjective` routes runtime objective creation to the objective's side instance. `rav_fnc_unregisterObjective` searches all side instances and removes matching IDs, so mission objective IDs should remain unique across sides. `rav_fnc_reportContact` routes reports to the observer side; a contact with `observerSide = sideUnknown` is copied to all three intelligence pictures. Runtime registration APIs for combat assets, recovery vehicles, reserves, transport vehicles, and supply points also route to the owning side.

For other mission scripting operations that read or mutate RAV ledgers after initialization (for example, releasing a side-specific asset or creating a transport/supply request), execute the code in the proper state context:

```sqf
[
    west,
    {
        ["OBJ_ALPHA", "Mission complete", "COMPLETE"] call rav_fnc_releaseCombatSupport;
        ["MAIN_DEPOT", vehicle myAIUnit, "FUEL"] call rav_fnc_serviceAtSupplyPoint;
    }
] call rav_fnc_withCommanderInstance;
```

The first argument accepts a side value or the text `"west"`, `"east"`, or `"resistance"`. The second argument is a code block. An optional third argument is passed to the code block. Keep the block synchronous: do not call `sleep`, `waitUntil`, or spawn a script from inside it, because the active side context must be restored before another commander cycle can run.

`rav_fnc_runCommander` and `rav_fnc_collectSnapshot` accept an optional side argument. An explicit side passed to `rav_fnc_runCommander` force-runs only that side instance; with no side argument, its prior all-side behavior remains available for legacy mission scripts. The side scheduler passes the side explicitly.

## Diagnostics

Server scripts can inspect the instance manager without entering a side context:

```sqf
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
{
    private _instance = _instances get _x;
    diag_log format [
        "RAV commander %1 enabled=%2 cycles=%3 next=%4 status=%5",
        _instance getOrDefault ["callsign", _x],
        _instance getOrDefault ["enabled", false],
        _instance getOrDefault ["cycles", 0],
        _instance getOrDefault ["nextCycleAt", 0],
        _instance getOrDefault ["status", "UNKNOWN"]
    ];
} forEach (keys _instances);
```

To inspect a specific side's subsystem state, use `rav_fnc_withCommanderInstance` and read the normal `rav_*` missionNamespace values from inside the code block.

## Design notes and constraints

- Side cycles are independent in state and configuration but run sequentially on the dedicated server. This avoids unsafe concurrent mutation of Arma mission state.
- `rav_commander_instances`, `rav_commander_configs`, and core/editor bootstrap controls remain global manager data. Other `rav_*` subsystem variables are switched into the active side context for the duration of one cycle.
- State containers are cloned when the three initial side images are created. During a cycle, state references are swapped into missionNamespace and saved back on exit; this avoids deep-copying every contact, assignment, cache, and delivery every 0.25-second scheduler tick.
- Object and group handles are deliberately shared references to the Arma world. Side ownership is validated by the registration systems; a group cannot be used as a free-floating asset by another side.
- Cross-side intelligence is not automatically shared. Explicit mission reports with an unknown observer side are copied to each side.
- The current tactical engine still uses the existing bounded movement and assignment logic. This release does not add headless-client locality transfer, artillery/CAS/air tasking, spawning, or engine-level pathfinding.
- External mission scripts must use `rav_fnc_withCommanderInstance` when directly accessing side-owned registries after initialization. The RAV Eden modules and the listed registration APIs handle routing automatically.

## Validation status

Static config and source checks are included with the source package. The smoke test verifies that the three side contexts exist and that a side-local state variable written by BLUFOR is not visible to OPFOR or Independent. No Arma Addon Builder PBO compilation, Eden startup, dedicated-server runtime test, or multiplayer regression test has been completed in this environment.
