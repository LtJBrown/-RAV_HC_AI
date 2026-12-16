/*
    Bounded strategic scheduler.
    This is deliberately a skeleton: no legacy group orders are issued yet.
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

        // Future pipeline:
        // 1. collect intelligence snapshot
        // 2. evaluate objectives and force balance
        // 3. select task candidates
        // 4. validate group locality and availability
        // 5. dispatch orders through subsystem functions
        ["Commander scheduler cycle %1", [_cycle]] call rav_fnc_log;
    };

    sleep _interval;
};
