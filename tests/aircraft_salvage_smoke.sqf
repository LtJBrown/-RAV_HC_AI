/* Non-destructive guard test for aircraft-wreck salvage. Does not issue movement orders. */
if (!isServer) exitWith {};
private _functionsReady =
    !isNil "rav_fnc_registerAircraftWreck" &&
    {!isNil "rav_fnc_registerAircraftRecoveryAsset"} &&
    {!isNil "rav_fnc_requestAircraftSalvage"} &&
    {!isNil "rav_fnc_processAircraftSalvage"};
if (!_functionsReady) exitWith {
    diag_log "[RAV TEST] FAIL: aircraft salvage functions are not registered.";
};
private _invalidRequestAccepted = ["RAV_TEST_INVALID", "RAV_NO_SUCH_WRECK", 50, 1800] call rav_fnc_requestAircraftSalvage;
if (_invalidRequestAccepted) exitWith {
    diag_log "[RAV TEST] FAIL: salvage accepted an unknown wreck ID.";
};
diag_log "[RAV TEST] PASS: salvage functions are registered and reject unknown wreck IDs without moving assets.";
diag_log "[RAV TEST] INFO: execute a live wreck-tow test in a dedicated test mission before operational use.";
