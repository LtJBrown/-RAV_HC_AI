# Milestone 0.7 — Ground transport management

## Added
- Transport asset registration and unregistration.
- Transport request queue for existing AI passenger groups.
- Manual asset release with an onboard-passenger safety check.
- Compatible vehicle selection by side, role, capacity, locality, and priority.
- State machine: QUEUED, TO_PICKUP, BOARDING, EN_ROUTE, DISEMBARKING, COMPLETE.
- Failure states for expiry, vehicle loss, and boarding timeout.
- Commander-cycle integration and transport state-change diagnostics.

## Safety and scope
- Server-authoritative; no spawning or teleporting.
- Player-containing passenger groups are rejected.
- Transport vehicle and passenger groups must be server-local AI.
- Ground transport only. No route threat analysis, LZ selection, HC handoff, or automatic stranded-passenger recovery.
- Source-only development milestone. Arma runtime testing and Addon Builder PBO compilation remain outstanding.
