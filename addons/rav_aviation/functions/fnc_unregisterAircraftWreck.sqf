/* Remove an unassigned wreck registration. Active salvage operations are protected. */
if (!isServer) exitWith {false};
params [["_id", "", [""]]];
private _requests = missionNamespace getVariable ["rav_aircraft_salvage_requests", createHashMap];
if ((keys _requests) findIf {
    private _request = _requests get _x;
    (_request getOrDefault ["wreckId", ""]) isEqualTo _id &&
    {(_request getOrDefault ["status", ""]) in ["QUEUED", "TO_WRECK", "TOWING", "WAIT_LOCALITY"]}
} >= 0) exitWith {false};
private _wrecks = missionNamespace getVariable ["rav_aircraft_wrecks", createHashMap];
private _wreck = _wrecks getOrDefault [_id, createHashMap];
if (count _wreck isEqualTo 0) exitWith {false};
_wrecks deleteAt _id;
missionNamespace setVariable ["rav_aircraft_wrecks", _wrecks];
true
