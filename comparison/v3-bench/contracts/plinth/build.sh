#!/usr/bin/env bash
# Build the Plinth validators and emit out/<workload>.uplc + .compile_seconds.
# Run from this directory, inside the sub-flake shell:
#   timeout 5400 nix develop path:$PWD -c ./build.sh
# CBOR -> textual UPLC uses pinned pluc (see tail of this script).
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
# CBOR hex -> flat -> textual UPLC via pinned pluc --echo. (`aiken uplc
# decode`'s printer glues atoms, e.g. `(constr 0i_446i_449)`, which pluc
# cannot parse; pluc's own echo of the flat form round-trips cleanly.)
# PLUC may be set to override the pinned store path (run_bench.py pins
# yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0).
PLUC_BIN="${PLUC:-$(command -v pluc || echo /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc)}"
for w in auction vesting escrow minting; do
  python3 - "$OUT/$w.cbor.hex" > "$OUT/$w.flat" <<'PYEOF'
import sys
data = bytes.fromhex(open(sys.argv[1]).read().strip())
pos = 0
def read_head():
    global pos
    b = data[pos]; pos += 1
    major, info = b >> 5, b & 31
    if info < 24: val = info
    elif info == 24: val = data[pos]; pos += 1
    elif info == 25: val = int.from_bytes(data[pos:pos+2], 'big'); pos += 2
    elif info == 26: val = int.from_bytes(data[pos:pos+4], 'big'); pos += 4
    elif info == 27: val = int.from_bytes(data[pos:pos+8], 'big'); pos += 8
    elif info == 31: val = None
    else: raise ValueError('bad cbor head')
    return major, val
def read_bytes():
    global pos
    m, ln = read_head(); assert m == 2, m
    if ln is None:
        out = b''
        while data[pos] != 0xff: out += read_bytes()
        pos += 1
        return out
    chunk = data[pos:pos+ln]; pos += ln
    return chunk
if (data[0] >> 5) == 2:
    out = read_bytes()
else:
    m, count = read_head(); assert m == 4, m
    parts = []
    if count is None:
        while data[pos] != 0xff: parts.append(read_bytes())
        pos += 1
    else:
        for _ in range(count): parts.append(read_bytes())
    out = b''.join(parts)
assert pos == len(data), (pos, len(data))
sys.stdout.buffer.write(out)
PYEOF
  "$PLUC_BIN" --input-format flat --echo "$OUT/$w.flat" > "$OUT/$w.uplc"
  rm -f "$OUT/$w.flat"
done
