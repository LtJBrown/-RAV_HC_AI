# RAV Intelligence and Tactical Decisions — Milestone 0.3

## Scope

This milestone adds a mission-fed intelligence contact store and a coarse objective threat/defense assessment. It does not add autonomous detection sensors. Mission scripts, existing AI systems, or future sensor components must report contacts through the server API.

## Reporting a contact

Call on the server after validating the source:

```sqf
[
    "CONTACT_001",
    east,
    [4200, 5100, 0],
    8,       // estimated hostile strength
    0.8,     // confidence, 0..1
    "OPFOR patrol",
    900      // time to live, seconds
] call rav_fnc_reportContact;
```

The same contact ID refreshes/replaces the previous report. Contacts expire automatically during commander cycles. TTL is clamped to 10 seconds through 24 hours.

Remove a contact manually:

```sqf
"CONTACT_001" call rav_fnc_removeContact;
```

`sideUnknown` contacts are retained for diagnostics but are not counted as hostile threat until their side is identified. Civilian contacts are excluded from hostile threat scoring.

## Assessment model

For each registered objective, RAV calculates:

- Friendly groups and units within 1,500 metres.
- Hostile contact threat within 5,000 metres.
- Threat contribution = estimated strength × confidence × distance falloff.
- A coarse friendly-to-threat ratio.

This is an intentionally simple planning heuristic. It is not a casualty predictor, combat simulator, or line-of-sight sensor model.

## Tactical postures

| Posture | Trigger (initial heuristic) | Meaning |
|---|---|---|
| DEFEND | Threat present and friendly defense below 75% of threat | Protect objective / prioritize local defense |
| REINFORCE | Threat present but defense is not below the critical threshold | Maintain or improve local strength |
| ATTACK | No reported nearby threat, fewer than four friendly units, priority at least 50 | Objective is under-strength and may need forces |
| HOLD | None of the above | No immediate force imbalance |

Postures and urgency scores are stored in `missionNamespace` as `rav_tactical_decisions`. They influence objective assignment scoring. The current movement layer still uses MOVE waypoints; posture-specific combat formations, attack behaviors, and defensive positions are future work.

## Server state inspection

During a test mission, inspect:

```sqf
missionNamespace getVariable ["rav_objective_assessments", createHashMap];
missionNamespace getVariable ["rav_tactical_decisions", createHashMap];
missionNamespace getVariable ["rav_intel_contacts", []];
```

The latest summary is also stored in `rav_core_state` under `lastObjectiveAssessments`, `lastTacticalDecisions`, and `activeIntelContacts`.

## Safety and limitations

- The intelligence API is server-only. Do not expose it through remote execution without a validated reporting interface.
- Contact reports are supplied by the mission; no automatic enemy detection is implemented.
- Only registered objectives are assessed.
- The strength score is an estimate, not an exact unit count unless the reporting mission chooses to supply one.
- Unknown-side contacts do not influence threat scores.
- Existing waypoint execution remains limited to AI-only groups local to the server.
- Headless-client locality support is not implemented.
- No Addon Builder PBO packaging or in-game validation has yet been performed. Test on a disposable mission before operational use.
