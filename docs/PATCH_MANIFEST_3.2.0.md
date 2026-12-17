# Patch Manifest — RAV 3.2.0 Native Eden Modules

## Added
- `addons/rav_editor/config.cpp` — native RAV module classes, attributes, Eden categories, dependencies, and function registrations.
- `addons/rav_editor/script_component.hpp`
- `addons/rav_editor/$PBOPREFIX$`
- `addons/rav_editor/functions/fnc_editorPreInit.sqf`
- `addons/rav_editor/functions/fnc_editorInitModule.sqf`
- `addons/rav_editor/functions/fnc_editorPostInit.sqf`
- `addons/rav_editor/functions/fnc_applyEditorModule.sqf`
- `tests/native_eden_modules_smoke.sqf`
- `docs/NATIVE_EDEN_MODULES_3.2.0.md`

## Modified through integration patch
- `addons/rav_core/functions/fnc_serverLoop.sqf` — waits for native Eden bootstrap, then applies configurable start delay and live 5–300 second scheduler interval; Core enable switch.
- `addons/rav_core/functions/fnc_preInit.sqf` and `addons/rav_core/XEH_preInit.sqf` — report the 3.2.0 core version.
- `addons/rav_commander/functions/fnc_runCommander.sqf` — enabled side commander modules scope the objectives processed by the shared commander pipeline.
- `addons/rav_commander/functions/fnc_buildPlan.sqf` — honors the group tasking exclusion flag.

## Compatibility boundary
No NR6-HAL module classes, `NR6_HAL` aliases, `NR6_fnc_*` functions, or `RydHQ_*` variables are referenced by the new `rav_editor` addon. The optional `rav_compat` addon is not a dependency of `rav_editor`.
