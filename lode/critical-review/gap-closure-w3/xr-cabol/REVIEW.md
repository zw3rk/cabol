# XR-cabol lane review — gap-closure 2026-10-03 (rewarding boundary)

reviewer: GLM-5.3 (gap-closure w3 lane review, fresh context)
verdict: **ACCEPT** — 4 findings, all minor; none blocking
worktree: `cabol-xr-cabol-gap01`, branch `family/xr-cabol-gap01`
range reviewed: `2dd36f6f839304038caba1552fdd9fb7d913801a..HEAD` (3 commits:
`befcaf40f` forms, `1a3c2b41b` tests, `0c05590a7` report)

The lane's mission (WO-XR-cabol, integration branch): give cabol a sanctioned
REWARDING boundary — read the reward recipient (stake credential) from the
context and enforce a policy over it, plus withdrawals-view probes; fail-closed
on wrong purpose/malformed ScriptInfo; additive-only with the Q-R flips banked.
Every load-bearing claim in the author's report was re-verified independently;
the checks I did not run are listed as such in finding 4.

## What the diff is (read in full)

Pure insertions (git diff --numstat: 0 deletions in all 7 files): five CALL
forms dispatched in `src/cps/transform.ml:4180-4187` — `reward-credential`
(REWARDING-gated at `src/cps/transform.ml:3285-3296` via `xr_require_rewarding`,
a compile-time located reject under the other five purposes), and four
purpose-agnostic withdrawals probes over `txInfo.wdrl` (field 6,
`src/common/plutus_v3.ml:27`): `count-tx-withdrawals`,
`count-tx-withdrawals-at-credential`, `sum-withdrawal-lovelace`,
`withdrawal-lovelace-at-credential` (`src/cps/transform.ml:3316-3378`), lowered
through fold builders in `src/cps/transform_v3_helpers.ml:5847-5967` +
signatures in the `.mli`. No parser change at all — the CALL names ride the
existing generic CALL-literal grammar (so "a program that was rejected stays
rejected unless it uses the new forms" holds by construction; the five names
grep to nothing in src/ at the base commit). Tests extend the three generator
ACL test files additively. Report at
`lode/language-family/gap-closure-2026-10-03/lanes/XRcabol-REPORT.md`.

## Findings

1. **[minor — report accuracy]** Test-count slip: report §3 and the test commit
   message say "13 new XR tests" in `test/test_call_cps.ml`; the suite actually
   registers **14** (`grep '"test_xr' test/test_call_cps.ml | grep '>::'` → 14,
   suite block `test/test_call_cps.ml:11543-11570`; the other two `"test_xr`
   matches are parse filenames). The headline totals are right and reproduce
   (192/17/28, below). Cosmetic; no hidden test.

2. **[minor — process, disclosed by the author]** The XR work order itself was
   never re-issued with a cabol-usable ACL: the integration-branch
   `WO-XR-cabol.md` still names `src/cabol/` + `test/cabol/` (directories that
   do not exist). The lane applied the QR-cabol precedent amendment
   `dwfq-2d399863-1`, disclosed in report §0 with the ruling id. I confirmed
   the ruling controller-side: it is recorded verbatim in
   `work-orders/WO-QR-cabol.md` method-constraint 1 (integration branch:
   "controller amendment dwfq-2d399863-1 (2026-10-04): this WO's original
   `src/cabol/` + `test/cabol/` ACL was an FE-template error…"), it is grounded
   in the generator's own `CABOL_SUBSTRATE_ACL`
   (`work-orders/gen-w2.py:44-52`, which names **exactly** the paths this lane
   touched: `src/cps/` + `src/parser/` and the three test files), and the
   controller's W3 review workflow text itself treats it as operative for W3
   cabol lanes ("the substrate ACL amendment dwfq-2d399863-1 is honored
   (src/parser + minimal cps…)", `workflows/w3-review.dwf.ts:57`). The diff is
   exactly `CABOL_SUBSTRATE_ACL ∪ {the report}` — parser untouched, cps-only,
   no exceedance. Not blocking; the controller should bake the substrate ACL
   into future cabol WOs so lanes stop needing a §0 precedent dance.

3. **[minor — pre-existing test flakiness, correctly disclosed; mechanism now
   pinned]** `reg-c07-lexer-columns` is the one failing signature the report
   admits is not in the controller's `base-test-failures.txt`. My first
   standalone run at the branch point was **green** (17 tests OK) while HEAD
   was red — which initially looks like a lane regression. Sequencing the runs
   proved otherwise: base#1 green → HEAD#1 red → base#2 **red** → HEAD#2
   green — the failure follows run *order*, at the branch point, with no lane
   code. Mechanism: `test/reg_C07_lexer_columns.ml:616-631` writes a **fixed**
   temp path (`/tmp/reg-c07-fix3.cabol`) shared by both FIX3 cases
   (`test_fix3_preprocessed_parse038_at_occurs` /
   `test_fix3_preprocessed_parse004_at_typo`); the preprocessed `parse_file`
   path returns stale-positioned results depending on prior state (failure
   text "PARSE-004: preprocessed column must point at OCTET-ECTOR / expected:
   11 but got: 34" — column 34 is where OCCURS sits in the *other* case's
   source). The lane cannot touch lexer columns (zero parser changes; the diff
   is additive in `src/cps` only). The author's "pre-existing,
   order-dependent" characterization is accurate; my base reproduction
   confirms it. A follow-up test-infra fix (unique temp filename) is out of
   this lane's ACL.

4. **[minor — checks not run by this reviewer]** Per the review instructions I
   did not run the full-repo suite, `make test-golden-uplc`, or
   `make compile-examples` (controller's serialized merge gate). I verified
   their substance instead: (a) `always_accept.cabol` compiles **byte-identical
   at base and HEAD** — sha256
   `ce6243b4f5050d7f33422a5be45d5b57cef266ab99552f798bf74a7ba3af0a8e` on both,
   exactly the hash the report quotes — while the in-tree golden differs
   (`5eb0a2b2…`), i.e. the drift is inherited, not lane-caused; (b) the cited
   signatures (`a4g-fc05-residual:12`, `flagship-envelope:5`,
   `test_blaster_theorem_keywords:2`, …) are all present in the controller's
   `base-test-failures.txt` and `reg-c07-lexer-columns` is absent from it, as
   claimed; (c) the disclosed pre-existing FUNCTION-composition bug: my variant
   of the repro (`MOVE FUNCTION CONSTR-DATA(WS-TAG, FUNCTION LIST-DATA()) TO
   WS-DATA`) compiles byte-identical at base and HEAD
   (`57bb30d963f17cdb16e0d794c4e3a4843dc02467de8227c0add9ee0465a06397` both;
   the report's own repro hash was not re-derived and the runtime `iData` fault
   was not executed — no eval harness run; `src/cps/transform_expr.ml` is
   untouched by the diff, which is the load-bearing part of the pre-existence
   claim).

## Dimension A — law compliance: PASS

- **ACL**: diff touches `src/cps/transform.ml` (+118),
  `src/cps/transform_v3_helpers.ml` (+138) / `.mli` (+26),
  `test/test_call_cps.ml` (+685), `test/test_call_statement.ml` (+67),
  `test/test_features.ml` (+116), and the report (+372, new). That is exactly
  WO-ACL-as-amended (`dwfq-2d399863-1` / generator `CABOL_SUBSTRATE_ACL`,
  which names these exact three test files) ∪ the report path. Report §0
  carries the clearly marked amendment entry citing the ruling id. No ledger,
  corpus, `examples/corpus-idiomatic/`, `test/family/`, register, or
  `flake.nix` path is touched (diffstat confirms; `git status --porcelain`
  empty).
- **Fixture pins** (run myself at HEAD): the five sha256 digests match the
  controller's `fixture-pins-stage0.txt` byte-for-byte —
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c
  family_vesting_claim.cabol`, `3a8ae2ce…` (.pascard), `964b9604…` (.abas),
  `ad279f33…` (.karda), `a806be07…` (.clog).
- **Route behavior** (run myself, base worktree at `2dd36f6f8` built with
  `DUNE_CACHE=enabled dune build -j 1` vs HEAD): all five routes **exit 0 on
  both sides with byte-identical output** (after stripping the direnv banner
  line, `diff` empty ×5). Note: COMMON-LAWS' "exit 1 expected" parenthetical
  describes the pre-QR state; at this post-QR branch point the locked surface
  is accepted (the banked Q-R flips) and the W3 review dimension B itself
  specifies "the locked fixture parses/checks exit 0". The lane's obligation —
  before/after identity — holds exactly.
- **Commits**: three commits, plain messages, no
  `Co-authored-by`/`Generated-by`/attribution trailers (`git log --format='%B'`
  inspected). **No push**: no remotes configured (`git branch -r` empty, no
  upstream for the lane branch). Worktree clean.

## Dimension B — additive-only: PASS

- **Grammar**: no parser change exists in the diff at all; the five CALL names
  are absent from `src/` at base (git grep at `2dd36f6f8` → nothing), so
  nothing previously parsed can change meaning and no positional renumbering
  is possible. Existing spellings' lowering code has zero modified lines
  (0 deletions across the diff).
- **Sweep** (run myself): `python3 scripts/test/family/route_sweep.py --langs
  cabol --out /tmp/xr_sweep.jsonl` → exit 0, **154 rows: HOLD 154, IMPROVE 0,
  REGRESS 0** (against the controller-owned post-QR
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` ledger). Per-row
  comparison of `current_exit` against
  `sweep-qr-final-reverification.jsonl` (154 cabol rows): **0 mismatches**,
  identical artifact sets — the banked Q-R flips all hold.
- **Corpus spot-check** (run myself, ×5): CU-005 / CU-017 / CU-084 `cabol
  parse` exit 0 (banked Q-R flips; their VERIFICATION.md still records the
  pre-QR exit 1 — the QR-final baseline is the operative comparison and
  matches); CU-041 / CU-201 exit 1, matching their VERIFICATION.md records.
- **FC00–FC07** (run myself, ×8): all `examples/family/contracts/FC0*/cabol/
  ref.cabol` parse exit 0.
- **Per-purpose gating, both directions**: `reward-credential` under each of
  the five non-REWARDING purposes is a compile-time located reject — the test
  iterates all five (`test/test_call_cps.ml`, `test_xr_reward_credential_
  wrong_purpose_located`); I reproduced the SPENDING case through the CLI:
  `/tmp/xr_m3.cabol:12:8: reward-credential requires SCRIPT-PURPOSE.
  REWARDING. … SPENDING ScriptInfo carries no reward credential`. Runtime
  wrong-purpose rejects both ways via the pre-existing preamble gates
  (`src/cps/transform.ml:5503-5513`: RewardingScript tag/arity S-02A;
  Spending at 5437-5449), pinned by CEK tests both directions. No blanket
  mode flag exists; the four wdrl probes are deliberately purpose-agnostic
  (they read txInfo, the V-C output-probe convention — disclosed in report
  §2). **FAM-2**: the only identity-bearing form reads the preamble-validated
  ScriptInfo field; no literal fabrication anywhere in the diff.
- **Malformed spot-checks** (run myself, ×3 via `dune exec cabol compile`):
  (i) `reward-credential` with USING under REWARDING → exit 1,
  `/tmp/xr_m1.cabol:13:8: reward-credential takes no USING params and
  requires a RETURNING variable`; (ii) near-miss `reward-credentials` →
  exit 1, `Invalid CALL usage: Unknown function: reward-credentials` (no
  fuzzy acceptance); (iii) the wrong-purpose case above, exit 1 located.
- **GB legacy bitwise byte-exactness**: N/A by construction — no existing
  lowering line is modified anywhere in the diff.

## Dimension C — implementation correctness: PASS

- `reward_credential_lookup` (`transform_v3_helpers.ml:5847-5849`) is
  `TLet (result, TVar "CURRENT-STAKE-CRED", …)` — literally the same binding
  the base I-C code already emits for its Rewarding arm
  (`own_script_credential_lookup`, `transform_v3_helpers.ml:5717`), and
  `CURRENT-STAKE-CRED` is bound by the V3 preamble only after the S-02A
  tag (2) and arity (1) validations (`transform.ml:5503-5513`) — so a
  REWARDING program on any non-rewarding ScriptInfo fails closed before any
  policy runs (CEK-tested both directions + arity-0 fixture). `Utils.
  mark_data_bound` registers the result for downstream CALL operands
  (pinned by `test_xr_reward_credential_rewarding_cps`).
- The withdrawals fold (`transform_v3_helpers.ml:5866-5907`) uses the
  `VBuiltin "fix"`/`"lambda"` Z-combinator nesting that is the pre-existing
  backend idiom (`src/backend/residual_list_rec.ml:100-111` builds the
  identical shape; `TLetCont` is standard `letcont k(vars)=t1 in t2`
  scoping, `src/cps/cps_ast.ml:147-149`). Accumulator semantics
  (acc′ = acc + delta(head), empty → 0) are proven **behaviorally** by the
  value-level assertions 1502 / 1001 (two-entry + absent-key + count; single
  entry + absent-key) through the full pipeline on the in-tree CEK.
- Fail-closed claims in the semantics table check out against the primops:
  `PUnMapData` faults on a non-map wdrl; `PEqualsData` is total and
  tag-sensitive (malformed key compares unequal, never fabricates a match);
  `PUnIData` faults on non-integer lovelace; `count/sum/…-at-credential`
  wrap the operand with `Transform_expr.lift_operand_to_data`. Missing key
  → 0 (map-sum), with the count probe separating absent from zero — the
  report's CBL-32 convention.
- Error paths use the standard `Error.raise_located !Utils.
  current_stmt_loc` convention (same as the base I-C wrong-purpose rejects);
  `ic_purpose_spelling` exists at base (`transform.ml:3152`). Dispatch
  entries are appended (`transform.ml:4180-4187`); no shadowing (names
  absent at base). No silent fallbacks or swallowed errors found in the
  added code.
- **Test files**: extensions only — `git diff --numstat` shows 0 deletions
  in every test file; no assertion weakened.

## Dimension D — test quality: PASS (run myself)

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `dune exec -j 1 test/test_call_cps.exe` → `Ran: 192 tests in: 0.34
  seconds. OK` (exit 0). Value-level evidence: full pipeline parse → CPS →
  backend evaluated on the in-tree CEK against hand-built concrete V3
  ScriptContexts — the four-case policy (claimed-reward accept;
  unclaimed/other-recipient/below-floor reject), wrong-purpose both
  directions + arity-0 fail-closed, S-02A strings pinned at CPS level
  (`vc_contains_terror`), the 1502/1001 numeric law, stake-key composition
  (pubkey accept / script reject), CPS-shape pins (CURRENT-STAKE-CRED reuse,
  Data-bound registration, delta primop counts vs a purpose-matched
  control).
- `dune exec -j 1 test/test_call_statement.exe` → `Ran: 17 tests in: 0.15
  seconds. OK` (exit 0; five spellings parse with exact USING arities).
- `dune exec -j 1 test/test_features.exe` → `Ran: 28 tests in: 0.13
  seconds. OK` (exit 0; whole-surface codegen compile + CERTIFYING located
  reject at 16:8 naming the purpose).
- Goldens for the new forms: none added — admitted in report §6.4 with the
  ACL rationale (`test/golden/` outside the amended ACL; regeneration is a
  controller action given the inherited drift). The WO's DoD asks for
  value-level fixture accept/reject (delivered), not goldens; the CEK
  evidence is stronger than text goldens for the fail-closed paths. The
  I-C lane recorded the same limitation. Acceptable as scoped and disclosed.

## Report honesty

The report is candid and every quantitative claim I checked reproduced
exactly (192/17/28; HOLD 154/IMPROVE 0/REGRESS 0; 0 baseline mismatches;
digests; both sha256 compile-identity claims; the cited base-failure
signatures). It proactively discloses: the pre-existing FUNCTION-composition
bug with repro and hashes, the inherited golden drift, the C07
order-dependence, the exit-0-vs-COMMON-LAWS-text baseline deviation with its
cause, the minting no-op justified against the register (verified: the
controller register `sections/cabal.md` names no missing cabol minting or
rewarding surface — CBL-04's purpose rows are the amendment target, current
max row CBL-32, so the proposed CBL-34 does not collide). The only inaccuracy
found is the 13-vs-14 test count (finding 1). No limitation hidden in the
diff was found.

## Checks run (summary)

| check | command | result |
|---|---|---|
| build | `DUNE_CACHE=enabled direnv exec . dune build -j 1` (HEAD + scratch base worktree) | exit 0 both |
| lane tests | `dune exec -j 1 test/{test_call_cps,test_call_statement,test_features}.exe` | 192 / 17 / 28, all OK |
| fixture digests | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` | match `fixture-pins-stage0.txt` |
| fixture routes | the five COMMON-LAWS route commands, base vs HEAD | exit 0 both sides, outputs byte-identical ×5 |
| sweep | `python3 scripts/test/family/route_sweep.py --langs cabol --out /tmp/xr_sweep.jsonl` | 154 rows HOLD 154 / IMPROVE 0 / REGRESS 0, exit 0 |
| sweep baseline diff | per-row `current_exit` vs `sweep-qr-final-reverification.jsonl` | 0 mismatches, same 154 artifacts |
| corpus spot-check | `dune exec cabol parse` ×5 units | exits match QR-final baseline (and VERIFICATION.md where still rejecting) |
| FC canonical | `dune exec cabol parse` ×8 `ref.cabol` | exit 0 ×8 |
| malformed ×3 | `dune exec cabol compile /tmp/xr_m{1,2,3}.cabol` | exit 1 ×3; (i)/(iii) located `file:line:col` |
| golden-drift substance | compile `always_accept.cabol` at base + HEAD, sha256 | identical `ce6243b4…` (the report's hash); golden differs |
| FUNCTION repro substance | compile repro at base + HEAD, sha256 | identical `57bb30d9…` (my variant) |
| C07 order-dependence | standalone runs sequenced base/HEAD ×2 each | green/red alternates with run order at base too |
| commit law | `git log --format='%B'`, `git branch -r`, upstream | no trailers; no remotes; tree clean |

Not run by this reviewer (controller's merge gate, per review instructions):
the full-repo `dune test -j 1`, `make test-golden-uplc`, `make
compile-examples` as such; the runtime `iData` fault of the disclosed
FUNCTION bug was not executed (compile-identity + untouched
`transform_expr.ml` cover the pre-existence claim).

— committed on `family/xr-cabol-gap01`; this file is the only lane-tree write
by this review (one transient compile artifact under `test/contracts/` was
restored with `git checkout --` immediately; final `git status --porcelain`
empty).
