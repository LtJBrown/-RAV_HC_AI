/*
    Bounded strategic scheduler.
    Runs the commander pipeline at a fixed interval while core is active.
*/
if (!isServer) exitWith {};

private _interval = 15;

while { missionNamespace getVariable ["rav_core_initialized", false] } do {
    private _state = missionNamespace getVariable ["rav_core_state", createHashMap];

    if (_state getOrDefault ["running", false]) then {
        private _cycle = (_state getOrDefault ["cycle", 0]) + 1;
        _state set ["cycle", _cycle];
        _state set ["lastCycleAt", diag_tickTime];
        missionNamespace setVariable ["rav_core_state", _state];

        if (!isNil "rav_fnc_runCommander") then {
            [] call rav_fnc_runCommander;
        };

        ["Commander scheduler cycle %1", [_cycle]] call rav_fnc_log;
    };

    sleep _interval;
};
