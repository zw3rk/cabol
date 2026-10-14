# Map-family C1 driver controls (this lane)

Offline, source-only qualification-driver checks for the generalized
authentic five-language C1 map run. No tools, no build, no proof server.

Run: `python3 test/midnight_family/map_driver/test_map_driver.py`

- `test_map_driver.py` exercises `scripts/test/midnight_map_family_native.py`
  mapping validation, capability pinning, env/endpoint discipline, static
  no-hardcoding / no-audit / no-AST guards over both new scripts, and a real
  `--validate-only` driver pass.
- Real execution (`--profile`, `--runtime-root`, `--descriptor-checker`,
  `--private-dir`, `--report`, `--cases`) runs only when root schedules it
  with approved fixtures and actual frontend binaries; see
  `build/workflow-note.md` (ignored) for the recipe and the required
  root-owned declarations (`map_input` seam, `Product_service.prepare_map`,
  `Makefile` target, serial heavy-gate scheduling).
- This directory adds no Dune, Make, schema, or lock entries by design; root
  owns all registration and integration.
