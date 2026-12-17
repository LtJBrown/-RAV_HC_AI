/* Configure one side's strategic doctrine and reserve retention policy. */
if (!isServer) exitWith {false};
params [
    ["_side", sideUnknown, [west]], ["_doctrine", "AUTO", [""]],
    ["_reservePercent", 25, [0]], ["_minimumReserves", 1, [0]]
];
_doctrine = toUpper _doctrine;
if !(_side in [west, east, resistance]) exitWith {false};
if !(_doctrine in ["AUTO", "OFFENSIVE", "DEFENSIVE", "BALANCED"]) exitWith {false};
if (_reservePercent < 0 || {_reservePercent > 80} || {_minimumReserves < 0} || {_minimumReserves > 10}) exitWith {false};

private _sideId = str _side;
private _configs = missionNamespace getVariable ["rav_commander_configs", createHashMap];
private _config = _configs getOrDefault [_sideId, createHashMap];
_config set ["side", _side];
_config set ["doctrine", _doctrine];
_config set ["reservePercent", _reservePercent];
_config set ["minimumReserves", floor _minimumReserves];
_configs set [_sideId, _config];
missionNamespace setVariable ["rav_commander_configs", _configs];

private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
if (missionNamespace getVariable ["rav_commander_instances_initialized", false] && {_sideId in keys _instances}) then {
    [_side, {
        params ["_doctrine", "_reservePercent", "_minimumReserves"];
        missionNamespace setVariable ["rav_commander_doctrine", _doctrine];
        missionNamespace setVariable ["rav_commander_reserve_percent", _reservePercent];
        missionNamespace setVariable ["rav_commander_minimum_reserves", _minimumReserves];
        true
    }, [_doctrine, _reservePercent, floor _minimumReserves]] call rav_fnc_withCommanderInstance;
};
["Strategic doctrine for %1 set to %2 (reserve retention %3%%, minimum %4 groups).", [_side, _doctrine, _reservePercent, floor _minimumReserves]] call rav_fnc_log;
true
