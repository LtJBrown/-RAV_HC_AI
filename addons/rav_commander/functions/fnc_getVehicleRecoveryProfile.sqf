/*
    Resolves a vehicle's recovery compatibility from its inherited CfgVehicles
    simulation and optional mission-defined per-class profiles.

    [_vehicleOrClass, "TARGET"|"PLATFORM"] call rav_fnc_getVehicleRecoveryProfile

    Target modes:
      CAR_TOW          Native setTowParent; valid only for CarX targets.
      TRACKED_WINCH    Rope-only winch path; does not call setTowParent.
      CUSTOM_HANDLER   Mission callback performs recovery.
      EXTERNAL         No built-in or configured recovery method.

    Mission profile map:
      rav_vehicle_recovery_profiles = createHashMapFromArray [
        ["MyTrackedTank_Class", createHashMapFromArray [
          ["targetMode", "TRACKED_WINCH"],
          ["platformEligible", true],
          ["ropeLength", 12]
        ]]
      ];

    A class-specific profile takes precedence over a simulation-wide profile
    stored under "simulation:<simulation>". Modded classes inheriting CarX or
    TankX are recognized automatically through their resolved simulation.
*/
if (!isServer) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "SERVER_ONLY"]]
};
params [
    ["_vehicleOrClass", objNull, [objNull, ""]],
    ["_role", "TARGET", [""]]
];
_role = toUpper _role;
if !(_role in ["TARGET", "PLATFORM"]) exitWith {
    createHashMapFromArray [["valid", false], ["reason", "INVALID_PROFILE_ROLE"]]
};

private _class = "";
if (_vehicleOrClass isEqualType "") then {
    _class = _vehicleOrClass;
} else {
    if (isNull _vehicleOrClass) exitWith {
        createHashMapFromArray [["valid", false], ["reason", "NULL_VEHICLE"]]
    };
    _class = typeOf _vehicleOrClass;
};
if (_class isEqualTo "") exitWith {
    createHashMapFromArray [["valid", false], ["reason", "EMPTY_VEHICLE_CLASS"]]
};

private _vehicleConfig = configFile >> "CfgVehicles" >> _class;
private _simulation = if (isClass _vehicleConfig) then {
    toLower getText (_vehicleConfig >> "simulation")
} else {""};
private _profiles = missionNamespace getVariable ["rav_vehicle_recovery_profiles", createHashMap];
if !(_profiles isEqualType createHashMap) then {_profiles = createHashMap};
private _profileSource = "DEFAULT";
private _profile = _profiles getOrDefault [_class, createHashMap];
if (_profile isEqualType createHashMap && {count _profile > 0}) then {
    _profileSource = "CLASS";
} else {
    _profile = createHashMap;
    if (_simulation isNotEqualTo "") then {
        private _simulationProfile = _profiles getOrDefault [format ["simulation:%1", _simulation], createHashMap];
        if (_simulationProfile isEqualType createHashMap && {count _simulationProfile > 0}) then {
            _profile = _simulationProfile;
            _profileSource = "SIMULATION";
        };
    };
};

private _globalHandler = missionNamespace getVariable ["rav_vehicle_recovery_custom_handler", {}];
private _globalHandlerConfigured = !(isNil {missionNamespace getVariable "rav_vehicle_recovery_custom_handler"}) && {_globalHandler isEqualType {}};
private _profileHandler = _profile getOrDefault ["handler", {}];
private _profileHandlerConfigured = ("handler" in (keys _profile)) && {_profileHandler isEqualType {}};
private _handler = if (_profileHandlerConfigured) then {_profileHandler} else {_globalHandler};
private _hasHandler = _profileHandlerConfigured || {_globalHandlerConfigured};
private _configuredTargetMode = _profile getOrDefault ["targetMode", ""];
if !(_configuredTargetMode isEqualType "") then {_configuredTargetMode = ""};
private _targetMode = toUpper _configuredTargetMode;
if (_targetMode isEqualTo "CUSTOM") then {_targetMode = "CUSTOM_HANDLER"};
if (_targetMode isEqualTo "") then {
    _targetMode = switch (_simulation) do {
        case "carx": {"CAR_TOW"};
        case "tankx": {"TRACKED_WINCH"};
        default {if (_hasHandler) then {"CUSTOM_HANDLER"} else {"EXTERNAL"}};
    };
};
if !(_targetMode in ["CAR_TOW", "TRACKED_WINCH", "CUSTOM_HANDLER", "EXTERNAL"]) then {
    _targetMode = "EXTERNAL";
};
private _reason = "PROFILE_RESOLVED";
// Arma's native setTowParent accepts only CarX as the towed target. Never
// attempt it on TankX or an unrecognized custom simulation.
if (_targetMode isEqualTo "CAR_TOW" && {_simulation isNotEqualTo "carx"}) then {
    _targetMode = "EXTERNAL";
    _reason = "NATIVE_TOW_REQUIRES_CARX_TARGET";
};
if (_targetMode isEqualTo "CUSTOM_HANDLER" && {!_hasHandler}) then {
    _targetMode = "EXTERNAL";
    _reason = "CUSTOM_HANDLER_NOT_CONFIGURED";
};

private _platformEligible = _simulation in ["carx", "tankx"];
if ("platformEligible" in (keys _profile)) then {
    private _configuredEligibility = _profile get "platformEligible";
    _platformEligible = _configuredEligibility isEqualType true && {_configuredEligibility};
};
private _ropeLength = _profile getOrDefault ["ropeLength", -1];
if !(_ropeLength isEqualType 0) then {_ropeLength = -1};
if (_ropeLength >= 0) then {_ropeLength = (_ropeLength max 4) min 30};

createHashMapFromArray [
    ["valid", true], ["vehicleClass", _class], ["simulation", _simulation],
    ["role", _role], ["targetMode", _targetMode], ["platformEligible", _platformEligible],
    ["ropeLength", _ropeLength], ["profileSource", _profileSource],
    ["isNonstandardSimulation", !(_simulation in ["carx", "tankx"])],
    ["handler", _handler], ["hasHandler", _hasHandler], ["reason", _reason]
]
