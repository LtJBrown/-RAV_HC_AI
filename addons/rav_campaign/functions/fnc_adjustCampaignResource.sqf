/*
    Adjust one side's strategic resource ledger.
    [_resourceName, _delta, _reason] call rav_fnc_adjustCampaignResource
    Values are abstract campaign resources; they do not create physical cargo.
*/
if (!isServer) exitWith {false};
params [
    ["_resource", "", [""]],
    ["_delta", 0, [0]],
    ["_reason", "MISSION", [""]]
];
_resource = toUpper _resource;
if (_resource isEqualTo "" || {_resource in ["__PROTO__", "SIDECONSOLE"]}) exitWith {false};
private _ledger = missionNamespace getVariable ["rav_campaign_resources", createHashMap];
private _current = _ledger getOrDefault [_resource, 0];
if !(_current isEqualType 0) exitWith {false};
private _next = (_current + _delta) max 0;
_ledger set [_resource, _next];
missionNamespace setVariable ["rav_campaign_resources", _ledger];
[_resource, "RESOURCE", _reason, _delta, []] call rav_fnc_recordCampaignEvent;
true
