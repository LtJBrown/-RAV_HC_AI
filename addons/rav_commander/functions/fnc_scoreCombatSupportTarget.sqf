/*
    Scores a currently validated target for a registered combat-support role.

    This is a prioritization helper only. The caller must still validate the
    live target with rav_fnc_assessCombatSupportTarget before issuing orders.

    [_target, _assessment, _contact, _request, _role]
        call rav_fnc_scoreCombatSupportTarget
*/
if (!isServer) exitWith {createHashMapFromArray [["valid", false], ["reason", "SERVER_ONLY"]]};
params [
    ["_target", objNull, [objNull]],
    ["_assessment", createHashMap, [createHashMap]],
    ["_contact", createHashMap, [createHashMap]],
    ["_request", createHashMap, [createHashMap]],
    ["_role", "GENERAL", [""]]
];
_role = toUpper _role;
private _result = createHashMapFromArray [
    ["valid", false], ["reason", "INVALID_TARGET"], ["score", -1e10],
    ["category", "UNKNOWN"], ["rolePriority", 0],
    ["objectiveDistance", 1e10], ["emergency", false],
    ["confidence", 0], ["strength", 0], ["checkedAt", diag_tickTime]
];
if (isNull _target || {!alive _target} || {!(_assessment getOrDefault ["valid", false])}) exitWith {_result};

private _category = _assessment getOrDefault ["category", "UNKNOWN"];
private _rolePriority = switch (_role) do {
    case "ANTI_AIR": {if (_category isEqualTo "AIR") then {100} else {-100}};
    case "ANTI_ARMOR": {
        switch (_category) do {
            case "ARMORED": {100};
            case "GROUND_VEHICLE": {72};
            case "NAVAL": {48};
            default {-100};
        }
    };
    case "ARMOR": {
        switch (_category) do {
            case "ARMORED": {92};
            case "GROUND_VEHICLE": {88};
            case "NAVAL": {52};
            case "INFANTRY": {24};
            default {-100};
        }
    };
    case "MECHANIZED": {
        switch (_category) do {
            case "INFANTRY": {78};
            case "ARMORED": {68};
            case "GROUND_VEHICLE": {72};
            case "NAVAL": {30};
            default {-100};
        }
    };
    default {
        switch (_category) do {
            case "ARMORED": {70};
            case "GROUND_VEHICLE": {65};
            case "AIR": {60};
            case "NAVAL": {45};
            case "INFANTRY": {40};
            default {0};
        }
    };
};
if (_rolePriority < 0) exitWith {
    _result set ["reason", "ROLE_CATEGORY_MISMATCH"];
    _result set ["category", _category];
    _result set ["rolePriority", _rolePriority];
    _result
};

private _confidence = ((_contact getOrDefault ["confidence", 0]) max 0) min 1;
private _strength = (_contact getOrDefault ["strength", 1]) max 1;
private _knowledge = (_assessment getOrDefault ["knowledge", 0]) max 0;
private _visibility = ((_assessment getOrDefault ["visibility", 0]) max 0) min 1;
private _distance = (_assessment getOrDefault ["distance", 100000]) max 0;
private _maxRange = (_request getOrDefault ["effectiveEngagementRange", 1800]) max 250;
private _rangePenalty = ((_distance / _maxRange) min 1) * 18;
private _objectiveDistance = 1e10;
private _objectiveId = _request getOrDefault ["objectiveId", ""];
private _objectives = missionNamespace getVariable ["rav_objectives", []];
private _objectiveIndex = _objectives findIf {(_x getOrDefault ["id", ""]) isEqualTo _objectiveId};
if (_objectiveIndex >= 0) then {
    private _objective = _objectives select _objectiveIndex;
    private _objectivePosition = _objective getOrDefault ["position", []];
    if (count _objectivePosition >= 2) then {
        // The target has already passed operator knowledge and current visibility
        // checks in the caller; this distance is used only for threat prioritization.
        _objectiveDistance = (getPosATL _target) distance2D _objectivePosition;
    };
};
private _objectivePressure = if (_objectiveDistance < 4000) then {(1 - (_objectiveDistance / 4000)) * 28} else {0};
private _strengthBonus = ((_strength min 8) * 2.5);
private _confidenceBonus = _confidence * 18;
private _knowledgeBonus = (_knowledge min 4) * 8;
private _visibilityBonus = _visibility * 20;
private _vehicleArmor = getNumber (configFile >> "CfgVehicles" >> typeOf _target >> "armor");
private _platformValue = (_vehicleArmor max 0) min 12;
private _valueBonus = if (_category in ["ARMORED", "GROUND_VEHICLE", "AIR", "NAVAL"]) then {_platformValue * 1.5} else {0};
private _score = _rolePriority + _confidenceBonus + _knowledgeBonus + _visibilityBonus
    + _strengthBonus + _objectivePressure + _valueBonus - _rangePenalty;

// Emergency override preserves immediate self/mission defence when the target is
// already threatening the objective. Otherwise reserve rounds are conserved.
private _emergency = _objectiveDistance <= 700 || {
    _role isEqualTo "ANTI_AIR" && {_category isEqualTo "AIR"} && {_distance <= 1200} && {_confidence >= 0.75}
};
_result set ["valid", true];
_result set ["reason", "SCORED"];
_result set ["score", _score];
_result set ["category", _category];
_result set ["rolePriority", _rolePriority];
_result set ["objectiveDistance", _objectiveDistance];
_result set ["emergency", _emergency];
_result set ["confidence", _confidence];
_result set ["strength", _strength];
_result
