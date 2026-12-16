# NR6-HAL Compatibility Map

## Source baseline

This first interface inventory is based on the upstream `Radekj1/NR6-HAL` `hemtt` branch. It records the public Eden module class names and their configured initialization functions. It is an inventory, not a claim that the new addon already implements those behaviours.

The module class names below are expanded from the upstream `GVAR(...)` macro in the `missionmodules` component. The generated legacy class prefix is `hal_missionmodules_`.

## Core and commander modules

| Legacy config class | Display name | Upstream module initializer |
|---|---|---|
| `hal_missionmodules_Core_Module` | HAL Core | `hal_core_fnc_init` |
| `hal_missionmodules_GenSettings_Module` | HAL General Settings | `hal_missionmodules_fnc_generalSettings` |
| `hal_missionmodules_Leader_Module` | HAL Commander | `hal_missionmodules_fnc_addLeader` |
| `hal_missionmodules_Leader_Settings_Module` | Commander Settings | `hal_missionmodules_fnc_leaderSettings` |
| `hal_missionmodules_Leader_BehSettings_Module` | Commander Behaviour Settings | `hal_missionmodules_fnc_leaderBehaviourSettings` |
| `hal_missionmodules_Leader_PersSettings_Module` | Commander Personality Settings | `hal_missionmodules_fnc_leaderPersonalitySettings` |
| `hal_missionmodules_Leader_SupSettings_Module` | Commander Support Settings | `hal_missionmodules_fnc_leaderSupportSettings` |
| `hal_missionmodules_Leader_ObjSettings_Module` | Commander Objectives Settings | `hal_missionmodules_fnc_leaderObjectivesSettings` |
| `hal_missionmodules_Leader_IdleDecoy_Module` | Idle Rally Point | `hal_missionmodules_fnc_idleDecoy` |
| `hal_missionmodules_Leader_WithdrawDecoy_Module` | Withdrawal Rally Point | `hal_missionmodules_fnc_restDecoy` |
| `hal_missionmodules_Leader_SuppDecoy_Module` | Supports Rally Point | `hal_missionmodules_fnc_SuppDecoy` |
| `hal_missionmodules_Leader_Front_Module` | Commander Front | `hal_missionmodules_fnc_front` |
| `hal_missionmodules_Leader_Objective_Module` | Objective (Legacy Mode) | `hal_missionmodules_fnc_objective` |
| `hal_missionmodules_Leader_SimpleObjective_Module` | Objective (Simple Mode) | `hal_missionmodules_fnc_simpleObjective` |
| `hal_missionmodules_Leader_NavalObjective_Module` | Naval Objective (Simple Mode) | `hal_missionmodules_fnc_navalObjective` |
| `hal_missionmodules_Leader_AmmoDepot_Module` | Ammo Drop Ammo Depot | `hal_missionmodules_fnc_ammoDepot` |
| `hal_missionmodules_Leader_Include_Module` | Include Squads | `hal_missionmodules_fnc_include` |
| `hal_missionmodules_Leader_Exclude_Module` | Exclude Squads | `hal_missionmodules_fnc_exlude` |

## Squad and support modules

| Legacy config class | Display name | Upstream module initializer |
|---|---|---|
| `hal_missionmodules_Squad_AmmoDrop_Module` | Ammo Drop | `hal_missionmodules_fnc_ammoDrop` |
| `hal_missionmodules_Squad_AOnly_Module` | Attack Only | `hal_missionmodules_fnc_aOnly` |
| `hal_missionmodules_Squad_CargoOnly_Module` | Transport Only | `hal_missionmodules_fnc_cargoOnly` |
| `hal_missionmodules_Squad_ROnly_Module` | Recon Only | `hal_missionmodules_fnc_ROnly` |
| `hal_missionmodules_Squad_ExReammo_Module` | Never Request Ammo | `hal_missionmodules_fnc_exReammo` |
| `hal_missionmodules_Squad_ExMedic_Module` | Never Request Medic | `hal_missionmodules_fnc_exMedic` |
| `hal_missionmodules_Squad_ExRefuel_Module` | Never Request Fuel | `hal_missionmodules_fnc_exRefuel` |
| `hal_missionmodules_Squad_FirstToFight_Module` | First To Fight | `hal_missionmodules_fnc_firstToFight` |
| `hal_missionmodules_Squad_RTBRRR_Module` | Vehicles RTB Refuel/Rearm/Repair | `hal_missionmodules_fnc_RTBRRR` |
| `hal_missionmodules_Squad_ExRepair_Module` | Never Request Repairs | `hal_missionmodules_fnc_ExRepair` |
| `hal_missionmodules_Squad_Garrison_Module` | Set Garrison | `hal_missionmodules_fnc_garrison` |
| `hal_missionmodules_Squad_NoAttack_Module` | No Attack Orders | `hal_missionmodules_fnc_noAttack` |
| `hal_missionmodules_Squad_NoCargo_Module` | No Transport Requests | `hal_missionmodules_fnc_noCargo` |
| `hal_missionmodules_Squad_NoDef_Module` | No Defense Orders | `hal_missionmodules_fnc_noDef` |
| `hal_missionmodules_Squad_NoReports_Module` | No Enemy Contact Reports | `hal_missionmodules_fnc_noReports` |
| `hal_missionmodules_Squad_Unable_Module` | Disable Tasking | `hal_missionmodules_fnc_unable` |
| `hal_missionmodules_Squad_NoRecon_Module` | No Recon Orders | `hal_missionmodules_fnc_noRecon` |
| `hal_missionmodules_Squad_NoFlank_Module` | No Flanking Orders | `hal_missionmodules_fnc_noFlank` |
| `hal_missionmodules_Squad_SFBodyGuard_Module` | Set As HQ Bodyguard | `hal_missionmodules_fnc_sfBodyGuard` |
| `hal_missionmodules_Squad_AlwaysKnownU_Module` | Always Known Enemy | `hal_missionmodules_fnc_alwaysKnownU` |
| `hal_missionmodules_Squad_AlwaysUnKnownU_Module` | Always Unknown Enemy | `hal_missionmodules_fnc_alwaysUnKnownU` |
| `hal_missionmodules_Squad_RCAS_Module` | Assign Close Air Support | `hal_missionmodules_fnc_setRoleCAS` |
| `hal_missionmodules_Squad_RCAP_Module` | Assign Combat Air Patrol | `hal_missionmodules_fnc_setRoleCAP` |

## High-command modules

| Legacy config class | Display name | Upstream module initializer |
|---|---|---|
| `hal_missionmodules_BBLeader_Module` | High Commander | `hal_missionmodules_fnc_bbLeader` |
| `hal_missionmodules_BBSettings_Module` | High Commander Settings | `hal_missionmodules_fnc_bbSettings` |
| `hal_missionmodules_BBZone_Module` | High Commander Zone | `hal_missionmodules_fnc_bbZone` |
| `hal_missionmodules_BBLeader_Objective_Module` | High Commander Objective | `hal_missionmodules_fnc_bbObjective` |

## Compatibility implementation order

1. Register legacy module config classes with matching class names, display names, categories, and synchronized-object semantics.
2. Initially route module initialization through a compatibility dispatcher; do not copy old strategic logic into module wrappers.
3. Preserve mission variables and module argument names where missions depend on them.
4. Add runtime tests that load an existing NR6-HAL mission and confirm all module classes resolve.
5. Port behaviours subsystem-by-subsystem only after the compatibility surface is stable.

## Important caveats

- This list is based on the upstream `hemtt` branch's `CfgVehicles.hpp`; compare against `main` before declaring complete compatibility.
- Function names shown here are the upstream macro-expanded names. They are not implemented in RAV yet.
- Some module settings and variable contracts are extensive. The full argument schema still needs to be extracted and mapped.
- Do not advertise drop-in compatibility until an existing mission loads and passes module, synchronization, initialization, and gameplay regression tests.
