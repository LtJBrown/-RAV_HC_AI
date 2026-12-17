# RAV HC AI 3.6.1–3.7.1 build validation

## Git baseline

- Repository: `LtJBrown/-RAV_HC_AI`
- Branch inspected: `main`
- Latest inspected commit: `075140c4935a5c0f164262d68a8b6248382f9be7`
- Commit timestamp: `2026-12-17T17:12:02Z`
- The commit uploads the 3.5.0–3.7.0 source bundle and integration patches. The core integration patches are not already merged into `rav_core` / `rav_commander`; apply them as an ordered patch set.
- Creating a feature branch was rejected by the GitHub integration with HTTP 403 `Resource not accessible by integration`. No commit or pull request was created by this build.

## Source changes

- `rav_aviation` version `3.6.1`: real aircraft wreck registration and salvage via existing AI ground recovery vehicles. The destroyed airframe is physically attached, transported, and left at the recovery yard. The old `RECOVERY` air mission stays personnel recovery.
- `rav_campaign` version `3.7.1`: schema 3 persistent assets, object transform and damage state, AI vehicle crew/loadouts/seats, group posture/waypoints, and operation ledgers for artillery, air missions, and wreck salvage.
- `rav_commander` and `rav_core`: `integration_3.7.1_persistence.patch` changes versions and preserves persistent/salvage registries outside the side-local context swap.
- Artillery restart behavior is fail-safe: saved requests return to `WAIT_APPROVAL`, discard old observer contact IDs, and use current physical magazine stock after operator approval. An issued burst is not replayed.

## Automated static checks

- 58 `.sqf` files scanned for balanced delimiters and terminated strings/comments: PASS.
- 3 addon `config.cpp` files checked for `CfgFunctions` source files and Eden module callback files: PASS.
- `$PBOPREFIX$` files and addon version declarations: PASS.
- Aviation salvage processor wired into the aviation cycle: PASS.
- Campaign state/operation helper functions declared in `CfgFunctions`: PASS.
- `git apply --numstat` parses all four integration patches (3.5.0, 3.6.0, 3.7.0, 3.7.1): PASS.
- The 3.7.1 patch passed `git apply --check` and was applied to a fresh 3.7.0 integration fixture: PASS.
- ZIP archive integrity checks: PASS.

These are source-level checks, not an Arma compiler or simulation run.

## Not performed

- No PBO was compiled. Arma 3 Tools Addon Builder / a compatible PBO compiler was not available in the build environment.
- No Eden load, dedicated-server boot, multiplayer session, actual aircraft wreck tow, AI pathing, or server-profile restart test was performed.

## Known behavior boundaries

- Aircraft wreck transport uses `attachTo` and a configurable model-space offset, not a physics sling-load rope. Validate truck/wreck geometry and road/terrain behavior with the target aircraft and recovery truck mods.
- Only registered and opted-in (`autoRespawn = true`) missing vehicle assets are recreated. A destroyed operational combat vehicle or aircraft is not revived. `AIRCRAFT_WRECK` is the intentional exception and is recreated destroyed for salvage.
- Registered groups can have their waypoints and posture restored only if the mission re-creates and re-registers the group under the same stable ID; RAV does not synthesize missing infantry group compositions.
- Active transport/CASEVAC/personnel recovery queues require stable passenger-group IDs. CAS/ISR/CAP engagements require fresh sensor information and are not automatically resumed.
- In-flight artillery requests restore only their remaining rounds and wait for operator approval. Current physical ammunition and safety checks still apply.
- Vehicle magazine counts, vehicle cargo inventories, ACE-specific internal damage, arbitrary mission variables, and exact in-flight wreck attachment are not serialized.
