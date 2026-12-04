# I-C lane review — gap-closure W2 (cabol own-script identity + credential equality)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `cabol-ic-gap01`, branch `family/ic-gap01`, diff range
`ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` (3 commits:
`9d462508c` implementation, `6317a3297` tests, `3ca1546a4` report).

## Verdict

**ACCEPT** — no blocking findings. The lane is law-compliant,
additive-only, semantically faithful to the WO constraints, honestly
reported. Four minor findings below, none of which block merge.

## What I reviewed and how

Read COMMON-LAWS.md and WO-I-C.md in full before opening the report;
read the complete diff (7 files, 1,586 insertions, 0 deletions); read
IC-REPORT.md only after skimming the diff. All checks below were
executed by me in the worktree on 2026-10-04 unless explicitly marked
"not run".

## Dimension A — law compliance (PASS)

- **ACL**: diff touches exactly `src/cps/transform.ml`,
  `src/cps/transform_v3_helpers.ml`/`.mli`, `test/test_call_cps.ml`,
  `test/test_call_statement.ml`, `test/test_features.ml`,
  `lanes/IC-REPORT.md` — all inside the WO-I-C ACL ∪ report path.
  No corpus/ledger/locked paths in the diff.
- **WO amendments**: `git show integration/corpus-idiomatic-translation-20260917:...WO-I-C.md`
  diffed against the worktree copy → **identical** (no mid-lane
  amendments exist, so no ACL-amendments entry is required).
- **Fixture pins** (ran `shasum -a 256` myself): all five digests
  match both the report and the controller's
  `fixture-pins-stage0.txt` byte-for-byte —
  `e04afa5e…e379e3c` cabol, `3a8ae2ce…36196` pascard,
  `964b9604…f649d9` abas, `ad279f33…0b6153` karda,
  `a806be07…3e22ff5` clog.
- **Route rejections** (ran all five myself, capturing true exit
  codes): cabol/pascard/adabasic `parse`, karda/cardalog `check` —
  all **exit 1**. The cabol diagnostic is
  `[CABOL-SYNTAX-ERROR] …family_vesting_claim.cabol:10:36` +
  `Error: Unknown keyword '0'`, matching the recorded baseline and
  the report.
- **Commits**: `git log --format=%B` over the range — plain messages,
  no attribution trailers. **No push**: no remote contains HEAD, no
  upstream configured.

## Dimension B — additive-only (PASS)

- **No parser change at all** — the CALL grammar is target-generic;
  the lane adds five dispatch rows (`src/cps/transform.ml:4014-4019`)
  and builders. Programs not using the five new names allocate no new
  CPS variables (fresh-var allocation is call-site-local), so prior
  lowering is bit-identical. Diff has **0 deleted lines**; test files
  are extension-only (`git diff -- test/ | grep -c '^-[^-]'` = 0).
- **Corpus spot-check** (ran myself, read-only): `cabol parse` on five
  pre-existing cabol units — CU-001 (74:36), CU-006 (122:36), CU-013
  (165:36), CU-020 (186:36), CU-048 (136:36) — all **exit 1** with
  positions matching each unit's `VERIFICATION.md` recorded baseline
  exactly. Route behavior unchanged.
- **Canonical surface**: `examples/family/contracts/FC00…FC07
  /cabol/ref.cabol` all parse **exit 0** ×8 (ran myself).

## Dimension C — implementation correctness (PASS)

- **Semantics table verified against code**, form by form:
  - `own-script-credential` (`transform.ml:3133` →
    `transform_v3_helpers.ml:5713`): Spending runs an unbounded fix
    walker over `txInfo.inputs` matching field-0 TxOutRef against the
    preamble-bound `CURRENT-SPENDING-UTXO` (`PEqualsData`), then
    destructures the resolved output (TxInInfo field 1) →
    `TxOut.address` (field 0, `plutus_v3.ml:143-149`) → payment
    credential (Address field 0) — the exact idiom of the
    pre-existing `bounded_count_outputs_at_script_lookup`
    (`transform_v3_helpers.ml:2853-2920`). Minting rebuilds
    `Constr 1 [B CURRENT-POLICY-ID]` via the pre-existing
    `construct_script_credential` (`:140`); Rewarding rebinds
    `CURRENT-STAKE-CRED`. I confirmed in `generate_v3_preamble`
    (`transform.ml:5244-5320`) that all three preamble names are
    bound **unconditionally** per purpose — no dangling reference.
  - `own-script-hash` (`transform.ml:3150`): tag gate (must be
    ScriptCredential, tag 1) → `HeadList` payload → `UnBData` raw
    bytestring, so it compares against `PIC X(n)` fields with plain
    bytestring equality, exactly as the report's table claims.
  - `script-credential-equals` (`transform.ml:3168`): `PEq` on tags +
    `UnBData` ×2 + exactly one `PEqualsByteString` — the literal
    WO-constraint-3 semantics ("equality is bytewise on the
    credential payload", tag-sensitive so pubkey ≠ script even at
    equal bytes).
  - `count-tx-outputs-at-own-script` / `value-paid-to-own-script`
    (`transform.ml:3188`, `:3208`): own hash feeds the **pre-existing**
    `count_outputs_at_script_lookup` (`:2921`) /
    `sum_output_value_at_script_lookup` (`:4049`) — party-keyed forms
    of existing probes per WO constraint 2.
- **Fail-closed everywhere it claims**: `TError` when the spending
  input is absent from `txInfo.inputs`; `TError` when the own
  credential is not a ScriptCredential; `UnConstrData`/`HeadList`/
  `UnBData` machine faults on malformed shapes (same contract as the
  read-datum-field family). No silent fallbacks, no swallowed errors.
- **Purpose gate**: `ic_require_own_identity_purpose`
  (`transform.ml:3118`) compile-time rejects CERTIFYING/VOTING/
  PROPOSING with a located diagnostic. Verified at CLI level myself:
  compiling a CERTIFYING variant of the full surface exits 1 with
  `/tmp/ic-review-cert.cabol:30:8: own-script-credential requires a
  purpose whose ScriptInfo carries … CERTIFYING ScriptInfo carries no
  own credential`. The unreachable-purpose `TError`s in the helpers
  are correct defense-in-depth.
- **No weakened tests**: zero removed lines in test files.
- **CLI smoke compile** (ran myself): full five-form SPENDING surface
  → `cabol compile` exit 0, UPLC written (112,820 bytes — the
  re-derivation cost the report admits, finding 2 below).

## Dimension D — test quality (PASS)

New tests: 11 in `test_call_cps.ml` (7 CPS semantic-shape tests
including the RETURNING-binding **delta-vs-control** assertion that
each CALL adds exactly one binding; 3 full-backend compile gates via
`Backend.Compile.compile_from_cps`; 1 located-diagnostics test pinning
exact line:col for five arity shapes and four purpose rejects), 1 in
`test_call_statement.ml` (spellings/arities/RETURNING), 2 in
`test_features.ml` (whole surface through codegen with IF/REJECT
wiring; purpose reject Located at 16:8). These are semantic
assertions, not structural smoke; the compile gates exist precisely
because transform-shape tests miss backend ill-formedness (V-C round-1
lesson, `test_call_cps.ml:8679` region).

Tests I ran (serialized, `DUNE_CACHE=enabled`; `dune test` with file
paths does not select these executables — "does not match any known
test" — so I ran the three touched executables directly, the same
scope the report used):

- `dune build -j 1` → exit 0
- `dune exec -j 1 test/test_call_cps.exe` → `Ran: 153 tests in: 0.30
  seconds. OK`, exit 0
- `dune exec -j 1 test/test_call_statement.exe` → `Ran: 5 tests … OK`,
  exit 0
- `dune exec -j 1 test/test_features.exe` → `Ran: 20 tests … OK`,
  exit 0
- `make test-golden-uplc` → exit 2, `FAIL always_accept - UPLC
  differs from golden`, hunk `@@ -11,24 +11,25 @@`, **zero `ic_`
  names in the drift**; golden last regenerated at `4da9135cc`, 44
  compiler commits ago → drift plainly inherited, matching the
  report's §6.2. (I did not re-run the golden test at the base
  checkout; pre-existence is concluded from hunk content, absence of
  any I-C variables, and golden staleness.)
- Full-repo `dune test -j 1`: **not run** (controller's serialized
  merge gate). The report's five claimed failure signatures
  (`constant provenance:6/7`, `CPS producer seams:0/1/10-13`,
  `flagship-envelope:5`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`) are all present in the controller's
  `base-test-failures.txt` (13 signatures) — no new signature is
  claimed. `make compile-examples`: not re-run by me; the report's
  base-vs-HEAD comparison (252✗→160✗, zero HEAD-only) stands on the
  author's record.

## Report honesty (PASS)

Every substantive claim I checked reproduced: fixture digests, route
exits, diagnostic positions, test counts ("Ran: 153/5/20"), golden
drift hunk, purpose-reject behavior, compile gate design. The seven
§6 findings are genuine, accurately scoped admissions (base failures,
stale golden, no goldens in-ACL, re-derivation cost, V3-target
assumption, tag-sensitive equality). No hidden limitation found in
the diff that the report omits.

## Findings

1. **(minor)** Test-count prose error: the commit message and report
   §3 say "12 new I-C tests" in `test_call_cps.ml`; the actual suite
   delta is **11** (base 143 `>::` registrations → HEAD 154; the
   "Ran: 153 tests" figure itself is accurate and reproduced). No
   substantive impact — every named test exists and passes.
2. **(minor)** Identity re-derivation cost: each SPENDING own-identity
   CALL re-scans `txInfo.inputs`; my five-form smoke compiles to a
   112,820-byte UPLC. Report §6.5 admits this and names the
   `script_credential_caches`-style cache as a follow-up. Correct,
   deliberate, documented — controller may want the cache later.
3. **(minor)** WO constraint 3's parenthetical suggested reusing
   `cached_script_credential`; the lane instead derives identity from
   the preamble pieces + `construct_script_credential` directly. The
   binding normative semantics (own credential from the context,
   fail-closed, bytewise payload equality) are met; the mechanism
   deviation is benign and consistent with the existing probe family.
4. **(minor, controller follow-up)** No golden `.uplc` for the new
   forms — `test/golden/` is outside the lane ACL; report §6.4 admits
   it and the WO's definition of done does not demand goldens. The
   controller can regenerate after merge if it wants them (and should
   refresh the stale `always_accept.uplc` while at it).

No blocking findings.

## Checks run (summary)

| Check | Command | Result |
|---|---|---|
| WO amendment parity | `git show integration/…:WO-I-C.md` vs worktree copy | identical |
| Fixture pins | `shasum -a 256 …family_vesting_claim.{cabol,pascard,abas,karda,clog}` | match report + fixture-pins-stage0.txt |
| Route rejections | 5 × `dune exec <fe> -- parse/check …` | all exit 1; cabol `:10:36 Unknown keyword '0'` |
| Commit trailers / push | `git log --format=%B`; `git branch -r --contains HEAD` | none / not pushed |
| Build | `DUNE_CACHE=enabled … dune build -j 1` | exit 0 |
| Lane tests | `dune exec -j 1 test/{test_call_cps,test_call_statement,test_features}.exe` | 153/5/20, all OK |
| Corpus baseline | `cabol parse` CU-001/006/013/020/048 | exit 1 ×5, positions match VERIFICATION.md |
| Canonical surface | `cabol parse` FC00–FC07 ref.cabol | exit 0 ×8 |
| Purpose reject (CLI) | `cabol compile` CERTIFYING variant | exit 1, located `:30:8` |
| Smoke compile (CLI) | `cabol compile` full SPENDING surface | exit 0, `.uplc` written |
| Golden drift | `make test-golden-uplc` | fails, hunk `@@ -11,24 +11,25 @@`, no I-C names |
| Full suite / compile-examples | — | not run (controller merge gate) |
