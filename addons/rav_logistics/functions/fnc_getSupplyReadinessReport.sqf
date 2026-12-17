/*
    Returns a read-only logistics readiness picture for active supply points.
    Low-stock thresholds use the same role targets and resupply fraction as
    rav_fnc_manageSupplyNetwork.

    call rav_fnc_getSupplyReadinessReport
*/
if (!isServer) exitWith {createHashMap};

private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _targets = missionNamespace getVariable ["rav_supply_network_target_stock", createHashMap];
if !(_targets isEqualType createHashMap) then {_targets = createHashMap};
private _defaultTargets = createHashMapFromArray [["AMMO", 4], ["FUEL", 4], ["REPAIR", 3], ["MEDICAL", 2]];
private _fractionValue = missionNamespace getVariable ["rav_supply_network_resupply_fraction", 0.50];
private _fraction = if (_fractionValue isEqualType 0) then {(_fractionValue max 0.10) min 1} else {0.50};
private _categories = ["AMMO", "FUEL", "REPAIR", "MEDICAL"];

private _report = createHashMapFromArray [
    ["generatedAt", diag_tickTime], ["activePoints", 0], ["criticalPoints", 0],
    ["lowCategories", 0], ["deliveriesQueued", 0], ["deliveriesWaitingForStock", 0],
    ["deliveriesWaitingForAsset", 0], ["deliveriesInTransit", 0],
    ["deliveriesPointUnavailable", 0], ["deliveriesFailed", 0],
    ["deliveriesExpired", 0], ["deliveriesComplete", 0], ["points", createHashMap]
];
private _pointRows = createHashMap;
{
    private _id = _x;
    private _point = _points get _id;
    if ((_point getOrDefault ["status", "REMOVED"]) isEqualTo "ACTIVE") then {
        _report set ["activePoints", (_report get "activePoints") + 1];
        private _role = toUpper (_point getOrDefault ["role", "DEFAULT"]);
        private _roleTargets = _targets getOrDefault [_role, _targets getOrDefault ["DEFAULT", _defaultTargets]];
        if !(_roleTargets isEqualType createHashMap) then {_roleTargets = _defaultTargets};
        private _stock = _point getOrDefault ["stock", createHashMap];
        if !(_stock isEqualType createHashMap) then {_stock = createHashMap};
        private _low = [];
        private _targetRow = createHashMap;
        {
            private _category = _x;
            private _targetAmount = _roleTargets getOrDefault [_category, _defaultTargets get _category];
            if !(_targetAmount isEqualType 0 && {_targetAmount >= 0}) then {_targetAmount = _defaultTargets get _category};
            private _current = _stock getOrDefault [_category, 0];
            if !(_current isEqualType 0) then {_current = 0};
            _targetRow set [_category, _targetAmount];
            if (_targetAmount > 0 && {_current < (_targetAmount * _fraction)}) then {_low pushBack _category};
        } forEach _categories;
        _report set ["lowCategories", (_report get "lowCategories") + count _low];
        if (count _low >= 3) then {_report set ["criticalPoints", (_report get "criticalPoints") + 1]};
        _pointRows set [_id, createHashMapFromArray [
            ["side", _point getOrDefault ["side", sideUnknown]],
            ["role", _role], ["stock", _stock], ["targetStock", _targetRow],
            ["resupplyThreshold", _fraction], ["lowCategories", _low],
            ["position", _point getOrDefault ["position", []]]
        ]];
    };
} forEach (keys _points);

{
    private _status = (_deliveries get _x) getOrDefault ["status", ""];
    switch (_status) do {
        case "QUEUED": {_report set ["deliveriesQueued", (_report get "deliveriesQueued") + 1]};
        case "WAITING_STOCK": {
            _report set ["deliveriesQueued", (_report get "deliveriesQueued") + 1];
            _report set ["deliveriesWaitingForStock", (_report get "deliveriesWaitingForStock") + 1];
        };
        case "WAITING_ASSET": {
            _report set ["deliveriesQueued", (_report get "deliveriesQueued") + 1];
            _report set ["deliveriesWaitingForAsset", (_report get "deliveriesWaitingForAsset") + 1];
        };
        case "TO_SOURCE": {_report set ["deliveriesInTransit", (_report get "deliveriesInTransit") + 1]};
        case "LOADING": {_report set ["deliveriesInTransit", (_report get "deliveriesInTransit") + 1]};
        case "TO_DESTINATION": {_report set ["deliveriesInTransit", (_report get "deliveriesInTransit") + 1]};
        case "UNLOADING": {_report set ["deliveriesInTransit", (_report get "deliveriesInTransit") + 1]};
        case "POINT_UNAVAILABLE": {_report set ["deliveriesPointUnavailable", (_report get "deliveriesPointUnavailable") + 1]};
        case "FAILED": {_report set ["deliveriesFailed", (_report get "deliveriesFailed") + 1]};
        case "EXPIRED": {_report set ["deliveriesExpired", (_report get "deliveriesExpired") + 1]};
        case "COMPLETE": {_report set ["deliveriesComplete", (_report get "deliveriesComplete") + 1]};
    };
} forEach (keys _deliveries);

_report set ["points", _pointRows];
missionNamespace setVariable ["rav_supply_readiness_report", _report];
_report
