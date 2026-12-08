# LIMITATIONS — CU-112-opshin-example-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- PARTIAL (Wave 3c-3 open-world re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Claim SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap is retired. Result: 37-row dual-verdict battery at default and -O1 (approved pluc): 11 accept/accept, 19 reject/reject, 7 disclosed differences.
- The datum is `TYPE VestingParams CONSTR 1441327542` with `Beneficiary AS ByteString` and `Deadline AS PosixTime` (vesting.py:5-8; the tag is the OpShin record hash tag, derived by the compiler and value-checked by the PasCard and Karda siblings of this unit). The artifact requires the beneficiary among `Ctx.Signers` (vesting.py:11-12,36) and `VALIDITY_STARTS_AT_OR_AFTER(Ctx.Validity, Params.Deadline)` (vesting.py:15-20,28,37); the redeemer is never read (vesting.py:31). Other purposes reject (vesting.py:33). The pinned prelude is the Plutus V3 api (opshin/prelude.py), so every row is fed through the V3 ScriptContext the original decodes, with the datum on the resolved own input (inline, or by hash plus the tx datums map; vesting.py:34-35) and the same datum in the ScriptInfo.
- Whole-range containment `contains(make_from(deadline), valid_range)` has an always-true upper side (PosInf closed upper bound), so it reduces to the lower-bound fence over the effective lower bound; the closed bound and the open bound at and after the deadline match the source, as does the NegInf lower bound (reject).
- Disclosed difference 1, datum-shape strictness (decided family rule): the source reads datum fields by position with no tag or arity check (type_impls.py:596-611), so it accepts a beneficiary-signed datum of tag 0, tag 1, or the record tag with a trailing field, and the artifact rejects them (5 rows: tag-0, tag-1, record tag with trailing field, tag-0 with trailing field, tag-0 by hash). Rows with a stranger signer and malformed field types reject on both sides.
- Disclosed difference 2, ledger-unreachable validity bounds: an open lower bound at deadline-1 is a source reject (the compare walk orders it before the deadline, vesting.py:15-20) and the fence reads it as t+1 (artifact accept, one millisecond slack, 1 row); a PosInf lower bound is a degenerate source accept and a fence reject (1 row). The V3 ledger produces neither shape.
- Not battery-witnessed and not claimed: an own TxOutRef absent from the inputs (the artifact reads the ScriptInfo datum and does not scan the inputs, vesting.py:34) and a resolved-output datum that disagrees with the ScriptInfo datum; the ledger fixes both.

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

- Wave 3a (open-world re-expression): `PlutusV3.spending[Vesting; `data; vesting]` with `Vesting: PlutusV3.constr[1441327542; `beneficiary`deadline ! (`pkh;`int)]` and the decision `(tx.sigs ? d.beneficiary) < #tx.sigs` together with `tx.valid.from >= d.deadline` (vesting.py:36-37). The v0.1.0 `PlutusV3.anyValidator` route no longer exists; this artifact replaces it.
- Strict decode (FAM-2): the source's positional dataclass cast ignores the Constr tag and any extra fields (type_impls.py:596-611); the artifact decodes exactly the canonical Constr 1441327542 with two fields and rejects everything else (fail-closed DIFFs, never a wrong-accept on those shapes). The `data redeemer codec ignores the redeemer as the source does.
- Interval corners: `tx.valid.from >= d.deadline` is the exact Plutus V3 fence comparison; the source's contains/compare walk (interval.py:32-83) differs on ledger-unreachable open lower bounds and the degenerate PosInf lower bound; those rows are disclosed DIFFs (one wrong-accept: open lower D-1 with an open bound, ledger-unreachable).
- Net acceptance relation: 50-row original-shaped battery, 29 original accepts, 21 original rejects, 27 MATCH + 23 disclosed DIFFs at default and -O1. Claim: PARTIAL.

Off-wire datum shape Constr 0 [B, I] (tag-0): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:tag0-ben-late, own:r38-tag0-posinf-lower, repo:accept-tag0-closed-at, repo:accept-tag0-open-lower-at, repo:reject-tag0-posinf-degenerate, repo:accept-tag0-cosigned, repo:accept-tag0-datum-hash.

Off-wire datum shape Constr 0 [B, I] (tag-0): rejected on both sides (verdicts match); rows own:r38-tag0-posinf-lower-stranger, repo:reject-tag0-closed-early, repo:accept-tag0-open-lower-before, repo:reject-tag0-neginf, repo:reject-tag0-stranger.

Off-wire datum shape Constr 0 [B, I, B] (tag-0): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:r38-tag0-extra-bytes-field.

Off-wire datum shape Constr 0 [B, I, I] (tag-0): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:r38-tag0-extra-field, repo:reject-tag0-extra-field.

Off-wire datum shape Constr 0 [B, I, I] (tag-0): rejected on both sides (verdicts match); rows own:r38-tag0-extra-field-stranger.

Off-wire datum shape Constr 1 [B, I] (tag-1): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:tag1-ben-late, own:tag1-datum-by-hash, repo:extra-tag1-ben-late.

Off-wire datum shape Constr 1 [B, I] (tag-1): rejected on both sides (verdicts match); rows own:tag1-ben-early, own:tag1-stranger.

Off-wire datum shape Constr 1 [B, I, I] (tag-1): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:tag1-extra-field.

Off-wire datum shape Constr 2 [B, I] (tag-2): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:tag2-ben-late.

Off-wire datum shape Constr 121 [B, I] (tag-121): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:tag121-ben-late, repo:extra-tag121-ben-late.

Off-wire datum shape Constr 1441327541 [B, I] (tag-1441327541): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:tag-can-minus-1-ben-late, repo:extra-tagcanonminus1-ben-late.

Off-wire datum shape Constr 1441327542 [B] (tag-1441327542): rejected on both sides (verdicts match); rows own:can-one-field-ben.

Off-wire datum shape Constr 1441327542 [B, B] (tag-1441327542): rejected on both sides (verdicts match); rows own:can-deadline-bytes-ben.

Off-wire datum shape Constr 1441327542 [B, I, I] (tag-1441327542): the source accepts it and the artifact rejects it (fail-closed DIFF); rows own:can-extra-field, repo:reject-canonical-extra-field.

Off-wire datum shape Constr 1441327542 [B, I, I] (tag-1441327542): rejected on both sides (verdicts match); rows own:r38-can-extra-field-early.

Off-wire datum shape Constr 1441327542 [I, B] (tag-1441327542): rejected on both sides (verdicts match); rows own:can-swapped-fields.

Off-wire datum shape Constr 1441327542 [I, I] (tag-1441327542): rejected on both sides (verdicts match); rows own:can-ben-int.

- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## pascard

- Lane w3d2 (FAITHFUL, Wave 3d-2 cross-language parity, following the cardalog FAITHFUL cell): the artifact is unchanged. Battery r37-batteries/CU-112.json value-proves the 7 agreed rows at default and -O1 with the pinned pluc (3 accepts: rows accept-after-closed, accept-at-deadline, accept-open-at-1000; 4 rejects: rows reject-before, reject-wrong-signer, reject-no-datum, reject-mint-purpose-twin; zero disclosed divergences). The decided datum-shape strictness corners (off-tag tag-0/tag-1 datums, the trailing-field hash-tag datum, and the open-999 fence corner) stay disclosed out-of-battery prose below; they are locked-surface boundaries, not missing arms.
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
