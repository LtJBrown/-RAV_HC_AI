/*
    RAV 2.3.0 combat target deconfliction and weapon-envelope smoke test.

    Run on the dedicated server in a disposable mission:
      [] execVM "tests\\combat_deconfliction_smoke.sqf";

    This test does not register assets, enable live fire, or issue weapon orders.
    It tests target-claim arbitration and the safe unknown-config range fallback.
*/
if (!isServer) exitWith {false};
private _result = createHashMapFromArray [
    ["passed", false], ["checks", createHashMap], ["errors", []], ["startedAt", diag_tickTime]
];
private _checks = _result get "checks";
private _errors = _result get "errors";
private _claims = createHashMap;

private _first = [
    _claims, "WEST|TARGET_01", "REQ_ARMOR", "ASSET_ARMOR", 70, "ARMOR", "weapon_cannon"
] call rav_fnc_claimCombatTarget;
_checks set ["firstClaimAccepted", _first getOrDefault ["claimed", false]];
if !(_checks get "firstClaimAccepted") then {_errors pushBack "Initial target claim was not accepted."};

private _better = [
    _claims, "WEST|TARGET_01", "REQ_ANTIARMOR", "ASSET_AT", 88, "ANTI_ARMOR", "weapon_at"
] call rav_fnc_claimCombatTarget;
_checks set ["betterAssetTakesOver", (_better getOrDefault ["claimed", false]) && {(_better getOrDefault ["supersededRequestId", ""]) isEqualTo "REQ_ARMOR"}];
if !(_checks get "betterAssetTakesOver") then {_errors pushBack "Higher-scored compatible asset did not take over the target claim."};

private _lower = [
    _claims, "WEST|TARGET_01", "REQ_SECOND_ARMOR", "ASSET_SECOND", 75, "ARMOR", "weapon_cannon"
] call rav_fnc_claimCombatTarget;
_checks set ["lowerAssetRejected", !(_lower getOrDefault ["claimed", true]) && {(_lower getOrDefault ["reason", ""]) isEqualTo "CLAIMED_BY_BETTER_ASSET"}];
if !(_checks get "lowerAssetRejected") then {_errors pushBack "Lower-scored asset was allowed to duplicate a better asset's target."};

private _sameRequest = [
    _claims, "WEST|TARGET_01", "REQ_ANTIARMOR", "ASSET_AT", 90, "ANTI_ARMOR", "weapon_at"
] call rav_fnc_claimCombatTarget;
_checks set ["sameRequestCanRefreshClaim", (_sameRequest getOrDefault ["claimed", false]) && {(_sameRequest getOrDefault ["reason", ""]) isEqualTo "CLAIM_RETAINED"}];
if !(_checks get "sameRequestCanRefreshClaim") then {_errors pushBack "Existing request could not refresh its own target claim."};

// Opposing friendly sides keep separate target-claim namespaces.
private _otherSide = [
    _claims, "EAST|TARGET_01", "REQ_EAST", "ASSET_EAST", 70, "ARMOR", "weapon_cannon"
] call rav_fnc_claimCombatTarget;
_checks set ["claimsAreSideScoped", _otherSide getOrDefault ["claimed", false]];
if !(_checks get "claimsAreSideScoped") then {_errors pushBack "Target deconfliction was not side-scoped."};

private _invalid = [_claims, "", "REQ_BAD", "ASSET_BAD", 10, "GENERAL", ""] call rav_fnc_claimCombatTarget;
_checks set ["invalidClaimRejected", !(_invalid getOrDefault ["claimed", true])];
if !(_checks get "invalidClaimRejected") then {_errors pushBack "Invalid target claim was accepted."};

private _unknownTurret = createHashMapFromArray [
    ["canEngage", true], ["weapons", ["RAV_TEST_NONEXISTENT_WEAPON"]],
    ["ammoProfiles", [createHashMapFromArray [
        ["magazineClass", "RAV_TEST_UNKNOWN_MAGAZINE"], ["rounds", 12]
    ]]]
];
private _fallback = [_unknownTurret, "ARMORED", 1200, 2500] call rav_fnc_evaluateCombatWeaponEnvelope;
_checks set ["unknownWeaponConfigUsesBoundedFallback", (_fallback getOrDefault ["valid", false]) && {!(_fallback getOrDefault ["rangeKnown", true])} && {(_fallback getOrDefault ["maxRange", 0]) isEqualTo 2500}];
if !(_checks get "unknownWeaponConfigUsesBoundedFallback") then {_errors pushBack "Unknown weapon config did not use the explicit bounded role-range fallback."};

private _outsideFallback = [_unknownTurret, "ARMORED", 3000, 2500] call rav_fnc_evaluateCombatWeaponEnvelope;
_checks set ["fallbackRoleRangeEnforced", !(_outsideFallback getOrDefault ["valid", true]) && {(_outsideFallback getOrDefault ["reason", ""]) isEqualTo "OUTSIDE_FALLBACK_ROLE_RANGE"}];
if !(_checks get "fallbackRoleRangeEnforced") then {_errors pushBack "Unknown weapon config bypassed the role fallback range."};

private _oldLiveFire = missionNamespace getVariable ["rav_combat_support_live_fire", true];
missionNamespace setVariable ["rav_combat_support_live_fire", false];
private _execution = [] call rav_fnc_executeCombatSupport;
missionNamespace setVariable ["rav_combat_support_live_fire", _oldLiveFire];
_checks set ["executionReturnsDeconflictionStats", _execution isEqualType createHashMap && {"duplicateTargetsAvoided" in (keys _execution)} && {"targetHandoffs" in (keys _execution)}];
if !(_checks get "executionReturnsDeconflictionStats") then {_errors pushBack "Combat execution did not expose target-deconfliction statistics."};

_result set ["claimCount", count _claims];
_result set ["passed", count _errors isEqualTo 0];
_result set ["finishedAt", diag_tickTime];
missionNamespace setVariable ["rav_test_combat_deconfliction_result", _result];
diag_log format ["[RAV TEST] combat deconfliction result: %1", _result];
_result
