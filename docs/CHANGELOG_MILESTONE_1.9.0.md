# Milestone 1.9.0 — Combined-Arms Support Asset Coordination

## Added
- Mission registration and unregistration for server-local AI combat-support groups with ARMOR, ANTI_ARMOR, ANTI_AIR, MECHANIZED, and GENERAL roles.
- Manual support-request API and automatic support requests driven by recent side-scoped ARMORED, AIR, and GROUND_VEHICLE intelligence tracks.
- Priority/role/distance-based asset allocation and one tagged support waypoint per registered group.
- Terrain-adjusted support staging positions with bounded approach-corridor risk comparison.
- Support request lifecycle: QUEUED, DEPLOYING, ON_STATION, WAIT_LOCALITY, RELEASE_PENDING, and terminal states.
- Release/unregister recovery restores original group settings and saved current waypoint when locality permits.
- Diagnostics and smoke test for support asset and request registries.

## Changed
- Ordinary objective assignment excludes registered combat-support groups.
- Reserve and transport registration reject groups already registered as combat-support assets.
- Commander cycle now generates and processes intelligence-driven support requests and records support telemetry.
- Version metadata and tactical/roadmap/test documentation updated to 1.9.0.

## Limitations
- Support assets must be mission-placed and explicitly registered.
- System issues movement/staging tasks only; direct fire, artillery, CAS, and aircraft control are not implemented.
- No PBO compilation or Arma runtime test was performed as part of source packaging.
