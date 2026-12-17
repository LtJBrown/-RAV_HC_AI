# Changelog — RAV_HC_AI 2.9.0

## Supply delivery watchdog and integration
- Completed 2.8.0 supply-manager/report calls in the live commander cycle.
- Exposed supply-network manager state and readiness report in `rav_core_state`.
- Added a server-side phase-timeout predicate for physical supply deliveries.
- Added configurable timeout handling for `TO_SOURCE`, `LOADING`, `TO_DESTINATION`, and `UNLOADING`.
- Timed-out deliveries become `FAILED` with a specific failure code and phase diagnostics.
- Preserved reserved stock and transport ownership after timeout until an operator reconciles the failed delivery.
- Added timeout counts to supply readiness reporting.
- Updated project metadata to 2.9.0.

## Compatibility
- Existing delivery statuses and reconciliation actions remain available.
- Existing deliveries without `phaseStartedAt` receive a fresh phase clock before timeout evaluation.
- No stock, vehicles, crews, cargo, or replacement assets are generated.
