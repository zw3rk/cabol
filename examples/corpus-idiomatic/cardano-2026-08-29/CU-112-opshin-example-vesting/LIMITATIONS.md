# LIMITATIONS — CU-112-opshin-example-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r32 B5): the source's VestingParams encoder derives Constr tag 1441327542 (vesting.py:5-8; opshin/type_inference.py:1877-1884; pycardano plutus.py:541-555) and reads datum fields tag-blind (vesting.py:31-37), so the original accepts tags 0, 1 and 1441327542 alike — 8 of the original's 14 accepts carry the encoder tag 1441327542 (inline and by-hash datum, open lower bounds), 5 carry tag 0 and 1 carries tag 1. The locked DIM decodes only tag-0 Constr records through USES modules; a source-declared datum type has no checked lowering (probe ABA-03-constr-tag.abas pins the refused shape) and is refused with [ABAS-E2279] (recorded in the ledger diagnostic with the live file:line:col). The r30-r31 PARTIAL twin decoded only tag-0 records and rejected all 8 encoder-shaped original accepts plus the tag-1 row, so the PARTIAL record is withdrawn: no artifact ships and no acceptance is claimed.
- Source helper predicates signed_by_beneficiary/is_after/deadline_reached (vesting.py:11-28) stay inlined into two REQUIREs in the unreached policy attempt (a FUNCTION can take the ScriptContext — FUNCTION
SignedBy(C AS ScriptContext, K AS PaymentKeyHash) compiles, pinned by probes
ABA-20-function-ctx.abas and ABA-20-function-helper.abas — so this is
style, not a surface limit).
- contains(make_from(deadline), valid_range) is spelled as Ctx.ValidityStart >= Deadline per ABA-14/FAM-2 in the unreached attempt: exact for finite closed lower bounds; for an open lower bound t, LD-A3 yields t+1ms — a 1 ms boundary slack vs exact Plutus containment; full validity-interval access has no locked spelling (ABA-20).
- Source datum field beneficiary: bytes is decoded as schema PaymentKeyHash Beneficiary in the unreached attempt (typed decode per LD-A3); comparison semantics unchanged.
- assert messages 'beneficiary's signature missing'/'deadline not reached' (vesting.py:36-37) are carried as rationale comments; REQUIRE takes no message on the locked surface (ABA-06).

Lane uncertainties for the reviewer: The authoring lane submitted CONTRACT OpShinVesting as its ABA-17 choice; the pilot round-1 review ruled that name outside ABA-17's Family<Unit><Phrase> shape, and it is corrected to CONTRACT FamilyOpshinVesting (reviewer collision-checked). VALIDATOR Claim (fixture's action name; LD-A3: the name carries no ABI meaning; the source validator is anonymous). The r30-r31 twin's USES VestingDatumV1 module is gone with the twin: the current record keeps the source-declared in-file TYPE VestingParams AS CONSTR 1441327542 (no USES import), refused with [ABAS-E2279] at the DIM line (ledger diagnostic :51:5; probe ABA-03-constr-tag.abas pins the refused shape). The ValidityStart comparison is the locked spelling of the source's interval containment; exact for finite closed lower bounds, with the LD-A3 open-bound t+1ms boundary nuance recorded in limitations.

## cabol

- Source assert message literals ('beneficiary's signature missing', 'deadline not reached') have no carrier on locked VALIDATE verbs (they take no reason literal); preserved as banner step comments only.
- Whole-range containment contains(make_from(deadline), valid_range) is expressed with the single locked verb VALIDATE TIME-RANGE ... IS AT OR AFTER DEADLINE (CBL-18, LOCK:50-51); the locked surface has no separate range-containment construct.
- Purpose Spending is declared via TAG 1 on SPENDING-INFO plus the banner purpose token; the SCRIPT-PURPOSE sentence is intentionally omitted per CBL-04/LD-C3 (locked-surface law, listed for reviewer visibility).
- No other gaps: no CBL-25 construct was needed, and no policy branch was dropped, reordered, or strengthened (datum-required, signer, and deadline checks all preserved).

Lane uncertainties for the reviewer: No parse/lint/build run — the ask bars parsers and compilers; per style-guide A6 the locked forms (USAGE DATA TAG, PAYMENT-KEY-HASH, POSIX-TIME-RANGE, VALIDATE ... IS AT OR AFTER) are expected to be rejected by today's pre-lock route, so the controller should record the row accepted-pending-route. Whether VALIDATE TIME-RANGE ... IS AT OR AFTER encodes whole-range containment (source: contains(make_from(deadline), range)) or only a range-start comparison is compiler-verb semantics I did not re-derive; I reused the byte-locked fixture's exact verb for this identical idiom (LOCK normative per LD-C3). Source types beneficiary as plain bytes; typed PAYMENT-KEY-HASH X(28) follows CBL-17/CBL-22 since the policy is signatory membership. reviewer token is 'queued'; controller fills the reviewer id when the pending senior review lands.

## cardalog

- Datum schema module vesting_params_v1 is a declared-but-unresolvable import at base commit 2c2700dc (CLG-15): artifact is accepted-pending-route (A6); no builds/parsers/compilers run per lane rules — controller verifies.
- resolve_datum_unsafe accepts inline OR hash-only datums resolved via tx_info.datums (prelude.py:82-89); the locked surface exposes a single datum slot on the spent output, so the tx-witness path has no distinct spelling — fail-if-absent behavior preserved by the just(...) head match.
- Schema typing of beneficiary bytes as payment_key_hash and deadline as integer is asserted of the future datum module product; unverifiable at this base commit.
- Helper functions is_after/deadline_reached (source lines 15-28) are folded into the single entry clause body — pure structure with no policy loss; the locked fixture expresses this same policy inline.
- OpShin assert message strings (source lines 36-37) are off-chain diagnostics with no on-chain counterpart; rejection is ordinary clause failure (LD-D1).
- Validity containment contains(make_from(deadline), validity_range) is spelled tx_validity_start(TxInfo, From), From >= Deadline (LD-D1: a closed lower bound yields t, an open bound L yields L+1). Exact for closed lower bounds and for infinite lower bounds (the relation fails, rejecting exactly as contains() does); for an open lower bound at deadline-1 the translation also accepts where contains() rejects — a 1 ms boundary slack, translation more permissive, inherent to tx_validity_start/2 being the only attested validity relation on the locked surface (it exposes no closed/open distinction; CLG-07, CLG-15). Confirmed by the pilot-r1 senior review's case-exhaustive hand evaluation of interval.py:67-83; not machine-checked.

Lane uncertainties for the reviewer: Datum module naming: I followed the sibling <datum>_v1 convention using the source's own type name (vesting_params_v1, like escrow_datum_v1/auction_datum_v1, CU-017:16, CU-005:33); the locked fixture coincidentally imports vesting_datum_v1 for a same-shape two-field datum, and the reviewer could prefer that spelling instead. Typing beneficiary bytes as payment_key_hash follows CU-041/CU-017 precedent and is the only typing that unifies with tx_signer/2, but cannot be checked until schema products exist. Header comment prose contains ';' inside % comments (sibling-attested, e.g. CU-041 header); flagged in case the reviewer wants comment-prose discipline. No compiler/parsers were run per lane rules; route status is accepted-pending-route.

## karda

- PARTIAL (lane 90 r39 artifact, ADDENDUM 16): the positional route reads the datum fields with no tag/arity check (vesting.py:35), so every tag the source accepts is accepted here: canonical CONSTR_ID 1441327542, tag 0/1/2/121/canonical-minus-1, extra-field and field-kind variants. Dispatched under anyValidator (Spending narrow + Maybe-cell peel + `on[`). Battery r36-batteries/CU-112-opshin-example-vesting.log pins the rows at default and -O1 (pinned pluc).
- Net acceptance relation: 45 MATCH across 50 rows, 0 ledger-reachable wrong-accepts. 5 disclosed DIFFs: 2 ledger-unreachable open-bound one-tick wrong-accepts (source rejects open lower at deadline-1, artifact accepts; interval.py:71,83) and 3 degenerate +inf-lower fail-closed rejects (source contains() returns True; interval.py:32-44).
- Non-wire datum shapes are disclosed per row (tag-variant / extra-field / field-kind / bare-datum classes against the original wire Constr 1441327542 [B I], vesting.py:5-8).
- Source beneficiary: bytes carried as the arm-bound ByteString (equality/membership semantics against signatories preserved); deadline: Integer fence against the Posix_time view.
- opshin test/usage harness absent from the source file; nothing to translate there.
## pascard

- Datum wire shape: the source VestingParams serialises as Constr 1441327542 [beneficiary, deadline] (OpShin hash tag; sha256 of the record-type string mod 2^32, value-verified against the pinned compiler in lane l88 r31). The record declares that tag (`record constr 1441327542`), so the typed decode accepts exactly the on-chain shape (lane l88 r31, review r30 B1; the retired r27 form decoded tag 0 only and rejected every source-shaped datum — superseded).
- DISCLOSED STRICTNESS DIFFERENCE (decided datum-shape rule, ADDENDUM 2; review r30 N4): the source reads datum fields by index and never checks the tag, so it accepts off-tag datums (tag 0, tag 1); this artifact rejects them. Well-formed two-field (hash-tag) datums behave identically on both sides.
- DISCLOSED STRICTNESS DIFFERENCE (decided datum-shape rule; review r31 B2(b)): the source also accepts a hash-tag datum with a trailing field (Constr 1441327542 [B ben, I 1000, I 0]; the OpShin Any-cast is the identity and fields are read by position with no arity check, type_impls.py:596-611, :3485-3505); the artifact's exact-arity record decode rejects it (r31 battery row reject-trailing-field-datum, source-accept/artifact-reject).
- Deadline kept as a PosixTime field (wire integer, no unit conversion).
- Helper functions signed_by_beneficiary/is_after/deadline_reached inlined into two require guards (PAS-15(7): no function/procedure declarations on this surface).
- Assert message strings "beneficiary's signature missing" and "deadline not reached" dropped (PAS-15(4): no reject(<code>, '<msg>') form; a failed require aborts silently).
- OpShin interval-library containment (contains/make_from) has no surface spelling; reduced to StartsAtOrAfter on the effective lower bound — the always-true +infinity upper-bound containment is not expressible (verified interval.py:79-104).
- The reduction to StartsAtOrAfter is exact for a closed lower bound. Machine-checked (lane l88 r27, kept here): the route reads an open lower bound b as b+1, so an open lower bound of deadline-1 is accepted here and rejected by the source's compare_lower_bound tie-break result compare (interval.py:65-76) — a disclosed one-tick PARTIAL difference (r31 battery row accept-open-corner-999).
- `plutus v3;` is declared (locked-surface era clause); the program compiles on the locked route.
- assert isinstance(purpose, Spending) is the SpendingScript purpose cast (surface idiom), not an explicit in-body check.
- own_spent_utxo + resolve_datum_unsafe datum resolution mapped to the implicit spending Datum binding; datum-presence failure is the surface's binding semantics, not spelled in the artifact.
- opshin.ledger.interval and opshin.prelude imports not translated (library plumbing; no cross-language imports per A3).
- Source ignores the redeemer; the artifact leaves it unconstrained (no dispatch added).

Lane uncertainties for the reviewer: none open — the hash-tag decode, the off-tag strictness rows and the open-bound corner are value-proven in r31-batteries/CU-112.json (4 accepts + 6 rejects at default and -O1, pinned pluc). 'beneficiary: bytes' is interpreted as a 28-byte verification-key hash (OpShin prelude convention for signatory membership); the source does not length-check it.

- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.beneficiary) + StartsAtOrAfter(datum.deadline). Verdict battery pairs-2.json CU-112-opshin-example-vesting agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts. Also: datum Integer fields are re-spelled PosixTime (locked datum records admit only PaymentKeyHash/PosixTime-typed fields, PASC-EP-E008; wire encoding is identically I(n); unread integer values stay unchecked).
- Lane l88 r31 (2026-11-25): datum record declares the OpShin hash tag; battery rebuilt from the original's encoding (r31-batteries/CU-112.json, 10 rows: 4 accepts + 6 rejects).

## r29 (lane 94, ADDENDUM 16)
- Class: FAITHFUL, rows=6 accepts=2/2 rejects=4/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-112-opshin-example-vesting_battery.py.
- Disclosure: ADDENDUM 16 rewrite (batch copy): missing vesting_params_v1 swapped for shipped vesting_datum_v1, functor renamed; 6/6 rows agree with the pinned vesting.py.
## karda-r34 battery (CU-112-opshin-example-vesting)
- Proven subset: closed-finite-lower-bound subset: beneficiary-signed spends at/after the deadline accept; early and unsigned spends reject.
- Rows: 3 tested (default and -O1, pinned pluc); all match at both levels (CLAIM-VERIFIED, r34-batteries/CU-112-opshin-example-vesting.log).
- Unmodeled: open lower bound at exactly deadline-1 is one tick permissive (effective-bound view spells t+1 where the source falls back differently); infinite lower bounds reject on access where the source falls back to time 0.
## karda-r37 battery (CU-112-opshin-example-vesting)
- Supersedes the karda-r36 battery record (14 rows): the r37 battery carries the ORIGINAL's verdict in `expect` -- 17 rows (14 carried + 3 new any-tag rows), 9 original accepts, 8 original rejects, 13 MATCH + 3 disclosed DIFFs (tag 1, tag 121, tag canonical-minus-1, all fail-closed) + 1 disclosed ledger-unreachable wrong-accept (open-lower at deadline-1, counted as a reject), 0 ledger-reachable wrong-accepts at default and -O1.
- Texts corrected per the executed source decoder: the source's positional cast accepts any datum tag (vesting.py:35); the artifact matches only canonical and tag 0.
## karda-r39 battery (CU-112-opshin-example-vesting)
- Supersedes the karda-r37 battery record (17 rows, PARTIAL): the r39 translation takes the ADDENDUM-16 positional route. 50 rows (33 own + 17 repo), 29 original accepts, 21 original rejects, 45 MATCH + 5 disclosed DIFFs (2 unreachable one-tick wrong-accepts, 3 degenerate +inf-lower fail-closed), 0 ledger-reachable wrong-accepts at default and -O1 (regenerated r39 battery log).
- Proven: closed-finite-lower-bound subset on every spelled tag; beneficiary-signed spends at/after the deadline accept; early, unsigned and stranger spends reject (vesting.py:31-37,39).
# lane-90-r36 addendum for CU-112-opshin-example-vesting
- PARTIAL (canonical + tag-0 datums; tick/degenerate/arity corners disclosed, 14 rows): karda artifact rewritten (locked surface, no src/ changes); full account in T/l90-karda/r36/CU-112-opshin-example-vesting/verdict.md; the rewritten `## karda` section above supersedes the prior section.
