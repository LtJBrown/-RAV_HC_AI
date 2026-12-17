/*
    Advance physical downed-aircraft salvage operations.
    A registered ground recovery vehicle collects the actual wreck object with
    attachTo, transports it to its configured yard, and leaves it there as a
    physical salvage object. No aircraft is respawned or magically repaired.
*/
if (!isServer) exitWith {createHashMap};
private _now = diag_tickTime;
private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_activeId, createHashMap];
private _side = _instance getOrDefault ["side", sideUnknown];
private _requests = missionNamespace getVariable ["rav_aircraft_salvage_requests", createHashMap];
private _wrecks = missionNamespace getVariable ["rav_aircraft_wrecks", createHashMap];
private _assets = missionNamespace getVariable ["rav_air_recovery_assets", createHashMap];
private _stats = createHashMapFromArray [
    ["assigned", 0], ["approaching", 0], ["towed", 0],
    ["salvaged", 0], ["waitingLocality", 0], ["failed", 0]
];
private _ordered = [];
{
    private _request = _requests get _x;
    if ((_request getOrDefault ["side", sideUnknown]) isEqualTo _side) then {
        _ordered pushBack [-(_request getOrDefault ["priority", 0]), _x];
    };
} forEach (keys _requests);
_ordered sort true;

{
    private _missionId = _x select 1;
    private _request = _requests get _missionId;
    private _status = _request getOrDefault ["status", ""];
    private _wreckId = _request getOrDefault ["wreckId", ""];
    private _wreckRecord = _wrecks getOrDefault [_wreckId, createHashMap];
    private _wreck = _wreckRecord getOrDefault ["wreck", objNull];
    private _recoveryId = _request getOrDefault ["recoveryAssetId", ""];
    private _recovery = _assets getOrDefault [_recoveryId, createHashMap];
    private _vehicle = _recovery getOrDefault ["vehicle", objNull];
    private _group = _recovery getOrDefault ["group", grpNull];
    private _driver = if (isNull _vehicle) then {objNull} else {driver _vehicle};
    private _expired = (_request getOrDefault ["expiresAt", 0]) <= _now;

    if !(_status in ["SALVAGED", "FAILED", "CANCELLED"]) then {
        if (_expired && {_status in ["QUEUED", "TO_WRECK", "TOWING", "WAIT_LOCALITY"]}) then {
            if (!isNull _wreck && {!isNull _vehicle} && {attachedTo _wreck isEqualTo _vehicle}) then {
                detach _wreck;
                _wreck setPosATL (getPosATL _wreck);
                _wreck setVelocity [0, 0, 0];
            };
            if (count _recovery > 0) then {
                _recovery set ["status", "AVAILABLE"];
                _recovery set ["missionId", ""];
                if (!isNull _vehicle && {local _vehicle} && {!isNull _driver} && {local _driver}) then {
                    _driver doMove (_recovery getOrDefault ["homePosition", getPosATL _vehicle]);
                };
                _assets set [_recoveryId, _recovery];
            };
            _request set ["status", "FAILED"];
            _request set ["failureReason", "Salvage request expired before completion"];
            _wreckRecord set ["status", "AVAILABLE"];
            _wrecks set [_wreckId, _wreckRecord];
            _stats set ["failed", (_stats get "failed") + 1];
        } else {
            if (isNull _wreck) then {
                // A vanished wreck must not leave its assigned recovery truck locked.
                if (count _recovery > 0) then {
                    _recovery set ["status", if (!isNull _vehicle && {alive _vehicle}) then {"AVAILABLE"} else {"LOST"}];
                    _recovery set ["missionId", ""];
                    if (!isNull _vehicle && {local _vehicle} && {!isNull _driver} && {local _driver}) then {
                        _driver doMove (_recovery getOrDefault ["homePosition", getPosATL _vehicle]);
                    };
                    _assets set [_recoveryId, _recovery];
                };
                _request set ["status", "FAILED"];
                _request set ["failureReason", "Registered wreck object no longer exists"];
                _stats set ["failed", (_stats get "failed") + 1];
            } else {
                if (_status isEqualTo "QUEUED") then {
                    private _bestId = "";
                    private _bestScore = -1e10;
                    {
                        private _candidateId = _x;
                        private _candidate = _assets get _candidateId;
                        private _candidateVehicle = _candidate getOrDefault ["vehicle", objNull];
                        private _candidateGroup = _candidate getOrDefault ["group", grpNull];
                        private _candidateDriver = if (isNull _candidateVehicle) then {objNull} else {driver _candidateVehicle};
                        if (
                            (_candidate getOrDefault ["side", sideUnknown]) isEqualTo _side &&
                            {(_candidate getOrDefault ["status", ""]) isEqualTo "AVAILABLE"} &&
                            {!isNull _candidateVehicle} && {alive _candidateVehicle} && {local _candidateVehicle} &&
                            {!isNull _candidateGroup} && {local _candidateGroup} &&
                            {!isNull _candidateDriver} && {alive _candidateDriver} && {local _candidateDriver} && {!isPlayer _candidateDriver} &&
                            {canMove _candidateVehicle} && {fuel _candidateVehicle >= 0.10} && {damage _candidateVehicle < 0.80}
                        ) then {
                            private _score = (_candidate getOrDefault ["priority", 50]) - ((getPosATL _candidateVehicle) distance2D (getPosATL _wreck) / 1000);
                            if (_score > _bestScore) then {_bestScore = _score; _bestId = _candidateId;};
                        };
                    } forEach (keys _assets);
                    if (_bestId isNotEqualTo "") then {
                        _recoveryId = _bestId;
                        _recovery = _assets get _recoveryId;
                        _vehicle = _recovery get "vehicle";
                        _group = _recovery get "group";
                        _recovery set ["status", "APPROACHING"];
                        _recovery set ["missionId", _missionId];
                        _assets set [_recoveryId, _recovery];
                        _request set ["recoveryAssetId", _recoveryId];
                        _request set ["status", "TO_WRECK"];
                        _request set ["assignedAt", _now];
                        (driver _vehicle) doMove (getPosATL _wreck);
                        _stats set ["assigned", (_stats get "assigned") + 1];
                    };
                };

                // Reacquire the selected recovery platform after assignment.
                _recoveryId = _request getOrDefault ["recoveryAssetId", _recoveryId];
                _recovery = _assets getOrDefault [_recoveryId, createHashMap];
                _vehicle = _recovery getOrDefault ["vehicle", objNull];
                _group = _recovery getOrDefault ["group", grpNull];
                _driver = if (isNull _vehicle) then {objNull} else {driver _vehicle};
                if ((_request getOrDefault ["status", ""]) in ["TO_WRECK", "TOWING", "WAIT_LOCALITY"]) then {
                    if (isNull _vehicle || {!alive _vehicle} || {isNull _driver} || {!alive _driver} || {isNull _group} || {isNull _wreck}) then {
                        if (!isNull _wreck && {attachedTo _wreck isEqualTo _vehicle}) then {detach _wreck;};
                        _request set ["status", "FAILED"];
                        _request set ["failureReason", "Recovery platform or wreck was lost"];
                        if (count _recovery > 0) then {
                            _recovery set ["status", "LOST"];
                            _recovery set ["missionId", ""];
                            _assets set [_recoveryId, _recovery];
                        };
                        _wreckRecord set ["status", "AVAILABLE"];
                        _wrecks set [_wreckId, _wreckRecord];
                        _stats set ["failed", (_stats get "failed") + 1];
                    } else {
                        if (!local _vehicle || {!local _group} || {!local _wreck}) then {
                            _request set ["status", "WAIT_LOCALITY"];
                            _stats set ["waitingLocality", (_stats get "waitingLocality") + 1];
                        } else {
                            if ((_request getOrDefault ["status", ""]) isEqualTo "WAIT_LOCALITY") then {
                                _request set ["status", if (attachedTo _wreck isEqualTo _vehicle) then {"TOWING"} else {"TO_WRECK"}];
                            };
                            if ((_request getOrDefault ["status", ""]) isEqualTo "TO_WRECK") then {
                                _driver doMove (getPosATL _wreck);
                                _stats set ["approaching", (_stats get "approaching") + 1];
                                if ((_vehicle distance2D _wreck) <= 20 && {speed _vehicle < 8}) then {
                                    private _offset = _recovery getOrDefault ["towOffset", [0, -5, 1.5]];
                                    _wreck attachTo [_vehicle, _offset];
                                    if (attachedTo _wreck isEqualTo _vehicle) then {
                                        _request set ["status", "TOWING"];
                                        _request set ["towStartedAt", _now];
                                        _recovery set ["status", "TOWING"];
                                        _assets set [_recoveryId, _recovery];
                                        _wreckRecord set ["status", "TOWING"];
                                        _driver doMove (_recovery getOrDefault ["homePosition", getPosATL _vehicle]);
                                        _stats set ["towed", (_stats get "towed") + 1];
                                    } else {
                                        _request set ["status", "FAILED"];
                                        _request set ["failureReason", "Could not attach wreck to the recovery platform"];
                                        _recovery set ["status", "AVAILABLE"];
                                        _recovery set ["missionId", ""];
                                        _assets set [_recoveryId, _recovery];
                                        _wreckRecord set ["status", "AVAILABLE"];
                                        _wrecks set [_wreckId, _wreckRecord];
                                        _stats set ["failed", (_stats get "failed") + 1];
                                    };
                                };
                            };
                            if ((_request getOrDefault ["status", ""]) isEqualTo "TOWING") then {
                                private _home = _recovery getOrDefault ["homePosition", getPosATL _vehicle];
                                if !(attachedTo _wreck isEqualTo _vehicle) then {
                                    _request set ["status", "FAILED"];
                                    _request set ["failureReason", "Wreck separated from recovery platform during transport"];
                                    _wreckRecord set ["status", "AVAILABLE"];
                                    _wrecks set [_wreckId, _wreckRecord];
                                    _recovery set ["status", "AVAILABLE"];
                                    _recovery set ["missionId", ""];
                                    _assets set [_recoveryId, _recovery];
                                } else {
                                    _driver doMove _home;
                                    if ((_vehicle distance2D _home) <= 30 && {speed _vehicle < 8}) then {
                                        detach _wreck;
                                        _wreck setPosATL _home;
                                        _wreck setDir (getDir _vehicle);
                                        _wreck setVelocity [0,0,0];
                                        _request set ["status", "SALVAGED"];
                                        _request set ["completedAt", _now];
                                        _request set ["salvagePosition", +_home];
                                        _wreckRecord set ["status", "SALVAGED"];
                                        _wreckRecord set ["position", +_home];
                                        _wreckRecord set ["salvagedAt", _now];
                                        _wrecks set [_wreckId, _wreckRecord];
                                        _recovery set ["status", "AVAILABLE"];
                                        _recovery set ["missionId", ""];
                                        _assets set [_recoveryId, _recovery];
                                        private _airAssets = missionNamespace getVariable ["rav_air_assets", createHashMap];
                                        private _sourceId = _wreckRecord getOrDefault ["sourceAssetId", ""];
                                        private _source = _airAssets getOrDefault [_sourceId, createHashMap];
                                        if (count _source > 0) then {_source set ["status", "LOST"]; _source set ["missionId", ""]; _airAssets set [_sourceId, _source];};
                                        missionNamespace setVariable ["rav_air_assets", _airAssets];
                                        if (isClass (configFile >> "CfgPatches" >> "rav_campaign")) then {
                                            ["AIRCRAFT_WRECK_SALVAGED", _wreckId, _sourceId, _home] call rav_fnc_recordCampaignEvent;
                                        };
                                        _stats set ["salvaged", (_stats get "salvaged") + 1];
                                    };
                                };
                            };
                        };
                    };
                };
            };
        };
    };
    _request set ["updatedAt", _now];
    _requests set [_missionId, _request];
} forEach _ordered;

missionNamespace setVariable ["rav_aircraft_salvage_requests", _requests];
missionNamespace setVariable ["rav_aircraft_wrecks", _wrecks];
missionNamespace setVariable ["rav_air_recovery_assets", _assets];
missionNamespace setVariable ["rav_aircraft_salvage_stats", _stats];
_stats
