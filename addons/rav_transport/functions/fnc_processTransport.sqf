/*
    Server-side transport state machine. Called once per commander cycle.
    Phases: QUEUED -> TO_PICKUP -> BOARDING -> EN_ROUTE -> DISEMBARKING -> COMPLETE.
    Only server-local AI groups and registered server-local vehicles are handled.
*/
if (!isServer) exitWith {0};
private _now = diag_tickTime;
private _requests = missionNamespace getVariable ["rav_transport_requests", createHashMap];
private _assets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _changed = 0;
private _requestIds = keys _requests;

{
    private _requestId = _x;
    private _request = _requests get _requestId;
    private _status = _request getOrDefault ["status", "QUEUED"];
    private _assetId = _request getOrDefault ["assetId", ""];
    private _asset = _assets getOrDefault [_assetId, createHashMap];
    private _vehicle = _asset getOrDefault ["vehicle", objNull];
    private _groups = _request getOrDefault ["groups", []];

    if (_status in ["COMPLETE", "FAILED", "EXPIRED"]) then {
        // Terminal records remain available for mission-side inspection.
    } else {
        if (_now >= (_request getOrDefault ["expiresAt", 0])) then {
            if (_status in ["QUEUED", "TO_PICKUP"]) then {
                _request set ["status", "EXPIRED"];
                if (!isNull _vehicle) then {
                    _vehicle setVariable ["rav_transport_status", "AVAILABLE", true];
                    private _crewGroup = _asset getOrDefault ["crewGroup", grpNull];
                    private _pickupWp = _asset getOrDefault ["waypointIndex", -1];
                    if (!isNull _crewGroup && {local _crewGroup} && {_pickupWp >= 0}) then {deleteWaypoint [_crewGroup, _pickupWp]};
                };
                if (count _asset > 0) then {_asset set ["status", "AVAILABLE"]; _asset set ["requestId", ""]; _asset set ["waypointIndex", -1]};
                _changed = _changed + 1;
            } else {
                _request set ["status", "FAILED"];
                _request set ["failureReason", "Request expired while passengers were being moved; manual recovery required"];
                _changed = _changed + 1;
            };
        } else {
            if (_status isEqualTo "QUEUED") then {
                private _bestId = "";
                private _bestAsset = createHashMap;
                private _bestScore = -1e10;
                {
                    private _candidateId = _x;
                    private _candidate = _assets get _candidateId;
                    private _candidateVehicle = _candidate getOrDefault ["vehicle", objNull];
                    private _candidateRole = _candidate getOrDefault ["role", "GENERAL"];
                    private _role = _request getOrDefault ["role", "GENERAL"];
                    private _roleOK = _role isEqualTo "GENERAL" || {_candidateRole isEqualTo _role} || {_candidateRole isEqualTo "GENERAL"};
                    if (
                        (_candidate getOrDefault ["status", "AVAILABLE"]) isEqualTo "AVAILABLE" &&
                        {(_candidate getOrDefault ["side", sideUnknown]) isEqualTo (_request get "side")} &&
                        {_roleOK} && {!isNull _candidateVehicle} && {alive _candidateVehicle} && {local _candidateVehicle} &&
                        {(_candidate getOrDefault ["capacity", 0]) >= (_request get "passengerCount")} &&
                        {!isNull (_candidate getOrDefault ["crewGroup", grpNull])} && {local (_candidate get "crewGroup")}
                    ) then {
                        private _score = (_candidate getOrDefault ["priority", 50]) - ((getPosATL _candidateVehicle) distance2D (_request get "pickup") / 1000);
                        if (_score > _bestScore) then {_bestScore = _score; _bestId = _candidateId; _bestAsset = _candidate};
                    };
                } forEach (keys _assets);

                if !(_bestId isEqualTo "") then {
                    _vehicle = _bestAsset get "vehicle";
                    private _crewGroup = _bestAsset get "crewGroup";
                    private _wp = _crewGroup addWaypoint [_request get "pickup", 0];
                    _wp setWaypointType "MOVE";
                    _wp setWaypointBehaviour "AWARE";
                    _wp setWaypointCombatMode "YELLOW";
                    _wp setWaypointSpeed "NORMAL";
                    _bestAsset set ["status", "ASSIGNED"];
                    _bestAsset set ["requestId", _requestId];
                    _bestAsset set ["waypointIndex", _wp select 1];
                    _assets set [_bestId, _bestAsset];
                    _request set ["assetId", _bestId];
                    _request set ["status", "TO_PICKUP"];
                    _request set ["phaseStartedAt", _now];
                    _vehicle setVariable ["rav_transport_status", "TO_PICKUP", true];
                    _changed = _changed + 1;
                };
            } else {
                if (isNull _vehicle || {!alive _vehicle} || {!local _vehicle}) then {
                    _request set ["status", "FAILED"];
                    _request set ["failureReason", "Transport vehicle lost or no longer server-local"];
                    _changed = _changed + 1;
                } else {
                    private _crewGroup = _asset getOrDefault ["crewGroup", grpNull];
                    if (isNull _crewGroup || {!local _crewGroup}) then {
                        _request set ["status", "FAILED"];
                        _request set ["failureReason", "Transport crew locality lost"];
                        _changed = _changed + 1;
                    };
                    if ((_request getOrDefault ["status", _status]) isEqualTo "FAILED") then {
                        // Crew locality failure is recorded above.
                    } else {
                    if (_status isEqualTo "TO_PICKUP") then {
                        if ((_vehicle distance2D (_request get "pickup")) <= 60) then {
                            private _invalidGroup = _groups findIf {isNull _x || {!local _x} || {{alive _x} count units _x isEqualTo 0}};
                            if (_invalidGroup >= 0) then {
                                _request set ["status", "FAILED"];
                                _request set ["failureReason", "Passenger group became unavailable before boarding"];
                            } else {
                                {
                                    private _group = _x;
                                    {if (alive _x) then {_x assignAsCargo _vehicle; _x orderGetIn true}} forEach units _group;
                                } forEach _groups;
                                _request set ["status", "BOARDING"];
                                _request set ["phaseStartedAt", _now];
                            };
                            _changed = _changed + 1;
                        };
                    } else {
                        if (_status isEqualTo "BOARDING") then {
                            private _allBoarded = true;
                            {
                                {if (alive _x && {vehicle _x isNotEqualTo _vehicle}) then {_allBoarded = false}} forEach units _x;
                            } forEach _groups;
                            if (_allBoarded) then {
                                private _wp = _crewGroup addWaypoint [_request get "destination", 0];
                                _wp setWaypointType "MOVE";
                                _wp setWaypointBehaviour "AWARE";
                                _wp setWaypointCombatMode "YELLOW";
                                _wp setWaypointSpeed "NORMAL";
                                _crewGroup setCurrentWaypoint _wp;
                                private _assetRecord = _assets get _assetId;
                                _assetRecord set ["destinationWaypointIndex", _wp select 1];
                                _assets set [_assetId, _assetRecord];
                                _request set ["status", "EN_ROUTE"];
                                _request set ["phaseStartedAt", _now];
                                _vehicle setVariable ["rav_transport_status", "EN_ROUTE", true];
                                _changed = _changed + 1;
                            } else {
                                if ((_now - (_request getOrDefault ["phaseStartedAt", _now])) > 120) then {
                                    _request set ["status", "FAILED"];
                                    _request set ["failureReason", "Boarding timeout; passengers may require manual recovery"];
                                    _changed = _changed + 1;
                                };
                            };
                        } else {
                            if (_status isEqualTo "EN_ROUTE") then {
                                if ((_vehicle distance2D (_request get "destination")) <= 60) then {
                                    {
                                        {if (alive _x && {vehicle _x isEqualTo _vehicle}) then {unassignVehicle _x; doGetOut _x}} forEach units _x;
                                    } forEach _groups;
                                    _request set ["status", "DISEMBARKING"];
                                    _request set ["phaseStartedAt", _now];
                                    _vehicle setVariable ["rav_transport_status", "DISEMBARKING", true];
                                    _changed = _changed + 1;
                                };
                            } else {
                                if (_status isEqualTo "DISEMBARKING") then {
                                    private _allOut = true;
                                    {
                                        {if (alive _x && {vehicle _x isEqualTo _vehicle}) then {_allOut = false}} forEach units _x;
                                    } forEach _groups;
                                    if (_allOut) then {
                                        private _assetRecord = _assets get _assetId;
                                        _assetRecord set ["status", "AVAILABLE"];
                                        _assetRecord set ["requestId", ""];
                                        private _destinationWp = _assetRecord getOrDefault ["destinationWaypointIndex", -1];
                                        private _pickupWp = _assetRecord getOrDefault ["waypointIndex", -1];
                                        if (_destinationWp >= 0) then {deleteWaypoint [_crewGroup, _destinationWp]};
                                        if (_pickupWp >= 0) then {deleteWaypoint [_crewGroup, _pickupWp]};
                                        _assetRecord set ["destinationWaypointIndex", -1];
                                        _assetRecord set ["waypointIndex", -1];
                                        _assets set [_assetId, _assetRecord];
                                        _request set ["status", "COMPLETE"];
                                        _request set ["completedAt", _now];
                                        _vehicle setVariable ["rav_transport_status", "AVAILABLE", true];
                                        _changed = _changed + 1;
                                    };
                                };
                            };
                        };
                    };
                    };
                };
            };
        };
    };
    _request set ["lastUpdatedAt", _now];
    _requests set [_requestId, _request];
} forEach _requestIds;

missionNamespace setVariable ["rav_transport_requests", _requests];
missionNamespace setVariable ["rav_transport_assets", _assets];
_changed
