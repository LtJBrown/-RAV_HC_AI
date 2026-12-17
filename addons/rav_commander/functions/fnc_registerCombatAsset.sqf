/*
    Registers an existing server-local AI group as a combined-arms support asset.

    Roles: ARMOR, ANTI_ARMOR, ANTI_AIR, MECHANIZED, GENERAL.
    Vehicle roles require at least one living crew member inside a vehicle.
    The optional sixth argument sets the ammunition reserve in rounds. Use -1
    to use the role default from rav_combat_ammo_reserve_rounds.

    [_id, _group, _role, _priority, _engagementRange, _ammoReserveRounds]
        call rav_fnc_registerCombatAsset
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_group", grpNull, [grpNull]],
    ["_role", "GENERAL", [""]],
    ["_priority", 50, [0]],
    ["_engagementRange", 1800, [0]],
    ["_ammoReserveRounds", -1, [0]]
];
_role = toUpper _role;
private _validRoles = ["ARMOR", "ANTI_ARMOR", "ANTI_AIR", "MECHANIZED", "GENERAL"];
if (_id isEqualTo "" || {!(_role in _validRoles)} || {isNull _group} || {!local _group}) exitWith {false};
if ((side _group) in [sideUnknown, civilian] || {{alive _x} count units _group isEqualTo 0} || {{isPlayer _x} count units _group > 0}) exitWith {false};
if (_group getVariable ["rav_is_reserve", false] || {_group getVariable ["rav_is_combat_asset", false]}) exitWith {false};

private _groupKey = [_group] call rav_fnc_getGroupKey;
private _assignments = missionNamespace getVariable ["rav_commander_assignments", createHashMap];
private _existingAssignment = _assignments getOrDefault [_groupKey, createHashMap];
if ((_existingAssignment getOrDefault ["status", ""]) in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY", "RELEASE_PENDING", "CANCEL_PENDING"]) exitWith {false};

private _vehicles = [];
{
    private _vehicle = vehicle _x;
    if (_vehicle isNotEqualTo _x && {_vehicle isKindOf "AllVehicles"} && {alive _vehicle} && {!(_vehicle in _vehicles)}) then {
        _vehicles pushBack _vehicle;
    };
} forEach units _group;
private _requiresVehicle = _role in ["ARMOR", "ANTI_ARMOR", "ANTI_AIR", "MECHANIZED"];
if (_requiresVehicle && {count _vehicles isEqualTo 0}) exitWith {false};

// Keep an exact roster of original vehicle crew seats. Mechanized passenger
// infantry are deliberately excluded from later driver/turret replacement.
private _registeredVehicleCrewUnits = [];
{
    private _vehicle = _x;
    {
        private _unit = _x param [0, objNull];
        private _seatRole = toLower (_x param [1, "", [""]]);
        if (
            !isNull _unit && {alive _unit} && {_unit in units _group} &&
            {_seatRole in ["driver", "gunner", "commander", "turret"]}
        ) then {
            _registeredVehicleCrewUnits pushBackUnique _unit;
        };
    } forEach (fullCrew [_vehicle, "", false]);
} forEach _vehicles;

// Prevent a transport crew group from being registered as a second support asset.
private _transportAssets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _isTransportCrew = (keys _transportAssets) findIf {
    ((_transportAssets get _x) getOrDefault ["crewGroup", grpNull]) isEqualTo _group
} >= 0;
if (_isTransportCrew) exitWith {false};

private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
if (count _assets >= 64) exitWith {false};
if (count (_assets getOrDefault [_id, createHashMap]) > 0) exitWith {false};
private _duplicateGroup = (keys _assets) findIf {
    ((_assets get _x) getOrDefault ["group", grpNull]) isEqualTo _group
} >= 0;
if (_duplicateGroup) exitWith {false};

private _originalWaypoint = currentWaypoint _group;
private _record = createHashMapFromArray [
    ["id", _id], ["group", _group], ["groupKey", _groupKey], ["side", side _group],
    ["role", _role], ["priority", (_priority max 0) min 100],
    ["engagementRange", (_engagementRange max 250) min 10000],
    ["requiresVehicle", _requiresVehicle], ["vehicles", _vehicles],
    ["status", "AVAILABLE"], ["requestId", ""],
    ["originalPosture", [combatBehaviour _group, combatMode _group, speedMode _group, formation _group]],
    ["originalWaypoint", _originalWaypoint], ["registeredAt", diag_tickTime],
    ["registeredPersonnel", {alive _x} count units _group],
    ["registeredPersonnelUnits", +(units _group)],
    ["registeredVehicleCrewUnits", +_registeredVehicleCrewUnits],
    ["livingPersonnel", {alive _x} count units _group],
    ["casualties", 0], ["casualtyRatio", 0], ["managementState", "AVAILABLE"],
    ["lastTaskPosition", []], ["lastTargetId", ""]
];
if (_ammoReserveRounds >= 0) then {
    _record set ["ammoReserveRounds", floor _ammoReserveRounds];
};
_assets set [_id, _record];
_group setVariable ["rav_is_combat_asset", true, true];
_group setVariable ["rav_combat_asset_id", _id, true];
_group setVariable ["rav_combat_asset_status", "AVAILABLE", true];
missionNamespace setVariable ["rav_combat_assets", _assets];
true
