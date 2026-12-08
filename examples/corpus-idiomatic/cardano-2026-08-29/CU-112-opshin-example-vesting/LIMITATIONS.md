# LIMITATIONS — CU-112-opshin-example-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3d-3 state: FAITHFUL. 37-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 17 accept/accept, 20 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR Claim SPENDING CONTEXT Ctx`) through the shared `Cardano_ir` lowering, with no per-contract recognizer.
- The datum is `TYPE VestingParams CONSTR 1441327542 OPEN` with `Beneficiary AS ByteString` and `Deadline AS PosixTime` (vesting.py:5-8; the tag is the OpShin record hash tag, derived by the compiler and value-checked by the PasCard and Karda siblings of this unit). OPEN accepts trailing fields like the source's positional field read (type_impls.py:596-611). The artifact gates tags 0, 1 and 1441327542 explicitly via UN_CONSTR_TAG and retags the positional fields into VestingParams (the CU-234/CU-024 idiom), so beneficiary-signed datums of tag 0, tag 1, tag 0 with a trailing field, and tag 0 resolved by hash accept exactly like the source. The artifact requires the beneficiary among `Ctx.Signers` (vesting.py:11-12,36); the redeemer is never read (vesting.py:31); other purposes reject (vesting.py:33). The pinned prelude is the Plutus V3 api, so every row is fed through the V3 ScriptContext the original decodes, with the datum on the resolved own input (inline, or by hash plus the tx datums map; vesting.py:34-35) and the same datum in the ScriptInfo.
- Validity: whole-range containment `contains(make_from(deadline), valid_range)` has an always-true upper side, so it reduces to a test of the RAW lower bound over `Ctx.RawValidity` (`LowerAtLeast`: finite t passes when t >= deadline, closed or open; a PosInf lower bound passes; a NegInf lower bound fails). The open lower bound at deadline-1 (reject) and the PosInf lower bound (accept) match the source.
- Disclosed differences: none (0 rows). Rows with a stranger signer and malformed field types reject on both sides.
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

- Wave 3d-3 continuation 2: `PlutusV3.spending[`data; `data; vesting]`. The datum is read as raw Data the way the source's positional dataclass cast reads it (vesting.py:5-8,35; type_impls.py:596-611): field 0 as bytes (the beneficiary) and field 1 as an integer (the deadline) via `PlutusV3.unConstrFields[d]` with `@ 0` / `@ 1`, no tag check and no arity check. The earlier strict `Constr 1441327542` decode (which made 23 rows fail-closed DIFFs) is retired: a datum with any Constr tag or extra fields is read like the source, and a datum that is not a Constr, has fewer than two fields or has the wrong field kinds fails the cast and rejects on both sides. The redeemer is never read (vesting.py:31); other purposes reject (vesting.py:33).
- Decision (vesting.py:36-37): the beneficiary is among the signatories (`tx.sigs ? ben`) and the validity interval lies inside `make_from(deadline)` (vesting.py:15-20,28). The containment is read from the raw interval (`tx.validity`, interval.py:46-83): the +infinity upper side of `make_from` always contains the upper bound; a NegInf lower bound rejects; a PosInf lower bound is accepted (compare_extended gives 1); a Finite lower bound `t` is accepted if and only if `t >= deadline`, for a closed and for an open bound alike (the source compares the raw limits, and an equal limit with an open bound still counts as contained). So the open lower bound at `deadline - 1` rejects, as in the source (rows own:can-open-lower-D-minus-1, repo:reject-tag0-open-lower-before) and the PosInf lower bound accepts (rows own:can-posinf-lower, repo:accept-tag0-posinf-degenerate). The deadline field is decoded whatever the lower bound is, as `make_from(params.deadline)` does.
- The artifact reads the datum from the ScriptInfo (inline, or by hash with the tx datums map); the source resolves it from the own input's output (prelude.py:77-90). The ledger fixes both to the same datum; a context where an own TxOutRef is absent from the inputs, or where the two datums disagree, is not battery-witnessed and not claimed. The beneficiary is not length-checked, as in the source.
- Claim: FAITHFUL (50-row battery: 29 original accepts, 21 original rejects, 50 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc). Rows: 50 tested.

Off-wire datum shape Constr 0 [B, I] (tag-0): the source accepts it and the artifact accepts it (verdicts match); rows own:tag0-ben-late, own:r38-tag0-posinf-lower, repo:accept-tag0-closed-at, repo:accept-tag0-open-lower-at, repo:accept-tag0-posinf-degenerate, repo:accept-tag0-cosigned, repo:accept-tag0-datum-hash.

Off-wire datum shape Constr 0 [B, I] (tag-0): rejected on both sides (verdicts match); rows own:r38-tag0-posinf-lower-stranger, repo:reject-tag0-closed-early, repo:reject-tag0-open-lower-before, repo:reject-tag0-neginf, repo:reject-tag0-stranger.

Off-wire datum shape Constr 0 [B, I, B] (tag-0): the source accepts it and the artifact accepts it (verdicts match); rows own:r38-tag0-extra-bytes-field.

Off-wire datum shape Constr 0 [B, I, I] (tag-0): the source accepts it and the artifact accepts it (verdicts match); rows own:r38-tag0-extra-field, repo:accept-tag0-extra-field.

Off-wire datum shape Constr 0 [B, I, I] (tag-0): rejected on both sides (verdicts match); rows own:r38-tag0-extra-field-stranger.

Off-wire datum shape Constr 1 [B, I] (tag-1): the source accepts it and the artifact accepts it (verdicts match); rows own:tag1-ben-late, own:tag1-datum-by-hash, repo:extra-tag1-ben-late.

Off-wire datum shape Constr 1 [B, I] (tag-1): rejected on both sides (verdicts match); rows own:tag1-ben-early, own:tag1-stranger.

Off-wire datum shape Constr 1 [B, I, I] (tag-1): the source accepts it and the artifact accepts it (verdicts match); rows own:tag1-extra-field.

Off-wire datum shape Constr 121 [B, I] (tag-121): the source accepts it and the artifact accepts it (verdicts match); rows own:tag121-ben-late, repo:extra-tag121-ben-late.

Off-wire datum shape Constr 1441327541 [B, I] (tag-1441327541): the source accepts it and the artifact accepts it (verdicts match); rows own:tag-can-minus-1-ben-late, repo:extra-tagcanonminus1-ben-late.

Off-wire datum shape Constr 1441327542 [B] (tag-1441327542): rejected on both sides (verdicts match); rows own:can-one-field-ben.

Off-wire datum shape Constr 1441327542 [B, B] (tag-1441327542): rejected on both sides (verdicts match); rows own:can-deadline-bytes-ben.

Off-wire datum shape Constr 1441327542 [B, I, I] (tag-1441327542): the source accepts it and the artifact accepts it (verdicts match); rows own:can-extra-field, repo:accept-canonical-extra-field.

Off-wire datum shape Constr 1441327542 [B, I, I] (tag-1441327542): rejected on both sides (verdicts match); rows own:r38-can-extra-field-early.

Off-wire datum shape Constr 1441327542 [I, B] (tag-1441327542): rejected on both sides (verdicts match); rows own:can-swapped-fields.

Off-wire datum shape Constr 1441327542 [I, I] (tag-1441327542): rejected on both sides (verdicts match); rows own:can-ben-int.

Off-wire datum shape Constr 2 [B, I] (tag-2): the source accepts it and the artifact accepts it (verdicts match); rows own:tag2-ben-late.

Off-wire datum shape List []: rejected on both sides (verdicts match); rows own:datum-list.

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
