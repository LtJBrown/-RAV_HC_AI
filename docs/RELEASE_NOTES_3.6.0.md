# RAV HC AI 3.6.0 — Aviation Warfare

## Added
- Existing AI aircraft registration with transport, CASEVAC, CAS, ISR, CAP and recovery roles.
- Air mission request/state machine with side ownership, crew/fuel/readiness validation, landing-zone checks, no-fly altitude bands and artillery impact-area separation.
- Transport/CASEVAC boarding and unloading requests use normal AI boarding/get-out orders; no unit teleporting or aircraft spawning.
- ISR/CAP loiter tasking and CAS staging against fresh observer-side AI_SENSOR contacts.
- Air mission diagnostics and Eden modules for aircraft, landing zones and no-fly volumes.

## Safety and limitations
- RAV does not spawn aircraft, teleport passengers or fabricate target knowledge.
- CAS positions are staging coordinates; the aircraft's normal AI sensors and weapons logic still determine whether it can engage.
- Landing behavior, AI boarding and waypoint/airframe compatibility require validation with the exact base-game and modded aircraft in use.
- No PBO compile or dedicated-server flight test has been completed.
