# HEMTT Setup and Validation

## Project root

The HEMTT project root is the `RAV_HC_AI` directory. It contains `.hemtt/project.toml` and the `addons` directory. Run HEMTT commands from that directory, not from the GitHub repository's parent directory.

## Configuration

The project uses the current HEMTT configuration path `.hemtt/project.toml`, with:
- `name = "RAV_HC_AI"`
- `prefix = "rav"`
- `mainprefix = "z"`
- version `0.1.0`

Every addon's `$PBOPREFIX$` must match its path under `z\\rav\\addons\\...`.

## Local validation

On a Windows development PC with HEMTT installed:

```powershell
cd path\to\RAV_HC_AI
hemtt check
hemtt build
```

Expected output is a successful check and generated PBOs under `.hemttout/build`.

## Current limitations

- No HEMTT executable or Arma 3 Tools are bundled in this repository.
- This scaffold has not yet been run through HEMTT or loaded in Arma 3.
- The module compatibility map is an inventory only; no legacy module implementation is claimed.
- Mission-wide `CfgRemoteExec` policy is intentionally left to mission authors. RAV will add only narrowly scoped remote functions when an actual networked feature requires them.
