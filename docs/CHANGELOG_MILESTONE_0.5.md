# Milestone 0.5 — Contact classification and multi-source fusion

## Added
- Contact classification for infantry, armored, air, naval, ground vehicle, and static weapon tracks.
- `rav_fnc_fuseContacts` performs inverse-error weighted position fusion across distinct observer groups.
- Fused confidence receives a conservative multi-source bonus and remains capped below certainty.
- Contact reports retain classification, source count, positional error margin, and observed vehicle classes.
- Objective threat estimates now weight categories and reduce confidence for uncertain positions.

## Correctness notes
- `targetKnowledge` returns errorMargin at index 5 and position at index 6; the scanner uses these fields as documented.
- `targetsQuery` provides targetAge and a last-known target position; scanner does not read the hostile object's current position.
- Classification uses config inheritance only; it does not inspect hidden crew, weapons, ammunition, or cargo.

## Not implemented
- Persistent track identity after target group destruction/recreation.
- Sensor fusion between player observers and headless clients.
- Radar, UAV, visual, acoustic, and mod-specific sensor models.
- Confidence calibration against in-game test data.
- Automatic tactical task selection beyond current objective scoring.

## Validation
Source and function registration reviewed. No Addon Builder PBO build or Arma runtime test has been performed.
