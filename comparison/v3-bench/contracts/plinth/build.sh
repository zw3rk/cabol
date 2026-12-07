#!/usr/bin/env bash
# Build the Plinth validators and emit out/<workload>.uplc + .compile_seconds.
# Run from this directory, inside the sub-flake shell:
#   timeout 5400 nix develop path:$PWD -c ./build.sh
# Needs `aiken` on PATH for the CBOR -> textual UPLC step (else run the last
# step under `nix develop <repo root> -c`, see README.md).
set -euo pipefail
cd "$(dirname "$0")"
OUT=out
mkdir -p "$OUT"
RUNS="${RUNS:-3}"

timeout 1800 cabal build exe:gen-uplc

# Compile time per workload = wall clock of recompiling that one module with the
# Plinth plugin (a trailing comment forces recompilation in a scratch copy).
SCRATCH="$(mktemp -d)"
trap 'rm -rf "$SCRATCH"' EXIT
for pair in auction:Auction vesting:Vesting escrow:Escrow minting:Minting; do
  w="${pair%%:*}"; m="${pair##*:}"
  : > "$OUT/$w.compile_seconds"
  for i in $(seq "$RUNS"); do
    rm -rf "$SCRATCH/p"; mkdir "$SCRATCH/p"
    cp -R cabal.project plinth-bench.cabal LICENSE.md src app "$SCRATCH/p/"
    ( cd "$SCRATCH/p"
      timeout 1800 cabal build lib:plinth-bench >/dev/null 2>&1   # warm: everything else cached
      echo "-- run $i" >> "src/$m.hs"
      s=$(date +%s.%N 2>/dev/null || python3 -c 'import time;print(time.time())')
      timeout 1800 cabal build lib:plinth-bench >/dev/null 2>&1
      e=$(date +%s.%N 2>/dev/null || python3 -c 'import time;print(time.time())')
      python3 -c "print(round($e-$s,3))" ) >> "$OUT/$w.compile_seconds.tmp"
    printf '%s ' "$(tail -1 "$OUT/$w.compile_seconds.tmp")" >> "$OUT/$w.compile_seconds"
    rm -f "$OUT/$w.compile_seconds.tmp"
  done
done

timeout 600 cabal run -v0 exe:gen-uplc -- "$OUT"
for w in auction vesting escrow minting; do
  aiken uplc decode --cbor --hex "$OUT/$w.cbor.hex" > "$OUT/$w.uplc"
done
