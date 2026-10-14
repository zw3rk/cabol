# Map-family C1 driver controls (this lane)

Offline, source-only qualification-driver checks for the generalized
authentic five-language C1 map run. No tools, no build, no proof server.

Run: `python3 test/midnight_family/map_driver/test_map_driver.py`

- `test_map_driver.py` exercises real `midnight_map_family_native.py`
  functions and process controls only: capability-header exactness with
  actual per-bundle circuit rows, cases-mapping validation (renamed
  entries), manifest-header and loader-derived runtime-report validation
  (renamed source pins, swapped-query-shape refusal), proof-service
  validator identity (endpoint-probe 8.0.3 matched, 8.1.0 mismatch,
  caller-asserted never qualified), clean env, local endpoints, and a real
  `--validate-only` driver pass. Static source text-match guards are
  intentionally absent: they never establish runtime correctness.
- Real execution (`--profile`, `--runtime-root`, `--descriptor-checker`,
  `--private-dir`, `--report`, `--cases`, `--mode exact|compatibility`)
  runs only when root schedules it with approved fixtures and actual
  frontend binaries; see `build/workflow-note.md` (ignored) for the recipe
  and the required root-owned declarations (`map_input` seam,
  `Product_service.prepare_map`, `Makefile` target, serial heavy-gate
  scheduling). Exact mode refuses any proof-server/profile mismatch;
  compatibility mode records it explicitly without qualifying it.
- This directory adds no Dune, Make, schema, or lock entries by design; root
  owns all registration and integration.
