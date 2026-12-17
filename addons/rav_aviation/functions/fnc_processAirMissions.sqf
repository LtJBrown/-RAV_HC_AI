/*
    Side-local air mission scheduler.
    Uses existing aircraft and AI crews. Transport/CASEVAC requires normal
    boarding and landing; no passenger teleportation or aircraft spawning.
*/
if (!isServer) exitWith {createHashMap};
private _now = diag_tickTime;
private _assets = missionNamespace getVariable ["rav_air_assets", createHashMap];
private _missions = missionNamespace getVariable ["rav_air_missions", createHashMap];
private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_activeId, createHashMap];
private _side = _instance getOrDefault ["side", sideUnknown];
private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
private _stats = createHashMapFromArray [
    ["allocated", 0], ["completed", 0], ["failed", 0], ["aborted", 0],
    ["waitingLocality", 0], ["waitingLanding", 0], ["boarding", 0],
    ["onStation", 0], ["airspaceRejected", 0], ["lowFuel", 0]
];

private _ordered = [];
{
    private _mission = _missions get _x;
    if ((_mission getOrDefault ["side", sideUnknown]) isEqualTo _side) then {
        _ordered pushBack [-(_mission getOrDefault ["priority", 0]), _x];
    };
} forEach (keys _missions);
_ordered sort true;

{
    private _missionId = _x select 1;
    private _mission = _missions get _missionId;
    private _status = _mission getOrDefault ["status", ""];
    private _type = _mission getOrDefault ["type", ""];
    private _assetId = _mission getOrDefault ["assetId", ""];
    private _asset = _assets getOrDefault [_assetId, createHashMap];
    private _vehicle = _asset getOrDefault ["vehicle", objNull];
    private _crewGroup = _asset getOrDefault ["crewGroup", grpNull];
    private _target = _mission getOrDefault ["target", []];
    private _passengers = _mission getOrDefault ["passengers", []];

    if (_status in ["COMPLETE", "ABORTED", "FAILED"]) then {
        // Terminal history is retained for campaign diagnostics.
    } else {
        if ((_mission getOrDefault ["expiresAt", 0]) <= _now && {_status isNotEqualTo "RETURNING"}) then {
            if (!isNull _vehicle && {alive _vehicle} && {_assetId isNotEqualTo ""}) then {
                private _home = _asset getOrDefault ["homePosition", getPosATL _vehicle];
                _mission set ["status", "RETURNING"];
                _mission set ["returnPosition", +_home];
                _mission set ["failureAfterReturn", true];
                _mission set ["failureReason", "Air mission request expired; aircraft returning to base"];
                if (local _vehicle) then {
                    _vehicle doMove _home;
                    _vehicle land "LAND";
                };
            } else {
                _mission set ["status", "FAILED"];
                _mission set ["failureReason", "Air mission request expired before aircraft allocation"];
                _stats set ["failed", (_stats get "failed") + 1];
            };
        } else {
            if (_status isEqualTo "QUEUED") then {
                private _requiredRole = switch (_type) do {
                    case "TRANSPORT": {"TRANSPORT"};
                    case "CASEVAC": {"CASEVAC"};
                    case "CAS": {"CAS"};
                    case "ISR": {"ISR"};
                    case "CAP": {"CAP"};
                    case "RECOVERY": {"RECOVERY"};
                    default {"MULTI"};
                };
                private _flightAltitude = switch (_type) do {
                    case "CAS": {300};
                    case "ISR": {700};
                    case "CAP": {900};
                    default {40};
                };
                private _airspacePoints = if (_type in ["TRANSPORT", "CASEVAC", "RECOVERY"]) then {
                    [_mission getOrDefault ["pickup", []], _mission getOrDefault ["destination", []]]
                } else {
                    [_target]
                };
                private _bestId = "";
                private _bestScore = -1e10;
                {
                    private _candidateId = _x;
                    private _candidate = _assets get _candidateId;
                    private _candidateVehicle = _candidate getOrDefault ["vehicle", objNull];
                    private _candidateFlightAltitude = if (
                        !isNull _candidateVehicle &&
                        {_candidateVehicle isKindOf "Plane"} &&
                        {_type in ["TRANSPORT", "CASEVAC", "RECOVERY"]}
                    ) then {500} else {_flightAltitude};
                    private _candidateAirspaceValid = _airspacePoints findIf {
                        count _x < 2 || {!([_x, _candidateFlightAltitude] call rav_fnc_checkAirspaceSafety)}
                    } < 0;
                    if (!_candidateAirspaceValid) then {
                        _stats set ["airspaceRejected", (_stats get "airspaceRejected") + 1];
                    };
                    private _candidateRole = _candidate getOrDefault ["role", ""];
                    private _roleMatch = _candidateRole isEqualTo "MULTI" || {_candidateRole isEqualTo _requiredRole};
                    private _readiness = [_candidateId] call rav_fnc_getAirAssetReadiness;
                    private _passengerCount = 0;
                    {
                        _passengerCount = _passengerCount + ({alive _x && {!isPlayer _x}} count units _x);
                    } forEach (_mission getOrDefault ["groups", []]);
                    private _capacityValid = !(_type in ["TRANSPORT", "CASEVAC", "RECOVERY"]) ||
                        {_passengerCount > 0 && {_passengerCount <= (_candidate getOrDefault ["capacity", 0])}};
                    private _landingValid = true;
                    if (_type in ["TRANSPORT", "CASEVAC", "RECOVERY"] && {!isNull _candidateVehicle}) then {
                        private _fixedWing = _candidateVehicle isKindOf "Plane";
                        _landingValid =
                            ([_side, _mission getOrDefault ["pickup", []], _fixedWing] call rav_fnc_isLandingZoneValid) &&
                            ([_side, _mission getOrDefault ["destination", []], _fixedWing] call rav_fnc_isLandingZoneValid);
                    };
                    if (
                        (_candidate getOrDefault ["side", sideUnknown]) isEqualTo _side &&
                        {(_candidate getOrDefault ["status", ""]) isEqualTo "AVAILABLE"} &&
                        {_roleMatch} && {_readiness getOrDefault ["ready", false]} &&
                        {_capacityValid} && {_landingValid} &&
                        {!isNull _candidateVehicle} && {_candidateAirspaceValid}
                    ) then {
                        private _score = (_candidate getOrDefault ["priority", 50]) - ((getPosATL _candidateVehicle) distance2D (_mission getOrDefault ["pickup", _target]) / 1000);
                        if (_score > _bestScore) then {_bestScore = _score; _bestId = _candidateId;};
                    };
                } forEach (keys _assets);
                if (_bestId isNotEqualTo "") then {
                    _assetId = _bestId;
                    _asset = _assets get _assetId;
                    _vehicle = _asset get "vehicle";
                    _crewGroup = _asset get "crewGroup";
                    _asset set ["status", "ASSIGNED"];
                    _asset set ["missionId", _missionId];
                    _assets set [_assetId, _asset];
                    _mission set ["assetId", _assetId];
                    _mission set ["phaseStartedAt", _now];
                    _mission set ["assignedAt", _now];
                    _stats set ["allocated", (_stats get "allocated") + 1];

                    if (_type in ["TRANSPORT", "CASEVAC", "RECOVERY"]) then {
                        _mission set ["status", "TO_PICKUP"];
                        _vehicle doMove (_mission get "pickup");
                        _vehicle flyInHeight (if (_vehicle isKindOf "Plane") then {500} else {40});
                    } else {
                        if (_type in ["CAS", "ISR", "CAP"]) then {
                            _mission set ["status", "TO_STATION"];
                            private _altitude = switch (_type) do {case "CAS": {300}; case "ISR": {700}; default {900};};
                            _vehicle flyInHeight _altitude;
                            _vehicle doMove _target;
                            if (_type isEqualTo "CAS") then {
                                _crewGroup setBehaviour "COMBAT";
                                _crewGroup setCombatMode "RED";
                            } else {
                                _crewGroup setBehaviour "AWARE";
                                _crewGroup setCombatMode "YELLOW";
                            };
                        } else {
                            _mission set ["status", "RETURNING"];
                            _mission set ["returnPosition", +(_mission get "destination")];
                            _vehicle doMove (_mission get "destination");
                            _vehicle land "LAND";
                        };
                    };
                };
            };

            // Reacquire after possible assignment.
            _assetId = _mission getOrDefault ["assetId", _assetId];
            _asset = _assets getOrDefault [_assetId, createHashMap];
            _vehicle = _asset getOrDefault ["vehicle", objNull];
            _crewGroup = _asset getOrDefault ["crewGroup", grpNull];

            if ((_mission getOrDefault ["status", ""]) isNotEqualTo "QUEUED" &&
                {(_mission getOrDefault ["status", ""]) isNotEqualTo "FAILED"}) then {
                if (isNull _vehicle || {!alive _vehicle} || {isNull _crewGroup}) then {
                    _mission set ["status", "FAILED"];
                    _mission set ["assetLost", true];
                    _mission set ["failureReason", "Aircraft or registered crew group lost"];
                    if (count _asset > 0) then {
                        _asset set ["status", "LOST"];
                        _asset set ["missionId", ""];
                        _asset set ["missionsFailed", (_asset getOrDefault ["missionsFailed", 0]) + 1];
                        _assets set [_assetId, _asset];
                    };
                    _stats set ["failed", (_stats get "failed") + 1];
                } else {
                    if (!local _vehicle || {!local _crewGroup}) then {
                        if (_status isNotEqualTo "WAIT_LOCALITY") then {
                            _mission set ["resumeStatus", _status];
                        };
                        _mission set ["status", "WAIT_LOCALITY"];
                        _stats set ["waitingLocality", (_stats get "waitingLocality") + 1];
                    } else {
                        private _currentStatus = _mission get "status";
                        if (_currentStatus isEqualTo "WAIT_LOCALITY") then {
                            _mission set ["status", _mission getOrDefault ["resumeStatus", "TO_STATION"]];
                            _mission set ["phaseStartedAt", _now];
                        };
                        _currentStatus = _mission get "status";

                        if (_currentStatus in ["TO_PICKUP", "LANDING_PICKUP", "EN_ROUTE", "LANDING_DESTINATION", "TO_STATION", "ON_STATION"]) then {
                            private _altitude = if (
                                _vehicle isKindOf "Plane" &&
                                {_type in ["TRANSPORT", "CASEVAC", "RECOVERY"]}
                            ) then {500} else {
                                switch (_type) do {
                                    case "CAS": {300};
                                    case "ISR": {700};
                                    case "CAP": {900};
                                    default {40};
                                }
                            };
                            private _nextPosition = switch (_currentStatus) do {
                                case "TO_PICKUP": {_mission getOrDefault ["pickup", []]};
                                case "LANDING_PICKUP": {_mission getOrDefault ["pickup", []]};
                                case "EN_ROUTE": {_mission getOrDefault ["destination", []]};
                                case "LANDING_DESTINATION": {_mission getOrDefault ["destination", []]};
                                default {_target};
                            };
                            private _legSafe = count _nextPosition >= 2 &&
                                {[getPosATL _vehicle, _altitude] call rav_fnc_checkAirspaceSafety} &&
                                {[_nextPosition, _altitude] call rav_fnc_checkAirspaceSafety};
                            if (!_legSafe) then {
                                private _home = _asset getOrDefault ["homePosition", getPosATL _vehicle];
                                _mission set ["status", "RETURNING"];
                                _mission set ["returnPosition", +_home];
                                _mission set ["failureReason", "Airspace safety gate changed; aircraft returning"];
                                _vehicle doMove _home;
                                _vehicle land "LAND";
                                _stats set ["airspaceRejected", (_stats get "airspaceRejected") + 1];
                            };
                            _currentStatus = _mission get "status";
                        };

                        if (_type in ["CAS", "ISR", "CAP"]) then {
                            private _contactIndex = _contacts findIf {
                                (_x getOrDefault ["id", ""]) isEqualTo (_mission getOrDefault ["contactId", ""]) &&
                                {(_x getOrDefault ["observerSide", sideUnknown]) isEqualTo _side} &&
                                {(_x getOrDefault ["source", ""]) isEqualTo "AI_SENSOR"} &&
                                {(_x getOrDefault ["expiresAt", 0]) > _now}
                            };
                            if (_contactIndex < 0) then {
                                _mission set ["status", "RETURNING"];
                                _mission set ["returnPosition", +(_asset getOrDefault ["homePosition", getPosATL _vehicle])];
                                _mission set ["failureReason", "Target intelligence expired; aircraft is returning"];
                                _vehicle doMove (_asset getOrDefault ["homePosition", getPosATL _vehicle]);
                            };
                            _currentStatus = _mission get "status";
                        };

                        if (_currentStatus isEqualTo "TO_PICKUP") then {
                            private _pickup = _mission get "pickup";
                            if ((_vehicle distance2D _pickup) <= 120) then {
                                _vehicle land "GET IN";
                                _mission set ["status", "LANDING_PICKUP"];
                                _mission set ["phaseStartedAt", _now];
                            };
                        };

                        if (_currentStatus isEqualTo "LANDING_PICKUP") then {
                            if (isTouchingGround _vehicle || {((getPosATL _vehicle) select 2) < 2 && {speed _vehicle < 5}}) then {
                                private _units = [];
                                {
                                    _units append (units _x select {alive _x && {!isPlayer _x}});
                                } forEach (_mission getOrDefault ["groups", []]);
                                _mission set ["passengers", _units];
                                {_x orderGetIn true;} forEach _units;
                                _mission set ["status", "BOARDING"];
                                _mission set ["phaseStartedAt", _now];
                            } else {
                                _stats set ["waitingLanding", (_stats get "waitingLanding") + 1];
                            };
                        };

                        if (_currentStatus isEqualTo "BOARDING") then {
                            private _units = _mission getOrDefault ["passengers", []];
                            private _boarded = {_x in _vehicle} count _units;
                            private _alivePassengers = {_x isNotEqualTo objNull && {alive _x}} count _units;
                            if (_boarded >= _alivePassengers && {_alivePassengers > 0}) then {
                                _vehicle land "NONE";
                                _vehicle doMove (_mission get "destination");
                                _mission set ["status", "EN_ROUTE"];
                                _mission set ["phaseStartedAt", _now];
                            } else {
                                _stats set ["boarding", (_stats get "boarding") + 1];
                                if ((_now - (_mission getOrDefault ["phaseStartedAt", _now])) > 180) then {
                                    if (_boarded > 0) then {
                                        _mission set ["partialLoad", true];
                                        _vehicle land "NONE";
                                        _vehicle doMove (_mission get "destination");
                                        _mission set ["status", "EN_ROUTE"];
                                        _mission set ["phaseStartedAt", _now];
                                    } else {
                                        _mission set ["status", "FAILED"];
                                        _mission set ["failureReason", "No passenger boarded before the loading timeout"];
                                    };
                                };
                            };
                        };

                        if (_currentStatus isEqualTo "EN_ROUTE") then {
                            if ((_vehicle distance2D (_mission get "destination")) <= 150) then {
                                _vehicle land "LAND";
                                _mission set ["status", "LANDING_DESTINATION"];
                                _mission set ["phaseStartedAt", _now];
                            };
                        };

                        if (_currentStatus isEqualTo "LANDING_DESTINATION") then {
                            if (isTouchingGround _vehicle || {((getPosATL _vehicle) select 2) < 2 && {speed _vehicle < 5}}) then {
                                {
                                    if (!isNull _x && {alive _x} && {_x in _vehicle}) then {
                                        unassignVehicle _x;
                                        doGetOut _x;
                                    };
                                } forEach (_mission getOrDefault ["passengers", []]);
                                _mission set ["status", "COMPLETE"];
                                _mission set ["completedAt", _now];
                                _stats set ["completed", (_stats get "completed") + 1];
                            } else {
                                _stats set ["waitingLanding", (_stats get "waitingLanding") + 1];
                            };
                        };

                        if (_currentStatus isEqualTo "TO_STATION") then {
                            if ((_vehicle distance2D _target) <= 1200) then {
                                _mission set ["status", "ON_STATION"];
                                _mission set ["stationStartedAt", _now];
                                _stats set ["onStation", (_stats get "onStation") + 1];
                                if (_type in ["ISR", "CAP"]) then {
                                    private _wp = _crewGroup addWaypoint [_target, 0];
                                    _wp setWaypointType "LOITER";
                                    _wp setWaypointName "RAV_AIR_MISSION";
                                    _wp setWaypointBehaviour "AWARE";
                                    _wp setWaypointCombatMode "YELLOW";
                                    _wp setWaypointSpeed "NORMAL";
                                };
                            };
                        };

                        if (_currentStatus isEqualTo "ON_STATION") then {
                            _stats set ["onStation", (_stats get "onStation") + 1];
                            if ((_now - (_mission getOrDefault ["stationStartedAt", _now])) >= (_mission getOrDefault ["stationDuration", 300])) then {
                                _mission set ["status", "RETURNING"];
                                _vehicle doMove (_asset getOrDefault ["homePosition", getPosATL _vehicle]);
                                _vehicle land "LAND";
                                [_crewGroup] call rav_fnc_clearAirMissionWaypoints;
                            };
                        };

                        if ((_mission getOrDefault ["status", ""]) isEqualTo "RETURNING") then {
                            private _home = _mission getOrDefault ["returnPosition", _asset getOrDefault ["homePosition", getPosATL _vehicle]];
                            if ((_vehicle distance2D _home) <= 180) then {
                                _vehicle land "LAND";
                                if (isTouchingGround _vehicle || {((getPosATL _vehicle) select 2) < 2 && {speed _vehicle < 5}}) then {
                                    {
                                        if (!isNull _x && {alive _x} && {_x in _vehicle}) then {
                                            unassignVehicle _x;
                                            doGetOut _x;
                                        };
                                    } forEach (_mission getOrDefault ["passengers", []]);
                                    private _terminalStatus = if (_mission getOrDefault ["abortRequested", false]) then {
                                        "ABORTED"
                                    } else {
                                        if (_mission getOrDefault ["failureAfterReturn", false]) then {"FAILED"} else {"COMPLETE"}
                                    };
                                    _mission set ["status", _terminalStatus];
                                    _mission set ["completedAt", _now];
                                    if (_terminalStatus isEqualTo "COMPLETE") then {
                                        _stats set ["completed", (_stats get "completed") + 1];
                                    } else {
                                        if (_terminalStatus isEqualTo "ABORTED") then {
                                            _stats set ["aborted", (_stats get "aborted") + 1];
                                        } else {
                                            _stats set ["failed", (_stats get "failed") + 1];
                                        };
                                    };
                                };
                            };
                        };
                    };
                };
            };
        };
        _mission set ["updatedAt", _now];
        _missions set [_missionId, _mission];

        if ((_mission getOrDefault ["status", ""]) in ["COMPLETE", "FAILED", "ABORTED"]) then {
            private _finishedAssetId = _mission getOrDefault ["assetId", ""];
            private _finishedAsset = _assets getOrDefault [_finishedAssetId, createHashMap];
            if (count _finishedAsset > 0) then {
                _finishedAsset set ["status", if (_mission getOrDefault ["assetLost", false]) then {"LOST"} else {"AVAILABLE"}];
                _finishedAsset set ["missionId", ""];
                _finishedAsset set ["lastMissionAt", _now];
                if ((_mission getOrDefault ["status", ""]) isEqualTo "COMPLETE") then {
                    _finishedAsset set ["missionsCompleted", (_finishedAsset getOrDefault ["missionsCompleted", 0]) + 1];
                } else {
                    _finishedAsset set ["missionsFailed", (_finishedAsset getOrDefault ["missionsFailed", 0]) + 1];
                };
                _assets set [_finishedAssetId, _finishedAsset];
            };
        };
    };
} forEach (keys _missions);

missionNamespace setVariable ["rav_air_assets", _assets];
missionNamespace setVariable ["rav_air_missions", _missions];
private _salvageStats = call rav_fnc_processAircraftSalvage;
_stats set ["aircraftSalvage", _salvageStats];
missionNamespace setVariable ["rav_aircraft_salvage_cycle_stats", _salvageStats];
_stats
