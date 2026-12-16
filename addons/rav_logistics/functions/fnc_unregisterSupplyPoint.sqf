/* [_id] call rav_fnc_unregisterSupplyPoint */
if (!isServer) exitWith {false};
params [["_id", "", [""]]];
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
if (isNil {_points get _id}) exitWith {false};
_points deleteAt _id;
missionNamespace setVariable ["rav_supply_points",_points];
private _requests = missionNamespace getVariable ["rav_supply_requests",createHashMap];
{
    private _request = _requests get _x;
    if ((_request getOrDefault ["pointId",""]) isEqualTo _id && {(_request getOrDefault ["status",""]) in ["QUEUED","WAITING_STOCK"]}) then {
        _request set ["status","POINT_REMOVED"];
        _requests set [_x,_request];
    };
} forEach (keys _requests);
missionNamespace setVariable ["rav_supply_requests",_requests];
true
