# RAV HC AI 3.6.1

- Added a separate aircraft wreck registry and salvage request queue.
- Added registration for existing AI ground recovery vehicles, configurable salvage-yard coordinates, and model-space tow offsets.
- Added driver-directed approach, attach, tow, detach, locality wait, timeout, and failure handling.
- Automatically marks killed registered aircraft assets `LOST` and records the actual wreck for salvage.
- Kept the existing `RECOVERY` air mission type unchanged as personnel recovery.
- Salvaged wrecks remain physical destroyed aircraft objects; no replacement aircraft is generated.
