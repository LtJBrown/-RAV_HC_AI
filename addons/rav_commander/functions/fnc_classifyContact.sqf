/*
    Classifies a known hostile entity using its public config inheritance.
    This does not inspect hidden crew, weapons, ammunition, or cargo.
*/
if (!isServer) exitWith { "UNKNOWN" };
params [["_target", objNull, [objNull]]];
if (isNull _target) exitWith { "UNKNOWN" };

if (_target isKindOf "Man") exitWith { "INFANTRY" };
if (_target isKindOf "Air") exitWith { "AIR" };
if (_target isKindOf "Ship") exitWith { "NAVAL" };
if (_target isKindOf "StaticWeapon") exitWith { "STATIC_WEAPON" };
if (_target isKindOf "Tank") exitWith { "ARMORED" };
if (_target isKindOf "LandVehicle") exitWith { "GROUND_VEHICLE" };

"UNKNOWN"
