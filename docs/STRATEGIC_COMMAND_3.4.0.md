# RAV 3.4.0 — Strategic Command

## Commander doctrine

Each side instance owns `rav_commander_doctrine`, `rav_commander_reserve_percent`, and `rav_commander_minimum_reserves`. `rav_fnc_setCommanderDoctrine` accepts:

```sqf
[west, "OFFENSIVE", 25, 1] call rav_fnc_setCommanderDoctrine;
[east, "DEFENSIVE", 30, 2] call rav_fnc_setCommanderDoctrine;
[resistance, "BALANCED", 20, 1] call rav_fnc_setCommanderDoctrine;
```

Doctrines:
- `AUTO`: retain the existing threat/force-ratio tactical decision policy.
- `OFFENSIVE`: favor ATTACK when local force ratio and hostile-track confidence support it; otherwise reinforce threatened sectors.
- `DEFENSIVE`: favor DEFEND under local pressure and avoid initiating attacks without a threat requirement.
- `BALANCED`: preserve the existing decision unless a contested/hostile sector or a significant local force deficit justifies a posture/urgency adjustment.

Doctrine does not override the commander’s safety checks, locality limits, target-knowledge requirements or existing player-group exclusions.

## Sector ownership and frontline

Place `RAV Strategic Sector` modules in Eden. Each defines a shared sector ID, map position, control radius, strategic priority, capture duration and initial owner. The global `rav_sector_control_state` map is the authoritative ownership/capture record. It is shared because a sector cannot have different owners for different commanders. Each side separately derives `rav_strategic_picture`, `rav_strategic_frontline` and `rav_sector_states` in its own commander context.

A sector is `NEUTRAL`, `UNGUARDED`, `CONTROLLED`, `CAPTURING` or `CONTESTED`. Capturing requires at least one living group of a single side in the control radius and no opposing side present. Competing sides interrupt an uncontested capture timer. The current model is a bounded presence/zone-control mechanic, not a full infantry building-clearing or ticket-based capture simulation.

The frontline picture calculates friendly, enemy-controlled and contested sector centroids. Objectives near a contested, capturing or enemy-controlled sector receive a bounded priority bonus. The objective's `basePriority` remains intact so repeated cycles do not compound bonuses.

API:

```sqf
["SECTOR_NORTH", getMarkerPos "sector_north", 1200, 85, 180, east]
    call rav_fnc_registerSector;
```

## Reserve management

The doctrine settings include a percentage and minimum count of side-owned reserve groups to retain. Normal dispatch will not reduce available reserves below the calculated floor. If an objective's assessed force ratio falls below `0.35`, the emergency rule releases the retention floor for that request. RAV still uses only pre-registered groups; it does not spawn replacements.

## Current limits

- Sector ownership is computed from authoritative server-visible force presence, not from intelligence. This is intentionally distinct from side-specific enemy contacts.
- Sectors do not yet generate full frontline missions, patrol routes, logistics demand, or occupation garrisons by themselves.
- Doctrine changes posture/urgency selection; it is not a complete operational art planner.
- Reserve retention is a dispatch floor, not a strategic force-generation system.
- Artillery, aviation and campaign persistence remain later milestones.
