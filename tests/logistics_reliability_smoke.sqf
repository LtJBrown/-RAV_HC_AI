/*
    RAV_HC_AI 2.8.0 logistics reliability smoke test.

    Run on a dedicated server in a disposable mission:
      [] execVM "tests\\logistics_reliability_smoke.sqf";

    The test uses in-memory supply-point and delivery records only. It does
    not create vehicles, groups, inventory, waypoints, or physical convoys.
*/
if (!isServer) exitWith {false};

private _result = createHashMapFromArray [
    ["passed", false], ["version", "2.8.0"], ["checks", createHashMap],
    ["errors", []], ["startedAt", diag_tickTime]
];
private _checks = _result get "checks";
private _errors = _result get "errors";
private _names = [
    "rav_supply_points", "rav_supply_deliveries", "rav_supply_network_target_stock",
    "rav_supply_network_resupply_fraction", "rav_supply_network_enabled",
    "rav_supply_network_last_run", "rav_supply_network_stats", "rav_supply_readiness_report"
];
private _saved = createHashMap;
{
    private _name = _x;
    private _exists = !(isNil {missionNamespace getVariable _name});
    private _value = if (_exists) then {missionNamespace getVariable _name} else {false};
    _saved set [_name, [_exists, _value]];
} forEach _names;

private _targets = createHashMapFromArray [
    ["DEFAULT", createHashMapFromArray [["AMMO", 4], ["FUEL", 4], ["REPAIR", 3], ["MEDICAL", 2]]],
    ["FORWARD", createHashMapFromArray [["AMMO", 10], ["FUEL", 8], ["REPAIR", 6], ["MEDICAL", 4]]]
];
private _points = createHashMapFromArray [
    ["TEST_FORWARD", createHashMapFromArray [
        ["id", "TEST_FORWARD"], ["side", west], ["position", [100, 100, 0]],
        ["status", "ACTIVE"], ["role", "FORWARD"],
        ["stock", createHashMapFromArray [["AMMO", 1], ["FUEL", 0], ["REPAIR", 3], ["MEDICAL", 3]]]
    ]],
    ["TEST_DEPOT", createHashMapFromArray [
        ["id", "TEST_DEPOT"], ["side", west], ["position", [0, 0, 0]],
        ["status", "ACTIVE"], ["role", "DEPOT"],
        ["stock", createHashMapFromArray [["AMMO", 50], ["FUEL", 50], ["REPAIR", 30], ["MEDICAL", 20]]]
    ]]
];
private _deliveries = createHashMapFromArray [
    ["D_QUEUED", createHashMapFromArray [["status", "QUEUED"]]],
    ["D_STOCK", createHashMapFromArray [["status", "WAITING_STOCK"]]],
    ["D_ASSET", createHashMapFromArray [["status", "WAITING_ASSET"]]],
    ["D_TRANSIT", createHashMapFromArray [["status", "TO_DESTINATION"]]],
    ["D_FAILED", createHashMapFromArray [["status", "FAILED"]]],
    ["D_EXPIRED", createHashMapFromArray [["status", "EXPIRED"]]],
    ["D_UNAVAILABLE", createHashMapFromArray [["status", "POINT_UNAVAILABLE"]]],
    ["D_COMPLETE", createHashMapFromArray [["status", "COMPLETE"]]]
];
missionNamespace setVariable ["rav_supply_points", _points];
missionNamespace setVariable ["rav_supply_deliveries", _deliveries];
missionNamespace setVariable ["rav_supply_network_target_stock", _targets];
missionNamespace setVariable ["rav_supply_network_resupply_fraction", 0.50];

private _report = call rav_fnc_getSupplyReadinessReport;
private _forward = (_report get "points") get "TEST_FORWARD";
_checks set ["roleSpecificTargetsReported", ((_forward get "targetStock") get "AMMO") isEqualTo 10];
_checks set ["thresholdAppliedToStock", (_forward get "lowCategories") isEqualTo ["AMMO", "FUEL"]];
_checks set ["globalLowCategoryCount", (_report get "lowCategories") isEqualTo 2];
_checks set ["queuedAggregateCompatible", (_report get "deliveriesQueued") isEqualTo 3];
_checks set ["waitingStockSeparated", (_report get "deliveriesWaitingForStock") isEqualTo 1];
_checks set ["waitingAssetSeparated", (_report get "deliveriesWaitingForAsset") isEqualTo 1];
_checks set ["inTransitCounted", (_report get "deliveriesInTransit") isEqualTo 1];
_checks set ["terminalDeliveryStatesReported",
    (_report get "deliveriesFailed") isEqualTo 1 &&
    {(_report get "deliveriesExpired") isEqualTo 1} &&
    {(_report get "deliveriesComplete") isEqualTo 1} &&
    {(_report get "deliveriesPointUnavailable") isEqualTo 1}
];
{
    if !(_checks get _x) then {_errors pushBack format ["Readiness assertion failed: %1", _x]};
} forEach [
    "roleSpecificTargetsReported", "thresholdAppliedToStock", "globalLowCategoryCount",
    "queuedAggregateCompatible", "waitingStockSeparated", "waitingAssetSeparated",
    "inTransitCounted", "terminalDeliveryStatesReported"
];

missionNamespace setVariable ["rav_supply_network_enabled", false];
private _beforeDeliveryIds = keys (missionNamespace getVariable ["rav_supply_deliveries", createHashMap]);
private _disabledStats = call rav_fnc_manageSupplyNetwork;
private _afterDeliveryIds = keys (missionNamespace getVariable ["rav_supply_deliveries", createHashMap]);
_checks set ["disabledManagerDoesNotQueue", (_disabledStats getOrDefault ["disabled", false]) && {_beforeDeliveryIds isEqualTo _afterDeliveryIds}];
if !(_checks get "disabledManagerDoesNotQueue") then {_errors pushBack "Disabled manager queued or changed delivery records."};

missionNamespace setVariable ["rav_supply_network_enabled", true];
missionNamespace setVariable ["rav_supply_network_last_run", -1e12];
missionNamespace setVariable ["rav_supply_points", createHashMapFromArray [
    ["TEST_FORWARD", _points get "TEST_FORWARD"]
]];
private _noSourceStats = call rav_fnc_manageSupplyNetwork;
_checks set ["noSourceDoesNotCreateDeliveries",
    (_noSourceStats getOrDefault ["deliveriesQueued", -1]) isEqualTo 0 &&
    {(_noSourceStats getOrDefault ["noSourceSurplus", 0]) > 0} &&
    {(count (missionNamespace getVariable ["rav_supply_deliveries", createHashMap])) isEqualTo count _deliveries}
];
if !(_checks get "noSourceDoesNotCreateDeliveries") then {_errors pushBack "Manager created a delivery without a stocked source."};

{
    private _name = _x;
    private _entry = _saved get _name;
    if (_entry select 0) then {
        missionNamespace setVariable [_name, _entry select 1];
    } else {
        missionNamespace setVariable [_name, nil];
    };
} forEach _names;

_result set ["finishedAt", diag_tickTime];
_result set ["passed", count _errors isEqualTo 0];
missionNamespace setVariable ["rav_test_logistics_reliability_result", _result];
diag_log format ["[RAV TEST] logistics reliability result: %1", _result];
_result
