/*
    Updates the coordinated ATTACK movement phase for one objective.

    ATTACK sequence:
      SUPPORT_DEPLOYMENT -> ASSAULT_ADVANCE -> RESERVE_COMMIT

    Support is considered ready only after its RAV task destination has been
    assigned and the group reaches it. If no usable support element exists,
    assault may advance immediately. A bounded support setup timeout prevents
    a permanently absent or non-local support element from deadlocking attack.

    Reserve elements remain at their staging positions until the assault reaches
    its last-known target area or the assault phase exceeds its safety timeout.

    This function only updates RAV state/decision records. It does not issue
    waypoints. All group commands remain in the coordinator and server-local.

    [_objective, _decision, _assignments]
        call rav_fnc_updateAttackMovementPhases
    Returns a HashMap containing the updated decision and phase counters.
*/
if (!isServer) exitWith {createHashMap};
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_decision", createHashMap, [createHashMap]],
    ["_assignments", createHashMap, [createHashMap]]
];

private _objectiveId = _objective getOrDefault ["id", ""];
private _posture = _decision getOrDefault ["posture", "HOLD"];
private _states = missionNamespace getVariable ["rav_attack_movement_states", createHashMap];
private _result = createHashMapFromArray [
    ["decision", _decision], ["phase", "INACTIVE"], ["phaseChanged", false],
    ["supportRequired", 0], ["supportReady", 0], ["supportTimedOut", false],
    ["assaultReleased", false], ["reserveCommitted", false]
];

if (_objectiveId isEqualTo "") exitWith {_result};

if (_posture isNotEqualTo "ATTACK" || {(_objective getOrDefault ["status", "active"]) isNotEqualTo "active"}) exitWith {
    _states deleteAt _objectiveId;
    {
        _decision deleteAt _x;
    } forEach [
        "movementPhase", "movementTargetKey", "movementPhaseStartedAt", "movementPhaseChangedAt",
        "supportReady", "supportRequired", "supportReadyCount", "supportTimedOut",
        "reserveCommitted", "assaultReleased", "movementPhaseReason"
    ];
    missionNamespace setVariable ["rav_attack_movement_states", _states];
    _result set ["decision", _decision];
    _result
};

private _now = diag_tickTime;
private _targetPosition = _decision getOrDefault ["attackTargetPosition", []];
private _trackId = _decision getOrDefault ["attackTargetId", ""];
private _targetGrid = if (count _targetPosition >= 2) then {
    format ["%1_%2", round ((_targetPosition select 0) / 100), round ((_targetPosition select 1) / 100)]
} else {
    "NO_POSITION"
};
private _targetId = format ["%1_%2", if (_trackId isEqualTo "") then {"NO_TRACK"} else {_trackId}, _targetGrid];

private _state = _states getOrDefault [_objectiveId, createHashMap];
private _targetChanged = count _state > 0 && {(_state getOrDefault ["targetId", ""]) isNotEqualTo _targetId};
if (count _state isEqualTo 0 || {_targetChanged}) then {
    _state = createHashMapFromArray [
        ["objectiveId", _objectiveId], ["targetId", _targetId],
        ["phase", "SUPPORT_DEPLOYMENT"], ["phaseStartedAt", _now],
        ["phaseChangedAt", _now], ["supportTimedOut", false],
        ["createdAt", _now]
    ];
};

private _supportRequired = 0;
private _supportReadyCount = 0;
private _assaultRecord = createHashMap;
private _assaultGroup = grpNull;
private _usableAssault = false;
private _usableReserveCount = 0;

{
    private _record = _assignments get _x;
    if ((_record getOrDefault ["objectiveId", ""]) isEqualTo _objectiveId && {(_record getOrDefault ["status", "UNKNOWN"]) in ["ACTIVE", "ARRIVED", "WAIT_LOCALITY"]}) then {
        private _role = _record getOrDefault ["operationRole", ""];
        private _group = _record getOrDefault ["group", grpNull];
        private _validGroup = !isNull _group && {{alive _x} count units _group > 0} && {{isPlayer _x} count units _group isEqualTo 0};

        if (_role isEqualTo "SUPPORT" && {_validGroup}) then {
            _supportRequired = _supportRequired + 1;
            private _targetAssigned = (_record getOrDefault ["attackSupportTargetIssued", false]) && {(_record getOrDefault ["attackSupportTargetId", ""]) isEqualTo _targetId};
            private _supportTarget = _record getOrDefault ["targetPosition", []];
            private _supportStatus = _record getOrDefault ["status", "UNKNOWN"];
            private _radius = (_record getOrDefault ["completionRadius", 100]) max 25;
            private _atSupportPosition = false;
            private _supportRecovering = _record getOrDefault ["routeRecoveryActive", false];
            if (_targetAssigned && {!_supportRecovering} && {_supportStatus isEqualTo "ARRIVED"}) then {
                _atSupportPosition = true;
            } else {
                if (_targetAssigned && {!_supportRecovering} && {local _group} && {count _supportTarget >= 2}) then {
                    private _supportLeader = leader _group;
                    if (!isNull _supportLeader && {alive _supportLeader}) then {
                        _atSupportPosition = (getPosATL _supportLeader) distance2D _supportTarget <= _radius;
                    };
                };
            };
            if (_atSupportPosition) then {_supportReadyCount = _supportReadyCount + 1};
        };

        if (_role isEqualTo "ASSAULT" && {_validGroup}) then {
            _assaultRecord = _record;
            _assaultGroup = _group;
            _usableAssault = true;
        };
        if (_role isEqualTo "RESERVE" && {_validGroup}) then {
            _usableReserveCount = _usableReserveCount + 1;
        };
    };
} forEach (keys _assignments);

private _phase = _state getOrDefault ["phase", "SUPPORT_DEPLOYMENT"];
private _phaseStartedAt = _state getOrDefault ["phaseStartedAt", _now];
private _phaseChanged = _targetChanged;
private _supportElapsed = _now - (_state getOrDefault ["createdAt", _now]);
private _supportTimedOut = _state getOrDefault ["supportTimedOut", false];
private _hasActionableTrack = count _targetPosition >= 2 && {(_decision getOrDefault ["attackTargetConfidence", 0]) >= 0.3};
private _supportReady = !_hasActionableTrack || {_supportRequired isEqualTo 0} || {_supportReadyCount >= _supportRequired};

if (_phase isEqualTo "SUPPORT_DEPLOYMENT" && {!_supportReady} && {_supportElapsed >= 300}) then {
    _supportReady = true;
    _supportTimedOut = true;
};

if (_phase isEqualTo "SUPPORT_DEPLOYMENT" && {_supportReady}) then {
    _phase = "ASSAULT_ADVANCE";
    _phaseStartedAt = _now;
    _phaseChanged = true;
};

private _assaultNearTarget = false;
private _attackTarget = _decision getOrDefault ["attackTargetPosition", []];
private _targetConfidence = _decision getOrDefault ["attackTargetConfidence", 0];
if (_usableAssault && {!(_assaultRecord getOrDefault ["routeRecoveryActive", false])} && {local _assaultGroup} && {count _attackTarget >= 2} && {_targetConfidence >= 0.3}) then {
    private _assaultLeader = leader _assaultGroup;
    if (!isNull _assaultLeader && {alive _assaultLeader}) then {
        _assaultNearTarget = (getPosATL _assaultLeader) distance2D _attackTarget <= 350;
        if (!_assaultNearTarget && {(_assaultRecord getOrDefault ["status", "UNKNOWN"]) isEqualTo "ARRIVED"}) then {
            private _assaultTarget = _assaultRecord getOrDefault ["targetPosition", []];
            _assaultNearTarget = count _assaultTarget >= 2 && {_assaultTarget distance2D _attackTarget <= 450};
        };
    };
};

if (_phase isEqualTo "ASSAULT_ADVANCE") then {
    private _assaultElapsed = _now - _phaseStartedAt;
    private _assaultTimedOut = _assaultElapsed >= 420;
    private _noAssaultTimedOut = !_usableAssault && {_assaultElapsed >= 90};
    if (_assaultNearTarget || {_assaultTimedOut} || {_noAssaultTimedOut}) then {
        _phase = "RESERVE_COMMIT";
        _phaseStartedAt = _now;
        _phaseChanged = true;
    };
};

if (_phaseChanged) then {
    _state set ["phaseChangedAt", _now];
};
_state set ["objectiveId", _objectiveId];
_state set ["targetId", _targetId];
_state set ["phase", _phase];
_state set ["phaseStartedAt", _phaseStartedAt];
_state set ["lastUpdatedAt", _now];
_state set ["supportRequired", _supportRequired];
_state set ["supportReady", _supportReadyCount];
_state set ["supportTimedOut", _supportTimedOut];
_state set ["assaultNearTarget", _assaultNearTarget];
_state set ["reserveGroups", _usableReserveCount];
_states set [_objectiveId, _state];
missionNamespace setVariable ["rav_attack_movement_states", _states];

_decision set ["movementPhase", _phase];
_decision set ["movementTargetKey", _targetId];
_decision set ["movementPhaseStartedAt", _phaseStartedAt];
_decision set ["movementPhaseChangedAt", _state getOrDefault ["phaseChangedAt", _now]];
_decision set ["supportReady", _supportReady];
_decision set ["supportRequired", _supportRequired];
_decision set ["supportReadyCount", _supportReadyCount];
_decision set ["supportTimedOut", _supportTimedOut];
_decision set ["assaultReleased", _phase in ["ASSAULT_ADVANCE", "RESERVE_COMMIT"]];
_decision set ["reserveCommitted", _phase isEqualTo "RESERVE_COMMIT"];
_decision set ["movementPhaseReason", switch (_phase) do {
    case "SUPPORT_DEPLOYMENT": {"Waiting for support element to reach overwatch position"};
    case "ASSAULT_ADVANCE": {if (_supportTimedOut) then {"Support setup timeout; assault released"} else {"Support is established; assault released"}};
    default {if (_assaultNearTarget) then {"Assault reached target area; reserves committed"} else {"Assault phase timed out; reserves committed"}};
}];

_result set ["decision", _decision];
_result set ["phase", _phase];
_result set ["phaseChanged", _phaseChanged];
_result set ["supportRequired", _supportRequired];
_result set ["supportReady", _supportReadyCount];
_result set ["supportTimedOut", _supportTimedOut];
_result set ["assaultReleased", _decision get "assaultReleased"];
_result set ["reserveCommitted", _decision get "reserveCommitted"];
_result
