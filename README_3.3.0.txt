RAV HC AI 3.3.0 — INDEPENDENT SIDE COMMANDERS

WHAT THIS BUILD ADDS
- Separate BLUFOR, OPFOR, and Independent commander instances.
- Side-local objectives, force snapshots, contacts, decisions, assignments,
  combat assets, tracked-vehicle recovery assets, reserves, transport pools,
  logistics request/stock/delivery ledgers, caches, and diagnostics.
- Independent cycle interval, startup delay, debug output, enabled state,
  callsign, cycle counter, and next-cycle scheduling per side.
- Automatic side routing for objective, contact, combat-asset, tracked-vehicle recovery, reserve,
  transport-asset, and supply-point registrations.
- A generic rav_fnc_withCommanderInstance helper for mission scripts that
  directly access a side's RAV ledgers after initialization.

INSTALLATION
1. Apply the 3.2.0 native Eden package first (if it is not already installed).
2. Extract this archive into the repository root.
3. Apply integration_3.3.0_independent_commanders.patch from the repository root.
4. The included addons/rav_editor folder replaces the 3.2.0 version. Build it
   as rav_editor.pbo with Addon Builder, preserving $PBOPREFIX$.
5. Build each changed addon normally. New commander functions are included in
   the existing rav_commander PBO. Replace the rav_core serverLoop source with
   the included file before building rav_core.pbo.
6. Load RAV and CBA on the server and clients.
7. Run tests/independent_commander_smoke.sqf on a disposable dedicated-server
   mission after startup.

EDEN CONFIGURATION
- Place a RAV Independent Side Commander for each side you want to customize.
- Place a RAV Commander Settings module per side to configure cycle interval,
  startup delay, and debug output.
- With no side Commander modules, all three instances default to enabled.
- RAV Core remains the global master enable and global startup delay.

NO NR6-HAL DEPENDENCY
This release uses RAV-native module identities and RAV functions. The optional
rav_compat addon is not required. Do not load the original NR6-HAL PBO for RAV.

VALIDATION LIMITS
Static source/config checks and patch syntax checks are provided. This package
has not been compiled into PBOs or tested in Eden, Arma single-player, or a
multiplayer dedicated-server session. Runtime validation is still required.

Independent side commanders: BLUFOR, OPFOR, and Independent each receive their own
settings, objective/intelligence state, assignment ledger, combat assets, tracked-vehicle
recovery assets, reinforcement/transport/supply requests, and decision-cycle cadence. See
docs/INDEPENDENT_COMMANDERS_3.3.0.md.
