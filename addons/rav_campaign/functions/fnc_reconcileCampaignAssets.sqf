/*
    Reconcile the saved stable-ID manifest with mission objects registered
    again during this mission startup. Missing objects are recorded, never spawned.
*/
if (!isServer) exitWith {createHashMap};
private _manifest = missionNamespace getVariable ["rav_campaign_persistent_manifest", createHashMap];
private _registered = missionNamespace getVariable ["rav_campaign_assets", createHashMap];
private _result = createHashMapFromArray [["restored", 0], ["missing", 0], ["new", 0]];
{
    private _id = _x;
    private _saved = _manifest get _id;
    private _live = _registered getOrDefault [_id, createHashMap];
    if (count _live > 0) then {
        _live set ["status", "RESTORED"];
        _live set ["savedClass", _saved getOrDefault ["class", ""]];
        _registered set [_id, _live];
        _result set ["restored", (_result get "restored") + 1];
    } else {
        private _missing = [_saved] call rav_fnc_cloneCommanderValue;
        _missing set ["status", "MISSING"];
        _registered set [_id, _missing];
        _result set ["missing", (_result get "missing") + 1];
    };
} forEach (keys _manifest);
{
    if (isNil {_manifest get _x}) then {
        _result set ["new", (_result get "new") + 1];
    };
} forEach (keys _registered);
missionNamespace setVariable ["rav_campaign_assets", _registered];
_result
