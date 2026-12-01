#!/bin/sh
# MZK-N G1: midnight CLI failure pre-checks fail with exit 1 + a stable
# bracketed machine token on stderr, and per-diagnostic lines carry
# code + location. Asserts the contract end-to-end through the built CLI.
# Prescription: implementer/midnight-r5/REPORT.md Item 3 G1.
#
# Leg 4 compiles the baseline board through the product path, which needs
# a provisioned product profile plus the pinned ZKIR tool (fail-closed
# ENVIRONMENT otherwise). `make test-midnight-cli-tokens` supplies both
# from the midnight-tools closure via CABOL_MIDNIGHT_DEFAULT_PROFILE and
# CABOL_MIDNIGHT_INSTALLED_TOOLS; standalone runs must export them.

set -euo pipefail

failures=0
fail() { echo "GUARD-FAIL: $*" >&2; failures=$((failures + 1)); }

repo_root=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
cabol="${CABOL_BIN:-$repo_root/_build_midnight/default/src/cabol.exe}"
midnight_src="examples/midnight/privacy_bulletin_board.cabol"
uplc_src="examples/defi-staking-example.cabol"

if [ ! -x "$cabol" ]; then
  echo "GUARD-FAIL: compiler not built: $cabol" >&2
  echo "  build with: dune build --build-dir=_build_midnight -j 1 src/cabol.exe" >&2
  exit 2
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/midnight-cli-tokens.XXXXXX")
trap 'rm -rf "$work"' EXIT INT TERM

cd "$repo_root"

# Leg 1: --stdout on a midnight target must fail exit 1 + MIDNIGHT-OUTPUT-001.
if "$cabol" compile "$midnight_src" --stdout >"$work/l1.out" 2>"$work/l1.err"; then
  fail "leg1 --stdout on midnight target exited 0 (want exit 1)"
else
  ec=$?
  [ "$ec" -eq 1 ] || fail "leg1 exit $ec (want 1)"
  grep -q '\[MIDNIGHT-OUTPUT-001\]' "$work/l1.err" \
    || fail "leg1 missing [MIDNIGHT-OUTPUT-001] token on stderr"
fi

# Leg 2: unreadable serializer pin file must fail exit 1 +
# MIDNIGHT-SERIALIZER-PIN-001.
if "$cabol" compile "$midnight_src" \
      --midnight-official-serializer-pin "$work/nonexistent-pin.json" \
      >"$work/l2.out" 2>"$work/l2.err"; then
  fail "leg2 unreadable serializer pin exited 0 (want exit 1)"
else
  ec=$?
  [ "$ec" -eq 1 ] || fail "leg2 exit $ec (want 1)"
  grep -q '\[MIDNIGHT-SERIALIZER-PIN-001\]' "$work/l2.err" \
    || fail "leg2 missing [MIDNIGHT-SERIALIZER-PIN-001] token on stderr"
fi

# Leg 3: --midnight-summary-json on a non-midnight target must fail exit 1 +
# MIDNIGHT-SUMMARY-001.
if "$cabol" compile "$uplc_src" --midnight-summary-json \
      >"$work/l3.out" 2>"$work/l3.err"; then
  fail "leg3 --midnight-summary-json on UPLC target exited 0 (want exit 1)"
else
  ec=$?
  [ "$ec" -eq 1 ] || fail "leg3 exit $ec (want 1)"
  grep -q '\[MIDNIGHT-SUMMARY-001\]' "$work/l3.err" \
    || fail "leg3 missing [MIDNIGHT-SUMMARY-001] token on stderr"
fi

# Leg 4: per-diagnostic lines carry [code] tokens (cli_support
# print_midnight_diagnostic contract) on a successful compile into a temp
# output dir.
if "$cabol" compile "$midnight_src" -o "$work/out" >"$work/l4.out" 2>"$work/l4.err"; then
  grep -qE '\[MIDNIGHT-[A-Z0-9-]+\]' "$work/l4.err" \
    || { fail "leg4 no bracketed [MIDNIGHT-*] diagnostic token on stderr"; echo "--- leg4 stderr tail ($work/l4.err) ---" >&2; tail -n 20 "$work/l4.err" >&2; }
else
  fail "leg4 baseline midnight compile failed (exit $?)"
  echo "--- leg4 stderr tail ($work/l4.err) ---" >&2
  tail -n 20 "$work/l4.err" >&2
fi

# Leg 5 (G2): a parse error must fail exit 1 and carry a bracketed
# diagnostic-code token with file:line:col on stderr.
printf 'IDENTIFICATION DIVISION.\nCONTRACT-ID. Broken.\nPROCEDURE DIVISION.\nENTRY "main" USING (PUBLIC X).\n    GOBACK RETURNING NO-SUCH-THING.\n' \
  >"$work/broken.cabol"
if "$cabol" compile "$work/broken.cabol" >"$work/l5.out" 2>"$work/l5.err"; then
  fail "leg5 parse error exited 0 (want exit 1)"
else
  ec=$?
  [ "$ec" -eq 1 ] || fail "leg5 exit $ec (want 1)"
  grep -qE 'error: \[[A-Z0-9-]+\] .+:[0-9]+:[0-9]+' "$work/l5.err" \
    || fail "leg5 missing bracketed diagnostic-code token with location"
fi

# Leg 6 (MZK-Q): an unconfigured legacy summary must fail closed while
# retaining navigation for candidate and missing official artifacts.
# Isolate this negative case from any caller-supplied legacy proof setup.
if (
  unset CABOL_MIDNIGHT_SERIALIZER_PIN CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_PIN
  unset CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL_VERSION_ARG
  unset CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_VERSION_ARG
  unset CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_CONTRACT_PIN
  unset CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_VERSION_ARG
  unset CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_PIN
  unset CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_VERIFIED
  unset CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_NAME CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_VERSION
  unset CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_AUTHORITY
  unset CABOL_MIDNIGHT_DEFAULT_PROFILE CABOL_MIDNIGHT_INSTALLED_TOOLS
  "$cabol" compile "$midnight_src" -o "$work/out6" --midnight-summary-json
) >"$work/l6.out" 2>"$work/l6.err"; then
  fail "leg6 unconfigured legacy summary exited 0 (want exit 1)"
else
  ec=$?
  [ "$ec" -eq 1 ] || fail "leg6 exit $ec (want 1)"
  grep -q '\[MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED\]' "$work/l6.err" \
    || fail "leg6 missing fail-closed diagnostic token"
fi
for token in \
    '"directZkirPlan":"contract.direct-zkir-plan.json"' \
    '"directZkirBoundary":"contract.direct-zkir-boundary.json"' \
    '"directZkirOfficialEmitterMap":"contract.direct-zkir-official-emitter.map.json"' \
    '"officialTextDirectory":"direct-zkir/official-text/"' \
    '"zkirDirectory":"zkir/"' \
    '"keysDirectory":"keys/"' \
    '"officialProofCircuitArtifacts":[' \
    '"directZkirHandoffStatus":{' \
    '"officialTextCandidateFileStatus":[' ; do
  grep -q -F "$token" "$work/l6.out" \
    || fail "leg6 missing navigation token: $token"
done
grep -q '"zkir/post_message.zkir"' "$work/l6.out" \
  || fail "leg6 missing per-circuit zkir navigation"
grep -q '"keys/post_message.prover"' "$work/l6.out" \
  || fail "leg6 missing per-circuit prover-key navigation"

if [ "$failures" -gt 0 ]; then
  echo "GUARD RESULT: FAIL ($failures failures)" >&2
  exit 1
fi
echo "GUARD RESULT: PASS (6 legs: OUTPUT-001, SERIALIZER-PIN-001, SUMMARY-001, diagnostic tokens, parse-error code token, fail-closed summary navigation)"
exit 0
