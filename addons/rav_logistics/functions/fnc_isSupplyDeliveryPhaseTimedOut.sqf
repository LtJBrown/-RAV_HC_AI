/*
    Returns true when an active physical-delivery phase exceeded its configured
    timeout. Queue/waiting and terminal states are excluded.

    [_deliveryRecord, diag_tickTime, _timeoutSeconds]
        call rav_fnc_isSupplyDeliveryPhaseTimedOut
*/
params [
    ["_delivery", createHashMap, [createHashMap]],
    ["_now", 0, [0]],
    ["_timeout", 1800, [0]]
];
if (count _delivery isEqualTo 0 || {_timeout <= 0}) exitWith {false};
if !(_now isEqualType 0) exitWith {false};

private _status = _delivery getOrDefault ["status", ""];
if !(_status in ["TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"]) exitWith {false};

private _phaseStartedAt = _delivery getOrDefault ["phaseStartedAt", -1];
if !(_phaseStartedAt isEqualType 0 && {_phaseStartedAt >= 0}) exitWith {false};

(_now - _phaseStartedAt) >= _timeout
