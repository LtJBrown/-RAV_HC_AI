/*
    Removes an objective by its unique ID. Server only.
*/
if (!isServer) exitWith { false };
params [["_id", "", [""]]];
if (_id isEqualTo "") exitWith { false };

private _objectives = missionNamespace getVariable ["rav_objectives", []];
private _before = count _objectives;
_objectives = _objectives select { !((_x getOrDefault ["id", ""]) isEqualTo _id) };
missionNamespace setVariable ["rav_objectives", _objectives];

(count _objectives) < _before
