# Full Project Package — Upload and Validation

## Package contents

This ZIP is a consolidated project tree. It combines the original scaffold and the 0.2/0.3 commander work, with the intelligence SQF files placed under `addons/rav_commander/functions`.

## Upload

1. Extract the ZIP.
2. Open the extracted `RAV_HC_AI` folder.
3. Upload the contents of that folder into the existing GitHub repository's `RAV_HC_AI/` directory, preserving subfolders.
4. Allow replacement of files with matching paths.
5. Confirm `.hemtt/project.toml` is present. It is intentionally hidden because its name begins with a period.
6. Confirm there is no `hemtt/project.toml` or `RAV_HC_AI/project.toml`.

Do not upload the ZIP itself into the repository and expect GitHub to unpack it.

## Expected important paths

- `.hemtt/project.toml`
- `addons/rav_core/config.cpp`
- `addons/rav_core/functions/fnc_serverLoop.sqf`
- `addons/rav_commander/config.cpp`
- `addons/rav_commander/functions/fnc_reportContact.sqf`
- `addons/rav_commander/functions/fnc_assessObjectives.sqf`
- `addons/rav_commander/functions/fnc_makeTacticalDecisions.sqf`
- `addons/rav_commander/functions/fnc_buildPlan.sqf`
- `addons/rav_commander/functions/fnc_runCommander.sqf`
- `docs/INTELLIGENCE_AND_TACTICAL_DECISIONS.md`

## Validation status

This package has been consolidated and checked for expected file placement and function registration. It has not been compiled by HEMTT or loaded in Arma 3. Do not use it on a live operation until it passes build and mission tests.
