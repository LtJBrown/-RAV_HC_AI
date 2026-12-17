/*
    Recreate an opted-in missing live vehicle and restore its serializable state.
    [_manifestRow, _existingObject] call rav_fnc_restoreCampaignAssetState
    Returns [object, spawned, status]. Destroyed assets are never resurrected.
*/
if (!isServer) exitWith {[objNull, false, "NOT_SERVER"]};
params [
    ["_row", [], [[]]],
    ["_existingObject", objNull, [objNull, grpNull]]
];
private _id = _row param [0, "", [""]];
private _kind = _row param [1, "OBJECT", [""]];
private _class = _row param [2, "", [""]];
private _sideText = _row param [3, "UNKNOWN", [""]];
private _autoRespawn = _row param [4, false, [true]];
private _state = _row param [5, [], [[]]];
private _metadata = _row param [6, [], [[]]];
if (_id isEqualTo "" || {_class isEqualTo ""} || {count _state < 1}) exitWith {[_existingObject, false, "INVALID_STATE"]};
private _side = switch (toUpper _sideText) do {
    case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {sideUnknown};
};
private _stateType = _state param [0, "", [""]];
if (_stateType isEqualTo "GROUP") exitWith {
    if (isNull _existingObject || {!(_existingObject isEqualType grpNull)}) then {
        [grpNull, false, "MISSING_GROUP"]
    } else {
        private _group = _existingObject;
        _group setBehaviourStrong (_state param [2, "AWARE"]);
        _group setCombatMode (_state param [3, "YELLOW"]);
        _group setSpeedMode (_state param [4, "NORMAL"]);
        _group setFormation (_state param [5, "WEDGE"]);
        private _oldWaypoints = waypoints _group;
        for "_i" from ((count _oldWaypoints) - 1) to 0 step -1 do {
            deleteWaypoint [_group, _i];
        };
        {
            _x params ["_wpPosition", "_wpType", "_wpRadius", "_wpBehaviour", "_wpCombat", "_wpSpeed", "_wpFormation", "_wpTimeout", "_wpDescription"];
            if (count _wpPosition >= 2) then {
                private _wp = _group addWaypoint [_wpPosition, 0];
                _wp setWaypointType _wpType;
                _wp setWaypointCompletionRadius _wpRadius;
                _wp setWaypointBehaviour _wpBehaviour;
                _wp setWaypointCombatMode _wpCombat;
                _wp setWaypointSpeed _wpSpeed;
                _wp setWaypointFormation _wpFormation;
                _wp setWaypointTimeout _wpTimeout;
                _wp setWaypointDescription _wpDescription;
            };
        } forEach (_state param [7, [], [[]]]);
        private _wpCount = count (waypoints _group);
        private _current = _state param [6, 0, [0]];
        if (_wpCount > 0) then {_group setCurrentWaypoint [_group, (_current max 0) min (_wpCount - 1)];};
        [_group, false, "RESTORED_GROUP"]
    }
};
if (count _state < 11) exitWith {[_existingObject, false, "INVALID_OBJECT_STATE"]};
private _position = _state param [1, [], [[]]];
private _savedAlive = _state param [5, false, [true]];
private _spawned = false;
private _object = _existingObject;
if (!isNull _object && {_savedAlive} && {!alive _object} && {_autoRespawn}) then {
    deleteVehicle _object;
    _object = objNull;
};

if (isNull _object) then {
    private _classConfig = configFile >> "CfgVehicles" >> _class;
    private _cursor = _classConfig;
    private _isVehicleClass = false;
    while {isClass _cursor} do {
        if ((configName _cursor) in ["LandVehicle", "Air", "Ship", "StaticWeapon"]) exitWith {_isVehicleClass = true;};
        _cursor = inheritsFrom _cursor;
    };
    private _mayRecreate = _savedAlive || {_kind isEqualTo "AIRCRAFT_WRECK"};
    if (_autoRespawn && {_mayRecreate} && {_isVehicleClass} && {count _position >= 2}) then {
        _object = createVehicle [_class, _position, [], 0, "CAN_COLLIDE"];
        _spawned = !isNull _object;
    };
};

if (isNull _object) exitWith {[_object, false, if (_savedAlive) then {"MISSING"} else {"DESTROYED"}]};
_object setVariable ["rav_campaign_persistent_id", _id, true];
if (count _position >= 2) then {_object setPosATL _position;};
_object setDir (_state param [2, getDir _object, [0]]);
_object setVectorDirAndUp [
    _state param [3, vectorDir _object, [[]]],
    _state param [4, vectorUp _object, [[]]]
];
if (!_savedAlive) exitWith {
    if (alive _object) then {_object setDamage 1;};
    [_object, _spawned, "DESTROYED"]
};
if (_object isKindOf "AllVehicles") then {
    private _savedFuel = _state param [7, fuel _object, [0]];
    if (_savedFuel >= 0) then {_object setFuel (_savedFuel max 0 min 1);};
};
private _savedDamage = ((_state param [6, damage _object, [0]]) max 0) min 0.99;
_object setDamage _savedDamage;
if (_object isKindOf "AllVehicles") then {
    {
        _x params ["_hitPoint", "_hitDamage"];
        _object setHitPointDamage [_hitPoint, (_hitDamage max 0) min 0.99];
    } forEach (_state param [8, [], [[]]]);
};

private _crewData = _state param [9, [], [[]]];
private _groupData = _state param [10, [], [[]]];
private _crewGroup = grpNull;
private _currentCrew = if (_object isKindOf "AllVehicles") then {(crew _object) select {alive _x && {!isPlayer _x}}} else {[]};
private _playerCrew = if (_object isKindOf "AllVehicles") then {{isPlayer _x} count (crew _object)} else {0};
if (count _currentCrew > 0) then {_crewGroup = group (_currentCrew select 0);};
if (_object isKindOf "AllVehicles" && {count _crewData > 0} && {count _currentCrew isEqualTo 0} && {_playerCrew isEqualTo 0} && {_side in [west, east, resistance]}) then {
    _crewGroup = createGroup [_side, true];
};
{
    _x params ["_unitClass", "_loadout", "_unitDamage", "_skill", "_rank", "_role", "_cargoIndex", "_turretPath"];
    private _existing = objNull;
    private _crewRowsNow = fullCrew [_object, "", true];
    private _seatIndex = _crewRowsNow findIf {
        private _seatUnit = _x param [0, objNull];
        !isNull _seatUnit && {alive _seatUnit} && {!isPlayer _seatUnit} && {
            (_x param [1, ""]) isEqualTo _role &&
            {(_x param [2, -1]) isEqualTo _cargoIndex} &&
            {(_x param [3, []]) isEqualTo _turretPath}
        }
    };
    if (_seatIndex >= 0) then {_existing = (_crewRowsNow select _seatIndex) select 0;};
    private _seatOccupiedByPlayer = (_crewRowsNow findIf {
        private _seatUnit = _x param [0, objNull];
        !isNull _seatUnit && {alive _seatUnit} && {isPlayer _seatUnit} && {
            (_x param [1, ""]) isEqualTo _role &&
            {(_x param [2, -1]) isEqualTo _cargoIndex} &&
            {(_x param [3, []]) isEqualTo _turretPath}
        }
    }) >= 0;
    if (!isNull _existing) then {
        _existing setUnitLoadout _loadout;
        _existing setSkill (_skill max 0 min 1);
        _existing setRank _rank;
        _existing setDamage ((_unitDamage max 0) min 0.99);
    } else {
        if (!_seatOccupiedByPlayer && {!isNull _crewGroup} && {isClass (configFile >> "CfgVehicles" >> _unitClass)}) then {
            private _unit = _crewGroup createUnit [_unitClass, getPosATL _object, [], 0, "NONE"];
            if (!isNull _unit) then {
                _unit setUnitLoadout _loadout;
                _unit setSkill (_skill max 0 min 1);
                _unit setRank _rank;
                _unit setDamage ((_unitDamage max 0) min 0.99);
                switch (toLower _role) do {
                    case "driver": {_unit moveInDriver _object;};
                    case "cargo": {if (_cargoIndex >= 0) then {_unit moveInCargo [_object, _cargoIndex]} else {_unit moveInCargo _object};};
                    default {_unit moveInTurret [_object, _turretPath];};
                };
            };
        };
    };
} forEach _crewData;

if (isNull _crewGroup && {_object isKindOf "AllVehicles"} && {count (crew _object) > 0}) then {_crewGroup = group ((crew _object) select 0);};
if (!isNull _crewGroup && {count _groupData >= 7}) then {
    _crewGroup setBehaviourStrong (_groupData param [1, "AWARE"]);
    _crewGroup setCombatMode (_groupData param [2, "YELLOW"]);
    _crewGroup setSpeedMode (_groupData param [3, "NORMAL"]);
    _crewGroup setFormation (_groupData param [4, "WEDGE"]);
    private _oldCrewWaypoints = waypoints _crewGroup;
    for "_i" from ((count _oldCrewWaypoints) - 1) to 0 step -1 do {
        deleteWaypoint [_crewGroup, _i];
    };
    {
        _x params ["_wpPosition", "_wpType", "_wpRadius", "_wpBehaviour", "_wpCombat", "_wpSpeed", "_wpFormation", "_wpTimeout", "_wpDescription"];
        if (count _wpPosition >= 2) then {
            private _wp = _crewGroup addWaypoint [_wpPosition, 0];
            _wp setWaypointType _wpType;
            _wp setWaypointCompletionRadius _wpRadius;
            _wp setWaypointBehaviour _wpBehaviour;
            _wp setWaypointCombatMode _wpCombat;
            _wp setWaypointSpeed _wpSpeed;
            _wp setWaypointFormation _wpFormation;
            _wp setWaypointTimeout _wpTimeout;
            _wp setWaypointDescription _wpDescription;
        };
    } forEach (_groupData select 6);
    private _currentWaypoint = _groupData param [5, 0, [0]];
    private _waypointCount = count (waypoints _crewGroup);
    if (_waypointCount > 0) then {
        _crewGroup setCurrentWaypoint [_crewGroup, (_currentWaypoint max 0) min (_waypointCount - 1)];
    };
};
[_object, _spawned, if (_spawned) then {"RESPAWNED"} else {"RESTORED"}]
