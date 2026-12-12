#!/usr/bin/env bash
# Build the Moist validators and emit out/<workload>.uplc + .compile_seconds.
#
# Needs on PATH: Lean 4.24.0 (elan with leanprover/lean4:v4.24.0), Zig 0.15.2,
# git, python3, and the pinned `pluc` (for Flat -> textual UPLC; run inside
# the v3-bench nix shell: `nix develop path:../../.. -c` from the repo root
# is NOT enough for Lean/Zig — add elan/zig to PATH first, e.g.
#   export PATH="$HOME/.elan/bin:$HOME/zig-0.15.2:$PATH"
#   nix develop path:$PWD/../.. -c ./build.sh    # from this directory
# ).
#
# The Moist compiler itself is vendored on first run into vendor/moist
# (gitignored) at the pinned rev below, with two local patches applied to
# the vendored lakefile (see README.md): the private PlutusCore/Blaster
# requirements are dropped (upstream's public `-Kci` CI configuration) and
# the plutuz FFI job is skipped when the static libs were built manually.
# On macOS >= 26, Zig 0.15.2's build-runner cannot link its own build
# executable, so the FFI libs are compiled directly with an explicit
# `-target aarch64-macos.14.0`; elsewhere plain `zig build` is used.
set -euo pipefail
cd "$(dirname "$0")"
OUT=out
mkdir -p "$OUT" vendor
RUNS="${RUNS:-3}"
MOIST_REV=9d52f745e3ad7b12b34d87a495e8c68f2ac7fba2

if [ ! -d vendor/moist ]; then
  git clone --depth 1 https://github.com/SeungheonOh/Moist vendor/moist
  git -C vendor/moist checkout "$MOIST_REV"
  git -C vendor/moist submodule update --init --depth 1 plutuz
fi

# --- vendor patches (idempotent) -------------------------------------------
python3 - <<'PYEOF'
import pathlib
p = pathlib.Path("vendor/moist/lakefile.lean")
t = p.read_text()
t = t.replace('meta if get_config? ci |>.isNone then\n'
              'require PlutusCore from git "https://github.com/input-output-hk/sc-fvt" @ "staging" / "PlutusCore"\n'
              'require «Blaster» from git\n'
              '  "https://github.com/input-output-hk/Lean-blaster" @ "staging"\n', "")
old = '''  proc {
    cmd := "env"
    args := #["-u", "DYLD_LIBRARY_PATH", "-u", "LD_LIBRARY_PATH", "zig", "build"]
    cwd := pkg.dir / "ffi"
  }'''
new = '''  unless (← (pkg.dir / "ffi" / "zig-out" / "lib" / "libplutuz_ffi.a").pathExists) do
    proc {
      cmd := "env"
      args := #["-u", "DYLD_LIBRARY_PATH", "-u", "LD_LIBRARY_PATH", "zig", "build"]
      cwd := pkg.dir / "ffi"
    }'''
t = t.replace(old, new)
p.write_text(t)
PYEOF

# --- plutuz FFI static libs -------------------------------------------------
FFI=vendor/moist/ffi
if [ ! -f "$FFI/zig-out/lib/libplutuz_ffi.a" ]; then
  if [ "$(uname -s)" = "Darwin" ]; then
    mkdir -p "$FFI/zig-out/lib" /tmp/blst-ffihold
    if [ ! -d /tmp/blst-ffihold/blst-0.3.15 ]; then
      curl -sSfL https://github.com/supranational/blst/archive/refs/tags/v0.3.15.tar.gz \
        -o /tmp/blst-ffihold/blst.tar.gz
      tar -xzf /tmp/blst-ffihold/blst.tar.gz -C /tmp/blst-ffihold
    fi
    B=/tmp/blst-ffihold/blst-0.3.15
    zig cc -target aarch64-macos.14.0 -O2 -fno-builtin -Wno-unused-function \
      -D__BLST_PORTABLE__ -I"$B/bindings" -I"$B/src" -c "$B/src/server.c" \
      -o /tmp/blst-ffihold/server.o
    zig cc -target aarch64-macos.14.0 -c "$B/build/assembly.S" -o /tmp/blst-ffihold/assembly.o
    ar rcs "$FFI/zig-out/lib/libblst.a" /tmp/blst-ffihold/server.o /tmp/blst-ffihold/assembly.o
    ( cd "$FFI" && zig build-lib -target aarch64-macos.14.0 -O ReleaseFast \
        --dep plutuz -Mroot=ffi.zig -Mplutuz=../plutuz/src/root.zig \
        -I"$B/bindings" --library c zig-out/lib/libblst.a \
      && cp libroot.a zig-out/lib/libplutuz_ffi.a )
  else
    ( cd "$FFI" && zig build )
  fi
fi

# --- compile + render --------------------------------------------------------
build_gen() {
  # `lake build` is resumable; retry a few times under load/timeout.
  for _ in 1 2 3 4 5; do
    timeout 1500 lake build gen_uplc && return 0
  done
  return 1
}

for w in auction vesting escrow minting; do
  : > "$OUT/$w.compile_seconds"
  for _ in $(seq 1 "$RUNS"); do
    s=$(python3 -c 'import time; print(time.time())')
    touch GenUplc.lean
    build_gen >/dev/null 2>&1
    timeout 300 ./.lake/build/bin/gen_uplc "$w" "$OUT"
    pluc --input-format flat --echo --output-format uplc \
      "$OUT/$w.flat" > "$OUT/$w.uplc"
    e=$(python3 -c 'import time; print(time.time())')
    python3 -c "print(f'{$e-$s:.3f}')" >> "$OUT/$w.compile_seconds.tmp"
    printf '%s ' "$(tail -1 "$OUT/$w.compile_seconds.tmp")" >> "$OUT/$w.compile_seconds"
    rm -f "$OUT/$w.compile_seconds.tmp"
  done
  echo "built $w"
done
