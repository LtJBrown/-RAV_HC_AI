# Arma 3 Addon Builder packaging guide — RAV HC AI 3.0.0

RAV is split into seven PBOs. Build every folder inside `addons` separately; do not omit `rav_logistics`, because the commander addon declares it as a required dependency.

## Before building

1. Install and open **Arma 3 Tools** from Steam.
2. Open **Addon Builder**.
3. Extract the complete project locally.
4. Keep each addon's `$PBOPREFIX$` file in its source folder. Do not rename or remove it.

## Build each addon

Repeat these steps for every folder under `RAV_HC_AI/addons`:

1. Set the source directory to the addon folder, for example `RAV_HC_AI/addons/rav_core`.
2. Set the destination to a staging folder such as `@RAV_HC_AI/addons`.
3. Set the output PBO name to the addon folder name, for example `rav_core.pbo`.
4. Enable the option to use the source folder's `$PBOPREFIX$` file, if shown by your Addon Builder version.
5. Build the PBO.
6. Repeat for all seven addon folders in the table below.

Expected output:

```text
@RAV_HC_AI/
└── addons/
    ├── rav_main.pbo
    ├── rav_core.pbo
    ├── rav_commander.pbo
    ├── rav_compat.pbo
    ├── rav_transport.pbo
    ├── rav_reinforcements.pbo
    └── rav_logistics.pbo
```

`rav_compat` is currently a scaffold for future NR6-HAL mission-facing compatibility. Its PBO does not mean that legacy module classes, `NR6_fnc_*` entry points, or legacy globals have been mapped.

## PBO prefixes and required load dependencies

Each addon's `$PBOPREFIX$` file is authoritative.

| Addon | PBO prefix | Required addons |
|---|---|---|
| `rav_main` | `z\rav\addons\main` | `cba_main` |
| `rav_core` | `z\rav\addons\core` | `cba_main`, `rav_main` |
| `rav_commander` | `z\rav\addons\commander` | `rav_core`, `rav_transport`, `rav_logistics` |
| `rav_compat` | `z\rav\addons\compat` | `rav_core`, `rav_commander` |
| `rav_transport` | `z\rav\addons\transport` | `rav_core` |
| `rav_reinforcements` | `z\rav\addons\reinforcements` | `rav_core`, `rav_commander` |
| `rav_logistics` | `z\rav\addons\logistics` | `rav_core`, `rav_transport` |

The commander depends on the logistics PBO. Missing `rav_logistics.pbo` can prevent the commander addon from loading correctly.

## Loading the mod

Place the `@RAV_HC_AI` folder alongside your other Arma 3 mods and load it with `@CBA_A3`. CBA must load before RAV. For a dedicated server, add RAV and CBA to the server's mod parameter and ensure clients load the same client-required mod set.

## Troubleshooting

- **Addon not found:** check the PBO filename, mod `addons` directory, server/client mod parameters, and `$PBOPREFIX$` value.
- **Function undefined:** inspect the RPT, confirm the relevant PBO is loaded, and verify that the `CfgFunctions.file` path matches the PBO prefix.
- **Config error:** inspect the first config error in the RPT and confirm all `requiredAddons[]` dependencies are present.
- **Script error:** reproduce in a small test mission and capture the full RPT error with file and line information.

Addon Builder packaging alone does not validate SQF runtime behavior. Build all seven PBOs, start a dedicated test mission, run the included smoke tests, and validate vehicle/crew locality, waypoint behavior, supply-stock accounting, and modded-vehicle compatibility before deployment.
