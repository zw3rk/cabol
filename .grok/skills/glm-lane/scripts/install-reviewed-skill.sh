#!/usr/bin/env bash
# Atomically install the reviewed repository glm-lane skill as a client mirror.
set -euo pipefail

repo_skill="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
target="${1:-$HOME/.grok/skills/glm-lane}"
target_parent="$(dirname -- "$target")"
target_name="$(basename -- "$target")"

test "$target_name" = glm-lane || {
  echo "install target must end in glm-lane: $target" >&2
  exit 2
}
test -f "$repo_skill/SKILL.md" || {
  echo "repository skill missing: $repo_skill" >&2
  exit 2
}
mkdir -p "$target_parent"
stage_root="$(mktemp -d "$target_parent/.glm-lane.install.XXXXXX")"
stage="$stage_root/glm-lane"
backup=""

cleanup() {
  if test -d "$stage_root"; then
    rm -rf -- "$stage_root"
  fi
}
trap cleanup EXIT

cp -R "$repo_skill" "$stage"
chmod +x "$stage/scripts/"*.sh

if test -e "$target" || test -L "$target"; then
  backup="$target_parent/glm-lane.previous.$(date -u +%Y%m%dT%H%M%SZ).$$"
  mv -- "$target" "$backup"
fi
if ! mv -- "$stage" "$target"; then
  if test -n "$backup" && ! test -e "$target"; then
    mv -- "$backup" "$target"
  fi
  exit 1
fi

if ! diff -qr "$repo_skill" "$target"; then
  echo "installed skill verification failed: $target" >&2
  failed="$target_parent/glm-lane.failed.$(date -u +%Y%m%dT%H%M%SZ).$$"
  mv -- "$target" "$failed"
  if test -n "$backup"; then
    mv -- "$backup" "$target"
  fi
  echo "failed client retained at: $failed" >&2
  exit 1
fi
echo "installed reviewed glm-lane client: $target"
if test -n "$backup"; then
  echo "previous client retained at: $backup"
fi
