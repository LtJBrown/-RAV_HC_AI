# Combat Platform Intelligence — 2.1.0

## Purpose

RAV 2.1.0 adds config-driven profiling for registered combat-support vehicles. It reports what the selected local weapon turret actually has available; it does not infer a vehicle's capability from its class name or a user-supplied role label alone.

## Functions

### `rav_fnc_analyzeCombatPlatform`

```sqf
private _profile = [vehicle tankCrewLeader] call rav_fnc_analyzeCombatPlatform;
```

The returned HashMap contains:

- `valid`, `reason`, `vehicleClass`, and `displayName`.
- `turretProfiles`: turret path, turret locality, weapon classes, loaded magazines, ammo counts, operator and capability flags.
- `weaponOperator`, `operatorTurretPath`, `operatorRole`, `operatorWeapons`, and `operatorAmmoProfiles` for the best local AI operator associated with a weapon turret.
- `weaponCount`, `loadedMagazineCount`, `loadedRounds`, `hasWeapons`, `hasAmmo`, and `hasUsableOperator`.
- `canEngageInfantry`, `canEngageVehicles`, `canEngageArmor`, and `canEngageAir` derived from the selected operator turret's loaded ammunition.
- `ammoUsageFlagsKnown` and `unknownAmmoProfiles`, so missing modded-ammo config fields remain visible rather than being silently guessed.

The analyzer uses `fullCrew`, `allTurrets`, `weaponsTurret`, `magazinesAllTurrets`, and `turretLocal`. Magazine classes are resolved through `CfgMagazines.ammo` into `CfgAmmo`; the AI usage flags are read from the ammo config.

### `rav_fnc_assessCombatAssetReadiness`

```sqf
private _assets = missionNamespace getVariable ["rav_combat_assets", createHashMap];
private _asset = _assets get "BLUFOR_TANK_1";
private _readiness = [_asset] call rav_fnc_assessCombatAssetReadiness;
```

Readiness separates `canDeploy` from `canEngage`:

- Deployment requires a server-local AI group, living local crew, an operational vehicle, minimum fuel, and survivable damage.
- Engagement additionally requires a local AI weapon operator in a local weapon turret, at least one usable weapon with loaded ammunition on that operator's own turret, sufficient fuel, and acceptable damage.
- Where the loaded magazines all declare `aiAmmoUsageFlags`, the selected support role must have a compatible ammo capability. If one or more loaded magazine profiles do not expose non-zero usage flags, compatibility is marked unknown and the modded platform is not rejected solely because its config is incomplete.

Readiness is read-only. It does not issue weapon orders or change inventory.

## Compatibility notes

- The platform scanner profiles vehicle turret magazines. Aircraft pylon stores are not included in this milestone.
- `aiAmmoUsageFlags` is a config hint to AI ammo purpose. The result is a capability estimate, not a guarantee of penetration, range, lock, hit probability, or target destruction.
- Modded ammo may omit AI usage flags. The profile reports this as unknown instead of inferring capabilities from classname strings.
- Turret ownership is checked independently; a local vehicle does not imply every turret is local.
- Weapon profiles are tied to the selected operator's turret. Weapons mounted on another crew position are not treated as that operator's available weapon set.

## Test

Set a server-local AI-only crew group:

```sqf
rav_test_platform_group = group tankCrewLeader;
rav_test_platform_role = "ARMOR";
[] execVM "tests\\platform_intelligence_smoke.sqf";
```

The test registers and unregisters the asset, reads platform and readiness data, and checks that any `canEngage` result has a local operator in the selected vehicle, a turret path, and loaded ammunition. It does not enable live fire.

## Engagement cleanup restoration

The 2.1.0 patch also restores `rav_fnc_clearCombatSupportEngagement`, a source file referenced by the live support execution and release pipeline but absent from the live repository tree. It clears local operator watch focus, sends a local vehicle `CEASE FIRE` command, and puts the local group in `YELLOW` combat mode. Normal release handling restores the registered asset's saved posture afterward.
