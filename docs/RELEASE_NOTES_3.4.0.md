# RAV HC AI 3.4.0 — Advanced Strategic Command

## Added
- Per-side AUTO/OFFENSIVE/DEFENSIVE/BALANCED strategic doctrine.
- Native `RAV Strategic Doctrine` Eden module.
- Shared strategic sector registry and authoritative sector ownership/capture state.
- Native `RAV Strategic Sector` Eden module.
- Per-side frontline summaries and sector-pressure objective priority weighting.
- Reserve percentage/minimum retention with an emergency force-collapse override.
- Strategic smoke test covering distinct doctrine state, offensive/defensive policy, sector capture and reserve retention.

## Integration
- Update `rav_commander` and `rav_editor` using the included overlays.
- Apply the integration patch to `fnc_runCommander.sqf` and `fnc_registerObjective.sqf`.
- The release depends on the independent commander and strict intelligence-isolation work from 3.3.1.

## Validation status
Static source/config checks only. The sector capture, doctrine decisions and reserve dispatch test are included for Arma execution but have not been run here. No PBOs have been compiled and no dedicated-server runtime test has been completed.
