/* [_pointId, _category, _amount] call rav_fnc_addSupplyStock */
if (!isServer) exitWith {false};
params [["_pointId","",[""]],["_category","",[""]],["_amount",0,[0]]];
_category = toUpper _category;
if !(_category in ["AMMO","FUEL","REPAIR","MEDICAL"] && {_amount > 0}) exitWith {false};
private _points = missionNamespace getVariable ["rav_supply_points",createHashMap];
private _point = _points getOrDefault [_pointId,createHashMap];
if (count _point isEqualTo 0 || {(_point getOrDefault ["status","REMOVED"]) isNotEqualTo "ACTIVE"}) exitWith {false};
private _stock = _point get "stock";
_stock set [_category,(_stock getOrDefault [_category,0]) + _amount];
_point set ["stock",_stock];
_point set ["lastStockUpdateAt",diag_tickTime];
_points set [_pointId,_point];
missionNamespace setVariable ["rav_supply_points",_points];
true
