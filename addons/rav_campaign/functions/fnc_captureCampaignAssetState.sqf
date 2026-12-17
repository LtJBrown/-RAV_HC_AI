/*
    Capture a serializable state image for one registered campaign asset.
    Object/group references and code are deliberately excluded from the snapshot.
*/
if (!isServer) exitWith {[]};
params [["_asset", createHashMap, [createHashMap]]];
if (count _asset isEqualTo 0) exitWith {[]};
private _object = _asset getOrDefault ["object", objNull];
if (isNull _object) exitWith {[]};

if (_object isEqualType grpNull) exitWith {
    private _group = _object;
    private _waypointData = [];
    {
        _waypointData pushBack [
            waypointPosition [_group, _forEachIndex],
            waypointType [_group, _forEachIndex],
            waypointCompletionRadius [_group, _forEachIndex],
            waypointBehaviour [_group, _forEachIndex],
            waypointCombatMode [_group, _forEachIndex],
            waypointSpeed [_group, _forEachIndex],
            waypointFormation [_group, _forEachIndex],
            waypointTimeout [_group, _forEachIndex],
            waypointDescription [_group, _forEachIndex]
        ];
    } forEach waypoints _group;
    [
        "GROUP", str (side _group), behaviour (leader _group), combatMode _group,
        speedMode _group, formation _group, currentWaypoint _group, _waypointData
    ]
};

private _isVehicle = _object isKindOf "AllVehicles";
private _hitPointData = [];
private _hitPoints = if (_isVehicle) then {getAllHitPointsDamage _object} else {[]};
if (count _hitPoints >= 3) then {
    private _names = _hitPoints select 0;
    private _damages = _hitPoints select 2;
    for "_i" from 0 to ((count _names) - 1) do {
        _hitPointData pushBack [_names select _i, _damages param [_i, 0]];
    };
};

private _crewData = [];
private _groupData = [];
private _crewRows = if (_isVehicle) then {fullCrew [_object, "", true]} else {[]};
private _crewGroup = grpNull;
{
    private _unit = _x param [0, objNull];
    if (!isNull _unit && {alive _unit} && {!isPlayer _unit}) then {
        if (isNull _crewGroup) then {_crewGroup = group _unit;};
        _crewData pushBack [
            typeOf _unit,
            getUnitLoadout _unit,
            damage _unit,
            skill _unit,
            rank _unit,
            _x param [1, "cargo"],
            _x param [2, -1],
            _x param [3, []]
        ];
    };
} forEach _crewRows;

if (!isNull _crewGroup) then {
    private _waypointData = [];
    {
        _waypointData pushBack [
            waypointPosition [_crewGroup, _forEachIndex],
            waypointType [_crewGroup, _forEachIndex],
            waypointCompletionRadius [_crewGroup, _forEachIndex],
            waypointBehaviour [_crewGroup, _forEachIndex],
            waypointCombatMode [_crewGroup, _forEachIndex],
            waypointSpeed [_crewGroup, _forEachIndex],
            waypointFormation [_crewGroup, _forEachIndex],
            waypointTimeout [_crewGroup, _forEachIndex],
            waypointDescription [_crewGroup, _forEachIndex]
        ];
    } forEach waypoints _crewGroup;
    _groupData = [
        str (side _crewGroup), behaviour (leader _crewGroup), combatMode _crewGroup,
        speedMode _crewGroup, formation _crewGroup, currentWaypoint _crewGroup,
        _waypointData
    ];
};

[
    "OBJECT", getPosATL _object, getDir _object, vectorDir _object,
    vectorUp _object, alive _object, damage _object,
    if (_isVehicle) then {fuel _object} else {-1},
    _hitPointData, _crewData, _groupData
]
