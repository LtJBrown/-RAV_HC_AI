# RAV HC AI 3.0.0 — maintenance overlay changelog

- Completed live commander-cycle invocation of the existing supply-network planner and readiness report.
- Published `supplyNetworkState` and `supplyReadinessReport` to `rav_core_state` every commander cycle.
- Normalized commander/logistics `CfgFunctions.file` paths to match the project's single-backslash PBO-prefix convention.
- Updated both core pre-init version declarations from `2.6.0-dev` to `3.0.0`.
- Corrected Addon Builder instructions and output examples to include the required `rav_logistics.pbo`.
- Updated README/architecture/roadmap release status to reflect the implemented 3.0 source and its limitations.
- Prevented passenger-transport unregister/release APIs from orphaning a supply-delivery convoy or a failed delivery with reserved stock.
- Added a read-only release-integrity smoke test for core version and required CfgFunctions availability.

No existing strategic/commander behavior was intentionally removed. No vehicle, crew, cargo, unit, or stock generation was added.
