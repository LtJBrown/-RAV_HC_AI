/*
    RAV HC AI 3.0.0 read-only logistics readiness and stock-commitment report.
    Includes role-specific stock readiness, queued outbound commitments,
    physically reserved shipments, and delivery lifecycle totals.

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

private _outboundPending = createHashMap;
private _outboundReserved = createHashMap;
{
    private _delivery = _deliveries get _x;
    private _sourceId = _delivery getOrDefault ["sourcePointId", ""];
    private _category = _delivery getOrDefault ["category", ""];
    private _amountValue = _delivery getOrDefault ["amount", 0];
    private _amount = if (_amountValue isEqualType 0 && {_amountValue > 0}) then {_amountValue} else {0};
    if (_sourceId isNotEqualTo "" && {_category in _categories} && {_amount > 0}) then {
        private _status = _delivery getOrDefault ["status", ""];
        private _reserved = _delivery getOrDefault ["stockReserved", false];
        private _targetMap = if (_reserved) then {_outboundReserved} else {_outboundPending};
        if (_reserved || {_status in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET"]}) then {
            private _pointMap = _targetMap getOrDefault [_sourceId, createHashMap];
            if !(_pointMap isEqualType createHashMap) then {_pointMap = createHashMap};
            _pointMap set [_category, (_pointMap getOrDefault [_category, 0]) + _amount];
            _targetMap set [_sourceId, _pointMap];
        };
    };
} forEach (keys _deliveries);

private _report = createHashMapFromArray [
    ["generatedAt", diag_tickTime], ["activePoints", 0], ["criticalPoints", 0],
    ["lowCategories", 0], ["deliveriesQueued", 0], ["deliveriesWaitingForStock", 0],
    ["deliveriesWaitingForAsset", 0], ["deliveriesInTransit", 0],
    ["deliveriesPointUnavailable", 0], ["deliveriesFailed", 0],
    ["deliveriesTimedOut", 0], ["deliveriesExpired", 0], ["deliveriesComplete", 0],
    ["deliveriesRecovered", 0], ["deliveriesStockLost", 0], ["points", createHashMap]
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
        private _pendingByCategory = _outboundPending getOrDefault [_id, createHashMap];
        private _reservedByCategory = _outboundReserved getOrDefault [_id, createHashMap];
        private _low = [];
        private _targetRow = createHashMap;
        private _projectedAvailable = createHashMap;
        {
            private _category = _x;
            private _targetValue = _roleTargets getOrDefault [_category, _defaultTargets get _category];
            private _targetAmount = if (_targetValue isEqualType 0 && {_targetValue >= 0}) then {_targetValue} else {_defaultTargets get _category};
            private _stockValue = _stock getOrDefault [_category, 0];
            private _current = if (_stockValue isEqualType 0) then {_stockValue} else {0};
            private _pending = _pendingByCategory getOrDefault [_category, 0];
            _targetRow set [_category, _targetAmount];
            _projectedAvailable set [_category, _current - _pending];
            if (_targetAmount > 0 && {_current < (_targetAmount * _fraction)}) then {_low pushBack _category};
        } forEach _categories;
        _report set ["lowCategories", (_report get "lowCategories") + count _low];
        if (count _low >= 3) then {_report set ["criticalPoints", (_report get "criticalPoints") + 1]};
        _pointRows set [_id, createHashMapFromArray [
            ["side", _point getOrDefault ["side", sideUnknown]],
            ["role", _role], ["stock", _stock], ["targetStock", _targetRow],
            ["resupplyThreshold", _fraction], ["lowCategories", _low],
            ["outboundPendingByCategory", _pendingByCategory],
            ["outboundReservedByCategory", _reservedByCategory],
            ["projectedAvailableAfterPending", _projectedAvailable],
            ["position", _point getOrDefault ["position", []]]
        ]];
    };
} forEach (keys _points);

{
    private _delivery = _deliveries get _x;
    private _status = _delivery getOrDefault ["status", ""];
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
        case "FAILED": {
            _report set ["deliveriesFailed", (_report get "deliveriesFailed") + 1];
            if ((_delivery getOrDefault ["failureCode", ""]) isEqualTo "PHASE_TIMEOUT") then {
                _report set ["deliveriesTimedOut", (_report get "deliveriesTimedOut") + 1];
            };
        };
        case "EXPIRED": {_report set ["deliveriesExpired", (_report get "deliveriesExpired") + 1]};
        case "COMPLETE": {_report set ["deliveriesComplete", (_report get "deliveriesComplete") + 1]};
        case "RECOVERED": {_report set ["deliveriesRecovered", (_report get "deliveriesRecovered") + 1]};
        case "STOCK_LOST": {_report set ["deliveriesStockLost", (_report get "deliveriesStockLost") + 1]};
    };
} forEach (keys _deliveries);

_report set ["points", _pointRows];
_report set ["outboundPendingByPoint", _outboundPending];
_report set ["outboundReservedByPoint", _outboundReserved];
missionNamespace setVariable ["rav_supply_readiness_report", _report];
_report
