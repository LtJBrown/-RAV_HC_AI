/*
    RAV HC AI 3.3.1 — three-side integration scenario.
    Spawn three opposing AI forces, independent armor/transport/recovery assets,
    reserves, objectives and supply points. Run on a disposable Altis server.
*/
if (!isServer) exitWith {};
[] spawn {
    private _deadline = diag_tickTime + 90;
    waitUntil {
        sleep 0.25;
        (missionNamespace getVariable ["rav_commander_instances_initialized", false]) || {diag_tickTime >= _deadline}
    };
    if !(missionNamespace getVariable ["rav_commander_instances_initialized", false]) exitWith {
        diag_log "[RAV 3.3.1 TEST] FAIL: commander initialization timeout.";
    };

    private _failures = [];
    private _definitions = [
        [west, "B_Soldier_F", "B_MBT_01_cannon_F", "B_MRAP_01_F", [7000, 7000, 0], east],
        [east, "O_Soldier_F", "O_MBT_02_cannon_F", "O_MRAP_02_F", [15000, 15000, 0], west],
        [resistance, "I_Soldier_F", "I_MBT_03_cannon_F", "I_MRAP_03_F", [23000, 8000, 0], west]
    ];

    {
        _x params ["_side", "_manClass", "_tankClass", "_carClass", "_base", "_hostileSide"];
        private _mainGroup = createGroup [_side, true];
        for "_i" from 0 to 4 do {
            _mainGroup createUnit [_manClass, _base vectorAdd [_i * 3, 0, 0], [], 0, "NONE"];
        };
        private _reserveGroup = createGroup [_side, true];
        for "_i" from 0 to 3 do {
            _reserveGroup createUnit [_manClass, _base vectorAdd [30 + (_i * 3), 0, 0], [], 0, "NONE"];
        };

        private _tank = createVehicle [_tankClass, _base vectorAdd [100, 0, 0], [], 0, "NONE"];
        createVehicleCrew _tank;
        private _transport = createVehicle [_carClass, _base vectorAdd [150, 0, 0], [], 0, "NONE"];
        createVehicleCrew _transport;
        private _recovery = createVehicle [_carClass, _base vectorAdd [200, 0, 0], [], 0, "NONE"];
        createVehicleCrew _recovery;

        private _supplyId = format ["RAV331_SUPPLY_%1", str _side];
        private _objectiveId = format ["RAV331_OBJECTIVE_%1", str _side];
        private _contactId = format ["RAV331_CONTACT_%1", str _side];
        private _registrations = [
            _side,
            {
                params ["_side", "_mainGroup", "_reserveGroup", "_tank", "_transport", "_recovery", "_base", "_objectiveId", "_supplyId", "_contactId", "_hostileSide"];
                private _ok = createHashMap;
                _ok set ["objective", [_objectiveId, _side, _base vectorAdd [0, 300, 0], 75, 4, 6000, 100, 200] call rav_fnc_registerObjective];
                _ok set ["reserve", [format ["RAV331_RESERVE_%1", str _side], _reserveGroup, _side, "GENERAL", 70] call rav_fnc_registerReserve];
                _ok set ["combatAsset", [format ["RAV331_ARMOR_%1", str _side], group (effectiveCommander _tank), "ARMOR", 80, 1800] call rav_fnc_registerCombatAsset];
                _ok set ["transport", [_transport, "GENERAL", -1, 60] call rav_fnc_registerTransport];
                _ok set ["recovery", [format ["RAV331_RECOVERY_%1", str _side], _recovery, 70, 8] call rav_fnc_registerVehicleRecoveryAsset];
                private _stock = createHashMapFromArray [["AMMO", 120], ["FUEL", 80], ["REPAIR", 40], ["MEDICAL", 60]];
                _ok set ["supply", [_supplyId, _side, _base vectorAdd [250, 0, 0], _stock] call rav_fnc_registerSupplyPoint];
                _ok set ["contact", [_contactId, _hostileSide, _base vectorAdd [1000, 1000, 0], 3, 0.7, "RAV_331_TEST", 900, _side, "GROUND_VEHICLE", 1, 300, []] call rav_fnc_reportContact];
                _ok
            },
            [_side, _mainGroup, _reserveGroup, _tank, _transport, _recovery, _base, _objectiveId, _supplyId, _contactId, _hostileSide]
        ] call rav_fnc_withCommanderInstance;

        if !(_registrations isEqualType createHashMap) then {
            _failures pushBack format ["%1 registration context failed", _side];
        } else {
            {
                if !(_registrations getOrDefault [_x, false]) then {
                    _failures pushBack format ["%1 failed to register %2", _side, _x];
                };
            } forEach ["objective", "reserve", "combatAsset", "transport", "recovery", "supply", "contact"];
        };
    } forEach _definitions;

    private _unscopedAccepted = ["RAV331_UNSCOPED", east, [10000, 10000, 0], 1, 0.5, "TEST", 300] call rav_fnc_reportContact;
    if (_unscopedAccepted) then {_failures pushBack "Unscoped intelligence was accepted with independent commanders active";};

    // Same contact ID is deliberately reused on each side. Each report must
    // remain in its observer's intelligence picture and nowhere else.
    {
        private _observer = _x;
        private _contactOk = [_observer, {
            params ["_observer"];
            ["RAV331_SCOPED_PROBE", east, [12000, 12000, 0], 1, 0.5, "TEST", 300, _observer, "INFANTRY", 1, 100, []] call rav_fnc_reportContact
        }, [_observer]] call rav_fnc_withCommanderInstance;
        if (!_contactOk) then {_failures pushBack format ["%1 scoped intelligence probe was rejected", _observer];};
    } forEach [west, east, resistance];
    {
        private _observer = _x;
        private _containsProbe = [_observer, {
            params ["_observer"];
            (missionNamespace getVariable ["rav_intel_contacts", []]) findIf {
                (_x getOrDefault ["id", ""]) isEqualTo "RAV331_SCOPED_PROBE" &&
                {(_x getOrDefault ["observerSide", sideUnknown]) isEqualTo _observer}
            } >= 0
        }, [_observer]] call rav_fnc_withCommanderInstance;
        if (!_containsProbe) then {_failures pushBack format ["%1 did not retain its own scoped intelligence probe", _observer];};
    } forEach [west, east, resistance];

    // Check the global Core stop at the instance API boundary, not just the scheduler.
    private _coreEnabled = missionNamespace getVariable ["rav_core_enabled", true];
    private _beforeCoreStop = _instances get (str west);
    private _beforeCycles = _beforeCoreStop getOrDefault ["cycles", 0];
    missionNamespace setVariable ["rav_core_enabled", false];
    private _coreStopResult = [str west] call rav_fnc_runCommanderInstance;
    missionNamespace setVariable ["rav_core_enabled", _coreEnabled];
    _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
    private _afterCoreStop = _instances get (str west);
    if (_coreStopResult || {(_afterCoreStop getOrDefault ["cycles", 0]) isNotEqualTo _beforeCycles}) then {
        _failures pushBack "Global Core shutdown did not block a direct commander cycle";
    };

    private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
    {
        private _instance = _instances get _x;
        private _settings = _instance get "settings";
        private _interval = switch (_x) do {
            case "WEST": {12};
            case "EAST": {18};
            default {24};
        };
        _settings set ["cycleInterval", _interval];
        _instance set ["settings", _settings];
        _instance set ["nextCycleAt", 0];
        _instances set [_x, _instance];
    } forEach [str west, str east, str resistance];
    missionNamespace setVariable ["rav_commander_instances", _instances];

    {
        private _id = _x;
        [_id] call rav_fnc_runCommanderInstance;
        _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
        private _instance = _instances get _id;
        private _settings = _instance get "settings";
        private _actual = (_instance get "nextCycleAt") - (_instance get "lastCycleAt");
        private _expected = _settings get "cycleInterval";
        if (abs (_actual - _expected) > 0.05) then {
            _failures pushBack format ["%1 scheduler interval mismatch: expected %2, got %3", _id, _expected, _actual];
        };
    } forEach [str west, str east, str resistance];

    _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
    private _east = _instances get str east;
    private _eastCycles = _east get "cycles";
    _east set ["enabled", false];
    _instances set [str east, _east];
    missionNamespace setVariable ["rav_commander_instances", _instances];
    private _disabledResult = [str east] call rav_fnc_runCommanderInstance;
    _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
    _east = _instances get str east;
    if (_disabledResult || {(_east get "cycles") isNotEqualTo _eastCycles}) then {
        _failures pushBack "Disabled OPFOR instance executed a cycle";
    };
    _east set ["enabled", true];
    _instances set [str east, _east];
    missionNamespace setVariable ["rav_commander_instances", _instances];

    private _validation = call rav_fnc_validateCommanderIsolation;
    if !(_validation getOrDefault ["ok", false]) then {
        {_failures pushBack _x;} forEach (_validation getOrDefault ["failures", []]);
    };

    if (count _failures isEqualTo 0) then {
        diag_log format ["[RAV 3.3.1 TEST] PASS: all side registries isolated. %1", _validation get "instances"];
    } else {
        diag_log format ["[RAV 3.3.1 TEST] FAILURES: %1", _failures];
    };
    missionNamespace setVariable ["rav_331_test_result", createHashMapFromArray [
        ["ok", count _failures isEqualTo 0], ["failures", _failures], ["validation", _validation]
    ]];
};
