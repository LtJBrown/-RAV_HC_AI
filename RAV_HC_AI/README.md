# RAV_HC_AI
**Revamped Artificial Leader** — a compatibility-first Arma 3 AI commander modernization project informed by NR6-HAL.

## Current status — 0.3.0 development scaffold

The project now contains:
- Server-side core initialization and a bounded scheduler.
- Mission objective registration and removal.
- Friendly force assessment.
- Objective assignment with priority, distance, and capacity limits.
- Server-side intelligence contact reporting with expiry.
- Coarse objective threat/defense estimates.
- DEFEND, REINFORCE, ATTACK, and HOLD planning recommendations.

**This is not yet a complete or verified NR6-HAL replacement.** Intelligence reports are supplied by mission scripts; automatic enemy detection is not implemented. Tactical postures influence assignment scoring, while the current execution layer still issues basic MOVE waypoints.

## Design rules
- Strategic state is server-authoritative.
- Autonomous tasking is limited to server-local AI-only groups.
- Player-containing groups are excluded from autonomous movement orders.
- Headless-client locality handoff is not implemented yet.
- Mission authors retain control of mission-wide `CfgRemoteExec` policy.
- SQF source is canonical; generated SQFC should only be adopted after compiler parity is verified.
- Do not claim ACE3, ACRE2, RHS, CUP, SOG, or other mod compatibility until integration tests pass.

## Repository layout
- `addons/rav_core`: initialization, state, diagnostics, scheduler, group snapshot.
- `addons/rav_commander`: objective API, intelligence store, force/threat assessment, tactical recommendations, assignment and waypoint execution.
- `addons/rav_compat`: reserved for NR6-HAL mission-facing compatibility.
- `addons/rav_transport`: planned transport state machine.
- `addons/rav_reinforcements`: planned force pool and reinforcement selection.
- `docs`: architecture, audit, compatibility, integration and test notes.
- `tests`: planned mission-based regression scenarios.

## Build
Install HEMTT and Arma 3 Tools. From this project directory run:

```powershell
hemtt check
hemtt build
```

The project configuration is `.hemtt/project.toml`. A successful package build and in-game test have **not** yet been recorded.

## Important next validation
1. Run `hemtt check` and fix all reported errors.
2. Build PBOs with `hemtt build`.
3. Load on a disposable dedicated-server mission with CBA enabled.
4. Test objective registration, contact expiry, force assessments, player-group exclusion, locality changes, and waypoint ownership.
5. Only then expand tactical behaviors and legacy module compatibility.
