RAV HC AI 3.3.1 — Three-Side Validation Mission

1. Copy mission_three_side.Altis into your Arma 3 MPMissions directory.
2. Load CBA_A3 and all required RAV PBOs on the server and clients.
3. Start the mission on a disposable dedicated server.
4. Review the server RPT for [RAV 3.3.1 TEST] PASS or FAIL.
5. The test mission creates three AI forces and one set of RAV objective, reserve,
   combat asset, transport, recovery, supply and intelligence records per side.

Manual multiplayer checks still required:
- Take control of a unit in an assigned RAV group. The assigned RAV task should be
  released on the next side commander cycle after the player joins that group.
- Move an AI group to a headless client. Its assignment should move to WAIT_LOCALITY
  and RAV should issue no remote orders while the group is non-local. Return it to
  the server and confirm the assignment resumes or is safely recovered.
- Disable one side in its RAV Independent Side Commander module. The other two
  commanders should continue their separate cycles.
- Disable RAV Core globally. All three scheduler instances should stop. Re-enable
  RAV Core and confirm the enabled side instances resume.

This scenario is a validation harness, not a balanced playable mission. PBO builds
and in-game execution must be completed with Arma 3 Tools and the target server.
