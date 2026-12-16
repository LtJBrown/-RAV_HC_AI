/*
    Initializes authoritative server state.
    Must only run on the server.
*/
if (!isServer) exitWith { false };

if (missionNamespace getVariable ["rav_core_initialized", false]) exitWith { true };

missionNamespace setVariable ["rav_core_state", createHashMapFromArray [
    ["running", true],
    ["cycle", 0],
    ["lastCycleAt", diag_tickTime],
    ["groupsManaged", 0],
    ["version", missionNamespace getVariable ["rav_core_version", "unknown"]]
]];

missionNamespace setVariable ["rav_core_initialized", true];

["Server initialization complete."] call rav_fnc_log;
[] spawn rav_fnc_serverLoop;

true
