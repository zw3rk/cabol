#!/usr/bin/env bash
# Build the Plutarch validators and emit out/<workload>.uplc + .compile_seconds.
# Run from this directory, inside the sub-flake shell:
#   nix develop path:$PWD -c ./build.sh
# The shell provides GHC 9.8.4 and cabal; CBOR -> textual UPLC uses pluc.
set -euo pipefail
cd "$(dirname "$0")"
OUT=out
mkdir -p "$OUT"
RUNS="${RUNS:-3}"

# Fail closed if the exact Plutarch pin drifts or disappears (see VENDOR.md).
PIN=84f02d544c10d67084c8a0e304758ec8cfbc5dd7
grep -q "tag: $PIN" cabal.project || { echo "error: plutarch pin $PIN not in cabal.project" >&2; exit 1; }
# Each source-repository-package stanza must also carry the haskell.nix
# fixed-output hash of the fetched tree; without it the shell falls back
# to an eval-time fetchGit at plan time (see cabal.project / VENDOR.md).
SRC_SHA256=07n97ji79rnxnjpbfq69q9hpff9k1b13d9gn4mgbpjghg8mza7gg
[ "$(grep -c -- "--sha256: $SRC_SHA256" cabal.project)" = 3 ] \
  || { echo "error: expected 3x '--sha256: $SRC_SHA256' in cabal.project" >&2; exit 1; }
if grep -q "vendor/plutarch-plutus" cabal.project; then
  echo "error: cabal.project must not depend on a local vendor/ tree (see VENDOR.md)" >&2; exit 1
fi

timeout 1800 cabal build exe:gen-uplc

# Compile time per workload: run the generator once per timing run is not
# meaningful, so time a forced recompile of that one module in a scratch
# copy (same pattern as contracts/plinth/build.sh). One scratch copy is
# warmed once and reused: the plutarch library rebuild in a fresh
# scratch per run is untimed warm-up either way (Plinth's deps are cached
# store packages; Plutarch's are fetched from the pinned source-repository-package
# tag, see VENDOR.md). The timed
# quantity is unchanged: wall clock of recompiling that one module.
SCRATCH="$(mktemp -d)"
trap 'rm -rf "$SCRATCH"' EXIT
mkdir "$SCRATCH/p"
# Plutarch itself is fetched by cabal from the pinned source-repository-package
# tag in cabal.project (see VENDOR.md); there is no local vendor/ tree to copy.
cp -R cabal.project plutarch-bench.cabal LICENSE.md VENDOR.md src app "$SCRATCH/p/"
( cd "$SCRATCH/p"; timeout 1800 cabal build lib:plutarch-bench >/dev/null 2>&1 )
for pair in auction:Auction vesting:Vesting escrow:Escrow minting:Minting; do
  w="${pair%%:*}"; m="${pair##*:}"
  : > "$OUT/$w.compile_seconds"
  for i in $(seq "$RUNS"); do
    ( cd "$SCRATCH/p"
      echo "-- run $w $i $(date +%s)" >> "src/$m.hs"
      s=$(python3 -c 'import time;print(time.time())')
      timeout 1800 cabal build lib:plutarch-bench >/dev/null 2>&1
      e=$(python3 -c 'import time;print(time.time())')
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
