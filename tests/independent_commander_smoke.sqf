/* Run on the server in a disposable RAV test mission after mission startup. */
if (!isServer) exitWith {diag_log "[RAV TEST] Run this test on the server.";};

private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _requiredIds = [str west, str east, str resistance];
private _failures = [];

// Clear the test marker first so the smoke test is repeatable.
{
    if ([_x] call rav_fnc_enterCommanderInstance) then {
        missionNamespace setVariable ["rav_smoke_instance_marker", nil];
        [_x] call rav_fnc_exitCommanderInstance;
    };
} forEach _requiredIds;

{
    private _instance = _instances getOrDefault [_x, createHashMap];
    if (count _instance isEqualTo 0) then {
        _failures pushBack format ["Missing commander instance %1", _x];
    } else {
        private _settings = _instance getOrDefault ["settings", createHashMap];
        if (count _settings isEqualTo 0) then {
            _failures pushBack format ["Commander %1 has no independent settings map", _x];
        };
        private _coreState = (_instance getOrDefault ["state", createHashMap]) getOrDefault ["rav_core_state", createHashMap];
        if ((_coreState getOrDefault ["commanderSide", sideUnknown]) isNotEqualTo (_instance getOrDefault ["side", sideUnknown])) then {
            _failures pushBack format ["Commander %1 state side does not match its instance", _x];
        };
    };
} forEach _requiredIds;

if (count _failures isEqualTo 0) then {
    // Write a unique side-local value into BLUFOR's isolated state.
    if ([str west] call rav_fnc_enterCommanderInstance) then {
        missionNamespace setVariable ["rav_smoke_instance_marker", "BLUFOR_ONLY"];
        [str west] call rav_fnc_exitCommanderInstance;
    } else {
        _failures pushBack "Could not enter BLUFOR context";
    };

    if ([str east] call rav_fnc_enterCommanderInstance) then {
        if !(isNil {missionNamespace getVariable "rav_smoke_instance_marker"}) then {
            _failures pushBack "OPFOR inherited BLUFOR-only state";
        };
        missionNamespace setVariable ["rav_smoke_instance_marker", "OPFOR_ONLY"];
        missionNamespace setVariable ["rav_smoke_instance_marker", nil];
        [str east] call rav_fnc_exitCommanderInstance;
    } else {
        _failures pushBack "Could not enter OPFOR context";
    };

    if ([str resistance] call rav_fnc_enterCommanderInstance) then {
        if !(isNil {missionNamespace getVariable "rav_smoke_instance_marker"}) then {
            _failures pushBack "Independent inherited another side's state";
        };
        [str resistance] call rav_fnc_exitCommanderInstance;
    } else {
        _failures pushBack "Could not enter Independent context";
    };

    if ([str west] call rav_fnc_enterCommanderInstance) then {
        if ((missionNamespace getVariable ["rav_smoke_instance_marker", ""]) isNotEqualTo "BLUFOR_ONLY") then {
            _failures pushBack "BLUFOR side-local value was not persisted";
        };
        missionNamespace setVariable ["rav_smoke_instance_marker", nil];
        [str west] call rav_fnc_exitCommanderInstance;
    } else {
        _failures pushBack "Could not re-enter BLUFOR context";
    };
};

if (count _failures isEqualTo 0) then {
    diag_log format ["[RAV TEST] PASS: independent commander contexts %1.", _requiredIds];
} else {
    diag_log format ["[RAV TEST] FAILURES: %1", _failures];
};
