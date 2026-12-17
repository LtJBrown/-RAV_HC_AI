/*
    RAV_HC_AI 3.0.0 logistics command-and-control smoke test.

    Run on a dedicated server in a disposable mission:
      [] execVM "tests\\logistics_command_control_smoke.sqf";

    Uses in-memory supply records only. It does not create vehicles, groups,
    waypoints, cargo, or physical convoy movement.
*/
if (!isServer) exitWith {false};

private _result = createHashMapFromArray [
    ["passed", false], ["version", "3.0.0"], ["checks", createHashMap],
    ["errors", []], ["startedAt", diag_tickTime]
];
private _checks = _result get "checks";
private _errors = _result get "errors";
private _names = [
    "rav_supply_points", "rav_supply_deliveries", "rav_supply_network_target_stock",
    "rav_supply_network_resupply_fraction", "rav_supply_network_enabled",
    "rav_supply_network_interval", "rav_supply_network_last_run",
    "rav_supply_network_stats", "rav_supply_network_min_source_surplus",
    "rav_supply_network_role_priority", "rav_supply_readiness_report"
];
private _saved = createHashMap;
{
    private _name = _x;
    private _exists = !(isNil {missionNamespace getVariable _name});
    private _value = if (_exists) then {missionNamespace getVariable _name} else {false};
    _saved set [_name, [_exists, _value]];
} forEach _names;

private _defaultStock = createHashMapFromArray [["AMMO", 4], ["FUEL", 4], ["REPAIR", 3], ["MEDICAL", 2]];
private _targetStock = createHashMapFromArray [
    ["DEFAULT", _defaultStock],
    ["DEPOT", createHashMapFromArray [["AMMO", 10], ["FUEL", 0], ["REPAIR", 0], ["MEDICAL", 0]]],
    ["FORWARD", createHashMapFromArray [["AMMO", 10], ["FUEL", 0], ["REPAIR", 0], ["MEDICAL", 0]]]
];
private _rolePriority = createHashMapFromArray [["FORWARD", 60], ["FOB", 50], ["DEFAULT", 30], ["DEPOT", 5]];
private _reportPoints = createHashMapFromArray [
    ["TEST_DEPOT", createHashMapFromArray [
        ["id", "TEST_DEPOT"], ["side", west], ["position", [0, 0, 0]],
        ["status", "ACTIVE"], ["role", "DEPOT"],
        ["stock", createHashMapFromArray [["AMMO", 16], ["FUEL", 8], ["REPAIR", 8], ["MEDICAL", 5]]]
    ]],
    ["TEST_FORWARD", createHashMapFromArray [
        ["id", "TEST_FORWARD"], ["side", west], ["position", [100, 100, 0]],
        ["status", "ACTIVE"], ["role", "FORWARD"],
        ["stock", createHashMapFromArray [["AMMO", 0], ["FUEL", 0], ["REPAIR", 0], ["MEDICAL", 0]]]
    ]]
];
private _reportDeliveries = createHashMapFromArray [
    ["D_PENDING", createHashMapFromArray [
        ["status", "WAITING_ASSET"], ["sourcePointId", "TEST_DEPOT"],
        ["category", "AMMO"], ["amount", 3], ["stockReserved", false]
    ]],
    ["D_RESERVED", createHashMapFromArray [
        ["status", "TO_DESTINATION"], ["sourcePointId", "TEST_DEPOT"],
        ["category", "FUEL"], ["amount", 2], ["stockReserved", true]
    ]],
    ["D_TIMEOUT", createHashMapFromArray [["status", "FAILED"], ["failureCode", "PHASE_TIMEOUT"]]],
    ["D_FAILED", createHashMapFromArray [["status", "FAILED"], ["failureCode", "VEHICLE_LOST"]]]
];
missionNamespace setVariable ["rav_supply_points", _reportPoints];
missionNamespace setVariable ["rav_supply_deliveries", _reportDeliveries];
missionNamespace setVariable ["rav_supply_network_target_stock", _targetStock];
missionNamespace setVariable ["rav_supply_network_resupply_fraction", 0.50];

private _report = call rav_fnc_getSupplyReadinessReport;
private _depotRow = (_report get "points") get "TEST_DEPOT";
private _pending = _depotRow get "outboundPendingByCategory";
private _reserved = _depotRow get "outboundReservedByCategory";
private _projected = _depotRow get "projectedAvailableAfterPending";
_checks set ["pendingOutboundStockReported", (_pending getOrDefault ["AMMO", 0]) isEqualTo 3];
_checks set ["reservedOutboundStockReported", (_reserved getOrDefault ["FUEL", 0]) isEqualTo 2];
_checks set ["projectedStockDeductsPendingOnly", (_projected getOrDefault ["AMMO", -1]) isEqualTo 13];
_checks set ["phaseTimeoutReported", (_report getOrDefault ["deliveriesTimedOut", -1]) isEqualTo 1];
_checks set ["genericFailuresRemainCounted", (_report getOrDefault ["deliveriesFailed", -1]) isEqualTo 2];

// Test priority ordering and source-stock commitment accounting. Only one
// request can claim the single five-unit surplus above the depot reserve.
private _plannerPoints = createHashMapFromArray [
    ["TEST_DEPOT", createHashMapFromArray [
        ["id", "TEST_DEPOT"], ["side", west], ["position", [0, 0, 0]],
        ["status", "ACTIVE"], ["role", "DEPOT"],
        ["stock", createHashMapFromArray [["AMMO", 16], ["FUEL", 0], ["REPAIR", 0], ["MEDICAL", 0]]]
    ]],
    ["FORWARD_HIGH", createHashMapFromArray [
        ["id", "FORWARD_HIGH"], ["side", west], ["position", [100, 100, 0]],
        ["status", "ACTIVE"], ["role", "FORWARD"],
        ["stock", createHashMapFromArray [["AMMO", 0], ["FUEL", 0], ["REPAIR", 0], ["MEDICAL", 0]]]
    ]],
    ["FORWARD_LOW", createHashMapFromArray [
        ["id", "FORWARD_LOW"], ["side", west], ["position", [200, 200, 0]],
        ["status", "ACTIVE"], ["role", "FORWARD"],
        ["stock", createHashMapFromArray [["AMMO", 4], ["FUEL", 0], ["REPAIR", 0], ["MEDICAL", 0]]]
    ]]
];
missionNamespace setVariable ["rav_supply_points", _plannerPoints];
missionNamespace setVariable ["rav_supply_deliveries", createHashMap];
missionNamespace setVariable ["rav_supply_network_target_stock", _targetStock];
missionNamespace setVariable ["rav_supply_network_resupply_fraction", 0.50];
missionNamespace setVariable ["rav_supply_network_enabled", true];
missionNamespace setVariable ["rav_supply_network_interval", 10];
missionNamespace setVariable ["rav_supply_network_last_run", -1e12];
missionNamespace setVariable ["rav_supply_network_min_source_surplus", 1];
missionNamespace setVariable ["rav_supply_network_role_priority", _rolePriority];

private _stats = call rav_fnc_manageSupplyNetwork;
private _queuedDeliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _queuedRows = keys _queuedDeliveries;
private _firstDelivery = if (count _queuedRows > 0) then {_queuedDeliveries get (_queuedRows select 0)} else {createHashMap};
_checks set ["moreUrgentForwardPointQueuedFirst", count _queuedDeliveries isEqualTo 1 && {(_firstDelivery getOrDefault ["destinationPointId", ""]) isEqualTo "FORWARD_HIGH"}];
_checks set ["priorityReflectsShortageSeverity", (_firstDelivery getOrDefault ["priority", 0]) > 80];
_checks set ["pendingCommitmentBlocksOverbooking", (_stats getOrDefault ["deferredByCommitments", 0]) isEqualTo 1];
_checks set ["onlyRealStockSurplusQueued", (_firstDelivery getOrDefault ["amount", 0]) isEqualTo 5];

{
    if !(_checks get _x) then {_errors pushBack format ["Logistics assertion failed: %1", _x]};
} forEach [
    "pendingOutboundStockReported", "reservedOutboundStockReported",
    "projectedStockDeductsPendingOnly", "phaseTimeoutReported",
    "genericFailuresRemainCounted", "moreUrgentForwardPointQueuedFirst",
    "priorityReflectsShortageSeverity", "pendingCommitmentBlocksOverbooking",
    "onlyRealStockSurplusQueued"
];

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
missionNamespace setVariable ["rav_test_logistics_command_control_result", _result];
diag_log format ["[RAV TEST] logistics command-and-control result: %1", _result];
_result
