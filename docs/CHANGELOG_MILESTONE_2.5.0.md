# Changelog — 2.5.0 Asset Recovery and Crew Replacement

## Added
- Added registration and removal APIs for existing AI-driven vehicle recovery platforms.
- Added bounded recovery dispatch and towing for eligible `CarX` combat vehicles using registered same-side recovery platforms and repair points.
- Added crew evacuation into recovery-platform cargo seats before native towing, with player and locality safeguards.
- Added tow timeout route retries, tow-detachment verification, and recovery failure handling that returns surviving evacuated crew near their original vehicle.
- Added a mission callback for simulation-specific recovery where native towing is unsupported.
- Added restoration of the original vehicle-crew roster and priority-based replacement from registered AI reinforcement reserves; cargo passengers are not assigned driver/turret seats.
- Added an `AWAITING_CREW` state; assets remain out of the available pool until required crew seats and readiness checks pass.
- Added recovery and crew-replacement smoke coverage, documentation, and telemetry.

## Changed
- Integrated recovery between combat-support allocation and the existing 2.4.0 service manager/direct-fire execution phases.
- Extended the asset manager to service an uncrewed recovered vehicle and require crew restoration before returning it to `AVAILABLE`.
- Extended the supply service's side validation for temporarily uncrewed recovered vehicles.
- Updated commander/mod version metadata to 2.5.0.

## Native towing limits
- Native `setTowParent` is used only when the target vehicle uses `CarX` simulation. Recovery platforms may use `CarX` or `TankX`. Other target simulations require a mission-specific recovery handler or external recovery.

## Removed
- None.

## Validation
- Static SQF/configuration structure checks, registration/source checks, manifest parity, and ZIP integrity checks only.
- No Arma 3 Addon Builder compilation or dedicated-server runtime test has been performed.
