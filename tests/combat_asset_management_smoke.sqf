/*
    RAV 2.4.0 combat-asset management smoke test.

    Run on the dedicated server in a disposable mission:
      [] execVM "tests\\combat_asset_management_smoke.sqf";

    This is an empty-state / wiring test. It does not create assets, move groups,
    call supply services, consume stock, or issue fire orders.
*/
if (!isServer) exitWith {false};
private _result = createHashMapFromArray [
    ["passed", false], ["checks", createHashMap], ["errors", []], ["startedAt", diag_tickTime]
];
private _checks = _result get "checks";
private _errors = _result get "errors";

_checks set ["managerFunctionRegistered", !isNil "rav_fnc_manageCombatAssets"];
if !(_checks get "managerFunctionRegistered") then {_errors pushBack "Combat-asset manager function is not registered."};

private _hadAssets = !(isNil {missionNamespace getVariable "rav_combat_assets"});
private _hadRequests = !(isNil {missionNamespace getVariable "rav_combat_support_requests"});
private _hadPoints = !(isNil {missionNamespace getVariable "rav_supply_points"});
private _hadEnabled = !(isNil {missionNamespace getVariable "rav_combat_asset_management_enabled"});
private _oldAssets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _oldRequests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
private _oldPoints = missionNamespace getVariable ["rav_supply_points", createHashMap];
private _oldEnabled = missionNamespace getVariable ["rav_combat_asset_management_enabled", true];
missionNamespace setVariable ["rav_combat_assets", createHashMap];
missionNamespace setVariable ["rav_combat_support_requests", createHashMap];
missionNamespace setVariable ["rav_supply_points", createHashMap];
missionNamespace setVariable ["rav_combat_asset_management_enabled", true];
private _stats = call rav_fnc_manageCombatAssets;
_checks set ["emptyAssetStateReturnsStats", _stats isEqualType createHashMap && {"assetsChecked" in (keys _stats)}];
if !(_checks get "emptyAssetStateReturnsStats") then {_errors pushBack "Manager did not return its telemetry map for an empty asset pool."};
_checks set ["emptyAssetPoolHasNoServiceActions", (_stats getOrDefault ["serviceActions", -1]) isEqualTo 0];
if !(_checks get "emptyAssetPoolHasNoServiceActions") then {_errors pushBack "Empty asset pool unexpectedly performed a service action."};

if (_hadAssets) then {missionNamespace setVariable ["rav_combat_assets", _oldAssets]} else {missionNamespace setVariable ["rav_combat_assets", nil]};
if (_hadRequests) then {missionNamespace setVariable ["rav_combat_support_requests", _oldRequests]} else {missionNamespace setVariable ["rav_combat_support_requests", nil]};
if (_hadPoints) then {missionNamespace setVariable ["rav_supply_points", _oldPoints]} else {missionNamespace setVariable ["rav_supply_points", nil]};
if (_hadEnabled) then {missionNamespace setVariable ["rav_combat_asset_management_enabled", _oldEnabled]} else {missionNamespace setVariable ["rav_combat_asset_management_enabled", nil]};

_result set ["passed", count _errors isEqualTo 0];
_result set ["finishedAt", diag_tickTime];
missionNamespace setVariable ["rav_test_combat_asset_management_result", _result];
diag_log format ["[RAV TEST] combat asset management result: %1", _result];
_result
