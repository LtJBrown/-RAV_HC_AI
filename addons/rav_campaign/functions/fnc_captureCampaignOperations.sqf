/*
    Capture resumable, serializable artillery and aviation ledgers for all sides.
    Live Arma references are converted to stable campaign IDs or omitted.
*/
if (!isServer) exitWith {[]};
private _now = diag_tickTime;
private _artillery = [];
private _air = [];
private _salvage = [];
private _wreckData = [];

{
    private _sideId = str _x;
    if ([_sideId] call rav_fnc_enterCommanderInstance) then {
        private _fireMissions = missionNamespace getVariable ["rav_fire_missions", createHashMap];
        {
            private _mission = _fireMissions get _x;
            private _status = _mission getOrDefault ["status", "FAILED"];
            if !(_status in ["COMPLETE", "ABORTED", "FAILED"]) then {
                private _roundsRemaining = _mission getOrDefault ["roundsRemaining", _mission getOrDefault ["roundsRequested", 0]];
                if (_status isEqualTo "FIRING") then {_status = "QUEUED";};
                _artillery pushBack [
                    _x,
                    str (_mission getOrDefault ["side", sideUnknown]),
                    _mission getOrDefault ["target", []],
                    _mission getOrDefault ["ammoType", ""],
                    _roundsRemaining max 0,
                    _mission getOrDefault ["priority", 50],
                    ((_mission getOrDefault ["expiresAt", _now]) - _now) max 30,
                    _mission getOrDefault ["contactId", ""],
                    _mission getOrDefault ["dangerRadius", 250],
                    _mission getOrDefault ["requiresApproval", false],
                    _status
                ];
            };
        } forEach (keys _fireMissions);

        private _airMissions = missionNamespace getVariable ["rav_air_missions", createHashMap];
        {
            private _mission = _airMissions get _x;
            private _status = _mission getOrDefault ["status", "FAILED"];
            if !(_status in ["COMPLETE", "ABORTED", "FAILED"]) then {
                private _groupIds = [];
                private _groupsValid = true;
                {
                    private _groupId = if (isNull _x) then {""} else {_x getVariable ["rav_campaign_persistent_id", ""]};
                    if (_groupId isEqualTo "") then {_groupsValid = false;};
                    _groupIds pushBack _groupId;
                } forEach (_mission getOrDefault ["groups", []]);
                if (_status in ["TO_PICKUP", "LANDING_PICKUP", "BOARDING", "EN_ROUTE", "LANDING_DESTINATION", "RETURNING", "WAIT_LOCALITY"]) then {
                    _status = if (_groupsValid) then {"QUEUED"} else {"FAILED"};
                };
                if (_status in ["QUEUED", "TO_STATION", "ON_STATION"]) then {
                    if ((_mission getOrDefault ["type", ""]) in ["CAS", "ISR", "CAP"]) then {
                        // Do not persist target locks: sensor contacts must be reacquired after restart.
                        _status = "FAILED";
                    } else {
                        _status = "QUEUED";
                    };
                };
                _air pushBack [
                    _x,
                    str (_mission getOrDefault ["side", sideUnknown]),
                    _mission getOrDefault ["type", ""],
                    _mission getOrDefault ["pickup", []],
                    _mission getOrDefault ["destination", []],
                    _mission getOrDefault ["target", []],
                    _mission getOrDefault ["contactId", ""],
                    _groupIds,
                    _mission getOrDefault ["priority", 50],
                    ((_mission getOrDefault ["expiresAt", _now]) - _now) max 30,
                    _mission getOrDefault ["stationDuration", 300],
                    _status,
                    if (_status isEqualTo "FAILED") then {"RESTART_REQUIRES_REVALIDATION"} else {""}
                ];
            };
        } forEach (keys _airMissions);

        [_sideId] call rav_fnc_exitCommanderInstance;
    };
} forEach [west, east, resistance];

// These three salvage registries are global and carry explicit side fields.
private _salvageRequests = missionNamespace getVariable ["rav_aircraft_salvage_requests", createHashMap];
{
    private _request = _salvageRequests get _x;
    private _status = _request getOrDefault ["status", "FAILED"];
    if !(_status in ["SALVAGED", "FAILED", "CANCELLED"]) then {
        _salvage pushBack [
            _x,
            _request getOrDefault ["wreckId", ""],
            str (_request getOrDefault ["side", sideUnknown]),
            _request getOrDefault ["priority", 50],
            ((_request getOrDefault ["expiresAt", _now]) - _now) max 120,
            if (_status isEqualTo "TOWING") then {"QUEUED"} else {_status}
        ];
    };
} forEach (keys _salvageRequests);
private _wrecks = missionNamespace getVariable ["rav_aircraft_wrecks", createHashMap];
{
    private _wreck = _wrecks get _x;
    _wreckData pushBack [
        _x,
        _wreck getOrDefault ["sourceAssetId", ""],
        str (_wreck getOrDefault ["side", sideUnknown]),
        _wreck getOrDefault ["class", ""],
        _wreck getOrDefault ["position", []],
        _wreck getOrDefault ["status", "AVAILABLE"]
    ];
} forEach (keys _wrecks);

[
    _artillery,
    _air,
    _salvage,
    _wreckData
]
