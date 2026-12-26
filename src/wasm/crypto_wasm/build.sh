#!/usr/bin/env bash
# Build cabol_crypto.wasm — standalone Wasm (zero JS glue, zero imports)
# from the same established C crypto libraries the native evaluator links:
#   blst (-D__BLST_NO_ASM__), libsecp256k1 0.6.0 (schnorrsig+extrakeys,
#   WIDEMUL_INT64), HACL* Ed25519, digestif hash/RIPEMD-160 primitives.
#
# Hermetic: all sources come from the locked nixpkgs derivations via the
# CABOL_CRYPTO_*_SRC env vars exported by devShells.wasm in flake.nix
# (each var may point at an unpacked source tree or a .tbz/.tar.gz/.tgz
# tarball). No network access is used.
#
# Usage:  nix develop .#wasm -c bash src/wasm/crypto_wasm/build.sh
# Output: src/wasm/crypto_wasm/cabol_crypto.wasm
set -euo pipefail

cd "$(dirname "$0")"
OUT="${1:-cabol_crypto.wasm}"
WORK="$(mktemp -d)"
# Nix-store trees copied/extracted under $WORK keep read-only (0555/0444)
# modes, which makes both emcc's cache writes and the final rm fail.
# Restore write permission before removing.
trap 'chmod -R u+w "$WORK" 2>/dev/null; rm -rf "$WORK"' EXIT

fail() { echo "build.sh: $*" >&2; exit 1; }

# --- resolve source trees -------------------------------------------------
resolve() { # $1 = path (dir or tarball) -> echoes unpacked dir
  local p="$1"
  [ -n "$p" ] || fail "empty source path"
  if [ -d "$p" ]; then echo "$p"; return; fi
  [ -f "$p" ] || fail "source not found: $p"
  local d="$WORK/unpack-$RANDOM"
  mkdir -p "$d"
  case "$p" in
    *.tbz|*.tar.bz2) tar -xjf "$p" -C "$d" ;;
    *.tgz|*.tar.gz)  tar -xzf "$p" -C "$d" ;;
    *.tar)           tar -xf  "$p" -C "$d" ;;
    *) fail "unknown tarball type: $p" ;;
  esac
  echo "$d"
}

BLST_SRC="$(resolve "${CABOL_CRYPTO_BLST_SRC:-}")"
SECP_SRC="$(resolve "${CABOL_CRYPTO_SECP256K1_SRC:-}")"
HACL_SRC="$(resolve "${CABOL_CRYPTO_HACL_SRC:-}")"
DIGESTIF_SRC="$(resolve "${CABOL_CRYPTO_DIGESTIF_SRC:-}")"

# blst: ocaml bls12-381 tree (src/libblst) or a bare libblst tree.
if [ -f "$BLST_SRC/src/libblst/src/server.c" ]; then
  BLST="$BLST_SRC/src/libblst"
elif [ -f "$BLST_SRC/src/server.c" ]; then
  BLST="$BLST_SRC"
else
  fail "blst server.c not found under $BLST_SRC"
fi

# HACL*: hacl-star-raw tree or its parent (hacl-star-raw/ subdir).
if [ ! -f "$HACL_SRC/src/Hacl_Ed25519.c" ] && [ -f "$HACL_SRC/hacl-star-raw/src/Hacl_Ed25519.c" ]; then
  HACL_SRC="$HACL_SRC/hacl-star-raw"
fi
[ -f "$HACL_SRC/src/Hacl_Ed25519.c" ] || fail "Hacl_Ed25519.c not found under $HACL_SRC"

# digestif: unpacked tree (src-c/native) possibly under a versioned dir.
DIG_C=""
for d in "$DIGESTIF_SRC/src-c/native" "$DIGESTIF_SRC"/*/src-c/native; do
  if [ -f "$d/sha256.c" ]; then DIG_C="$d"; break; fi
done
[ -n "$DIG_C" ] || fail "digestif sha256.c not found under $DIGESTIF_SRC"
[ -f "$SECP_SRC/src/secp256k1.c" ] || fail "secp256k1.c not found under $SECP_SRC"

# blst vect.h vec_zero() has one inline-asm barrier under __GNUC__,
# which wasm32 clang rejects. Compile a copy of the blst C sources
# with that single guard excluding __wasm__ (barrier is a no-op here:
# vec_zero already writes through a volatile pointer).
cp -R "$BLST/src" "$WORK/blst-src"
chmod -R u+w "$WORK/blst-src"
sed -e 's/#if defined(__GNUC__) && !defined(__NVCC__)/#if defined(__GNUC__) \&\& !defined(__NVCC__) \&\& !defined(__wasm__)/' \
  "$WORK/blst-src/vect.h" > "$WORK/blst-src/vect.h.tmp" && mv "$WORK/blst-src/vect.h.tmp" "$WORK/blst-src/vect.h"
grep -q '!defined(__wasm__)' "$WORK/blst-src/vect.h" || fail "blst vect.h wasm guard patch did not apply"

# --- HACL Config.h for a generic wasm32 target (no SIMD, no __int128) ----
mkdir -p "$WORK/hacl-config"
sed -e 's/^#define TARGET_ARCHITECTURE .*/#define TARGET_ARCHITECTURE 0/' \
    -e 's/^#define HACL_CAN_COMPILE_VEC128 .*/#define HACL_CAN_COMPILE_VEC128 0/' \
    -e 's/^#define HACL_CAN_COMPILE_VEC256 .*/#define HACL_CAN_COMPILE_VEC256 0/' \
    -e 's/^#define HACL_CAN_COMPILE_UINT128 .*/#define HACL_CAN_COMPILE_UINT128 0/' \
    -e 's/^#define HACL_CAN_COMPILE_VALE .*/#define HACL_CAN_COMPILE_VALE 0/' \
    "$HACL_SRC/config/default_config.h" > "$WORK/hacl-config/Config.h"

# --- source list ------------------------------------------------------------
SRCS=(
  cabol_crypto.c
  "$WORK/blst-src/server.c"
  "$SECP_SRC/src/secp256k1.c"
  "$SECP_SRC/src/precomputed_ecmult.c"
  "$SECP_SRC/src/precomputed_ecmult_gen.c"
  "$HACL_SRC/src/Hacl_Ed25519.c"
  "$HACL_SRC/src/Hacl_Curve25519_51.c"
  "$HACL_SRC/src/Hacl_Hash_SHA2.c"
  "$HACL_SRC/src/Hacl_Hash_Base.c"
  "$DIG_C/sha256.c"
  "$DIG_C/sha3.c"
  "$DIG_C/blake2b.c"
  "$DIG_C/ripemd160.c"
)

INCLUDES=(
  -I"$BLST/bindings"
  -I"$BLST/../bindings"
  # NOTE: no -I"$BLST/src" — blst's internal sha256.h/vect.h would
  # shadow digestif's sha256.h; server.c's quote-includes resolve
  # relative to their own directory.
  -I"$SECP_SRC/include"
  -I"$SECP_SRC/src"
  -I"$HACL_SRC/include"
  -I"$HACL_SRC/karamel/include"
  -I"$HACL_SRC/karamel/krmllib/include"
  -I"$HACL_SRC/karamel/krmllib/dist/minimal"
  -I"$WORK/hacl-config"
  -I"$DIG_C"
)

DEFINES=(
  -DKRML_VERIFIED_UINT128=1
  -D__BLST_NO_ASM__
  -DENABLE_MODULE_SCHNORRSIG=1
  -DENABLE_MODULE_EXTRAKEYS=1
  -DSECP256K1_WIDEMUL_INT64=1
  -O2 -std=c11 -Wall
)

EXPORTS=(
  cabol_sha2_256 cabol_sha3_256 cabol_blake2b_256 cabol_blake2b_224
  cabol_keccak_256 cabol_ripemd_160
  cabol_verify_ed25519 cabol_verify_ecdsa_secp256k1
  cabol_verify_schnorr_secp256k1
  cabol_bls_g1_add cabol_bls_g1_neg cabol_bls_g1_scalar_mul
  cabol_bls_g1_equal cabol_bls_g1_compress cabol_bls_g1_uncompress
  cabol_bls_g1_hash_to_group
  cabol_bls_g2_add cabol_bls_g2_neg cabol_bls_g2_scalar_mul
  cabol_bls_g2_equal cabol_bls_g2_compress cabol_bls_g2_uncompress
  cabol_bls_g2_hash_to_group
  cabol_bls_miller_loop cabol_bls_mul_ml_result cabol_bls_final_verify
  cabol_bls_fp12_size
  cabol_crypto_scratch_ptr cabol_crypto_scratch_size
  cabol_crypto_scratch_alloc cabol_crypto_scratch_reset
)

# --- toolchain: clang wasm32 -nostdlib preferred, emcc fallback ---------
# The clang path is truly import-free (emcc STANDALONE_WASM still
# imports wasi_snapshot_preview1 fd_* from its libc). It needs libc
# *headers* only, taken from the emcc sysroot seeded below.
# Nixpkgs emcc copies its read-only /nix/store cache into a fresh
# EM_CACHE keeping 0555 directory modes, so emcc then fails with
# "Permission denied" writing the cache (and rm -rf fails too). Fix:
# seed EM_CACHE by copying the bundled cache into a temp dir and
# chmod -R u+w it (the exit trap also chmods before rm -rf).
EM_CACHE="${EM_CACHE:-$WORK/emcache}"
# R2 WASM emcc fallback: an inherited EM_CACHE that is read-only or
# owned by another user (nix-store cache, shared home cache) makes
# seeding fail under [set -e] or emcc fail later with permission
# errors. Probe uid ownership AND writability first (a writable dir
# owned by another uid can still break emcc's cache locks/renames),
# fall back to a fresh private cache, and re-check the fallback.
emcache_dir_uid() {
  # Owner uid of $1; empty on failure. Detect GNU vs BSD stat first:
  # on GNU stat, `stat -f %u` means --file-system, prints multi-line
  # info and errors on %u, so chaining `|| stat -c %u` would
  # concatenate both outputs and break the uid comparison.
  local uid=""
  if stat --version >/dev/null 2>&1; then
    uid="$(stat -c %u "$1" 2>/dev/null)" || uid=""
  else
    uid="$(stat -f %u "$1" 2>/dev/null)" || uid=""
  fi
  case "$uid" in
    ''|*[!0-9]*) uid="" ;;
  esac
  printf '%s' "$uid"
}
emcache_usable() {
  if [ -d "$1" ]; then
    [ -w "$1" ] || return 1
    local owner_uid
    owner_uid="$(emcache_dir_uid "$1")"
    [ -z "$owner_uid" ] || [ "$owner_uid" = "$(id -u)" ]
  else
    [ -w "$(dirname "$1")" ]
  fi
}
emcache_fallback() {
  # Fresh private dir (never a reused, possibly partial, cache),
  # re-checked for writability before use.
  local cand
  cand="$(mktemp -d "$WORK/emcache.XXXXXX" 2>/dev/null)" || cand=""
  if [ -n "$cand" ] && [ -w "$cand" ]; then
    EM_CACHE="$cand"
  else
    EM_CACHE="$WORK/emcache"
    mkdir -p "$EM_CACHE"
  fi
}
if ! emcache_usable "$EM_CACHE"; then
  echo "build.sh: EM_CACHE $EM_CACHE is not usable (not writable or not owned by uid $(id -u)); using a fresh private cache" >&2
  emcache_fallback
  if ! emcache_usable "$EM_CACHE"; then
    echo "build.sh: fallback EM_CACHE $EM_CACHE is still not writable; aborting" >&2
    exit 1
  fi
fi
if command -v emcc >/dev/null 2>&1 && [ ! -d "$EM_CACHE/sysroot" ]; then
  mkdir -p "$EM_CACHE"
  EM_SRC_CACHE="$(dirname "$(dirname "$(command -v emcc)")")/share/emscripten/cache"
  if [ -d "$EM_SRC_CACHE" ]; then
    if ! cp -R "$EM_SRC_CACHE/." "$EM_CACHE/" 2>/dev/null; then
      # Partial copy: never reuse the broken dir — seed a FRESH
      # private mktemp dir instead and retry the seed there once.
      echo "build.sh: seeding EM_CACHE from $EM_SRC_CACHE failed; retrying in a fresh private cache" >&2
      emcache_fallback
      cp -R "$EM_SRC_CACHE/." "$EM_CACHE/" 2>/dev/null || true
      chmod -R u+w "$EM_CACHE" 2>/dev/null || true
    else
      chmod -R u+w "$EM_CACHE" 2>/dev/null || true
    fi
  fi
fi
export EM_CACHE

CLANG=""
for c in "${CABOL_CRYPTO_CLANG:-}" clang-unwrapped clang; do
  [ -n "$c" ] || continue
  command -v "$c" >/dev/null 2>&1 || continue
  if "$c" --target=wasm32 -nostdlib -Wl,--no-entry -Wl,--export-memory -x c - -o "$WORK/probe.wasm" <<<'' 2>/dev/null; then
    CLANG="$(command -v "$c")"; break;
  fi
done

if [ -n "$CLANG" ]; then
  echo "build.sh: using clang ($("$CLANG" --version | head -1)) wasm32 -nostdlib"
  SYSROOT_INC=()
  [ -d "$EM_CACHE/sysroot/include" ] && SYSROOT_INC=(-I"$EM_CACHE/sysroot/include")
  # compiler-rt for __multi3 & friends (secp256k1 u128 paths on wasm32)
  RT_LIB=()
  [ -f "$EM_CACHE/sysroot/lib/wasm32-emscripten/libcompiler_rt.a" ] && \
    RT_LIB=("$EM_CACHE/sysroot/lib/wasm32-emscripten/libcompiler_rt.a")
  "$CLANG" --target=wasm32 -nostdlib -DCABOL_CRYPTO_NOSTDLIB \
    -DUSE_EXTERNAL_DEFAULT_CALLBACKS=1 -fno-builtin \
    ${SYSROOT_INC[@]+"${SYSROOT_INC[@]}"} "${DEFINES[@]}" "${INCLUDES[@]}" "${SRCS[@]}" ${RT_LIB[@]+"${RT_LIB[@]}"} \
    -Wl,--no-entry -Wl,--export-all -Wl,--export-memory -Wl,--strip-all \
    -Wl,-z,stack-size=1048576 -o "$OUT"
elif command -v emcc >/dev/null 2>&1; then
  echo "build.sh: using emcc ($(emcc --version | head -1)) STANDALONE_WASM"
  EXPORTED=""
  for f in "${EXPORTS[@]}"; do EXPORTED="$EXPORTED,_$f"; done
  emcc "${DEFINES[@]}" "${INCLUDES[@]}" "${SRCS[@]}" \
    -sSTANDALONE_WASM=1 --no-entry \
    -sEXPORTED_FUNCTIONS="${EXPORTED#,}" \
    -sALLOW_MEMORY_GROWTH=0 \
    -o "$OUT"
else
  fail "neither emcc nor clang found; run inside: nix develop .#wasm"
fi

echo "build.sh: built $OUT ($(wc -c < "$OUT") bytes)"
