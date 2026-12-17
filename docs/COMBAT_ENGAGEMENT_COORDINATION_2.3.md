# Combat Engagement Coordination — 2.3.0

## Purpose

RAV 2.3.0 coordinates direct-fire target assignment across multiple registered combat-support assets. It prevents lower-priority assets from duplicating an existing target engagement when they can service another valid target, and permits a better-suited asset to take over a claim. Claims are rebuilt each commander execution cycle; they are not long-lived locks and do not replace fresh target validation.

## Target claims and handoff

`rav_fnc_claimCombatTarget` manages one-cycle target claims. The claim key includes the friendly side and target network ID, so opposing friendly sides do not block each other's claims. A claim record includes request ID, asset ID, combined score, support role, selected weapon profile, and claim timestamp.

`rav_fnc_executeCombatSupport` now:

1. Processes non-stationed requests first so stale engagements are cleared before new claims are allocated.
2. Sorts ON_STATION requests using request priority, registered asset priority, role match, and engagement continuity.
3. Scores every valid live entity carried by a fresh AI_SENSOR contact.
4. Skips targets already claimed by a higher-scored asset, then evaluates other known entities in the same contact.
5. Allows a higher-scored candidate to take over an existing same-side claim. The superseded request has its operator/vehicle engagement cleared before the new asset receives its order.
6. Publishes `rav_combat_target_claims` and per-cycle counters in the returned execution HashMap.

This is task-level deconfliction, not a guarantee of exclusive AI fire. Normal Arma AI behavior may independently engage targets under its own combat mode. RAV direct-fire orders remain limited to the existing three new orders per cycle.

## Weapon engagement envelope

`rav_fnc_evaluateCombatWeaponEnvelope` evaluates the selected turret's available loaded magazines against each weapon muzzle's configuration. It enumerates `CfgWeapons.muzzles[]`, calls Arma's `compatibleMagazines [weapon, muzzle]` query (which resolves direct magazine lists and `CfgMagazineWells`), and then reads the AI `minRange`, `midRange`, `maxRange`, and corresponding probability values from each muzzle's firing modes where present. This matters for vehicles and modded weapons that have separate cannon, coaxial, missile, or launcher muzzles.

The values are treated as AI engagement preferences, not ballistics or guaranteed hit/penetration limits. RAV uses the range probability curve to rank candidate weapons, rejects targets beyond the known effective maximum, and applies the registered asset/role range as an outer ceiling. Incomplete modded weapon configs use an explicitly reported role-range fallback; they are not silently rejected solely for missing range fields.

The selected weapon class, muzzle, firing mode, and compatible loaded magazine are recorded in the support request for telemetry. The final weapon/muzzle selection remains with Arma's AI vehicle weapon system; this helper does not force a weapon switch or promise that a particular muzzle will fire. If a mod weapon is missing from the loaded config view, RAV uses the bounded role-range fallback only when the platform profile already has loaded ammunition available; it reports this as uncertain rather than inferring a weapon capability from the class name.

## State and telemetry

- `missionNamespace getVariable ["rav_combat_target_claims", createHashMap]` returns this cycle's current claims.
- `rav_core_state.combatExecutionState` exposes `activeTargetClaims`, `duplicateTargetsAvoided`, `targetHandoffs`, `requestsWithoutUniqueTarget`, `weaponEnvelopeChecks`, `weaponEnvelopeRejected`, and `weaponEnvelopeFallbacks`.
- `rav_core_state.combatTargetClaims`, `combatTargetHandoffs`, and `combatDuplicateTargetsAvoided` provide common summary counters.
- Each support request records `targetAssignmentStatus`, `targetAssignedToAsset`, `competingTargetId`, and selected weapon-envelope information when available.

## Test

Run on a dedicated server in a disposable mission:

```sqf
[] execVM "tests\\combat_deconfliction_smoke.sqf";
```

This test does not enable live fire. It tests first-claim creation, higher-score handoff, lower-score rejection, request claim refresh, side-scoped claims, invalid claims, bounded unknown-config weapon-range fallback, and execution telemetry.

## Limits

- Target claims arbitrate only assets represented by RAV support requests in the same commander cycle.
- Target claims use network ID strings and are refreshed from currently valid requests each execution pass.
- Weapon range values are AI configuration preferences, not a physical ballistic model.
- Muzzle and magazine compatibility is queried from the running Arma config using `compatibleMagazines [weapon, muzzle]`; incomplete or unavailable mod configs can still require the explicitly bounded unknown-config fallback.
- Weapon class telemetry does not force a specific turret muzzle to fire.
- No artillery fire missions, aircraft weapon tasking, remote turret commands, HC handoff, or mod-specific fire-control adapters are added here.
- PBO compilation and in-game multiplayer testing remain necessary.
