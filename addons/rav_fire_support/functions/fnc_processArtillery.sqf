/*
    Advance artillery fire-mission state for the currently active commander instance.
    Fires magazine-capped bursts until all requested rounds are expended or the mission is aborted; ammunition is re-read before every burst.
*/
if (!isServer) exitWith {createHashMap};
private _now = diag_tickTime;
private _missions = missionNamespace getVariable ["rav_fire_missions", createHashMap];
private _batteries = missionNamespace getVariable ["rav_artillery_batteries", createHashMap];
private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_activeId, createHashMap];
private _side = _instance getOrDefault ["side", sideUnknown];
private _stats = createHashMapFromArray [
    ["queued", 0], ["fired", 0], ["completed", 0], ["aborted", 0],
    ["waitingBattery", 0], ["waitingAmmo", 0], ["safetyRejected", 0], ["rangeRejected", 0]
];

// Approval holds have a bounded lifetime even when an operator never approves them.
{
    private _mission = _missions get _x;
    if (
        (_mission getOrDefault ["side", sideUnknown]) isEqualTo _side &&
        {(_mission getOrDefault ["status", ""]) isEqualTo "WAIT_APPROVAL"} &&
        {(_mission getOrDefault ["expiresAt", 0]) <= _now}
    ) then {
        _mission set ["status", "FAILED"];
        _mission set ["failureReason", "Fire mission expired while awaiting approval"];
        _mission set ["updatedAt", _now];
        _missions set [_x, _mission];
    };
} forEach (keys _missions);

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
    if (_status isEqualTo "FIRING") then {
        if (_now >= (_mission getOrDefault ["completeAt", _now + 30])) then {
            private _abortedAfterBurst = _mission getOrDefault ["abortRequested", false];
            private _remaining = _mission getOrDefault ["roundsRemaining", 0];
            private _batteryId = _mission getOrDefault ["batteryId", ""];
            private _battery = _batteries getOrDefault [_batteryId, createHashMap];
            if (count _battery > 0) then {
                _battery set ["status", "AVAILABLE"];
                _battery set ["missionId", ""];
                _battery set ["busyUntil", _now];
                _battery set ["roundsExpended", (_battery getOrDefault ["roundsExpended", 0]) + (_mission getOrDefault ["roundsIssued", 0])];
                _batteries set [_batteryId, _battery];
            };
            if (_abortedAfterBurst) then {
                _mission set ["status", "ABORTED"];
                _stats set ["aborted", (_stats get "aborted") + 1];
            } else {
                if (_remaining > 0) then {
                    // A single engine command cannot exceed one magazine's capacity.
                    // Queue the remaining rounds for another physical-ammo check/burst.
                    _mission set ["status", "QUEUED"];
                    _mission set ["batteryId", ""];
                    _mission set ["updatedAt", _now];
                } else {
                    _mission set ["status", "COMPLETE"];
                    _mission set ["updatedAt", _now];
                    _stats set ["completed", (_stats get "completed") + 1];
                    if (count _battery > 0) then {
                        _battery set ["missionsCompleted", (_battery getOrDefault ["missionsCompleted", 0]) + 1];
                        _batteries set [_batteryId, _battery];
                    };
                };
            };
        };
    } else {
        if (_status isEqualTo "QUEUED") then {
            if ((_mission getOrDefault ["expiresAt", 0]) <= _now) then {
                _mission set ["status", "FAILED"];
                _mission set ["failureReason", "Fire mission expired before allocation"];
            } else {
                private _target = _mission getOrDefault ["target", []];
                private _contactId = _mission getOrDefault ["contactId", ""];
                private _contactValid = true;
                if (_contactId isNotEqualTo "") then {
                    private _contactIndex = _contacts findIf {
                        (_x getOrDefault ["id", ""]) isEqualTo _contactId &&
                        {(_x getOrDefault ["observerSide", sideUnknown]) isEqualTo _side} &&
                        {(_x getOrDefault ["source", ""]) isEqualTo "AI_SENSOR"} &&
                        {(_x getOrDefault ["expiresAt", 0]) > _now}
                    };
                    _contactValid = _contactIndex >= 0;
                    if (_contactValid) then {_target = +((_contacts select _contactIndex) get "position");};
                };
                if (!_contactValid) then {
                    _mission set ["status", "FAILED"];
                    _mission set ["failureReason", "Target intelligence expired or observer-side validation failed"];
                } else {
                    if !([_side, _target, _mission getOrDefault ["dangerRadius", 250]] call rav_fnc_checkFireMissionSafety) then {
                        _stats set ["safetyRejected", (_stats get "safetyRejected") + 1];
                    } else {
                        private _bestId = "";
                        private _best = createHashMap;
                        private _bestScore = -1e10;
                        {
                            private _batteryId = _x;
                            private _battery = _batteries get _batteryId;
                            private _gun = _battery getOrDefault ["gun", objNull];
                            if (
                                (_battery getOrDefault ["side", sideUnknown]) isEqualTo _side &&
                                {(_battery getOrDefault ["status", ""]) isEqualTo "AVAILABLE"} &&
                                {(_battery getOrDefault ["busyUntil", 0]) <= _now} &&
                                {!isNull _gun} && {alive _gun} && {local _gun} &&
                                {{alive _x && {!isPlayer _x}} count crew _gun > 0}
                            ) then {
                                private _ammoTypes = _battery getOrDefault ["ammoTypes", []];
                                private _requestedAmmo = _mission getOrDefault ["ammoType", ""];
                                if (_requestedAmmo isNotEqualTo "") then {
                                    _ammoTypes = _ammoTypes select {_x isEqualTo _requestedAmmo};
                                };
                                private _ammoState = [_gun] call rav_fnc_getArtilleryAmmoState;
                                {
                                    private _ammoType = _x;
                                    private _available = _ammoState getOrDefault [_ammoType, 0];
                                    private _capacity = getNumber (configFile >> "CfgMagazines" >> _ammoType >> "count");
                                    if (_capacity <= 0) then {_capacity = 1;};
                                    private _reserve = _battery getOrDefault ["minimumReserve", 0];
                                    private _usable = (_available - _reserve) max 0;
                                    private _roundsRemaining = _mission getOrDefault ["roundsRemaining", _mission getOrDefault ["roundsRequested", 1]];
                                    private _burstLimit = (_capacity min _roundsRemaining) min _usable;
                                    if (_burstLimit > 0 && {_burstLimit in [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24]}) then {
                                        if (
                                            {_gun distance2D _target <= (_battery getOrDefault ["maxRange", 20000])} &&
                                            {_target inRangeOfArtillery [[_gun], _ammoType]}
                                        ) then {
                                            private _score = (_battery getOrDefault ["priority", 50]) - ((_gun distance2D _target) / 1000);
                                            if (_score > _bestScore) then {
                                                _bestScore = _score;
                                                _bestId = _batteryId;
                                                _best = _battery;
                                                _mission set ["selectedAmmo", _ammoType];
                                                _mission set ["selectedRounds", floor _burstLimit];
                                            };
                                        } else {
                                            _stats set ["rangeRejected", (_stats get "rangeRejected") + 1];
                                        };
                                    };
                                } forEach _ammoTypes;
                            };
                        } forEach (keys _batteries);

                        if (_bestId isEqualTo "") then {
                            _stats set ["waitingBattery", (_stats get "waitingBattery") + 1];
                        } else {
                            private _gun = _best get "gun";
                            private _ammoType = _mission get "selectedAmmo";
                            private _rounds = _mission get "selectedRounds";
                            if (_rounds > 0 && {local _gun} && {alive _gun}) then {
                                // commandArtilleryFire is local to the gun and consumes actual loaded magazine ammunition.
                                _gun commandArtilleryFire [ASLToAGL (ATLToASL _target), _ammoType, _rounds];
                                _best set ["status", "FIRING"];
                                _best set ["missionId", _missionId];
                                _best set ["busyUntil", _now + (_rounds * 8) + 30];
                                _best set ["lastMissionAt", _now];
                                _batteries set [_bestId, _best];
                                _mission set ["status", "FIRING"];
                                _mission set ["batteryId", _bestId];
                                _mission set ["roundsIssued", _rounds];
                                _mission set ["roundsRemaining", ((_mission getOrDefault ["roundsRemaining", _mission getOrDefault ["roundsRequested", _rounds]]) - _rounds) max 0];
                                _mission set ["totalRoundsFired", (_mission getOrDefault ["totalRoundsFired", 0]) + _rounds];
                                _mission set ["firedAt", _now];
                                _mission set ["completeAt", _now + (_rounds * 8) + 30];
                                _mission set ["updatedAt", _now];
                                _stats set ["fired", (_stats get "fired") + 1];
                            };
                        };
                    };
                };
            };
        };
    };
    _missions set [_missionId, _mission];
} forEach (_ordered apply {_x select 1});

missionNamespace setVariable ["rav_fire_missions", _missions];
missionNamespace setVariable ["rav_artillery_batteries", _batteries];
_stats
