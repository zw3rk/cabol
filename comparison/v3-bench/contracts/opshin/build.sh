#!/usr/bin/env bash
# Build the OpShin validators and emit out/<workload>.uplc + .compile_seconds.
# Run from this directory: ./build.sh   (needs .venv with opshin installed,
# see README.md, and `aiken` on PATH for CBOR -> textual UPLC).
# Traces removed to match the other bench compilers' trace-free builds
# (Aiken -t silent, Pebble removeTraces). `opshin build` (not `compile`)
# is used because its textual printer emits digit-leading variable names
# (`1p0`, ...) that pluc's parser rejects; the blueprint's compiledCode
# goes through `aiken uplc decode` instead, like Plinth.
set -euo pipefail
cd "$(dirname "$0")"
OUT=out
mkdir -p "$OUT"
RUNS="${RUNS:-3}"
PY=.venv/bin/opshin
test -x "$PY" || { echo "missing $PY: create .venv and pip install opshin (see README.md)" >&2; exit 1; }
command -v aiken >/dev/null || { echo "aiken not on PATH (needed for CBOR -> textual UPLC)" >&2; exit 1; }

for w in auction vesting escrow minting; do
  : > "$OUT/$w.compile_seconds"
  for i in $(seq "$RUNS"); do
    rm -rf "$OUT/$w-build"
    s=$(python3 -c 'import time;print(time.time())')
    timeout 600 "$PY" -fallow-isinstance-anything -fremove-trace -O2 build "$w.py" -o "$OUT/$w-build" > "$OUT/$w.compile.log" 2>&1
    e=$(python3 -c 'import time;print(time.time())')
    python3 -c "print(round($e-$s,3))" >> "$OUT/$w.compile_seconds.tmp"
    printf '%s ' "$(tail -1 "$OUT/$w.compile_seconds.tmp")" >> "$OUT/$w.compile_seconds"
    rm -f "$OUT/$w.compile_seconds.tmp"
    python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['validators'][0]['compiledCode'])" \
      "$OUT/$w-build/blueprint.json" > "$OUT/$w.cbor.hex"
    aiken uplc decode --cbor --hex "$OUT/$w.cbor.hex" > "$OUT/$w.uplc"
    rm -rf "$OUT/$w-build"
  done
done
echo "wrote $OUT/{auction,vesting,escrow,minting}.uplc"
