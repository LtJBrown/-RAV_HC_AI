/*
    RAV_HC_AI 2.7.0 battlefield logistics smoke test.
    Run on a dedicated server in a disposable mission:
      [] execVM "tests\\battlefield_logistics_smoke.sqf";
    No vehicles, groups, supply points, or stock are created.
*/
if (!isServer) exitWith {false};
private _result = createHashMapFromArray [["passed", false], ["checks", createHashMap], ["errors", []], ["version", "2.7.0"]];
private _checks = _result get "checks";
private _errors = _result get "errors";
private _oldPoints = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _oldDeliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _oldTargets = missionNamespace getVariable ["rav_supply_network_target_stock", createHashMap];
private _oldEnabled = missionNamespace getVariable ["rav_supply_network_enabled", true];
private _oldLastRun = missionNamespace getVariable ["rav_supply_network_last_run", -1e12];

missionNamespace setVariable ["rav_supply_points", createHashMap];
missionNamespace setVariable ["rav_supply_deliveries", createHashMap];
missionNamespace setVariable ["rav_supply_network_target_stock", createHashMap];
missionNamespace setVariable ["rav_supply_network_enabled", true];
missionNamespace setVariable ["rav_supply_network_last_run", -1e12];
private _stats = call rav_fnc_manageSupplyNetwork;
private _report = call rav_fnc_getSupplyReadinessReport;
_checks set ["managerReturnsHashMap", _stats isEqualType createHashMap];
_checks set ["emptyNetworkChecksZeroPoints", (_stats getOrDefault ["pointsChecked", -1]) isEqualTo 0];
_checks set ["noSyntheticDeliveries", count (missionNamespace getVariable ["rav_supply_deliveries", createHashMap]) isEqualTo 0];
_checks set ["readinessReportReturnsHashMap", _report isEqualType createHashMap];
_checks set ["emptyReportHasZeroActivePoints", (_report getOrDefault ["activePoints", -1]) isEqualTo 0];
{if !(_checks get _x) then {_errors pushBack format ["Check failed: %1", _x]}} forEach ["managerReturnsHashMap", "emptyNetworkChecksZeroPoints", "noSyntheticDeliveries", "readinessReportReturnsHashMap", "emptyReportHasZeroActivePoints"];

missionNamespace setVariable ["rav_supply_points", _oldPoints];
missionNamespace setVariable ["rav_supply_deliveries", _oldDeliveries];
missionNamespace setVariable ["rav_supply_network_target_stock", _oldTargets];
missionNamespace setVariable ["rav_supply_network_enabled", _oldEnabled];
missionNamespace setVariable ["rav_supply_network_last_run", _oldLastRun];
_result set ["finishedAt", diag_tickTime];
_result set ["passed", count _errors isEqualTo 0];
missionNamespace setVariable ["rav_test_battlefield_logistics_result", _result];
diag_log format ["[RAV TEST] battlefield logistics result: %1", _result];
_result
