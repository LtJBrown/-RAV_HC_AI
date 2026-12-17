/*
    Independent side commander scheduler.
    Each side gets a separate state context and its own due time; cycles are
    serialized on the server but never share commander ledgers or decisions.
*/
if (!isServer) exitWith {};

if (isClass (configFile >> "CfgPatches" >> "rav_editor")) then {
    private _bootstrapDeadline = diag_tickTime + 30;
    waitUntil {
        sleep 0.1;
        (missionNamespace getVariable ["rav_editor_bootstrap_complete", false]) ||
        {diag_tickTime >= _bootstrapDeadline}
    };
    if !(missionNamespace getVariable ["rav_editor_bootstrap_complete", false]) then {
        ["Native Eden module bootstrap timed out; initializing commander instances with mission defaults."] call rav_fnc_log;
    };
};

sleep (((missionNamespace getVariable ["rav_startup_delay", 0]) max 0) min 3600);
[] call rav_fnc_initCommanderInstances;

// Campaign restoration must complete after side instances are created and before
// the scheduler is allowed to issue its first autonomous orders.
if (isClass (configFile >> "CfgPatches" >> "rav_campaign")) then {
    [] call rav_fnc_initializeCampaign;
    private _campaignDeadline = diag_tickTime + 30;
    waitUntil {
        sleep 0.1;
        (missionNamespace getVariable ["rav_campaign_bootstrap_complete", false]) ||
        {diag_tickTime >= _campaignDeadline}
    };
    if !(missionNamespace getVariable ["rav_campaign_bootstrap_complete", false]) then {
        ["Campaign restoration timed out; commander instances will run from mission defaults."] call rav_fnc_log;
    };
};

while {missionNamespace getVariable ["rav_core_initialized", false]} do {
    if (missionNamespace getVariable ["rav_core_enabled", true]) then {
        private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
        private _now = diag_tickTime;
        {
            private _instanceId = _x;
            private _instance = _instances getOrDefault [_instanceId, createHashMap];
            if (
                count _instance > 0 &&
                {_instance getOrDefault ["enabled", false]} &&
                {_now >= (_instance getOrDefault ["nextCycleAt", 0])}
            ) then {
                [_instanceId] call rav_fnc_runCommanderInstance;
            };
        } forEach (keys _instances);
    };
    sleep 0.25;
};
