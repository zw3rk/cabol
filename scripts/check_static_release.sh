#!/usr/bin/env bash
# Mechanical portability gate for standalone static/portable release binaries.
# Usage: scripts/check_static_release.sh <bin-dir>
#   Linux: every binary must have NO dynamic dependencies (no NEEDED entries).
#   macOS: `otool -L` must show ZERO /nix/store references and only
#          Apple /usr/lib system libraries.
set -euo pipefail

BIN_DIR="${1:?usage: check_static_release.sh <bin-dir>}"
OS="$(uname -s)"

fail=0
checked=0
for bin in "$BIN_DIR"/*; do
  [ -x "$bin" ] || continue
  checked=$((checked + 1))
  echo "=== $bin ==="
  case "$OS" in
    Darwin)
      otool -L "$bin"
      if otool -L "$bin" | tail -n +2 | grep -q "/nix/store"; then
        echo "error: $bin references /nix/store (not a portable release binary)" >&2
        fail=1
      fi
      non_system="$(otool -L "$bin" | tail -n +2 | awk '{print $1}' | grep -v '^/usr/lib/' || true)"
      if [ -n "$non_system" ]; then
        echo "error: $bin links non-system libraries:" >&2
        echo "$non_system" >&2
        fail=1
      fi
      ;;
    Linux)
      if command -v readelf >/dev/null 2>&1; then
        # R2: check readelf's own exit code first — a failed readelf
        # (corrupt/non-ELF binary) must not masquerade as "no NEEDED".
        dyn_out=""
        if ! dyn_out="$(readelf -d "$bin" 2>&1)"; then
          echo "error: readelf failed on $bin (not a readable ELF?):" >&2
          printf '%s\n' "$dyn_out" >&2
          fail=1
        fi
        printf '%s\n' "$dyn_out"
        if printf '%s\n' "$dyn_out" | grep -q "NEEDED"; then
          echo "error: $bin has dynamic dependencies (not a static release binary)" >&2
          fail=1
        fi
      else
        file "$bin"
        if ! file "$bin" | grep -q "statically linked"; then
          echo "error: $bin is not statically linked" >&2
          fail=1
        fi
        if command -v ldd >/dev/null 2>&1 && ldd "$bin" 2>/dev/null | grep -q "/nix/store"; then
          echo "error: $bin resolves libraries from /nix/store" >&2
          fail=1
        fi
      fi
      ;;
    *)
      echo "error: unsupported OS $OS" >&2
      exit 2
      ;;
  esac
done

if [ "$checked" -eq 0 ]; then
  echo "error: no executable binaries found in $BIN_DIR" >&2
  exit 1
fi
if [ "$fail" -ne 0 ]; then
  echo "PORTABILITY CHECK FAILED" >&2
  exit 1
fi
echo "portability check passed ($OS): zero /nix/store runtime references"
