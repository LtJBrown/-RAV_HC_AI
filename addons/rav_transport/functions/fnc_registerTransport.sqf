/*
    Register an existing server-local transport vehicle.
    [_vehicle, _role, _capacity, _priority] call rav_fnc_registerTransport
*/
if (!isServer) exitWith {false};
params [
    ["_vehicle", objNull, [objNull]],
    ["_role", "GENERAL", [""]],
    ["_capacity", -1, [0]],
    ["_priority", 50, [0]]
];
if (isNull _vehicle || {!alive _vehicle} || {!local _vehicle}) exitWith {false};
if (_role isEqualTo "") exitWith {false};
private _commander = effectiveCommander _vehicle;
if (isNull _commander) exitWith {false};
private _crewGroup = group _commander;
if (isNull _crewGroup || {!local _crewGroup}) exitWith {false};
if (_crewGroup getVariable ["rav_is_combat_asset", false]) exitWith {false};
private _side = side _crewGroup;
if (_side isEqualTo sideUnknown) exitWith {false};
private _id = netId _vehicle;
if (_id isEqualTo "") then {_id = str _vehicle};
private _pool = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _actualCapacity = _capacity;
if (_actualCapacity <= 0) then {
    _actualCapacity = getNumber (configFile >> "CfgVehicles" >> typeOf _vehicle >> "transportSoldier");
    if (_actualCapacity <= 0) then {_actualCapacity = count (fullCrew [_vehicle, "cargo", true])};
};
if (_actualCapacity <= 0) exitWith {false};
_pool set [_id, createHashMapFromArray [
    ["vehicle", _vehicle], ["crewGroup", _crewGroup], ["side", _side], ["role", toUpper _role],
    ["capacity", _actualCapacity], ["priority", _priority],
    ["status", "AVAILABLE"], ["requestId", ""], ["registeredAt", diag_tickTime]
]];
_vehicle setVariable ["rav_transport_registered", true, true];
_vehicle setVariable ["rav_transport_status", "AVAILABLE", true];
missionNamespace setVariable ["rav_transport_assets", _pool];
true
