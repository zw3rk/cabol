# LIMITATIONS — CU-112-opshin-example-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Source helper predicates signed_by_beneficiary/is_after/deadline_reached (vesting.py:11-28) are inlined into two REQUIREs; the locked surface has no FUNCTION form (ABA-20 gap table).
- contains(make_from(deadline), valid_range) is spelled as Ctx.ValidityStart >= Deadline per ABA-14/FAM-2: exact for finite closed lower bounds; for an open lower bound t, LD-A3 yields t+1ms — a 1 ms boundary slack vs exact Plutus containment; full validity-interval access has no locked spelling (ABA-20).
- Source datum field beneficiary: bytes is decoded as schema PaymentKeyHash Beneficiary (typed decode per LD-A3); comparison semantics unchanged.
- assert messages 'beneficiary's signature missing'/'deadline not reached' (vesting.py:36-37) are carried as rationale comments; REQUIRE takes no message on the locked surface (ABA-06).
- Parse route not run in this lane (controller-owned verification per ask); artifact restricted to fixture/authority-sanctioned forms, expected accepted-pending-route per the style guide's parse-route note.

Lane uncertainties for the reviewer: The authoring lane submitted CONTRACT OpShinVesting as its ABA-17 choice; the pilot round-1 review ruled that name outside ABA-17's Family<Unit><Phrase> shape, and it is corrected to CONTRACT FamilyOpshinVesting (reviewer collision-checked). VALIDATOR Claim (fixture's action name; LD-A3: the name carries no ABI meaning; the source validator is anonymous). USES VestingDatumV1 is byte-identical to the locked fixture and its Beneficiary/Deadline fields match the source datum exactly, but I did not run the parser (ask NON-GOALS; controller verifies), so USES resolution is accepted-pending-route exactly like the fixture itself at base 2c2700dcc. The ValidityStart comparison is the locked spelling of the source's interval containment; exact for finite closed lower bounds, with the LD-A3 open-bound t+1ms boundary nuance recorded in limitations.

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

## karda

- PARTIAL (lane 90 r36 artifact, lane 90 r37 record): the full vesting policy (vesting.py:31-37) on both the canonical OpShin wire shape
  (default CONSTR_ID 1441327542 for VestingParams, which declares no CONSTR_ID) and the tag-0 shape, dispatched with inline Constr variants under anyValidator (Spending narrow
  + Maybe-cell peel + `on[`). No module import is needed (inline variants declare the two accepted datum
  shapes). Battery r36-batteries/CU-112-opshin-example-vesting.log pins the rows at default and -O1 (pinned
  pluc). The source's positional cast accepts ANY tag (vesting.py:35); only canonical and tag 0 are spelled here -- spends with any other tag are source-accepted and rejected here (fail-closed; r37 extra-tag rows list them).
- Net acceptance relation: exact on closed finite lower bounds (the only bounds the ledger builds) for the two spelled tags; the prior form's canonical-tag reject is fixed. Disclosed corners: the one-tick permissive open lower
  bound at exactly deadline-1 is a source-REJECT the artifact accepts (ledger-unreachable disclosed wrong-accept; counted as a reject in the r37 ledger), the degenerate +inf lower-bound reject (source contains() returns True), and the exact-arity
  miss on extra datum fields (source has no field-count check).
- Source beneficiary: bytes carried as the arm-bound ByteString (equality/membership semantics against
  signatories preserved); deadline: Integer fence against the Posix_time view (attested bound spelling).
- Source helper-function structure (signed_by_beneficiary, is_after, deadline_reached) inlined into the two
  arm guards per the locked fixture idiom (KRD-07); policy decisions and assert messages preserved verbatim.
- opshin test/usage harness absent from the source file; nothing to translate there.
- reviewer header token left 'queued'; no self-acceptance.
## pascard

- POSIXTime datum field translated as Integer (PAS-15(10): no PosixTime type on this surface); POSIX-time integer kept verbatim, no unit conversion.
- Helper functions signed_by_beneficiary/is_after/deadline_reached inlined into two require guards (PAS-15(7): no function/procedure declarations on this surface).
- Assert message strings "beneficiary's signature missing" and "deadline not reached" dropped (PAS-15(4): no reject(<code>, '<msg>') form; a failed require aborts silently).
- OpShin interval-library containment (contains/make_from) has no surface spelling; reduced to StartsAtOrAfter on the effective lower bound — the always-true +infinity upper-bound containment is not expressible (verified interval.py:79-104).
- The reduction to StartsAtOrAfter is exact for a closed lower bound; for an *open* ledger lower bound at t the source's compare_lower_bound closedness tie-break (interval.py:65-76) rejects when deadline = t+1, so a 1 ms boundary slack is possible depending on how the route lowers StartsAtOrAfter — not machine-checked at this pin (senior review pilot-r1 F3).
- The 'plutus v3' clause is omitted; the era is recorded in the provenance header as 'plutus-era: v3' instead. The clause forces the Menhir script-record parse route (product_compile.ml:499-548), which cannot parse the canonical multi-line 'type … record … end;' block (parser.mly:2273-2292); FC01/FC04/FC05/FC06 all omit it (senior review pilot-r1 F2, Option A).
- assert isinstance(purpose, Spending) mapped to the 'purpose spending' clause (surface idiom), not an explicit in-body check.
- own_spent_utxo + resolve_datum_unsafe datum resolution mapped to the implicit spending Datum binding; datum-presence failure is the surface's binding semantics, not spelled in the artifact.
- opshin.ledger.interval and opshin.prelude imports not translated (library plumbing; no cross-language imports per A3).
- Source ignores the redeemer; the artifact leaves it unconstrained (no dispatch added).

Lane uncertainties for the reviewer: 1) Register (adjudicated by senior review pilot-r1 F2/F4): the file is deliberately in the canonical route register — the FC01-claim shell (program/params/multi-line record/two require/accept, parses clean per review C5) plus the FC04-attested 'purpose spending' clause after 'params Context' (review C7); this is review Option A, chosen over the locked fixture's 'uses/var/as-cast' register of Option B. Expected mechanical state after repair is a clean parse (exit 0), NOT accepted-pending-route and NOT the pre-lock 2:5 [PASC-E2001] baseline. CU-041 is NOT precedent for a 'plutus v3' + multi-line-record file: pilot-r1 review C9 found it fails identically at 45:1 and it needs the same repair (flagged to the controller). 2) Program name 'OpshinExampleVesting' is slug-derived PascalCase per PAS-14; no work order pinned it. 3) 'beneficiary: bytes' is interpreted as a 28-byte verification-key hash (OpShin prelude convention for signatory membership); the source does not length-check it. 4) The parse gate was NOT run by this lane (ask forbids running parsers); parse status is the controller's to verify — the round-1 reviewer likewise could not machine-verify a repaired candidate, so the repaired file stays unverified until the controller re-runs pascard parse.

- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.beneficiary) + StartsAtOrAfter(datum.deadline). Verdict battery pairs-2.json CU-112-opshin-example-vesting agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts. Also: datum Integer fields are re-spelled PosixTime (locked datum records admit only PaymentKeyHash/PosixTime-typed fields, PASC-EP-E008; wire encoding is identically I(n); unread integer values stay unchecked).

## karda-r34 battery (CU-112-opshin-example-vesting)

- Proven subset: closed-finite-lower-bound subset: beneficiary-signed spends at/after the deadline accept; early and unsigned spends reject.
- Rows: 3 tested (default and -O1, pinned pluc); all match at both levels (CLAIM-VERIFIED, r34-batteries/CU-112-opshin-example-vesting.log).
- Unmodeled: open lower bound at exactly deadline-1 is one tick permissive (effective-bound view spells t+1 where the source falls back differently); infinite lower bounds reject on access where the source falls back to time 0.

## karda-r37 battery (CU-112-opshin-example-vesting)

- Supersedes the karda-r36 battery record (14 rows): the r37 battery carries the ORIGINAL's verdict in `expect` -- 17 rows (14 carried + 3 new any-tag rows), 9 original accepts, 8 original rejects, 13 MATCH + 3 disclosed DIFFs (tag 1, tag 121, tag canonical-minus-1, all fail-closed) + 1 disclosed ledger-unreachable wrong-accept (open-lower at deadline-1, counted as a reject), 0 ledger-reachable wrong-accepts at default and -O1.
- Texts corrected per the executed source decoder: the source's positional cast accepts any datum tag (vesting.py:35); the artifact matches only canonical and tag 0.

# lane-90-r36 addendum for CU-112-opshin-example-vesting

- PARTIAL (canonical + tag-0 datums; tick/degenerate/arity corners disclosed, 14 rows): karda artifact rewritten (locked surface, no src/ changes); full account in T/l90-karda/r36/CU-112-opshin-example-vesting/verdict.md; the rewritten `## karda` section above supersedes the prior section.
