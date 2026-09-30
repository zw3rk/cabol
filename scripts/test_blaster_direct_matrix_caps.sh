#!/usr/bin/env bash
# Hermetic cap-enforcement and per-attempt artifact tests for the direct
# matrix driver (scripts/test_blaster_direct_matrix.sh). WO-B-CAP
# (blaster completion campaign 2026-09-30).
#
# Fakes `make` and the two evidence python tools via a PATH shim: no Lake,
# no nix, no dune, and no real receipts or status writes into any repo.
# All scratch work happens under a fresh mktemp -d directory.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
DRIVER="$REPO_ROOT/scripts/test_blaster_direct_matrix.sh"
COMMITTED_TSV="$REPO_ROOT/test/blaster_prep_cek/ctf-matrix.tsv"

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

ok() {
  printf 'ok: %s\n' "$*"
}

[ -r "$DRIVER" ] || fail "driver is missing: $DRIVER"
[ -r "$COMMITTED_TSV" ] || fail "committed matrix TSV is missing: $COMMITTED_TSV"

SCRATCH=$(mktemp -d "${TMPDIR:-/tmp}/blaster-direct-matrix-caps.XXXXXX") ||
  fail "mktemp -d failed"
cleanup() {
  rm -rf -- "$SCRATCH"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# ---- PATH shim: fake make + evidence-writer python3 ------------------------

SHIM="$SCRATCH/shim"
mkdir -p "$SHIM"

cat > "$SHIM/make" <<'SHIM'
#!/usr/bin/env bash
# Fake make: records the per-invocation environment, then mimics pass/fail.
set -euo pipefail
record=${FAKE_MAKE_RECORD:?}
target=
for arg in "$@"; do
  case "$arg" in test-blaster-*) target=$arg ;; esac
done
[ -n "$target" ] || { echo "fake make: no test-blaster-* target in: $*" >&2; exit 90; }
printf '%s\t%s\t%s\t%s\n' "$target" \
  "${BLASTER_LAKE_TIMEOUT_SECONDS-unset}" \
  "${BLASTER_CTF_WORKDIR-unset}" \
  "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES-unset}" >> "$record"
case ",${FAKE_MAKE_FAIL_TARGETS:-}," in
  *",${target},"*)
    echo "error: Lean exited with nonzero status code" >&2
    exit 1
    ;;
esac
echo "strict Cardano CTF Blaster Lake targets complete"
SHIM
chmod +x "$SHIM/make"

cat > "$SHIM/python3" <<'SHIM'
#!/usr/bin/env bash
# Fake python3: intercepts the evidence writers so the driver cannot write
# real receipts or status into a repo; anything else delegates.
set -euo pipefail
case "${1##*/}" in
  write_blaster_evidence_receipt.py|blaster_status.py)
    printf '%s\n' "$*" >> "${FAKE_PYTHON_RECORD:?}"
    exit 0
    ;;
esac
exec "${FAKE_REAL_PYTHON3:?}" "$@"
SHIM
chmod +x "$SHIM/python3"

FAKE_REAL_PYTHON3=$(command -v python3) || fail "no real python3 on PATH"
export FAKE_REAL_PYTHON3

PHASE_RECORD=$SCRATCH/unset.records
PHASE_PY=$SCRATCH/unset.python
new_phase() {
  local p=$1
  mkdir -p "$p"
  PHASE_RECORD="$p/make-records.tsv"
  PHASE_PY="$p/python-records.log"
  : > "$PHASE_RECORD"
  : > "$PHASE_PY"
}

invoke() { # $1 = driver path, $2 = per-run output dir, rest = NAME=value env
  local drv=$1 out=$2
  shift 2
  mkdir -p "$out"
  PATH="$SHIM:$PATH" \
    FAKE_MAKE_RECORD="$PHASE_RECORD" \
    FAKE_PYTHON_RECORD="$PHASE_PY" \
    env "$@" bash "$drv" "$out"
}

record_field_for() { # $1 = make target, $2 = record column
  awk -F'\t' -v t="$1" -v f="$2" '$1 == t { print $f }' "$PHASE_RECORD"
}

# ---------------------------------------------------------------------------
# 1. Positive: per-row caps and profiles come from the committed TSV.
new_phase "$SCRATCH/caps"
C07=$SCRATCH/caps/out-c07
B13=$SCRATCH/caps/out-b13
P04=$SCRATCH/caps/out-p04

set +e
invoke "$DRIVER" "$C07" BLASTER_DIRECT_CASES=ctf-07-multisig-treasury-v2 \
  >"$SCRATCH/caps/c07.stdout" 2>"$SCRATCH/caps/c07.stderr"
rc=$?
set -e
[ "$rc" -eq 0 ] || fail "ctf-07 invocation exited $rc; stderr: $(cat "$SCRATCH/caps/c07.stderr")"
[ "$(record_field_for test-blaster-ctf-07-nix 2)" = "3600" ] ||
  fail "ctf-07 recorded BLASTER_LAKE_TIMEOUT_SECONDS '$(record_field_for test-blaster-ctf-07-nix 2)', expected 3600"
[ "$(record_field_for test-blaster-ctf-07-nix 4)" = "1" ] ||
  fail "ctf-07 recorded legacy-list profile env '$(record_field_for test-blaster-ctf-07-nix 4)', expected 1"
wd=$(record_field_for test-blaster-ctf-07-nix 3)
case "$wd" in
  "$C07"/work/*) ;;
  *) fail "ctf-07 workdir is not a fresh per-attempt dir under the run scratch: $wd" ;;
esac
[ -d "$wd" ] || fail "ctf-07 per-attempt workdir was not created: $wd"
ok "ctf-07 ran with BLASTER_LAKE_TIMEOUT_SECONDS=3600 (legacy-list) and a fresh per-attempt workdir"

set +e
invoke "$DRIVER" "$B13" BLASTER_DIRECT_CASES=bank-13-almost-there \
  >"$SCRATCH/caps/b13.stdout" 2>"$SCRATCH/caps/b13.stderr"
rc=$?
set -e
[ "$rc" -eq 0 ] || fail "bank-13 invocation exited $rc; stderr: $(cat "$SCRATCH/caps/b13.stderr")"
[ "$(record_field_for test-blaster-bank-13-nix 2)" = "3600" ] ||
  fail "bank-13 recorded BLASTER_LAKE_TIMEOUT_SECONDS '$(record_field_for test-blaster-bank-13-nix 2)', expected 3600"
[ "$(record_field_for test-blaster-bank-13-nix 4)" = "unset" ] ||
  fail "bank-13 (plain) leaked legacy-list profile env '$(record_field_for test-blaster-bank-13-nix 4)'"
ok "bank-13 ran with BLASTER_LAKE_TIMEOUT_SECONDS=3600 (plain, no legacy env)"

set +e
invoke "$DRIVER" "$P04" BLASTER_DIRECT_CASES=ctf-04-tipjar \
  >"$SCRATCH/caps/p04.stdout" 2>"$SCRATCH/caps/p04.stderr"
rc=$?
set -e
[ "$rc" -eq 0 ] || fail "ctf-04 invocation exited $rc; stderr: $(cat "$SCRATCH/caps/p04.stderr")"
[ "$(record_field_for test-blaster-ctf-04-nix 2)" = "3600" ] ||
  fail "ctf-04 (plain) recorded BLASTER_LAKE_TIMEOUT_SECONDS '$(record_field_for test-blaster-ctf-04-nix 2)', expected 3600"
[ "$(record_field_for test-blaster-ctf-04-nix 4)" = "unset" ] ||
  fail "ctf-04 (plain) leaked legacy-list profile env '$(record_field_for test-blaster-ctf-04-nix 4)'"
grep -q "write_blaster_evidence_receipt.py" "$PHASE_PY" ||
  fail "no receipt-writer invocation recorded for the caps runs"
ok "plain row ran with BLASTER_LAKE_TIMEOUT_SECONDS=3600 and receipts were requested"

# ---------------------------------------------------------------------------
# 2. Negative (grep-level regression): a blanket default timeout export must
#    be impossible in the driver.
pat_default='BLASTER_LAKE_TIMEOUT_SECONDS:-[0-9]'
pat_literal="BLASTER_LAKE_TIMEOUT_SECONDS=[\"']?[0-9]"
if grep -nE "$pat_default" "$DRIVER"; then
  fail "driver still carries a blanket BLASTER_LAKE_TIMEOUT_SECONDS default (match above)"
fi
if grep -nE "$pat_literal" "$DRIVER"; then
  fail "driver hard-codes a BLASTER_LAKE_TIMEOUT_SECONDS literal (match above)"
fi
ok "no blanket BLASTER_LAKE_TIMEOUT_SECONDS default or literal in the driver"

# ---------------------------------------------------------------------------
# 3. Negative: tampered TSV copy fails closed, naming the drifted row.
TREPO=$SCRATCH/tamper/repo
mkdir -p "$TREPO/scripts" "$TREPO/test/blaster_prep_cek"
cp "$DRIVER" "$TREPO/scripts/test_blaster_direct_matrix.sh"
TREPO_DRIVER="$TREPO/scripts/test_blaster_direct_matrix.sh"

# (a) cap tamper: ctf-07 3600 -> 1800
new_phase "$SCRATCH/tamper/cap"
awk -F'\t' 'BEGIN{OFS="\t"} $1=="ctf-07-multisig-treasury-v2" {$3=1800} {print}' \
  "$COMMITTED_TSV" > "$TREPO/test/blaster_prep_cek/ctf-matrix.tsv"
TOUT=$SCRATCH/tamper/cap/out
set +e
invoke "$TREPO_DRIVER" "$TOUT" >"$TOUT.stdout" 2>"$TOUT.stderr"
rc=$?
set -e
[ "$rc" -eq 2 ] || fail "cap-tampered TSV: expected exit 2, got $rc; stderr: $(cat "$TOUT.stderr")"
grep -q "ctf-07-multisig-treasury-v2" "$TOUT.stderr" ||
  fail "cap-tampered TSV: failure does not name the drifted row; stderr: $(cat "$TOUT.stderr")"
if [ -s "$PHASE_RECORD" ]; then
  fail "cap-tampered TSV: driver invoked make despite drift"
fi
ok "cap-tampered TSV (ctf-07 3600->1800) fails closed naming ctf-07-multisig-treasury-v2, before any make"

# (b) unknown-row tamper: append a ghost row
new_phase "$SCRATCH/tamper/unknown"
cp "$COMMITTED_TSV" "$TREPO/test/blaster_prep_cek/ctf-matrix.tsv"
printf 'bank-99-ghost\tplain\t3600\n' >> "$TREPO/test/blaster_prep_cek/ctf-matrix.tsv"
TOUT=$SCRATCH/tamper/unknown/out
set +e
invoke "$TREPO_DRIVER" "$TOUT" >"$TOUT.stdout" 2>"$TOUT.stderr"
rc=$?
set -e
[ "$rc" -eq 2 ] || fail "unknown-row TSV: expected exit 2, got $rc; stderr: $(cat "$TOUT.stderr")"
grep -q "bank-99-ghost" "$TOUT.stderr" ||
  fail "unknown-row TSV: failure does not name the ghost row; stderr: $(cat "$TOUT.stderr")"
ok "unknown-row TSV (bank-99-ghost) fails closed naming the unknown row"

# (c) missing-row tamper: drop ctf-01
new_phase "$SCRATCH/tamper/missing"
awk -F'\t' '$1 != "ctf-01-sell-nft"' \
  "$COMMITTED_TSV" > "$TREPO/test/blaster_prep_cek/ctf-matrix.tsv"
TOUT=$SCRATCH/tamper/missing/out
set +e
invoke "$TREPO_DRIVER" "$TOUT" >"$TOUT.stdout" 2>"$TOUT.stderr"
rc=$?
set -e
[ "$rc" -eq 2 ] || fail "missing-row TSV: expected exit 2, got $rc; stderr: $(cat "$TOUT.stderr")"
grep -q "ctf-01-sell-nft" "$TOUT.stderr" ||
  fail "missing-row TSV: failure does not name the missing row; stderr: $(cat "$TOUT.stderr")"
ok "missing-row TSV (ctf-01 removed) fails closed naming the missing row"

# ---------------------------------------------------------------------------
# 4. Negative: the requested row set is validated exactly.
new_phase "$SCRATCH/request"

ROUT=$SCRATCH/request/dup
set +e
invoke "$DRIVER" "$ROUT" \
  BLASTER_DIRECT_CASES=ctf-04-tipjar,ctf-04-tipjar >"$ROUT.stdout" 2>"$ROUT.stderr"
rc=$?
set -e
[ "$rc" -eq 2 ] || fail "duplicate request: expected exit 2, got $rc; stderr: $(cat "$ROUT.stderr")"
grep -q "duplicate" "$ROUT.stderr" ||
  fail "duplicate request: stderr does not say 'duplicate'; stderr: $(cat "$ROUT.stderr")"

ROUT=$SCRATCH/request/nondirect
set +e
invoke "$DRIVER" "$ROUT" \
  BLASTER_DIRECT_CASES=bank-07-no-mint-no-problem >"$ROUT.stdout" 2>"$ROUT.stderr"
rc=$?
set -e
# bank-07 exists in the TSV but is not one of the 17 direct labels.
[ "$rc" -eq 2 ] || fail "non-direct request: expected exit 2, got $rc; stderr: $(cat "$ROUT.stderr")"
grep -q "unknown fixture id" "$ROUT.stderr" ||
  fail "non-direct request: stderr does not say 'unknown fixture id'; stderr: $(cat "$ROUT.stderr")"

ROUT=$SCRATCH/request/bogus
set +e
invoke "$DRIVER" "$ROUT" \
  BLASTER_DIRECT_CASES=no-such-fixture >"$ROUT.stdout" 2>"$ROUT.stderr"
rc=$?
set -e
[ "$rc" -eq 2 ] || fail "bogus request: expected exit 2, got $rc; stderr: $(cat "$ROUT.stderr")"

if [ -s "$PHASE_RECORD" ]; then
  fail "invalid requests ran make before failing closed"
fi
ok "duplicate / non-direct / bogus requests fail closed without invoking make"

# ---------------------------------------------------------------------------
# 5. Immutability: two consecutive invocations of one row (same scratch)
#    produce distinct logs and neither truncates the other; a failed retry
#    never overwrites the previous attempt's artifacts.
new_phase "$SCRATCH/immutable"
IMM=$SCRATCH/immutable/out

set +e
invoke "$DRIVER" "$IMM" BLASTER_DIRECT_CASES=ctf-01-sell-nft \
  FAKE_MAKE_FAIL_TARGETS=test-blaster-ctf-01-nix \
  >"$SCRATCH/immutable/run1.stdout" 2>"$SCRATCH/immutable/run1.stderr"
rc1=$?
set -e
[ "$rc1" -ne 0 ] || fail "first (failing) attempt unexpectedly exited 0"

set +e
invoke "$DRIVER" "$IMM" BLASTER_DIRECT_CASES=ctf-01-sell-nft \
  >"$SCRATCH/immutable/run2.stdout" 2>"$SCRATCH/immutable/run2.stderr"
rc2=$?
set -e
[ "$rc2" -eq 0 ] || fail "second attempt should pass; exited $rc2; stderr: $(cat "$SCRATCH/immutable/run2.stderr")"

nlogs=$(ls "$IMM/logs" 2>/dev/null | grep -c '^ctf-01-sell-nft\.' || true)
[ "$nlogs" -eq 2 ] || fail "expected 2 per-attempt logs after two invocations, found $nlogs: $(ls "$IMM/logs" 2>/dev/null)"
if [ -e "$IMM/logs/ctf-01-sell-nft.log" ]; then
  fail "fixed log path logs/ctf-01-sell-nft.log was reused"
fi
errlogs=$(grep -l "error: Lean exited" "$IMM"/logs/ctf-01-sell-nft.*.log || true)
oklogs=$(grep -l "strict Cardano CTF Blaster Lake targets complete" "$IMM"/logs/ctf-01-sell-nft.*.log || true)
[ "$(printf '%s' "$errlogs" | grep -c .)" -eq 1 ] ||
  fail "expected exactly one log retaining the first attempt's failure, got: $errlogs"
[ "$(printf '%s' "$oklogs" | grep -c .)" -eq 1 ] ||
  fail "expected exactly one log with the second attempt's success, got: $oklogs"
if [ "$errlogs" = "$oklogs" ]; then
  fail "both attempts landed in the same log: $errlogs"
fi
ok "two invocations wrote two distinct logs; the failed first attempt's log is intact"

a1=$(grep -o 'attempt=[^ ]*' "$SCRATCH/immutable/run1.stdout" | head -1 || true)
a2=$(grep -o 'attempt=[^ ]*' "$SCRATCH/immutable/run2.stdout" | head -1 || true)
[ -n "$a1" ] && [ -n "$a2" ] || fail "driver did not report attempt stamps (a1='$a1' a2='$a2')"
[ "$a1" != "$a2" ] || fail "attempt stamp reused across invocations: $a1"

wds=$(record_field_for test-blaster-ctf-01-nix 3)
[ "$(printf '%s' "$wds" | grep -c .)" -eq 2 ] || fail "expected 2 recorded workdirs, got: $wds"
wd_a=$(printf '%s' "$wds" | head -1)
wd_b=$(printf '%s' "$wds" | tail -1)
[ "$wd_a" != "$wd_b" ] || fail "per-attempt workdir reused across invocations: $wd_a"
for wd in "$wd_a" "$wd_b"; do
  case "$wd" in
    "$IMM"/work/*) ;;
    *) fail "attempt workdir is not under the run scratch work root: $wd" ;;
  esac
  [ -d "$wd" ] || fail "previous attempt workdir was removed: $wd"
done
ok "attempt stamps and per-attempt workdirs are unique and both survive"

nreceipts=$(grep -c "write_blaster_evidence_receipt.py" "$PHASE_PY" || true)
[ "$nreceipts" -eq 2 ] || fail "expected 2 receipt-writer invocations, got $nreceipts"
reclogs=$(grep -o -- '--log [^ ]*' "$PHASE_PY" | awk '{print $2}' | LC_ALL=C sort -u)
[ "$(printf '%s' "$reclogs" | grep -c .)" -eq 2 ] ||
  fail "receipt attempts did not reference two distinct log paths: $reclogs"
ok "each attempt produced its own receipt referencing its own log path"

printf '✓ direct matrix caps: TSV per-row authority, no blanket default, fail-closed drift/request validation, per-attempt immutable artifacts\n'
