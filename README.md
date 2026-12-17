# RAV HC AI 3.5.0–3.7.0 Source Build Bundle

This bundle adds three independent RAV addons to the audited 3.4.0 GitHub baseline:

- `rav_fire_support` — artillery battery registration, approval-aware fire missions, ammunition accounting, no-fire circles, observer-side counter-battery.
- `rav_aviation` — existing aircraft registration, rotary/fixed-wing tasking, transport, CASEVAC/personnel recovery, CAS staging, ISR/CAP, LZ and airspace restrictions.
- `rav_campaign` — opt-in versioned server-profile persistence, safe snapshots, campaign event/resource records, sector state, and stable asset reconciliation.

Apply `integration_3.5.0_artillery.patch`, then `integration_3.6.0_aviation.patch`, then `integration_3.7.0_campaign.patch`, from the repository root. Build the changed PBOs listed in the corresponding `APPLY_*.txt` files.

Read `README_BUILD_ORDER_3.5_TO_3.7.md`, `docs/BUILD_VALIDATION_3.5_TO_3.7.md`, and `tests/MILESTONE_TEST_MATRIX_3.5_TO_3.7.md` before installation.

These are source-only releases. No PBOs or Arma runtime tests are included.
