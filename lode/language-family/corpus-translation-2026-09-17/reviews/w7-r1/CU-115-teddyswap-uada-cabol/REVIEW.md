# REVIEW — CU-115-teddyswap-uada × cabol (W7 round 1)

- **Verdict: REVISE** — two blocking findings (F-1 fidelity/honesty, F-2 surface
  legality) plus one companion completeness finding (F-3). Not REJECT: no
  fabricated or dishonest evidence found; every companion claim I could test
  verified true (see checks), and the deviations are repairable with exact
  corrections below.
- **a6_confirmed: false** — the parse failure is genuine, reproduced and
  correctly logged (it stems from the authority-sanctioned locked form
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, LOCK:10), but the artifact also uses
  one form I cannot sanction from any authority (F-2: an EVALUATE MATCHING
  matched arm with an empty body), so the ask's A6 test ("every locked-surface
  form the artifact uses is authority-sanctioned") is not met in full. With a
  REVISE verdict this changes no recording this round.

**Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction (CLAUDE.md), date 2026-09-30 (review executed 2026-10-02);
campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1
(campaign plan T-21). Reviewer is not the author lane. The translator self-report
was neither requested nor seen; SOURCE.md/LIMITATIONS.md claims were audited
against reality and none was credited as proof.

---

## 1. Findings (blocking)

### F-1 (class 1 fidelity, class 4 honesty-adjacent) — the ceiling-division
spelling rests on a division-semantics claim that is false on the current tree;
the fee arithmetic is not "exact" as claimed, and the deviation is unrecorded.

Artifact banner (CU-115 `.cabol:130-133`): *"fraction_fee = ceil((num *
volume) / den) is spelled as (num * volume + den - sign(den)) / den with the
sign folded by an IF — Python // and COMPUTE / share floor semantics (CU-010
division idiom)"*, and the net-relation paragraph (`.cabol:208-212`) claims
"the fee arithmetic and selection … are exact". LIMITATIONS.md has no entry on
division semantics.

What I verified:

- The spelling is a faithful transliteration of opshin's own `ceil_fraction`
  (`repositories/OpShin/opshin/870817746fec/opshin/std/fractions.py:247-248`:
  `return (a.numerator + a.denominator - sign(a.denominator)) // a.denominator`),
  and `Fraction` is `CONSTR_ID = 1 (numerator, denominator)` (`fractions.py:30-33`),
  `Nothing` is `CONSTR_ID = 6` (`opshin/prelude.py:5-13`) — the banner's opshin
  citations are accurate. The formula itself is correct **iff the division
  floors** (Python `//`).
- At the campaign base commit `2c2700dcc` (2026-09-18) the claim was true:
  `PDiv` lowered to `divideInteger` (floor). But commit `2436e9356` (2026-09-27,
  "fix(uplc): DEF-A-01 PDiv lowers to quotientInteger, folds truncating",
  decision D-1(a), self-described breaking semantic change) — **after the base
  pin, before this artifact's 2026-09-30 date** — made `COMPUTE /` truncate
  toward zero: `src/uplc/codegen_textual.ml:111-120` (`PDiv -> QuotientInteger`)
  and `src/cps/optimize.ml:340-354` ("COBOL [DIVIDE] truncates toward zero …
  [divideInteger] floors — which is exactly why [PDiv] no longer lowers to it").
  `git merge-base --is-ancestor 2436e9356 2c2700dcc…` → "DEF-A-01 fix NOT in
  base commit" (run this session); base is an ancestor of HEAD.
- Under truncation the transliterated formula overshoots the true ceil by +1
  exactly when the adjusted numerator is negative and not exactly divisible:
  den=2, num·vol=−4 → spelling `(−4+2−1)/2 = trunc(−1.5) = −1`, true
  `ceil(−2) = −2`; den=−2, num·vol=6 → `trunc(5/−2) = −2`, true `ceil(−3) = −3`.
  Since `expected_fee = max(min_fee, fraction_fee)` (source `compute_fee`,
  uada.py:91-96; artifact step 7), the artifact's fee is ≥ the source's — it
  rejects transactions the source accepts, i.e. **fail-closed, never
  fail-open**, and unreachable for all-positive fee fractions (the deployment-
  realistic datum). For all non-negative numerator/denominator the spelling is
  exact under both semantics.
- CU-010's accepted review (w4-r1) contains no floor/truncation discussion
  (grep for `divis|floor|trunc` — only unrelated hits), so the precedent does
  not carry the claim post-change.

Disposition: the semantic premise is stale at the tree the artifact now sits
on, the "exact" claim is therefore overstated for the fee-arithmetic leg, and
CBL-26/28 require the deviation to be recorded — it is not. **Exact
corrections (either):**
(a) re-spell the ceiling truncation-safely — after `COMPUTE WS-FRACTION-FEE =
WS-CEIL-NUM / WS-PCT-DEN`, correct toward the source: if the true rational
quotient is negative and the division was inexact, the truncated result is one
too high (a sign/remainder-aware spelling, e.g. compare `WS-FRACTION-FEE *
WS-PCT-DEN` against `WS-CEIL-NUM` and subtract 1 when it overshoots); or
(b) keep the spelling and record in LIMITATIONS.md (cabol section) + banner:
COMPUTE `/` truncates toward zero since 2436e9356 (DEF-A-01, after the base
pin), the opshin `ceil_fraction` transliteration can overshoot the true ceil by
1 for negative numerators or negative denominators, direction strictly
fail-closed (fee ≥ source fee ⇒ accepts a subset), and delete "the fee
arithmetic … exact" from the net-relation paragraph, replacing it with
"exact for non-negative fractions; fail-closed overshoot otherwise".

### F-2 (class 2 surface legality; class 3 idiomaticity) — EVALUATE MATCHING
matched arm with an empty body: unattested by every authority.

Artifact `.cabol:382-387`:

```
EVALUATE MATCHING REDEEMER
   WHEN CONSTR 2 (WS-AUTH-REF-IDX, WS-PAYOUT-IDX)
   WHEN OTHER
      REJECT BECAUSE
         "REDEEMER IS NOT A CONTRACT INTERACTION"
END-EVALUATE
```

The matched arm carries zero statements. Authorities all require/attest a
statement body: GRAMMAR §5 (`docs/CABOL - Formal Grammar Specification.md:130`):
`{ WHEN <value-or-condition> <statement> { <statement> } }` — at least one
statement per arm; FC05 (`examples/family/contracts/FC05-vault-claim-cancel/
cabol/ref.cabol:69-85`) — all three `WHEN CONSTR n (binds)` arms carry
statements; accepted precedents CU-008 (`.cabol:242-250`, w2-r2 ACCEPT),
CU-124 (`.cabol:217-220`, w3-r2 ACCEPT) and sibling CU-083 (`.cabol:242-246`)
likewise. A grep across all `examples/corpus-idiomatic/**/**.cabol` for a
`WHEN CONSTR` arm immediately followed by `WHEN OTHER` finds **only CU-115**.
The lane's own "flagged for review (unexercised compositions)" list
(`.cabol:220-227`, LIMITATIONS.md:20) does not flag it. Semantically the
intent (decode-or-reject, bind-and-continue) is clear and matches the source's
isinstance guard (uada.py:163-165), but on this campaign sanction is by
attestation, and this composition is attested nowhere. **Exact correction:**
give the matched arm a statement body per the CU-124/CU-083 shape — e.g. move
the census CALLs (artifact step 3, `.cabol:396-401`) or another first consumer
into the arm, or fold the numbered steps 3–11 into the arm as CU-124 does with
its post-decode steps.

### F-3 (class 4 honesty — companion completeness, minor) — the cabol section
of LIMITATIONS.md lacks CBL-28's net-acceptance-relation sentence.

CBL-28: "Every LIMITATIONS language section must state the net acceptance
relation against the source — weaker / stronger / 'neither weaker nor
stronger'". The cabol section (LIMITATIONS.md:7-23) carries per-leg
fail-open/fail-closed directions and the as-shipped line ("accepts nothing",
line 19) but no consolidated deployed-state net-relation sentence; that
relation lives only in the artifact banner (`.cabol:208-218`). **Exact
correction:** add the sentence to the cabol section, e.g. "Net acceptance
relation (deployed, hash filled): weaker than the source on the recorded
fail-open corners (mint cardinality, zero-diff missing mint entry,
payout-amount positionality, auth-NFT gate), stronger on negative payout
indices and hash-resolved fee datums; as shipped it accepts nothing." (If F-1
is resolved by recording rather than re-spelling, fold the fee-overshoot
direction in here too.)

---

## 2. Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and corpus source → artifact
   `858ea66d…99ed` (matches ask), source `2045e5ea…8791a` (matches ask).
2. Read the corpus source of record in full
   (`…/repositories/teddy-swap/uada-contracts/b961f5e9b251/uada/onchain/uada.py`,
   216 lines) and its `uada/onchain/util.py` (180 lines). Every banner line
   citation for uada.py and util.py verified: get_script_hash 28-31,
   all_lovelace_unlocked/locked 37-67, check_withdrawal_invoked 70-80,
   compute_fee 83-96, check_pays_fee_to_treasury 99-116, validator 119-215,
   branches 138-145 / 147-162 / 163-213 / else 214-215,
   token_present_in_output 158-167, check_mint_exactly_n_with_name 137-145
   (both asserts, incl. the cardinality leg at 145), UAdaFeeParams 18-31
   (CONSTR 5; field order mint_min, mint_pct, wdrl_min, wdrl_pct, address,
   out_datum — artifact reads exactly fields 0-5 in this typing).
3. Read the pinned corpus opshin copy (read-only):
   `Nothing CONSTR_ID = 6` (prelude.py:5-13); `resolve_datum_unsafe`
   (prelude.py:77-90, hash-resolving via tx_info.datums — the recorded
   fail-closed narrowing is real); `Fraction CONSTR_ID = 1` and
   `ceil_fraction` (fractions.py:30-33, 247-248); wire layout —
   ScriptContext Constr 0 [TxInfo, Redeemer, ScriptInfo] (api_v3.py:782-790);
   TxInfo Constr 0 with 16 fields in exactly the artifact's LINKAGE order,
   outputs 3rd (api_v3.py:746-777); Withdrawing/Rewarding CONSTR_ID = 2
   [staking_credential] (api_v3.py:473-482); StakingHash Constr 0 [Credential],
   StakingPtr Constr 1 (api_v3.py:133-150); PubKey/ScriptCredential Constr
   0/1, field 0 = credential_hash (api_v3.py:101-125). The artifact's two-step
   field-0 unwrap (`.cabol:372-375`) is exactly get_script_hash's reading
   (util.py:29-31); a StakingPtr payload fails the second unwrap by evaluation
   error where the source's assert (util.py:30) fails — same reject verdict, as
   the banner states.
4. Probe semantics verified in compiler source (read-only; no builds run):
   `value_of_asset_lookup` returns 0 on absent policy/name keys
   (src/cps/transform_v3_helpers.ml:587-610 — the "value-of-mint-asset returns
   0 for an absent entry" claim is true, so the mint key-existence gap entry is
   accurate); `sum_output_value_at_script_lookup` matches the script-credential
   hash against the payment credential (Script arm) and sums the
   (policy,name)=(x"",x"") entry over outputs
   (transform_v3_helpers.ml:4049-4123); `sum_input_value_at_script_lookup`
   does the same over **resolved** inputs (transform_v3_helpers.ml:1780-1800,
   1794+; TxInInfo field 1 = resolved, helpers:883-898) — the census is the
   source's exactly; `read_reference_input_datum_field_*` walks
   referenceInputs matching the script hash, first match, requires an inline
   datum (transform_v3_helpers.ml:2711-2763; transform.ml:3299-3358) — both the
   "FIRST reference input at the auth script's hash" addressing claim and the
   hash-resolved-datum narrowing claim are accurate;
   `count-tx-outputs-at-address-with-lovelace-at-least` counts ANY output with
   full-Address equality and lovelace ≥ min
   (transform_v3_helpers.ml:3224-3315) — the payout-amount positionality
   weakening is recorded accurately; `data-equals` is structural equality →
   1/0 (transform.ml:3013-3027) — matches the source's `==`. All CALL
   spellings the artifact uses are registered in the probe table
   (transform.ml:3611-3646).
5. **Parse gate reproduced** (the exact command the ask names):
   `_build/install/default/bin/cabol parse
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.cabol`
   → **exit 1**; first diagnostic line: `error: [CABOL-SYNTAX-ERROR]
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.cabol:332:36`
   with `Error: Unknown keyword '0'` on
   `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — byte-identical to
   VERIFICATION.md's record, and the same sanctioned locked form and rejection
   reason as the style guide's baseline (LOCK:10 → "Unknown keyword '0'" at
   10:36). Evidence, not a defect (A6).
6. Division-semantics history: `git log --oneline -S "DEF-A-01" --
   src/uplc/codegen_textual.ml src/cps/optimize.ml` → 2436e9356 (2026-09-27);
   `git merge-base --is-ancestor 2436e9356 2c2700dcc…` → not in base;
   `git merge-base --is-ancestor 2c2700dcc… HEAD` → base is ancestor of HEAD;
   diff read (PDiv: DivideInteger→QuotientInteger). See F-1.
7. Precedent legality sweep (read-only): locked fixture
   `test/family/locked_fc01/family_vesting_claim.cabol` in full (tagged LINKAGE
   shape, `02 TX-INFO USAGE DATA TAG 0.` + 16 `03 FILLER USAGE DATA. *> …`
   fields, `02 REDEEMER USAGE DATA.` — artifact matches field-for-field);
   FC05 EVALUATE MATCHING block read; accepted precedents read for each
   borrowed idiom: CU-060 (w5-r1 ACCEPT) REWARDING-INFO `USAGE DATA TAG 2`
   (`.cabol:229`), WS-SER `PIC X(2)` (:191), SERIALISE-DATA/INDEX-BYTES/
   HEAD-LIST/TAIL-LIST + 128 nil-sentinel counted walk (:246-258), `MOVE
   <LINKAGE field> TO WS-…` carrier; CU-008 (w2-r2 ACCEPT) `PIC X(1) VALUE
   x""` zero-length keys (:146-147) and data-equals usage; CU-084 (pilot-r2
   ACCEPT) `PIC X(28) VALUE SPACES` disclosed placeholder (CBL-30(3));
   CU-010 (w4-r1 ACCEPT) COMPUTE `/`; CU-113 (w3-r2 ACCEPT),
   CU-117/CU-086 (w1 ACCEPT). Verdicts read from the review dossiers.
8. Provenance: header A1 fields all present and correct; lane id
   `w7-cu-0115-cabol` matches coverage.jsonl (grep, read-only) and the W7
   sibling convention (CU-062/CU-083 headers); reviewer token `queued (a
   senior review is pending; you never self-accept)` matches the accepted
   CU-060 spelling verbatim and is correct for a round-1 artifact; license
   `unknown` recorded verbatim per the row (W7 user-ruling promotion —
   disclosure judged per the ask; the LIMITATIONS "Lane uncertainties" block
   discloses the empty corpus license record and never upgrades it). No
   SCRIPT-PURPOSE paragraph on the tagged linkage (CBL-04 ✓), purpose stated
   in the banner.
9. Subject-selection law: tri-purpose source honestly reduced to the rewarding
   subject with minting/spending recorded as dropped (banner `.cabol:70-89`,
   LIMITATIONS.md:9,18) — acceptable per the ask's dual-purpose rule and
   CBL-29/LD-C3 (one ScriptInfo constructor per LINKAGE); the CU-060/CU-113
   treatments cited are accepted precedents. Unit-level posture divergence
   across the unit's five languages (cabol rewarding, pascard spending,
   adabasic built-as-spending, karda no entry, cardalog spending) is noted as
   a controller reconciliation item per the ask, not a per-cell defect.

## 3. What I did NOT check

- No compilation, route acceptance, or UPLC evaluation was run (forbidden:
  no dune/make). The parse gate above is the only tool execution.
- The fee-gate walk's CBOR sentinel behavior (empty list ⇒ byte 0 == 128) was
  not re-derived; it is CU-060's attested idiom, accepted at w5-r1, and I
  relied on that attestation.
- opshin's runtime cast behavior on a wrongly-tagged UAdaFeeParams datum
  (whether the source errors on a non-CONSTR-5 fee datum before field access)
  was not traced through the opshin compiler; the artifact reads fields 0-5 of
  whatever constr sits at the probe's input. I judged this immaterial: field
  positions match the source's accesses exactly and any divergence is an
  error-vs-error corner.
- The other four languages' artifacts in this unit are not under review here
  (their citations in SOURCE.md/LIMITATIONS.md were read for the subject-
  selection reconciliation note only).
- `ext_fraction.py`'s `mul_fraction_int` was not read; the artifact computes
  `num * volume` directly, which matches `mul_fraction_int(Fraction(num,den),
  v) = Fraction(num*v, den)` as used at uada.py:93 — I verified the use site,
  not the helper body.
- Whether the campaign's controller gate will re-run compilation at HEAD or at
  the base pin — the F-1 severity depends on this; I state both readings.

## 4. Non-blocking observations (recorded, no verdict impact)

- O-1: the banner's rationale for leaving the staking wrapper untagged ("no
  in-repo tag pin … writing either tag would fabricate a wire constant",
  `.cabol:93-99`) sits in tension with the banner's own practice of pinning
  Fraction CONSTR 1 and Nothing CONSTR 6 from the pinned corpus opshin copy,
  where `StakingHash CONSTR_ID = 0` is equally available
  (opshin/ledger/api_v3.py:133-139). The choice is behaviorally equivalent
  (same reject verdict on StakingPtr) and disclosed, so this is consistency
  commentary only.
- O-2: the banner cites same-wave W7 siblings as precedent tokens ("the CU-083
  no-fabrication rule", "the CU-083 as-shipped posture", "the CU-062
  oracle-read idiom") — CU-083 and CU-062 have only w7-r1 reviews (not yet
  accepted). Every substantive form they name is independently sanctioned by
  accepted precedents (CU-060 w5-r1, CU-008 w2-r2, CU-084 pilot-r2, FC05,
  LOCK), so no finding rides on them; citation hygiene only.
- O-3: banner phrase "nested IF inside the counted payout walk with REJECT
  inside both" (`.cabol:226-227`) slightly over-describes the code — no REJECT
  sits inside the PERFORM walk body itself (the REJECTs are inside the outer
  fee-gate IF, before/after the walk). Prose imprecision, not a policy claim.

## 5. Verdict restated

**REVISE** — apply F-1 (re-spell or record the truncation semantics; correct
the "exact" claim), F-2 (give the matched EVALUATE arm a statement body), F-3
(add the CBL-28 net-relation sentence to LIMITATIONS.md's cabol section).
Everything else stands: provenance is complete and verifiable, the recorded
gaps are accurate to the letter against the compiler's probe implementations,
the subject selection is honest, and the parse evidence is genuine and
reproduced. Per the revise-round law (plan L-5), the corrections go to a fresh
revise lane, not back to the author lane.
