/*
    Generates support requests from recent, side-scoped hostile intelligence.
    ARMORED -> ANTI_ARMOR; AIR -> ANTI_AIR; GROUND_VEHICLE -> ARMOR.
    Requests are created only when a compatible registered support asset exists.

    [_objectives, _decisions, _contacts] call rav_fnc_generateCombinedArmsRequests
    Returns the number of new automatic requests.
*/
if (!isServer) exitWith {0};
params [
    ["_objectives", [], [[]]],
    ["_decisions", missionNamespace getVariable ["rav_tactical_decisions", createHashMap], [createHashMap]],
    ["_contacts", [], [[]]]
];
private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
if (count _assets isEqualTo 0) exitWith {0};
private _now = diag_tickTime;
private _created = 0;
{
    private _objective = _x;
    private _objectiveId = _objective getOrDefault ["id", ""];
    private _side = _objective getOrDefault ["side", sideUnknown];
    private _decision = _decisions getOrDefault [_objectiveId, createHashMap];
    private _posture = _decision getOrDefault ["posture", "HOLD"];
    if (_objectiveId isNotEqualTo "" && {_posture in ["ATTACK", "DEFEND", "REINFORCE"]} && {(_objective getOrDefault ["status", "active"]) isEqualTo "active"}) then {
        {
            private _contact = _x;
            private _contactSide = _contact getOrDefault ["side", sideUnknown];
            private _observerSide = _contact getOrDefault ["observerSide", sideUnknown];
            private _position = _contact getOrDefault ["position", []];
            private _confidence = ((_contact getOrDefault ["confidence", 0]) max 0) min 1;
            private _expiry = _contact getOrDefault ["expiresAt", 0];
            private _category = _contact getOrDefault ["category", "UNKNOWN"];
            private _distance = if (count _position >= 2) then {_position distance2D (_objective get "position")} else {1e10};
            private _role = switch (_category) do {
                case "ARMORED": {"ANTI_ARMOR"};
                case "AIR": {"ANTI_AIR"};
                case "GROUND_VEHICLE": {"ARMOR"};
                default {""};
            };
            if (
                _role isNotEqualTo "" &&
                {_confidence >= 0.45} &&
                {_expiry > _now} &&
                {_distance <= 4000} &&
                {_contactSide in [west, east, resistance]} &&
                {_contactSide isNotEqualTo _side} &&
                {_observerSide in [_side, sideUnknown]} &&
                {count _position >= 2}
            ) then {
                private _hasCompatibleAsset = (keys _assets) findIf {
                    private _asset = _assets get _x;
                    private _assetRole = _asset getOrDefault ["role", "GENERAL"];
                    (_asset getOrDefault ["side", sideUnknown]) isEqualTo _side &&
                    {(_asset getOrDefault ["status", "UNKNOWN"]) in ["AVAILABLE", "ASSIGNED"]} &&
                    {_assetRole isEqualTo _role || {_assetRole isEqualTo "GENERAL"} || {_role isEqualTo "ARMOR" && {_assetRole isEqualTo "MECHANIZED"}} || {_role isEqualTo "ANTI_ARMOR" && {_assetRole isEqualTo "ARMOR"}}}
                } >= 0;
                if (_hasCompatibleAsset) then {
                    private _contactId = _contact getOrDefault ["id", "TRACK"];
                    private _requestId = format ["AUTO_%1_%2_%3", _objectiveId, _role, _contactId];
                    private _priority = ((_objective getOrDefault ["priority", 50]) + (_confidence * 25) + ((_contact getOrDefault ["strength", 1]) * 2)) min 100;
                    private _requests = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
                    private _wasNew = count (_requests getOrDefault [_requestId, createHashMap]) isEqualTo 0;
                    if ([_requestId, _objectiveId, _role, _position, _contactId, _priority, 1800] call rav_fnc_requestCombatSupport) then {
                        if (_wasNew) then {_created = _created + 1};
                        private _requestMap = missionNamespace getVariable ["rav_combat_support_requests", createHashMap];
                        private _request = _requestMap get _requestId;
                        _request set ["source", "INTELLIGENCE"];
                        _requestMap set [_requestId, _request];
                        missionNamespace setVariable ["rav_combat_support_requests", _requestMap];
                    };
                };
            };
        } forEach _contacts;
    };
} forEach _objectives;
_created
