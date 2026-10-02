# REVIEW — CU-062-payment-subscription x cabol (W7 round 2 — FINAL)

- **Verdict: REVISE** (one blocking finding, exact correction below — per L-5 this
  second-round REVISE escalates to the controller; it does not loop again)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned;
  the pre-lock parse failure was reproduced and logged by this reviewer — exit 1,
  first diagnostic at 252:36, same rejection form as VERIFICATION.md's record)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted
- Date: 2026-09-30 (review executed 2026-10-02); campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; campaign plan T-21/L-5, W7 review
  round 2
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.cabol`
  (sha256 `5a4ead792f52d322da60e2230c178788248397a46ecf2314a48f99d34ef13573`,
  verified by this reviewer with `shasum -a 256`; 457 lines)
- Source: `validators/payment-multi-validator.ak` @ Anastasia-Labs/payment-subscription
  b3bbba982d20610189c58cdddd39ef6e3554ee47 (sha256
  `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15`, verified
  by this reviewer), read in full plus all five same-commit support modules the
  banner cites (validation.ak 687 lines, payment-multi-validator/utils.ak 103,
  common/types.ak 125, common/utils.ak 19, common/cip68.ak 9).

The translator's, reviser's and controller's notes were not credited as proof;
SOURCE.md and LIMITATIONS.md were audited claim-by-claim against the artifact,
the pinned source tree, the pinned compiler sources, and the style authorities.

---

## Round-1 corrections — verification on the current bytes

The revision (git diff `0851e64b7` → working tree, the only two hunks in the
file's history since the r1-reviewed bytes; r1 bytes verified as sha256
`7308ad21f41f2d1fd72dfe3486acf82803be46890a18b9e3f91e4256cf9d9528` via
`git show 0851e64b7:… | shasum -a 256`) is comment-only in two banner regions:

- **F-1 (r1: false "every arm rejects (fail-closed)" posture) —
  applied-with-deviation.** Both r1-named sites were applied exactly:
  1. Artifact net-relation paragraph: the final sentence now reads verbatim
     "As shipped (placeholders unfilled) the Init arm and every non-minting
     invocation reject (fail-closed); the Terminate arm consumes no placeholder
     and remains exact." (artifact:178-181) — character-for-character the r1
     prescription, re-wrapped.
  2. LIMITATIONS.md:17 now scopes the placeholders to "they gate the Init arm's
     address-keyed reads only", states the Init/non-minting rejection, that "the
     Terminate arm consumes no placeholder and is operational as shipped", and
     keeps the CU-023/CU-040 citation for the Init/boundary behavior — exactly
     the r1 prescription.
  DEVIATION: the same false claim survives at a third site the r1 correction did
  not name — artifact banner lines 96-98. This is the round-2 blocking finding
  (F-R2-1 below).
- **F-2 (r1: transform.ml ranges were HEAD ranges mislabelled "at the base pin")
  — applied-exactly.** The banner now reads "src/cps/transform.ml dispatch
  table, cited at the authoring tree HEAD 0851e64b7" (artifact:101-103) — one of
  the two options the r1 correction prescribed. The relabeled claim is TRUE: I
  extracted `git show 0851e64b7:src/cps/transform.ml` and located every cited
  definition (`value_of_mint_asset` 2719, `tx_valid_to` 2748, `data_constr_tag`
  2899, `count_tx_outputs_at_script` 3088, `sum_output_value_at_script` 3240,
  `read_output_datum_field_int` 3279, `read_reference_input_datum_field_{int,
  bytes,data}` 3303/3325/3349; registry entries at 3611-3640); each cited range
  (2715-2731, 2733-2757, 2893-2910, 3082-3097, 3233-3271, 3273-3297, 3299-3378)
  starts at the definition's doc comment and covers it. 0851e64b7 is the commit
  that authored this artifact, i.e. genuinely the authoring tree.

---

## Findings (blocking for ACCEPT)

### F-R2-1 (class 4, disclosure accuracy — REVISE): the r1 "every arm rejects"
false-posture finding survives at banner lines 96-98, contradicting the
corrected sentence 80 lines below in the same file

Evidence:

- Artifact banner, `CU-062-payment-subscription.cabol:94-98`: "WS-OWN-HASH
  stands in for the same hash as the at-script address key (a minting entry
  carries no self-hash binding; the CU-007/CU-064 convention) — unresolved, the
  probes read 0 or fail closed **and every arm rejects** (the CU-023/CU-040
  posture)."
- The claim is false for the same reason r1 established: the placeholders
  (`WS-SERVICE-HASH`, `WS-ACCOUNT-HASH`, `WS-OWN-HASH`, artifact:195/199/205,
  all `VALUE SPACES`) are consumed only by `VALIDATE-INITIAL-SUBSCRIPTION`
  (artifact:309-399 — every WS-OWN-HASH/WS-SERVICE-HASH operand lives there).
  `VALIDATE-TERMINATE-SUBSCRIPTION` (artifact:434-454) consumes only
  `MINT-VALUE` (LINKAGE TxInfo field 4 — `src/common/plutus_v3.ml:25` `let mint
  = 4`), `CURRENT-POLICY-ID` (compiler-bound from the `MINTING-INFO TAG 0`
  decode — `src/common/plutus_v3.ml:62` `let minting_tag = 0`) and the literal
  `WS-PAYMENT-TN PIC X(12) VALUE "subscription"` (artifact:209). A well-formed
  Terminate burn (exactly one entry under the own policy, named "subscription",
  at -1) is therefore ACCEPTED exactly as shipped, placeholders unfilled — the
  paragraph's first clause ("the probes read 0 or fail closed") is true for the
  Init arm, but the conjoined "every arm rejects" is not.
- The corrected net-relation paragraph (artifact:177-181) states the opposite —
  "the Terminate arm consumes no placeholder and remains exact" — so the banner
  now contradicts itself on a testable operational fact. This occurrence was
  present in the r1 bytes (the diff shows the region untouched) but was not
  named by the r1 correction, which listed only banner 176-178 and
  LIMITATIONS.md:17; the reviser applied exactly what was prescribed and no
  more.
- Direction of the error: conservative (it overstates disablement; it conceals
  that one burn path is live as shipped, not any unsoundness). The load-bearing
  net-relation claims remain true — I verified them independently: the artifact
  never accepts a transaction the source would reject (Terminate is
  decision-for-decision exact against `validation.ak:214-220`; Init ends in an
  unconditional `REJECT`, artifact:431-432; non-minting invocations reject at
  the boundary decode ≡ the source's `else(_) fail`,
  `payment-multi-validator.ak:146-148`).

Why REVISE and not REJECT: identical species to r1's F-1 — an erroneous
testable claim in the honesty-bearing records, not fabricated or dishonest
evidence; fidelity, verification data, license disclosure and parse evidence
are all genuine and were re-verified true this session. Why not ACCEPT: the
rubric's ACCEPT is zero findings in all six classes, r1 blocked on the
identical claim in the identical direction in this identical banner, and the
clause is operationally material (a deployer reading 94-98 would believe the
script wholly inert as shipped).

Exact correction for the controller (one comment clause, artifact lines 96-98):

- Replace "— unresolved, the probes read 0 or fail closed and every arm rejects
  (the CU-023/CU-040 posture)." with "— unresolved, its probes read 0 or fail
  closed and the Init arm rejects (the CU-023/CU-040 posture; the Terminate arm
  consumes no placeholder — see the net acceptance relation below)." — or any
  wording that scopes the rejection to the placeholder-consuming arm and leaves
  no unqualified "every arm rejects" in the file. A file-wide grep for `every
  arm` must afterwards return only the (true) counterfactual at line 73 ("a
  spending render would fail closed in every arm") and no as-shipped posture
  claim.

### Reconciliation item (recorded for the controller, NOT a per-cell defect —
per the review tasking for W7 multi-validator rows)

Unchanged from r1: the unit's five languages render different subjects (cabol =
minting entry; pascard and adabasic = spending entry; karda and cardalog =
neither/fail-closed), each cell disclosing its own choice; the cabol
LIMITATIONS itself flags the sibling-entry question (CU-061 chose spending).
Per CBL-29/PAS-20-family law the controller should reconcile the unit's subject
story; this review judges only the cabol cell's disclosure, which is complete.

---

## Six scored classes (fresh, this session)

1. **Fidelity — pass (no finding).** Every policy-bearing literal, branch,
   operator and state transition of the rendered minting entry traced to the
   pinned source by this reviewer: payment_tokenname "subscription"
   (`validation.ak:22`; 12 ASCII bytes = artifact:209 `PIC X(12)`); redeemer
   dispatch `WHEN CONSTR 0 (3 binds)/WHEN CONSTR 1 ()/WHEN OTHER` ≡ MintPayment
   (`types.ak:56-63`) and Aiken `when … is` totality; Terminate census == 1 +
   quantity == -1 ≡ `expect [Pair(tkn, -1)]` + `tkn == payment_tokenname`
   (`validation.ak:218-219` vs artifact:440-453, traced edge for edge — absent
   policy, wrong name, wrong sign, extra entries each reject on both sides);
   Init expressible prefix in source order — output-at-script census (stand-in,
   disclosed), PaymentDatum fields 2-4 (`validation.ak:112-118`),
   ServiceDatum fields 0/1/2/6/7/8 (field order verified against
   `types.ak:94-104`), is_active == Constr 1 (`validation.ak:163,205`; Bool,
   field 8), start fence `start >= upper` (`payment-multi-validator/utils.ak:17`
   vs artifact:356-359 `REJECT IF … IS LESS THAN`), span `end - start ==
   num_intervals * interval_length` (utils.ak:18-19 vs artifact:364-370),
   original_end == end (utils.ak:20 vs artifact:374-376), fee ==
   num_intervals × service_fee over the payment output (`validation.ak:173-176`
   incl. the ada branch 191-197, artifact:385-392), own token == 1
   (`validation.ak:177-179`, artifact:397-403), mint census == 1 and +1 named
   "subscription" (`validation.ak:199-200`, artifact:409-421). The
   unexpressible legs are each real and each disclosed: subscriber CIP-68 party
   token (`validation.ak:130-139` — the name swap needs bytearray concat/drop,
   `common/utils.ak:12-18` + `cip68.ak`, no registry spelling), service-token
   membership (`validation.ak:141-146` — registry has reference-input datum
   readers only), installments fold (`payment-multi-validator/utils.ak:21-35` —
   needs list traversal, CBL-25), output-value asset-set enumeration
   (`validation.ak:167-197` — no value-key enumeration); the Init arm fails
   closed after the prefix (CBL-28(b), artifact:431-432). The spending purpose
   is the disclosed dropped alternative under LD-C3/CBL-04 (dual-purpose rule)
   — recording judged thorough and accurate.
2. **Surface legality — pass (no finding).** Locked tagged LINKAGE matches
   LOCK:10-29 shapes exactly (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` /
   `02 TX-INFO USAGE DATA TAG 0.` / `03 FILLER USAGE DATA. *> …` /
   `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, MINT-VALUE at LOCK's mint position
   typed `USAGE DATA MAP-OF BYTESTRING TO DATA` — 23 precedent files; zero-based
   field numbers 4/7 verified against `src/common/plutus_v3.ml:25,28`);
   `02 REDEEMER USAGE DATA.` (LOCK:31); `02 MINTING-INFO USAGE DATA TAG 0.` +
   `03 POLICY-SYMBOL USAGE DATA.` (precedents CU-108:128, CU-116:191,
   CU-159:270, CU-104:142); `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER"`
   (FC04:5); no SCRIPT-PURPOSE (CBL-04 locked rule); `EVALUATE MATCHING … WHEN
   CONSTR n (binds)` / `WHEN CONSTR 1 ()` / `WHEN OTHER` (CBL-14/CBL-15;
   FC05:68-83; empty binds in CU-146/234/159/005/057; multi-line binds
   precedent-wrapped); `INSPECT … TALLYING … FOR ANY ASSET OF
   CURRENT-POLICY-ID` (grammar `src/parser/parser.automaton:5046-5061`
   `inspect_for -> ANY ASSET OF IDENTIFIER`, codegen
   `src/cps/transform_validate.ml:1280`, precedents CU-129/CU-081/CU-165 and
   CU-092:183-185 wrapped); word relationals (CBL-13); COMPUTE, MOVE ZERO TO,
   CALL … USING … RETURNING per GRAMMAR/canonical set; all nine CALL names
   present in the 0851e64b7 registry (3611-3640). Route behavior was not used
   as the legality test (A6); the pre-lock rejection is on the sanctioned
   `USAGE DATA TAG 0` form.
3. **Idiomaticity — pass (no finding).** Reads like the canonical set and the
   accepted minting artifacts: WS- scratch prefixes (CBL-21), PIC conventions —
   X(28) hashes, X(32) names, S9(18) COMP-5 amounts (CBL-22), verb-noun
   paragraphs (CBL-20), distinct REJECT literals ×8 (CBL-07), numbered
   policy-step comments (CBL-23), FC05-style per-arm bind targets under
   `01 WS-BIND-INIT` (FC05:46-52 "WS-BIND-TL" pattern). The lane's flagged
   compositions (CURRENT-POLICY-ID as probe operand, PIC X(12) literal operand,
   multi-line binds) are each attested in prior-wave artifacts. Mechanical:
   no tabs; code start columns {8,11,12,14,15,16,18,20,30} — same family as
   LOCK/FC03/FC05/CU-092; two banner comment lines exceed col 72 (lines 6, 12)
   — precedented in accepted artifacts (CU-092 lines 5,6,12; CU-129), `*` at
   col 7 maintained (CBL-02 governs code columns; satisfied).
4. **Honesty — F-R2-1 above; everything else audited true.** Audited this
   session: all SOURCE.md cabol claims (MINTING render, no SCRIPT-PURPOSE,
   LD-C3 subject choice) — true against the artifact; every LIMITATIONS.md
   cabol entry — true, including the corrected line 17, the time-tick entry
   (verified against `bound_effective_endpoint` in
   `src/cps/transform_v3_helpers.ml:2129-2145`: closure tag 0 (open) shifts by
   1 in dir, closed uses the raw value, non-finite bounds error in the unwrap
   chain — "closed u, open u-1; infinite bounds reject in both" is accurate),
   the census/stand-in corners, and the test-module non-translation
   (`lib/payment-subscription/tests/` exists and is harness); VERIFICATION.md
   cabol data — reproduced (see class 6); the license disclosure
   (`.corpus-provenance.json` `"license_files": []` — verified; `aiken.toml:5`
   `license = "Apache-2.0"` — verified corroborating; judged as disclosure per
   the tasking's W7 ruling caveat — the disclosure is accurate); the
   net-relation paragraph (artifact:166-181) — every sentence verified true.
   NOT REJECT: the one false clause is conservative-direction and unaccompanied
   by any fabricated or dishonest evidence.
5. **License/provenance — pass (no finding).** The A1 header block (artifact
   lines 1-12) carries unit-id, corpus-row, repo, pin, path, source-sha256,
   license, purpose, base-commit, date, lane, reviewer; every value
   independently re-verified (both hashes recomputed; pin and path match the
   corpus tree). Lane `w7-cu-0062-cabol` matches the campaign's wN convention.
   Reviewer field reads `queued (a senior review is pending; you never
   self-accept)` — per the tasking this is correct for an artifact not yet
   accepted at this round. F-2's citation now truthfully pinned (verified
   above).
6. **Parse evidence — pass.** Reproduced exactly as tasked, from
   `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.cabol`
   → **exit 1**; first diagnostic line `error: [CABOL-SYNTAX-ERROR]
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.cabol:252:36`
   — on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (`Error: Unknown keyword '0'`,
   caret at the `0`), the A6-documented locked-form rejection (same class the
   style guide records for LOCK at 10:36). VERIFICATION.md records exit 1 /
   parse-rejected-route-prelock / diagnostic 249:36 — the line number is the
   pre-revision position (the comment-only revision added exactly 3 banner
   lines above it: +1 from the F-2 relabel, +2 from the F-1 replacement;
   249+3=252); per the tasking this shift is expected and the state, not the
   stale number, is judged — the recorded state matches the reproduced state.
   a6_confirmed true.

---

## Checks run (all executed in this review session)

1. `shasum -a 256` on the artifact → `5a4ead792f52d322da60e2230c178788248397a46ecf2314a48f99d34ef13573`
   (matches the tasking); on the pinned source →
   `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15` (matches
   the corpus row). `git show 0851e64b7:<artifact> | shasum -a 256` →
   `7308ad21…59528` (matches the r1-reviewed bytes).
2. `git log --oneline --follow` on the artifact (two commits: 0851e64b7 author,
   0a6db8879 revise) and `git diff 0851e64b7 -- <artifact>` — the revision is
   comment-only, exactly the two r1 correction hunks, +3 lines total.
3. Read in full: the artifact (457 lines), `validators/payment-multi-validator.ak`
   (149), `lib/payment-subscription/payment-multi-validator/validation.ak` (687),
   `payment-multi-validator/utils.ak` (103), `common/types.ak` (125),
   `common/utils.ak` (19), `common/cip68.ak` (9), the unit's SOURCE.md /
   LIMITATIONS.md / VERIFICATION.md, the style guide
   `sections/cabol.md` (CBL-01..CBL-30), the locked exemplar
   `test/family/locked_fc01/family_vesting_claim.cabol` (56), FC04 and FC05
   `ref.cabol` heads. Every banner source-line citation checked against the
   pinned files (payment_tokenname:22; tx_time_upperbound:24-27; mint dispatch
   14-46; spend 48-144; else fail 146-148; Init 96-211; Terminate 214-220;
   subscriber token 130-139; service token 141-146; value enumeration 167-197;
   mint census 199-200; ServiceDatum 94-104; PaymentDatum 37-44; Installment
   32-35; PaymentValidatorDatum 51-54; MintPayment 56-63; start/span/original_end
   utils.ak 17-20; installments fold 21-35; CIP-68 swap common/utils.ak 4-18 /
   cip68.ak prefix_222 at 7).
4. Parse gate as tasked (command and result in class 6 above).
5. `git show 0851e64b7:src/cps/transform.ml` extracted; all nine CALL names
   located (definitions and registry 3611-3640) and each banner-cited range
   confirmed to cover its definition including the doc comment.
6. Base-tree checks: `src/common/plutus_v3.ml` (mint=4, valid_range=7,
   minting_tag=0), `src/parser/parser.automaton:5046-5061` (ANY ASSET OF
   IDENTIFIER production), `src/cps/transform_validate.ml:1280` (INSPECT
   TALLYING codegen), `src/cps/transform_v3_helpers.ml:2129-2215`
   (`bound_effective_endpoint` dir −1 shift; `valid_to_lookup`).
7. Precedent greps over `examples/corpus-idiomatic/cardano-2026-08-29/`:
   MINTING-INFO TAG 0 (CU-108/116/159/104/129), `FOR ANY ASSET OF` (CU-129/
   CU-081/CU-165 single-line; CU-092:183-185 wrapped), `MAP-OF BYTESTRING TO
   DATA` (23 files), `WHEN CONSTR 1 ()` (CU-146/234/159/005/057).
8. Posture-claim sweep of the artifact (`every arm|never accepts|strictly
   stronger|remains exact|fail closed|fail-closed`) — five hits audited: line
   73 true (counterfactual about the dropped spending render), lines 171/177/
   180-181 true (verified net relation), line 97 FALSE (F-R2-1).
9. License record: `.corpus-provenance.json` → `"license_files": []`;
   `aiken.toml:5` → `license = "Apache-2.0"`.
10. Mechanical: tabs 0; code start columns {8,11,12,14,15,16,18,20,30}; banner
    comment lines 6 and 12 exceed col 72 (precedented, non-defect).

## What I did NOT check

- No dune/make builds (forbidden by the tasking); the parse ran against the
  existing `_build/install/default/bin/cabol` (current tree), not a base-pinned
  rebuild — the gate is corroborated at the current tree only.
- No campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl,
  campaign.lock.json, catalogue-map.jsonl, STATUS.md) were read (hard law);
  W7-vs-prior-wave membership of precedent units was inferred from artifact
  headers only.
- The artifact's compiled semantics could not be exercised (the route rejects
  at line 252 pre-lock); semantic equivalences were judged by reading the
  pinned probe implementations and the source, not by execution.
- Corpus code was never executed; the corpus tree was only read.
- Cross-language siblings (.pascard/.abas/.karda/.clog) were not cell-reviewed
  here; only the unit-level subject divergence is recorded as a reconciliation
  item (controller-owned).
- The underlying license ruling (the user's W7 promotion) was not re-judged;
  per the tasking only the disclosure was scored.
