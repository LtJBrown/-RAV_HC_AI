/*
    Removes an intelligence contact by ID. Server only.
*/
if (!isServer) exitWith { false };
params [["_id", "", [""]]];
if (_id isEqualTo "") exitWith { false };

private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
private _before = count _contacts;
_contacts = _contacts select { !((_x getOrDefault ["id", ""]) isEqualTo _id) };
missionNamespace setVariable ["rav_intel_contacts", _contacts];

(count _contacts) < _before
