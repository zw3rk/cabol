#!/usr/bin/env bash
# Build the Scalus validators and emit out/<workload>.uplc + .compile_seconds.
# Needs `sbt` and a JDK on PATH, e.g.:
#   nix shell github:nixos/nixpkgs/9ba04bda9249d5d5e5238303c9755de5a49a79c5#jdk21 \
#             github:nixos/nixpkgs/9ba04bda9249d5d5e5238303c9755de5a49a79c5#sbt \
#     -c ./build.sh
# Compile time per workload = cold `sbt runMain GenUplc <w>` (target/ removed)
# wall clock; dependencies stay in the coursier cache between runs.
set -euo pipefail
cd "$(dirname "$0")"
OUT=out
mkdir -p "$OUT"
RUNS="${RUNS:-3}"

for w in auction vesting escrow minting; do
  : > "$OUT/$w.compile_seconds"
  for _ in $(seq 1 "$RUNS"); do
    rm -rf target
    s=$(python3 -c 'import time; print(time.time())')
    timeout 1200 sbt -batch "runMain v3bench.GenUplc $w $OUT" >/dev/null 2>&1
    e=$(python3 -c 'import time; print(time.time())')
    python3 -c "print(f'{$e-$s:.3f}')" >> "$OUT/$w.compile_seconds.tmp"
    printf '%s ' "$(tail -1 "$OUT/$w.compile_seconds.tmp")" >> "$OUT/$w.compile_seconds"
    rm -f "$OUT/$w.compile_seconds.tmp"
  done
  echo "built $w"
done
