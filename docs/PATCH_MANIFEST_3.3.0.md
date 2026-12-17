# Patch Manifest — 3.3.0

### New files
- `addons/rav_commander/functions/fnc_cloneCommanderValue.sqf`
- `addons/rav_commander/functions/fnc_isCommanderGlobalVariable.sqf`
- `addons/rav_commander/functions/fnc_filterCommanderState.sqf`
- `addons/rav_commander/functions/fnc_initCommanderInstances.sqf`
- `addons/rav_commander/functions/fnc_enterCommanderInstance.sqf`
- `addons/rav_commander/functions/fnc_exitCommanderInstance.sqf`
- `addons/rav_commander/functions/fnc_runCommanderInstance.sqf`
- `addons/rav_commander/functions/fnc_withCommanderInstance.sqf`
- `addons/rav_commander/functions/fnc_runAllCommanders.sqf`
- `tests/independent_commander_smoke.sqf`
- `docs/INDEPENDENT_COMMANDERS_3.3.0.md`

### Updated files
- `addons/rav_commander/config.cpp`
- `addons/rav_core/XEH_preInit.sqf`
- `addons/rav_core/functions/fnc_preInit.sqf`
- `addons/rav_core/functions/fnc_serverLoop.sqf`
- `addons/rav_core/functions/fnc_collectSnapshot.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `addons/rav_commander/functions/fnc_registerObjective.sqf`
- `addons/rav_commander/functions/fnc_unregisterObjective.sqf`
- `addons/rav_commander/functions/fnc_reportContact.sqf`
- `addons/rav_commander/functions/fnc_registerCombatAsset.sqf`
- `addons/rav_commander/functions/fnc_registerVehicleRecoveryAsset.sqf`
- `addons/rav_reinforcements/functions/fnc_registerReserve.sqf`
- `addons/rav_transport/functions/fnc_registerTransport.sqf`
- `addons/rav_logistics/functions/fnc_registerSupplyPoint.sqf`
- `addons/rav_editor/config.cpp`
- `addons/rav_editor/functions/fnc_applyEditorModule.sqf`
- `addons/rav_editor/functions/fnc_editorPostInit.sqf`
- `addons/rav_editor/functions/fnc_editorPreInit.sqf`

### Required order
1. Apply 3.2.0 native Eden source/patch.
2. Replace `addons/rav_editor` with the included updated folder.
3. Apply `integration_3.3.0_independent_commanders.patch`.
4. Build rav_core, rav_commander, rav_reinforcements, rav_transport,
   rav_logistics, and rav_editor PBOs.
