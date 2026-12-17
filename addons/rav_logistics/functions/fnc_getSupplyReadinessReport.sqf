/*
    Returns a read-only logistics readiness picture for active supply points.
    call rav_fnc_getSupplyReadinessReport
*/
if (!isServer) exitWith {createHashMap};
private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _report = createHashMapFromArray [
    ["generatedAt", diag_tickTime], ["activePoints", 0], ["criticalPoints", 0],
    ["lowCategories", 0], ["deliveriesQueued", 0], ["deliveriesInTransit", 0],
    ["deliveriesFailed", 0], ["points", createHashMap]
];
private _pointRows = createHashMap;
{
    private _id = _x;
    private _point = _points get _id;
    if ((_point getOrDefault ["status", "REMOVED"]) isEqualTo "ACTIVE") then {
        _report set ["activePoints", (_report get "activePoints") + 1];
        private _stock = _point getOrDefault ["stock", createHashMap];
        private _low = [];
        {if ((_stock getOrDefault [_x, 0]) <= 1) then {_low pushBack _x}} forEach ["AMMO", "FUEL", "REPAIR", "MEDICAL"];
        _report set ["lowCategories", (_report get "lowCategories") + count _low];
        if (count _low >= 3) then {_report set ["criticalPoints", (_report get "criticalPoints") + 1]};
        _pointRows set [_id, createHashMapFromArray [
            ["side", _point getOrDefault ["side", sideUnknown]],
            ["role", _point getOrDefault ["role", "DEFAULT"]],
            ["stock", _stock], ["lowCategories", _low],
            ["position", _point getOrDefault ["position", []]]
        ]];
    };
} forEach (keys _points);
{
    private _status = (_deliveries get _x) getOrDefault ["status", ""];
    switch (_status) do {
        case "QUEUED": {_report set ["deliveriesQueued", (_report get "deliveriesQueued") + 1]};
        case "WAITING_STOCK": {_report set ["deliveriesQueued", (_report get "deliveriesQueued") + 1]};
        case "WAITING_ASSET": {_report set ["deliveriesQueued", (_report get "deliveriesQueued") + 1]};
        case "TO_SOURCE": {_report set ["deliveriesInTransit", (_report get "deliveriesInTransit") + 1]};
        case "LOADING": {_report set ["deliveriesInTransit", (_report get "deliveriesInTransit") + 1]};
        case "TO_DESTINATION": {_report set ["deliveriesInTransit", (_report get "deliveriesInTransit") + 1]};
        case "UNLOADING": {_report set ["deliveriesInTransit", (_report get "deliveriesInTransit") + 1]};
        case "FAILED": {_report set ["deliveriesFailed", (_report get "deliveriesFailed") + 1]};
    };
} forEach (keys _deliveries);
_report set ["points", _pointRows];
missionNamespace setVariable ["rav_supply_readiness_report", _report];
_report
