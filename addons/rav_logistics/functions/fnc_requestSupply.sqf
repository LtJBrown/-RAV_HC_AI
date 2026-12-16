/*
    Queue a stock request against a registered supply point.
    [_id, _side, _pointId, _category, _amount, _priority, _ttl] call rav_fnc_requestSupply
    This is inventory accounting; it does not physically move supplies or service vehicles.
*/
if (!isServer) exitWith {false};
params [["_id","",[""]],["_side",sideUnknown,[west]],["_pointId","",[""]],["_category","",[""]],["_amount",0,[0]],["_priority",50,[0]],["_ttl",1800,[0]]];
_category = toUpper _category;
if (_id isEqualTo "" || {_side isEqualTo sideUnknown} || {_pointId isEqualTo ""} || {!(_category in ["AMMO","FUEL","REPAIR","MEDICAL"])} || {_amount <= 0} || {_ttl <= 0}) exitWith {false};
private _points = missionNamespace getVariable ["rav_supply_points",createHashMap];
private _point = _points getOrDefault [_pointId,createHashMap];
if (count _point isEqualTo 0 || {(_point get "side") isNotEqualTo _side} || {(_point get "status") isNotEqualTo "ACTIVE"}) exitWith {false};
private _requests = missionNamespace getVariable ["rav_supply_requests",createHashMap];
if (count (_requests getOrDefault [_id,createHashMap]) > 0) exitWith {false};
_requests set [_id,createHashMapFromArray [["id",_id],["side",_side],["pointId",_pointId],["category",_category],["amount",_amount],["priority",_priority],["status","QUEUED"],["createdAt",diag_tickTime],["expiresAt",diag_tickTime + _ttl]]];
missionNamespace setVariable ["rav_supply_requests",_requests];
true
