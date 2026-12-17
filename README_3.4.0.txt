RAV HC AI 3.4.0 — ADVANCED STRATEGIC COMMAND

This milestone extends the three independent side commanders with:
- AUTO, OFFENSIVE, DEFENSIVE and BALANCED doctrine settings per side.
- RAV Strategic Sector Eden modules with radius, priority, capture duration
  and initial owner.
- Server-authoritative sector ownership, uncontested capture progress and
  contested-zone state. Ownership is shared campaign/world state; each side
  retains its own derived strategic picture and frontline assessment.
- Friendly/enemy/contested sector anchors for each commander's frontline view.
- Dynamic priority bonuses for objectives near contested, capturing or enemy-
  controlled sectors. Mission-defined base priority is retained.
- Independent reserve retention percentage and minimum reserve count. Severe
  local force collapse may override the retention floor.
- Per-side strategic doctrine application during the side's normal commander
  decision cycle.

INSTALLATION: see APPLY_3.4.0.txt. Apply the 3.3.1 validation patch first.
Run tests/strategic_command_smoke.sqf on a disposable server mission.

NOT YET IMPLEMENTED: artillery/fire missions, aviation tasking, persistent
campaign storage, saved commander memory and post-restart battlefield restore.
Those remain later milestones, not placeholder features in this release.
