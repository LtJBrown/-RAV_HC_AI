# RAV HC AI 3.1.0 — NR6 compatibility foundation

## Included

- Adds a `rav_compat.pbo` compatibility layer that exports the 45 known NR6-HAL editor module class identities and an `NR6_HAL` config-patch alias.
- Adds server-side module collection, deterministic processing order, persistent logic objects for ordered import, late/triggered Core activation, per-instance status reporting, and an explicit supported/partial/unsupported classification.
- Imports commander slots A-H and their sides; maps startup delay, cycle interval, on-demand reset, group scope, external-report filtering, and selected squad modifiers.
- Imports simple objectives and converts legacy Obj1-Obj4 objectives to ordinary RAV objectives.
- Adds group-scope filtering and supported squad-flag enforcement to RAV's objective planner and AI sensor scan.
- Adds an NR6 compatibility smoke test and a module parity matrix.

## Not included / not yet parity

This is not a completed drop-in replacement. Independent commander loops, full legacy globals/functions, capture ownership/progression, recon tasking, air/ground auto-transport parity, artillery, CAS, aviation, naval operations, medical/repair/rearm/refuel request parity, high command, player actions, and broad multiplayer/mod regression are still open work.

## Installation

1. Apply the integration patch from the project root.
2. Copy the `addons/rav_compat` folder into the repository, replacing the scaffold `config.cpp` and adding the new functions directory.
3. Copy the documentation and test files into their matching project folders.
4. Remove the original NR6-HAL PBO from the mod load order. Do not run both addons together.
5. Rebuild all seven PBOs with Arma 3 Tools Addon Builder.
6. Run the compatibility smoke test and existing RAV regression tests on a disposable dedicated-server mission.

## Validation

The config preprocessor check, 45-class identity parity check, SQF delimiter checks, and reconstructed-context `git apply --check` have passed. The unified integration patch is also syntax-checked as a patch. It has not been compiled by Arma 3 Addon Builder or loaded in an Arma runtime. PBO compilation and in-game behavior remain unverified.
