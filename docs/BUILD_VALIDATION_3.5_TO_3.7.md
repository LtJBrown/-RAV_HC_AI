# RAV HC AI 3.5.0–3.7.0 Build Validation

## GitHub source audit

Repository: `LtJBrown/-RAV_HC_AI`, branch `main`  
Base commit: `c5ab000c3c93fa1a005b096a2046273a621dd5dc`  
Audit date: 2026-12-17

The inspected repository contained the 3.4.0 commander/strategic baseline and the 3.5–3.7 roadmap, but not the three implementation addons. The packages in this build add those addons locally; they are not commits on GitHub.

## Static checks performed

- Balanced delimiters and terminated comments/strings across added SQF, config, and header files.
- C preprocessor validation of all three new addon `config.cpp` files using their `script_component.hpp`.
- `CfgFunctions` leaf registration compared against the corresponding `fnc_*.sqf` files.
- `CfgVehicles` module callbacks compared against their source functions.
- Addon `script_component.hpp` includes and `$PBOPREFIX$` files verified.
- Integration patch syntax parsed with `git apply --numstat`.
- The 3.5.0, 3.6.0 and 3.7.0 integration patches applied in order to a context fixture containing the exact affected source hunks and line positions.

The fixture check is not equivalent to applying the patches to a complete checkout. Use the patches in the stated order against the repository baseline.

## Not performed

- No Arma 3 Tools Addon Builder or PBO compilation was available.
- No SQF VM or Arma 3 game runtime validation was available.
- No dedicated-server, multiplayer locality, modded artillery, aircraft, or profile-restart test was executed.
- No GitHub branch, commit, or pull request was created.

These are build-ready source releases, not verified playable PBO releases. Run the included smoke tests and the full `tests/MILESTONE_TEST_MATRIX_3.5_TO_3.7.md` on a disposable dedicated server before production use.
