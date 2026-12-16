# Regression and Multiplayer Test Plan

## Build/static checks
- Build all addon PBOs with Arma 3 Tools Addon Builder on a clean checkout.
- Config parse and addon dependency validation.
- Function registration/path validation.
- SQF lint and undefined-variable review.
- SQF/SQFC generated parity check, once SQFC pipeline is approved.

## Runtime matrix
| Scenario | Required |
|---|---|
| Singleplayer editor mission | Yes |
| Hosted multiplayer, 2 clients | Yes |
| Dedicated server, 2 clients | Yes |
| Dedicated server + 1 HC | Yes |
| Dedicated server + 2 HCs | Later |
| JIP during active commander cycle | Yes |
| Player joins/leaves AI group | Yes |
| Group leader locality migrates | Yes |
| HC disconnects/reconnects | Yes |

## Behavioural regression cases
- Friendly AI with no known enemies produces no automatic hostile contacts.
- A server-local AI group reports only hostile targets present in its Arma target knowledge.
- Reported position matches targetKnowledge last-known position, not the target current position.
- A west-side sensor report does not influence east-side objective assessments (and vice versa).
- Multiple friendly groups seeing the same hostile group refresh one side-scoped contact.
- Contact strength reflects distinct observed entities, not the hidden full enemy group roster.
- Contacts expire after sensor observation stops.
- Player-containing groups and HC-local groups are not scanned as sensor sources in this milestone.
- Commander starts with no objectives.
- Commander starts with objectives but no enemy intel.
- Enemy contact beyond legacy reported distance limits.
- Ground transport with driver/co-driver and infantry cargo.
- Air transport with cargo and safe/unsafe LZ.
- Passenger group spots enemy while boarding.
- Transport asset destroyed during each transport state.
- Passenger group leader killed during transport.
- Artillery selection with HE, smoke, illumination and modded ammunition.
- Aircraft RTB when pylon ammo is depleted but magazine count is stale.
- Reinforcement selection with known AT/AA/air/armor threats.
- Exhausted squads combine and preserve role/loadout.
- JIP client receives correct commander status without duplicate initialization.

## Reconnaissance-specific observations
Record the observer group, target side, target age, targetKnowledge last-seen position, error margin, generated contact ID, confidence, and contact expiry. Confirm RAV never substitutes the hostile object's live position for the reported last-known position.

## Performance measurements
Capture server FPS, HC FPS, scheduler cycle duration, time spent in terrain sampling, number of groups evaluated, number of remote executions, number of waypoints created/deleted, transport retries and cache/un-cache churn.


## Milestone 0.5 intelligence fusion tests

1. Place two or more server-local AI groups on the same friendly side with line of sight to one hostile group.
2. Confirm the scanner reports one side-scoped track for the hostile group, not one track per observer.
3. Confirm `sourceCount` reflects distinct reporting groups and `errorMargin` decreases when a more accurate report is fused.
4. Move the hostile group between observations and confirm the reported position remains based on target knowledge, not a live position read.
5. Test infantry, tank, aircraft, ship, ground vehicle, and static weapon contacts; verify their category values.
6. Confirm objective threat scoring weights armor and aircraft above infantry while reducing uncertain-position contributions.
7. Confirm player-containing groups and headless-client-local groups are not used as sensor sources.
8. Confirm contacts expire when no fresh AI observation arrives.

## Milestone 1.0 logistics recovery tests

1. Dispatch a delivery and force the vehicle/crew locality failure; confirm status becomes `FAILED` and source stock remains deducted.
2. Reconcile with `RETURN_TO_SOURCE`; confirm the exact reserved quantity is added once, status becomes `RECOVERED`, and the reservation flag clears.
3. Attempt a second reconciliation of the same record; confirm it is rejected and stock does not change.
4. Reconcile another failed delivery with `MARK_LOST`; confirm no inventory is refunded and status becomes `STOCK_LOST`.
5. Remove or deactivate the source point before `RETURN_TO_SOURCE`; confirm reconciliation is rejected and the reservation remains intact.
6. Expire a `TO_SOURCE` delivery while the source point is active; confirm the reserved stock is returned and the record becomes `EXPIRED`.
7. Expire a `TO_SOURCE` delivery after the source point is removed; confirm it becomes `FAILED` with the reservation retained for manual reconciliation.
8. Confirm recovery only releases the transport asset if its recorded `requestId` still matches the delivery ID.
9. Confirm a destroyed/non-local transport asset is marked `LOST`, never `AVAILABLE`.


## Milestone 1.1 diagnostics tests
- Run diagnostics with no registered mission records; expect zero warnings.
- Register valid objectives, reserves, transport assets, supply points, and deliveries; verify counts.
- Create an objective without a valid ID/position and verify a warning.
- Register a null/deleted reserve group or non-local available reserve and verify a warning where the record can be constructed in a test harness.
- Register an available transport asset with a destroyed or non-local vehicle and verify a warning.
- Corrupt a supply stock category with a negative or non-numeric value and verify a warning.
- Create a FAILED delivery with stockReserved=true and verify explicit reconciliation warning.
- Confirm the diagnostic function does not mutate any mission state records.
- Confirm the returned HashMap is stored in `rav_last_diagnostics` and warnings appear in the server RPT.
