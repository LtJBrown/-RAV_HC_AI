# RAV HC AI 3.3.1 — Commander Validation and Hardening

## Added/hardened
- Strictly side-scoped intelligence state: unscoped legacy reports are not copied into every commander and are rejected once independent instances are active.
- Nested commander context switches are rejected to prevent overwriting the saved context backup.
- Read-only `rav_fnc_validateCommanderIsolation` audits side-owned objectives, intelligence, assets, supply/transport/reinforcement/recovery registries, scheduler settings and side-specific group snapshots.
- Direct commander cycle calls respect the global RAV Core disabled state, not only the scheduler's outer loop.
- Three-side Altis test mission creates BLUFOR, OPFOR and Independent forces and registers per-side objectives, combat assets, reserves, transport, recovery, supply and intelligence.
- Automated contact-isolation and Core-stop checks supplement the manual player-takeover and HC-locality checks.

## Validation status
Static source/config checks only. The included Altis test mission has not been run in Arma. Player takeover, headless-client locality, PBO build and dedicated-server performance still require live testing.
