# Arma 3 Addon Builder packaging guide

This project uses the Arma 3 Tools Addon Builder workflow. Each folder inside `addons` is a separate addon and must be packed separately.

## Before building

1. Install and open **Arma 3 Tools** from Steam.
2. Open **Addon Builder**.
3. Make sure the source project is extracted locally.
4. Keep the `$PBOPREFIX$` file inside each addon source folder. Do not rename or remove it.

## Build each addon

Repeat these steps for every folder under `RAV_HC_AI/addons`:

1. Set the source directory to the addon folder, for example `RAV_HC_AI/addons/rav_core`.
2. Set the destination to a staging folder such as `@RAV_HC_AI/addons`.
3. Set the output PBO name to the addon folder name, for example `rav_core.pbo`.
4. Enable the option to use the source folder's `$PBOPREFIX$` file, if shown by your Addon Builder version.
5. Build the PBO.
6. Repeat for `rav_main`, `rav_core`, `rav_commander`, `rav_compat`, `rav_transport`, and `rav_reinforcements`.

Expected output:

```text
@RAV_HC_AI/
└── addons/
    ├── rav_main.pbo
    ├── rav_core.pbo
    ├── rav_commander.pbo
    ├── rav_compat.pbo
    ├── rav_transport.pbo
    └── rav_reinforcements.pbo
```

Some of the latter addons are scaffolds only; their PBOs do not mean those features are implemented.

## Prefixes

Each addon's `$PBOPREFIX$` file is authoritative. The expected values are:

| Addon | PBO prefix |
|---|---|
| rav_main | `z\rav\addons\main` |
| rav_core | `z\rav\addons\core` |
| rav_commander | `z\rav\addons\commander` |
| rav_compat | `z\rav\addons\compat` |
| rav_transport | `z\rav\addons\transport` |
| rav_reinforcements | `z\rav\addons\reinforcements` |

## Loading the mod

Place the `@RAV_HC_AI` folder alongside your other Arma 3 mods and load it with CBA_A3. For a dedicated server, add the mod to the server's mod parameter and ensure clients load the same required mod set.

## Troubleshooting

- **Addon not found:** check the PBO filename, mod `addons` directory, and server/client mod parameters.
- **Function undefined:** inspect the RPT, confirm the relevant PBO is loaded, and verify the PBO prefix matches the path declared in `CfgFunctions`.
- **Config error:** inspect the RPT for the first config error and confirm all `requiredAddons[]` dependencies are loaded.
- **Script error:** reproduce on a small test mission and capture the full RPT error with line information.

Addon Builder packaging alone does not validate SQF runtime behavior. Always test the mod in Arma 3 before deployment.
