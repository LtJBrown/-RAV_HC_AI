# Milestone 0.8 — Logistics stock and supply requests

## Added
- Mission-defined, side-owned supply points with ATL positions.
- Separate AMMO, FUEL, REPAIR, and MEDICAL inventory balances.
- Server-side stock additions and validation.
- Prioritized, expiring supply requests.
- Atomic full-quantity fulfillment; requests wait when stock is insufficient.
- Supply-point removal marks outstanding requests unavailable.
- Commander-cycle processing and fulfillment counters.

## Scope and limitations
This milestone implements a mission-side inventory ledger and request queue. It does not physically transport supplies, rearm/refuel/repair/heal units or vehicles, calculate consumption, or synchronize with mod-specific logistics systems. Those require separate adapters and in-game validation.
