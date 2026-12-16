# Milestone 1.1.2 — Operational behavior completion pass

## Implemented
- Automatic, deduplicated reinforcement requests generated from objective threat and friendly-force assessments.
- Conservative need thresholds and group counts based on force ratio.
- Five-minute cooldown before retrying a completed/failed automatic request.
- Explicit supply-point service adapter for vehicle ammunition, fuel, repair, and group repair/medical actions.
- Service operations validate server locality, side ownership, proximity, target state, and stock before consuming one stock unit.
- Commander state records automatic reinforcement request count.

## Boundaries
- Reinforcements use only mission-registered reserve groups; no unit spawning.
- Supply services are explicit mission calls, not automatic field service or physical cargo simulation.
- AMMO/FUEL service applies to vehicles. REPAIR supports vehicles/groups. MEDICAL supports groups.
- No headless-client locality handoff, automatic player-group control, or NR6-HAL compatibility adapter is included.
- Runtime behavior still requires Addon Builder compilation and Arma testing.
