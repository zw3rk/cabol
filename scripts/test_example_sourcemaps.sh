#!/bin/bash
# Verify the complete published example UPLC + Source Map v3 artifact set.

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

LIST=$(mktemp "${TMPDIR:-/tmp}/cabol-example-uplc.XXXXXX")
RUN_DIR=$(mktemp -d "${TMPDIR:-/tmp}/cabol-example-maps.XXXXXX")
trap 'rm -f "$LIST"; rm -rf "$RUN_DIR"' EXIT

git ls-files | sed -n '/^examples\/.*\.uplc$/p' | sort > "$LIST"

if [[ ! -s "$LIST" ]]; then
  echo "example sourcemaps: no tracked UPLC artifacts" >&2
  exit 1
fi

# A generated map beside an example is publication dirt unless it is tracked.
while IFS= read -r map; do
  if ! git ls-files --error-unmatch "$map" >/dev/null 2>&1; then
    echo "example sourcemaps: untracked map: $map" >&2
    exit 1
  fi
done < <(find examples -name '*.uplc.map' -type f | sort)

# Inventory must be complete before spending time rebuilding artifacts.
while IFS= read -r uplc; do
  source=${uplc%.uplc}.cabol
  map=$uplc.map
  if [[ ! -f "$source" ]]; then
    echo "example sourcemaps: missing source for $uplc" >&2
    exit 1
  fi
  if ! git ls-files --error-unmatch "$map" >/dev/null 2>&1; then
    echo "example sourcemaps: missing tracked map for $uplc" >&2
    exit 1
  fi
done < "$LIST"

make build >/dev/null

count=0
while IFS= read -r uplc; do
  count=$((count + 1))
  source=${uplc%.uplc}.cabol
  map=$uplc.map
  fresh=$RUN_DIR/$count.uplc

  if ! _build/default/src/cabol.exe compile "$source" -o "$fresh" \
      --source-map >/dev/null 2>&1; then
    echo "example sourcemaps: compile failed: $source" >&2
    exit 1
  fi
  if ! cmp -s "$uplc" "$fresh"; then
    echo "example sourcemaps: stale UPLC: $uplc" >&2
    exit 1
  fi
  if ! python3 - "$map" "$fresh.map" "$uplc" <<'PY'
import json
import sys

published_path, rebuilt_path, expected_file = sys.argv[1:]
with open(published_path, encoding="utf-8") as handle:
    published = json.load(handle)
with open(rebuilt_path, encoding="utf-8") as handle:
    rebuilt = json.load(handle)
if published.get("file") != expected_file:
    raise SystemExit(
        f"example sourcemaps: {published_path} names {published.get('file')!r}, "
        f"expected {expected_file!r}")
published["file"] = "<generated-output>"
rebuilt["file"] = "<generated-output>"
if published != rebuilt:
    raise SystemExit(f"example sourcemaps: stale map: {published_path}")
PY
  then
    exit 1
  fi
done < "$LIST"

echo "example sourcemaps: PASS ($count tracked UPLC/map pairs)"
