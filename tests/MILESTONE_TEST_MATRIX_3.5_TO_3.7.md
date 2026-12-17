# RAV 3.5–3.7 validation matrix

These tests are server-side smoke tests and are not a substitute for a live dedicated-server session.

| Test | Preconditions | Expected result |
|---|---|---|
| `artillery_system_smoke.sqf` | One registered AI battery with physical ammunition | Reads current magazine stock, queues a held manual fire request, aborts it without firing |
| `aviation_system_smoke.sqf` | One registered AI aircraft; suitable side/contact | Confirms readiness and queue/abort path before the next aircraft scheduler cycle |
| `campaign_persistence_smoke.sqf` | RAV Persistent Campaign module enabled; mission profile namespace loaded | Saves a snapshot, parses it back, and verifies schema/side/sector arrays |

## Required multiplayer validation
- Artillery: local gun vs HC-owned gun; low reserve; depleted magazines; danger-close BLUFOR/civilians; stale contact; blocked no-fire zone; battery destroyed during a mission; simultaneous requests.
- Aviation: helicopter and plane; fixed-wing runway zones; contested/no-fly volumes; pilot loss; passenger locality changes; boarding and unloading; fuel reserve; stale contact; aircraft destroyed.
- Persistence: restart with an unchanged mission/profile; missing stable IDs; deleted/destroyed assets; corrupt primary snapshot with backup fallback; changed mission ID; schema mismatch; server profile without write access.

Do not call these milestones runtime-verified until the matrix has been executed with the target mod set and dedicated-server build.
