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
            private _recordSide = if (_record isEqualType createHashMap) then {
                _record getOrDefault ["side", sideUnknown]
            } else {sideUnknown};
            if (
                _record isEqualType createHashMap &&
                {
                    _recordSide isEqualTo _side ||
                    {_variableName isEqualTo "rav_artillery_no_fire_zones" && {_recordSide isEqualTo sideUnknown}}
                }
            ) then {
                _filtered set [_x, _record];
            };
        } forEach (keys _source);
        _state set [_variableName, _filtered];
    };
} forEach [
    "rav_combat_assets", "rav_reinforcement_reserves", "rav_transport_assets",
    "rav_supply_points", "rav_vehicle_recovery_assets", "rav_commander_assignments",
    "rav_combat_support_requests", "rav_reinforcement_requests", "rav_transport_requests",
    "rav_supply_requests", "rav_supply_deliveries",
    "rav_artillery_batteries", "rav_fire_missions", "rav_artillery_no_fire_zones",
    "rav_air_assets", "rav_air_missions", "rav_landing_zones",
    "rav_campaign_assets"
];

{
    if (isNil {_state get _x}) then {_state set [_x, createHashMap];};
} forEach [
    "rav_commander_assignments", "rav_combat_assets", "rav_reinforcement_reserves",
    "rav_transport_assets", "rav_supply_points", "rav_vehicle_recovery_assets",
    "rav_combat_support_requests", "rav_reinforcement_requests", "rav_transport_requests",
    "rav_supply_requests", "rav_supply_deliveries", "rav_artillery_batteries",
    "rav_fire_missions", "rav_artillery_no_fire_zones", "rav_air_assets",
    "rav_air_missions", "rav_landing_zones", "rav_campaign_resources",
    "rav_campaign_memory", "rav_campaign_assets", "rav_campaign_persistent_manifest"
];
if (isNil {_state get "rav_objectives"}) then {_state set ["rav_objectives", []];};
if (isNil {_state get "rav_intel_contacts"}) then {_state set ["rav_intel_contacts", []];};
if (isNil {_state get "rav_campaign_events"}) then {_state set ["rav_campaign_events", []];};
if (isNil {_state get "rav_counter_battery_enabled"}) then {_state set ["rav_counter_battery_enabled", false];};
if (isNil {_state get "rav_counter_battery_requires_approval"}) then {_state set ["rav_counter_battery_requires_approval", true];};
_state
