# Combat Target Prioritization & Ammunition Conservation — 2.2.0

## Summary

RAV 2.2.0 adds per-target turret selection, role-aware target ranking, configurable ammunition reserves, and activation of the direct-fire execution phase from the commander cycle.

## New functions

### `rav_fnc_selectCombatTurret`

```sqf
private _platform = [vehicle tankCrewLeader] call rav_fnc_analyzeCombatPlatform;
private _selection = [_platform, "ANTI_ARMOR", "ARMORED"] call rav_fnc_selectCombatTurret;
```

Selects the best local turret/operator profile for a role and target category. Known compatible loaded ammunition outranks unclassified modded ammunition. Known-incompatible ammunition is not selected. When the platform profile contains only unclassified ammunition, the function returns `UNKNOWN_FALLBACK` rather than guessing from weapon or magazine classnames.

### `rav_fnc_scoreCombatSupportTarget`

```sqf
private _priority = [
    _knownTarget,
    _validatedTargetAssessment,
    _freshSensorContact,
    _supportRequest,
    "ANTI_ARMOR"
] call rav_fnc_scoreCombatSupportTarget;
```

Ranks a target only after the caller has validated hostility, operator knowledge, visibility, range, and role/category compatibility. The score combines role suitability, contact confidence/strength, AI knowledge, visibility, range, approximate target value, and distance to the supported objective. It does not acquire targets or issue weapon commands.

## Turret and ammunition behavior

- The target's classified category is used to select a compatible turret from the already analyzed platform profile.
- The selected operator must be alive, local, AI-controlled, and associated with a local turret that has a weapon and loaded compatible or explicitly unclassified ammunition.
- Known compatible ammunition is preferred over larger stores of unclassified ammunition.
- Known-incompatible ammo is rejected for the target category.
- Unclassified modded ammo remains a fallback, and is explicitly labeled `UNKNOWN_FALLBACK`.
- Readiness and target validation remain separate from weapon execution.

## Ammunition reserve configuration

By default, RAV preserves the following number of eligible rounds on the selected turret:

| Asset role | Reserve rounds |
|---|---:|
| ANTI_AIR | 2 |
| ANTI_ARMOR | 2 |
| ARMOR | 5 |
| MECHANIZED | 8 |
| GENERAL | 1 |

A mission can override the role defaults on the server:

```sqf
missionNamespace setVariable ["rav_combat_ammo_reserve_rounds", createHashMapFromArray [
    ["ANTI_AIR", 4],
    ["ANTI_ARMOR", 3],
    ["ARMOR", 8],
    ["MECHANIZED", 12],
    ["GENERAL", 2]
]];
```

A specific registered asset can override its role default using the new optional sixth registration argument:

```sqf
["BLUFOR_TANK_1", group tankCrewLeader, "ARMOR", 70, 2500, 10] call rav_fnc_registerCombatAsset;
```

Omitting the sixth argument or passing `-1` uses the mission role default. The reserve is a hold threshold, not a promise that an AI will fire a specific number of rounds. `setVehicleAmmo`, magazine consumption, modded ammunition behavior, and turret AI may affect actual remaining rounds between commander cycles.

### Emergency reserve override

RAV may cross the configured reserve when a target is already within 700 m of the supported objective. Anti-air requests may also cross the reserve for a high-confidence air target within 1,200 m. Overrides are counted in `emergencyReserveOverrides`.

## Commander integration

The server commander now calls `rav_fnc_executeCombatSupport` after `rav_fnc_processCombatSupport`, so only assets that have reached `ON_STATION` can receive fire orders in that cycle. The returned statistics are stored in `rav_core_state` under `combatExecutionState`.

The phase remains bounded to three newly issued direct-fire orders per commander cycle. Existing target validation, freshness, local operator knowledge, current VIEW visibility, range, release cleanup, and the mission live-fire switch remain required.

## Smoke test

Configure a server-local AI-only vehicle crew group:

```sqf
rav_test_platform_group = group tankCrewLeader;
rav_test_platform_role = "ANTI_ARMOR";
rav_test_platform_target = enemyTank; // optional, used for target-score checks
[] execVM "tests\\combat_target_prioritization_smoke.sqf";
```

The test exercises synthetic turret profiles (known-compatible preference, incompatible rejection, unknown-ammo fallback), actual platform selection, optional role-score checks, and the execution function's no-fire path. It never enables live fire.

## Limitations

- The ammo profile is config-driven and remains an estimate. AI ammo-usage flags do not guarantee penetration, lock, effective range, or hit probability.
- Aircraft pylon stores and weapon-specific ballistic/firing-solution modeling are not included.
- The emergency override is a distance/confidence heuristic, not a tactical judgement that a particular shot is certain to succeed.
- Modded platforms must be validated in-game, especially vehicles with nested turrets, unusual commander/gunner seat arrangements, custom magazine loading, or scripted weapons.
- This is source-level integration. Addon Builder compilation and dedicated-server runtime testing remain required.
