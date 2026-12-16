# Milestone 0.9.0 — Physical Supply Delivery

## Added
- Physical supply delivery requests between registered, same-side supply points.
- Priority-based selection of existing registered ground transport assets.
- Capacity checks and server-local vehicle/crew requirements.
- Supply stock reservation at dispatch, preventing double allocation.
- Delivery state machine: QUEUED, WAITING_STOCK, WAITING_ASSET, TO_SOURCE, LOADING, TO_DESTINATION, UNLOADING, COMPLETE.
- Source stock is credited to destination stock only after the vehicle reaches the destination.
- Vehicle locality/loss failure state with explicit manual reconciliation requirement.
- Commander-cycle integration and delivery-state telemetry.

## Limitations
- Loading/unloading are logical inventory transitions; no physical cargo object is created.
- Ground transport only. No route threat analysis, automatic rerouting, HC locality handoff, or automated recovery.
- A vehicle/crew loss after stock reservation requires mission-side recovery and inventory reconciliation.
- This source milestone has not been compiled with Addon Builder or tested in Arma 3.
