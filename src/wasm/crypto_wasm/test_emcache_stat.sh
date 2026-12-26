#!/usr/bin/env bash
# Durable check for emcache_dir_uid/emcache_usable in build.sh.
# Exercises the real host stat plus mocked GNU and BSD stat binaries.
# The GNU mock reproduces coreutils behaviour: `stat -f %u` prints
# multi-line filesystem info and exits 1, while `stat -c %u` prints
# the uid — the old `stat -f %u || stat -c %u` chain concatenated both.
set -euo pipefail
cd "$(dirname "$0")"
eval "$(sed -n '/^emcache_dir_uid()/,/^}/p; /^emcache_usable()/,/^}/p' build.sh)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/cache" "$tmp/gnu-bin" "$tmp/bsd-bin"
chmod 700 "$tmp/cache"

[ "$(emcache_dir_uid "$tmp/cache")" = "$(id -u)" ]
emcache_usable "$tmp/cache"
echo "host stat: emcache_usable PASS"

cat > "$tmp/gnu-bin/stat" <<'EOF'
#!/bin/sh
if [ "$1" = "--version" ]; then echo "stat (GNU coreutils) 9.4"; exit 0; fi
if [ "$1" = "-f" ]; then
  printf '  File: "%s"\n  ID: abc\nBlock size: 4096\n' "$3"
  exit 1
fi
if [ "$1" = "-c" ] && [ "$2" = "%u" ]; then printf '1000\n'; exit 0; fi
exit 1
EOF
printf '#!/bin/sh\nif [ "$1" = "-u" ]; then echo 1000; exit 0; fi\nexec /usr/bin/id "$@"\n' > "$tmp/gnu-bin/id"

printf '#!/bin/sh\nif [ "$1" = "--version" ]; then exit 1; fi\nif [ "$1" = "-f" ]; then id -u; exit 0; fi\nexit 1\n' > "$tmp/bsd-bin/stat"
chmod +x "$tmp/gnu-bin/stat" "$tmp/gnu-bin/id" "$tmp/bsd-bin/stat"

run_case() {
  PATH="$1:$PATH" FIXTURE_CACHE="$tmp/cache" FIXTURE_DIR="$PWD" bash -c '
    set -euo pipefail
    cd "$FIXTURE_DIR"
    eval "$(sed -n "/^emcache_dir_uid()/,/^}/p; /^emcache_usable()/,/^}/p" build.sh)"
    uid="$(emcache_dir_uid "$FIXTURE_CACHE")"
    case "$uid" in
      ""|*[!0-9]*) echo "FAIL: non-integer uid [$uid]"; exit 1 ;;
    esac
    [ "$uid" = "$(id -u)" ] || { echo "FAIL: uid [$uid] != id -u [$(id -u)]"; exit 1; }
    emcache_usable "$FIXTURE_CACHE"
  ' "$0"
}

run_case "$tmp/gnu-bin"
echo "GNU mock stat: emcache_usable PASS"
run_case "$tmp/bsd-bin"
echo "BSD mock stat: emcache_usable PASS"
echo "test_emcache_stat: PASS"
