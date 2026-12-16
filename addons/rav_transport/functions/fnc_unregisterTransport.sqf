/* [_vehicle] call rav_fnc_unregisterTransport */
if (!isServer) exitWith {false};
params [["_vehicle", objNull, [objNull]]];
if (isNull _vehicle) exitWith {false};
private _id = netId _vehicle;
if (_id isEqualTo "") then {_id = str _vehicle};
private _pool = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _record = _pool getOrDefault [_id, createHashMap];
if (count _record isEqualTo 0) exitWith {false};
if ((_record getOrDefault ["status", "AVAILABLE"]) isEqualTo "ASSIGNED") exitWith {false};
_pool deleteAt _id;
_vehicle setVariable ["rav_transport_registered", false, true];
_vehicle setVariable ["rav_transport_status", "UNREGISTERED", true];
missionNamespace setVariable ["rav_transport_assets", _pool];
true
