if (!isServer) exitWith {false};
params [["_id", "", [""]]];
private _zones = missionNamespace getVariable ["rav_airspace_zones", createHashMap];
if (isNil {_zones get _id}) exitWith {false};
_zones deleteAt _id;
missionNamespace setVariable ["rav_airspace_zones", _zones];
true
