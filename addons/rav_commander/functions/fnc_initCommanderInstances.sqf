/*
    Create independent BLUFOR, OPFOR and Independent commander state capsules.
    Called after Eden's ordered module bootstrap, so initial mission registries
    can be split into the correct side before the first decision cycle.
*/
if (!isServer) exitWith {false};
if (missionNamespace getVariable ["rav_commander_instances_initialized", false]) exitWith {true};

// Shared control/ownership state is global campaign state; commanders retain
// only their own strategic picture and derived frontline assessment.
if (isNil {missionNamespace getVariable "rav_sector_control_state"}) then {
    missionNamespace setVariable ["rav_sector_control_state", createHashMap];
};

private _stateNames = allVariables missionNamespace select {
    (_x select [0, 4]) isEqualTo "rav_" && {!([_x] call rav_fnc_isCommanderGlobalVariable)}
};
private _seed = createHashMap;
{
    _seed set [_x, [missionNamespace getVariable _x] call rav_fnc_cloneCommanderValue];
} forEach _stateNames;

private _configs = missionNamespace getVariable ["rav_commander_configs", createHashMap];
private _instances = createHashMap;
private _sideDefinitions = [
    [west, "BLUFOR"],
    [east, "OPFOR"],
    [resistance, "INDEPENDENT"]
];

{
    _x params ["_side", "_label"];
    private _id = str _side;
    private _config = _configs getOrDefault [_id, createHashMap];
    private _settings = _config getOrDefault ["settings", createHashMap];
    private _interval = ((_settings getOrDefault ["cycleInterval", 15]) max 5) min 300;
    private _startupDelay = ((_settings getOrDefault ["startupDelay", 0]) max 0) min 3600;
    private _debug = _settings getOrDefault ["debug", false];

    private _state = [_seed] call rav_fnc_cloneCommanderValue;
    _state = [_state, _side] call rav_fnc_filterCommanderState;
    _state set ["rav_commander_doctrine", toUpper (_config getOrDefault ["doctrine", "AUTO"] )];
    _state set ["rav_commander_reserve_percent", (_config getOrDefault ["reservePercent", 25]) max 0];
    _state set ["rav_commander_minimum_reserves", floor ((_config getOrDefault ["minimumReserves", 0]) max 0)];
    if (isNil {_state get "rav_sector_states"}) then {_state set ["rav_sector_states", createHashMap];};

    private _coreState = _state getOrDefault ["rav_core_state", createHashMap];
    if !(_coreState isEqualType createHashMap) then {_coreState = createHashMap;};
    _coreState set ["commanderSide", _side];
    _coreState set ["commanderCallsign", _config getOrDefault ["callsign", format ["RAV %1", _label]]];
    _coreState set ["cycle", 0];
    _state set ["rav_core_state", _coreState];
    _state set ["rav_core_debug", _debug];

    _instances set [_id, createHashMapFromArray [
        ["id", _id],
        ["side", _side],
        ["label", _label],
        ["callsign", _config getOrDefault ["callsign", format ["RAV %1", _label]]],
        ["enabled", _config getOrDefault ["enabled", true]],
        ["settings", createHashMapFromArray [
            ["cycleInterval", _interval],
            ["startupDelay", _startupDelay],
            ["debug", _debug]
        ]],
        ["state", _state],
        ["nextCycleAt", diag_tickTime + _startupDelay],
        ["lastCycleAt", 0],
        ["cycles", 0],
        ["lastResult", false],
        ["status", if (_config getOrDefault ["enabled", true]) then {"READY"} else {"DISABLED"}]
    ]];
} forEach _sideDefinitions;

missionNamespace setVariable ["rav_commander_instances", _instances];
missionNamespace setVariable ["rav_commander_instances_initialized", true];
["Initialized independent commander instances: %1.", [keys _instances]] call rav_fnc_log;
true
