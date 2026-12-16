# RAV_HC_AI
**Revamped Artificial Leader** — a compatibility-first Arma 3 AI commander modernization project informed by NR6-HAL.

## Current status — 0.6.0 reinforcement management development build

Included systems:
- Server-side core initialization and a bounded strategic scheduler.
- Mission objective registration and removal.
- Friendly force assessment.
- Objective assignment using priority, distance, and capacity limits.
- Mission-fed intelligence contact reporting with expiry.
- Automatic AI-observed hostile contact reporting using Arma target knowledge.
- Side-scoped intelligence so each commander evaluates reports available to its own side.
- Contact classification for infantry, armor, aircraft, naval, ground vehicles, and static weapons.
- Multi-source contact fusion using observer-specific position uncertainty.
- Category- and uncertainty-weighted objective threat estimates.
- Coarse objective threat and friendly-defense estimates.
- DEFEND, REINFORCE, ATTACK, and HOLD planning recommendations.
- Basic MOVE waypoint execution for eligible server-local AI-only groups.

**This is an early development build, not a complete NR6-HAL replacement and not yet verified in-game.** Automatic reconnaissance and initial multi-source intelligence fusion are implemented using server-local AI knowledge. It is not a magical sensor: only contacts known to eligible friendly AI groups are reported, and positions use Arma last-known target knowledge. Player groups and headless-client-local groups are not sensor sources yet. Tactical postures currently influence assignment scoring; they do not yet implement full combat doctrine.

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

- Registered reserve pools with role tags and priority.
- Queued, expiring reinforcement requests.
- Side- and role-compatible reserve selection and dispatch.
- Explicit reserve release and lifecycle tracking.

## Next development priorities
1. Validate AI target-knowledge reporting in dedicated-server missions.
2. Validate confidence calibration and contact classification in dedicated-server missions.
3. Implement reserve and reinforcement management.
4. Implement transport tasking and logistics.
5. Add headless-client locality handoff.
6. Build NR6-HAL mission/module compatibility adapters.
