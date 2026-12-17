/* Split initial registries into one side's state image. Intelligence is strictly observer-side scoped. */
params [["_state", createHashMap, [createHashMap]], ["_side", sideUnknown, [west]]];
if !(_state isEqualType createHashMap) exitWith {createHashMap};

private _objectives = _state getOrDefault ["rav_objectives", []];
if (_objectives isEqualType []) then {
    _state set ["rav_objectives", _objectives select {
        (_x getOrDefault ["side", sideUnknown]) isEqualTo _side
    }];
};

// Unscoped legacy reports are not copied into every side's picture. A mission
// must explicitly identify the observing side when independent commanders run.
private _contacts = _state getOrDefault ["rav_intel_contacts", []];
if (_contacts isEqualType []) then {
    _state set ["rav_intel_contacts", _contacts select {
        (_x getOrDefault ["observerSide", sideUnknown]) isEqualTo _side
    }];
};

{
    private _variableName = _x;
    private _source = _state getOrDefault [_variableName, createHashMap];
    if (_source isEqualType createHashMap) then {
        private _filtered = createHashMap;
        {
            private _record = _source get _x;
            if (_record isEqualType createHashMap && {(_record getOrDefault ["side", sideUnknown]) isEqualTo _side}) then {
                _filtered set [_x, _record];
            };
        } forEach (keys _source);
        _state set [_variableName, _filtered];
    };
} forEach [
    "rav_combat_assets", "rav_reinforcement_reserves", "rav_transport_assets",
    "rav_supply_points", "rav_vehicle_recovery_assets", "rav_commander_assignments",
    "rav_combat_support_requests", "rav_reinforcement_requests", "rav_transport_requests",
    "rav_supply_requests", "rav_supply_deliveries"
];

if (isNil {_state get "rav_objectives"}) then {_state set ["rav_objectives", []];};
if (isNil {_state get "rav_intel_contacts"}) then {_state set ["rav_intel_contacts", []];};
if (isNil {_state get "rav_commander_assignments"}) then {_state set ["rav_commander_assignments", createHashMap];};
if (isNil {_state get "rav_combat_assets"}) then {_state set ["rav_combat_assets", createHashMap];};
if (isNil {_state get "rav_reinforcement_reserves"}) then {_state set ["rav_reinforcement_reserves", createHashMap];};
if (isNil {_state get "rav_transport_assets"}) then {_state set ["rav_transport_assets", createHashMap];};
if (isNil {_state get "rav_supply_points"}) then {_state set ["rav_supply_points", createHashMap];};
if (isNil {_state get "rav_vehicle_recovery_assets"}) then {_state set ["rav_vehicle_recovery_assets", createHashMap];};
{ if (isNil {_state get _x}) then {_state set [_x, createHashMap];}; } forEach [
    "rav_combat_support_requests", "rav_reinforcement_requests", "rav_transport_requests",
    "rav_supply_requests", "rav_supply_deliveries"
];
_state
