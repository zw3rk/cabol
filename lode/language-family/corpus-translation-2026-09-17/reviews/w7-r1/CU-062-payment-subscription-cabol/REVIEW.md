# REVIEW — CU-062-payment-subscription x cabol (W7 round 1)

- **Verdict: REVISE** (two findings, exact corrections below)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned; the
  pre-lock parse failure was reproduced and logged by this reviewer)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted
- Date: 2026-09-30 (review executed 2026-10-02); campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; campaign plan T-21, W7 review round 1
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.cabol`
  (sha256 `7308ad21f41f2d1fd72dfe3486acf82803be46890a18b9e3f91e4256cf9d9528`, verified)
- Source: `validators/payment-multi-validator.ak` @ Anastasia-Labs/payment-subscription
  b3bbba982d20610189c58cdddd39ef6e3554ee47 (sha256
  `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15`, verified), read
  in full plus all five same-commit support modules the banner cites.

The translator's self-report was not available and was not requested; SOURCE.md and
LIMITATIONS.md were audited claim-by-claim against the artifact, the pinned source
tree, the base-pin compiler sources, and the style authorities. No companion claim was
credited as proof.

---

## Findings (blocking for ACCEPT; exact corrections for the revise lane)

### F-1 (class 4, disclosure accuracy — REVISE): "every arm rejects (fail-closed)" as
shipped is false for VALIDATE-TERMINATE-SUBSCRIPTION

Evidence:

- Artifact banner, `CU-062-payment-subscription.cabol:176-178`: "The artifact never
  accepts a transaction the source would reject. As shipped (placeholders unfilled)
  every arm rejects (fail-closed)." LIMITATIONS.md:17 repeats it: "WS-SERVICE-HASH/
  WS-ACCOUNT-HASH … and WS-OWN-HASH … are CBL-30(3) disclosed placeholders;
  unresolved, every arm rejects (fail-closed, the CU-023/CU-040 posture)."
- `VALIDATE-TERMINATE-SUBSCRIPTION` (artifact lines 431-451) consumes **no
  placeholder**: its only operands are `MINT-VALUE` (LINKAGE-decoded TxInfo field 4),
  `CURRENT-POLICY-ID` (bound from the `MINTING-INFO TAG 0` decode — the CU-092
  idiom, see `CU-092-mesh-gift-card.cabol:168-173` banner wording), and the literal
  `WS-PAYMENT-TN PIC X(12) VALUE "subscription"` (artifact:206). `WS-OWN-HASH`,
  `WS-SERVICE-HASH` and `WS-ACCOUNT-HASH` appear only in the Init arm (artifact
  306-344) and in no procedure statement elsewhere (grep of the PROCEDURE DIVISION).
- Therefore a well-formed Terminate burn (exactly one entry under the own policy,
  "subscription" at -1) is accepted exactly as shipped, with placeholders unfilled.
  The neighbouring net-relation sentences are accurate — "the Terminate arm is exact
  … decision for decision" (banner 165-169), "The artifact never accepts a
  transaction the source would reject" (banner 176-177) — I traced every Terminate
  edge (one/multi/zero entries, wrong name, wrong sign, foreign-policy entries) and
  they match `validation.ak:214-220` decision for decision. The error is confined to
  the "every arm rejects" posture sentence, and its direction is conservative (it
  overstates disablement; it does not conceal any unsoundness).

Why REVISE and not REJECT: the fidelity claims are accurate, no limitation is
missing, and the verification data is genuine and reproduced (see checks). This is
an erroneous testable claim in the honesty-bearing records, not fabricated or
dishonest evidence.

Exact correction for the revise lane:

1. Artifact banner lines 176-178 — replace the final sentence with: "As shipped
   (placeholders unfilled) the Init arm and every non-minting invocation reject
   (fail-closed); the Terminate arm consumes no placeholder and remains exact."
2. LIMITATIONS.md line 17 — scope the same correction: placeholders gate the Init
   arm's address-keyed reads only; Terminate is operational as shipped; keep the
   CU-023/CU-040 posture citation for the Init/boundary behavior it actually
   describes.

### F-2 (class 5/1-adjacent, citation precision — REVISE): the transform.ml
line-range citations are working-tree (HEAD) ranges mislabelled "at the base pin"

Evidence:

- Banner, `CU-062-payment-subscription.cabol:100-115`: "the shipped V3 ScriptContext
  probe CALL registry (src/cps/transform.ml dispatch table at the base pin)" with
  ranges value-of-mint-asset 2715-2731, tx-valid-to 2733-2757, data-constr-tag
  2893-2910, count-tx-outputs-at-script 3082-3097, sum-output-value-at-script
  3233-3271, read-output-datum-field-int 3273-3297, read-reference-input-* 3299-3378.
- At the actual base pin (`git show 2c2700dcc:src/cps/transform.ml`, extracted and
  inspected) the definitions sit at: `value_of_mint_asset` 2676, `tx_valid_to`
  2705-2713, `data_constr_tag` 2856, `count_tx_outputs_at_script` 3045,
  `sum_output_value_at_script` 3197, `read_output_datum_field_int` 3236,
  `read_reference_input_datum_field_{int,bytes,data}` 3260/3282/3306. The cited
  ranges instead match the current tree (HEAD 0851e64b7: 2719/2748/2899/3088/3240/
  3279/3303-3349). At the base pin, cited "2715-2731" actually covers
  `value_spent_of_asset` and "2733-2757" covers `value_paid_to_pubkey`.
- The substantive claim survives: all nine CALL names exist in the base-pin registry
  (`/tmp/transform_base.ml` greps: registry entries at 3568-3597) with the semantics
  the artifact uses (script-hash-keyed readers, int-literal field indexes,
  RETURNING-only time probes; `read_output_datum_field_lookup` fails closed via
  `mk_error "no output found at expected script-hash"` / `"matched output lacks
  inline datum"`, `src/cps/transform_v3_helpers.ml:4724-4800` region).

Exact correction: relabel the banner's registry paragraph as citing the authoring
tree (HEAD 0851e64b7) or re-cite the base-pin line numbers above; the artifact
header's `base-commit: 2c2700dcc` field (correct, the surface-baseline pin) should
not be conflated with the transform.ml citation pin.

### Reconciliation item (recorded for the controller, NOT a per-cell defect — per the
review tasking for W7 multi-validator rows)

Unit-level subject divergence across the unit's five languages: cabol renders the
MINTING purpose (Terminate exact, Init rung-b), pascard and adabasic render the
spending purpose, karda and cardalog render neither (fail-closed, no renderable
leg). Each cell discloses its own choice; the cabol LIMITATIONS itself flags the
sibling-entry question (CU-061 chose spending). Per CBL-29/PAS-20-family law the
controller should reconcile the unit's subject story; this review judges only the
cabol cell's disclosure, which is complete.

---

## Six scored classes

1. **Fidelity — pass (no finding).** Every policy-bearing literal, branch, operator
   and state transition of the minting entry traces to the source: payment_tokenname
   "subscription" (validation.ak:22 = 12 ASCII bytes, artifact:206 PIC X(12));
   is_active via data-constr-tag == 1 (validation.ak:163,205; Aiken Bool Constr 1);
   start fence (utils.ak:17, artifact:353-356); span == num_intervals ×
   interval_length (utils.ak:18-19, artifact:361-367); original_end == end
   (utils.ak:20, artifact:371-373); fee == num_intervals × service_fee over the
   payment output (validation.ak:173-176 incl. the ada branch 191-197, artifact:
   382-389); own token == 1 (validation.ak:177-179, artifact:394-400); mint census
   == 1 and +1 under the own policy named "subscription" (validation.ak:199-200,
   artifact:406-418); Terminate census == 1 at -1 (validation.ak:218-219,
   artifact:437-451) — traced edge for edge. The unexpressible legs (subscriber
   CIP-68 party token validation.ak:130-139; service-token membership 141-146;
   installments fold pm-utils.ak:21-35; output-value enumeration 167-197) are each
   disclosed and covered by the rung-b reject (CBL-28(b)); I verified each gap is
   real against the base-pin registry (no bytestring drop/concat, no reference-input
   value probe, no list intrinsic per CBL-25, no value-key enumeration). The
   spending purpose is the disclosed dropped alternative under LD-C3 (dual-purpose
   rule); the recording is thorough — banner 53-79 plus LIMITATIONS entries. The
   address-keyed stand-ins' weaker corner (redeemer index naming a non-script
   output) is unreachable because the Init arm rejects unconditionally afterwards
   (artifact:428-429), so the stated net relation "Init strictly stronger" holds.
2. **Surface legality — pass (no finding).** Every form is sanctioned: locked
   tagged LINKAGE with `USAGE DATA TAG 0`, `FILLER USAGE DATA. *> …`, typed
   `TIME-RANGE USAGE POSIX-TIME-RANGE` (LOCK:10-29 shapes; TxInfo field 7 verified
   against `src/common/plutus_v3.ml:28`); `02 REDEEMER USAGE DATA.` +
   `02 MINTING-INFO USAGE DATA TAG 0.` + `03 POLICY-SYMBOL USAGE DATA.` verbatim the
   CU-092/CU-201 minting shape; `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER"`
   (FC04:5); no SCRIPT-PURPOSE on the tagged LINKAGE (CBL-04 correction record);
   `EVALUATE MATCHING … WHEN CONSTR n (binds) / WHEN CONSTR 1 () / WHEN OTHER`
   (CBL-14/CBL-15; empty binds attested CU-005/006/007…, multi-line binds attested
   CU-012/CU-017/CU-048); `INSPECT … TALLYING … FOR ANY ASSET OF CURRENT-POLICY-ID`
   (grammar `src/parser/parser.automaton:5037-5057`, codegen
   `src/cps/transform_validate.ml:1280`, verbatim the accepted CU-092:183-184 and
   CU-201 spellings); `USAGE DATA MAP-OF BYTESTRING TO DATA` (CU-020/084/092/201…);
   COMPUTE (GRAMMAR §5:143) with multi-line continuation (CU-118:466-469);
   `MOVE ZERO TO` (CU-061/CU-118/CU-211/CU-226); word relationals (CBL-13); COBOL
   fixed columns match LOCK/FC/CU-092 start-column distribution (mechanical check),
   no tabs; comments >72 cols occur in accepted precedents (CU-092, CU-129) — not a
   defect. Route behavior was not used as the legality test (A6).
3. **Idiomaticity — pass (no finding).** Reads like the canonical set and the
   campaign's accepted minting artifacts (CU-092 in particular): WS- scratch
   prefixes (CBL-21), PIC conventions (CBL-22: X(28) hashes, X(32) names, S9(18)
   COMP-5 amounts), verb-noun paragraphs (CBL-20), distinct REJECT literals
   (CBL-07), numbered policy-step comments (CBL-23), FC05-style per-arm bind targets
   under `01 WS-BIND-INIT` (FC05 "WS-BIND-TL" pattern). Deviation scan against
   accepted precedents found none unexplained; the lane's flagged compositions
   (CURRENT-POLICY-ID as probe operand, PIC X(12) literal operand, multi-line
   binds) are each attested in prior-wave artifacts.
4. **Honesty — F-1 above (one testable posture claim fails; everything else
   verified true).** Audited: all SOURCE.md cabol claims (MINTING render, no
   SCRIPT-PURPOSE, LD-C3 subject choice) — true against the artifact; every
   LIMITATIONS cabol entry — true except LIMITATIONS.md:17 (F-1); VERIFICATION.md
   cabol data — reproduced exactly (below); the license disclosure
   (.corpus-provenance.json `license_files: []` — verified; aiken.toml
   `license = "Apache-2.0"` — verified corroborating; per the tasking the
   underlying ruling is the user's 2026-09-30 settlement, judged as disclosure
   only — the disclosure is accurate). The transform.ml pin mislabel is F-2.
5. **License/provenance — F-2 above; otherwise pass.** The A1 header block is
   complete (unit-id, corpus-row, repo, commit, path, source-sha256, license,
   purpose, base-commit, date, lane, reviewer) and every value was independently
   re-verified (hashes recomputed; pin and path match the corpus tree). Lane id
   `w7-cu-0062-cabol` matches the campaign's wN convention (w1-cu-0061, w3-cu-0092,
   w7-cu-0129 checked). Reviewer token `queued (a senior review is pending; you
   never self-accept)` matches the post-pilot convention verbatim (CU-061/CU-092/
   CU-116 identical); this is round 1, so `queued` is correct per the rubric.
6. **Parse evidence — pass.** Reproduced: see checks. Mechanical state
   parse-rejected-route-prelock with the exact first diagnostic recorded in
   VERIFICATION.md; the rejected form is the locked `USAGE DATA TAG 0` line —
   the same rejection class the style guide documents for LOCK (`Error: Unknown
   keyword '0'`), i.e. evidence, not a defect. a6_confirmed true.

---

## Checks run (all executed in this review session)

1. `shasum -a 256` on the artifact → `7308ad21…59528` (matches the tasking);
   on the source → `af07f756…cdd15` (matches the corpus row).
2. Read in full: the artifact (453 lines), `validators/payment-multi-validator.ak`
   (149 lines), `lib/payment-subscription/payment-multi-validator/validation.ak`
   (687), `common/types.ak` (125), `common/utils.ak` (19), `common/cip68.ak` (9),
   `payment-multi-validator/utils.ak` (104), `test/family/locked_fc01/
   family_vesting_claim.cabol` (56), and the unit's SOURCE.md / LIMITATIONS.md /
   VERIFICATION.md. Every validation.ak/types.ak/utils.ak/cip68.ak line citation in
   the banner was checked against the file and is correct (e.g. payment_tokenname
   at 22; tx_time_upperbound 24-27; Init 96-211; Terminate 214-220; Extend 223-312;
   MerchantWithdraw 315-480; Unsubscribe 483-604; SubscriberWithdraw 607-686;
   ServiceDatum 94-104; PaymentDatum 37-44; Installment 32-35;
   PaymentValidatorDatum 51-54; MintPayment 56-63; start/end/original_end
   utils.ak 17-20; installments fold 21-35; CIP-68 swap common/utils.ak 4-18 /
   cip68.ak prefix_222 at 7).
3. Parse gate, exactly as tasked, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/
   examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/
   CU-062-payment-subscription.cabol` → **exit 1**; first diagnostic line
   `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/
   corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/
   CU-062-payment-subscription.cabol:249:36` — byte-identical to VERIFICATION.md's
   record; rejection is on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (`Error: Unknown
   keyword '0'`, caret at the `0`), the A6-documented locked-form rejection.
4. `git show 2c2700dcc…:src/cps/transform.ml` extracted and grepped: all nine
   cited CALL names present in the base-pin registry (registry list ~3568-3597);
   definitions located at the lines reported in F-2; `git show HEAD:…` grepped for
   the comparison. `src/cps/transform_v3_helpers.ml` inspected for
   `valid_to_lookup`/`bound_effective_endpoint` (open-bound ±1 shift, lines
   2130-2204) corroborating the recorded tx-valid-to normalization, and for
   `read_output_datum_field_lookup` fail-closed `mk_error`s (~4699-4800).
5. Registry gap audit (base pin): no bytestring drop/concat/slice entry, no
   reference-input value probe, no value-key enumeration probe — the three gap
   claims underpinning the rung-b posture are true against the registry dump.
6. Precedent greps across `examples/corpus-idiomatic/cardano-2026-08-29/`:
   `FOR ANY ASSET OF` (CU-092:183-184 wrapped, CU-129, CU-165, CU-081),
   `MAP-OF BYTESTRING TO DATA` (23 files incl. pilots CU-084/CU-201),
   `CURRENT-POLICY-ID` (22 files incl. CU-084/CU-092/CU-201), `WHEN CONSTR n ()`
   (CU-005/006/007/…), multi-line binds (CU-012/017/048), multi-line COMPUTE
   (CU-118), `MOVE ZERO TO` (CU-061/118/211/226), reviewer/lane field spellings,
   `MINTING-INFO TAG 0` + `POLICY-SYMBOL` (CU-092:172-173, CU-201:89-90).
7. Grammar/codegen sanction: `COMPUTE` in `docs/CABOL - Formal Grammar
   Specification.md:143`; `ANY ASSET OF IDENTIFIER` in
   `src/parser/parser.automaton:5037-5057`; `INSPECT … FOR ANY ASSET OF` codegen
   comment at `src/cps/transform_validate.ml:1280`; `TxInfo.valid_range = 7` at
   `src/common/plutus_v3.ml:28`.
8. Mechanical column check (python, whole file): code-start columns
   {8,11,12,14,15,16,18,20,30} — same family as LOCK {8,11,12,14,16,17,20},
   FC03/FC05, CU-092, CU-129; no tabs; two comment lines exceed col 72 (lines 6,
   12) — precedented in accepted artifacts (CU-092 lines 5,6,12; CU-129).
9. Provenance JSON / aiken.toml: `.corpus-provenance.json` shows `"license_files":
   []` (disclosure accurate); `aiken.toml:5` `license = "Apache-2.0"`.

## What I did NOT check

- No dune/make builds (forbidden by the tasking); the parse ran against the
  existing `_build/install/default/bin/cabol` (built 2026-10-02 15:45, current
  tree), not a base-pinned rebuild — the diagnostic matches VERIFICATION.md's
  record, so the gate is corroborated at the current tree only.
- No campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, etc.) were
  read (hard law); W7-vs-prior-wave membership of precedent units was inferred
  from artifact `lane:` headers only.
- The artifact's compiled semantics could not be exercised (the route rejects at
  line 249 pre-lock); semantic equivalences were judged by reading the base-pin
  probe implementations, not by execution.
- Corpus code was never executed; the corpus tree was only read.
- Cross-language siblings (.pascard/.abas/.karda/.clog) were not cell-reviewed
  here; only their subject-choice divergence is recorded as a reconciliation item.
