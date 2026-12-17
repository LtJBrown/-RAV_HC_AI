# Changelog — 2.6.0 Tracked and Modded Vehicle Recovery

## Added
- Added config-driven vehicle recovery profile resolution using the inherited `CfgVehicles` simulation.
- Added TankX tracked recovery through a rope-only PhysX winch path; native `setTowParent` is never called on TankX targets.
- Added class-specific and simulation-wide profiles for modded vehicle targets and recovery platforms.
- Added per-class custom recovery callbacks while retaining the 2.5.0 global recovery handler.
- Added telemetry for tracked winch dispatches, operations, completions, profiled vehicles, and custom handler usage.
- Added a non-physical tracked/modded recovery smoke test for profile selection, unsupported native tow rejection, and manager statistics.

## Changed
- Updated recovery-platform registration to accept explicitly profiled nonstandard simulation vehicles.
- Updated recovery dispatch, rope validation, arrival, and cleanup to branch correctly between native CarX towing and rope-only tracked winching.
- Updated commander recovery telemetry and version metadata to 2.6.0.

## Compatibility and limits
- Modded CarX/TankX subclasses are recognized from their resolved simulation value.
- Other custom simulations require a mission profile or a custom recovery callback.
- Rope-only TankX recovery depends on the vehicle mods' actual rope/PhysX behavior and requires in-game validation.
- No vehicle, crew, ammunition, fuel, or repair stock is spawned by this milestone.

## Validation
- Static SQF/config structure checks, GitHub-baseline source/reference checks, ZIP integrity, and manifest parity only.
- Arma Addon Builder compilation and dedicated-server physics/runtime tests have not been performed.
