# Upload and validation

## Uploading to GitHub

1. Download and extract the complete project ZIP.
2. Open the extracted `RAV_HC_AI` folder.
3. Upload the **contents** of that folder to the root of the GitHub repository, not into another `RAV_HC_AI` subfolder.
4. Preserve all directory names and subdirectories, especially `addons` and each addon's `$PBOPREFIX$` file.
5. Replace older files when GitHub asks.

The repository root should contain `addons/`, `docs/`, `tests/`, `README.md`, `mod.cpp`, and `LICENSE`.

## Packaging

Use Arma 3 Tools Addon Builder. Follow `ADDON_BUILDER_GUIDE.md`. Build each addon folder separately into a PBO and retain the corresponding `$PBOPREFIX$` value. Do not pack the entire `addons` directory as one PBO.

## Validation checklist

- Confirm each expected PBO exists in the mod's `addons` directory.
- Confirm each PBO contains its `config.cpp` and expected SQF files.
- Confirm the PBO internal paths match the addon's `$PBOPREFIX$`.
- Load CBA_A3 before RAV_HC_AI.
- Start a local dedicated-server test mission and inspect the RPT for config or script errors.
- Register a test objective and verify that only eligible server-local AI-only groups receive RAV movement orders.
- Test contact reporting, expiry, threat assessment, player-group exclusion, group locality changes, and waypoint ownership.

## Current source milestone

Milestones 0.5–1.2 add contact classification/fusion, reinforcement management, ground transport, supply inventory/delivery, explicit supply services, logistics recovery, diagnostics, and objective assignment lifecycle management. These systems remain early implementations and require in-game calibration.

## Validation status

The 1.2.0 source package has passed repository-level static checks and ZIP integrity validation, but has not been built with Addon Builder or tested in Arma 3. Passing the checklist above is required before treating it as usable on a live server.


## Reinforcement management tests
- Register two same-side AI reserve groups with different roles.
- Submit a role-specific request and verify only compatible reserves deploy.
- Request more groups than are available and verify PARTIAL status.
- Verify dead, wrong-side, non-local, and player-containing groups are never dispatched.
- Verify registered reserve groups do not receive ordinary objective allocator waypoints.
- Release a deployed reserve and verify it returns to AVAILABLE.
- Expire a request and verify it is not dispatched.

## Ground transport tests
- Register a server-local transport vehicle and verify its side, capacity, and role are recorded.
- Submit a same-side AI passenger request within vehicle capacity and verify the asset moves to pickup.
- Verify passengers board before the vehicle receives its destination waypoint.
- Verify passengers disembark and the asset returns to AVAILABLE.
- Verify wrong-side, non-local, player-containing, dead, and over-capacity requests are rejected or not assigned.
- Verify queued requests expire and destroyed or non-local assets fail safely.
- Verify boarding timeout reports failure and requires mission-side recovery.
- Repeat with road vehicles on varied terrain and inspect the server RPT.


## Logistics stock tests
- Register supply points for opposing sides and verify side isolation.
- Submit a valid category request and verify inventory is deducted exactly once.
- Submit a request larger than stock and verify WAITING_STOCK until stock is added.
- Verify priority ordering when stock is limited.
- Verify duplicate request IDs and invalid categories/amounts are rejected.
- Verify expired requests do not consume inventory.
- Remove a point and verify outstanding requests become POINT_REMOVED or POINT_UNAVAILABLE.
- Confirm no physical vehicle service or delivery is assumed by this inventory-only milestone.


## Physical supply delivery tests
- Register source and destination points for the same side with distinct stock balances.
- Register a server-local transport vehicle whose capacity covers the requested amount.
- Submit a delivery and verify source stock is reserved exactly once.
- Verify a second request cannot allocate the same stock or busy asset.
- Verify the vehicle visits source and destination and destination stock is credited only after arrival.
- Verify insufficient stock and unavailable assets remain queued with the correct waiting state.
- Verify wrong-side points/assets, non-local vehicles/crews, destroyed vehicles, expiry, and locality loss fail safely.
- Inspect the RPT and verify no script/config errors during repeated commander cycles.


## Milestone 1.1 diagnostics
Call `[] call rav_fnc_runDiagnostics;` on the server after mission state has been registered. Review the returned `warnings` array or `rav_last_diagnostics` and the server RPT. Diagnostics are read-only and do not certify runtime behaviour.


## 1.1.1 packaging corrections
- Diagnostics is registered in `rav_core` CfgFunctions.
- Transport and logistics CfgFunctions paths must match their `$PBOPREFIX$` values.
- Server startup is owned by the CfgFunctions post-init function after function compilation.


## 1.2.0 objective-assignment lifecycle
- Commander assignments persist across cycles and reserve objective capacity.
- Objective arrival, target movement/removal, group/player changes, locality transitions, stuck-route retry, and manual release are tracked.
- RAV-owned waypoints are named `RAV_HC_AI_OBJECTIVE`; cleanup verifies name, type, and target position before deletion.
- Mission authors can release one assignment with `[group myAIUnit] call rav_fnc_releaseAssignment;`.
- Review `OBJECTIVE_ASSIGNMENT_LIFECYCLE.md` and run the 1.2 regression cases before live deployment.


## 1.3.0 source status

The 1.3.0 package was built from the live GitHub `main` source at commit `c56ff026ded7b3e8e04eb32347422da6c13b1e49`, which includes the uploaded 1.2.1 objective assignment lifecycle. The 1.3.0 tactical command behavior changes are a local development package and have not been pushed to GitHub. Review the full tree diff before replacing the repository contents.

Static checks and ZIP integrity checks are not substitutes for PBO compilation or runtime regression. Follow the Addon Builder and test-plan procedures before using the build on an operation server.
