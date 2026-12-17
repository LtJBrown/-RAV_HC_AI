/* Adds or refreshes an intelligence contact in exactly one observer-side picture. */
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]], ["_side", sideUnknown, [west]], ["_position", [], [[]]],
    ["_strength", 1, [0]], ["_confidence", 0.5, [0]], ["_source", "mission", [""]],
    ["_ttl", 900, [0]], ["_observerSide", sideUnknown, [west]], ["_category", "UNKNOWN", [""]],
    ["_sourceCount", 1, [0]], ["_errorMargin", 1000, [0]], ["_types", [], [[]]]
];

if (_id isEqualTo "" || {!(_side in [west, east, resistance, civilian, sideUnknown])}) exitWith {false};
if !(_observerSide in [west, east, resistance, sideUnknown]) exitWith {false};
if (count _position < 2) exitWith {false};
if !((_position select 0) isEqualType 0 && {(_position select 1) isEqualType 0}) exitWith {false};
if (_strength < 0 || {_ttl < 10}) exitWith {false};

private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _activeInstance = missionNamespace getVariable ["rav_commander_active_instance", ""];
if (count _instances > 0 && {_observerSide isEqualTo sideUnknown}) exitWith {
    ["Rejected unscoped intelligence report '%1'; independent commanders require observerSide.", [_id]] call rav_fnc_log;
    false
};

if (count _instances > 0 && {_activeInstance isEqualTo ""}) exitWith {
    private _instanceId = str _observerSide;
    if (_instanceId in keys _instances && {[_instanceId] call rav_fnc_enterCommanderInstance}) then {
        private _ok = [_id, _side, _position, _strength, _confidence, _source, _ttl, _observerSide, _category, _sourceCount, _errorMargin, _types] call rav_fnc_reportContact;
        [_instanceId] call rav_fnc_exitCommanderInstance;
        _ok
    } else {
        false
    }
};
private _activeRecord = _instances getOrDefault [_activeInstance, createHashMap];
if (_activeInstance isNotEqualTo "" && {count _instances > 0} && {(_activeRecord getOrDefault ["side", sideUnknown]) isNotEqualTo _observerSide}) exitWith {false};

_confidence = (_confidence max 0) min 1;
_strength = _strength max 0;
_ttl = (_ttl max 10) min 86400;
_sourceCount = floor ((_sourceCount max 1) min 100);
_errorMargin = (_errorMargin max 0) min 10000;
private _contacts = missionNamespace getVariable ["rav_intel_contacts", []];
_contacts = _contacts select {!((_x getOrDefault ["id", ""]) isEqualTo _id)};
_contacts pushBack createHashMapFromArray [
    ["id", _id], ["side", _side], ["observerSide", _observerSide], ["position", +_position],
    ["strength", _strength], ["confidence", _confidence], ["source", _source],
    ["category", _category], ["sourceCount", _sourceCount], ["errorMargin", _errorMargin],
    ["types", +_types], ["reportedAt", diag_tickTime], ["expiresAt", diag_tickTime + _ttl]
];
missionNamespace setVariable ["rav_intel_contacts", _contacts];
true
