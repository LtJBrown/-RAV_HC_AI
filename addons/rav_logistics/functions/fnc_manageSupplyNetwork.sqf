/*
    RAV HC AI 3.0.0 - priority-aware battlefield supply network planner.

    Builds a deterministic shortage queue, prioritizes critical forward points,
    and accounts for already queued shipments before allocating source surplus.
    Physical deliveries continue to use the existing transport state machine.

    call rav_fnc_manageSupplyNetwork

    Controls:
      rav_supply_network_enabled
      rav_supply_network_interval
      rav_supply_network_target_stock
      rav_supply_network_resupply_fraction
      rav_supply_network_delivery_ttl
      rav_supply_network_min_source_surplus
      rav_supply_network_role_priority
*/
if (!isServer) exitWith {createHashMap};

private _now = diag_tickTime;
private _enabledValue = missionNamespace getVariable ["rav_supply_network_enabled", true];
private _enabled = _enabledValue isEqualType true && {_enabledValue};
private _intervalValue = missionNamespace getVariable ["rav_supply_network_interval", 60];
private _interval = if (_intervalValue isEqualType 0) then {(_intervalValue max 10) min 3600} else {60};
private _lastRun = missionNamespace getVariable ["rav_supply_network_last_run", -1e12];
private _stats = createHashMapFromArray [
    ["pointsChecked", 0], ["shortagesFound", 0], ["deliveriesPrioritized", 0],
    ["deliveriesQueued", 0], ["deliveriesAlreadyQueued", 0],
    ["noSourceSurplus", 0], ["deferredByCommitments", 0],
    ["deliveryQueueRejected", 0], ["pendingCommitmentsAccounted", 0],
    ["highestPriorityQueued", 0], ["disabled", !_enabled],
    ["throttled", false], ["lastRunAt", _lastRun]
];
if (!_enabled) exitWith {
    missionNamespace setVariable ["rav_supply_network_stats", _stats];
    _stats
};
if (_now - _lastRun < _interval) exitWith {
    _stats set ["throttled", true];
    missionNamespace setVariable ["rav_supply_network_stats", _stats];
    _stats
};
missionNamespace setVariable ["rav_supply_network_last_run", _now];

private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _targets = missionNamespace getVariable ["rav_supply_network_target_stock", createHashMap];
if !(_targets isEqualType createHashMap) then {_targets = createHashMap};
private _defaultTargets = createHashMapFromArray [
    ["AMMO", 4], ["FUEL", 4], ["REPAIR", 3], ["MEDICAL", 2]
];
private _defaultRolePriority = createHashMapFromArray [
    ["FORWARD", 60], ["FOB", 50], ["DEFAULT", 30], ["DEPOT", 5]
];
private _rolePriority = missionNamespace getVariable ["rav_supply_network_role_priority", createHashMap];
if !(_rolePriority isEqualType createHashMap) then {_rolePriority = createHashMap};
private _fractionValue = missionNamespace getVariable ["rav_supply_network_resupply_fraction", 0.50];
private _fraction = if (_fractionValue isEqualType 0) then {(_fractionValue max 0.10) min 1} else {0.50};
private _ttlValue = missionNamespace getVariable ["rav_supply_network_delivery_ttl", 7200];
private _ttl = if (_ttlValue isEqualType 0) then {(_ttlValue max 300) min 86400} else {7200};
private _surplusValue = missionNamespace getVariable ["rav_supply_network_min_source_surplus", 1];
private _surplusMinimum = if (_surplusValue isEqualType 0) then {_surplusValue max 0} else {1};
private _categories = ["AMMO", "FUEL", "REPAIR", "MEDICAL"];

// Account for queued shipments whose stock has not yet been reserved. Without
// this ledger, several forward points can all plan against the same depot stock.
private _commitments = createHashMap;
{
    private _delivery = _deliveries get _x;
    private _status = _delivery getOrDefault ["status", ""];
    if (_status in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET"] && {!(_delivery getOrDefault ["stockReserved", false])}) then {
        private _sourceId = _delivery getOrDefault ["sourcePointId", ""];
        private _category = _delivery getOrDefault ["category", ""];
        private _amount = _delivery getOrDefault ["amount", 0];
        if (_sourceId isNotEqualTo "" && {_category in _categories} && {_amount isEqualType 0} && {_amount > 0}) then {
            private _key = format ["%1|%2", _sourceId, _category];
            _commitments set [_key, (_commitments getOrDefault [_key, 0]) + _amount];
            _stats set ["pendingCommitmentsAccounted", (_stats get "pendingCommitmentsAccounted") + 1];
        };
    };
} forEach (keys _deliveries);

// Create a stable priority queue before selecting sources. Higher role weight
// and a larger proportional shortage produce a higher dispatcher priority.
private _candidates = [];
{
    private _destinationId = _x;
    private _destination = _points get _destinationId;
    if ((_destination getOrDefault ["status", "REMOVED"]) isEqualTo "ACTIVE") then {
        _stats set ["pointsChecked", (_stats get "pointsChecked") + 1];
        private _role = toUpper (_destination getOrDefault ["role", "DEFAULT"]);
        private _roleTargets = _targets getOrDefault [_role, _targets getOrDefault ["DEFAULT", _defaultTargets]];
        if !(_roleTargets isEqualType createHashMap) then {_roleTargets = _defaultTargets};
        private _destinationStock = _destination getOrDefault ["stock", createHashMap];
        if !(_destinationStock isEqualType createHashMap) then {_destinationStock = createHashMap};
        private _weightValue = _rolePriority getOrDefault [_role, _defaultRolePriority getOrDefault [_role, 30]];
        private _roleWeight = if (_weightValue isEqualType 0) then {(_weightValue max 0) min 60} else {_defaultRolePriority getOrDefault [_role, 30]};

        {
            private _category = _x;
            private _targetAmount = _roleTargets getOrDefault [_category, _defaultTargets get _category];
            if (_targetAmount isEqualType 0 && {_targetAmount > 0}) then {
                private _current = _destinationStock getOrDefault [_category, 0];
                if !(_current isEqualType 0) then {_current = 0};
                if (_current < (_targetAmount * _fraction)) then {
                    _stats set ["shortagesFound", (_stats get "shortagesFound") + 1];
                    private _pending = (keys _deliveries) findIf {
                        private _delivery = _deliveries get _x;
                        (_delivery getOrDefault ["destinationPointId", ""]) isEqualTo _destinationId &&
                        {(_delivery getOrDefault ["category", ""]) isEqualTo _category} &&
                        {(_delivery getOrDefault ["status", ""]) in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET", "TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"]}
                    };
                    if (_pending >= 0) then {
                        _stats set ["deliveriesAlreadyQueued", (_stats get "deliveriesAlreadyQueued") + 1];
                    } else {
                        private _severity = (((_targetAmount - _current) / _targetAmount) max 0) min 1;
                        private _priority = (((floor (_roleWeight + (40 * _severity))) max 1) min 100);
                        private _needed = ceil (_targetAmount - _current);
                        _candidates pushBack [-_priority, _destinationId, _category, _needed, _priority];
                    };
                };
            };
        } forEach _categories;
    };
} forEach (keys _points);
_candidates sort true;
_stats set ["deliveriesPrioritized", count _candidates];

{
    private _row = _x;
    private _destinationId = _row select 1;
    private _category = _row select 2;
    private _needed = _row select 3;
    private _priority = _row select 4;
    private _destination = _points get _destinationId;
    private _bestSourceId = "";
    private _bestSurplus = 0;
    private _bestDistance = 1e12;
    private _commitmentBlocked = false;

    {
        private _sourceId = _x;
        private _source = _points get _sourceId;
        if (_sourceId isNotEqualTo _destinationId &&
            {(_source getOrDefault ["status", "REMOVED"]) isEqualTo "ACTIVE"} &&
            {(_source getOrDefault ["side", sideUnknown]) isEqualTo (_destination getOrDefault ["side", sideUnknown])}) then {
            private _sourceStock = _source getOrDefault ["stock", createHashMap];
            if (_sourceStock isEqualType createHashMap) then {
                private _sourceRole = toUpper (_source getOrDefault ["role", "DEFAULT"]);
                private _sourceTargets = _targets getOrDefault [_sourceRole, _targets getOrDefault ["DEFAULT", _defaultTargets]];
                if !(_sourceTargets isEqualType createHashMap) then {_sourceTargets = _defaultTargets};
                private _reserveValue = _sourceTargets getOrDefault [_category, _defaultTargets get _category];
                private _sourceReserve = if (_reserveValue isEqualType 0 && {_reserveValue >= 0}) then {_reserveValue} else {_defaultTargets get _category};
                private _stockValue = _sourceStock getOrDefault [_category, 0];
                private _availableStock = if (_stockValue isEqualType 0) then {_stockValue} else {0};
                private _uncommittedSurplus = _availableStock - _sourceReserve - _surplusMinimum;
                private _commitmentKey = format ["%1|%2", _sourceId, _category];
                private _committed = _commitments getOrDefault [_commitmentKey, 0];
                private _surplus = _uncommittedSurplus - _committed;
                if (_uncommittedSurplus >= 1 && {_surplus < 1}) then {_commitmentBlocked = true};
                if (_surplus >= 1) then {
                    private _sourcePosition = _source getOrDefault ["position", []];
                    private _destinationPosition = _destination getOrDefault ["position", []];
                    if (count _sourcePosition >= 2 && {count _destinationPosition >= 2}) then {
                        private _distance = _sourcePosition distance2D _destinationPosition;
                        if (_surplus > _bestSurplus || {_surplus isEqualTo _bestSurplus && {_distance < _bestDistance}}) then {
                            _bestSourceId = _sourceId;
                            _bestSurplus = _surplus;
                            _bestDistance = _distance;
                        };
                    };
                };
            };
        };
    } forEach (keys _points);

    if (_bestSourceId isEqualTo "") then {
        if (_commitmentBlocked) then {
            _stats set ["deferredByCommitments", (_stats get "deferredByCommitments") + 1];
        } else {
            _stats set ["noSourceSurplus", (_stats get "noSourceSurplus") + 1];
        };
    } else {
        private _amount = _needed min (floor _bestSurplus);
        if (_amount > 0) then {
            private _deliveryId = format ["RAV_AUTO_%1_%2_%3", _destinationId, _category, floor (_now * 1000)];
            private _queued = [_deliveryId, _destination get "side", _bestSourceId, _destinationId, _category, _amount, _priority, _ttl] call rav_fnc_requestSupplyDelivery;
            if (_queued) then {
                private _commitmentKey = format ["%1|%2", _bestSourceId, _category];
                _commitments set [_commitmentKey, (_commitments getOrDefault [_commitmentKey, 0]) + _amount];
                _stats set ["deliveriesQueued", (_stats get "deliveriesQueued") + 1];
                _stats set ["highestPriorityQueued", (_stats get "highestPriorityQueued") max _priority];
                _deliveries = missionNamespace getVariable ["rav_supply_deliveries", _deliveries];
            } else {
                _stats set ["deliveryQueueRejected", (_stats get "deliveryQueueRejected") + 1];
            };
        };
    };
} forEach _candidates;

_stats set ["lastRunAt", _now];
missionNamespace setVariable ["rav_supply_network_stats", _stats];
_stats
