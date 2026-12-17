# Changelog — RAV_HC_AI 2.7.0

## Battlefield logistics automation
- Added scheduled shortage evaluation for registered supply points.
- Added same-side depot selection using source reserve surplus and distance tie-breaking.
- Added duplicate-delivery suppression and physical delivery queue integration.
- Added per-point supply readiness reporting and delivery state totals.
- Integrated the supply-network manager and report into the commander cycle.
- Added configurable stock targets, resupply threshold, scan interval, source reserve, and delivery TTL.

## Compatibility
- Uses existing supply point and transport/delivery records.
- No new stock, vehicles, crews, or cargo are spawned.
- Existing delivery reconciliation remains unchanged.
