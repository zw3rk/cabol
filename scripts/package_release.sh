#!/usr/bin/env bash
# Build the portable static CABOL release tarball and (with --check) verify it.
#
# Builds .#cabol-static hermetically (pluc replaced by nix/no-pluc so no
# private SSH access is needed), verifies portable linkage on every binary
# (otool -L on Darwin: only /usr/lib/ entries, zero /nix/store; readelf/ldd
# on Linux: no NEEDED entries), stages the thirteen binaries plus README.md,
# RELEASE-NOTES.md and LICENSE (when present) deterministically into
# dist/cabol-<version>-<os>-<arch>.tar.gz, and writes dist/SHA256SUMS.txt.
#
# With --check the tarball is extracted into a clean temporary directory,
# checksums are re-verified, linkage is re-checked on the extracted
# binaries, and every binary's version entry point is invoked.
set -euo pipefail

VERSION="0.9.2"
OUT_DIR="dist"
CHECK=0
BINARIES="cabol pascard adabasic cardalog karda cardaql uplcc spada forthano lamada linada adatalk objuplc cabol-dap"

usage() {
  cat <<'EOF'
Usage: scripts/package_release.sh [--version VERSION] [--out-dir DIR] [--check]

Options:
  --version VERSION   Release version (default: 0.9.2)
  --out-dir DIR       Output directory for tarball + SHA256SUMS.txt (default: dist)
  --check             After building, extract the tarball to a clean temp dir,
                      verify SHA256SUMS.txt and static linkage, and run the
                      version check on every extracted binary
  --help              Show this help and exit
EOF
}

fail() { echo "error: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --version) [ $# -ge 2 ] || fail "--version needs a value"; VERSION="$2"; shift 2 ;;
    --version=*) VERSION="${1#--version=}"; shift ;;
    --out-dir) [ $# -ge 2 ] || fail "--out-dir needs a value"; OUT_DIR="$2"; shift 2 ;;
    --out-dir=*) OUT_DIR="${1#--out-dir=}"; shift ;;
    --check) CHECK=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) fail "unknown argument: $1 (see --help)" ;;
  esac
done
[ -n "$VERSION" ] || fail "empty --version"
[ -n "$OUT_DIR" ] || fail "empty --out-dir"

# --- platform naming: darwin-arm64 / linux-x86_64 style -------------------
raw_os="$(uname -s)"
raw_arch="$(uname -m)"
case "$raw_os" in
  Darwin) OS="darwin" ;;
  Linux) OS="linux" ;;
  *) fail "unsupported OS: $raw_os" ;;
esac
case "$raw_arch" in
  arm64) ARCH="arm64" ;;
  aarch64) if [ "$OS" = darwin ]; then ARCH="arm64"; else ARCH="aarch64"; fi ;;
  x86_64|amd64) ARCH="x86_64" ;;
  *) ARCH="$raw_arch" ;;
esac
PLATFORM="${OS}-${ARCH}"
TARBALL_NAME="cabol-${VERSION}-${PLATFORM}.tar.gz"

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo_root"

# --- checksum helper -------------------------------------------------------
sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}';
  elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}';
  else fail "need sha256sum or shasum"; fi
}

# --- portable linkage gate -------------------------------------------------
verify_linkage() {
  local bin="$1"
  [ -f "$bin" ] || fail "missing binary: $bin"
  if [ "$OS" = darwin ]; then
    command -v otool >/dev/null 2>&1 || fail "otool not found (needed on Darwin)"
    local deps
    deps="$(otool -L "$bin" | tail -n +2)"
    if printf '%s\n' "$deps" | grep -q "/nix/store"; then
      echo "error: $bin references /nix/store (not portable):" >&2
      printf '%s\n' "$deps" >&2; exit 1
    fi
    local non_system
    non_system="$(printf '%s\n' "$deps" | awk '{print $1}' | grep -v '^/usr/lib/' || true)"
    if [ -n "$non_system" ]; then
      echo "error: $bin links non-system libraries:" >&2
      printf '%s\n' "$non_system" >&2; exit 1
    fi
    echo "linkage ok (darwin, /usr/lib only): $bin"
  else
    if command -v readelf >/dev/null 2>&1; then
      # R2: surface readelf's own failure instead of piping it into
      # grep (a failed readelf previously masked as "fully static").
      local dyn_out=""
      if ! dyn_out="$(readelf -d "$bin" 2>&1)"; then
        echo "error: readelf failed on $bin (not a readable ELF?):" >&2
        printf '%s\n' "$dyn_out" >&2; exit 1
      fi
      if printf '%s\n' "$dyn_out" | grep -q "NEEDED"; then
        echo "error: $bin has dynamic dependencies (not fully static):" >&2
        printf '%s\n' "$dyn_out" >&2; exit 1
      fi
    elif command -v ldd >/dev/null 2>&1; then
      local ldd_out
      ldd_out="$(ldd "$bin" 2>&1 || true)"
      case "$ldd_out" in
        *"not a dynamic executable"*|*"statically linked"*) : ;;
        *) echo "error: $bin appears dynamically linked:" >&2; printf '%s\n' "$ldd_out" >&2; exit 1 ;;
      esac
    else
      fail "need readelf or ldd for the Linux linkage check"
    fi
    echo "linkage ok (linux, fully static): $bin"
  fi
}

# --- version invocation ----------------------------------------------------
# cabol/pascard/adabasic/cardalog/karda/cardaql/uplcc/spada/forthano/lamada/linada/adatalk/objuplc print a banner for --version and for
# the `version` subcommand; cabol-dap is a stdio DAP server whose CLI entry
# point only implements --help (otherwise reading DAP messages from stdin).
# Always close stdin (</dev/null) so invocations never block on an open TTY/pipe.
verify_version() {
  local bin="$1" out rc
  if [ "$(basename "$bin")" = "cabol-dap" ]; then
    out="$(timeout 30 "$bin" --help </dev/null 2>&1)" && rc=0 || rc=$?
    [ "$rc" -eq 0 ] || fail "$bin: --help failed (exit $rc): $out"
    [ -n "$out" ] || fail "$bin: no output from --help"
    echo "version ok: $bin -> $(printf '%s' "$out" | head -n 1)"
    return 0
  fi
  out="$(timeout 30 "$bin" --version </dev/null 2>&1)" && rc=0 || rc=$?
  if [ "$rc" -ne 0 ]; then
    out="$(timeout 30 "$bin" version </dev/null 2>&1)" && rc=0 || rc=$?
  fi
  if [ "$rc" -ne 0 ]; then
    fail "$bin: version invocation failed (exit $rc): $out"
  fi
  if [ -z "$out" ]; then
    out="$(timeout 30 "$bin" --help </dev/null 2>&1)" && rc=0 || rc=$?
    [ "$rc" -eq 0 ] || fail "$bin: --help fallback failed (exit $rc)"
    [ -n "$out" ] || fail "$bin: no output from --version/--help"
  fi
  echo "version ok: $bin -> $(printf '%s' "$out" | head -n 1)"
}

# --- build -----------------------------------------------------------------
echo "building .#cabol-static (pluc overridden with path:./nix/no-pluc)..."
STATIC_OUT=""
if ! STATIC_OUT="$(timeout 1800 nix build --override-input pluc path:./nix/no-pluc --no-link --print-out-paths .#cabol-static 2>&1)"; then
  echo "warning: build with --override-input pluc path:./nix/no-pluc failed; retrying plain .#cabol-static" >&2
  printf '%s\n' "$STATIC_OUT" >&2
  STATIC_OUT="$(timeout 1800 nix build --no-link --print-out-paths .#cabol-static)"
fi
STATIC_OUT="$(printf '%s\n' "$STATIC_OUT" | tail -n 1)"
[ -n "$STATIC_OUT" ] && [ -d "$STATIC_OUT/bin" ] || fail "unexpected cabol-static output: $STATIC_OUT"
echo "cabol-static: $STATIC_OUT"

for b in $BINARIES; do
  [ -x "$STATIC_OUT/bin/$b" ] || fail "cabol-static is missing bin/$b"
  verify_linkage "$STATIC_OUT/bin/$b"
done

# --- stage + tarball --------------------------------------------------------
mkdir -p "$OUT_DIR"
OUT_DIR_ABS="$(cd "$OUT_DIR" && pwd)"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
mkdir -p "$STAGING/bin"
for b in $BINARIES; do cp "$STATIC_OUT/bin/$b" "$STAGING/bin/$b"; done
chmod +x "$STAGING/bin/"*
cp README.md "$STAGING/README.md"
cp RELEASE-NOTES.md "$STAGING/RELEASE-NOTES.md"
if [ -f LICENSE ]; then cp LICENSE "$STAGING/LICENSE"; fi

TARBALL="$OUT_DIR_ABS/$TARBALL_NAME"
export COPYFILE_DISABLE=1
tar_members="bin README.md RELEASE-NOTES.md"
[ -f "$STAGING/LICENSE" ] && tar_members="$tar_members LICENSE"
# Deterministic where the local tar supports it (GNU tar and BSD tar >= 3.2).
if tar --sort=name --mtime='2026-01-01' --owner=0 --group=0 --numeric-owner -cf /dev/null -C "$STAGING" $tar_members 2>/dev/null; then
  GZIP=-n tar --sort=name --mtime='2026-01-01' --owner=0 --group=0 --numeric-owner -czf "$TARBALL" -C "$STAGING" $tar_members
else
  tar -czf "$TARBALL" -C "$STAGING" $tar_members
fi

SUM="$(sha256_of "$TARBALL")"
printf '%s  %s\n' "$SUM" "$TARBALL_NAME" > "$OUT_DIR_ABS/SHA256SUMS.txt"
echo "tarball: $TARBALL"
echo "sha256:  $SUM"
ls -l "$TARBALL" "$OUT_DIR_ABS/SHA256SUMS.txt"

# --- --check: extract clean, verify checksum/linkage/version --------------
if [ "$CHECK" = 1 ]; then
  echo "== package-release --check: extracting $TARBALL_NAME to a clean temp dir"
  CHECK_DIR="$(mktemp -d)"
  tar -xzf "$TARBALL" -C "$CHECK_DIR"
  EXTRACTED_SUM="$(sha256_of "$TARBALL")"
  [ "$EXTRACTED_SUM" = "$SUM" ] || fail "tarball checksum changed after staging"
  RECORDED_SUM="$(awk -v n="$TARBALL_NAME" '$2 == n {print $1}' "$OUT_DIR_ABS/SHA256SUMS.txt")"
  [ "$RECORDED_SUM" = "$SUM" ] || fail "SHA256SUMS.txt mismatch for $TARBALL_NAME"
  echo "checksum ok: SHA256SUMS.txt matches $TARBALL_NAME ($SUM)"
  for b in $BINARIES; do
    verify_linkage "$CHECK_DIR/bin/$b"
    verify_version "$CHECK_DIR/bin/$b"
  done
  rm -rf "$CHECK_DIR"
  echo "package-release --check: PASS ($TARBALL_NAME)"
fi
