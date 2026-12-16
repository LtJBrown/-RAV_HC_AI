# RAV System Diagnostics

## Purpose

Milestone 1.1 adds an on-demand, read-only integrity audit of the current RAV mission state. It checks objective records, registered reserves, transport assets, supply-point stock, and physical supply-delivery records. It does not change mission state or automatically repair records.

## Usage

Run on the authoritative server, for example from the server-side mission initialization after RAV has initialized:

```sqf
[] call rav_fnc_runDiagnostics;
```

The function returns a HashMap with:

- `ok`: true when no warnings were found.
- `checkedAt`: server `diag_tickTime` when the audit ran.
- `counts`: counts for objectives, objective assignments, objective-operation records, reserves, transport assets, supply points, and deliveries; also includes a phase-count HashMap.
- `warnings`: array of human-readable integrity warnings.

The same result is stored in `missionNamespace getVariable ["rav_last_diagnostics", createHashMap]` and warnings are written to the RPT through `rav_fnc_log`.

## Checks performed

- Objective records have an ID and a usable position.
- Objective assignments are counted by ACTIVE, ARRIVED, WAIT_LOCALITY, and FAILED state.
- Active/arrived assignments are flagged if their group reference is null or the group contains a player.
- Registered reserve records reference a group; available reserves are server-local.
- Registered transport assets reference a vehicle; available vehicles are alive and server-local.
- Supply stock categories contain non-negative numeric quantities.
- Failed deliveries with reserved inventory are flagged for explicit reconciliation.
- Counts of available/deployed reserves, available/assigned transport assets, active/failed deliveries, reserved-stock deliveries, and objective assignment states are reported.
- Coordinated assignment roles are checked against the supported role set.
- Objective-operation phases, objective references, and non-negative group counts are checked.

## Interpretation

A clean diagnostic result is not proof that the mission is playable or that the AI will navigate correctly. It is a state-integrity snapshot only. It does not validate PBO loading, config inheritance, waypoint completion, passenger boarding, physical cargo, route safety, headless-client locality, or third-party mod compatibility.

Warnings are informational. Review the relevant mission records and resolve them through the appropriate registration, release, or logistics-reconciliation functions. Do not directly edit internal HashMaps unless the mission author understands the lifecycle of the affected system.
