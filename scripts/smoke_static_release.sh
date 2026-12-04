#!/usr/bin/env bash
# Functional verification suite for the five standalone static/portable release
# binaries (cabol, pascard, karda, cardalog, adabasic).
# Usage: scripts/smoke_static_release.sh <bin-dir>
# Run from the repository root (uses -I copybooks, test/contracts, and examples).
# Designed to run in a clean-room environment with no Nix store or pluc present.
set -euo pipefail

BIN_DIR="${1:?usage: smoke_static_release.sh <bin-dir>}"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cabol-static-smoke.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

compiled=0

assert_nonempty() {
  local path="$1"
  if [ ! -s "$path" ]; then
    echo "error: expected non-empty output file $path" >&2
    exit 1
  fi
}

echo "--- 1. --help for all five binaries ---"
for b in cabol pascard karda cardalog adabasic; do
  "$BIN_DIR/$b" --help >/dev/null
  echo "ok: $b --help"
done

echo "--- 2. CABOL UPLC compilation + source-map + O3 ---"
for src in \
  test/contracts/always_accept.cabol \
  test/contracts/amm_demo.cabol \
  test/contracts/arithmetic_check.cabol; do
  base="$(basename "$src" .cabol)"
  out="$TMP_DIR/cabol_${base}.uplc"
  "$BIN_DIR/cabol" compile -I copybooks -o "$out" "$src"
  assert_nonempty "$out"
  assert_nonempty "${out}.map"
  compiled=$((compiled + 1))
  echo "ok: cabol compile $src"
done

"$BIN_DIR/cabol" compile -I copybooks --opt-level 3 \
  -o "$TMP_DIR/cabol_amm_o3.uplc" test/contracts/amm_demo.cabol
assert_nonempty "$TMP_DIR/cabol_amm_o3.uplc"
compiled=$((compiled + 1))
echo "ok: cabol compile --opt-level 3 test/contracts/amm_demo.cabol"

echo "--- 3. CABOL Midnight offline pipeline (cabol check) ---"
for src in \
  examples/midnight/privacy_bulletin_board.cabol \
  examples/midnight/r7_inspect_tally.cabol; do
  "$BIN_DIR/cabol" check -I copybooks "$src" >/dev/null
  compiled=$((compiled + 1))
  echo "ok: cabol check $src"
done

echo "--- 4. PasCard multi-purpose & canonical contracts ---"
for src in \
  examples/pascard/always_accept.pascard \
  examples/pascard/canonical_claim_v2.pascard \
  examples/pascard/canonical_recovery_vault.pascard \
  examples/pascard/canonical_threshold_v2.pascard \
  examples/pascard/purpose_minting.pascard \
  examples/pascard/purpose_certifying.pascard \
  examples/pascard/purpose_rewarding.pascard \
  examples/pascard/purpose_voting.pascard \
  examples/pascard/purpose_proposing.pascard; do
  base="$(basename "$src" .pascard)"
  out="$TMP_DIR/pascard_${base}.uplc"
  "$BIN_DIR/pascard" compile "$src" -o "$out"
  assert_nonempty "$out"
  compiled=$((compiled + 1))
  echo "ok: pascard compile $src"
done

echo "--- 5. Karda multi-purpose & shared contracts ---"
for src in \
  examples/karda/always_accept.karda \
  examples/karda/shared_signer.karda \
  examples/karda/shared_signer_count.karda \
  examples/karda/shared_paid_to.karda \
  examples/karda/shared_valid_from.karda \
  examples/karda/purpose_mint.karda \
  examples/karda/purpose_certify.karda \
  examples/karda/purpose_reward.karda \
  examples/karda/purpose_vote.karda \
  examples/karda/purpose_propose.karda; do
  base="$(basename "$src" .karda)"
  out="$TMP_DIR/karda_${base}.uplc"
  "$BIN_DIR/karda" compile "$src" -o "$out"
  assert_nonempty "$out"
  compiled=$((compiled + 1))
  echo "ok: karda compile $src"
done

echo "--- 6. CardaLog multi-purpose & shared contracts ---"
for src in \
  examples/cardalog/line_always_accept.clog \
  examples/cardalog/bounded_auth.clog \
  examples/cardalog/minting_one_shot.clog \
  examples/cardalog/certifying_kind.clog \
  examples/cardalog/rewarding_credential.clog \
  examples/cardalog/proposing_deposit.clog \
  examples/cardalog/shared_signer.clog \
  examples/cardalog/shared_signer_count.clog \
  examples/cardalog/shared_paid_to.clog; do
  base="$(basename "$src" .clog)"
  out="$TMP_DIR/cardalog_${base}.uplc"
  "$BIN_DIR/cardalog" compile "$src" -o "$out"
  assert_nonempty "$out"
  compiled=$((compiled + 1))
  echo "ok: cardalog compile $src"
done

echo "--- 7. AdaBasic multi-purpose & shared contracts ---"
for src in \
  examples/adabasic/always_accept.abas \
  examples/adabasic/spending_signer.abas \
  examples/adabasic/mint_once.abas \
  examples/adabasic/certifying_credential.abas \
  examples/adabasic/rewarding_credential.abas \
  examples/adabasic/voting_credential.abas \
  examples/adabasic/proposing_deposit.abas \
  examples/adabasic/shared_signer.abas \
  examples/adabasic/shared_valid_from.abas; do
  base="$(basename "$src" .abas)"
  out="$TMP_DIR/adabasic_${base}.uplc"
  "$BIN_DIR/adabasic" compile "$src" -o "$out"
  assert_nonempty "$out"
  compiled=$((compiled + 1))
  echo "ok: adabasic compile $src"
done

echo "--- 8. Negative fail-closed diagnostic check ---"
printf 'THIS IS NOT VALID CABOL.\n' > "$TMP_DIR/invalid.cabol"
if "$BIN_DIR/cabol" compile -I copybooks -o "$TMP_DIR/invalid.uplc" "$TMP_DIR/invalid.cabol" >/dev/null 2>&1; then
  echo "error: invalid CABOL source unexpectedly succeeded" >&2
  exit 1
fi
echo "ok: invalid source rejected fail-closed"

echo "--- 9. CABOL_DEBUG_* is ignored in release mode ---"
CABOL_DEBUG_SMOKE=1 "$BIN_DIR/cabol" compile -I copybooks \
  -o "$TMP_DIR/debug_on.uplc" test/contracts/always_accept.cabol
"$BIN_DIR/cabol" compile -I copybooks \
  -o "$TMP_DIR/debug_off.uplc" test/contracts/always_accept.cabol
if ! cmp -s "$TMP_DIR/debug_on.uplc" "$TMP_DIR/debug_off.uplc"; then
  echo "error: CABOL_DEBUG_SMOKE changed release output" >&2
  exit 1
fi
echo "ok: CABOL_DEBUG_* ignored (byte-identical output)"

echo "static release verification passed ($compiled contracts compiled/checked)"
