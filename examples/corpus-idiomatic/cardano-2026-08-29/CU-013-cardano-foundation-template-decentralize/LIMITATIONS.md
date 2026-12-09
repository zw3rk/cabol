# LIMITATIONS — CU-013-cardano-foundation-template-decentralize

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the retired probe-census form is replaced by the whole identity.spend validator on the original wire shape (IdentityDatum Constr 0 [owner, delegates: List<Delegate Constr 0 [key, expires]>], Action = TransferOwner Constr 0 [new_owner] | AddDelegate Constr 1 [delegate, expires] | RemoveDelegate Constr 2 [delegate]; identity.ak:20-34). No validator parameters, no sidecar.
- The source never reads datum_opt (:41): the state is derived from the spent input (find_input + `expect InlineDatum` + `expect IdentityDatum`, :50-55), so the spending datum is declared OPTIONAL and never read here (a foreign inline datum on another input is never decoded, row other input with a foreign inline datum accepts; a hash datum on the spent input rejects).
- Strict decode, as the Aiken `expect` casts: the input state, the continuing output's state and the redeemer are each rebuilt (`LIST-DATA` + `CONSTR-DATA`, CU-005 idiom) and compared, so extra or missing fields and wrong tags reject, and every delegate must be Constr 0 [bytes, integer] even when the transition never reads it (rows unread delegate with a non-bytes key, continuing datum with a malformed delegate, redeemer with a non-integer expiry reject). Delegate lists are walked with `NULL-LIST` / `HEAD-LIST` / `TAIL-LIST`.
- Continuing output (:57-68): exactly one output at the spent input's FULL address (a different stake part is another address, and unrelated outputs or inputs at the same address are not counted against it) with an inline datum. Owner-signed (`VALIDATE SIGNATURE`, :70) in every arm; Value equality compares the Value Data as is (Aiken `==`).
- TransferOwner (:75-82): owner replaced, delegates and Value unchanged. AddDelegate (:86-97): owner unchanged, delegate absent before and present after, list one longer, delegate not the owner, valid_before (:94) reads the RAW upper bound of the validity interval (finite and strictly below expires; the redeemer's expires bounds the validity, the new entry's own expiry is free), Value unchanged. RemoveDelegate (:100-109): owner unchanged, delegate present before and absent after, list one shorter, Value unchanged. Non-spending purposes reject at the tagged LINKAGE boundary (SPENDING-INFO TAG 1), the default fail.
- Disclosed library read: vodka valid_before is read as `upper < expires` on the raw finite upper bound (the library source is not vendored in the pinned snapshot); an infinite upper bound rejects (row unbounded upper validity). The unit tests at identity.ak:113-end are host machinery, not translated.
- Net acceptance relation: FAITHFUL. The 36-row original-shaped wire battery (8 accepts, 28 rejects, approved pluc, default and -O1 agreeing) matches the original verdict on every row; zero gap rows.

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-08, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. It decides every leg of the identity.ak spend handler (identity.ak:41-111) on the original wire shape. The spent input is found by its out-ref (identity.ak:50) and its own inline IdentityDatum is read (identity.ak:54-55); the ScriptInfo datum is never read, as in the source (rows datumless-scriptinfo-accepts and scriptinfo-datum-present-accepts accept; rows spent-input-absent and transfer-input-hash-datum reject). Exactly one output at the spent address with an inline IdentityDatum is required (identity.ak:57-68; rows transfer-no-continuing-output, transfer-two-continuing-outputs, transfer-continuing-other-script-address, transfer-output-hash-datum, transfer-output-no-datum and output-datum-bare-int-off-wire reject; row other-address-output-ignored accepts). Every arm needs the owner signature and an unchanged whole Value (identity.ak:75-82,86-97,100-109; rows transfer-not-owner-signed, transfer-no-signatures, transfer-lovelace-changed, transfer-extra-asset-in-output reject; rows transfer-owner-among-sigs, transfer-same-assets-kept accept). TransferOwner (identity.ak:75-82) checks the new owner and the unchanged delegate list (rows transfer-owner-rotates, transfer-keeps-delegates accept; rows transfer-new-owner-mismatch, transfer-delegates-changed, transfer-delegate-expiry-changed reject). AddDelegate (identity.ak:86-97) checks owner unchanged, key absent before and present after, length plus one, delegate not the owner, and the upper bound before expires (rows add-delegate-valid, add-delegate-appends-to-existing accept; rows add-delegate-not-owner-signed, add-delegate-expired, add-delegate-duplicate, add-delegate-self, add-delegate-owner-changed, add-delegate-not-in-new, add-delegate-length-plus-two, add-delegate-value-changed reject). RemoveDelegate (identity.ak:100-109) checks owner unchanged, key present before and absent after, length minus one (rows remove-delegate-valid, remove-one-of-two accept; rows remove-delegate-absent, remove-delegate-still-present, remove-delegate-length-minus-two, remove-delegate-not-owner-signed, remove-delegate-owner-changed, remove-delegate-value-changed reject). Malformed shapes reject (rows redeemer-unknown-tag, redeemer-bare-int, datum-tag1-off-wire, datum-fewer-field-off-wire, datum-bare-int-off-wire, minting-purpose). Battery r37-batteries/CU-013.json: CLAIM-VERIFIED FAITHFUL, 47 rows (12 accepts, 35 rejects), default and -O1, pinned pluc.
- Disclosed out-of-battery corners (lane w3d3): (1) valid_before is imported from cocktail/vodka_validity_range, which the pinned identity.ak does not contain, so no row sits on its equality boundary or on a non-finite upper bound; the artifact takes the conservative reading (finite upper bound strictly below expires, non-finite rejects). (2) The two Aiken test blocks (identity.ak:116-202) are not a test form here; their accepting shapes are rows transfer-owner-rotates and add-delegate-valid. (3) Error strings are not carried (a failed require rejects without a message). (4) The Value comparison is order-sensitive Data equality; no row asserts a reordered but equal Value.
- (retired form, superseded w3d3) Lane l88 r27 (batch B2, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: Fail-open (owner-signed drains/duplicate-delegates accepted); located refusal, no artifact ships
- (retired form, superseded w3d3) Transfer arm keeps owner-sig and adds TransferRotatesOwnerInSingleContinuingOutput: exactly-one continuing UTxO, owner rotated, delegates+value unchanged (identity.ak:62-81).
- (retired form, superseded w3d3) Add arm adds AddAppendsDelegateWithExpiryInSingleContinuingOutput: duplicates, self-delegation, and valid_before anchoring (identity.ak:86-96) stay unenforced on the kept arm [CAP:OUTPUT-SCAN] [CAP:LOOPS].
- (retired form, superseded w3d3) Remove arm adds RemoveDropsDelegateInSingleContinuingOutput: length-delta -1 (identity.ak:100-108).
- (retired form, superseded w3d3) Battery refs: CU-013.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-013.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded w3d3) delegates: List<Delegate> of {key, expires} pairs (identity.ak:20-28) has no surface carrier (no list-of-T, PAS-15(9); no nested records) — datum record keeps owner only, so this artifact's datum ABI is one field vs the source's two [CAP:DATUM-LIST] [CAP:DATUM-NESTED]
- (retired form, superseded w3d3) Exactly-one-continuing-output check (identity.ak:57-63) dropped: no output scan or own-address accessor (PAS-12, PAS-15(6)) — the state cell can be consumed without re-creation [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d3) Continuing-output inline-datum decode into new_state (identity.ak:64-68) dropped (same scan gap, PAS-15(8)): all output-state legs are unverifiable
- (retired form, superseded w3d3) Value conservation input_value == output_value on all three arms (identity.ak:80,95,107) dropped: no value equality (PAS-15(12)) — the cell's value can move [CAP:VALUE-SUM]
- (retired form, superseded w3d3) TransferOwner legs new_state.owner == new_owner and delegates-unchanged (identity.ak:78-79) dropped: new_owner binds via constr (CU-022 precedent) and owner equality ships (=); output-datum read [CAP:OUTPUT-SCAN] and datum-list comparison [CAP:DATUM-LIST] carry neither leg — owner can rotate to any key.
- (retired form, superseded w3d3) AddDelegate legs owner-unchanged / no-duplicate / present-in-new / length+1 / delegate != owner (identity.ak:86-93) dropped: iteration [CAP:LOOPS] and length arithmetic [CAP:ARITH] are the missing legs; delegate/expiry payloads bind via constr (CU-022 precedent) with uses needing output-datum traversal [CAP:OUTPUT-SCAN] (PAS-13 noted for the payload ride).
- (retired form, superseded w3d3) AddDelegate valid_before(validity_range, expires) fence (identity.ak:94) dropped: the EndsBefore view ships over per-instance literals (CU-136 precedent); expires rides the redeemer payload, binding via constr, with the fence comparison needing an upper-bound endpoint read outside the evidenced forms — delegates can be anchored at any time.
- (retired form, superseded w3d3) RemoveDelegate membership / length-1 legs (identity.ak:100-106) dropped (same list gaps) — the unrepresented delegate set can be stripped arbitrarily
- (retired form, superseded w3d3) fn has_delegate(delegates, key) (identity.ak:36-38) is unmapped: no function declarations (PAS-15(7)). It uses list.any over delegates.
- (retired form, superseded w3d3) Two Aiken test blocks (identity.ak:116-202) out of scope: no test form on this surface
- (retired form, superseded w3d3) VerificationKeyHash coarsened to PaymentKeyHash — the surface's only key-hash type (CU-029/CU-022 precedent)
- (retired form, superseded w3d3) Source inline-datum requirement (expect InlineDatum, identity.ak:54) not distinguishable on this surface: the typed Datum binding carries whatever datum the route provides (inline or hash)
- (retired form, superseded w3d3) Net acceptance relation vs source: weaker — every source-accepted tx is accepted, and owner-signed txs violating the continuing-output, delegate-list, or value legs are also accepted (PAS-19 disclosure)

Lane uncertainties for the reviewer: Program name CardanoFoundationTemplateDecentralize derives from the unit slug per PAS-14; the source validator is named identity, so a reviewer could prefer CardanoFoundationTemplateIdentity — controller reconciles cross-language naming. Lane id written verbatim as the ask pins (w3-cu-0013-pascard); PAS-21(2) spells wave-<unit-slug>-pascard — CU-039 had the same tension and followed its ask. Parse gate NOT run (ask/L-4 forbids parsers and builds): shell 2 is the accepted CU-029/CU-022 shape, expected to parse per the style-guide parse-gate note; the controller verifies. Posture is PAS-19(a) expressible-subset with net relation 'weaker'; whether the bare owner signature justifies rung (a) over (b) fail-closed is the senior reviewer's call (CU-039 precedent supports (a)). I rejected a 'set of PaymentKeyHash max N' delegates approximation: it fabricates a set ABI without expiries and invents a bound.
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-3.json CU-013 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.
## adabasic

- FAITHFUL (Wave 3d-2): 31 battery rows (approved pluc, default and -O1 agree): 6 accept/accept, 25 reject/reject, 0 disclosed. Open-world re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Identity SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap (delegates list field) is retired: the datum is the record IdentityDatum (Constr 0 [owner, delegates]) with `Delegates AS LIST OF Delegate` (identity.ak:20-28) and the redeemer is the CHOICE IdentityAction (TransferOwner, AddDelegate, RemoveDelegate = Constr 0..2, identity.ak:30-34).
- The state is read from the spent input's inline datum (identity.ak:54-55), found by `Ctx.OwnRef`; the script-info datum is not read, as in the source body. Exactly one output must sit at the spent address (full address equality, including the staking part, identity.ak:57-62) with an inline IdentityDatum (identity.ak:64-68); each action then applies its transition rules (identity.ak:70-107): owner signature, owner/delegate-list updates with HasDelegate and a roster-size delta, `delegate <> owner` for AddDelegate, and whole-value equality between input and continuing output.
- valid_before(validity_range, expires) (identity.ak:94) is read as `raw finite upper bound < expires` (the reading CU-005 records for the vodka helper, auction.ak:77). Wave 3d-2: the artifact reads `Ctx.RawValidity` and compares the finite upper endpoint exactly (`UpperBelow`), so a closed upper bound of `expires - 1` accepts, an open or closed upper bound equal to `expires` rejects and an unbounded upper bound rejects, as in the source (formerly the single disclosed fail-closed row, now an accept/accept row).
- Keys are ByteStrings (the source types them as VerificationKeyHash, an unchecked ByteArray); the decoder rejects an input or output datum that is not an IdentityDatum record at the spent or continuing position only; other inputs and outputs are not decoded beyond their address/value fields.
- Compiler note recorded while writing this unit: two helper FUNCTION names whose lengths differ by exactly one character make `adabasic check` raise `Invalid_argument(String.sub / Bytes.sub)` in check_unused; the helper names in this unit avoid that spelling.

## karda

- Wave 3d-3 (FAITHFUL): `PlutusV3.spending[Action; identity]` on the original wire shape. The datum-unread spending form pins the spending purpose without decoding any datum, exactly like the source which takes Option<IdentityDatum> (identity.ak:44-49); the spent input's inline datum is decoded explicitly with the user codec IdentityDatum = Constr 0 [owner, delegates] (identity.ak:25-28), and a spend whose ScriptInfo carries no datum is decided from the spent input's inline datum exactly as the source decides it (row datumless-scriptinfo-accepts). A spent input without an inline datum rejects, as the source's expect InlineDatum does (identity.ak:54; row transfer-input-hash-datum). The spent cell is found by out ref (tx.spent, identity.ak:50); a second input at the own script is ignored exactly like the source ignores it (row two-script-inputs-transfer).
- TransferOwner (identity.ak:75-82) is decided in full: owner signed, new datum owner = new_owner, delegates deep-equal, whole raw Value equal (rows transfer-owner-rotates, transfer-keeps-delegates, transfer-owner-among-sigs, transfer-same-assets-kept accept; transfer-not-owner-signed, transfer-no-signatures, transfer-new-owner-mismatch, transfer-delegates-changed, transfer-lovelace-changed, transfer-no-continuing-output, transfer-two-continuing-outputs, transfer-output-hash-datum, transfer-extra-asset-in-output reject). The continuing cell is the unique output at the spent address (identity.ak:59-62); a changed native asset rejects through the whole-Value match.
- AddDelegate (identity.ak:83-96) is decided in full: owner signed, new datum owner unchanged, delegate key absent from the old delegates and present in the new delegates (each-folds over the decoded delegate lists), new list exactly one longer, delegate differs from the owner, the finite validity upper bound strictly below the redeemer expiry (valid_before, identity.ak:94), whole raw Value equal (row add-delegate-valid accepts; rows add-delegate-not-owner-signed, add-delegate-expired, add-delegate-duplicate, add-delegate-self reject).
- RemoveDelegate (identity.ak:97-107) is decided in full: owner signed, new datum owner unchanged, delegate key present in the old delegates and absent from the new delegates, old list exactly one longer, whole raw Value equal (row remove-delegate-valid accepts; rows remove-delegate-absent, remove-delegate-not-owner-signed reject). A non-spending purpose rejects (row minting-purpose); an unknown redeemer tag rejects (row redeemer-unknown-tag).
- Datum shape rows: the spent datum `Constr 0 [B, List]` on the original wire matches; three off-wire rows carry a tag-1 `Constr 1 [B, List]` datum, a fewer-field `Constr 0 [B]` datum, and a bare `I 7` datum (rows datum-tag1-off-wire, datum-fewer-field-off-wire, datum-bare-int-off-wire): the original rejects each and so does the artifact (match). The decoding of the redeemer and both datums is strict (family rule).
- Disclosed modelling choices (not DIFF rows): (1) vodka's `valid_before` is read as the strict finite-upper-bound reading (upper bound finite and strictly below the expiry; an infinite upper bound is false); the library source is not in the fetched tree. The bound is read on the raw validity Interval so closure is ignored like the library. No battery row pins the expiry-equals-upper-bound corner. (2) The spent datum is read from the resolved spent input, which is what the ledger puts in the ScriptInfo datum. (3) Error strings are not carried.
- Net acceptance relation: 29-row original-shaped battery, 8 original accepts, 21 original rejects, 29 MATCH + 0 disclosed DIFFs, 0 wrong-accepts. Claim: FAITHFUL.

## cardalog

- Wave 3d-3 re-expression (ADDENDUM 13(3)): authentic Prolog Horn clauses over the Phase 3d-1 surface; the retired v0.1.0 closed-world dialect and its `identity_datum_v1` schema module are gone. FAITHFUL on the 36-row original-shaped battery at -O3 and -O1 (8 accept/accept, 28 reject/reject, 0 disclosed).
- Datum `IdentityDatum` Constr 0 [owner, List<Delegate{key, expires}>] (identity.ak:20-28) and redeemer TransferOwner/AddDelegate/RemoveDelegate Constr 0/1/2 (:30-34) are strict decode_data casts; decode_data checks only the constructor shape, so every delegate and redeemer field is projected (valid_delegates, valid_action) to match the source's full `expect` casts.
- The spent input is `own_out_ref/3` matched against `tx_input/3` (find_input, :50); its inline datum is the state (:54-55), exactly one output sits at its full address (:57-63) with an inline IdentityDatum (:64-68), the owner signs (:70) and the spent and continuing Values are equal (:80, :95, :107). TransferOwner (:75-82), AddDelegate (:86-97) and RemoveDelegate (:100-109) are spelled in full over list_elem folds of the delegate list; the spending datum is never read, as in the source.
- `valid_before` is the vodka helper (strict `upper < expires` on the raw upper bound); it is `validity_ends_before(expires - 1)`, exact for the ledger-built open upper bound U (effective closed bound U - 1). A closed upper bound is not ledger-built and is not probed.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - pascard #9: has_delegate helper using list.any unmapped: no function declarations (PAS-15(7)).

The class closes as a RECORDED RE-DERIVATION POSTURE; the terminal state is
the goal's own law: "Higher-order callbacks close by recorded posture (CC-0238) — do not invent interpreter surfaces" (RESIDUAL-CLOSURE-2026-10-05.goal:131-132).

Why no locked surface can carry the shape: every blocked form above is a
FUNCTION-TYPED value — a caller-supplied callback or a source-defined
subroutine. No language in the family has a function-typed datum field, a
function literal, or a function-declaration form on the locked surface
(cabol CBL-25 — "no user-defined FUNCTION/PROCEDURE definition"; pascard
PAS-15(7); adabasic ABA-20 FUNCTION row; karda KRD-15 sanctions q lambdas
only as local binders, never function-valued parameters; cardalog CLG-15
excludes call/1 and closure forms), and the landed R4-P1 deployment-sidecar
parameter channel cannot host one — "Parameter values are DATA ONLY: the
channel must not carry functions (CC-0238 posture)" (SUB-PARAM-1,
STYLE-GUIDE.md). No interpreter surface exists or will be invented to
evaluate a stored function (goal law above).

Closest sanctioned spelling (what re-derivation does today, per language
carrying (b) bullets in this unit):

  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).

Single-bullet unit. The adabasic/karda cells' has_delegate bullets block on iteration/counting (their own classes), not the function form — mesh edge disclosed in the lane report.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r31 (lane 94 r31, B5)
- Class: RECORDED-GAP, rows=8 accepts=1/1 rejects=3/7 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-013-cardano-foundation-template-decentralize_gapdemo.py (verify 8-row table).
- Change: sibling identity_datum_v1 installed next to unit (E3102 stale, unit compiles); gap is semantic (delegate-list + value-preservation), not schema.
- Disclosure: 4 over-accepts (continuing-cell, payload-blind tag). CAP-LOCAL-DATUM-SCHEMA retired.
