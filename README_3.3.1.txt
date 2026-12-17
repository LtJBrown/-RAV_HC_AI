RAV HC AI 3.3.1 — COMMANDER VALIDATION AND HARDENING

This source patch builds on RAV 3.3.0 independent commanders.

Included:
- Strict observer-side intelligence isolation and rejection of unscoped reports.
- Safe commander-context switching; nested entry is rejected.
- Read-only commander isolation validator.
- Global Core shutdown enforcement at each commander entry point.
- Three-side Altis dedicated-server validation mission.
- Smoke test and manual multiplayer checks for player takeover and HC locality.

Install with APPLY_3.3.1.txt. The source patch must be merged into the existing
RAV source tree; it is not a stand-alone full mod directory.
