# RAV Native Eden Modules — 3.2.0

RAV now has its own Eden module and configuration addon. The module classes, settings, and function entry points use the `RAV_*` / `rav_fnc_*` namespace. They do not require the `rav_compat` addon, NR6-HAL, NR6 module names, or `RydHQ_*` mission variables.

## Addon structure

Build `addons/rav_editor` as `rav_editor.pbo`, preserving the `$PBOPREFIX$` value `z\rav\addons\editor`. The PBO depends on the existing RAV core, commander, reinforcements, transport, and logistics addons. Load it on the server and clients so the Eden module classes are present in the mission.

## Eden modules

| Eden module | Configuration and behavior |
|---|---|
| RAV Core | Enables/disables the server scheduler and configures startup delay. |
| RAV Commander Settings | Sets the global commander-cycle interval (5–300 seconds) and debug output. |
| RAV Side Commander | Registers a side, callsign, and enabled state. When one or more side commanders are placed, only objectives belonging to enabled commander sides enter the tactical pipeline. All configured sides are processed by RAV's shared bounded scheduler; this is not yet a separate scheduler/process per commander. |
| RAV Objective | Registers an objective at the logic's map position with side, priority, group cap, assignment distance, arrival radius, and defensive radius. Blank IDs are generated automatically. |
| RAV Group Tasking Control | Synchronize one or more AI units. Exclusion prevents new objective assignment and releases an active RAV assignment. |
| RAV Combat Support Asset | Synchronize an AI unit from an existing crew group; registers that group with role, priority, engagement range, and ammunition reserve settings. Existing registration validation still applies. |
| RAV Reinforcement Reserve | Synchronize an AI unit from an existing AI-only group; registers the group as a reserve. RAV does not spawn reserve groups. |
| RAV Ground Transport Asset | Synchronize an existing crewed vehicle; registers its current crew and passenger capacity. RAV does not spawn transport vehicles. |
| RAV Supply Point | Creates a side-owned logical stock ledger at the module position for AMMO, FUEL, REPAIR, and MEDICAL. These values are inventory accounting, not physical cargo objects. |

## Placement and synchronization

Place one RAV Core module and one RAV Commander Settings module for a mission-wide setup. Place one RAV Side Commander for each side that should be managed. If no Side Commander modules exist, the existing script-driven all-side behavior remains available.

Place RAV Objective modules at the intended map locations. Place RAV Group Tasking Control, RAV Combat Support Asset, and RAV Reinforcement Reserve modules near the associated groups and synchronize the module to at least one AI unit from each group. A group is resolved from the synchronized unit; multiple units from one group do not create duplicate registrations.

Synchronize a RAV Ground Transport Asset module to an existing vehicle. The vehicle must have a valid effective commander and crew group when the module is applied. Place RAV Supply Point modules at depots, FOBs, or other mission-defined supply locations.

## Runtime behavior

Module callbacks are collected and applied on the server in a deterministic dependency order. When `rav_editor` is loaded, the core scheduler waits for that bootstrap pass (up to 15 seconds) before reading the configured startup delay, preventing the first commander cycle from racing module initialization: core settings, commander settings, side commanders, group controls, objectives, combat assets, reserves, transport assets, and supply points. Late module activation is applied immediately after bootstrap. Each logic object is applied once.

The modules call existing RAV registration APIs. They do not replace the strategic commander, objective planner, transport system, recovery system, reinforcement dispatcher, or logistics processing code. The scheduler reads the configured interval between cycles. Disabling the Core module prevents new scheduler cycles; disabling a side commander removes that side's objectives from the active commander pipeline, which causes current assignments to those objectives to be cancelled through the normal assignment lifecycle.

## Validation

Run `tests/native_eden_modules_smoke.sqf` from a test mission after placing the modules. Also test with a dedicated server and the same modset used by the mission. Static source/config checks do not establish that every Eden UI control behaves correctly in every Arma version, nor do they verify runtime locality, vehicle class compatibility, or multiplayer synchronization.

This deliverable has not been compiled into PBOs with Arma 3 Addon Builder and has not been run in Arma. The archive contains the addon source and integration patch for the existing RAV scheduler/commander files.
