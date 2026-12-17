/*
    Reconcile the stable-ID manifest against mission registrations, restoring
    live state or recreating explicitly opted-in missing vehicle assets.
*/
if (!isServer) exitWith {createHashMap};
private _manifest = missionNamespace getVariable ["rav_campaign_persistent_manifest", createHashMap];
private _registered = missionNamespace getVariable ["rav_campaign_assets", createHashMap];
private _result = createHashMapFromArray [
    ["restored", 0], ["respawned", 0], ["missing", 0],
    ["destroyed", 0], ["classChanged", 0], ["unbound", 0]
];

{
    private _id = _x;
    private _saved = _manifest get _id;
    private _live = _registered getOrDefault [_id, createHashMap];
    private _savedClass = _saved getOrDefault ["class", ""];
    private _liveObject = _live getOrDefault ["object", objNull];
    private _kind = _saved getOrDefault ["kind", "OBJECT"];
    private _metadata = _saved getOrDefault ["metadata", []];
    private _side = _saved getOrDefault ["side", sideUnknown];
    private _row = [
        _id, _kind, _savedClass, str _side,
        _saved getOrDefault ["autoRespawn", false],
        _saved getOrDefault ["state", []],
        _metadata
    ];

    if (!isNull _liveObject && {!(_liveObject isEqualType grpNull)} && {_savedClass isNotEqualTo ""} && {typeOf _liveObject isNotEqualTo _savedClass}) then {
        _saved set ["status", "CLASS_CHANGED"];
        _manifest set [_id, _saved];
        _result set ["classChanged", (_result get "classChanged") + 1];
    } else {
    if (count (_saved getOrDefault ["state", []]) > 0) then {
        private _restore = [_row, _liveObject] call rav_fnc_restoreCampaignAssetState;
        private _object = _restore param [0, objNull];
        private _spawned = _restore param [1, false];
        private _status = _restore param [2, "MISSING"];
        if (!isNull _object) then {
            private _classNow = if (_object isEqualType grpNull) then {"GROUP"} else {typeOf _object};
            _live = createHashMapFromArray [
                ["id", _id], ["kind", _kind], ["object", _object],
                ["side", _side], ["class", _classNow], ["savedClass", _savedClass],
                ["autoRespawn", _saved getOrDefault ["autoRespawn", false]],
                ["metadata", _metadata], ["status", _status],
                ["lastSavedState", _saved getOrDefault ["state", []]],
                ["restoredAt", diag_tickTime]
            ];
            _registered set [_id, _live];
            _object setVariable ["rav_campaign_persistent_id", _id, true];

            // Rebuild specialized, side-local RAV registries around the restored object.
            missionNamespace setVariable ["rav_campaign_assets", _registered];
            private _assetSideId = str _side;
            if ([_assetSideId] call rav_fnc_enterCommanderInstance) then {
                if (_kind isEqualTo "AIRCRAFT" && {_object isKindOf "Air"} && {alive _object}) then {
                    private _airMap = missionNamespace getVariable ["rav_air_assets", createHashMap];
                    _airMap deleteAt _id;
                    missionNamespace setVariable ["rav_air_assets", _airMap];
                    private _role = _metadata param [0, "MULTI", [""]];
                    private _priority = _metadata param [1, 50, [0]];
                    private _capacity = _metadata param [2, -1, [0]];
                    private _minimumFuel = _metadata param [3, 0.1, [0]];
                    [_id, _object, _role, _priority, _capacity, _minimumFuel] call rav_fnc_registerAirAsset;
                };
                if (_kind isEqualTo "ARTILLERY" && {alive _object}) then {
                    private _batteryMap = missionNamespace getVariable ["rav_artillery_batteries", createHashMap];
                    _batteryMap deleteAt _id;
                    missionNamespace setVariable ["rav_artillery_batteries", _batteryMap];
                    [_id, _object, _metadata param [0, 50], _metadata param [1, 2], _metadata param [2, 20000]] call rav_fnc_registerArtilleryBattery;
                };
                if (_kind isEqualTo "AIRCRAFT_WRECK") then {
                    private _wreckMap = missionNamespace getVariable ["rav_aircraft_wrecks", createHashMap];
                    private _sourceAssetId = _metadata param [0, "", [""]];
                    _wreckMap set [_id, createHashMapFromArray [
                        ["id", _id], ["wreck", _object], ["side", _side],
                        ["class", typeOf _object], ["sourceAssetId", _sourceAssetId],
                        ["position", getPosATL _object], ["damage", damage _object],
                        ["status", _metadata param [1, "AVAILABLE", [""]]],
                        ["restoredAt", diag_tickTime]
                    ]];
                    missionNamespace setVariable ["rav_aircraft_wrecks", _wreckMap];
                };
                if (_kind isEqualTo "RECOVERY" && {alive _object}) then {
                    private _recoveryMap = missionNamespace getVariable ["rav_air_recovery_assets", createHashMap];
                    _recoveryMap deleteAt _id;
                    missionNamespace setVariable ["rav_air_recovery_assets", _recoveryMap];
                    private _driver = driver _object;
                    private _home = _metadata param [0, getPosATL _object, [[]]];
                    private _offset = _metadata param [1, [0, -5, 1.5], [[]]];
                    private _priority = _metadata param [2, 50, [0]];
                    if (!isNull _driver) then {[_id, _object, _home, _offset, _priority] call rav_fnc_registerAircraftRecoveryAsset;};
                };
                [_assetSideId] call rav_fnc_exitCommanderInstance;
                _registered = missionNamespace getVariable ["rav_campaign_assets", _registered];
            };

            if (_spawned) then {
                _result set ["respawned", (_result get "respawned") + 1];
            } else {
                if (_status isEqualTo "DESTROYED") then {
                    _result set ["destroyed", (_result get "destroyed") + 1];
                } else {
                    _result set ["restored", (_result get "restored") + 1];
                };
            };
        } else {
            _saved set ["status", _status];
            _manifest set [_id, _saved];
            if (_status isEqualTo "DESTROYED") then {
                _result set ["destroyed", (_result get "destroyed") + 1];
            } else {
                _result set ["missing", (_result get "missing") + 1];
            };
        };
    } else {
        if (!isNull _liveObject) then {
            _live set ["status", "RESTORED"];
            _live set ["savedClass", _savedClass];
            _registered set [_id, _live];
            _result set ["restored", (_result get "restored") + 1];
        } else {
            _saved set ["status", "MISSING"];
            _manifest set [_id, _saved];
            _result set ["missing", (_result get "missing") + 1];
        };
    };
    };
} forEach (keys _manifest);

{
    if (isNil {_manifest get _x}) then {
        _result set ["unbound", (_result get "unbound") + 1];
    };
} forEach (keys _registered);
missionNamespace setVariable ["rav_campaign_persistent_manifest", _manifest];
missionNamespace setVariable ["rav_campaign_assets", _registered];
_result
