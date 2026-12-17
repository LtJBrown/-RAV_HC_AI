/*
    Applies one native RAV Eden module on the authoritative server.
    All registrations call existing rav_fnc_* APIs; no NR6 names or globals
    are read or written here.
*/
if (!isServer) exitWith {false};
params [["_logic", objNull, [objNull]]];
if (isNull _logic) exitWith {false};
if (_logic getVariable ["rav_editor_applied", false]) exitWith {true};
_logic setVariable ["rav_editor_applied", true];

private _config = configFile >> "CfgVehicles" >> typeOf _logic;
private _moduleType = getText (_config >> "RAV_moduleType");
if (_moduleType isEqualTo "") exitWith {false};

private _sideFromText = {
    params [["_value", "west", [""]]];
    switch (toLower _value) do {
        case "west": {west};
        case "east": {east};
        case "resistance": {resistance};
        case "guerrilla": {resistance};
        case "civilian": {civilian};
        default {sideUnknown};
    }
};

private _resultCount = 0;

switch (_moduleType) do {
    case "CORE": {
        private _enabled = _logic getVariable ["RAV_Enabled", true];
        private _startupDelay = (_logic getVariable ["RAV_StartupDelay", 0]) max 0;
        missionNamespace setVariable ["rav_core_enabled", _enabled];
        missionNamespace setVariable ["rav_startup_delay", _startupDelay min 3600];
        _resultCount = 1;
        ["Eden Core module applied: enabled=%1, startup delay=%2s.", [_enabled, _startupDelay]] call rav_fnc_log;
    };

    case "COMMANDER_SETTINGS": {
        private _side = [_logic getVariable ["RAV_Side", "west"]] call _sideFromText;
        if (_side isEqualTo sideUnknown) exitWith {
            ["Eden Commander Settings rejected: invalid side."] call rav_fnc_log;
        };
        private _sideId = str _side;
        private _controllers = missionNamespace getVariable ["rav_commander_configs", createHashMap];
        private _controller = _controllers getOrDefault [_sideId, createHashMap];
        private _settings = _controller getOrDefault ["settings", createHashMap];
        _settings set ["cycleInterval", ((_logic getVariable ["RAV_CycleInterval", 15]) max 5) min 300];
        _settings set ["startupDelay", ((_logic getVariable ["RAV_StartupDelay", 0]) max 0) min 3600];
        _settings set ["debug", _logic getVariable ["RAV_Debug", false]];
        _controller set ["side", _side];
        _controller set ["settings", _settings];
        if (isNil {_controller get "enabled"}) then {_controller set ["enabled", true];};
        if (isNil {_controller get "callsign"}) then {_controller set ["callsign", format ["RAV %1", str _side]];};
        _controllers set [_sideId, _controller];
        missionNamespace setVariable ["rav_commander_configs", _controllers];

        // Triggered settings modules may update an already-created instance.
        private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
        private _instance = _instances getOrDefault [_sideId, createHashMap];
        if (count _instance > 0) then {
            _instance set ["settings", createHashMapFromArray [
                ["cycleInterval", _settings get "cycleInterval"],
                ["startupDelay", _settings get "startupDelay"],
                ["debug", _settings get "debug"]
            ]];
            _instance set ["nextCycleAt", diag_tickTime + (_settings get "startupDelay")];
            _instances set [_sideId, _instance];
            missionNamespace setVariable ["rav_commander_instances", _instances];
        };
        _resultCount = 1;
        ["Eden commander settings applied for %1: interval=%2s, startup=%3s, debug=%4.", [_side, _settings get "cycleInterval", _settings get "startupDelay", _settings get "debug"]] call rav_fnc_log;
    };

    case "COMMANDER": {
        private _side = [_logic getVariable ["RAV_Side", "west"]] call _sideFromText;
        if (_side isEqualTo sideUnknown) exitWith {
            ["Eden Commander module rejected: invalid side."] call rav_fnc_log;
        };
        private _enabled = _logic getVariable ["RAV_Enabled", true];
        private _callsign = _logic getVariable ["RAV_Callsign", format ["RAV %1", str _side]];
        private _controllers = missionNamespace getVariable ["rav_commander_configs", createHashMap];
        private _sideId = str _side;
        private _controller = _controllers getOrDefault [_sideId, createHashMap];
        _controller set ["side", _side];
        _controller set ["callsign", _callsign];
        _controller set ["enabled", _enabled];
        if (isNil {_controller get "settings"}) then {
            _controller set ["settings", createHashMapFromArray [
                ["cycleInterval", 15], ["startupDelay", 0], ["debug", false]
            ]];
        };
        _controller set ["module", _logic];
        _controller set ["configuredAt", diag_tickTime];
        _controllers set [_sideId, _controller];
        missionNamespace setVariable ["rav_commander_configs", _controllers];

        private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
        private _instance = _instances getOrDefault [_sideId, createHashMap];
        if (count _instance > 0) then {
            _instance set ["enabled", _enabled];
            _instance set ["callsign", _callsign];
            _instance set ["status", if (_enabled) then {"READY"} else {"DISABLED"}];
            _instances set [_sideId, _instance];
            missionNamespace setVariable ["rav_commander_instances", _instances];
        };
        _resultCount = 1;
        ["Independent side commander registered: %1 (%2), enabled=%3.", [_callsign, _side, _enabled]] call rav_fnc_log;
    };

    case "OBJECTIVE": {
        private _side = [_logic getVariable ["RAV_Side", "west"]] call _sideFromText;
        private _position = getPosATL _logic;
        private _id = _logic getVariable ["RAV_ObjectiveId", ""];
        if (_id isEqualTo "") then {
            // netId may be "0:0" for local Eden logic; use a mission-unique
            // sequence instead of relying on network identity for editor objects.
            private _sequence = (missionNamespace getVariable ["rav_editor_objective_sequence", 0]) + 1;
            missionNamespace setVariable ["rav_editor_objective_sequence", _sequence];
            _id = format ["RAV_OBJ_%1_%2", floor (diag_tickTime * 1000), _sequence];
        };
        if (_side isNotEqualTo sideUnknown && {count _position >= 2}) then {
            private _ok = [
                _id,
                _side,
                _position,
                _logic getVariable ["RAV_Priority", 50],
                _logic getVariable ["RAV_MaxGroups", 2],
                _logic getVariable ["RAV_MaxDistance", 10000],
                _logic getVariable ["RAV_CompletionRadius", 100],
                _logic getVariable ["RAV_DefenseRadius", 150]
            ] call rav_fnc_registerObjective;
            if (_ok) then {_resultCount = 1;};
        };
        ["Eden Objective module %1: %2.", [_id, if (_resultCount > 0) then {"registered"} else {"rejected"}]] call rav_fnc_log;
    };

    case "GROUP_CONTROL": {
        private _exclude = (toUpper (_logic getVariable ["RAV_TaskMode", "AUTO"])) isEqualTo "EXCLUDE";
        private _groups = [];
        {
            if (_x isKindOf "CAManBase") then {
                private _group = group _x;
                if (!isNull _group) then {_groups pushBackUnique _group;};
            };
        } forEach (synchronizedObjects _logic);
        {
            _x setVariable ["rav_commander_tasking_disabled", _exclude, true];
            if (_exclude) then {
                if (missionNamespace getVariable ["rav_commander_instances_initialized", false]) then {
                    [side _x, { params ["_group"]; [_group] call rav_fnc_releaseAssignment; }, [_x]] call rav_fnc_withCommanderInstance;
                } else {
                    [_x] call rav_fnc_releaseAssignment;
                };
            };
            _resultCount = _resultCount + 1;
        } forEach _groups;
        ["Eden Group Control module applied to %1 groups; excluded=%2.", [_resultCount, _exclude]] call rav_fnc_log;
    };

    case "COMBAT_ASSET": {
        private _groups = [];
        {
            if (_x isKindOf "CAManBase") then {
                private _group = group _x;
                if (!isNull _group) then {_groups pushBackUnique _group;};
            };
        } forEach (synchronizedObjects _logic);
        private _baseId = _logic getVariable ["RAV_AssetId", ""];
        private _role = _logic getVariable ["RAV_Role", "GENERAL"];
        private _priority = _logic getVariable ["RAV_Priority", 50];
        private _range = _logic getVariable ["RAV_EngagementRange", 1800];
        private _ammoReserve = _logic getVariable ["RAV_AmmoReserve", -1];
        {
            private _group = _x;
            private _id = _baseId;
            if (_id isEqualTo "") then {
                private _groupKey = [_group] call rav_fnc_getGroupKey;
                if (_groupKey isEqualTo "") then {_groupKey = str _forEachIndex;};
                _id = format ["RAV_ASSET_%1", _groupKey];
            } else {
                if (count _groups > 1) then {_id = format ["%1_%2", _baseId, _forEachIndex + 1];};
            };
            if ([_id, _group, _role, _priority, _range, _ammoReserve] call rav_fnc_registerCombatAsset) then {
                _resultCount = _resultCount + 1;
            };
        } forEach _groups;
        ["Eden Combat Asset module registered %1 of %2 synchronized groups.", [_resultCount, count _groups]] call rav_fnc_log;
    };

    case "RESERVE": {
        private _groups = [];
        {
            if (_x isKindOf "CAManBase") then {
                private _group = group _x;
                if (!isNull _group) then {_groups pushBackUnique _group;};
            };
        } forEach (synchronizedObjects _logic);
        private _baseId = _logic getVariable ["RAV_ReserveId", ""];
        private _sideText = _logic getVariable ["RAV_Side", "AUTO"];
        private _role = _logic getVariable ["RAV_Role", "GENERAL"];
        private _priority = _logic getVariable ["RAV_Priority", 50];
        {
            private _group = _x;
            private _side = if ((toUpper _sideText) isEqualTo "AUTO") then {side _group} else {[_sideText] call _sideFromText};
            private _id = _baseId;
            if (_id isEqualTo "") then {
                private _groupKey = [_group] call rav_fnc_getGroupKey;
                if (_groupKey isEqualTo "") then {_groupKey = str _forEachIndex;};
                _id = format ["RAV_RESERVE_%1", _groupKey];
            } else {
                if (count _groups > 1) then {_id = format ["%1_%2", _baseId, _forEachIndex + 1];};
            };
            if ([_id, _group, _side, _role, _priority] call rav_fnc_registerReserve) then {
                _resultCount = _resultCount + 1;
            };
        } forEach _groups;
        ["Eden Reserve module registered %1 of %2 synchronized groups.", [_resultCount, count _groups]] call rav_fnc_log;
    };

    case "TRANSPORT": {
        private _vehicles = [];
        {
            private _vehicle = _x;
            if (_x isKindOf "CAManBase") then {_vehicle = vehicle _x;};
            if (!isNull _vehicle && {!(_vehicle isKindOf "Man")} && {_vehicle isKindOf "AllVehicles"}) then {
                _vehicles pushBackUnique _vehicle;
            };
        } forEach (synchronizedObjects _logic);
        private _role = _logic getVariable ["RAV_Role", "GENERAL"];
        private _capacity = _logic getVariable ["RAV_Capacity", -1];
        private _priority = _logic getVariable ["RAV_Priority", 50];
        {
            if ([_x, _role, _capacity, _priority] call rav_fnc_registerTransport) then {
                _resultCount = _resultCount + 1;
            };
        } forEach _vehicles;
        ["Eden Transport module registered %1 of %2 synchronized vehicles.", [_resultCount, count _vehicles]] call rav_fnc_log;
    };

    case "SUPPLY_POINT": {
        private _side = [_logic getVariable ["RAV_Side", "west"]] call _sideFromText;
        private _id = _logic getVariable ["RAV_SupplyId", ""];
        if (_id isEqualTo "") then {
            // Supply-point logic objects are local mission objects and may not
            // have a network ID; use a global mission sequence so runtime modules
            // remain unique even after side ledgers have been separated.
            private _sequence = (missionNamespace getVariable ["rav_editor_supply_sequence", 0]) + 1;
            missionNamespace setVariable ["rav_editor_supply_sequence", _sequence];
            _id = format ["RAV_SUPPLY_%1_%2", floor (diag_tickTime * 1000), _sequence];
        };
        private _stock = createHashMapFromArray [
            ["AMMO", (_logic getVariable ["RAV_AmmoStock", 0]) max 0],
            ["FUEL", (_logic getVariable ["RAV_FuelStock", 0]) max 0],
            ["REPAIR", (_logic getVariable ["RAV_RepairStock", 0]) max 0],
            ["MEDICAL", (_logic getVariable ["RAV_MedicalStock", 0]) max 0]
        ];
        if (_side isNotEqualTo sideUnknown && {
            [_id, _side, getPosATL _logic, _stock] call rav_fnc_registerSupplyPoint
        }) then {
            _resultCount = 1;
        };
        ["Eden Supply Point module %1: %2.", [_id, if (_resultCount > 0) then {"registered"} else {"rejected"}]] call rav_fnc_log;
    };

    case "DOCTRINE": {
        private _side = [_logic getVariable ["RAV_Side", "west"]] call _sideFromText;
        private _doctrine = _logic getVariable ["RAV_Doctrine", "AUTO"];
        private _reservePercent = _logic getVariable ["RAV_ReservePercent", 25];
        private _minimumReserves = _logic getVariable ["RAV_MinimumReserves", 0];
        if ([_side, _doctrine, _reservePercent, _minimumReserves] call rav_fnc_setCommanderDoctrine) then {
            _resultCount = 1;
        };
        ["Eden Strategic Doctrine applied: side=%1 doctrine=%2 reserveRetention=%3%%.", [_side, _doctrine, _reservePercent]] call rav_fnc_log;
    };

    case "SECTOR": {
        private _id = _logic getVariable ["RAV_SectorId", ""];
        if (_id isEqualTo "") then {
            private _sequence = (missionNamespace getVariable ["rav_editor_sector_sequence", 0]) + 1;
            missionNamespace setVariable ["rav_editor_sector_sequence", _sequence];
            _id = format ["RAV_SECTOR_%1_%2", floor (diag_tickTime * 1000), _sequence];
        };
        private _ownerText = toLower (_logic getVariable ["RAV_InitialOwner", "neutral"]);
        private _owner = switch (_ownerText) do {
            case "west": {west};
            case "east": {east};
            case "resistance": {resistance};
            default {sideUnknown};
        };
        if ([_id, getPosATL _logic, _logic getVariable ["RAV_Radius", 800], _logic getVariable ["RAV_Priority", 50], _logic getVariable ["RAV_CaptureDuration", 120], _owner] call rav_fnc_registerSector) then {
            _resultCount = 1;
        };
        ["Eden Sector module %1: %2.", [_id, if (_resultCount > 0) then {"registered"} else {"rejected"}]] call rav_fnc_log;
    };

    default {
        ["Unknown native Eden module type '%1'.", [_moduleType]] call rav_fnc_log;
    };
};

_logic setVariable ["rav_editor_result_count", _resultCount];
_logic setVariable ["rav_editor_status", if (_resultCount > 0) then {"APPLIED"} else {"NO_REGISTRATION"}];
_resultCount > 0
