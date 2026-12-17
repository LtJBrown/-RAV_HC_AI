# 3.3.1 Commander Isolation Test Matrix

| Test | Automated coverage | Remaining live validation |
|---|---|---|
| BLUFOR/OPFOR/Independent snapshots contain only own groups | `rav_fnc_validateCommanderIsolation` | Dedicated server with all three factions |
| Objectives, combat assets, reserves, transport, recovery and supply stay side-owned | Test mission registrations + registry audit | Verify each registered asset is correctly crewed/local |
| Intelligence reports are observer-side scoped | Same probe is inserted and checked independently in all three instances; unscoped report rejected | Verify external mission scripts pass `observerSide` |
| Per-side cycle intervals | Test mission forces 12/18/24-second settings and checks the scheduled next-cycle delta | Observe RPT over multiple real scheduler cycles |
| Side commander shutdown | Test disables OPFOR and verifies no cycle increment | Confirm BLUFOR and Independent continue in the running scheduler |
| Global Core shutdown | Direct instance call is blocked while global Core is disabled | Disable/re-enable the RAV Core module in a running mission |
| Player takeover | Documented manual check | Join a player to a group with a live RAV assignment |
| Locality loss / HC handoff | Documented manual check | Move a RAV-controlled AI group to an HC and back |

The test mission does not prove AI pathfinding, combat effectiveness, or long-duration reliability. It is intended to falsify side-state leakage and registration-routing errors early.
