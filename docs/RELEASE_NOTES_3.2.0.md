# RAV HC AI 3.2.0 — Native Eden Configuration

## Added
- A standalone `rav_editor` addon with nine native RAV Eden module classes.
- Server-side module bootstrap with ordered application and duplicate protection.
- Side commander registration with enabled-side objective scoping.
- Objective configuration at the module's map position.
- AI group tasking inclusion/exclusion, combat asset registration, reinforcement reserve registration, existing vehicle transport registration, and supply-point stock configuration.
- Configurable RAV startup delay, scheduler interval, and debug output.

## Compatibility
- New module names use `RAV_*`; functions use `rav_fnc_*`.
- `rav_editor` requires RAV core/commander/reinforcements/transport/logistics and `A3_Modules_F`.
- `rav_editor` does not depend on `rav_compat`, `NR6_HAL`, `NR6_fnc_*`, or `RydHQ_*`.
- Existing mission-script registration APIs remain available. When no native Side Commander modules are placed, script-driven missions retain the existing all-side objective behavior.

## Scope note
The native Side Commander modules register side contexts and enable/disable objective processing for those sides. They use the current shared RAV commander scheduler; they do not yet create separate strategic schedulers or fully independent commander state machines per side.

## Validation status
Static source/config checks and a synthetic `git apply --check` passed for the integration patch. No Arma 3 Addon Builder PBO compilation, Eden GUI inspection, mission preview, multiplayer, or dedicated-server runtime test was completed.
