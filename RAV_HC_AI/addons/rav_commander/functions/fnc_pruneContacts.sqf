/*
    Removes expired intelligence reports and returns the live contact list.
*/
if (!isServer) exitWith { [] };

private _now = diag_tickTime;
private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
_contacts = _contacts select {
    (_x getOrDefault ["expiresAt", 0]) > _now
};
missionNamespace setVariable ["rav_intel_contacts", _contacts];

_contacts
