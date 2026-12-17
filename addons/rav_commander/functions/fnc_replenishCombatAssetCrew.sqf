/*
    Restores evacuated survivors and fills vacant combat-crew seats from
    registered, same-side reinforcement reserves. No units are created.

    [_asset, _vehicle] call rav_fnc_replenishCombatAssetCrew
    Reserve groups should be registered with role CREW or ARMOR_CREW (or the
    matching combat-asset role) using rav_fnc_registerReserve.
*/
if (!isServer) exitWith {createHashMapFromArray [["ready", false], ["reason", "SERVER_ONLY"]]};
params [["_asset", createHashMap, [createHashMap]], ["_vehicle", objNull, [objNull]]];
private _result = createHashMapFromArray [
    ["ready", false], ["reason", "INVALID_ASSET"], ["restoredSurvivors", 0],
    ["replacements", 0], ["vacancies", 0], ["reserveGroupsUsed", []]
];
if (count _asset isEqualTo 0) exitWith {_result};
if !(_asset getOrDefault ["requiresVehicle", false]) exitWith {
    _result set ["ready", true];
    _result set ["reason", "NON_VEHICLE_ASSET"];
    _result
};
private _group = _asset getOrDefault ["group", grpNull];
if (isNull _group || {!local _group} || {isNull _vehicle} || {!alive _vehicle} || {!local _vehicle}) exitWith {
    _result set ["reason", "GROUP_OR_VEHICLE_NOT_LOCAL"];
    _result
};

private _recoveryTransport = _asset getOrDefault ["recoveryTransportVehicle", objNull];
private _evacuated = _asset getOrDefault ["recoveryEvacuatedCrew", []];
private _registeredCrew = _asset getOrDefault ["registeredVehicleCrewUnits", []];
private _crewPool = [];

// Dismount all evacuated occupants from the recovery vehicle, but only original
// combat-crew members are eligible for driver/turret seats. Cargo passengers
// remain with their original group on foot rather than being promoted into seats.
{
    private _unit = _x;
    if (!isNull _unit && {alive _unit} && {!isPlayer _unit} && {local _unit}) then {
        if (!isNull _recoveryTransport && {vehicle _unit isEqualTo _recoveryTransport}) then {
            moveOut _unit;
        };
        if (_unit in _registeredCrew && {vehicle _unit isEqualTo _unit}) then {
            _crewPool pushBackUnique _unit;
        };
    };
} forEach (_evacuated + _registeredCrew);

private _survivorsStillInRecoveryVehicle = _evacuated select {
    !isNull _x && {alive _x} && {!isNull _recoveryTransport} && {vehicle _x isEqualTo _recoveryTransport}
};
if (count _survivorsStillInRecoveryVehicle > 0) exitWith {
    _result set ["reason", "EVACUATED_CREW_NOT_LOCAL_FOR_TRANSFER"];
    _result
};

private _seatRows = fullCrew [_vehicle, "", true];
private _vacantSeats = _seatRows select {
    isNull (_x param [0, objNull]) &&
    {(toLower (_x param [1, "", [""]])) in ["driver", "gunner", "commander", "turret"]}
};
_vacantSeats = _vacantSeats apply {
    private _role = toLower (_x param [1, "", [""]]);
    private _priority = switch (_role) do {
        case "driver": {0};
        case "gunner": {1};
        case "turret": {2};
        case "commander": {3};
        default {4};
    };
    [_priority, _x]
};
_vacantSeats sort true;

private _reserveMap = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
private _assetRole = toUpper (_asset getOrDefault ["role", "GENERAL"]);
private _reserveQueue = [];
{
    private _record = _reserveMap get _x;
    private _reserveRole = toUpper (_record getOrDefault ["role", "GENERAL"]);
    if (
        (_record getOrDefault ["status", ""]) isEqualTo "AVAILABLE" &&
        {(_record getOrDefault ["side", sideUnknown]) isEqualTo (_asset getOrDefault ["side", sideUnknown])} &&
        {_reserveRole in ["CREW", "ARMOR_CREW", "TANK_CREW", _assetRole]}
    ) then {
        _reserveQueue pushBack [-(_record getOrDefault ["priority", 0]), _x];
    };
} forEach (keys _reserveMap);
_reserveQueue sort true;
private _usedReserveGroups = [];
private _replacementCount = 0;

{
    private _seat = _x select 1;
    private _unit = objNull;
    if (count _crewPool > 0) then {
        _unit = _crewPool deleteAt 0;
    } else {
        private _found = false;
        {
            private _reserveId = _x select 1;
            private _reserve = _reserveMap getOrDefault [_reserveId, createHashMap];
            private _reserveGroup = _reserve getOrDefault ["group", grpNull];
            if (!isNull _reserveGroup && {local _reserveGroup}) then {
                private _unitIndex = (units _reserveGroup) findIf {
                    alive _x && {!isPlayer _x} && {local _x} && {vehicle _x isEqualTo _x}
                };
                if (_unitIndex >= 0) then {
                    _unit = (units _reserveGroup) select _unitIndex;
                    _found = true;
                    _usedReserveGroups pushBackUnique _reserveId;
                };
            };
            if (_found) exitWith {};
        } forEach _reserveQueue;
    };

    if (!isNull _unit) then {
        private _wasReserveUnit = group _unit isNotEqualTo _group;
        if (_wasReserveUnit) then {
            _unit joinSilent _group;
            // Retain a transferred reserve member as a crew candidate if an
            // individual moveIn command needs to be retried on a later cycle.
            _registeredCrew pushBackUnique _unit;
        };
        private _seatRole = toLower (_seat param [1, "", [""]]);
        private _turretPath = _seat param [3, [], [[]]];
        switch (_seatRole) do {
            case "driver": {_unit moveInDriver _vehicle};
            case "gunner": {_unit moveInGunner _vehicle};
            case "commander": {_unit moveInCommander _vehicle};
            case "turret": {if (count _turretPath > 0) then {_unit moveInTurret [_vehicle, _turretPath]};};
        };
        if (vehicle _unit isEqualTo _vehicle) then {
            if (_unit in _evacuated) then {
                _result set ["restoredSurvivors", (_result get "restoredSurvivors") + 1];
            } else {
                if (_wasReserveUnit) then {_replacementCount = _replacementCount + 1};
            };
        } else {
            _crewPool pushBack _unit;
        };
    };
} forEach _vacantSeats;

// Reconcile reserve rosters after units have been transferred.
{
    private _reserveId = _x;
    private _reserve = _reserveMap getOrDefault [_reserveId, createHashMap];
    private _reserveGroup = _reserve getOrDefault ["group", grpNull];
    if (!isNull _reserveGroup) then {
        private _remaining = {alive _x} count units _reserveGroup;
        if (_remaining isEqualTo 0) then {
            _reserve set ["status", "DEPLETED"];
            _reserveGroup setVariable ["rav_is_reserve", nil, true];
            _reserveGroup setVariable ["rav_reserve_id", nil, true];
            _reserveGroup setVariable ["rav_reserve_status", "DEPLETED", true];
        } else {
            _reserve set ["status", "AVAILABLE"];
            _reserveGroup setVariable ["rav_reserve_status", "AVAILABLE", true];
        };
        _reserveMap set [_reserveId, _reserve];
    };
} forEach _usedReserveGroups;
missionNamespace setVariable ["rav_reinforcement_reserves", _reserveMap];
_asset set ["registeredVehicleCrewUnits", _registeredCrew];

// Release the recovery platform only after the asset crew has been returned.
private _recoveryAssetId = _asset getOrDefault ["recoveryAssetId", ""];
if (_recoveryAssetId isNotEqualTo "") then {
    private _recoveryAssets = missionNamespace getVariable ["rav_vehicle_recovery_assets", createHashMap];
    private _recoveryRecord = _recoveryAssets getOrDefault [_recoveryAssetId, createHashMap];
    if (count _recoveryRecord > 0) then {
        private _recoveryGroup = _recoveryRecord getOrDefault ["group", grpNull];
        if (!isNull _recoveryGroup && {local _recoveryGroup}) then {
            [_recoveryGroup, true, _recoveryRecord getOrDefault ["originalWaypoint", -1]] call rav_fnc_clearCombatSupportWaypoint;
            private _posture = _recoveryRecord getOrDefault ["originalPosture", []];
            if (count _posture >= 4) then {
                _recoveryGroup setBehaviourStrong (_posture select 0);
                _recoveryGroup setCombatMode (_posture select 1);
                _recoveryGroup setSpeedMode (_posture select 2);
                _recoveryGroup setFormation (_posture select 3);
            };
            _recoveryGroup setVariable ["rav_vehicle_recovery_status", "AVAILABLE", true];
        };
        private _recoveryVehicle = _recoveryRecord getOrDefault ["vehicle", objNull];
        if (!isNull _recoveryVehicle) then {_recoveryVehicle setVariable ["rav_vehicle_recovery_status", "AVAILABLE", true]};
        _recoveryRecord set ["status", "AVAILABLE"];
        _recoveryRecord set ["targetAssetId", ""];
        _recoveryRecord set ["targetVehicle", objNull];
        _recoveryRecord set ["rope", objNull];
        _recoveryRecord deleteAt "repairPointId";
        _recoveryRecord deleteAt "towMode";
        _recoveryRecord deleteAt "targetProfileSource";
        _recoveryAssets set [_recoveryAssetId, _recoveryRecord];
        missionNamespace setVariable ["rav_vehicle_recovery_assets", _recoveryAssets];
    };
    _asset deleteAt "recoveryAssetId";
    _asset deleteAt "recoveryTransportVehicle";
    _asset deleteAt "recoveryEvacuatedCrew";
};


private _remainingSeats = fullCrew [_vehicle, "", true] select {
    isNull (_x param [0, objNull]) &&
    {(toLower (_x param [1, "", [""]])) in ["driver", "gunner", "commander", "turret"]}
};
_result set ["replacements", _replacementCount];
_result set ["vacancies", count _remainingSeats];
_result set ["reserveGroupsUsed", _usedReserveGroups];

if (count _remainingSeats > 0) exitWith {
    _asset set ["recoveryCrewShortage", count _remainingSeats];
    _result set ["reason", "INSUFFICIENT_RESERVED_CREW"];
    _result
};

private _readiness = [_asset] call rav_fnc_assessCombatAssetReadiness;
private _ready = _readiness getOrDefault ["canDeploy", false];
if (_assetRole in ["ARMOR", "ANTI_ARMOR", "ANTI_AIR", "MECHANIZED"]) then {
    _ready = _ready && {_readiness getOrDefault ["canEngage", false]};
};
if (!_ready) exitWith {
    _result set ["reason", _readiness getOrDefault ["reason", "READINESS_FAILED"]];
    _result
};

// The recovered/augmented crew becomes the new personnel baseline for the asset.
private _newRoster = (units _group) select {alive _x};
private _newVehicleCrewRoster = [];
{
    private _unit = _x param [0, objNull];
    private _seatRole = toLower (_x param [1, "", [""]]);
    if (
        !isNull _unit && {alive _unit} && {_unit in units _group} &&
        {_seatRole in ["driver", "gunner", "commander", "turret"]}
    ) then {
        _newVehicleCrewRoster pushBackUnique _unit;
    };
} forEach (fullCrew [_vehicle, "", false]);
_asset set ["registeredVehicleCrewUnits", _newVehicleCrewRoster];
_asset set ["registeredPersonnelUnits", +_newRoster];
_asset set ["registeredPersonnel", count _newRoster];
_asset set ["livingPersonnel", count _newRoster];
_asset set ["casualties", 0];
_asset set ["casualtyRatio", 0];
_asset set ["recoveryCrewShortage", 0];
_asset set ["crewReplacementCount", (_asset getOrDefault ["crewReplacementCount", 0]) + _replacementCount];


_result set ["ready", true];
_result set ["reason", "CREW_RESTORED_AND_READY"];
_result
