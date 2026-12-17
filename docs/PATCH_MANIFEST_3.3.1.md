# Patch Manifest — 3.3.1

## Replacements
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_reportContact.sqf`
- `addons/rav_commander/functions/fnc_filterCommanderState.sqf`
- `addons/rav_commander/functions/fnc_enterCommanderInstance.sqf`

## New files
- `addons/rav_commander/functions/fnc_validateCommanderIsolation.sqf`
- `tests/commander_isolation_smoke.sqf`
- `tests/mission_three_side.Altis/` validation mission

## Runtime behavior change
When independent side commanders are initialized, `rav_fnc_reportContact` rejects reports with an unknown observer side and routes scoped reports only to the matching side instance. The legacy seven-argument usage remains compatible when side commanders are not initialized.

- `addons/rav_commander/functions/fnc_runCommanderInstance.sqf` — direct calls obey global Core shutdown.
