# WORK ORDER — karda / leftover-compose

**Lane:** karda
**Task:** leftover-compose
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-karda-leftover-compose`
**Branch:** `family/karda-leftover-compose`
**ACL (write only):** `src/karda` `test/karda` `examples/karda`
**Test target (focused; do NOT run full `make test-karda`):**

```
timeout 180 dune build -j 1 \
  test/karda/test_gen11_bounded_horn.exe \
  test/karda/test_fl_w2_compile_located.exe \
  test/karda/test_gen6_hashlock.exe
timeout 180 dune exec -j 1 test/karda/test_gen11_bounded_horn.exe -- -runner sequential
timeout 180 dune exec -j 1 test/karda/test_fl_w2_compile_located.exe -- -runner sequential
timeout 180 dune exec -j 1 test/karda/test_gen6_hashlock.exe -- -runner sequential
```

If you add a dedicated stanza, run that too.

**Base tip:** `4da9135ccf5a19fd9c9d66b28f4d9eecab7069d5`
**Controller root:** `/Users/angerman/Projects/zw3rk/cabol`

## Goal

On public `Surface.compile_auto` / `karda compile FILE`, lower two leftover
enrolled mixes that today raise `KARD-E2216` (“not yet lowered”) and drop a
leg:

1. **sha256' + a datum validity field** (not the already-shipped literal
   `tx.validity.from >= 1000` mix).
2. **N-of-M signer threshold + a literal validity bound**.

Both legs must be load-bearing. Prefer compile through existing Fragment /
Enrolled builders. If a mix still cannot be composed, fail-close with a
**shape** code (keep `KARD-E2216` only for that honest refuse) and **no**
artifact — never drop a stated leg, never an FC06 catalog name.

TDD −/+ on shipped `Surface.compile_auto`. Drive `karda compile FILE` at
least once for the sha256'+datum-validity program.

## Acceptance

### A. sha256' + datum validity field

Source shape (binding names free; no `fc06`/`htlc`/`hashlock`/`buyer`):

```
locked: sha256' redeemer`message = "<64-hex of ASCII secret>"
unlocked: tx`validity`from >= datum`unlock
ok: locked & unlocked
require["lock"] ok
```

- `Family_policy.recognise` keeps `sha256` **and** `validity_datum_field`.
- `compile_auto` publishes nonempty UPLC (no `KARD-E2216`, no FC06 names).
- Matching preimage **and** `validity_lower >= datum.unlock` **accept**.
- Wrong preimage **reject** (even when time is late).
- Matching preimage but too-early validity **reject**.
- Datum Constr 0 index follows first unique `datum.<name>` (unlock is field
  0 when it is the only datum field).

Reuse GEN-6 digest `secret` /
`2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b`.

Literal sha256'+`tx.validity.from >= 1000` in `test_gen11_bounded_horn` /
`test_gen6_hashlock` must stay green.

### B. N-of-M threshold + literal validity

Source shape from `test_fl_w2_compile_located.ml`
`test_located_threshold_with_validity` (2-of-3 + `>= 1000`).

- Compiles (invert the current E2216 pins in that suite and
  `test_auto_legacy_threshold_validity` / decoy-span sibling).
- Two authorized signers **and** `validity_lower >= 1000` **accept**.
- One signer **reject** even when time is late.
- Two signers but `validity_lower < 1000` **reject**.
- No FC06 names. Threshold still `1 <= n <= M`; invalid thresholds stay
  the existing cardinality diagnostics.

Implementation hint: `Enrolled.bounded_authorized_signer_count_at_least`
conjoined with `Fragment.validity_starts_at_or_after`. Do not call
`compile_signer_count_ge` alone (that drops validity).

### C. Keep fail-closed (do not invert)

- Redeemer message/sha256 **plus a genuine N-of-M threshold** (`threshold <> M`)
  may stay `KARD-E2216` (“redeemer leg with a signer threshold is not yet
  lowered”). Do not steal that into a hashlock that ignores the threshold.
- Paid beside a redeemer still refuses.
- Extra unexplained require conjunct still fail-closes.
- Tautology still `KARD-E2213`.
- Always-accept with a neighbour statement still `KARD-E2216`.
- Unrelated E2216 pins stay.

### D. Process

- Tests call shipped `Surface.compile_auto` / `Surface.compile_located` /
  `karda compile FILE`. No reimplementation of lowering in tests.
- No recursion / general NAF / SLD (Karda has none).
- Do not delete named CardaLog matchers or `--flagship` (out of ACL).
- Commit on `family/karda-leftover-compose`. No `Co-authored-by` trailers.
- No push.

## Non-goals

- Full `make test-karda`
- L3/L4 promotion, census rebind, publication
- Medium/Low review findings
- Controller cwd edits

## Handoff

Return: VERDICT PASS|FAIL, TIP sha, TESTS one-line, COMMITS oneline,
RESIDUALS bullets.
