/*
    Create counter-battery requests only from fresh, observer-side ARTILLERY
    contacts produced by AI_SENSOR or explicitly reported with equivalent confidence.
    No live hostile position is queried.
*/
if (!isServer) exitWith {0};
params [["_contacts", [], [[]]]];
if !(missionNamespace getVariable ["rav_counter_battery_enabled", false]) exitWith {0};
private _activeId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_activeId, createHashMap];
private _side = _instance getOrDefault ["side", sideUnknown];
if (_side isEqualTo sideUnknown) exitWith {0};

private _created = 0;
{
    private _contact = _x;
    private _id = _contact getOrDefault ["id", ""];
    private _age = diag_tickTime - (_contact getOrDefault ["reportedAt", 0]);
    private _observer = _contact getOrDefault ["observerSide", sideUnknown];
    private _targetSide = _contact getOrDefault ["side", sideUnknown];
    if (
        _id isNotEqualTo "" &&
        {(_contact getOrDefault ["category", ""]) isEqualTo "ARTILLERY"} &&
        {(_contact getOrDefault ["source", ""]) isEqualTo "AI_SENSOR"} &&
        {_observer isEqualTo _side} &&
        {_targetSide in [west, east, resistance]} &&
        {_targetSide isNotEqualTo _side} &&
        {_age <= 90} &&
        {(_contact getOrDefault ["confidence", 0]) >= 0.55} &&
        {(_contact getOrDefault ["errorMargin", 99999]) <= 300}
    ) then {
        private _requestId = format ["RAV_CB_%1_%2", _activeId, _id];
        private _missions = missionNamespace getVariable ["rav_fire_missions", createHashMap];
        private _existing = _missions getOrDefault [_requestId, createHashMap];
        if (count _existing isEqualTo 0) then {
            if ([
                _requestId, _contact get "position", "", 3, 90, 180,
                _id, 350, missionNamespace getVariable ["rav_counter_battery_requires_approval", true]
            ] call rav_fnc_requestFireMission) then {
                _created = _created + 1;
            };
        };
    };
} forEach _contacts;
_created
