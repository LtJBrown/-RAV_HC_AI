/* Read-only smoke check; run on the authoritative server after RAV startup. */
if (!isServer) exitWith {diag_log "[RAV 3.3.1 TEST] Run on the server.";};
private _result = call rav_fnc_validateCommanderIsolation;
missionNamespace setVariable ["rav_331_isolation_smoke", _result];
if (_result getOrDefault ["ok", false]) then {
    diag_log format ["[RAV 3.3.1 TEST] PASS: %1", _result get "instances"];
} else {
    diag_log format ["[RAV 3.3.1 TEST] FAIL: %1", _result getOrDefault ["failures", []]];
};
_result
