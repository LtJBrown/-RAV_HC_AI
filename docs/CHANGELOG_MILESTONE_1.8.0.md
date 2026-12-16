# Milestone 1.8.0 — Coordinated attack movement

- Added coordinated SUPPORT_DEPLOYMENT, ASSAULT_ADVANCE, and RESERVE_COMMIT phases.
- Assault waits for support readiness or the 300-second setup timeout.
- Reserve elements stage until assault reaches the attack target area or the 420-second assault timeout.
- Committed reserves move to staggered second-line positions.
- Added role-aware ATTACK group and waypoint settings.
- Integrated phase gating with assignment processing and the coordinated operation loop.
- Added operation telemetry, diagnostics, regression plan, and a server-side smoke test.
- Hardened readiness checks so an overwatch assignment must match the current tracked target key; role and phase changes force the corresponding waypoint refresh.
- Prevented support readiness from being declared during a temporary recovery detour; stale phase records are removed when objectives are deactivated.
