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


## 3.6.1 aircraft wreck salvage
- Register a server-local AI aircraft, destroy it, and confirm the original flight asset becomes `LOST` while a wreck record is created.
- Register an AI-driven recovery truck with a distinct salvage-yard coordinate and tuned model-space offset. Confirm a request is assigned only to a same-side available truck.
- Verify approach, attachment, transport, detachment, and the persistent physical wreck at the salvage yard.
- Force wreck loss, truck loss, locality migration, and request expiry; confirm the request fails cleanly and the recovery asset is released where possible.

## 3.7.1 persistence and restart recovery
- Save/restart with opted-in live land vehicle, aircraft, artillery platform, and salvage truck. Verify position, orientation, fuel, global damage, hitpoint damage, AI crew loadout/seat, and waypoints.
- Save a missing-but-previously-alive opted-in vehicle and verify controlled recreation; separately save a destroyed combat vehicle and verify it is not revived.
- Save a destroyed opted-in aircraft wreck and verify a destroyed physical wreck is restored for salvage.
- Save an artillery mission mid-burst; restart and verify only remaining rounds persist and the restored mission waits for operator approval.
- Save active TRANSPORT/CASEVAC/personnel RECOVERY with stable passenger-group IDs and re-register those groups at startup. Verify those tasks queue; verify CAS/ISR/CAP do not reuse stale target locks.
- Save an in-progress wreck salvage and verify the wreck, salvage truck, and request are re-bound, then the tow restarts safely.
