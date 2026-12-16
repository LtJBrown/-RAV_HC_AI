/*
    Automatically creates conservative reinforcement requests from commander
    assessments. Requests are deduplicated per objective and use registered
    reserves only; this function never spawns units.
    [_objectives, _assessments] call rav_fnc_generateReinforcementNeeds
*/
if (!isServer) exitWith {0};
params [["_objectives", [], [[]]], ["_assessments", createHashMap, [createHashMap]]];
private _requests = missionNamespace getVariable ["rav_reinforcement_requests", createHashMap];
private _now = diag_tickTime;
private _created = 0;
{
    private _objective = _x;
    private _id = _objective getOrDefault ["id", ""];
    private _side = _objective getOrDefault ["side", sideUnknown];
    private _assessment = _assessments getOrDefault [_id, createHashMap];
    private _threat = _assessment getOrDefault ["threatScore", 0];
    private _defense = _assessment getOrDefault ["defenseScore", 0];
    private _ratio = _assessment getOrDefault ["forceRatio", 99];
    private _priority = _objective getOrDefault ["priority", 50];
    private _needsHelp = _threat >= 2 && {_ratio < 0.85} && {_side in [west,east,resistance]};
    if (_needsHelp && {!(_id isEqualTo "")}) then {
        private _requestId = format ["RAV_AUTO_%1", _id];
        private _existing = _requests getOrDefault [_requestId, createHashMap];
        private _status = _existing getOrDefault ["status", "NONE"];
        private _cooldownUntil = _existing getOrDefault ["autoCooldownUntil", 0];
        private _active = _status in ["OPEN","PARTIAL","QUEUED","DISPATCHING"];
        if (!_active && {_now >= _cooldownUntil}) then {
            private _groupsNeeded = if (_ratio < 0.35) then {3} else {if (_ratio < 0.6) then {2} else {1}};
            private _requestPriority = ((_priority max 0) min 100) + ((_threat - _defense) max 0) * 2;
            private _ok = [_requestId,_id,_side,(_requestPriority min 100),"GENERAL",_groupsNeeded,900] call rav_fnc_requestReinforcements;
            if (_ok) then {
                _requests = missionNamespace getVariable ["rav_reinforcement_requests", createHashMap];
                private _updated = _requests getOrDefault [_requestId, createHashMap];
                _updated set ["automatic", true];
                _updated set ["autoCooldownUntil", _now + 300];
                _requests set [_requestId,_updated];
                _created = _created + 1;
            };
        };
    };
} forEach _objectives;
missionNamespace setVariable ["rav_reinforcement_requests",_requests];
_created
