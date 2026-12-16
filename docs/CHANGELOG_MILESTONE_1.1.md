# Milestone 1.1 — System Diagnostics

## Added
- `rav_fnc_runDiagnostics` for on-demand server-side integrity checks.
- Objective ID and position checks.
- Reserve group and locality checks.
- Transport vehicle and locality checks.
- Supply inventory numeric/non-negative checks.
- Failed supply delivery reserved-stock warnings.
- State counts and RPT warning output.
- `docs/DIAGNOSTICS.md` with usage and interpretation guidance.

## Behaviour
- Diagnostics are read-only and do not mutate mission records.
- Diagnostics are not automatically run every commander cycle; mission makers call them when needed.
- No PBO compilation or Arma runtime validation is claimed by this source milestone.
