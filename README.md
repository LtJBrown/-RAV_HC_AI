# RAV_HC_AI
**Revamped Artificial Leader** — a compatibility-first Arma 3 AI commander modernization project informed by NR6-HAL.

## Current status — 0.3.1 development build

Included systems:
- Server-side core initialization and a bounded strategic scheduler.
- Mission objective registration and removal.
- Friendly force assessment.
- Objective assignment using priority, distance, and capacity limits.
- Mission-fed intelligence contact reporting with expiry.
- Coarse objective threat and friendly-defense estimates.
- DEFEND, REINFORCE, ATTACK, and HOLD planning recommendations.
- Basic MOVE waypoint execution for eligible server-local AI-only groups.

**This is an early development build, not a complete NR6-HAL replacement and not yet verified in-game.** Automatic enemy detection is not implemented. Intelligence contacts must be supplied by mission scripts. Tactical postures currently influence assignment scoring; they do not yet implement full combat doctrine.

## Requirements
- Arma 3 (server and client versions should match).
- CBA_A3.
- Arma 3 Tools / Addon Builder for packaging PBOs.

Build and package the addons with Arma 3 Tools Addon Builder.

## Repository layout
- `addons/rav_main`: base addon declaration.
- `addons/rav_core`: initialization, state, diagnostics, scheduler, and group snapshot.
- `addons/rav_commander`: objectives, intelligence contacts, assessments, tactical recommendations, assignment, and waypoint execution.
- `addons/rav_compat`: reserved for NR6-HAL mission-facing compatibility; compatibility is not implemented yet.
- `addons/rav_transport`: planned transport system scaffold.
- `addons/rav_reinforcements`: planned reinforcement system scaffold.
- `docs`: architecture, audit, roadmap, integration, and test notes.
- `tests`: planned mission-based regression scenarios.

## Packaging
Use Arma 3 Tools **Addon Builder** to build each folder inside `addons` as its own PBO. Preserve the `$PBOPREFIX$` file from each addon folder and use the included prefix value. The resulting PBOs belong in the mod's `addons` directory. See `docs/ADDON_BUILDER_GUIDE.md` for the packaging workflow.

## Server setup
Load the resulting mod on the dedicated server and all clients. CBA_A3 must load before RAV_HC_AI. Start testing on a disposable mission before using it in a live operation.

The core currently starts its commander loop on the server. Mission authors retain control of mission-wide `CfgRemoteExec` policy. Headless-client locality handoff is not implemented.

## Validation status
The source tree and addon registration have been reviewed for expected file placement. No PBO build, Arma startup test, dedicated-server test, or mission regression test has been completed. Do not treat this package as a production-ready release.

## Next development priorities
1. Add automatic sensor/detection reporting and contact fusion.
2. Implement reserve and reinforcement management.
3. Implement transport tasking and logistics.
4. Add headless-client locality handoff.
5. Build NR6-HAL mission/module compatibility adapters.
6. Add repeatable in-game regression missions.
