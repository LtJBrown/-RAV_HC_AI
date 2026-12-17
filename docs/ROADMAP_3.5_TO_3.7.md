# RAV HC AI — Follow-on Milestones

These are engineering scopes, not claims that the features are present in 3.4.0. Each milestone should follow a dedicated test harness and server-side validation before being advertised as ready.

## 3.5.0 — Artillery and Fire Support

1. Battery registry: side, firing group, platform, gun/turret selection, crew, tube count, readiness, range envelope, ammunition profile and minimum reserve.
2. Fire mission state machine: request, target validation, deconfliction, battery allocation, compute firing solution, mission approval, firing, splash/assessment, cease-fire and cooldown.
3. Ammunition model: magazines/round types, actual vehicle ammunition availability, per-mission expenditure and resupply integration. Avoid fabricated unlimited ammo.
4. Counter-battery: react only to valid, observed/estimated hostile firing-origin reports with age/error bounds; no omniscient live enemy positions.
5. Fire-support coordination: danger-close rules, friendly-force separation, airspace/sector deconfliction, no-fire areas, player approval options and abort on stale target.
6. Tests: gun class compatibility, range/altitude, moving target rejection, stale intelligence, friendly-fire exclusion, low ammo, concurrent requests, locality loss, mission cancellation.

## 3.6.0 — Aviation Warfare

1. Aircraft/crew registry and aircraft profiles for rotary-wing and fixed-wing platforms, including flight crew, seats, load capacity, serviceability and weapon compatibility.
2. Mission scheduler for transport, CASEVAC, ISR, CAS and air patrol with fuel, crew, threat, weather, runway/landing-zone and service constraints.
3. Flight task state machines with pickup, transit, ingress, station, egress, landing, unloading and recovery; locality and ownership safeguards.
4. Airspace deconfliction, no-fly areas, altitude corridors, separation from artillery and friendly ground forces, emergency abort and loss recovery.
5. Tests: modded aircraft compatibility, runway/LZ validity, crew loss, fuel exhaustion, weather rejection, contested airspace, target intelligence expiry, multiplayer locality.

## 3.7.0 — Persistent Battlefield

1. Versioned save schema for side commander config, sector ownership, objectives, logistics ledgers, asset status, reserve pools, mission events and strategic memory summaries.
2. Mission-author opt-in persistence provider: profileNamespace only where appropriate, or mission/server profile storage adapter; never silently write client state.
3. Safe serialization: store stable identifiers and normalized values, not raw Arma object handles, code values or unsanitized HashMaps.
4. Reconciliation on load: resolve world objects by persistent mission ID/variable, detect missing/destroyed objects, re-register live groups/vehicles, fail orphaned tasks and reconcile reserved stock.
5. Save cadence, atomic versioned snapshots, bounded backups, corruption handling, reset/migration path and administrator-controlled wipe.
6. Tests: restart with live assets, deleted vehicles, changed mission version, missing profiles, partial writes, schema upgrade, duplicate object IDs and server migration.

## Dependency order

Artillery consumes the intelligence, logistics and strategic sector systems. Aviation consumes transport, asset registration, recovery and strategic tasking. Persistence should be introduced only after the state ownership/API model stabilizes, and must save only canonical instance and world state. The milestones should not be combined into placeholder modules; implement each system's complete lifecycle and regression tests before advancing.
