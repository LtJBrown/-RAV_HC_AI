/*
    Restore operation queues after campaign assets have been reconciled.
    Unsafe in-flight work is safely queued/failed rather than replaying a fired
    artillery burst or resuming stale sensor engagements.
*/
if (!isServer) exitWith {false};
params [["_operations", [], [[]]]];
if (count _operations < 4) exitWith {false};
private _now = diag_tickTime;
private _sideFromText = {
    params ["_value"];
    switch (toUpper _value) do {
        case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {sideUnknown};
    }
};
private _artilleryData = _operations param [0, [], [[]]];
private _airData = _operations param [1, [], [[]]];
private _salvageData = _operations param [2, [], [[]]];
private _wreckData = _operations param [3, [], [[]]];

{
    private _sideId = str _x;
    if ([_sideId] call rav_fnc_enterCommanderInstance) then {
        private _side = _x;
        private _fireMissions = createHashMap;
        {
            _x params ["_id", "_sideText", "_target", "_ammoType", "_rounds", "_priority", "_ttl", "_contactId", "_dangerRadius", "_approval", "_status"];
            private _missionSide = [_sideText] call _sideFromText;
            if (_missionSide isEqualTo _side && {_id isNotEqualTo ""} && {count _target >= 2} && {_rounds > 0}) then {
                _fireMissions set [_id, createHashMapFromArray [
                    ["id", _id], ["side", _side], ["target", +_target], ["ammoType", _ammoType],
                    ["roundsRequested", _rounds], ["roundsIssued", 0], ["roundsRemaining", _rounds],
                    ["priority", _priority], ["createdAt", _now], ["updatedAt", _now],
                    ["expiresAt", _now + ((_ttl max 30) min 14400)],
                    ["dangerRadius", _dangerRadius], ["requiresApproval", true],
                    // Never replay a stale observer contact automatically after restart.
                    // The operator must approve the saved last-known coordinate again.
                    ["contactId", ""], ["status", "WAIT_APPROVAL"],
                    ["batteryId", ""], ["failureReason", "RESTART_REQUIRES_OPERATOR_APPROVAL"], ["restoredAfterRestart", true]
                ]];
            };
        } forEach _artilleryData;
        missionNamespace setVariable ["rav_fire_missions", _fireMissions];

        private _airMissions = createHashMap;
        {
            _x params ["_id", "_sideText", "_type", "_pickup", "_destination", "_target", "_contactId", "_groupIds", "_priority", "_ttl", "_stationDuration", "_status", "_reason"];
            private _missionSide = [_sideText] call _sideFromText;
            if (_missionSide isEqualTo _side && {_id isNotEqualTo ""}) then {
                private _groups = [];
                private _groupsValid = true;
                {
                    private _registry = missionNamespace getVariable ["rav_campaign_assets", createHashMap];
                    private _asset = _registry getOrDefault [_x, createHashMap];
                    private _group = _asset getOrDefault ["object", grpNull];
                    if (!isNull _group && {_group isEqualType grpNull}) then {_groups pushBack _group;} else {_groupsValid = false;};
                } forEach _groupIds;
                private _restoreStatus = _status;
                if (_restoreStatus isEqualTo "FAILED" || {!_groupsValid && {_type in ["TRANSPORT", "CASEVAC", "RECOVERY"]}}) then {
                    _restoreStatus = "FAILED";
                } else {
                    _restoreStatus = "QUEUED";
                };
                _airMissions set [_id, createHashMapFromArray [
                    ["id", _id], ["side", _side], ["type", _type], ["pickup", +_pickup],
                    ["destination", +_destination], ["target", +_target], ["contactId", _contactId],
                    ["groups", _groups], ["passengers", []], ["priority", _priority],
                    ["createdAt", _now], ["updatedAt", _now], ["expiresAt", _now + ((_ttl max 30) min 14400)],
                    ["stationDuration", _stationDuration], ["status", _restoreStatus],
                    ["assetId", ""], ["phaseStartedAt", _now], ["failureReason", _reason],
                    ["restoredAfterRestart", true]
                ]];
            };
        } forEach _airData;
        missionNamespace setVariable ["rav_air_missions", _airMissions];

        [_sideId] call rav_fnc_exitCommanderInstance;
    };
} forEach [west, east, resistance];

// Salvage registries are global and carry their own side fields.
private _wrecks = missionNamespace getVariable ["rav_aircraft_wrecks", createHashMap];
{
    _x params ["_wreckId", "_sourceId", "_sideText", "_class", "_position", "_status"];
    private _wreckRecord = _wrecks getOrDefault [_wreckId, createHashMap];
    if (count _wreckRecord > 0) then {
        _wreckRecord set ["sourceAssetId", _sourceId];
        _wreckRecord set ["class", _class];
        _wreckRecord set ["position", +_position];
        _wreckRecord set ["status", _status];
        _wrecks set [_wreckId, _wreckRecord];
    };
} forEach _wreckData;
missionNamespace setVariable ["rav_aircraft_wrecks", _wrecks];

private _salvageRequests = createHashMap;
{
    _x params ["_id", "_wreckId", "_sideText", "_priority", "_ttl", "_status"];
    private _side = [_sideText] call _sideFromText;
    if (_id isNotEqualTo "" && {_side in [west, east, resistance]}) then {
        private _wreckRecord = _wrecks getOrDefault [_wreckId, createHashMap];
        private _wreckObject = _wreckRecord getOrDefault ["wreck", objNull];
        private _restoredStatus = if (!isNull _wreckObject) then {"QUEUED"} else {"FAILED"};
        _salvageRequests set [_id, createHashMapFromArray [
            ["id", _id], ["wreckId", _wreckId], ["side", _side], ["priority", _priority],
            ["createdAt", _now], ["updatedAt", _now], ["expiresAt", _now + ((_ttl max 120) min 14400)],
            ["status", _restoredStatus], ["recoveryAssetId", ""],
            ["failureReason", if (_restoredStatus isEqualTo "FAILED") then {"Wreck must be re-registered after restart"} else {""}]
        ]];
    };
} forEach _salvageData;
missionNamespace setVariable ["rav_aircraft_salvage_requests", _salvageRequests];
true
