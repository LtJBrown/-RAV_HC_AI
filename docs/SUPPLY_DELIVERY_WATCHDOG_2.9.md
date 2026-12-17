# Supply Delivery Watchdog — RAV_HC_AI 2.9.0

## Purpose

2.9.0 completes the commander integration for the existing 2.8.0 logistics manager/report and adds a bounded watchdog for physical convoy phases. The watchdog prevents a delivery from remaining indefinitely in a transit phase when a vehicle cannot reach its next state.

## Commander integration

The commander cycle now runs these supply stages in order:

1. Fulfil existing point-level supply requests.
2. Evaluate shortages and queue same-side depot deliveries.
3. Advance the physical delivery state machine.
4. Generate the supply readiness report.

The resulting manager state and report are exposed through `rav_core_state` as `supplyNetworkState` and `supplyReadinessReport`.

## Phase timeout

Set the timeout in `initServer.sqf`:

```sqf
missionNamespace setVariable ["rav_supply_delivery_phase_timeout", 1800];
```

The default is 1,800 seconds (30 minutes). The delivery processor clamps numeric values to 60–21,600 seconds. Invalid values use the default.

The watchdog applies independently to `TO_SOURCE`, `LOADING`, `TO_DESTINATION`, and `UNLOADING`. A fresh `phaseStartedAt` timestamp is written whenever a delivery enters a new phase. Existing in-progress records without a phase timestamp receive one on their first watchdog pass, so legacy deliveries are not immediately timed out using their original queue time.

When a phase exceeds the limit, the delivery becomes `FAILED` with `failureCode = "PHASE_TIMEOUT"`, `timedOutPhase`, `phaseTimedOutAt`, and a diagnostic `failureReason`. The source stock reservation remains unresolved, and the transport asset remains assigned to the failed delivery. This is deliberate: the system cannot know whether cargo was loaded, where the convoy stopped, or whether the stock survived.

## Reconciliation

After the convoy has been physically recovered/inspected, use the existing reconciliation API:

```sqf
["DELIVERY_ID", "RETURN_TO_SOURCE"] call rav_fnc_reconcileSupplyDelivery;
["DELIVERY_ID", "MARK_LOST"] call rav_fnc_reconcileSupplyDelivery;
```

`RETURN_TO_SOURCE` credits the original active source point; use it only after confirming the cargo was returned. `MARK_LOST` closes the reservation without refunding stock. Both actions release the delivery-owned transport assignment through the existing reconciliation function.

## Reporting

`rav_fnc_getSupplyReadinessReport` retains `deliveriesFailed` and adds `deliveriesTimedOut`, counting failed records whose `failureCode` is `PHASE_TIMEOUT`.

## Validation limits

The included smoke test covers timeout decisions and report classification using in-memory records. It does not simulate vehicle physics, crew locality, convoy recovery, cargo loading, inventory return, or a dedicated-server session. Validate those behaviors with the mission's actual mod set before production use.
