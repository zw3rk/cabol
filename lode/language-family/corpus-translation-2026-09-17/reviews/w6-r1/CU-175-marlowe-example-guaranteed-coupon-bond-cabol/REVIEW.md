# REVIEW — CU-175-marlowe-example-guaranteed-coupon-bond x cabol (W6 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per rubric §5/A6: a6_confirmed = true and the
pre-lock route rejects the locked surface)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W6 review round 1
  (campaign plan T-21). Reviewer is not the author lane.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.cabol`
  (sha256 `54521a8f5863efd182488ffb16ffd86ca6d91bbc8a4cee4d39d5655892ac8f03`, verified
  by me with `shasum -a 256` — matches the ask's pin).
- Corpus source of record: `marlowe-cli/test/inline/role-based/cli/coupon-bond-guaranteed.yaml`
  at marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f — read in
  full (343 lines); sha256 computed by me:
  `4ee19fab42b15681e85e2164d5d3d13c66bb9f9891ec1732403edc86eb3b05d7` — matches the
  row pin.

## Checks run (all executed this session)

1. `shasum -a 256` on artifact and corpus source — both match the pins (above).
2. Full read of: corpus source yaml (343 lines), artifact (1415 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md,
   `test/family/locked_fc01/family_vesting_claim.cabol` (LOCK),
   `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol`.
3. Parse gate reproduced from the repo root:
   `_build/install/default/bin/cabol parse <artifact>` → **exit 1**, first diagnostic
   `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.cabol:509:36`
   with `Error: Unknown keyword '0'` pointing at `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`
   (artifact line 509) — the identical rejection class LOCK documents
   (style guide §"Surface-baseline caveat": LOCK exit 1, `Unknown keyword '0'` at its
   `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line). VERIFICATION.md's recorded diagnostic
   is a truncated prefix of this exact line and its exit 1 matches.
4. CALL-table verification in compiler source `src/cps/transform.ml` (base-commit
   tree): all seven probe spellings used by the artifact are dispatch-table entries —
   `value-spent-of-asset` (3612), `tx-valid-from`/`tx-valid-to` (3614-3615, impl doc
   2733-2741), `count-tx-inputs-at-script` (3616), `sum-input-value-at-script` (3617),
   `count-tx-outputs-at-script` (3618), `sum-output-value-at-address` (3623, guard
   match at 1544), `sum-output-value-at-script` (3625), `read-output-datum-field-int`
   (3627). No invented CALL spellings.
5. Effective-endpoint claim verified in `src/cps/transform_v3_helpers.ml`
   (`bound_effective_endpoint` 2129-2143): closed → t, open lower → t+1 (dir 1),
   open upper → t-1 (dir −1) — the banner's "t-1 below and t+1 above" is exactly the
   implementation, so the inclusive-Marlowe-interval equivalence claim holds.
6. Marlowe citation audit at the pinned corpus commit (read-only):
   - `Semantics.hs`: 421-427 MarloweData datum ✓; 430 MarloweParams rolesCurrency ✓;
     447-463 fixInterval (startTime = max(low, minTime); IntervalInPastError when
     high < minTime) ✓; 465-495 evalValue with AddValue 471-472, MulValue 474,
     UseValue 492 ✓; 527-539 refundOne ✓; 566-573 addMoneyToAccount ✓; 576-584
     giveMoney (Party payee does not rest in accounts) ✓; 594-599 Close refunds via
     refundOne ✓; 618-632 When reduction (endTime < timeout → stands; timeout <=
     startTime → continuation; else AmbiguousTimeIntervalReductionError) ✓ — the
     artifact's input-fence and two-leg close-fence spellings are exact mirrors;
     683-693 applyAction IDeposit equality (account ∧ party ∧ token ∧ amount =
     evalValue) ✓; 758+ applyAllInputs ✓; 817-824 TEUselessTransaction ✓.
   - `Types.hs`: 154-155 TimeInterval inclusive of both endpoints ✓; 309-317 State
     (accounts/choices/boundValues/minTime) ✓; 374-378 NormalInput/MerkleizedInput ✓;
     1118/1120 InputContent indices IDeposit/IChoice/INotify 0/1/2 and Input wrapper ✓;
     1058 Party = Address 0 | Role 1 ✓; 1062 Token = Constr 0 ✓; 170 Token type ✓;
     140 AccountId = Party ✓.
   - `marlowe-cli/src/Language/Marlowe/CLI/Run.hs`: 1046-1060 Party (Role) payouts to
     the role-payout address with datum (rolesCurrency, role) ✓; 1069-1076 "Extract
     the roles needed to authorize the inputs" — IDeposit _ (Role role) ✓; 1090-1093
     singleton role-token outputs ✓.
   - `marlowe/src/Language/Marlowe/Scripts.hs`: 9-10 precompiled
     `marlowe-semantics.plutus` / `marlowe-rolepayout.plutus` blobs ✓ — the banner's
     "policy rendered from the pinned reference semantics module" premise is true.
7. Fidelity trace (source yaml → artifact), all literal-bearing items:
   - Lets Principal 50000000 / Interest 4000000 (yaml 31-35) → WS-PRINCIPAL/
     WS-INTEREST (artifact 411-413); folded guarantee 62,000,000 = Principal+3×Interest
     (yaml 42-47) → WS-GUAR-DEPOSIT 62000000 (414-415); folded final 54,000,000
     (yaml 128-131) → WS-FINAL-PAY 54000000 (416-417).
   - Five fences 1929587625000/1961123625000/1992659625000/2024195625000/2055731625000
     (yaml 176/158/156/154/152) → WS-T1..T5 (418-427), each attached to the correct
     state arm.
   - Deposit equalities per arm: arm0 lender-account/guarantor-party/ADA/62M (yaml
     38-52), arm1 borrower-account/lender-party/50M (yaml 55-64), arms2-3
     lender-account/borrower-party/4M (yaml 78-87, 102-110 — verified literally
     identical cases, so one redeemer tag for both is sound), arm4
     lender-account/borrower-party/54M (yaml 124-136). Party = Constr 1, Address
     Constr 0 rejects (Types.hs 1058); Token = Constr 0 [policy, name] (Types.hs
     1062) matches `WHEN CONSTR 0 (WS-*-POL, WS-*-NAME)`.
   - Role authorization by the depositing party's token (guarantor arm0, lender arm1,
     borrower arms2-4) — matches Run.hs 1069-1076 (IDeposit party), correctly not the
     credited account.
   - Payouts: borrower 50M (arm1), guarantor 4M+4M+54M (arms2-4 and maturity),
     T2 make-whole 62M to guarantor (yaml 159-175), T3/T4/T5 closes refund lender 62M,
     maturity additionally refunds lender 62M (total 116M pinned as
     WS-FINAL-PAY+WS-GUAR-DEPOSIT at 1182) — all match giveMoney/Close semantics
     (Semantics.hs 566-599) with the lender account invariant at 62M from state 1.
   - Unmatched state/redeemer combinations REJECT with distinct literals (44 distinct
     reason strings) — decision-equivalent to Marlowe's TEApplyNoMatchError/ambiguity
     errors (both fail the transaction).
   - Purpose: spending, on-chain subject = the Marlowe semantics validator carrying
     MarloweData — the W6 model-translation track's declared subject; off-chain driver
     choreography (wallets, Mint, CheckBalance, Prepare/AutoRun, Withdraw, yaml 5-24,
     179-342) dropped with explicit disclosure (banner 113-123). Purpose not swapped.
8. Surface-legality sweep: no PROGRAM-ID/REMARKS/GO TO/GOBACK/STOP RUN/NEXT
   SENTENCE/FILE SECTION/TRANSACTION SECTION/SCRIPT-PURPOSE/COPY/host-language paths
   (grep hits only inside `*` comment banners); 21 code `EVALUATE MATCHING` statements
   each with `WHEN OTHER` (21/21); column discipline (col-7 `*` comments, Area A/B)
   verified by awk; no tabs; no trailing whitespace. TAG-less `USAGE DATA OPTIONAL`
   datum = accepted pilot CU-017 spelling (CU-017 `.cabol:109`); `IF NOT FUNCTION
   EQUALS-BYTES(` = accepted CU-142 spelling (`.cabol:360`); `EVALUATE MATCHING` on
   REDEEMER and on WS bind targets, nested in WHEN branches = accepted CU-142
   spellings (`.cabol:280-298, 424-426`); `WHEN CONSTR n ()` nullary = accepted
   CU-005/017 spellings; `COMPUTE` = GRAMMAR §5 line 143; `EQUALS-BYTES` = GRAMMAR §6
   line 210; hex literal `x""` = FC05:41-42 form + accepted CU-007/008/040 usage;
   CALL "tx-valid-to" + `IS NOT LESS THAN` deadline idiom = accepted CU-136 spelling.
9. Controller r1 gate-fix audit (final bytes): header lines 5-6 are single-line joined
   pins; `source-path` equals the corpus path of record and `source-sha256` equals the
   digest I computed myself from the corpus file. The join touched comment-only
   header lines; the parse rejection is at line 509 (post-header) and is unaffected;
   no policy text was introduced or masked. The fix preserves the lane's expressed
   pins. (I did not read units.jsonl; I verified the values against the corpus source
   directly instead.)

## Rubric scoring

1. **Fidelity (blocking): PASS.** Every policy-bearing literal, branch, operator and
   state transition traced above; the only model-level deviations (datum state sum,
   folded boundValues, one-input-per-transaction, redeemer tag numbering, census
   narrowing, keyed fail-closed continuation-tag leg, >= delivery legs, payout-datum
   and maturity-split unreadability, deployment placeholders) are each disclosed in
   the artifact banner AND mapped in LIMITATIONS.md; no silent simplification found.
   The net acceptance relation is stated per CBL-28 (banner 358-379): as shipped
   (placeholder SPACES) every arm rejects except the T1 close (decision-exact); with
   deployment constants the T1 close is decision-exact and the rest never accept a
   transaction the source rejects on any expressed comparison.
2. **Surface legality (blocking): PASS.** Every construct is sanctioned by LOCK
   (tagged LINKAGE shape incl. SPENDING-INFO TAG 1 / TX-ID / TX-INDEX /
   POSIX-TIME-RANGE / FILLER+`*>`), FC05 (EVALUATE MATCHING, WS bind groups, x"
   literals, CALL "tx-valid-from"), the formal grammar (COMPUTE, EQUALS-BYTES), the
   compiler CALL table (all seven probes verified present), and accepted campaign
   precedent (CU-005/017/136/142 spellings). No SCRIPT-PURPOSE on the tagged LINKAGE
   (CBL-04) with `* purpose: spending` in the banner — correct locked form. The
   banner itself flags every borderline composition for review (the CU-142 house
   style) and each flagged composition has accepted precedent.
3. **Idiomaticity (quality): PASS with one non-blocking observation (F-1 below).**
   Reads like FC00-FC07: numbered policy-step comments (CBL-23), verb-shaped
   paragraphs (CBL-20), WS- scratch (CBL-21), distinct reason literals (CBL-07),
   word relationals (CBL-13), WHEN OTHER everywhere (CBL-14/15).
4. **Honesty (blocking): PASS.** Every externally testable claim in SOURCE.md /
   LIMITATIONS.md / VERIFICATION.md / the banner that I could test, passed —
   including every pinned Marlowe source citation (Semantics/Types/Run/Scripts line
   ranges verified exact at the pin), every CALL-table citation, the
   effective-endpoint semantics, the "literally identical coupon cases" claim, and
   the recorded parse evidence. No overstated fidelity, no missing limitation, no
   fabricated verification data found.
5. **License/provenance (blocking): PASS.** Header carries unit-id, corpus-row
   CC-0175, repo, pin 99f432d8…, path, source sha256, Apache-2.0, purpose spending,
   base commit 2c2700dc…, date 2026-09-30, lane `wave-cu-175-…-cabol` (CBL-30(2)
   form), reviewer `queued` — correct for a first review round. Apache-2.0 is
   permissive; no GPL/AGPL hygiene issue.
6. **Parse evidence (blocking): PASS.** VERIFICATION.md records command, exit 1,
   mechanical state parse-rejected-route-prelock, the diagnostic, and the controller
   r1 gate note; I reproduced the run myself (exit 1, diagnostic prefix match,
   rejection on the locked TAG 0 form at line 509 — same class as LOCK's documented
   pre-lock rejection).

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is
authority-sanctioned (verified against LOCK, FC05, the grammar, the compiler CALL
table, and accepted campaign precedent — see class 2); (b) the parse failure is
reproduced by me and logged in VERIFICATION.md. Per the rubric §5 and the verdict
law, the artifact may be recorded **accepted-pending-route**.

## Findings

- **F-1 (idiomaticity, non-blocking observation):** 17 non-comment lines exceed
  column 72 (REJECT-literal tails, e.g. artifact 568 `"...OPENING-STATE MINIMUM TIME"`
  with ` TIME"` in cols 73-78; counted with
  `awk 'length($0)>72 && substr($0,7,1)!="*"'`). CBL-02 states no 72-column rule and
  the lexer is deliberately lenient (`src/parser/lexer.mll:129` — only `*` within the
  first 20 columns is treated as comment; no sequence-area truncation), and accepted
  artifacts already carry smaller counts (CU-213: 7, CU-131: 7, CU-060: 5), with the
  whole W6 Marlowe wave sharing the pattern (CU-169: 15, CU-174: 28, CU-176: 21,
  CU-183: 13). All spill-over text is diagnostic-literal tail, not policy-bearing;
  worst case under a future strict-column route is a visible parse failure of these
  17 lines, never a silent policy change. Suggestion for a future wave convention:
  wrap REJECT literals at column 72. Not a REVISE trigger: no written rule is
  violated and no unit-specific deviation from accepted precedent is unrecorded.
- **F-2 (record-keeping note, non-blocking):** VERIFICATION.md's cabol diagnostic is
  recorded as a truncated prefix (ending `…coupon-bon`); the actual first line
  continues `…coupon-bond.cabol:509:36`. Exit code and substance match; prefix
  recording loses only the `:509:36` position. No action required.
- **F-3 (not-verified claims, no contradiction found):** "each lane re-verified
  independently (5/5 provenance_ok)", "Provenance verified by lane: yes", and the
  lane's "read in this session" claims are process assertions about lanes I cannot
  observe; I did not credit them as proof. The controller's "joined values verified
  equal to units.jsonl" was replaced by my own independent verification against the
  corpus source (path + freshly computed sha256) — equal.

## What I did NOT check

- The pascard/adabasic/karda/cardalog artifacts of this unit (out of scope for this
  x-cabol review); their LIMITATIONS/VERIFICATION sections were read only as unit
  companions. Notably SOURCE.md's cardalog purpose line reads just "spending" — for
  the cardalog reviewer to adjudicate, not credited here.
- Campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md,
  campaign.lock.json, catalogue-map.jsonl) — not read; the gate-fix audit was done
  against the corpus source itself.
- No dune build / make (forbidden by the ask); the parse gate used the prebuilt
  `_build/install/default/bin/cabol` exactly as the ask directed.
- No corpus code executed; pinned Marlowe/Haskell sources were read only.
- Whether the eventual locked-surface route accepts the file (that route does not
  exist at the base commit; A6 covers this).
- Wallet-arithmetic cross-check of the driver's CheckBalance trajectory (off-chain
  choreography, dropped by design and disclosed).
