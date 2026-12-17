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


## Milestone 1.2 objective assignment lifecycle regression

1. Register one objective with capacity 2 and assign three server-local AI-only groups. Confirm only two groups receive RAV objective assignments.
2. Run multiple commander cycles. Confirm the same groups retain their assignment records and do not receive a new waypoint each cycle.
3. Move one assigned group inside the configured arrival radius. Confirm its status becomes ARRIVED and it continues consuming objective capacity.
4. Move the arrived group outside the radius. Confirm RAV issues a new objective waypoint and returns it to ACTIVE.
5. Move the objective marker/registration position more than 150 m. Confirm the tracked group receives an updated RAV waypoint.
6. Unregister the objective. Confirm its assignments are cancelled and RAV-owned waypoints are removed when the group is server-local.
7. Add a player to an assigned group. Confirm RAV releases the assignment and does not redirect the player-containing group.
8. Change group locality away from the server. Confirm the record enters WAIT_LOCALITY, continues reserving capacity, and issues no remote command. Return locality to the server and confirm processing resumes.
9. Block a route in a disposable mission. Confirm RAV waits 240 seconds without measurable progress, retries at most twice, then marks the task FAILED and applies a 300-second cooldown before retrying that same objective.
10. Put a group in COMBAT while it is not making route progress. Confirm the stuck timer is deferred until it leaves COMBAT.
11. Call `[group myAIUnit] call rav_fnc_releaseAssignment;` and confirm status becomes RELEASED and only the RAV waypoint is removed. Repeat while the group is non-local and verify cleanup is deferred.
12. Run diagnostics and verify assignment counts and warnings match the mission state.

Record server/client RPT files and inspect waypoint lists before and after each cleanup test. The runtime tests above remain unperformed by the source build.


## Milestone 1.2.1 objective lifecycle hardening regression

1. Start with one ACTIVE assignment and verify exactly one waypoint named `RAV_HC_AI_OBJECTIVE` exists for its group.
2. Delete the RAV waypoint from the Eden/debug console while leaving the group outside its arrival radius and out of combat. On the next commander cycle, confirm RAV recreates one tagged MOVE waypoint and does not increment the stuck retry count. Repeat during COMBAT and confirm restoration is deferred until combat ends.
3. Move the RAV-tagged waypoint manually to a different position. Confirm cleanup/reissue removes the tagged RAV waypoint rather than leaving a duplicate behind.
4. Add unrelated MOVE, SAD, and CYCLE waypoints to the same group. Cause assignment cancellation or release; confirm unrelated waypoints remain.
5. Shift the objective less than 150 m and more than 150 m. Confirm the documented waypoint update behavior and ensure only one RAV-tagged waypoint remains.
6. Force waypoint issuance to fail in a test harness (for example, use an invalid/deleted group before dispatch); confirm the record becomes FAILED, RAV group variables clear when local, and the record does not retry during its cooldown.
7. Make the objective invalid while the group is non-local. Confirm CANCEL_PENDING continues to count against objective capacity until cleanup is possible.
8. Run diagnostics during ACTIVE, ARRIVED, WAIT_LOCALITY, RELEASE_PENDING, and CANCEL_PENDING states. Confirm counts and warnings reflect the actual state.

Capture the group waypoint list, `rav_commander_assignments`, diagnostics HashMap, and RPT output for each case.


## Milestone 1.3.0 tactical doctrine regression

1. Register an objective with `maxGroups` 4 and a defensive radius of 200 m. Assign four eligible groups and confirm the four defensive task positions are distinct and outside water where possible.
2. Introduce a hostile contact with confidence at least 0.30 and force the objective assessment into DEFEND, REINFORCE, ATTACK, and HOLD cases. Record the selected posture and reason for each case.
3. Confirm ATTACK waypoint position matches the selected last-known hostile track and never reads the hostile entity's live position for planning.
4. Change an existing objective from DEFEND to ATTACK and then HOLD while the group is already near its current target. Confirm the waypoint settings are refreshed even when the destination shift is under 50 m.
5. Move an attack track more than 50 m. Confirm RAV does not retarget repeatedly before the 120-second debounce, then updates the waypoint after the debounce expires.
6. Move the objective more than 150 m while in DEFEND or REINFORCE. Confirm the defensive slot/centre route is recalculated without changing the group's stable slot.
7. Release or cancel assignments in each posture. Confirm original behavior, combat mode, speed mode, and formation are restored, and only the RAV-tagged waypoint is deleted.
8. Confirm player-containing groups and non-server-local groups are never posture-commanded. Verify locality recovery resumes the current tactical task safely.
9. Run `[] execVM "tests\tactical_doctrine_smoke.sqf";` in a disposable mission and inspect `rav_test_tactical_doctrine_result` plus the server RPT.

## Milestone 1.4.0 coordinated objective operations
1. Register one ATTACK objective with at least three eligible same-side AI groups and a valid last-known hostile track. Confirm the strongest group receives ASSAULT, the second SUPPORT, and the remainder RESERVE.
2. Confirm SUPPORT receives a lateral support destination distinct from the assault track where terrain permits; RESERVE receives a staging destination between objective and hostile track.
3. Add/remove an assigned group and confirm role ranking remains deterministic and does not issue duplicate RAV waypoints.
4. Change the objective posture from ATTACK to DEFEND; confirm roles change to SECURITY/DEFENDER and groups move to separated ring slots.
5. Change posture to REINFORCE; confirm ANCHOR remains at the objective and RESERVE groups occupy separated inner staging positions.
6. Change threat and force ratio to produce CONTESTED; confirm the operation phase updates without changing objective owner/status.
7. Confirm `rav_objective_operations` phase, role counts, group counts, threat delta, and force-ratio delta are refreshed each commander cycle.
8. Run diagnostics with valid and deliberately corrupted operation records; confirm invalid roles, unknown phases, missing objectives, and negative counts are reported.
9. Confirm mission-created non-RAV waypoints are retained when role retasking adds or replaces the RAV-owned waypoint.
10. Repeat with locality loss/return and a player joining an assigned group; confirm the coordinator does not remote-command non-local groups and assignment cleanup still works.


## Milestone 1.5.0 terrain-aware tactical positioning regression

1. Run `[] execVM "tests\terrain_positioning_smoke.sqf";` on a known land position and confirm every role returns a non-water position within its configured search radius.
2. Repeat on a steep hillside; confirm candidates above 45 percent sampled slope are rejected and a lower-slope candidate is preferred when available.
3. Repeat in a forest and built-up area; record cover counts and confirm defensive/security roles prefer covered candidates when the score difference is meaningful. Confirm candidates are penalized when extremely close to building origins so groups are not intentionally placed at structure centres.
4. Repeat on a flat open map; confirm the selector returns a position and does not require cover objects to exist.
5. Test within 100 m of a coastline and on an objective position surrounded by water; verify water candidates are rejected and no-safe-candidate state is counted when no land result exists.
6. Call the selector twice with identical position/posture/role/threat inputs; confirm the second request is a cache hit and returns the same result.
7. Change the hostile last-known position by more than 10 m; confirm the cache key changes and assault/support/reserve spacing is recalculated.
8. Generate more than 256 unique position requests; confirm the cache remains at or below 256 entries.
9. Run diagnostics and confirm terrain-positioning counters are non-negative and the cache count is reported.
10. Profile server FPS and commander-cycle duration with 10, 25, and 50 assigned groups on a dedicated server; compare cold-cache and warm-cache cycles.

The smoke test validates selector contracts and basic map constraints only. Candidate quality, cover usefulness, AI pathing, and performance still require live Arma testing on multiple terrains.


## Milestone 1.6.0 approach/overwatch regression
1. Run `tests/approach_overwatch_smoke.sqf` on a known land position; confirm route evaluation returns a valid result and uses 3–6 samples.
2. Repeat an identical route query and confirm the 45-second route cache increments its hit counter.
3. Add a side-scoped high-confidence last-known hostile contact near the route; confirm no more than three contacts are evaluated and visible-sample telemetry remains non-negative.
4. Run overwatch selection with a valid objective and last-known track; confirm it returns a candidate or terrain fallback and records whether approximate LOS was found.
5. Repeat the same overwatch query with unchanged start/target/intelligence state; confirm the 90-second cache hit increments.
6. Inspect all candidate positions on flat, wooded, urban, mountainous, and coastal terrain. Record LOS values and compare against actual AI visibility without treating the last-known track as a live hostile entity.
7. Use a blocked route, water crossing, and steep slope scenario. Confirm lateral endpoint alternatives are selected only when their combined score is lower; verify RAV does not claim that sampled corridors are actual engine paths.
8. Profile server cycle time with 10, 25, and 50 assigned groups, including maps with dense vegetation and urban objects. Check route/overwatch cache sizes and `rav_last_diagnostics` for warnings.


## Milestone 1.7.0 adaptive movement and route recovery

1. Use one server-local AI infantry group with a route longer than 300 m. Confirm movement state progresses from WAITING to MOVING when the leader displaces and/or closes distance to the target.
2. Use a registered vehicle group and confirm the movement assessor returns a longer no-progress timeout than for infantry.
3. Force the leader into COMBAT while it is away from its destination. Confirm the assignment enters COMBAT_PAUSE and does not trigger route recovery. End combat and confirm a fresh progress grace window is applied.
4. In a disposable mission, obstruct the direct route with terrain or structures and cause the group to exceed its no-progress timeout. Confirm RAV attempts at most one lateral intermediate route recovery.
5. Confirm the recovery waypoint is tagged `RAV_HC_AI_OBJECTIVE`, the original tactical destination is retained in `routeRecoveryFinalTarget`, and no unrelated mission waypoints are deleted.
6. Move the group within the intermediate waypoint's completion radius. Confirm the intermediate waypoint is removed and the original final task is issued again.
7. Cause the detour to fail. Confirm existing waypoint retry limits and terminal cooldown behavior remain in effect.
8. Change tactical posture during an active detour. Confirm the detour is cancelled and the new posture task supersedes it.
9. Move group locality away from the server during recovery. Confirm no remote command is issued, and recovery resumes safely after locality returns.
9a. Run coordinated operations while `routeRecoveryActive=true`; confirm the coordinator retains the intermediate waypoint rather than replacing it with the original destination.
10. Run diagnostics during MOVING, WAITING, COMBAT_PAUSE, STALLED, and ROUTE_RECOVERY states; confirm counters and recovery-record warnings match the actual records.
11. Run `[] execVM "tests\movement_recovery_smoke.sqf";` in a disposable mission. Confirm the planner declines invalid/short routes, obeys the three-query budget, and publishes non-negative counters.

Record assignment HashMaps, tagged waypoint lists, movement state, recovery counters, server RPT output, and observed route progress. The above runtime cases remain unperformed by source validation.


## Milestone 1.8.0 coordinated attack movement regression

1. Register an ATTACK objective with one ASSAULT group, one SUPPORT group, and at least one RESERVE group. Confirm role assignment is complete before the movement phase is evaluated.
2. Confirm the ASSAULT group receives a hold position and does not advance while SUPPORT is still moving to its assigned overwatch point.
3. Move SUPPORT inside its configured arrival radius; on the next commander cycle confirm `rav_attack_movement_states` advances to `ASSAULT_ADVANCE` and the assault waypoint is issued.
4. Keep SUPPORT away from its destination for 300 seconds; confirm the support timeout advances the phase, records `supportTimedOut=true`, and releases ASSAULT without issuing remote commands.
5. Confirm RESERVE groups remain at their staging positions during `ASSAULT_ADVANCE`.
6. Move ASSAULT within 350 m of the hostile last-known track or to its assigned standoff destination; confirm the phase advances to `RESERVE_COMMIT`.
7. Confirm committed reserves receive separate second-line positions and do not converge on one waypoint.
8. Keep ASSAULT outside its target area for 420 seconds; confirm the safety timeout commits reserves and does not mark the objective captured or the assault successful.
9. Change posture from ATTACK to DEFEND/HOLD during each phase; confirm attack phase state is removed and existing posture behavior takes over.
10. Add a player to SUPPORT or move it to another locality during setup; confirm player groups are ignored, non-local support is not remote-commanded, and the timeout/phase fallback behaves as documented.
11. Release/cancel each role and confirm original group behavior, combat mode, speed, and formation are restored.
12. Run diagnostics during all phases and verify no invalid phase names, negative support counts, missing objective references, or stale movement-state records.
13. Run `tests/coordinated_attack_smoke.sqf` with three existing server-local AI groups supplied by the mission.

The smoke test checks decision-state transitions only. Waypoint movement, terrain suitability, combat pause, and dedicated-server locality must be tested in Arma.


## Milestone 1.9.0 combined-arms support regression

1. Register one server-local AI tank crew as ARMOR and one server-local AI AA crew as ANTI_AIR. Confirm role, side, vehicle, and original group posture are stored.
2. Attempt to register a group containing a player, a non-local group, a group already registered as a reserve, and a group with an active objective assignment; confirm each registration is rejected.
3. Add recent side-scoped ARMORED, AIR, and GROUND_VEHICLE contacts near an active objective with compatible registered assets. Confirm exactly the expected automatic role requests are queued.
4. Add an enemy INFANTRY contact only. Confirm no combined-arms asset request is generated.
5. Confirm requests are allocated in descending priority, use same-side assets only, prefer exact role matches over GENERAL, and never double-allocate one asset.
6. Confirm support assets receive one waypoint tagged RAV_HC_AI_COMBAT_SUPPORT and task destinations are terrain-adjusted. Confirm unrelated mission waypoints remain intact.
7. Move a support group to its task position. Confirm request and asset transition to ON_STATION. Move the target track more than 200 m and confirm controlled retasking.
8. Change support-group locality away from the server. Confirm WAIT_LOCALITY and no remote command. Return locality and confirm the support task resumes.
9. Destroy the registered vehicle while crew survive. Confirm the vehicle-required asset is marked LOST and request fails without attempting to task the destroyed platform.
10. Expire, cancel, complete, and manually release active requests. Confirm RAV support waypoints are removed, original group settings and current mission waypoint are restored, and the asset becomes AVAILABLE when still viable.
11. Run diagnostics with valid and deliberately corrupted asset/request records. Confirm unknown roles/statuses, missing groups/assets, and inconsistent IDs produce warnings.
12. Run `[] execVM "tests\combined_arms_support_smoke.sqf";` on a dedicated server and record the returned HashMap plus server RPT.


## Milestone 2.0.0 combined-arms combat execution regression

1. Register a server-local AI tank crew with a live vehicle, local crew, fuel above 0.08, damage below 0.85, and ammunition. Confirm readiness returns `canDeploy=true` and `canEngage=true`.
2. Repeat with empty ammunition, missing gunner/commander/driver weapon operator, low fuel, high damage, non-local vehicle, and player-containing crew. Confirm deployability/engagement readiness reasons are specific and no unsafe fire order is issued.
3. Generate an AI_SENSOR contact through a friendly observer and confirm the contact contains only live observed hostile entity references with side matching the contact. Confirm the 24-entity cap.
4. Create a coordinate-only mission contact using the legacy seven-argument and twelve-argument `rav_fnc_reportContact` forms. Confirm it remains valid but has no `knownEntities` and cannot trigger direct fire.
5. Place a registered support asset ON_STATION with a hostile entity in its fresh contact. Confirm no `doFire` order unless the assigned weapon operator independently knows the target at or above 1.5 and current VIEW visibility is at least 0.10.
6. Test friendly, dead, null, stale, out-of-range, and role-incompatible target entities. Confirm none receives an order.
7. Confirm ANTI_AIR only accepts AIR; ANTI_ARMOR and ARMOR accept ARMORED/GROUND_VEHICLE; MECHANIZED accepts ground threats/infantry; GENERAL accepts any hostile classification but still requires all visibility/knowledge/readiness checks.
8. Confirm no more than three engagement orders are issued per commander cycle and an assigned asset does not reissue the same target order before its 25-second cooldown. Target switching must respect the 8-second cooldown.
9. Set `rav_combat_support_live_fire=false`; confirm support assets still deploy and status is `DISABLED_BY_MISSION`, with zero fire orders.
10. Release an actively engaging asset. Confirm original combat mode/behavior/speed/formation are restored and no RAV support waypoint remains.
11. Run diagnostics with valid and corrupted engagement status/target records; confirm invalid states are reported.
12. Run `tests/combat_execution_smoke.sqf`; live fire is disabled by default and should only be enabled in a controlled disposable mission with a dedicated target.

Capture the intel contact records, asset readiness map, engagement request status, server RPT, vehicle crew/turret state, and observed target knowledge. PBO compilation, actual firing, target classification, and all dedicated-server scenarios remain unverified by the source build.


## Milestone 2.0.1 combat engagement hardening regression
1. Confirm `rav_fnc_assessCombatSupportTarget` rejects `objNull`, dead targets, friendly targets, unsupported categories, non-local operators/vehicles, operators outside the assigned vehicle, unknown targets, out-of-range targets, and targets without current VIEW visibility.
2. Start an engagement against a valid AI_SENSOR entity. Destroy the target and confirm the retained engagement is cleared in the next commander cycle without waiting for target-switch cooldown.
3. Move the target behind terrain/obstacles and confirm the engagement is cleared when VIEW visibility falls below the threshold.
4. Change the selected gunner/operator or vehicle while an engagement is active; confirm the old operator receives the target-focus reset and the new operator is revalidated before firing.
5. Present a second valid target while the first target remains valid. Confirm the old target is retained during the 8-second switch cooldown, then the new target is engaged.
6. Make the old target invalid while a second target is valid. Confirm the old engagement is cleared and the new target can be selected without waiting the target-switch cooldown.
7. Move the support request away from ON_STATION or set `rav_combat_support_live_fire = false`; confirm engagement focus is cleared.
8. Release a request and verify `engagedTarget`, operator, and vehicle object references are removed from the retained request record.
9. Run `tests/combat_execution_smoke.sqf` with live fire disabled, then inspect diagnostics for orphaned ENGAGING records.
