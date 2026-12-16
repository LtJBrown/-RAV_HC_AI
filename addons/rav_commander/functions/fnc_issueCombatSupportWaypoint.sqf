/*
    Replaces only the RAV combat-support waypoint for a server-local AI group.
    [_group, _position, _role] call rav_fnc_issueCombatSupportWaypoint
    Returns waypoint index or -1.
*/
if (!isServer) exitWith {-1};
params [["_group", grpNull], ["_position", [], [[]]], ["_role", "GENERAL", [""]]];
if (isNull _group || {!local _group} || {count _position < 2} || {{alive _x} count units _group isEqualTo 0} || {{isPlayer _x} count units _group > 0}) exitWith {-1};
[_group, false, -1] call rav_fnc_clearCombatSupportWaypoint;
private _waypoint = _group addWaypoint [_position, 0, -1, "RAV_HC_AI_COMBAT_SUPPORT"];
_waypoint setWaypointType "MOVE";
_waypoint setWaypointCompletionRadius 125;
_waypoint setWaypointBehaviour "AWARE";
_waypoint setWaypointCombatMode "YELLOW";
_waypoint setWaypointSpeed (if (_role isEqualTo "MECHANIZED") then {"NORMAL"} else {"LIMITED"});
_waypoint setWaypointFormation "WEDGE";
_group setCurrentWaypoint _waypoint;
_waypoint select 1
