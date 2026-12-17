/*
    Translate the NR6-HAL editor-module subset into RAV mission state.
    Unknown or unsupported modules are recorded, never silently emulated.
*/
if (!isServer) exitWith {false};
params [["_logic", objNull, [objNull]]];
if (isNull _logic) exitWith {false};
if (_logic getVariable ["rav_compat_applied", false]) exitWith {true};
_logic setVariable ["rav_compat_applied", true];

private _class = typeOf _logic;
private _reportId = netId _logic;
if (_reportId isEqualTo "") then {_reportId = str _logic};
private _reports = missionNamespace getVariable ["rav_compat_module_report", createHashMap];
private _status = "UNSUPPORTED";
private _detail = "This NR6 module identity is preserved, but its behavior is not implemented in this RAV build.";
private _commanders = missionNamespace getVariable ["rav_compat_commanders", createHashMap];
private _scopes = missionNamespace getVariable ["rav_compat_scopes", createHashMap];
private _validSlots = ["LeaderHQ", "LeaderHQB", "LeaderHQC", "LeaderHQD", "LeaderHQE", "LeaderHQF", "LeaderHQG", "LeaderHQH"];

private _getSide = {
    params [["_sideName", "west", [""]]];
    switch (toLower _sideName) do {
        case "west": {west};
        case "east": {east};
        case "resistance": {resistance};
        default {sideUnknown};
    }
};

private _getSlot = {
    params ["_module", "_fallback"];
    private _linked = (synchronizedObjects _module) select {typeOf _x isEqualTo "NR6_HAL_Leader_Module"};
    if (count _linked > 0) exitWith {(_linked select 0) getVariable ["rav_compat_slot", _fallback]};
    _fallback
};

private _getSyncedGroups = {
    params ["_module"];
    private _groups = [];
    {
        if (_x isKindOf "CAManBase") then {
            private _group = group _x;
            if (!isNull _group) then {_groups pushBackUnique _group};
        };
    } forEach (synchronizedObjects _module);
    _groups
};

switch (_class) do {
    case "NR6_HAL_Core_Module": {
        private _wait = (_logic getVariable ["RydHQ_Wait", 15]) max 0;
        missionNamespace setVariable ["RydHQ_Wait", _wait];
        missionNamespace setVariable ["rav_compat_start_at", serverTime + _wait];
        _status = "SUPPORTED";
        _detail = format ["RAV commander startup delayed by %1 seconds.", _wait];
    };

    case "NR6_HAL_GenSettings_Module": {
        private _syncAttack = _logic getVariable ["RydxHQ_SynchroAttack", false];
        missionNamespace setVariable ["RydxHQ_SynchroAttack", _syncAttack];
        _status = "PARTIAL";
        _detail = "The synchronized-attack setting is preserved as migration metadata; RAV runs its own coordinated attack phases and this legacy toggle does not enable or disable them. Radio, actions, LZ, magic-service, and legacy pathfinding settings are not mapped.";
    };

    case "NR6_HAL_Leader_Module": {
        private _slot = _logic getVariable ["LeaderType", "LeaderHQ"];
        private _sideName = _logic getVariable ["LeaderSide", "west"];
        private _side = [_sideName] call _getSide;
        if !(_slot in _validSlots) then {_slot = "LeaderHQ"};
        if (_side isEqualTo sideUnknown) then {
            _status = "UNSUPPORTED";
            _detail = format ["Invalid or unsupported commander side '%1'.", _sideName];
        } else {
            private _commanderUnits = (synchronizedObjects _logic) select {_x isKindOf "CAManBase"};
            private _commanderUnit = if (count _commanderUnits > 0) then {_commanderUnits select 0} else {objNull};
            private _commanderGroup = if (isNull _commanderUnit) then {grpNull} else {group _commanderUnit};
            private _syncGroups = [_logic] call _getSyncedGroups;
            // NR6 SubSynchro is based on objects synchronized to the commander
            // unit, not merely objects synchronized to the editor module.
            if (!isNull _commanderUnit) then {
                {
                    if (_x isKindOf "CAManBase") then {
                        private _syncedGroup = group _x;
                        if (!isNull _syncedGroup && {_syncedGroup isNotEqualTo _commanderGroup}) then {
                            _syncGroups pushBackUnique _syncedGroup;
                        };
                    };
                } forEach (synchronizedObjects _commanderUnit);
            };
            if (!isNull _commanderGroup) then {_syncGroups = _syncGroups select {_x isNotEqualTo _commanderGroup}};
            private _name = _logic getVariable ["HQname", _slot];
            private _record = createHashMapFromArray [
                ["slot", _slot], ["side", _side], ["sideKey", str _side],
                ["name", _name], ["logic", _logic], ["commanderUnit", _commanderUnit],
                ["commanderGroup", _commanderGroup], ["syncGroups", _syncGroups],
                ["includeGroups", []], ["excludeGroups", []],
                ["settings", createHashMap], ["registeredAt", diag_tickTime]
            ];
            _commanders set [_slot, _record];
            _logic setVariable ["rav_compat_slot", _slot];

            private _sideKey = str _side;
            private _scope = _scopes getOrDefault [_sideKey, createHashMapFromArray [
                ["active", true], ["mode", "INCLUDE"], ["includeGroups", []], ["excludeGroups", []], ["commanderSlots", []]
            ]];
            private _slots = _scope getOrDefault ["commanderSlots", []];
            _slots pushBackUnique _slot;
            _scope set ["active", true];
            _scope set ["commanderSlots", _slots];
            _scopes set [_sideKey, _scope];
            private _groups = missionNamespace getVariable ["rav_compat_commander_groups", []];
            if (!isNull _commanderGroup) then {_groups pushBackUnique _commanderGroup};
            missionNamespace setVariable ["rav_compat_commander_groups", _groups];
            _status = "SUPPORTED";
            _detail = format ["Commander slot %1 registered for %2 (%3).", _slot, _side, _name];
        };
    };

    case "NR6_HAL_Leader_Settings_Module": {
        private _fallback = if (count (keys _commanders) isEqualTo 1) then {(keys _commanders) select 0} else {""};
        private _slot = [_logic, _fallback] call _getSlot;
        private _commander = _commanders getOrDefault [_slot, createHashMap];
        if (count _commander isEqualTo 0) then {
            _status = "UNSUPPORTED";
            _detail = "Commander settings could not be associated with a registered NR6 commander module. Synchronize this settings module to its commander.";
        } else {
            private _resetTime = (_logic getVariable ["RydHQ_ResetTime", 150]) max 5 min 600;
            private _onDemand = _logic getVariable ["RydHQ_ResetOnDemand", false];
            private _subAll = _logic getVariable ["RydHQ_SubAll", false];
            private _subSynchro = _logic getVariable ["RydHQ_SubSynchro", false];
            private _sideKey = _commander get "sideKey";
            private _scope = _scopes getOrDefault [_sideKey, createHashMap];
            private _include = _scope getOrDefault ["includeGroups", []];
            if (_subSynchro) then {{_include pushBackUnique _x} forEach (_commander getOrDefault ["syncGroups", []])};
            _scope set ["includeGroups", _include];
            _scopes set [_sideKey, _scope];
            private _settings = _commander getOrDefault ["settings", createHashMap];
            _settings set ["resetTime", _resetTime];
            _settings set ["resetOnDemand", _onDemand];
            _settings set ["subAll", _subAll];
            _settings set ["subSynchro", _subSynchro];
            _settings set ["externalReports", _logic getVariable ["RydHQ_ExInfo", true]];
            _settings set ["debug", _logic getVariable ["RydHQ_Debug", false]];
            _commander set ["settings", _settings];
            _commanders set [_slot, _commander];

            // Group scope is currently side-wide. If several commander slots
            // share a side, ALL applies when any configured slot requests it.
            private _sideUsesAll = false;
            {
                private _registeredCommander = _commanders get _x;
                if ((_registeredCommander getOrDefault ["sideKey", ""]) isEqualTo _sideKey) then {
                    private _registeredSettings = _registeredCommander getOrDefault ["settings", createHashMap];
                    if (_registeredSettings getOrDefault ["subAll", false]) then {_sideUsesAll = true};
                };
            } forEach (keys _commanders);
            private _updatedScope = _scopes getOrDefault [_sideKey, createHashMap];
            _updatedScope set ["mode", if (_sideUsesAll) then {"ALL"} else {"INCLUDE"}];
            _scopes set [_sideKey, _updatedScope];

            // RAV 3.1 has one strategic scheduler. Merge timing controls
            // deterministically until independent commander loops are implemented.
            private _mergedInterval = 600;
            private _mergedOnDemand = false;
            private _mergedDebug = false;
            {
                private _registeredCommander = _commanders get _x;
                private _registeredSettings = _registeredCommander getOrDefault ["settings", createHashMap];
                if (count _registeredSettings > 0) then {
                    _mergedInterval = _mergedInterval min (_registeredSettings getOrDefault ["resetTime", 150]);
                    _mergedOnDemand = _mergedOnDemand || (_registeredSettings getOrDefault ["resetOnDemand", false]);
                    _mergedDebug = _mergedDebug || (_registeredSettings getOrDefault ["debug", false]);
                };
            } forEach (keys _commanders);
            missionNamespace setVariable ["rav_commander_interval", _mergedInterval];
            missionNamespace setVariable ["rav_compat_reset_on_demand", _mergedOnDemand];
            missionNamespace setVariable ["rav_core_debug", _mergedDebug];
            missionNamespace setVariable ["RydHQ_ResetTime", _mergedInterval];
            missionNamespace setVariable ["RydHQ_ResetOnDemand", _mergedOnDemand];
            missionNamespace setVariable ["RydHQ_SubAll", _subAll];
            missionNamespace setVariable ["RydHQ_SubSynchro", _subSynchro];
            missionNamespace setVariable ["RydHQ_Debug", _mergedDebug];
            _status = "PARTIAL";
            _detail = format ["Mapped for %1: requested cycle %2s, on-demand %3, control-all %4, synchronized-groups %5, external-reports %6. With multiple commander slots, RAV uses the minimum configured cycle and on-demand if any slot requests it; other commander tuning fields are not implemented.", _slot, _resetTime, _onDemand, _subAll, _subSynchro, _settings get "externalReports"];
        };
    };

    case "NR6_HAL_Leader_Include_Module": {
        private _groups = [_logic] call _getSyncedGroups;
        private _linkedSlots = (synchronizedObjects _logic) select {typeOf _x isEqualTo "NR6_HAL_Leader_Module"};
        private _slot = if (count _linkedSlots > 0) then {(_linkedSlots select 0) getVariable ["rav_compat_slot", ""]} else {""};
        private _commander = _commanders getOrDefault [_slot, createHashMap];
        private _sideKey = if (count _commander > 0) then {_commander get "sideKey"} else {""};
        if (_sideKey isEqualTo "" && {count (keys _commanders) isEqualTo 1}) then {
            _slot = (keys _commanders) select 0;
            _commander = _commanders get _slot;
            _sideKey = _commander get "sideKey";
        };
        if (_sideKey isEqualTo "") then {
            _status = "UNSUPPORTED";
            _detail = "No commander could be resolved for this Include Squads module.";
        } else {
            private _scope = _scopes getOrDefault [_sideKey, createHashMap];
            private _include = _scope getOrDefault ["includeGroups", []];
            {_include pushBackUnique _x} forEach _groups;
            _scope set ["active", true];
            _scope set ["mode", if ((_scope getOrDefault ["mode", "INCLUDE"]) isEqualTo "ALL") then {"ALL"} else {"INCLUDE"}];
            _scope set ["includeGroups", _include];
            _scopes set [_sideKey, _scope];
            _status = "SUPPORTED";
            _detail = format ["Added %1 synchronized groups to commander %2 scope.", count _groups, _slot];
        };
    };

    case "NR6_HAL_Leader_Exclude_Module": {
        private _groups = [_logic] call _getSyncedGroups;
        private _linkedSlots = (synchronizedObjects _logic) select {typeOf _x isEqualTo "NR6_HAL_Leader_Module"};
        private _slot = if (count _linkedSlots > 0) then {(_linkedSlots select 0) getVariable ["rav_compat_slot", ""]} else {""};
        private _commander = _commanders getOrDefault [_slot, createHashMap];
        private _sideKey = if (count _commander > 0) then {_commander get "sideKey"} else {""};
        if (_sideKey isEqualTo "" && {count (keys _commanders) isEqualTo 1}) then {
            _slot = (keys _commanders) select 0;
            _commander = _commanders get _slot;
            _sideKey = _commander get "sideKey";
        };
        if (_sideKey isEqualTo "") then {
            _status = "UNSUPPORTED";
            _detail = "No commander could be resolved for this Exclude Squads module.";
        } else {
            private _scope = _scopes getOrDefault [_sideKey, createHashMap];
            private _exclude = _scope getOrDefault ["excludeGroups", []];
            {_exclude pushBackUnique _x} forEach _groups;
            _scope set ["active", true];
            _scope set ["excludeGroups", _exclude];
            _scopes set [_sideKey, _scope];
            _status = "SUPPORTED";
            _detail = format ["Excluded %1 synchronized groups from commander %2 scope.", count _groups, _slot];
        };
    };

    case "NR6_HAL_Leader_SimpleObjective_Module": {
        private _slotArg = _logic getVariable ["RydHQ_TakenLeader", ""];
        private _slot = [_logic, _slotArg] call _getSlot;
        if (_slot isEqualTo "" && {count (keys _commanders) isEqualTo 1}) then {_slot = (keys _commanders) select 0};
        private _commander = _commanders getOrDefault [_slot, createHashMap];
        if (count _commander isEqualTo 0) then {
            _status = "UNSUPPORTED";
            _detail = "Objective has no resolvable owning commander. Set Taken By Commander or synchronize it to a commander module.";
        } else {
            private _objectiveName = _logic getVariable ["_ObjName", ""];
            private _idSeed = netId _logic;
            if (_idSeed isEqualTo "") then {_idSeed = str _logic};
            private _objectiveId = format ["NR6_%1_%2", _slot, _idSeed];
            private _value = (_logic getVariable ["objvalue", 5]) max 1 min 10;
            private _patrol = _logic getVariable ["PatrolPoint", false];
            private _priority = if (_patrol) then {1} else {round (_value * 10)};
            private _ok = [
                _objectiveId, _commander get "side", getPosATL _logic,
                _priority, 2, 10000, 100, 150
            ] call rav_fnc_registerObjective;
            if (_ok) then {
                private _objectives = missionNamespace getVariable ["rav_objectives", []];
                private _index = _objectives findIf {(_x getOrDefault ["id", ""]) isEqualTo _objectiveId};
                if (_index >= 0) then {
                    private _objective = _objectives select _index;
                    _objective set ["compatSource", "NR6_HAL_Leader_SimpleObjective_Module"];
                    _objective set ["compatName", _objectiveName];
                    _objective set ["patrolPoint", _patrol];
                    _objectives set [_index, _objective];
                    missionNamespace setVariable ["rav_objectives", _objectives];
                };
                _status = if (_patrol) then {"PARTIAL"} else {"SUPPORTED"};
                _detail = if (_patrol) then {
                    format ["Objective %1 registered as a low-priority point; NR6 patrol-point semantics are not reproduced.", _objectiveId]
                } else {
                    format ["Objective %1 registered for %2 at %3.", _objectiveId, _slot, getPosATL _logic]
                };
            } else {
                _status = "UNSUPPORTED";
                _detail = "RAV rejected the converted objective definition.";
            };
        };
    };

    case "NR6_HAL_Leader_Objective_Module": {
        private _slot = [_logic, ""] call _getSlot;
        if (_slot isEqualTo "" && {count (keys _commanders) isEqualTo 1}) then {_slot = (keys _commanders) select 0};
        private _commander = _commanders getOrDefault [_slot, createHashMap];
        private _legacyType = _logic getVariable ["ObjType", "Obj1"];
        if (count _commander isEqualTo 0 || {!(_legacyType in ["Obj1", "Obj2", "Obj3", "Obj4"])}) then {
            _status = "UNSUPPORTED";
            _detail = "Legacy objective could not be associated with a commander or has an invalid Obj1-Obj4 selection.";
        } else {
            private _idSeed = netId _logic;
            if (_idSeed isEqualTo "") then {_idSeed = str _logic};
            private _objectiveId = format ["NR6LEG_%1_%2_%3", _slot, _legacyType, _idSeed];
            private _ok = [_objectiveId, _commander get "side", getPosATL _logic, 50, 2, 10000, 100, 150] call rav_fnc_registerObjective;
            _status = if (_ok) then {"PARTIAL"} else {"UNSUPPORTED"};
            _detail = if (_ok) then {
                format ["%1 imported as a normal RAV objective. Legacy capture state, Obj1-Obj4 progression rules, and ownership semantics are not replicated.", _legacyType]
            } else {"RAV rejected the converted legacy objective."};
        };
    };

    default {
        private _propertyMap = createHashMapFromArray [
            ["NR6_HAL_Squad_AOnly_Module", "attackOnly"],
            ["NR6_HAL_Squad_CargoOnly_Module", "transportOnly"],
            ["NR6_HAL_Squad_ROnly_Module", "reconOnly"],
            ["NR6_HAL_Squad_FirstToFight_Module", "firstToFight"],
            ["NR6_HAL_Squad_Garrison_Module", "garrison"],
            ["NR6_HAL_Squad_NoAttack_Module", "noAttack"],
            ["NR6_HAL_Squad_NoCargo_Module", "noCargo"],
            ["NR6_HAL_Squad_NoDef_Module", "noDefend"],
            ["NR6_HAL_Squad_NoReports_Module", "noReports"],
            ["NR6_HAL_Squad_Unable_Module", "disableTasking"],
            ["NR6_HAL_Squad_NoRecon_Module", "noRecon"],
            ["NR6_HAL_Squad_NoFlank_Module", "noFlank"],
            ["NR6_HAL_Squad_AlwaysUnKnownU_Module", "alwaysUnknownEnemy"]
        ];
        private _flag = _propertyMap getOrDefault [_class, ""];
        if !(_flag isEqualTo "") then {
            private _groups = [_logic] call _getSyncedGroups;
            {
                private _flags = _x getVariable ["rav_compat_flags", createHashMap];
                _flags set [_flag, true];
                _x setVariable ["rav_compat_flags", _flags];
            } forEach _groups;
            _status = if (_flag in ["transportOnly", "reconOnly", "noCargo", "noRecon", "noFlank", "alwaysUnknownEnemy"]) then {"PARTIAL"} else {"SUPPORTED"};
            _detail = format ["Applied squad flag '%1' to %2 synchronized groups.", _flag, count _groups];
            if (_flag isEqualTo "alwaysUnknownEnemy") then {_detail = "Flag recorded for diagnostics; RAV's AI-sensor intelligence is not forced to forget observed contacts."};
        };
    };
};

missionNamespace setVariable ["rav_compat_commanders", _commanders];
missionNamespace setVariable ["rav_compat_scopes", _scopes];
_reports set [_reportId, createHashMapFromArray [
    ["class", _class], ["status", _status], ["detail", _detail], ["logic", _logic], ["processedAt", diag_tickTime]
]];
missionNamespace setVariable ["rav_compat_module_report", _reports];
["NR6 module %1: %2 - %3", [_class, _status, _detail]] call rav_fnc_log;
_status in ["SUPPORTED", "PARTIAL"]
