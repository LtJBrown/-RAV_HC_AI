# RAV HC AI 3.6.1–3.7.1 source upgrade

This source package extends the 3.5.0–3.7.0 artillery, aviation, and persistent-battlefield work with:

- **3.6.1:** actual aircraft wreck recovery and salvage using registered AI ground recovery vehicles.
- **3.7.1:** schema-v3 campaign persistence for opted-in vehicles, damage/condition, AI crew/loadouts, waypoints, and safe artillery/aviation/salvage mission restoration.

Start with `APPLY_3.6.1_3.7.1.txt` and `README_BUILD_ORDER_3.6.1_TO_3.7.1.md`. Apply the four core integration patches in order, then build `rav_fire_support`, `rav_aviation`, `rav_campaign`, `rav_commander`, and `rav_core` PBOs with Arma 3 Tools Addon Builder.

This is a source/patch package, not a compiled PBO release. Real wreck towing, restored vehicle/crew state, artillery/aviation behavior, multiplayer locality, and server profile persistence still require dedicated-server testing.
