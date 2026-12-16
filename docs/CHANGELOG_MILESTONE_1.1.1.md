# RAV_HC_AI 1.1.1 — Code and Packaging Hardening

This maintenance build hardens the 1.1.0 source package and corrects issues that could prevent addon functions from loading.

## Changes
- Registered `rav_fnc_runDiagnostics` in `CfgFunctions`.
- Corrected transport and logistics CfgFunctions source paths to match their PBO prefixes.
- Corrected the logistics `$PBOPREFIX$` value and newline.
- Moved authoritative server startup to the CfgFunctions post-init entry point, after functions are compiled.
- Set the development version string to `1.1.1-dev`.
- Reconciled README status and limitations with the actual implemented behavior.

## Still not complete / not validated
- No NR6-HAL mission/module compatibility adapter is implemented.
- No headless-client locality handoff is implemented.
- Logistics deliveries transfer inventory records; they do not create physical cargo objects or service vehicles/units.
- Ground transport and reinforcements require mission-registered existing assets/groups.
- Tactical postures are planning inputs, not full combat doctrine.
- No Addon Builder/HEMTT PBO compile or Arma runtime test has been performed.
