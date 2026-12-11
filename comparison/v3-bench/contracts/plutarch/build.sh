#!/usr/bin/env bash
# UNVERIFIED build driver (never run to completion; see BUILD_STATUS.txt).
# Intended: build the GHC 9.8.4 + plutarch (plutus-core 1.71) shell, compile
# the validators, and emit out/<workload>.uplc + .compile_seconds.
# Run inside a shell with GHC 9.8.4, cabal, `aiken` (for CBOR -> UPLC) and
# cache.iog.io substituters enabled. Each step is timeout-bounded; completed
# derivations stay in the store, so repeat until exit 0.
set -euo pipefail
cd "$(dirname "$0")"
OUT=out
mkdir -p "$OUT"

timeout 1500 cabal build exe:gen-uplc
timeout 600 cabal run -v0 exe:gen-uplc -- "$OUT"
for w in auction vesting escrow minting; do
  aiken uplc decode --cbor --hex "$OUT/$w.cbor.hex" > "$OUT/$w.uplc"
done
