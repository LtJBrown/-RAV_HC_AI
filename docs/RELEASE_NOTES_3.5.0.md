# RAV HC AI 3.5.0 — Artillery and Fire Support

## Added
- Side-isolated artillery battery registry for existing AI-operated artillery platforms.
- Fire mission queue with target freshness validation, explicit approval option, battery allocation, physical magazine inspection and actual artillery firing command.
- Danger-close friendly/civilian checks and configurable no-fire circles.
- Counter-battery request generation only from fresh observer-side `ARTILLERY` AI_SENSOR reports with bounded confidence and error.
- Per-side diagnostics for queued, fired, complete, waiting, rejected and aborted fire missions.

## Safety and limitations
- RAV does not spawn guns or create ammunition.
- Fire missions use `commandArtilleryFire` with an actual magazine class. Arma's command accepts a magazine class and burst count; a burst cannot exceed that magazine's capacity, so RAV clamps each request to the available physical magazine and reserved rounds. <https://wiki.arma3.io/commands/commandArtilleryFire.html>
- Counter-battery does not query hidden enemy positions. It uses a fresh observer-side report.
- Artillery execution requires the firing vehicle to be server-local and crewed by AI.
- No PBO compile or in-game firing test has been completed.
