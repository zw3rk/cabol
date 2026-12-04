# LANE REPORT — C1 — cabol CABOL-SYNTAX-ERROR ×13 (RESIDUAL-CLOSURE 2026-10-05, R1)

Worktree `/Users/angerman/Projects/zw3rk/cabol-c1-res01`, branch
`family/c1-res01` (base = R0 baseline HEAD `c28eeb4ee`). Lane worker:
GLM-5.3-Flash. All 13 rows reached the terminal state **accepted** —
0 recorded-gap. No compiler sources were touched (artifact-only lane:
every fix is a re-spelling to an already-implemented, register-attested
form; the ACL's `src/parser`, `src/cps`, test files are unused).

## Summary

The 13 CABOL-SYNTAX-ERROR residuals decompose into five exact blocking
forms, each diagnosed at the grammar/register level in this lane and
fixed by re-spelling (no policy text weakened, no assertion weakened,
no checker change):

| Blocking form (diagnosed) | Rows | Sanctioned spelling applied | Law |
|---|---|---|---|
| Qualified membership left operand — `condition_term` accepts only `IDENTIFIER CONTAINS operand` (`src/parser/parser.mly:2595`), so `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS …` can never parse | CU-041, CU-061, CU-106, CU-144, CU-210 | bare hierarchically-resolved identifier: `IF SIGNATORY CONTAINS <pkh>` — the CU-017-attested idiom (CU-017 parses exit 0 at HEAD on the identical locked tagged LINKAGE; verified in this session) and the FC03 canonical CONTAINS + counted-PERFORM aggregate pattern | CBL-17 (aggregate exception); CU-017 Q-R-accepted precedent |
| Reserved word as INSPECT target — `TX-INPUT` lexes as the reserved `TX_INPUT` token (`src/parser/lexer.mll:300`), `inspect_statement` requires `IDENTIFIER` (`src/parser/parser.mly:2256`) | CU-092, CU-134, CU-165, CU-201, CU-203 | field renamed `TX-INPUTS` and pinned `FIELD-INDEX INPUTS` (CBL-11/GAP-M9; position 0 under the tagged TX-INFO unchanged), census spelled as the FC04 canonical `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` (FC04:50-51 parses exit 0 at HEAD; outRef-projection lowering = GAP-H8, lode/GAPS.md:7523, Resolved) | CBL-11, CBL-25 (INSPECT is tallying-only), GAP-H8 |
| Unterminated sentence — paragraph-final `END-IF` without its period, so the parser dies at the next top-level token | CU-160 (1 site), CU-230 (2 sites) | periods added; zero policy text changed | COBOL sentence law (GRAMMAR §5) |
| Negated comparison without the IS word | CU-225 (2 sites) | `IF WS-SEC-MINOR IS NOT GREATER THAN …` | CBL-13/CBL-33 IS-word forms (exactly as the R0 row note prescribed) |

**R0 note corrections (recorded honestly).** Two R0 row notes
mis-diagnosed their rows; the sharpened notes in
`C1-dispositions.json` replace them:

- CU-160: R0 blamed the `END CONTRACT <id>.` word-form. The actual
  blocking form was the unterminated sentence (diagnostic 305:10
  pointed at `END` — the id at col 21 was never the problem; the same
  46-char id parses at the CONTRACT-ID line). Probe evidence: renaming
  the END id did not change the failure; adding the period fixed it.
- CU-230: R0 blamed an invented `VERIFY-NON-MEMBERSHIP` verb. The token
  is a declared paragraph name (dispatched by `PERFORM
  VERIFY-NON-MEMBERSHIP` at line 295); the blocking form was the same
  unterminated-sentence defect (diagnostic 320:28 = end of the
  paragraph-name token, reached because the previous paragraph's final
  END-IF carried no period).

## Per-row verdicts (13/13 accepted)

| unit | disposition | change (see `C1-dispositions.json` for the full terminal notes) |
|---|---|---|
| CU-041-cardano-foundation-template-vesting-aike | accepted | owner-clawback membership test re-spelled bare; IF/ELSE structure, beneficiary `VALIDATE SIGNATURE`/`VALIDATE TIME-RANGE` legs untouched |
| CU-061-aiken-upgradable-multisig | accepted | `COUNT-PRESENT-SIGNATURES` membership test re-spelled bare; FC03 counted-PERFORM threshold pattern intact |
| CU-092-mesh-gift-card | accepted | LINKAGE `03 TX-INPUT` → `03 TX-INPUTS FIELD-INDEX INPUTS` + INSPECT target re-spelled |
| CU-106-opshin-example-micropayments | accepted | teardown OR-of-two-parties guard re-spelled bare (CU-017 shape); payout legs untouched |
| CU-134-plutus-scaffold | accepted | as CU-092 |
| CU-144-plutus-apps-use-case-multisig | accepted | as CU-061 |
| CU-160-wsc-programmable-token-proof-of-concept | accepted | one terminating period added |
| CU-165-plinth-plutarch-comparison-sundaeswap-nf | accepted | as CU-092 |
| CU-201-nft-mint | accepted | as CU-092 |
| CU-203-nft-multisig | accepted | as CU-092 |
| CU-210-helios-escrow | accepted | both cancel-window membership tests re-spelled bare (inverted polarity — signed ⇒ REJECT — expressible only as a condition; all three branches reject under every signing combination before and after, so the fail-closed posture and per-leg messages are unchanged) |
| CU-225-hydrozoa | accepted | IS word added at both negated comparisons |
| CU-230-scalus-bilinear-accumulators | accepted | two terminating periods added |

## Why bare-CONTAINS and not a pure VALIDATE-SIGNATURE rewrite (the reviewer crux)

The R0 per-row notes prescribe `VALIDATE SIGNATURE OF <pkh> [OF <rec>]
USING TX-INFO OF SCRIPT-CONTEXT` for the CONTAINS rows. That spelling is
applied where it fits (CU-041's beneficiary branch already spells it and
is untouched; it is the LOCK:48-49 canonical). It cannot express the
other policies:

- VALIDATE SIGNATURE is a fail-closed **guard statement** (reject when
  absent) — a conjunction. CU-041's policy is a **disjunction** (owner
  alone accepts; else beneficiary+time). CU-106's is OR-of-two-parties.
  CU-210's is inverted polarity (signed ⇒ REJECT). No VALIDATE form
  negates, disjoins across statements, or accepts-early; the grammar's
  threshold form `VALIDATE SIGNATURES OF <csv> AT LEAST n`
  (`parser.mly:2281`) takes a static identifier CSV and cannot enumerate
  the datum-carried OCCURS tables of CU-061/CU-144, and would still
  force one time-fence onto paths that differ (CU-041) — a forbidden
  strengthening (CBL-26).
- The register itself blesses the membership condition for exactly these
  aggregates: CBL-17 — "Aggregates like N-of-M thresholds are the
  exception: FC03's `CONTAINS` + counted `PERFORM` is the canonical
  pattern."
- The bare-identifier spelling is corpus-attested on the locked surface:
  CU-017-cardano-foundation-template-escrow-aiken (a Q-R-accepted row,
  outside this lane's rows) declares the same locked tagged LINKAGE
  (`03 SIGNATORY … OCCURS DYNAMIC` under TX-INFO, lines 80-94) and
  spells `IF SIGNATORY CONTAINS AC-INITIATOR OR SIGNATORY CONTAINS
  AC-RECIPIENT` (line 159). This session: `dune exec cabol -- parse
  …/CU-017-….cabol` → exit 0. FC03-multisig-threshold (the register's
  own canonical) spells the same pattern.

So the flip is a re-expression to an attested, implemented form — not a
checker loosening. No parser or checker code changed (`git diff
c28eeb4ee..HEAD --stat` touches only the 13 artifacts, their 13
VERIFICATION.md provenance notes, and this lane's two report files).

## Semantics of the re-spellings

No new surface form shipped, so no value-level test debt arises (the
WO's value-level-test law binds "any new surface"). Semantics table:

| Re-spelling | Semantics before/after |
|---|---|
| `SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS X` → `SIGNATORY CONTAINS X` | identical predicate — `SIGNATORY` resolves hierarchically to the same OCCURS DYNAMIC txInfo signatories list (CU-017 precedent); the qualified spelling never parsed, so there is no prior behavior to preserve |
| `TX-INPUT` field → `TX-INPUTS FIELD-INDEX INPUTS` | identical slot — position 0 under tagged TX-INFO; `FIELD-INDEX INPUTS` names the same V3 field (CBL-11/GAP-M9: "point the named V3 field explicitly") |
| `INSPECT TX-INPUTS TALLYING n FOR MINT-AUTH-UTXO` | one-shot consumption census: count inputs whose field-0 outRef equals the SELECT-bound TxOutRef — the GAP-H8-resolved lowering (`transform_validate.ml:1355`: `project_input_ref = List.mem id ctx.select_utxo_names`, projects TxInInfo field 0, `PEqualsData`), list extraction via `with_iter_list`'s FIELD-INDEX path (`transform_v3_helpers.ml:492`) |
| periods / IS word | punctuation only |

## Test evidence (commands run this session)

1. **Baseline routes (before)** — all 13 artifacts exit 1 at the base
   commit, matching the WO's close-HEAD diagnostics, e.g.
   `CU-092…:212:27`, `CU-160…:305:10`, `CU-230…:320:28`,
   `CU-225…:469:46`.
2. **Route (after)** — `dune exec cabol -- parse <artifact>` for each of
   the 13 rewritten artifacts: **13/13 exit 0** (run twice for
   CU-134/160/165 — see sweep caveat below). CU-017 and FC04 reference
   artifacts: exit 0. LOCK: exit 0 before and after.
3. **Build** — `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
   exit 0.
4. **Full test suite** — `DUNE_CACHE=enabled direnv exec . dune test -j
   1` → exit 1 with 17 unique failing signatures; set-diff against
   `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`
   (51 rows): `comm -23 my-failures base-sorted` → **empty** (no NEW
   failing signature; the gate's requirement). All 17 are pre-existing
   base failures (a4g-fc05-residual, adabasic-installed-api ×3, constant
   provenance ×2, CPS producer seams ×6, flagship-envelope,
   lsp_compile_helper, pascard-pc03-installed-api,
   test_blaster_theorem_keywords, threshold-v2) — none touches the
   cabol parse surface this lane re-spelled.
5. **Route sweep** — `python3 scripts/test/family/route_sweep.py --langs
   cabol --out sweep.jsonl` → exit 0, `154 rows  HOLD 144  IMPROVE 10
   REGRESS 0`. **Caveat (controller finding, not a lane failure):** the
   ledger records 43 cabol artifacts with absolute paths into the
   controller checkout; `route_sweep.py:95` resolves them as
   `REPO_ROOT / r["artifact"]`, which pathlib sends to
   `/Users/angerman/Projects/zw3rk/cabol/...` — so CU-134/160/165 were
   measured against the controller's **unfixed** copies (verdict HOLD,
   diagnostics = the pre-fix 167:27 / 305:10 / 267:27 errors) and could
   not show IMPROVE from a worktree run. The direction is conservative
   (it cannot mask a REGRESS of mine: those rows are recorded
   parse-rejected in both trees). My worktree evidence for the three is
   the direct route runs (exit 0, twice). Controller-side lane-merge
   sweeps run from the controller root resolve those rows correctly.
6. **Fixture pins** — `shasum -a 256 test/family/locked_fc01/
   family_vesting_claim.{cabol,pascard,abas,karda,clog}` before ==
   after (byte-identical):
   ```
   e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
   3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
   964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
   ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
   a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
   ```
   Routes: cabol 0→0 recorded before/after; pascard/adabasic/karda/
   cardalog run after only (all exit 0). This lane changed no compiler
   sources, so the other four routes' before-behavior is trivially the
   base behavior.
7. **Compile-path evidence (not a lane gate; CBL-33(a): "the route is
   not the compiler")** — probe compiles of the rewritten CU-201 show
   the INSPECT lowering resolving: with the FIELD-INDEX pin the
   `TX-INPUTS` free variable disappears; without it the CPS
   well-formedness check rejects (`[BE-CPS-WF] Free variable …
   TX-INPUTS`) — the FIELD-INDEX pin is load-bearing. Two pre-existing
   compile-path facts recorded for the controller, both outside this
   lane (both reproduce on artifacts/constructs this lane did not
   author):
   - `[BE-CPS-WF] Free variable … CURRENT-POLICY-ID` on CU-201 —
     persists with the INSPECT block deleted entirely (compiler-bound
     minting-policy id lowering; affects the minting idiom rows).
   - `[TARGET007] OCTET-VECTOR usage requires COMPILER-TARGET.
     MIDNIGHT-ZKIR-V1.` on locked typed `USAGE BYTE-STRING` — fires
     identically on the frozen canonical LOCK fixture (line 36), i.e.
     locked-surface typed usages vs the compile checker, not a
     consequence of any re-spelling.

## Uncertainties / findings

1. **Sweep absolute-path resolution** (finding 5 above) — worth a
   controller-side fix (`Path(r["artifact"])` instead of `REPO_ROOT /
   r["artifact"]` normalizes both shapes; the script is outside this
   lane's ACL).
2. **CU-165's census comment**: its INSPECT guard re-check mirrors
   CU-092/134/201/203; all five got the identical mechanical re-spelling
   (asserted exact-match, one edit per site).
3. **The five INSPECT rows' artifacts still claim in their banners** that
   the census idiom is "attested by CU-201:137-141" — after this lane
   the claim is true as spelled (the attested FC04 carrier), so the
   banners were left byte-unchanged except where the re-spelling
   required it.
4. The bare-CONTAINS idiom's grammar node (`CondContainsOp`) is
   implemented and lowered (`src/parser/parser.mly:2595`); this lane did
   not verify the compiled UPLC of the membership rows end-to-end (their
   compile paths hit the pre-existing locked-surface facts in evidence
   item 7) — the parse route is this campaign's gate per HARNESS.md and
   the WO.

## REGISTER PROPOSAL (controller applies; numbering owned by controller)

**(a) Amendment to CBL-17** (signer checks) — append after the exception
sentence:

> The membership condition's left operand spells the signatory list as
> the bare declared identifier (resolved hierarchically through the
> tagged LINKAGE): `IF SIGNATORY CONTAINS <pkh>`. The OF-qualified
> spelling (`IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS …`) is
> not a word-form and never parses. DO (CU-017:159):
> `IF SIGNATORY CONTAINS AC-INITIATOR OR SIGNATORY CONTAINS AC-RECIPIENT`.
> DON'T: qualify the CONTAINS left operand, or replace a disjunctive or
> inverted signer policy with stacked `VALIDATE SIGNATURE` guards
> (conjunction-only, reject-on-absent) — a disjunction spells as the
> membership condition, an N-of-M aggregate as CONTAINS + counted
> PERFORM (FC03), and signed-⇒-reject as the membership condition under
> REJECT.

**(b) New rule CBL-36 — INSPECT consumption censuses name a
non-reserved FIELD-INDEX-pinned target.**

> The outRef consumption census (`the authorising UTxO is among the
> spent inputs`) is the FC04 tally: `INSPECT <inputs-field>
> TALLYING <counter> FOR <select-utxo-ref>.` where <inputs-field> is
> the declared TxInInfo list — a name that must not collide with a
> reserved token (`TX-INPUT` is reserved, lexer.mll:300) and carries
> `FIELD-INDEX INPUTS` so the lowering extracts the txInfo field
> directly (CBL-11; a rename without FIELD-INDEX fails CPS
> well-formedness with a free variable). The tally projects each
> TxInInfo's field 0 and compares with the SELECT UTXO-REFERENCE
> binding (GAP-H8). DO (CU-201 after R1 C1):
> `03 TX-INPUTS FIELD-INDEX INPUTS USAGE DATA OCCURS DYNAMIC. *> inputs`
> / `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO.`
> DON'T: `INSPECT TX-INPUT …` (reserved word — located syntax error at
> the token), an INSPECT target without its FIELD-INDEX pin, or
> restating the census with `count-tx-inputs-at-script` (counts inputs
> at a script address — a different predicate).

## Commits on family/c1-res01

1. `d83b1dca7` — residual-closure(C1): signatory membership rows
   re-spelled bare — CU-041/061/106/144/210
2. `e0d09c7ec` — residual-closure(C1): INSPECT TX-INPUT rows spell the
   FC04 idiom — CU-092/134/165/201/203
3. `54c09da54` — residual-closure(C1): sentence termination + IS-word
   rows — CU-160/225/230
4. (this commit) — lane report + dispositions.
