/*
    RAV_HC_AI 2.9.0 supply-delivery watchdog smoke test.

    Run on a dedicated server in a disposable mission:
      [] execVM "tests\\supply_delivery_watchdog_smoke.sqf";

    Uses in-memory records only. It creates no vehicles, groups, waypoints,
    cargo, or physical convoy movement.
*/
if (!isServer) exitWith {false};

private _result = createHashMapFromArray [
    ["passed", false], ["version", "2.9.0"], ["checks", createHashMap],
    ["errors", []], ["startedAt", diag_tickTime]
];
private _checks = _result get "checks";
private _errors = _result get "errors";

private _expired = createHashMapFromArray [
    ["status", "TO_DESTINATION"], ["phaseStartedAt", 100]
];
private _notExpired = createHashMapFromArray [
    ["status", "TO_SOURCE"], ["phaseStartedAt", 250]
];
private _noPhaseClock = createHashMapFromArray [["status", "LOADING"]];
private _queued = createHashMapFromArray [
    ["status", "WAITING_ASSET"], ["phaseStartedAt", 10]
];
private _terminal = createHashMapFromArray [
    ["status", "FAILED"], ["phaseStartedAt", 10]
];

_checks set ["expiredTransitPhaseDetected", [_expired, 300, 180] call rav_fnc_isSupplyDeliveryPhaseTimedOut];
_checks set ["activePhaseWithinLimitRetained", !([_notExpired, 300, 180] call rav_fnc_isSupplyDeliveryPhaseTimedOut)];
_checks set ["missingPhaseClockDoesNotFalseExpire", !([_noPhaseClock, 9000, 180] call rav_fnc_isSupplyDeliveryPhaseTimedOut)];
_checks set ["queuedStateExcluded", !([_queued, 9000, 180] call rav_fnc_isSupplyDeliveryPhaseTimedOut)];
_checks set ["terminalStateExcluded", !([_terminal, 9000, 180] call rav_fnc_isSupplyDeliveryPhaseTimedOut)];
_checks set ["disabledTimeoutExcluded", !([_expired, 300, 0] call rav_fnc_isSupplyDeliveryPhaseTimedOut)];

{
    if !(_checks get _x) then {
        _errors pushBack format ["Watchdog assertion failed: %1", _x];
    };
} forEach [
    "expiredTransitPhaseDetected", "activePhaseWithinLimitRetained",
    "missingPhaseClockDoesNotFalseExpire", "queuedStateExcluded",
    "terminalStateExcluded", "disabledTimeoutExcluded"
];

private _savedDeliveriesExists = !(isNil {missionNamespace getVariable "rav_supply_deliveries"});
private _savedDeliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _savedPointsExists = !(isNil {missionNamespace getVariable "rav_supply_points"});
private _savedPoints = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _savedTargetsExists = !(isNil {missionNamespace getVariable "rav_supply_network_target_stock"});
private _savedTargets = missionNamespace getVariable ["rav_supply_network_target_stock", createHashMap];
private _savedFractionExists = !(isNil {missionNamespace getVariable "rav_supply_network_resupply_fraction"});
private _savedFraction = missionNamespace getVariable ["rav_supply_network_resupply_fraction", 0.50];
private _savedReportExists = !(isNil {missionNamespace getVariable "rav_supply_readiness_report"});
private _savedReport = missionNamespace getVariable ["rav_supply_readiness_report", createHashMap];

missionNamespace setVariable ["rav_supply_points", createHashMap];
missionNamespace setVariable ["rav_supply_network_target_stock", createHashMap];
missionNamespace setVariable ["rav_supply_network_resupply_fraction", 0.50];
missionNamespace setVariable ["rav_supply_deliveries", createHashMapFromArray [
    ["D_TIMEOUT", createHashMapFromArray [["status", "FAILED"], ["failureCode", "PHASE_TIMEOUT"]]],
    ["D_OTHER_FAILURE", createHashMapFromArray [["status", "FAILED"], ["failureCode", "VEHICLE_LOST"]]],
    ["D_COMPLETE", createHashMapFromArray [["status", "COMPLETE"]]]
]];
private _report = call rav_fnc_getSupplyReadinessReport;
_checks set ["timeoutFailureCountReported", (_report getOrDefault ["deliveriesTimedOut", -1]) isEqualTo 1];
_checks set ["allFailuresStillCounted", (_report getOrDefault ["deliveriesFailed", -1]) isEqualTo 2];
if !(_checks get "timeoutFailureCountReported") then {_errors pushBack "Readiness report did not identify phase-timeout failures."};
if !(_checks get "allFailuresStillCounted") then {_errors pushBack "Readiness report no longer counts all failures."};

if (_savedDeliveriesExists) then {missionNamespace setVariable ["rav_supply_deliveries", _savedDeliveries]} else {missionNamespace setVariable ["rav_supply_deliveries", nil]};
if (_savedPointsExists) then {missionNamespace setVariable ["rav_supply_points", _savedPoints]} else {missionNamespace setVariable ["rav_supply_points", nil]};
if (_savedTargetsExists) then {missionNamespace setVariable ["rav_supply_network_target_stock", _savedTargets]} else {missionNamespace setVariable ["rav_supply_network_target_stock", nil]};
if (_savedFractionExists) then {missionNamespace setVariable ["rav_supply_network_resupply_fraction", _savedFraction]} else {missionNamespace setVariable ["rav_supply_network_resupply_fraction", nil]};
if (_savedReportExists) then {missionNamespace setVariable ["rav_supply_readiness_report", _savedReport]} else {missionNamespace setVariable ["rav_supply_readiness_report", nil]};

_result set ["finishedAt", diag_tickTime];
_result set ["passed", count _errors isEqualTo 0];
missionNamespace setVariable ["rav_test_supply_delivery_watchdog_result", _result];
diag_log format ["[RAV TEST] supply-delivery watchdog result: %1", _result];
_result
