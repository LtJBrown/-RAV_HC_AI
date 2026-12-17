# RAV HC AI 3.5.0–3.7.0 Build Order

The GitHub `main` branch was inspected at base commit
`c5ab000c3c93fa1a005b096a2046273a621dd5dc` (2026-12-17). It contained the
3.4.0 strategic-command baseline. The artillery, aviation and persistence
systems below were roadmap items, not present as working addons at that commit.

## Apply releases in order

1. **3.5.0 Fire Support**
   - Copy `addons/rav_fire_support` into the source tree.
   - Apply `integration_3.5.0_artillery.patch` from the repository root.
   - Build `rav_fire_support.pbo` and the updated `rav_commander.pbo`.

2. **3.6.0 Aviation**
   - Copy `addons/rav_aviation` into the source tree.
   - Apply `integration_3.6.0_aviation.patch`.
   - Build `rav_aviation.pbo` and the updated `rav_commander.pbo`.

3. **3.7.0 Persistent Battlefield**
   - Copy `addons/rav_campaign` into the source tree.
   - Apply `integration_3.7.0_campaign.patch`.
   - Build `rav_campaign.pbo`, `rav_core.pbo` and `rav_commander.pbo`.
   - The `overlays/` directory contains full replacement copies of the three
     files changed by the 3.7 patch. They are alternative manual replacements;
     do not copy them on top of a successfully applied patch.

4. Rebuild all peers with the same source release and preserve the existing
   `$PBOPREFIX$` values. Load `CBA_A3` and all RAV PBOs on server and clients.

## Addon dependency direction

- `rav_fire_support` depends on core and logistics.
- `rav_aviation` depends on core, transport and logistics.
- From 3.5, `rav_commander` depends on `rav_fire_support`.
- From 3.6, `rav_commander` also depends on `rav_aviation`.
- `rav_campaign` depends on core, commander and editor. The core only calls
  campaign bootstrap when the optional `rav_campaign` patch is present.
- No circular addon dependency is introduced.

## Tests

Run the smoke tests from the dedicated server in a disposable mission:

- `tests/artillery_system_smoke.sqf`
- `tests/aviation_system_smoke.sqf`
- `tests/campaign_persistence_smoke.sqf`

Then execute the multiplayer regression matrix in
`tests/MILESTONE_TEST_MATRIX_3.5_TO_3.7.md`.

## Build/validation limits

These are source packages with integration patches and static checks. They are
not compiled PBO releases. Arma 3 Addon Builder and a dedicated server are not
available in this build environment, so artillery firing, aircraft operation,
profile writes and restart restoration still require testing in Arma.

## Source validation

See `docs/BUILD_VALIDATION_3.5_TO_3.7.md` for the GitHub baseline, static checks, patch fixture checks, and runtime limitations. The smoke scripts are designed for execution inside Arma; they were not run in this build environment.
