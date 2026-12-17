/*
    Build a serializable campaign snapshot. Only arrays, strings, numbers and
    booleans are emitted; Arma object/group handles and code values are excluded.
*/
if (!isServer) exitWith {[]};
private _sideData = [];
{
    private _side = _x;
    private _sideId = str _side;
    if ([_sideId] call rav_fnc_enterCommanderInstance) then {
        private _objectives = missionNamespace getVariable ["rav_objectives", []];
        private _objectiveData = [];
        {
            _objectiveData pushBack [
                _x getOrDefault ["id", ""],
                _x getOrDefault ["position", []],
                _x getOrDefault ["basePriority", _x getOrDefault ["priority", 50]],
                _x getOrDefault ["maxGroups", 2],
                _x getOrDefault ["maxDistance", 10000],
                _x getOrDefault ["completionRadius", 100],
                _x getOrDefault ["defenseRadius", 150]
            ];
        } forEach _objectives;

        private _supplyPoints = missionNamespace getVariable ["rav_supply_points", createHashMap];
        private _supplyData = [];
        {
            private _point = _supplyPoints get _x;
            private _stock = _point getOrDefault ["stock", createHashMap];
            _supplyData pushBack [
                _x,
                _point getOrDefault ["position", []],
                _stock getOrDefault ["AMMO", 0],
                _stock getOrDefault ["FUEL", 0],
                _stock getOrDefault ["REPAIR", 0],
                _stock getOrDefault ["MEDICAL", 0]
            ];
        } forEach (keys _supplyPoints);

        private _resources = missionNamespace getVariable ["rav_campaign_resources", createHashMap];
        private _resourceData = [];
        {_resourceData pushBack [_x, _resources get _x];} forEach (keys _resources);

        // Asset records are global, not duplicated into every side image.
        private _assetData = [];

        private _events = missionNamespace getVariable ["rav_campaign_events", []];
        private _eventData = [];
        {
            _eventData pushBack [
                _x param [0, 0],
                _x param [1, ""],
                _x param [2, ""],
                _x param [3, 0],
                _x param [4, []]
            ];
        } forEach _events;

        private _memory = missionNamespace getVariable ["rav_campaign_memory", createHashMap];
        private _memoryData = [
            _memory getOrDefault ["lastStrategicAssessmentAt", 0],
            _memory getOrDefault ["lastThreatScore", 0],
            _memory getOrDefault ["lastFriendlyStrength", 0],
            _memory getOrDefault ["lastDecisionSummary", ""]
        ];
        private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
        private _instance = _instances getOrDefault [_sideId, createHashMap];
        private _settings = _instance getOrDefault ["settings", createHashMap];
        _sideData pushBack [
            _sideId,
            missionNamespace getVariable ["rav_commander_doctrine", "AUTO"],
            missionNamespace getVariable ["rav_commander_reserve_percent", 25],
            missionNamespace getVariable ["rav_commander_minimum_reserves", 0],
            _objectiveData,
            _supplyData,
            _resourceData,
            _assetData,
            _eventData,
            _memoryData,
            _instance getOrDefault ["callsign", format ["RAV %1", _sideId]],
            _instance getOrDefault ["enabled", true],
            _settings getOrDefault ["cycleInterval", 15],
            _settings getOrDefault ["startupDelay", 0],
            _settings getOrDefault ["debug", false]
        ];
        [_sideId] call rav_fnc_exitCommanderInstance;
    };
} forEach [west, east, resistance];

private _assetRegistry = missionNamespace getVariable ["rav_campaign_assets", createHashMap];
private _persistentAssetData = [];
{
    private _asset = _assetRegistry get _x;
    private _state = [_asset] call rav_fnc_captureCampaignAssetState;
    if (count _state isEqualTo 0) then {
        // Preserve the last good snapshot if a mission script deleted the object.
        _state = _asset getOrDefault ["lastSavedState", []];
    } else {
        _asset set ["lastSavedState", _state];
        _assetRegistry set [_x, _asset];
    };
    private _metadata = _asset getOrDefault ["metadata", []];
    if ((_asset getOrDefault ["kind", ""]) isEqualTo "AIRCRAFT_WRECK") then {
        private _wreckRecord = (missionNamespace getVariable ["rav_aircraft_wrecks", createHashMap]) getOrDefault [_x, createHashMap];
        _metadata = [
            _wreckRecord getOrDefault ["sourceAssetId", _metadata param [0, ""]],
            _wreckRecord getOrDefault ["status", _metadata param [1, "AVAILABLE"]]
        ];
    };
    _persistentAssetData pushBack [
        _x,
        _asset getOrDefault ["kind", "OBJECT"],
        _asset getOrDefault ["class", ""],
        str (_asset getOrDefault ["side", sideUnknown]),
        _asset getOrDefault ["autoRespawn", false],
        _state,
        _metadata
    ];
} forEach (keys _assetRegistry);
missionNamespace setVariable ["rav_campaign_assets", _assetRegistry];

private _operationsData = [] call rav_fnc_captureCampaignOperations;

private _sectorDefinitions = missionNamespace getVariable ["rav_sector_definitions", createHashMap];
private _sectorData = [];
{
    private _sector = _sectorDefinitions get _x;
    _sectorData pushBack [
        _x,
        _sector getOrDefault ["position", []],
        _sector getOrDefault ["radius", 800],
        _sector getOrDefault ["priority", 50],
        _sector getOrDefault ["captureDuration", 120],
        str (_sector getOrDefault ["initialOwner", sideUnknown])
    ];
} forEach (keys _sectorDefinitions);

private _sectorStates = missionNamespace getVariable ["rav_sector_control_state", createHashMap];
private _ownershipData = [];
{
    private _state = _sectorStates get _x;
    _ownershipData pushBack [
        _x,
        str (_state getOrDefault ["owner", sideUnknown]),
        str (_state getOrDefault ["captureSide", sideUnknown]),
        _state getOrDefault ["captureProgress", 0],
        _state getOrDefault ["status", "NEUTRAL"]
    ];
} forEach (keys _sectorStates);

[
    3,
    missionNamespace getVariable ["rav_campaign_id", "RAV_CAMPAIGN"],
    systemTimeUTC,
    _sideData,
    _sectorData,
    _ownershipData,
    _persistentAssetData,
    _operationsData
]
