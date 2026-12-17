/*
    Append a bounded side-local campaign event.
    [_type, _subject, _value, _positionATL] call rav_fnc_recordCampaignEvent
*/
if (!isServer) exitWith {false};
params [
    ["_type", "", [""]],
    ["_subject", "", [""]],
    ["_value", 0, [0, ""]],
    ["_position", [], [[]]]
];
if (_type isEqualTo "") exitWith {false};
private _events = missionNamespace getVariable ["rav_campaign_events", []];
_events pushBack [diag_tickTime, _type, _subject, _value, +_position];
while {count _events > 500} do {_events deleteAt 0;};
missionNamespace setVariable ["rav_campaign_events", _events];
true
