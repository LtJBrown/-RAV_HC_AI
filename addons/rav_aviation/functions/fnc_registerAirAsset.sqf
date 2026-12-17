/*
    Register an existing AI-controlled aircraft.
    [_id, _vehicle, _role, _priority, _capacity, _minimumFuel] call rav_fnc_registerAirAsset
*/
if (!isServer) exitWith {false};
params [
    ["_id", "", [""]],
    ["_vehicle", objNull, [objNull]],
    ["_role", "MULTI", [""]],
    ["_priority", 50, [0]],
    ["_capacity", -1, [0]],
    ["_minimumFuel", 0.25, [0]]
];
_role = toUpper _role;
if (_id isEqualTo "" || {isNull _vehicle} || {!alive _vehicle} || {!local _vehicle}) exitWith {false};
if !(_vehicle isKindOf "Air") exitWith {false};
if !(_role in ["MULTI", "TRANSPORT", "CASEVAC", "CAS", "ISR", "CAP", "RECOVERY"]) exitWith {false};
private _crew = (crew _vehicle) select {alive _x && {!isPlayer _x}};
if (count _crew isEqualTo 0) exitWith {false};
private _crewGroup = group (_crew select 0);
if (isNull _crewGroup || {!local _crewGroup}) exitWith {false};
if ({side group _x isNotEqualTo side _crewGroup} count _crew > 0) exitWith {false};
private _side = side _crewGroup;
if !(_side in [west, east, resistance]) exitWith {false};
if (fuel _vehicle < ((_minimumFuel max 0.05) min 0.9)) exitWith {false};

private _assets = missionNamespace getVariable ["rav_air_assets", createHashMap];
if (count (_assets getOrDefault [_id, createHashMap]) > 0) exitWith {false};
if ((keys _assets) findIf {
    ((_assets get _x) getOrDefault ["vehicle", objNull]) isEqualTo _vehicle
} >= 0) exitWith {false};

private _actualCapacity = _capacity;
if (_actualCapacity <= 0) then {
    _actualCapacity = getNumber (configFile >> "CfgVehicles" >> typeOf _vehicle >> "transportSoldier");
    if (_actualCapacity <= 0) then {
        _actualCapacity = {(_x select 1) isEqualTo "cargo"} count (fullCrew [_vehicle, "", true]);
    };
};
_assets set [_id, createHashMapFromArray [
    ["id", _id], ["vehicle", _vehicle], ["crewGroup", _crewGroup],
    ["side", _side], ["role", _role], ["priority", (_priority max 0) min 100],
    ["capacity", _actualCapacity max 0], ["minimumFuel", (_minimumFuel max 0.05) min 0.9],
    ["status", "AVAILABLE"], ["missionId", ""],
    ["homePosition", getPosATL _vehicle], ["homeDirection", getDir _vehicle],
    ["registeredAt", diag_tickTime], ["lastMissionAt", 0],
    ["missionsCompleted", 0], ["missionsFailed", 0]
]];
_vehicle setVariable ["rav_air_asset_id", _id, true];
_vehicle setVariable ["rav_air_asset_status", "AVAILABLE", true];
missionNamespace setVariable ["rav_air_assets", _assets];

// Campaign persistence records the aircraft by the same stable mission ID.
if (isClass (configFile >> "CfgPatches" >> "rav_campaign")) then {
    [_id, "AIRCRAFT", _vehicle, true, [_role, _priority, _actualCapacity, _minimumFuel]] call rav_fnc_registerPersistentAsset;
};

// Killed is local to the registered server-local aircraft. Keep the actual
// destroyed airframe as a salvageable wreck and mark the flight asset LOST.
if (isNil {_vehicle getVariable "rav_air_killed_eh"}) then {
    private _killedEH = _vehicle addEventHandler ["Killed", {
        params ["_wreck"];
        if (isServer) then {
            private _assetId = _wreck getVariable ["rav_air_asset_id", ""];
            private _airAssetsNow = missionNamespace getVariable ["rav_air_assets", createHashMap];
            private _assetNow = _airAssetsNow getOrDefault [_assetId, createHashMap];
            if (count _assetNow > 0) then {
                _assetNow set ["status", "LOST"];
                _assetNow set ["missionId", ""];
                _airAssetsNow set [_assetId, _assetNow];
                missionNamespace setVariable ["rav_air_assets", _airAssetsNow];
                [format ["%1_WRECK", _assetId], _wreck, _assetNow getOrDefault ["side", sideUnknown], _assetId]
                    call rav_fnc_registerAircraftWreck;
            };
        };
    }];
    _vehicle setVariable ["rav_air_killed_eh", _killedEH];
};
true
