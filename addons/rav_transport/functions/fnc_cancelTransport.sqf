/* [_requestId] call rav_fnc_cancelTransport; active requests cannot be cancelled safely */
if (!isServer) exitWith {false};
params [["_requestId", "", [""]]];
private _requests = missionNamespace getVariable ["rav_transport_requests", createHashMap];
private _request = _requests getOrDefault [_requestId, createHashMap];
if (count _request isEqualTo 0) exitWith {false};
if !((_request getOrDefault ["status", ""]) in ["QUEUED", "EXPIRED", "FAILED"]) exitWith {false};
_requests deleteAt _requestId;
missionNamespace setVariable ["rav_transport_requests", _requests];
true
