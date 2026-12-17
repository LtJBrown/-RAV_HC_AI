# RAV HC AI 3.7.1

- Upgraded campaign snapshots to schema 3 while retaining schema 1/2 read compatibility.
- Added serializable asset transforms, direction vectors, alive/destroyed status, general and per-hitpoint damage, and fuel state.
- Added AI crew loadouts, damage, skill, rank, seat assignment, group settings, and waypoint persistence.
- Added opt-in recreation of missing vehicles whose last saved state was alive; destroyed combat assets remain destroyed.
- Added destroyed-airframe recreation for registered salvage wrecks.
- Added artillery queue persistence with unexpended rounds only; an already-issued burst is not replayed.
- Added safe air mission restoration for registered transport groups and fails stale CAS/ISR/CAP engagements pending fresh intelligence.
- Moved stable campaign registries into global commander context and added the new salvage ledgers to side filtering.
- Fixed backup-generation restoration so operation state comes from the backup that was actually selected.
