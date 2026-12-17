# Tests

Place reproducible Arma 3 test missions and expected results here. Each issue regression should include:
- mission file / scenario name
- modset and game version
- reproduction steps
- expected result
- actual result
- server and client RPT files

## Milestone 0.7 transport test scenario

1. Create a server-local AI crewed transport vehicle and two same-side AI passenger groups.
2. Register the vehicle with an explicit cargo capacity and role.
3. Submit a transport request from a safe pickup marker to a safe destination marker.
4. Confirm the state sequence QUEUED, TO_PICKUP, BOARDING, EN_ROUTE, DISEMBARKING, COMPLETE.
5. Confirm every living passenger boards before transit and exits before the asset returns to AVAILABLE.
6. Repeat with an over-capacity request, a player-containing group, a wrong-side group, a destroyed vehicle, and an expired request.
7. Review the server RPT and confirm no script errors or unintended waypoint retention.

Do not test on a live operation server until the complete scenario passes in a disposable dedicated-server mission.

## 1.3.0 tactical doctrine smoke test

`tests/tactical_doctrine_smoke.sqf` can be executed from a disposable mission on the server. It exercises posture thresholds, defensive-ring destination separation, attack-track destination selection, objective contact selection, and (when `rav_test_group` is supplied) posture apply/restore. It does not spawn groups and does not replace the full multiplayer scenarios in `docs/TEST_PLAN.md`.


## 1.4.0 coordinated objective operations smoke test

`tests/coordinated_operations_smoke.sqf` validates role-specific destination geometry and objective-operation phase transitions using synthetic records. It does not spawn units or command live groups. Multi-group role assignment, locality, and waypoint behavior still require the dedicated-server scenarios in `docs/TEST_PLAN.md`.


## 1.5.0 terrain-aware position selector smoke test

`tests/terrain_positioning_smoke.sqf` exercises role-specific terrain candidate selection, water/slope limits, bounded candidate counts, result metadata, and cache-hit behavior. Set `rav_test_terrain_position` to a known land location before running. The test does not spawn units or issue waypoints; map suitability and live AI movement still require dedicated-server scenarios.


## 1.6.0 approach and overwatch smoke test

`approach_overwatch_smoke.sqf` checks bounded corridor sampling, route-cache behavior, hostile-track limits, overwatch result/fallback metadata, overwatch-cache behavior, and non-negative telemetry. It does not create units or issue waypoints. Visibility is map dependent; final LOS quality and route pathability must be checked in a dedicated Arma mission.


## 1.7.0 adaptive movement and route recovery smoke test

`tests/movement_recovery_smoke.sqf` validates invalid-input handling, short-route rejection, bounded six-candidate route recovery evaluation, telemetry counters, and (when `rav_test_movement_group` plus `rav_test_movement_target` are supplied) the movement-state result contract. It does not command the test group or guarantee a recovery candidate on every terrain. Blocked-route, combat-pause, detour completion, and locality behavior require the runtime scenarios in `docs/TEST_PLAN.md`.


## 1.8.0 coordinated attack movement smoke test

`tests/coordinated_attack_smoke.sqf` validates SUPPORT_DEPLOYMENT, ASSAULT_ADVANCE, timeout fallback, and RESERVE_COMMIT using three existing server-local AI groups supplied through mission variables. The test creates no units and does not issue waypoints. It restores the previous `rav_attack_movement_states` value after completion. Full movement and locality behavior still require the dedicated-server regression scenarios.


## Combined-arms support smoke test (1.9.0)

Set `rav_test_combat_objective_id`, `rav_test_armor_group`, and `rav_test_target_position` to an active objective, a server-local AI group registered as a mission-placed combat-support platform, and a known/last-known target position. Run `[] execVM "tests\combined_arms_support_smoke.sqf";` on the dedicated server. Inspect `rav_test_combined_arms_result` and the server RPT. The test registers, queues, processes, releases, and unregisters one support asset; run it only in a disposable mission.


## 2.0.0 combined-arms combat execution smoke test

`tests/combat_execution_smoke.sqf` checks readiness assessment, optional sensor-backed entity storage, request integration, bounded executor telemetry, and cleanup. Set `rav_test_combat_objective_id`, `rav_test_armor_group`, and `rav_test_target_position`. Optionally set `rav_test_target_entity` to a hostile entity. The test disables live fire by default; only set `rav_test_enable_live_fire = true` in a controlled disposable mission when the supplied gunner can see the target and you explicitly want a fire order. It does not replace weapon/turret compatibility and dedicated-server regression tests.


### Combat execution smoke test (2.0.1)
Run `tests/combat_execution_smoke.sqf` on the dedicated server in a disposable mission. It checks readiness map shape, `objNull` and malformed entity-reference rejection, bounded direct-fire order counts, presence of stale-engagement telemetry, coordinate-only no-fire behavior (when live fire is deliberately enabled), and retained target-reference cleanup on release. Live fire is off by default in this test; only set `rav_test_enable_live_fire = true` when deliberately validating a suitable target and crew in a controlled range.
