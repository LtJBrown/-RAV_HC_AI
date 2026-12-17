/*
    Restore a versioned campaign snapshot after commander instances exist.
    Schema 3 restores serializable object state and a global persistent manifest;
    live object handles are rebound or recreated from stable IDs.
*/
if (!isServer) exitWith {false};
params [["_snapshot", [], [[]]]];
if (count _snapshot < 6) exitWith {false};
private _schema = _snapshot param [0, 0, [0]];
private _campaignId = _snapshot param [1, "", [""]];
if !(_schema in [1, 2, 3]) exitWith {false};
if (_campaignId isNotEqualTo (missionNamespace getVariable ["rav_campaign_id", "RAV_CAMPAIGN"])) exitWith {false};

private _sideData = _snapshot param [3, [], [[]]];
private _legacyAssetRows = [];
{
    private _entry = _x;
    private _sideId = _entry param [0, "", [""]];
    private _doctrine = _entry param [1, "AUTO", [""]];
    private _reservePercent = _entry param [2, 25, [0]];
    private _minimumReserves = _entry param [3, 0, [0]];
    private _objectiveData = _entry param [4, [], [[]]];
    private _supplyData = _entry param [5, [], [[]]];
    private _resourceData = _entry param [6, [], [[]]];
    private _assetData = _entry param [7, [], [[]]];
    if (_schema < 3) then {
        {
            _x params ["_legacyId", "_legacyKind", "_legacyClass"];
            _legacyAssetRows pushBack [_legacyId, _legacyKind, _legacyClass, "UNKNOWN", false, [], []];
        } forEach _assetData;
    };
    private _eventData = _entry param [8, [], [[]]];
    private _memoryData = _entry param [9, [], [[]]];
    private _callsign = _entry param [10, "", [""]];
    private _enabled = _entry param [11, true, [true]];
    private _cycleInterval = _entry param [12, 15, [0]];
    private _startupDelay = _entry param [13, 0, [0]];
    private _debug = _entry param [14, false, [true]];

    [
        _sideId,
        {
            params [
                "_doctrine", "_reservePercent", "_minimumReserves",
                "_objectiveData", "_supplyData", "_resourceData", "_assetData",
                "_eventData", "_memoryData", "_callsign", "_enabled",
                "_cycleInterval", "_startupDelay", "_debug"
            ];
            missionNamespace setVariable ["rav_commander_doctrine", _doctrine];
            missionNamespace setVariable ["rav_commander_reserve_percent", (_reservePercent max 0) min 80];
            missionNamespace setVariable ["rav_commander_minimum_reserves", _minimumReserves max 0];

            private _active = missionNamespace getVariable ["rav_commander_active_instance", ""];
            private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
            private _activeInstance = _instances getOrDefault [_active, createHashMap];
            private _owningSide = _activeInstance getOrDefault ["side", sideUnknown];
            if (count _activeInstance > 0) then {
                if (_callsign isNotEqualTo "") then {_activeInstance set ["callsign", _callsign];};
                _activeInstance set ["enabled", _enabled];
                private _restoredInterval = (_cycleInterval max 5) min 300;
                private _restoredDelay = (_startupDelay max 0) min 3600;
                _activeInstance set ["settings", createHashMapFromArray [
                    ["cycleInterval", _restoredInterval],
                    ["startupDelay", _restoredDelay],
                    ["debug", _debug]
                ]];
                _activeInstance set ["nextCycleAt", diag_tickTime + _restoredDelay];
                _activeInstance set ["status", if (_enabled) then {"READY"} else {"DISABLED"}];
                _instances set [_active, _activeInstance];
                missionNamespace setVariable ["rav_commander_instances", _instances];
            };
            {
                _x params ["_id", "_position", "_priority", "_maxGroups", "_maxDistance", "_completionRadius", "_defenseRadius"];
                [_id, _owningSide, _position, _priority, _maxGroups, _maxDistance, _completionRadius, _defenseRadius] call rav_fnc_registerObjective;
            } forEach _objectiveData;

            {
                _x params ["_id", "_position", "_ammo", "_fuel", "_repair", "_medical"];
                private _stock = createHashMapFromArray [["AMMO", _ammo], ["FUEL", _fuel], ["REPAIR", _repair], ["MEDICAL", _medical]];
                private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
                private _existingPoint = _points getOrDefault [_id, createHashMap];
                if (count _existingPoint > 0) then {
                    _existingPoint set ["position", +_position];
                    _existingPoint set ["stock", _stock];
                    _existingPoint set ["status", "ACTIVE"];
                    _existingPoint set ["restoredAt", diag_tickTime];
                    _points set [_id, _existingPoint];
                    missionNamespace setVariable ["rav_supply_points", _points];
                } else {
                    private _active = missionNamespace getVariable ["rav_commander_active_instance", ""];
                    private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
                    private _instance = _instances getOrDefault [_active, createHashMap];
                    private _side = _instance getOrDefault ["side", sideUnknown];
                    [_id, _side, _position, _stock] call rav_fnc_registerSupplyPoint;
                };
            } forEach _supplyData;

            private _resources = missionNamespace getVariable ["rav_campaign_resources", createHashMap];
            {_resources set [_x select 0, _x select 1];} forEach _resourceData;
            missionNamespace setVariable ["rav_campaign_resources", _resources];

            missionNamespace setVariable ["rav_campaign_events", +_eventData];
            if (count _memoryData >= 4) then {
                missionNamespace setVariable ["rav_campaign_memory", createHashMapFromArray [
                    ["lastStrategicAssessmentAt", _memoryData select 0],
                    ["lastThreatScore", _memoryData select 1],
                    ["lastFriendlyStrength", _memoryData select 2],
                    ["lastDecisionSummary", _memoryData select 3]
                ]];
            };
            true
        },
        [
            _doctrine, _reservePercent, _minimumReserves, _objectiveData, _supplyData,
            _resourceData, _assetData, _eventData, _memoryData, _callsign, _enabled,
            _cycleInterval, _startupDelay, _debug
        ]
    ] call rav_fnc_withCommanderInstance;
} forEach _sideData;

private _assetRows = if (_schema >= 3) then {_snapshot param [6, [], [[]]]} else {_legacyAssetRows};
private _manifest = createHashMap;
{
    _x params ["_id", "_kind", "_class", "_sideText", "_autoRespawn", "_state", "_metadata"];
    if (_id isNotEqualTo "") then {
        private _side = switch (toUpper _sideText) do {
            case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {sideUnknown};
        };
        _manifest set [_id, createHashMapFromArray [
            ["id", _id], ["kind", _kind], ["class", _class], ["side", _side],
            ["autoRespawn", _autoRespawn], ["state", _state],
            ["metadata", _metadata], ["status", "AWAITING_REBIND"]
        ]];
    };
} forEach _assetRows;
missionNamespace setVariable ["rav_campaign_persistent_manifest", _manifest];

private _sectorData = _snapshot param [4, [], [[]]];
private _definitions = createHashMap;
{
    _x params ["_id", "_position", "_radius", "_priority", "_captureDuration", "_ownerText"];
    private _owner = switch (toUpper _ownerText) do {
        case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {sideUnknown};
    };
    _definitions set [_id, createHashMapFromArray [
        ["id", _id], ["position", +_position], ["radius", _radius],
        ["priority", _priority], ["captureDuration", _captureDuration],
        ["initialOwner", _owner], ["updatedAt", diag_tickTime]
    ]];
} forEach _sectorData;
missionNamespace setVariable ["rav_sector_definitions", _definitions];

private _ownership = createHashMap;
{
    _x params ["_id", "_ownerText", "_captureSideText", "_progress", "_status"];
    private _owner = switch (toUpper _ownerText) do {
        case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {sideUnknown};
    };
    private _captureSide = switch (toUpper _captureSideText) do {
        case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {sideUnknown};
    };
    private _definition = _definitions getOrDefault [_id, createHashMap];
    private _duration = _definition getOrDefault ["captureDuration", 120];
    private _captureStarted = if (_captureSide in [west, east, resistance]) then {
        diag_tickTime - ((_progress max 0) min 1) * _duration
    } else {-1};
    _ownership set [_id, createHashMapFromArray [
        ["id", _id], ["owner", _owner], ["captureSide", _captureSide],
        ["captureProgress", (_progress max 0) min 1], ["captureStartedAt", _captureStarted],
        ["status", _status], ["updatedAt", diag_tickTime]
    ]];
} forEach (_snapshot param [5, [], [[]]]);
missionNamespace setVariable ["rav_sector_control_state", _ownership];
true
