/*
    Adds or refreshes an intelligence contact.
    Existing calls using the original seven arguments remain compatible.
    Sensor reports may supply observer side, category, source count and error.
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
    ["_observerSide", sideUnknown, [west]],
    ["_category", "UNKNOWN", [""]],
    ["_sourceCount", 1, [0]],
    ["_errorMargin", 1000, [0]],
    ["_types", [], [[]]]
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
_sourceCount = floor ((_sourceCount max 1) min 100);
_errorMargin = (_errorMargin max 0) min 10000;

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
    ["category", _category],
    ["sourceCount", _sourceCount],
    ["errorMargin", _errorMargin],
    ["types", +_types],
    ["reportedAt", diag_tickTime],
    ["expiresAt", diag_tickTime + _ttl]
];

missionNamespace setVariable ["rav_intel_contacts", _contacts];
true
