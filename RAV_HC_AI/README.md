# RAV_HC_AI
**Revamped Artificial Leader** — a modular Arma 3 AI commander framework derived through a compatibility-first modernization effort around NR6-HAL.

## Status
Early engineering scaffold. This is **not yet a playable replacement** for NR6-HAL. The initial goal is to establish a clean addon layout, controlled initialization, server-authoritative command processing, and testable function boundaries before porting legacy behaviour.

## Design rules
- Preserve NR6-HAL mission-facing module classes and `NR6_fnc_*` interfaces through a compatibility layer.
- Keep strategic decisions server-authoritative.
- Execute AI control where the controlled group is local; handle locality changes explicitly.
- Use a strict `CfgRemoteExec` whitelist and validate remote inputs.
- Keep long-running loops scheduled, bounded, and interruptible.
- Separate strategic planning, force assessment, task assignment, transport, logistics, and presentation.
- Keep SQF source canonical. Generate/validate SQFC as a build artifact only after compiler parity is verified.
- Do not claim ACE3, ACRE2, RHS, CUP, SOG, or other mod compatibility until integration tests pass.

## Repository layout
- `addons/rav_core`: shared state, initialization, diagnostics, scheduler.
- `addons/rav_commander`: strategic commander loop and decision pipeline.
- `addons/rav_compat`: legacy NR6-HAL variable/function/module compatibility.
- `addons/rav_transport`: ground/air transport state machine (planned).
- `addons/rav_reinforcements`: force pool and reinforcement selection (planned).
- `addons/rav_ui`: player-facing status and reports (planned).
- `docs`: audit, architecture, compatibility and testing plans.
- `tests`: mission-based regression test scenarios.

## Build
This project uses HEMTT. Install HEMTT and Arma 3 Tools, then run:
```powershell
hemtt check
hemtt build
```
The scaffold targets the current Arma 3 stable scripting environment; engine-version-specific commands must be verified in-game before use.

## Source baseline
The audit was performed against:
- `Radekj1/NR6-HAL` `main`
- `Radekj1/NR6-HAL` `hemtt`

See `docs/NR6_HAL_AUDIT.md` for findings and next steps.
