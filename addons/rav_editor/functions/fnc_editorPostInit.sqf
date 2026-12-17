/*
    Collect all placed RAV logic objects, then apply them in dependency order.
    This avoids relying on Eden's internal order for module function callbacks.
*/
if (!isServer) exitWith {true};

[] spawn {
    sleep 0.5;

    private _modules = missionNamespace getVariable ["rav_editor_pending_modules", []];
    {
        if (_x isKindOf "RAV_Module_Base") then {
            _modules pushBackUnique _x;
        };
    } forEach (allMissionObjects "Logic");

    private _order = [
        "CORE",
        "COMMANDER_SETTINGS",
        "DOCTRINE",
        "COMMANDER",
        "GROUP_CONTROL",
        "SECTOR",
        "OBJECTIVE",
        "COMBAT_ASSET",
        "RESERVE",
        "TRANSPORT",
        "SUPPLY_POINT"
    ];

    {
        private _typeName = _x;
        {
            private _module = _x;
            private _moduleType = getText (configFile >> "CfgVehicles" >> typeOf _module >> "RAV_moduleType");
            if (_moduleType isEqualTo _typeName) then {
                [_module] call rav_fnc_applyEditorModule;
            };
        } forEach _modules;
    } forEach _order;

    // The commander scheduler may now construct side state from all Eden data.
    missionNamespace setVariable ["rav_editor_pending_modules", []];
    missionNamespace setVariable ["rav_editor_bootstrap_complete", true];
};
true
