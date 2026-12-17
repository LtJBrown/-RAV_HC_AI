# Operational Logistics Command and Control — RAV_HC_AI 3.0.0

## Overview

3.0.0 establishes a single operational logistics control loop. It consolidates the previously staged 2.7–2.9 supply-network integration and adds demand-prioritized dispatch, pending-stock commitment accounting, and point-level outbound stock visibility.

## Commander-cycle order

The server commander cycle now executes the logistics stages in this order:

1. Fulfil existing point-level stock requests.
2. Build a shortage queue and prioritize forward points.
3. Queue physical depot-to-point deliveries using committed source stock.
4. Advance physical delivery convoys and their watchdog.
5. Generate the logistics readiness report.

The commander exposes `supplyNetworkState` and `supplyReadinessReport` through `rav_core_state`.

## Priority planning

Each shortage receives a delivery priority from 1 to 100. The default role weights are:

| Supply-point role | Base weight |
|---|---:|
| `FORWARD` | 60 |
| `FOB` | 50 |
| `DEFAULT` | 30 |
| `DEPOT` | 5 |

The planner adds up to 40 points based on proportional shortage severity. The final queue is sorted by priority before source selection. Configure role weights in `initServer.sqf`:

```sqf
missionNamespace setVariable ["rav_supply_network_role_priority", createHashMapFromArray [
    ["FORWARD", 60],
    ["FOB", 50],
    ["DEFAULT", 30],
    ["DEPOT", 5]
]];
```

Weights are clamped to 0–60; shortage severity contributes up to 40 points. Final delivery priority is clamped to 1–100. Existing requests created manually keep their supplied priority.

## Source-stock commitments

Before creating new requests, the manager totals deliveries in `QUEUED`, `WAITING_STOCK`, and `WAITING_ASSET` that have not reserved stock yet. These amounts are deducted from the source's available surplus during planning. When a new request is successfully queued, its amount is added to the in-memory commitment ledger for the rest of that manager cycle.

This prevents two forward points from both planning against the same unreserved depot surplus. Stock is still physically deducted only when the existing delivery processor dispatches a registered transport asset. Committed stock is not treated as physically reserved, and no inventory is created.

## Readiness report

Each active supply-point row includes:

- `stock`, `targetStock`, `resupplyThreshold`, and `lowCategories`.
- `outboundPendingByCategory`: queued shipments not yet deducted from the point.
- `outboundReservedByCategory`: shipments whose stock has already been deducted and is still reserved for a delivery.
- `projectedAvailableAfterPending`: current stock less pending outbound commitments. A negative value exposes a pre-existing overcommitment, such as multiple manually queued shipments against the same source stock.

The report also counts queued, waiting-for-stock, waiting-for-asset, in-transit, unavailable, failed, timed-out, expired, complete, recovered, and stock-lost deliveries.

## Delivery watchdog

The delivery processor applies `rav_supply_delivery_phase_timeout` (default 1,800 seconds; numeric values clamped to 60–21,600 seconds) to `TO_SOURCE`, `LOADING`, `TO_DESTINATION`, and `UNLOADING`. Legacy in-progress records without a phase clock receive a fresh clock on first inspection.

A timed-out delivery becomes `FAILED` with `failureCode = "PHASE_TIMEOUT"`. Its stock reservation and asset ownership are deliberately retained until physical recovery/inspection and explicit reconciliation:

```sqf
["DELIVERY_ID", "RETURN_TO_SOURCE"] call rav_fnc_reconcileSupplyDelivery;
["DELIVERY_ID", "MARK_LOST"] call rav_fnc_reconcileSupplyDelivery;
```

Use `RETURN_TO_SOURCE` only after confirming cargo was returned. `MARK_LOST` writes off the reservation. Neither action should be called before the convoy/cargo state is physically understood.

## Existing controls retained

```sqf
missionNamespace setVariable ["rav_supply_network_enabled", true];
missionNamespace setVariable ["rav_supply_network_interval", 60];
missionNamespace setVariable ["rav_supply_network_resupply_fraction", 0.50];
missionNamespace setVariable ["rav_supply_network_delivery_ttl", 7200];
missionNamespace setVariable ["rav_supply_network_min_source_surplus", 1];
missionNamespace setVariable ["rav_supply_delivery_phase_timeout", 1800];
```

## Validation limits

The included smoke test covers prioritization, source commitment accounting, report fields, and timeout classification using in-memory records. It does not simulate vehicle movement, crew locality, cargo loading/unloading, convoy recovery, or multiplayer behavior. Arma Addon Builder compilation and dedicated-server testing with the mission's actual mod set are required before production use.
