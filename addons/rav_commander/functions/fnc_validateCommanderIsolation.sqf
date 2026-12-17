/* Read-only validation of side-owned commanders and their state containers. */
if (!isServer) exitWith {createHashMapFromArray [["ok", false], ["failures", ["SERVER_ONLY"]]]};
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _expected = [str west, str east, str resistance];
private _failures = [];
private _report = createHashMap;

if !(missionNamespace getVariable ["rav_commander_instances_initialized", false]) then {
    _failures pushBack "Commander instances have not initialized";
};
{
    private _instanceId = _x;
    private _instance = _instances getOrDefault [_instanceId, createHashMap];
    private _side = switch (_instanceId) do {
        case "WEST": {west};
        case "EAST": {east};
        case "RESISTANCE": {resistance};
        default {sideUnknown};
    };
    if (count _instance isEqualTo 0 || {_side isEqualTo sideUnknown}) then {
        _failures pushBack format ["Missing or invalid instance %1", _instanceId];
    } else {
        private _state = _instance getOrDefault ["state", createHashMap];
        private _settings = _instance getOrDefault ["settings", createHashMap];
        private _core = _state getOrDefault ["rav_core_state", createHashMap];
        if !((_core getOrDefault ["commanderSide", sideUnknown]) isEqualTo _side) then {
            _failures pushBack format ["%1 core state has wrong commanderSide", _instanceId];
        };
        if (count _settings isEqualTo 0) then {
            _failures pushBack format ["%1 has no independent settings map", _instanceId];
        } else {
            private _interval = _settings getOrDefault ["cycleInterval", -1];
            if !(_interval isEqualType 0 && {_interval >= 5} && {_interval <= 300}) then {
                _failures pushBack format ["%1 cycle interval is invalid", _instanceId];
            };
        };

        private _objectives = _state getOrDefault ["rav_objectives", []];
        if ((_objectives findIf {(_x getOrDefault ["side", sideUnknown]) isNotEqualTo _side}) >= 0) then {
            _failures pushBack format ["%1 contains a foreign objective", _instanceId];
        };
        private _contacts = _state getOrDefault ["rav_intel_contacts", []];
        if ((_contacts findIf {(_x getOrDefault ["observerSide", sideUnknown]) isNotEqualTo _side}) >= 0) then {
            _failures pushBack format ["%1 contains an unscoped or foreign intelligence contact", _instanceId];
        };

        private _registryCounts = createHashMap;
        {
            private _registryName = _x;
            private _registry = _state getOrDefault [_registryName, createHashMap];
            if (_registry isEqualType createHashMap) then {
                _registryCounts set [_registryName, count _registry];
                private _registryKeys = keys _registry;
                if ((_registryKeys findIf {
                    private _record = _registry get _x;
                    !(_record isEqualType createHashMap) || {(_record getOrDefault ["side", sideUnknown]) isNotEqualTo _side}
                }) >= 0) then {
                    _failures pushBack format ["%1 has a foreign record in %2", _instanceId, _registryName];
                };
            };
        } forEach [
            "rav_combat_assets", "rav_reinforcement_reserves", "rav_transport_assets",
            "rav_supply_points", "rav_vehicle_recovery_assets", "rav_commander_assignments",
            "rav_combat_support_requests", "rav_reinforcement_requests", "rav_transport_requests",
            "rav_supply_requests", "rav_supply_deliveries"
        ];

        private _snapshot = [_side, {
            params ["_side"];
            [_side] call rav_fnc_collectSnapshot
        }, [_side]] call rav_fnc_withCommanderInstance;
        private _snapshotGroups = [];
        if !(_snapshot isEqualType createHashMap) then {
            _failures pushBack format ["%1 snapshot context could not be entered", _instanceId];
        } else {
            _snapshotGroups = _snapshot getOrDefault ["groups", []];
            if ((_snapshotGroups findIf {(_x getOrDefault ["side", sideUnknown]) isNotEqualTo _side}) >= 0) then {
                _failures pushBack format ["%1 snapshot contains a foreign group", _instanceId];
            };
        };

        _report set [_instanceId, createHashMapFromArray [
            ["enabled", _instance getOrDefault ["enabled", false]],
            ["status", _instance getOrDefault ["status", "UNKNOWN"]],
            ["cycleInterval", _settings getOrDefault ["cycleInterval", -1]],
            ["cycles", _instance getOrDefault ["cycles", 0]],
            ["objectives", count _objectives], ["contacts", count _contacts],
            ["groups", count _snapshotGroups], ["registries", _registryCounts]
        ]];
    };
} forEach _expected;

if ((keys _instances) findIf {!(_x in _expected)} >= 0) then {
    _failures pushBack "Unexpected commander instance ID found";
};

createHashMapFromArray [
    ["ok", count _failures isEqualTo 0],
    ["failures", _failures],
    ["instances", _report],
    ["checkedAt", diag_tickTime]
]
