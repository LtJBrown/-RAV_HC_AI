/*
    Applies one stocked service action to a nearby server-local vehicle or group.
    [_pointId, _target, _category] call rav_fnc_serviceAtSupplyPoint
    Categories: AMMO (vehicle), FUEL (vehicle), REPAIR (vehicle/group),
    MEDICAL (group). One stock unit is consumed per successful service.
    Asset-side metadata permits servicing a recovered vehicle while its crew
    are temporarily evacuated into the registered recovery platform.
*/
if (!isServer) exitWith {false};
params [["_pointId", "", [""]], ["_target", objNull, [objNull, grpNull]], ["_category", "", [""]]];
_category = toUpper _category;
if (_pointId isEqualTo "" || {!(_category in ["AMMO", "FUEL", "REPAIR", "MEDICAL"])}) exitWith {false};
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _point = _points getOrDefault [_pointId, createHashMap];
if (count _point isEqualTo 0 || {(_point getOrDefault ["status", "REMOVED"]) isNotEqualTo "ACTIVE"}) exitWith {false};
private _isGroup = _target isEqualType grpNull;
private _validTarget = true;
if (_isGroup) then {
    _validTarget = !isNull _target && {local _target} && {side _target isEqualTo (_point get "side")} && {{alive _x} count units _target > 0};
} else {
    private _targetSide = if (isNull _target) then {sideUnknown} else {side (group _target)};
    if (_targetSide isEqualTo sideUnknown && {!isNull _target}) then {
        _targetSide = _target getVariable ["rav_asset_side", sideUnknown];
    };
    _validTarget = !isNull _target && {alive _target} && {local _target} && {!(_target isKindOf "Man")} && {_targetSide isEqualTo (_point get "side")};
};
if (!_validTarget) exitWith {false};
private _position = _point get "position";
private _distance = if (_isGroup) then {(getPosATL (leader _target)) distance2D _position} else {(getPosATL _target) distance2D _position};
if (_distance > 30) exitWith {false};
private _stock = _point get "stock";
if ((_stock getOrDefault [_category, 0]) < 1) exitWith {false};
private _success = false;
switch (_category) do {
    case "AMMO": {if (!_isGroup && {_target isKindOf "AllVehicles"}) then {_target setVehicleAmmo 1; _success = true;};};
    case "FUEL": {if (!_isGroup && {_target isKindOf "AllVehicles"}) then {_target setFuel 1; _success = true;};};
    case "REPAIR": {
        if (_isGroup) then {{if (alive _x) then {_x setDamage 0;};} forEach units _target; _success = true;}
        else {_target setDamage 0; _success = true;};
    };
    case "MEDICAL": {if (_isGroup) then {{if (alive _x) then {_x setDamage 0;};} forEach units _target; _success = true;};};
};
if (_success) then {
    _stock set [_category, (_stock get _category) - 1];
    _point set ["stock", _stock];
    _point set ["lastStockUpdateAt", diag_tickTime];
    _points set [_pointId, _point];
    missionNamespace setVariable ["rav_supply_points", _points];
    ["Supply service %1 applied at %2; one stock unit consumed.", [_category, _pointId]] call rav_fnc_log;
};
_success
