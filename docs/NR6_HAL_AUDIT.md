# NR6-HAL Repository Audit

Audit date: 2026-12-16  
Source: `Radekj1/NR6-HAL` public repository, the upstream `main` branch and its modernized development branch.

## Repository facts
- The repository is a public fork of `RockDood/NR6-HAL`.
- Default branch: `main`.
- The repository metadata reports SQF as its primary language and an MIT license.
- The upstream repository has a primary source line and a separate modernized development line.
- The inspected `main` tree contains 638 tracked files; the inspected modernized development tree contains 632.
- `main` uses the legacy addon/PBO-oriented layout (`nr6_hal`, `nr6_reinforcements`, `nr6_airreinforcements`, `nr6_sites`, `nr6_sitemarkers`, `nr6_tools`, `nr6_zbe_cache`, etc.).
- The modernized development branch has a modernized source layout with project build configuration and split addons: `addons/boss`, `addons/common`, `addons/core`, `addons/main`, `addons/missionmodules`, plus the cache and legacy support packages.
- The `main` tree has 136 `.sqf` and 136 `.sqfc` files. Every `.sqf` path had a matching `.sqfc` path in this tree.
- The modernized development tree has 205 `.sqf` files and no `.sqfc` files in the inspected tree. It uses `$PBOPREFIX$` files and modular `CfgFunctions`-style addons.
- The upstream development configuration identifies the package as `HAL`, prefix `hal`, mainprefix `z`, and includes a SQF variable-name lint exception list.

## Architectural observations
1. The primary source line appears to be the more direct distributable/source tree, while the modernized development line is the stronger candidate as a maintainable modular baseline.
2. The legacy commander logic is highly concentrated in very large scripts. For example, `addons/boss/functions/fnc_Boss.sqf` is a 53 KB strategic commander function. The older `nr6_hal` tree also contains very large `HAC_fnc.sqf` and `HAC_fnc2.sqf` scripts.
3. The modernized upstream branch separates boss/commander, common utilities, core, mission modules and main config. This separation should be retained and improved rather than reverting to a monolithic PBO layout.
4. The source tree contains both long-lived legacy global variables/functions and newer addon function registration. A compatibility adapter is required before replacing internal implementations.
5. SQFC should not be treated as hand-maintained source until parity and compiler reproducibility are proven. Keep readable SQF canonical and generate compiled output deterministically.

## Known open issue areas from repository issue tracker
- Issue #65: a proposed HAL_i contribution describes a unified ground/air lift workflow, more accurate artillery ammo selection, ammo-aware aircraft RTB, AA threat checks, auto air-role detection, transport group recognition, commander teleport fix, several undefined-variable/loop fixes, and need-based reinforcement selection. This is a proposal, not verified code; obtain and review the actual source/changelog before adopting.
- Issue #43: transport disembarking loop / transport leaving before passengers are ready.
- Issue #33: exhausted squad combine error.
- Issue #19: attack-distance limitations / commander not tasking distant enemies under reported test conditions.
- Issue #22: ground transport unloading and follow-on movement waypoint issue.
- Issue #24: objective allocation and capture-strength behaviour.
- Issue #28: transport insertion waypoint too close to known enemy in some conditions.

## Engineering priorities
### P0 — establish reliable baseline
- Package the addons with Arma 3 Tools Addon Builder on a clean Windows installation.
- Capture current runtime version, dependencies, CfgPatches graph, CfgFunctions graph, event handler order and remote execution policy.
- Compare the two source branches and identify source-only fixes, compiled-only changes, deleted/renamed modules and config differences.
- Verify SQF/SQFC parity for `main` with the intended Arma compiler.
- Establish a reproducible test mission and RPT collection process.

### P1 — multiplayer correctness
- Define server-authoritative strategic state.
- Explicitly handle group locality and locality migration.
- Restrict remote execution to narrow, validated public functions.
- Test singleplayer, hosted multiplayer, dedicated server, HC connected/disconnected, player joining/leaving and JIP.
- Never assume AI groups remain server-local after players join or become group leaders.

### P2 — subsystem modernization
- Extract strategic decision stages from monolithic commander scripts.
- Introduce typed/validated data contracts for intelligence, force state, objective state and task orders.
- Rebuild transport as a finite-state machine with timeouts, abort paths and recovery.
- Separate aircraft capability detection from mission role assignment.
- Make reinforcement selection data-driven and need-based.
- Instrument scheduler duration, order count, pathing retries, transport failures and locality changes.

## Compatibility policy
- Preserve public mission module class names.
- Preserve documented `NR6_fnc_*` function entry points where possible.
- Preserve established mission variables during a transition window.
- Mark deprecated interfaces and log compatibility warnings rather than silently changing behaviour.
- Add regression scenarios before changing any public interface.

## Limits of this audit
This is a structural and targeted source audit, not a complete line-by-line review of all 600+ files. No Arma runtime, Addon Builder, game compiler, dedicated server or Headless Client was available in this audit environment. No claim is made that this scaffold currently builds or runs in Arma 3.
