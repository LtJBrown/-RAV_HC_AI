/*
    Bind a stable mission-owned identifier to an existing object/group.
    The mission must call this again during startup; object handles are never
    written to persistent storage.
    [_id, _kind, _object] call rav_fnc_registerPersistentAsset
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_kind", "OBJECT", [""]],
    ["_object", objNull, [objNull, grpNull]],
    ["_autoRespawn", false, [true]],
    ["_metadata", [], [[]]],
    ["_sideOverride", sideUnknown, [west]]
];
_kind = toUpper _kind;
if (_id isEqualTo "" || {isNull _object}) exitWith {false};
if !(_kind in ["OBJECT", "GROUP", "ARTILLERY", "AIRCRAFT", "AIRCRAFT_WRECK", "COMBAT_ASSET", "RESERVE", "TRANSPORT", "RECOVERY"]) exitWith {false};

private _side = if (_sideOverride in [west, east, resistance]) then {_sideOverride} else {
    if (_object isEqualType grpNull) then {side _object} else {
    if (_object isKindOf "CAManBase") then {side group _object} else {
        private _crewman = effectiveCommander _object;
        if (isNull _crewman) then {sideUnknown} else {side group _crewman}
    }
    }
};
if !(_side in [west, east, resistance]) exitWith {false};

private _registry = missionNamespace getVariable ["rav_campaign_assets", createHashMap];
private _existing = _registry getOrDefault [_id, createHashMap];
if (
    count _existing > 0 &&
    {!((_existing getOrDefault ["status", ""]) in ["MISSING", "AWAITING_REBIND", "RESTORED", "CLASS_CHANGED"])}
) exitWith {false};

private _className = if (_object isEqualType grpNull) then {"GROUP"} else {typeOf _object};
private _savedClass = _existing getOrDefault ["class", ""];
private _status = if (_savedClass isNotEqualTo "" && {_savedClass isNotEqualTo _className}) then {
    "CLASS_CHANGED"
} else {
    if (count _existing > 0) then {"RESTORED"} else {"PRESENT"}
};

_registry set [_id, createHashMapFromArray [
    ["id", _id], ["kind", _kind], ["object", _object],
    ["side", _side], ["class", _className], ["savedClass", _savedClass],
    ["registeredAt", diag_tickTime], ["status", _status],
    ["autoRespawn", _autoRespawn], ["metadata", +_metadata],
    ["lastSavedState", _existing getOrDefault ["lastSavedState", []]]
]];
_object setVariable ["rav_campaign_persistent_id", _id, true];
missionNamespace setVariable ["rav_campaign_assets", _registry];
true
