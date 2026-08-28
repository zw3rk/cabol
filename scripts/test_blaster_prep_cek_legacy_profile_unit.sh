#!/usr/bin/env bash
# Check the single production legacy-profile transformer and all consumers.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
TRANSFORMER="$SCRIPT_DIR/apply_blaster_prep_cek_legacy_profile.py"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ -r "$TRANSFORMER" ] || fail "production legacy-profile transformer is missing"
[ ! -e "$REPO_ROOT/test/blaster_prep_cek/apply_legacy_profile.py" ] ||
  fail "duplicate test-only legacy-profile transformer remains"

for consumer in \
  "$SCRIPT_DIR/run_blaster_manifest.sh" \
  "$SCRIPT_DIR/test_blaster_prep_cek_semantics.sh" \
  "$SCRIPT_DIR/test_blaster_prep_cek_mutation.sh"; do
  [ "$(grep -Fc 'apply_blaster_prep_cek_legacy_profile.py' "$consumer")" -eq 1 ] ||
    fail "legacy-profile consumer does not name the production transformer exactly once: $consumer"
done

PYTHONDONTWRITEBYTECODE=1 python3 - "$TRANSFORMER" <<'PY'
from __future__ import annotations

import importlib.util
import pathlib
import subprocess
import sys
import tempfile

transformer = pathlib.Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("legacy_profile", transformer)
if spec is None or spec.loader is None:
    raise SystemExit("cannot load production legacy-profile transformer")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

source = module.DATA_OLD + module.PAIR_OLD
with tempfile.TemporaryDirectory() as tmp:
    root = pathlib.Path(tmp)
    full = root / "full.lean"
    data_only = root / "data-only.lean"
    full.write_text(source, encoding="utf-8")
    data_only.write_text(source, encoding="utf-8")

    subprocess.run([sys.executable, str(transformer), "full", str(full)], check=True)
    subprocess.run([sys.executable, str(transformer), "data-only", str(data_only)], check=True)

    full_text = full.read_text(encoding="utf-8")
    data_text = data_only.read_text(encoding="utf-8")
    if full_text == source or data_text == source or full_text == data_text:
        raise SystemExit("legacy-profile transformation was vacuous")
    if module.DATA_DEEP not in full_text or module.PAIR_DEEP not in full_text:
        raise SystemExit("full profile did not apply both production transformations")
    if module.DATA_SHALLOW not in data_text or module.PAIR_OLD not in data_text:
        raise SystemExit("data-only profile did not apply only the DataList transformation")
    if module.PAIR_DEEP in data_text:
        raise SystemExit("data-only profile changed the PairDataList path")
PY

printf '✓ one non-vacuous production legacy-profile transformer serves all consumers\n'
