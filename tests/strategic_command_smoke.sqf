/* RAV 3.4.0 strategic command smoke test. Run on a disposable dedicated server. */
if (!isServer) exitWith {diag_log "[RAV 3.4.0 TEST] Run on the server.";};
[] spawn {
    private _deadline = diag_tickTime + 90;
    waitUntil {
        sleep 0.25;
        (missionNamespace getVariable ["rav_commander_instances_initialized", false]) || {diag_tickTime >= _deadline}
    };
    if !(missionNamespace getVariable ["rav_commander_instances_initialized", false]) exitWith {
        diag_log "[RAV 3.4.0 TEST] FAIL: commander instances were not initialized.";
    };

    private _failures = [];
    private _doctrineSetup = [
        [west, "OFFENSIVE", 0, 1],
        [east, "DEFENSIVE", 0, 1],
        [resistance, "BALANCED", 0, 1]
    ];
    {
        if !(_x call rav_fnc_setCommanderDoctrine) then {
            _failures pushBack format ["Could not configure doctrine for %1", _x select 0];
        };
    } forEach _doctrineSetup;

    private _readDoctrine = {
        params ["_side"];
        [_side, {missionNamespace getVariable ["rav_commander_doctrine", "MISSING"]}] call rav_fnc_withCommanderInstance
    };
    if !(([west] call _readDoctrine) isEqualTo "OFFENSIVE") then {_failures pushBack "BLUFOR doctrine was not retained";};
    if !(([east] call _readDoctrine) isEqualTo "DEFENSIVE") then {_failures pushBack "OPFOR doctrine was not retained";};
    if !(([resistance] call _readDoctrine) isEqualTo "BALANCED") then {_failures pushBack "Independent doctrine was not retained";};

    // Test the actual posture policy against a controlled assessment.
    private _policyResults = [west, {
        private _objective = createHashMapFromArray [["id", "POLICY_TEST"], ["side", west], ["strategicSectorId", ""]];
        private _objectives = [_objective];
        private _assessments = createHashMapFromArray [["POLICY_TEST", createHashMapFromArray [
            ["threatScore", 1.0], ["forceRatio", 2.0], ["attackTargetConfidence", 0.8]
        ]]];
        private _decisions = createHashMapFromArray [["POLICY_TEST", createHashMapFromArray [
            ["posture", "HOLD"], ["urgency", 20]
        ]]];
        [_objectives, _assessments, _decisions, createHashMap] call rav_fnc_applyStrategicDoctrine;
        (_decisions get "POLICY_TEST") getOrDefault ["posture", "MISSING"]
    }] call rav_fnc_withCommanderInstance;
    if !(_policyResults isEqualTo "ATTACK") then {_failures pushBack format ["Offensive doctrine did not select ATTACK under favorable conditions (%1)", _policyResults];};

    private _eastPolicy = [east, {
        private _objective = createHashMapFromArray [["id", "POLICY_TEST_E"], ["side", east], ["strategicSectorId", ""]];
        private _objectives = [_objective];
        private _assessments = createHashMapFromArray [["POLICY_TEST_E", createHashMapFromArray [
            ["threatScore", 1.0], ["forceRatio", 0.8], ["attackTargetConfidence", 0.8]
        ]]];
        private _decisions = createHashMapFromArray [["POLICY_TEST_E", createHashMapFromArray [
            ["posture", "ATTACK"], ["urgency", 20]
        ]]];
        [_objectives, _assessments, _decisions, createHashMap] call rav_fnc_applyStrategicDoctrine;
        (_decisions get "POLICY_TEST_E") getOrDefault ["posture", "MISSING"]
    }] call rav_fnc_withCommanderInstance;
    if !(_eastPolicy isEqualTo "DEFEND") then {_failures pushBack format ["Defensive doctrine did not select DEFEND under local inferiority (%1)", _eastPolicy];};

    // Exercise global sector ownership with one uncontested force occupying a
    // sector whose initial owner is OPFOR. The other factions are outside it.
    private _westGroupIndex = allGroups findIf {
        side _x isEqualTo west && {!isNull _x} && {{alive _x} count units _x > 0}
    };
    if (_westGroupIndex < 0) then {
        _failures pushBack "No BLUFOR force available for sector capture test";
    } else {
        private _westPosition = getPosATL (leader (allGroups select _westGroupIndex));
        private _sectorId = "RAV340_VALIDATION_SECTOR";
        if !([_sectorId, _westPosition, 500, 90, 15, east] call rav_fnc_registerSector) then {
            _failures pushBack "Strategic sector registration failed";
        } else {
            [west, {call rav_fnc_updateStrategicPicture}] call rav_fnc_withCommanderInstance;
            sleep 16;
            [resistance, {call rav_fnc_updateStrategicPicture}] call rav_fnc_withCommanderInstance;
            private _control = missionNamespace getVariable ["rav_sector_control_state", createHashMap];
            private _sector = _control getOrDefault [_sectorId, createHashMap];
            if ((_sector getOrDefault ["owner", sideUnknown]) isNotEqualTo west) then {
                _failures pushBack format ["Sector ownership did not transfer to BLUFOR (status=%1, progress=%2)", _sector getOrDefault ["status", "MISSING"], _sector getOrDefault ["captureProgress", 0]];
            };
        };
    };

    // Retain a minimum reserve pool. Pause this test instance while the
    // reserve ledger is manipulated so the scheduler cannot race the probe.
    private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
    private _westInstance = _instances getOrDefault [str west, createHashMap];
    private _westWasEnabled = _westInstance getOrDefault ["enabled", true];
    _westInstance set ["enabled", false];
    _instances set [str west, _westInstance];
    missionNamespace setVariable ["rav_commander_instances", _instances];

    // Seed three fresh reserve groups so this check is independent of previous
    // automatic dispatches in the scenario.
    private _extraReserveGroups = [];
    private _westManClass = "B_Soldier_F";
    private _spawnBase = if (_westGroupIndex >= 0) then {getPosATL (leader (allGroups select _westGroupIndex))} else {[7000,7000,0]};
    for "_n" from 1 to 3 do {
        private _group = createGroup [west, true];
        for "_i" from 0 to 2 do {
            _group createUnit [_westManClass, _spawnBase vectorAdd [400 + (_n * 20) + (_i * 3), 0, 0], [], 0, "NONE"];
        };
        _extraReserveGroups pushBack _group;
    };
    private _reserveRegistration = [west, {
        params ["_groups"];
        private _ok = true;
        {
            _ok = _ok && ([format ["RAV340_TEST_RESERVE_%1", _forEachIndex], _x, west, "GENERAL", 80] call rav_fnc_registerReserve);
        } forEach _groups;
        _ok
    }, [_extraReserveGroups]] call rav_fnc_withCommanderInstance;
    if (!_reserveRegistration) then {_failures pushBack "Could not register test reserve groups";};

    private _reserveResult = [west, {
        private _reserves = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
        private _availableBefore = {
            private _record = _reserves get _x;
            private _group = _record getOrDefault ["group", grpNull];
            (_record getOrDefault ["side", sideUnknown]) isEqualTo west &&
            {(_record getOrDefault ["status", ""]) isEqualTo "AVAILABLE"} &&
            {!isNull _group} && {local _group} && {side _group isEqualTo west} &&
            {{alive _x} count units _group > 0} &&
            {{isPlayer _x} count units _group isEqualTo 0}
        } count (keys _reserves);
        private _objectives = missionNamespace getVariable ["rav_objectives", []];
        private _objectiveIndex = _objectives findIf {(_x getOrDefault ["side", sideUnknown]) isEqualTo west};
        if (_objectiveIndex < 0 || {_availableBefore < 2}) exitWith {createHashMapFromArray [["valid", false], ["availableBefore", _availableBefore]]};
        private _objective = _objectives select _objectiveIndex;
        private _objectiveId = _objective get "id";
        private _assessments = missionNamespace getVariable ["rav_objective_assessments", createHashMap];
        _assessments set [_objectiveId, createHashMapFromArray [["forceRatio", 99]]];
        missionNamespace setVariable ["rav_objective_assessments", _assessments];
        missionNamespace setVariable ["rav_commander_reserve_percent", 0];
        missionNamespace setVariable ["rav_commander_minimum_reserves", 1];
        private _requestId = "RAV340_RESERVE_RETENTION_TEST";
        private _oldRequests = missionNamespace getVariable ["rav_reinforcement_requests", createHashMap];
        missionNamespace setVariable ["rav_reinforcement_requests", createHashMap];
        private _queued = [_requestId, _objectiveId, west, 100, "GENERAL", 20, 600] call rav_fnc_requestReinforcements;
        private _dispatched = if (_queued) then {[createHashMap, _objectives, createHashMap] call rav_fnc_processReinforcements} else {0};
        _reserves = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
        private _availableAfter = {
            private _record = _reserves get _x;
            private _group = _record getOrDefault ["group", grpNull];
            (_record getOrDefault ["side", sideUnknown]) isEqualTo west &&
            {(_record getOrDefault ["status", ""]) isEqualTo "AVAILABLE"} &&
            {!isNull _group} && {local _group} && {side _group isEqualTo west} &&
            {{alive _x} count units _group > 0} &&
            {{isPlayer _x} count units _group isEqualTo 0}
        } count (keys _reserves);
        missionNamespace setVariable ["rav_reinforcement_requests", _oldRequests];
        createHashMapFromArray [
            ["valid", _queued && {_dispatched > 0} && {_availableAfter >= 1}],
            ["availableBefore", _availableBefore], ["dispatched", _dispatched], ["availableAfter", _availableAfter]
        ]
    }] call rav_fnc_withCommanderInstance;
    if !(_reserveResult getOrDefault ["valid", false]) then {
        _failures pushBack format ["Reserve retention check failed or lacked setup conditions: %1", _reserveResult];
    };
    _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
    _westInstance = _instances getOrDefault [str west, createHashMap];
    _westInstance set ["enabled", _westWasEnabled];
    _instances set [str west, _westInstance];
    missionNamespace setVariable ["rav_commander_instances", _instances];

    private _baseValidation = call rav_fnc_validateCommanderIsolation;
    if !(_baseValidation getOrDefault ["ok", false]) then {
        {_failures pushBack _x;} forEach (_baseValidation getOrDefault ["failures", []]);
    };

    if (count _failures isEqualTo 0) then {
        diag_log format ["[RAV 3.4.0 TEST] PASS: doctrine, sector capture and reserve retention. %1", _reserveResult];
    } else {
        diag_log format ["[RAV 3.4.0 TEST] FAILURES: %1", _failures];
    };
    missionNamespace setVariable ["rav_340_test_result", createHashMapFromArray [
        ["ok", count _failures isEqualTo 0], ["failures", _failures],
        ["reserveRetention", _reserveResult], ["baseIsolation", _baseValidation]
    ]];
};
