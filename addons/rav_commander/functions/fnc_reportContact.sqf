/*
    Adds or refreshes an intelligence contact.
    Server only. Mission reports may omit observer side (sideUnknown) to
    remain globally available; sensor reports should identify the observing side.

    ["CONTACT_001", east, [4200, 5100, 0], 8, 0.8, "MISSION", 900, west]
        call rav_fnc_reportContact;
*/
if (!isServer) exitWith { false };

params [
    ["_id", "", [""]],
    ["_side", sideUnknown, [west]],
    ["_position", [], [[]]],
    ["_strength", 1, [0]],
    ["_confidence", 0.5, [0]],
    ["_source", "mission", [""]],
    ["_ttl", 900, [0]],
    ["_observerSide", sideUnknown, [west]]
];

if (_id isEqualTo "") exitWith { false };
if !(_side in [west, east, resistance, civilian, sideUnknown]) exitWith { false };
if !(_observerSide in [west, east, resistance, sideUnknown]) exitWith { false };
if (count _position < 2) exitWith { false };
if !((_position select 0) isEqualType 0 && {(_position select 1) isEqualType 0}) exitWith { false };
if (_strength < 0 || {_ttl < 10}) exitWith { false };

_confidence = (_confidence max 0) min 1;
_strength = _strength max 0;
_ttl = (_ttl max 10) min 86400;

private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
_contacts = _contacts select { !((_x getOrDefault ["id", ""]) isEqualTo _id) };

_contacts pushBack createHashMapFromArray [
    ["id", _id],
    ["side", _side],
    ["observerSide", _observerSide],
    ["position", +_position],
    ["strength", _strength],
    ["confidence", _confidence],
    ["source", _source],
    ["reportedAt", diag_tickTime],
    ["expiresAt", diag_tickTime + _ttl]
];

missionNamespace setVariable ["rav_intel_contacts", _contacts];
true
