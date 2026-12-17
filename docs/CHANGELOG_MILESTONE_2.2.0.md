# RAV_HC_AI 2.2.0 — Target Prioritization & Ammunition Conservation

## Added
- `rav_fnc_selectCombatTurret`: select a local turret/operator with ammunition compatible with a target category.
- `rav_fnc_scoreCombatSupportTarget`: role-aware target scoring using confidence, observed strength, operator knowledge, visibility, range, approximate target value, and supported-objective proximity.
- Per-asset ammunition reserve support as the optional sixth argument to `rav_fnc_registerCombatAsset`.
- Mission-wide role ammunition reserve overrides via `rav_combat_ammo_reserve_rounds`.
- Emergency reserve overrides for close threats to the supported objective and high-confidence nearby air threats.
- Target prioritization smoke test with no-fire behavior.

## Changed
- Readiness now uses the best role-compatible turret instead of the platform analyzer's generic best operator turret.
- Direct-fire execution selects a turret for each observed target category, ranks candidates by role and objective threat, and conserves eligible ammunition.
- `rav_fnc_runCommander` now calls `rav_fnc_executeCombatSupport` after support asset movement is processed. Previously, the commander pipeline did not invoke the direct-fire execution function.
- Combat execution metrics are published in `rav_core_state.combatExecutionState`.
- Core/mod version metadata is updated to 2.2.0.

## Validation status
- Static source/config checks and patch manifest/ZIP integrity checks completed.
- Addon Builder compilation not performed.
- Arma turret, weapon, and multiplayer runtime tests not performed.
