# Battlefield Logistics Reliability — RAV_HC_AI 2.8.0

## Purpose

2.8.0 completes the 2.7.0 supply-network integration into the commander cycle and makes logistics reporting consistent with the configured supply targets.

## Commander-cycle integration

The commander now runs the supply stages in this order:

1. Fulfil existing point-level supply requests.
2. Evaluate automated supply-network shortages and queue physical deliveries.
3. Advance the physical convoy state machine.
4. Generate the read-only supply readiness report.

The cycle stores `supplyNetworkState` and `supplyReadinessReport` in `rav_core_state`. The supply manager remains server-only and rate-limited by `rav_supply_network_interval`.

## Readiness thresholds

Readiness now uses the same role-specific target stock and `rav_supply_network_resupply_fraction` as the automated manager. Each point row includes:

- `stock`: current category quantities.
- `targetStock`: configured role/category targets.
- `resupplyThreshold`: the active threshold fraction.
- `lowCategories`: categories below the configured threshold.

## Delivery status reporting

The report distinguishes queued requests, requests waiting for stock, requests waiting for a transport asset, deliveries in transit, unavailable endpoints, failed deliveries, expired deliveries, and completed deliveries. `deliveriesQueued` remains the total for `QUEUED`, `WAITING_STOCK`, and `WAITING_ASSET` states for compatibility with prior consumers.

`rav_supply_network_stats` now reports `deliveryQueueRejected` when the request API rejects a queue operation. It no longer labels that condition `noTransportAvailable`: lack of a registered/available transport is reported later by the delivery state machine as `WAITING_ASSET`.

## Safety and logistics rules

- The manager queues shipments only between active supply points on the same side.
- A source must retain its configured reserve plus the minimum source-surplus margin.
- The manager does not create inventory, vehicles, crews, or cargo.
- Physical movement, loading, unloading, and asset assignment remain with the existing delivery state machine.
- Existing timeout and manual stock-reconciliation rules remain authoritative.

## Controls

Existing 2.7.0 variables remain supported:

```sqf
missionNamespace setVariable ["rav_supply_network_enabled", true];
missionNamespace setVariable ["rav_supply_network_interval", 60];
missionNamespace setVariable ["rav_supply_network_resupply_fraction", 0.50];
missionNamespace setVariable ["rav_supply_network_delivery_ttl", 7200];
missionNamespace setVariable ["rav_supply_network_min_source_surplus", 1];
```

## Validation

Static SQF delimiter checks, report/manager source checks, patch-structure checks, and archive integrity checks only. Arma Addon Builder compilation and dedicated-server tests are still required for runtime validation, including actual convoy movement, vehicle locality, loading/unloading, and inventory reconciliation.
