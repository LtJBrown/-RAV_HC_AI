/*
    Register a mission-defined supply point.
    [_id, _side, _positionATL, _initialStock] call rav_fnc_registerSupplyPoint
    _initialStock is a HashMap with AMMO, FUEL, REPAIR, MEDICAL numeric values.
*/
if (!isServer) exitWith {false};
params [["_id", "", [""]], ["_side", sideUnknown, [west]], ["_position", [], [[]]], ["_initialStock", createHashMap, [createHashMap]]];
if (_id isEqualTo "" || {_side isEqualTo sideUnknown} || {count _position < 2}) exitWith {false};
private _allowed = ["AMMO", "FUEL", "REPAIR", "MEDICAL"];
private _stock = createHashMap;
{
    private _amount = _initialStock getOrDefault [_x, 0];
    if !(_amount isEqualType 0 && {_amount >= 0}) exitWith {_stock = createHashMap};
    _stock set [_x, _amount];
} forEach _allowed;
if (count _stock isNotEqualTo 4) exitWith {false};
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
if (count (_points getOrDefault [_id, createHashMap]) > 0) exitWith {false};
_points set [_id, createHashMapFromArray [["id",_id],["side",_side],["position",+_position],["stock",_stock],["status","ACTIVE"],["registeredAt",diag_tickTime]]];
missionNamespace setVariable ["rav_supply_points",_points];
true
