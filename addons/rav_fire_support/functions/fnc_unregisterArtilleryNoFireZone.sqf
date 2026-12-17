/*
    Remove a zone from the current side context, or all instances when called
    outside a commander context.
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]]];
if (_id isEqualTo "") exitWith {false};

private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
if (_activeId isEqualTo "" && {count _instances > 0}) exitWith {
    private _removed = false;
    {
        private _targetId = _x;
        if ([_targetId] call rav_fnc_enterCommanderInstance) then {
            private _zones = missionNamespace getVariable ["rav_artillery_no_fire_zones", createHashMap];
            if !(isNil {_zones get _id}) then {
                _zones deleteAt _id;
                missionNamespace setVariable ["rav_artillery_no_fire_zones", _zones];
                _removed = true;
            };
            [_targetId] call rav_fnc_exitCommanderInstance;
        };
    } forEach (keys _instances);
    _removed
};

private _zones = missionNamespace getVariable ["rav_artillery_no_fire_zones", createHashMap];
if (isNil {_zones get _id}) exitWith {false};
_zones deleteAt _id;
missionNamespace setVariable ["rav_artillery_no_fire_zones", _zones];
true
