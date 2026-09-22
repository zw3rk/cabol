# LIMITATIONS — CU-112-opshin-example-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Source helper predicates signed_by_beneficiary/is_after/deadline_reached (vesting.py:11-28) are inlined into two REQUIREs; the locked surface has no FUNCTION form (ABA-20 gap table).
- contains(make_from(deadline), valid_range) is spelled as Ctx.ValidityStart >= Deadline per ABA-14/FAM-2: exact for finite lower bounds; for an open lower bound t, LD-A3 yields t+1ms — a 1 ms boundary slack vs exact Plutus containment; full validity-interval access has no locked spelling (ABA-20).
- Source datum field beneficiary: bytes is decoded as schema PaymentKeyHash Beneficiary (typed decode per LD-A3); comparison semantics unchanged.
- assert messages 'beneficiary's signature missing'/'deadline not reached' (vesting.py:36-37) are carried as rationale comments; REQUIRE takes no message on the locked surface (ABA-06).
- Parse route not run in this lane (controller-owned verification per ask); artifact restricted to fixture/authority-sanctioned forms, expected accepted-pending-route per the style guide's parse-route note.

Lane uncertainties for the reviewer: Names are my choice within ABA-17: CONTRACT OpShinVesting, VALIDATOR Claim (fixture's action name; LD-A3: the name carries no ABI meaning; the source validator is anonymous). USES VestingDatumV1 is byte-identical to the locked fixture and its Beneficiary/Deadline fields match the source datum exactly, but I did not run the parser (ask NON-GOALS; controller verifies), so USES resolution is accepted-pending-route exactly like the fixture itself at base 2c2700dcc. The ValidityStart comparison is the locked spelling of the source's interval containment; exact for finite lower bounds, with the LD-A3 open-bound t+1ms boundary nuance recorded in limitations.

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
- Equivalence contains(make_from(deadline), validity_range) <-> closed-lower-bound >= deadline relies on tx_validity_start/2 yielding the closed lower bound t (LD-D1; open-bound-at-L case gives closed t = L+1, so >= still holds) — argued in the header from interval.py:79-104, not machine-checked.

Lane uncertainties for the reviewer: Datum module naming: I followed the sibling <datum>_v1 convention using the source's own type name (vesting_params_v1, like escrow_datum_v1/auction_datum_v1, CU-017:16, CU-005:33); the locked fixture coincidentally imports vesting_datum_v1 for a same-shape two-field datum, and the reviewer could prefer that spelling instead. Typing beneficiary bytes as payment_key_hash follows CU-041/CU-017 precedent and is the only typing that unifies with tx_signer/2, but cannot be checked until schema products exist. Header comment prose contains ';' inside % comments (sibling-attested, e.g. CU-041 header); flagged in case the reviewer wants comment-prose discipline. No compiler/parsers were run per lane rules; route status is accepted-pending-route.

## karda

- Source beneficiary: bytes (opshin bytearray) carried as the locked PubKeyHash field of VestingDatumV1.VestingDatum - the locked datum vocabulary has no plain bytes field; equality/membership semantics against signatories preserved.
- Source datum type VestingParams mapped onto installed locked module VestingDatumV1.VestingDatum (identical single-constructor shape, tag 0, beneficiary+deadline; name-only difference) - KRD-14 forbids inline datum declarations.
- Source helper-function structure (signed_by_beneficiary, is_after, deadline_reached) inlined into two require guards per the locked fixture idiom (KRD-07); policy decisions and assert messages preserved verbatim.
- Parser/route check NOT run (ask forbids builds/parsers; controller verifies) - locked-form artifact is accepted-pending-route per the style-guide verification note (base-commit route rejects locked surface, evidence 2026-09-22).
- opshin test/usage harness absent from the source file; nothing to translate there.

Lane uncertainties for the reviewer: 1) The require message "beneficiary's signature missing" contains an apostrophe: valid as a q character vector under the authority's q-shaped rule, and kept verbatim for faithfulness, but unattested in locked/campaign sources and unverifiable here (base-commit route rejects all locked forms; parser not run per lane law). Flagged for reviewer. 2) The deadline-guard equivalence claim (checked-view semantics verdict-equivalent to opshin contains(make_from(deadline), valid_range), including open/closed and infinite-bound cases) is my reading of authority lines 978-981; senior review should confirm. 3) bytes->PubKeyHash decode strictness at the combinator boundary is route behavior, not verifiable from source.

## pascard

- POSIXTime datum field translated as Integer (PAS-15(10): no PosixTime type on this surface); POSIX-time integer kept verbatim, no unit conversion.
- Helper functions signed_by_beneficiary/is_after/deadline_reached inlined into two require guards (PAS-15(7): no function/procedure declarations on this surface).
- Assert message strings "beneficiary's signature missing" and "deadline not reached" dropped (PAS-15(4): no reject(<code>, '<msg>') form; a failed require aborts silently).
- OpShin interval-library containment (contains/make_from) has no surface spelling; reduced to StartsAtOrAfter on the effective lower bound — the always-true +infinity upper-bound containment is not expressible (verified interval.py:79-104).
- assert isinstance(purpose, Spending) mapped to the 'purpose spending' clause (surface idiom), not an explicit in-body check.
- own_spent_utxo + resolve_datum_unsafe datum resolution mapped to the implicit spending Datum binding; datum-presence failure is the surface's binding semantics, not spelled in the artifact.
- opshin.ledger.interval and opshin.prelude imports not translated (library plumbing; no cross-language imports per A3).
- Source ignores the redeemer; the artifact leaves it unconstrained (no dispatch added).

Lane uncertainties for the reviewer: 1) Route-register forms were chosen over the locked fixture's 'uses/var/as-cast' register because the style guide's parse-gate note says locked-register artifacts fail today's route; the Stage-0-accepted CU-041 sibling set that precedent. Senior review may prefer the locked register (accepted-pending-route). 2) Program name 'OpshinExampleVesting' is slug-derived PascalCase per PAS-14; no work order pinned it. 3) 'beneficiary: bytes' is interpreted as a 28-byte verification-key hash (OpShin prelude convention for signatory membership); the source does not length-check it. 4) The parse gate was NOT run by this lane (ask forbids running parsers); parse status is the controller's to verify.
