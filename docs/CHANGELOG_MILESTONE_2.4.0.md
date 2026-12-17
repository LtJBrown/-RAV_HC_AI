# Changelog — 2.4.0 Combat Asset Management

## Added
- Added pre-deployment condition checks for idle registered assets, not only assets already assigned to a support request.
- Added server-side combat-asset condition management for fuel, vehicle damage, loaded ammunition, living personnel, casualty counts, and living crew injuries.
- Added threshold-driven withdrawal to registered same-side supply points with stocked FUEL, REPAIR, AMMO, and MEDICAL categories.
- Added service actions through the existing supply-point inventory API; every successful action consumes stock.
- Added immediate support-request requeue on withdrawal so the normal allocator can reassign the request while the worn-down asset returns for service.
- Added casualty attrition tracking and a `NEEDS_REINFORCEMENT` asset state; casualties are recorded but personnel are never respawned.
- Added management telemetry and a safe empty-state smoke test.

## Changed
- Integrated combat-asset management between support allocation and direct-fire execution so withdrawing assets cannot receive new engagement orders.
- Added initial registered personnel strength to combat-asset records.
- Updated commander/mod version metadata to 2.4.0.

## Removed
- None.

## Validation
- Static SQF/configuration structure checks, registration/source checks, patch manifest parity, and ZIP integrity checks only.
- No Arma 3 Addon Builder compilation or dedicated-server runtime test has been performed.
