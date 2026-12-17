/*
    Validates a live direct-fire target for a registered support asset.

    Checks object validity, hostile side, role/category compatibility, operator
    locality and vehicle occupancy, independent AI knowledge, engagement range,
    and current VIEW visibility. This is an assessment only; it issues no orders.

    [_target, _operator, _vehicle, _role, _friendlySide, _maxRange]
        call rav_fnc_assessCombatSupportTarget
*/
if (!isServer) exitWith {createHashMapFromArray [["valid", false], ["reason", "SERVER_ONLY"]]};
params [
    ["_target", objNull], ["_operator", objNull], ["_vehicle", objNull],
    ["_role", "GENERAL", [""]], ["_friendlySide", sideUnknown], ["_maxRange", 1500, [0]]
];
private _result = createHashMapFromArray [
    ["valid", false], ["reason", "INVALID_TARGET"], ["category", "UNKNOWN"],
    ["knowledge", 0], ["visibility", 0], ["distance", 1e10], ["checkedAt", diag_tickTime]
];
if !(_target isEqualType objNull) exitWith {_result set ["reason", "INVALID_TARGET_TYPE"]; _result};
if !(_operator isEqualType objNull) exitWith {_result set ["reason", "INVALID_OPERATOR_TYPE"]; _result};
if !(_vehicle isEqualType objNull) exitWith {_result set ["reason", "INVALID_VEHICLE_TYPE"]; _result};
if (isNull _target) exitWith {_result set ["reason", "NULL_TARGET"]; _result};
if (!alive _target) exitWith {_result set ["reason", "TARGET_NOT_ALIVE"]; _result};
private _targetSide = side _target;
if !(_targetSide in [west, east, resistance] && {_targetSide isNotEqualTo _friendlySide}) exitWith {
    _result set ["reason", "NOT_HOSTILE"];
    _result
};
if (isNull _vehicle || {!alive _vehicle} || {!local _vehicle}) exitWith {
    _result set ["reason", "VEHICLE_UNAVAILABLE"];
    _result
};
if (isNull _operator || {!alive _operator} || {isPlayer _operator} || {!local _operator}) exitWith {
    _result set ["reason", "OPERATOR_UNAVAILABLE"];
    _result
};
if ((vehicle _operator) isNotEqualTo _vehicle) exitWith {
    _result set ["reason", "OPERATOR_NOT_IN_VEHICLE"];
    _result
};
private _category = [_target] call rav_fnc_classifyContact;
_result set ["category", _category];
private _categoryOK = switch (_role) do {
    case "ANTI_AIR": {_category isEqualTo "AIR"};
    case "ANTI_ARMOR": {_category in ["ARMORED", "GROUND_VEHICLE"]};
    case "ARMOR": {_category in ["ARMORED", "GROUND_VEHICLE"]};
    case "MECHANIZED": {_category in ["ARMORED", "GROUND_VEHICLE", "INFANTRY", "NAVAL"]};
    default {_category in ["ARMORED", "GROUND_VEHICLE", "INFANTRY", "AIR", "NAVAL"]};
};
if (!_categoryOK) exitWith {_result set ["reason", "ROLE_CATEGORY_MISMATCH"]; _result};
private _knowledge = _operator knowsAbout _target;
_result set ["knowledge", _knowledge];
if (_knowledge < 1.5) exitWith {_result set ["reason", "NOT_KNOWN_BY_OPERATOR"]; _result};
private _distance = _vehicle distance2D _target;
_result set ["distance", _distance];
if (_distance > _maxRange) exitWith {_result set ["reason", "OUT_OF_RANGE"]; _result};
private _visibility = [objNull, "VIEW"] checkVisibility [eyePos _operator, aimPos _target];
_result set ["visibility", _visibility];
if (_visibility < 0.10) exitWith {_result set ["reason", "NO_LINE_OF_SIGHT"]; _result};
_result set ["valid", true];
_result set ["reason", "VALID"];
_result
