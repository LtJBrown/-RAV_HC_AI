# Milestone 0.6 — Reinforcement management

## Added
- Explicit registration of existing server-local AI groups as reserve assets.
- Mission-defined reserve roles such as INFANTRY, ARMOR, AIR, and GENERAL.
- Queued reinforcement requests with side, objective, priority, role, group count, and expiry.
- Commander-cycle request processing.
- Role-compatible reserve selection using reserve priority and distance.
- MOVE waypoint dispatch to the requested objective.
- Reserve lifecycle states: AVAILABLE and DEPLOYED.
- Explicit release and unregister APIs.
- Registered reserves are excluded from ordinary objective allocation.

## Safety and scope
- RAV does not spawn units, teleport groups, or seize player groups.
- Only server-local, living, AI-only groups of the requested side are eligible.
- Headless-client-local reserves are skipped until locality handoff is implemented.
- Mission authors explicitly register reserve groups and submit requests.
- Tactical postures do not automatically dispatch reserves in this milestone.

## Validation
Source and call flow reviewed. No Addon Builder PBO build or Arma runtime test has been performed.
