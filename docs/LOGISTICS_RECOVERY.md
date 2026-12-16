# Logistics Recovery and Inventory Reconciliation

Milestone 1.0 adds an explicit recovery operation for a supply delivery in `FAILED` state. A failed convoy can be destroyed, captured, stranded, or still carrying its shipment; therefore the system never guesses whether the reserved stock survived.

## API

Run on the server after mission-side inspection:

```sqf
// Refund reserved stock to the original source point.
["DELIVERY_001", "RETURN_TO_SOURCE"] call rav_fnc_reconcileSupplyDelivery;

// Write off the reserved stock because the shipment is confirmed lost.
["DELIVERY_001", "MARK_LOST"] call rav_fnc_reconcileSupplyDelivery;
```

The function accepts only a delivery whose status is `FAILED`.

### RETURN_TO_SOURCE
- Requires the original source point to exist, remain active, and belong to the same side.
- Adds the reserved quantity back to the original category.
- Changes delivery status to `RECOVERED`.
- Records `STOCK_RETURNED_TO_SOURCE` in the reconciliation field.

### MARK_LOST
- Does not add stock to any inventory.
- Changes delivery status to `STOCK_LOST`.
- Records `RESERVED_STOCK_WRITTEN_OFF` in the reconciliation field.

Both actions clear the reservation flag and record a reconciliation timestamp. If the registered transport asset is still assigned to this delivery, its waypoints are removed when its crew is local and the asset is released. A destroyed or non-local asset is marked `LOST`, not `AVAILABLE`.

## Expiry correction

A delivery expiring before loading returns reserved stock only if its original source point still exists and is active. If that source is unavailable, the delivery becomes `FAILED` and retains its stock reservation for explicit reconciliation. This prevents inventory being silently recreated in a removed supply point.

## Operational cautions

- Never call `RETURN_TO_SOURCE` unless the shipment is confirmed to have remained with the source or was physically recovered.
- Use `MARK_LOST` when the shipment is confirmed destroyed, captured, or otherwise unrecoverable.
- Do not reconcile the same delivery twice; only `FAILED` records are accepted.
- These operations reconcile the virtual stock ledger. They do not simulate physical cargo objects or automatically refuel, rearm, repair, or heal assets.
