/*
    Fulfil queued stock requests from registered points.
    Full quantities are allocated atomically; insufficient requests wait for stock or expiry.
*/
if (!isServer) exitWith {0};
private _now = diag_tickTime;
private _points = missionNamespace getVariable ["rav_supply_points",createHashMap];
private _requests = missionNamespace getVariable ["rav_supply_requests",createHashMap];
private _ordered = [];
{
    private _r = _requests get _x;
    if ((_r getOrDefault ["status",""]) in ["QUEUED","WAITING_STOCK"]) then {_ordered pushBack [-(_r getOrDefault ["priority",0]),_x]};
} forEach (keys _requests);
_ordered sort true;
private _fulfilled = 0;
{
    private _id = _x select 1;
    private _r = _requests get _id;
    if (_now >= (_r getOrDefault ["expiresAt",0])) then {
        _r set ["status","EXPIRED"];
    } else {
        private _pointId = _r get "pointId";
        private _point = _points getOrDefault [_pointId,createHashMap];
        if (count _point isEqualTo 0 || {(_point getOrDefault ["status","REMOVED"]) isNotEqualTo "ACTIVE"} || {(_point get "side") isNotEqualTo (_r get "side")}) then {
            _r set ["status","POINT_UNAVAILABLE"];
        } else {
            private _stock = _point get "stock";
            private _category = _r get "category";
            private _available = _stock getOrDefault [_category,0];
            if (_available >= (_r get "amount")) then {
                _stock set [_category,_available - (_r get "amount")];
                _point set ["stock",_stock];
                _point set ["lastStockUpdateAt",_now];
                _points set [_pointId,_point];
                _r set ["status","FULFILLED"];
                _r set ["fulfilledAt",_now];
                _r set ["fulfilledAmount",_r get "amount"];
                _fulfilled = _fulfilled + 1;
            } else {
                _r set ["status","WAITING_STOCK"];
            };
        };
    };
    _requests set [_id,_r];
} forEach _ordered;
missionNamespace setVariable ["rav_supply_points",_points];
missionNamespace setVariable ["rav_supply_requests",_requests];
_fulfilled
