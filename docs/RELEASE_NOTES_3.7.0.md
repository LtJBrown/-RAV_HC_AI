# RAV HC AI 3.7.0 — Persistent Battlefield

## Added
- Opt-in campaign persistence using the server's `missionProfileNamespace`.
- Versioned, plain-data snapshot for each side's callsign, enable state, cycle settings, doctrine, objectives, supply stock, abstract campaign resources, sector ownership/capture progress, bounded campaign events, strategic memory summary and stable-asset manifest.
- Two-generation backup key and administrator reset API.
- Startup restore before the commander scheduler begins its first decision cycle.
- Reconciliation of mission objects re-registered by stable ID after mission startup.

## Persistence contract
- Saves contain only stable IDs, strings, numbers, booleans and arrays; live Arma object/group handles and code values are never serialized.
- Mission makers must call `rav_fnc_registerPersistentAsset` again on startup for mission objects that should be reconciled. Stable IDs with MISSING/AWAITING_REBIND status can be rebound; class changes are marked CLASS_CHANGED. Missing assets are never respawned.
- The `missionProfileNamespace` save belongs to the server's active profile and mission identity. It is not a shared database across unrelated server profiles. <https://wiki.arma3.io/commands/saveMissionProfileNamespace.html>
- Save frequency is bounded; default interval is 180 seconds and minimum is 60 seconds.
- No dedicated-server restart/restore test has been completed.
