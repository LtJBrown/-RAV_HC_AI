# Changelog — RAV_HC_AI 2.8.0

## Logistics integration and diagnostics
- Integrated the registered 2.7.0 supply-network manager into the live commander cycle.
- Added supply readiness reporting to the commander state after convoy processing.
- Changed low-stock reporting to use the configured role/category target stock and the manager's resupply threshold.
- Added delivery counts for waiting stock, waiting transport assets, unavailable points, expired deliveries, and completed deliveries.
- Renamed the inaccurate `noTransportAvailable` manager counter to `deliveryQueueRejected`; actual transport scarcity is represented by `WAITING_ASSET` in the delivery processor/report.
- Added defensive type handling for logistics interval, TTL, stock targets, and reserve controls.
- Increased generated delivery-ID time resolution to reduce same-second ID collisions.
- Updated project metadata to version 2.8.0.

## Compatibility
- Existing 2.7.0 supply point records and target-stock configuration remain supported.
- Existing delivery statuses and convoy state machine remain unchanged.
- `deliveriesQueued` retains its prior aggregate meaning.
