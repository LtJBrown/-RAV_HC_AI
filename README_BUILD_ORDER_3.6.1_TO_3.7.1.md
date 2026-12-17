# RAV HC AI 3.6.1–3.7.1 upgrade build

## What changed

- **3.6.1 Aircraft wreck recovery:** adds stable-ID wreck registration, AI ground recovery vehicles, salvage requests, physical attachment/transport to a salvage yard, timeout/locality/loss handling, and killed-aircraft registration. The previous `RECOVERY` aviation mission remains personnel recovery.
- **3.7.1 Full campaign persistence:** schema 3 saves opted-in vehicle transforms, condition, fuel, hitpoint damage, AI crew loadouts and seats, group posture and waypoints, and active artillery/aviation/salvage operation ledgers. Missing opted-in live vehicles can be recreated. Destroyed combat assets remain destroyed; aircraft wrecks are recreated as wrecks for salvage.
- **Restart safety:** artillery missions restore in an operator-approval hold and never automatically replay old sensor contacts; CAS/ISR/CAP tasks requiring sensor tracks are not resumed with stale target locks.
- **Global context:** campaign and aircraft-salvage registries remain shared across BLUFOR/OPFOR/Independent commander state swaps.

## Source baseline and patch sequence

Built against GitHub `main` at `075140c4935a5c0f164262d68a8b6248382f9be7`.

The branch currently contains the milestone addon source bundle and integration patches, but its `rav_core`/`rav_commander` source still requires the integration sequence. In a local checkout, copy the updated addon folders and apply, from the repository root, in this order:

1. `integration_3.5.0_artillery.patch`
2. `integration_3.6.0_aviation.patch`
3. `integration_3.7.0_campaign.patch`
4. `integration_3.7.1_persistence.patch`

Each patch should be checked with `git apply --check` immediately before applying it. Do not apply the same patch twice.

## PBO build list

Use Arma 3 Tools Addon Builder for `rav_fire_support`, `rav_aviation`, `rav_campaign`, `rav_commander`, and `rav_core`. Retain each `$PBOPREFIX$`. Deploy identical PBO versions to the server and connected clients.

## Mission setup

- Place and configure the `RAV Persistent Campaign` Eden module with a stable Campaign ID. Keep the same server profile across restarts.
- Register each persistent ground group needed by transport/CASEVAC under a unique stable ID using `rav_fnc_registerPersistentAsset`.
- Register any mission-specific vehicles/objects that should be recreated with `autoRespawn = true`; do not opt player-controlled or mission-critical scripted objects in without testing their recreation behavior.
- Register RAV aviation and artillery assets normally. They now opt into persistence automatically.
- Register salvage trucks with `rav_fnc_registerAircraftRecoveryAsset` and a configured yard position / tow offset.

## Persistence contract

The save contains serialized values and stable IDs, not object handles or SQF code. Missing mission groups are not recreated as an arbitrary composition. Ammo/magazine counts, vehicle cargo inventories, ACE damage internals, arbitrary mission variables, active CAS/ISR/CAP target locks, and exact in-flight tow attachment are not persisted. Artillery resumes only after operator approval and physical ammo checks. Transport/CASEVAC resumes only when passenger groups are re-created and rebound by stable ID.

## Validation status

Static SQF/config/patch checks and ZIP integrity checks are provided in `docs/BUILD_VALIDATION_3.6.1_TO_3.7.1.md`. A successful PBO build, Eden load, multiplayer test, dedicated-server runtime test, and server-profile restart test were not performed in this environment.
