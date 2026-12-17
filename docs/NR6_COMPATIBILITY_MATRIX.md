# NR6-HAL compatibility matrix — RAV 3.1.0 foundation

This matrix describes the first migration layer. The presence of an old module class name means an existing `mission.sqm` can resolve that class when the NR6 mod is removed; it does **not** mean that the old module's complete behavior is implemented.

## Implemented / partial

| NR6 module or feature | RAV 3.1.0 status | Translation |
|---|---|---|
| `NR6_HAL_Core_Module` | Supported | Maps `RydHQ_Wait` to the strategic startup delay. |
| `NR6_HAL_GenSettings_Module` | Partial | Preserves the synchronized-attack setting for migration metadata. RAV runs its own coordinated attack phases; the legacy toggle does not enable/disable them. Other radio/action/service settings are not mapped. |
| `NR6_HAL_Leader_Module` | Supported | Registers commander slots A-H and BLUFOR/OPFOR/Independent side. One strategic RAV pipeline still serves the registered objectives; slots are not independent AI brains. Same-side group scope is merged across slots; if any configured slot requests control-all, the shared side scope uses control-all. |
| `NR6_HAL_Leader_Settings_Module` | Partial | Maps cycle interval, on-demand cycle trigger, control-all, synchronized groups, and debug/external-report settings. The single RAV scheduler merges same-side slots using the shortest cycle and enables on-demand mode if any slot requests it. |
| `NR6_HAL_Leader_Include_Module` | Supported | Adds synchronized AI groups to the relevant side's RAV commander scope. |
| `NR6_HAL_Leader_Exclude_Module` | Supported | Excludes synchronized AI groups from the relevant side's RAV commander scope. |
| `NR6_HAL_Leader_SimpleObjective_Module` | Supported / partial | Imports objective position, commander slot, title, and 1-10 priority. Patrol-point semantics are only approximated with a low-priority objective. |
| `NR6_HAL_Leader_Objective_Module` | Partial | Imports Obj1-Obj4 as ordinary RAV objectives. Legacy capture/progression/ownership state is not replicated. |
| Squad `Attack Only` | Supported | Limits the group to ATTACK posture decisions. |
| Squad `Transport Only` | Partial | Excludes the group from ordinary objective tasking. RAV transport still requires a registered vehicle and explicit request. |
| Squad `Recon Only` | Partial | Excludes the group from ordinary objective tasking. RAV does not yet create dedicated recon missions. |
| Squad `First To Fight` | Supported | Adds a bounded objective-selection priority bias. |
| Squad `Set Garrison` | Supported | Holds the group at its assigned objective rather than applying an offensive posture. |
| Squad `No Attack Orders` | Supported | Prevents ATTACK posture for that group. |
| Squad `No Defense Orders` | Supported | Prevents DEFEND/REINFORCE posture for that group; fallback posture is HOLD. |
| Squad `No Enemy Contact Reports` | Supported | Excludes the synchronized group from RAV's automatic AI-sensor scan. |
| Squad `Disable Tasking` | Supported | Excludes the synchronized group from ordinary RAV objective tasking. |
| Squad `No Transport Requests` | Partial | Preserves the flag, but RAV does not yet autonomously issue general passenger transport requests. |
| Squad `No Recon Orders` | Partial | Preserves the flag; there is no dedicated RAV recon-order system to suppress yet. |
| Squad `No Flanking Orders` | Partial | Preserves the flag; RAV's current posture planner does not create a discrete legacy flank order. |
| Squad `Always Unknown Enemy` | Partial | Records the restriction for diagnostics; RAV's existing AI-sensor contact fusion is not forcibly erased. |

## Preserved module identities, behavior not yet implemented

- Commander behavior, personality, and support settings beyond the fields listed above.
- Idle, withdrawal, and support rally points; commander front module.
- Naval objectives and ammo depot / ammo drop modules.
- Squad ammo drop, never-request-ammo/medical/fuel/repair, vehicle RTB service behavior, HQ bodyguard.
- Always-known-enemy behavior (intentionally not recreated because it would create omniscient intelligence).
- Assigned CAS and CAP tasking.
- High Commander, High Commander settings, High Commander zones, and High Commander objectives.

These modules are retained as class identities in `CfgVehicles` and are reported as unsupported by the server compatibility report. Their attributes are not yet a complete reconstruction of the original NR6 editor UI. Existing mission instances using these modules must be reviewed in Eden and replaced or migrated before production use.

## System-level parity still required

- Independent simultaneous commander decision loops per slot.
- Full legacy global-variable and script API mapping (`RydHQ_*`, `NR6_fnc_*`).
- Objective capture, loss, ownership, and progression semantics.
- Dedicated recon tasks and transport auto-dispatch; air transport/LZ management.
- Supply request/dispatch parity and physical resupply/cargo integrations.
- Medical, repair, rearm, and refuel request workflows with ACE/RHS/CUP adapters.
- Artillery mission planning, danger-close checks, smoke and illumination missions.
- CAS, CAP, aviation tasking, naval operations, and high-command orchestration.
- Player action menus, command radio messaging, BFT markers, status tasks, and garrison building behavior.
- Dedicated-server, hosted-multiplayer, JIP, HC locality, and mod compatibility regression testing.

## Migration rule

Do not load the original NR6-HAL addon together with RAV's compatibility PBO. The class identities intentionally overlap so old mission references can resolve. Loading both addons is unsupported and can create duplicate config identities. A mission is not considered migrated until each module instance is `SUPPORTED` or has been deliberately replaced and the mission passes runtime regression tests.
