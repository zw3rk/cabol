# LIMITATIONS — CU-013-cardano-foundation-template-decentralize

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- has_delegate membership legs (AddDelegate no-duplicate + new-list-contains, identity.ak:90-91; RemoveDelegate was-present + gone, :104-105) have no list-membership spelling on the locked surface (CBL-25) — not restated
- Length-delta legs (AddDelegate length+1 :92; RemoveDelegate length-1 :106) have no list-length intrinsic (CBL-25) — net: one owner-signed tx may add/remove multiple delegates, insert duplicates, or strip the list where the source rejects each
- Value-equality legs (:80,:95,:107) are lovelace-only (empty policy/name probe operands); native tokens parked on the identity cell are not pinned, the source pins the whole value
- Input-side datum: source demands InlineDatum (:54); the surface cannot separate inline from hashed decode on the spending-datum boundary (the continuing-output side IS inline-asserted by the read probes)
- New-state constructor tag/arity not re-verified beyond the inline assert and the existence of fields 0/1
- Delegates declared ONE opaque Data value (not CU-011-style record-element OCCURS DYNAMIC) so the TransferOwner equality leg spells through data-equals; element shapes are not boundary-checked (the source forces them only lazily inside has_delegate, itself a gap)
- Address keying: source filters outputs by the spent input's address (:57-58); artifact keys all probes on WS-OWN-HASH disclosed placeholder = this validator's own script hash (CBL-30(3)); fail-closed when unresolved — R4-P2 (2026-10-13): the WS-OWN-HASH all probes key on — this placeholder is the script's OWN identity (hash/policy id) — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Continuing-output and value probes key on the payment credential only: the source's :57-58 full-address equality additionally pins the staking credential, which these probes do not compare (CU-008 recorded gap) — weaker on that corner
- Strengthening corners: ==1 input census rejects when several identity UTxOs are spent in one tx (source validates each spend independently); 28-byte PAYMENT-KEY-HASH owner typing is stronger than Aiken's erased ByteArray
- Value-preservation leg hoisted from each arm (:80,:95,:107) into the common CHECK-STATE-CELL — conjunct reorder only, same conjunction
- Source's redundant datum re-derivation (datum_opt param never read, :41; find_input re-decode, :50-55) folded into the one SPENDING-INFO OPTIONAL boundary decode — same on-chain value
- Aiken test block (:114-202) not translated — house form; no corpus artifact carries source tests
- Net acceptance relation (CBL-28): weaker than the source on the membership/length legs (one owner-signed tx may add/remove several delegates, insert duplicates, or strip the whole list where the source rejects each), on native-token pinning, on the input-side inline requirement, and on staking-credential equality (the probes are payment-credential-keyed where the source's :57-58 filter pins the full address); stronger than the source when several identity UTxOs are spent in one tx (the ==1 census rejects; the source validates each spend), at the 28-byte owner typing, and at the unresolved WS-OWN-HASH placeholder (probes read 0, every arm rejects — fail-closed); exact on owner signature and census cardinalities (payment-credential-keyed), lovelace preservation, the owner-rotation and owner-unchanged legs, delegates preservation, self-delegation refusal, the strict expiry fence, and the datum-less/unknown-action/non-spending reject paths

Lane uncertainties for the reviewer: Parser not run (lane-forbidden): locked forms are expected to be rejected by today's pre-lock route (style-guide A6); controller verifies. IS BEFORE strictness rests on CBL-27's pinned vodka/cocktail valid_before mirror plus CU-005:127-128/CU-012:271-272/CU-111:185-186; I did not locate the pinned cocktail library source to re-derive it. data-equals on a read-output-datum-field-data result vs a declared-USAGE-DATA datum child: both halves attested (CU-123, CU-008) but not as one verbatim composition. WS-NEW-OWNER PIC X(28) fill behavior for probe results (exact fill vs truncate) unverified from compiler source (CU-123 records the same), mitigated by the EQUALS-BYTES idiom. All WHEN CONSTR clauses bind every field of their constructor.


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

- Wave 3a (open-world re-expression): the unit is `PlutusV3.spending[`data; Action; identity]`. The source handler ignores datum_opt and re-reads the spent input's own inline datum (identity.ak:50-55); the artifact does the same: the unique own-script input, its inline IdentityDatum decoded with the user codec, the unique output at the same address (identity.ak:59-62), that output's inline datum (identity.ak:67-68). The v0.1.0 route (`PlutusV3.anyValidator`, the E2905 refusal) no longer exists; this artifact replaces it.
- TransferOwner (identity.ak:75-82) is decided in full: owner signed, continuing owner = new_owner, delegates deep-equal (`~`), lovelace equal. AddDelegate and RemoveDelegate (identity.ak:83-107) fail closed: has_delegate and list.length need iteration and count over the datum's delegates list, which the Karda surface does not provide for decoded datum lists.
- Net acceptance relation: 29-row original-shaped battery, 8 original accepts, 21 original rejects, 24 MATCH + 5 disclosed DIFFs. Claim: PARTIAL.

Disclosed DIFFs: add-delegate-valid and remove-delegate-valid are accepted by the original and rejected by the artifact (fail-closed arms). datumless-scriptinfo-accepts: the original ignores datum_opt and accepts a spend whose ScriptInfo carries no datum; the artifact rejects it (fail-closed). two-script-inputs-transfer: the original finds the spent input by its reference and accepts; the artifact needs exactly one own-script input and rejects (fail-closed). transfer-extra-asset-in-output is a WRONG-ACCEPT: the surface has no whole-value column, so input_value == output_value (identity.ak:80) is stated on lovelace only; the artifact accepts an output with an extra native asset where the original rejects.

Matching off-wire datum shapes: tag-1 (`Constr 1 [B, List]`) is rejected on both sides (verdicts match); the fewer-field datum `Constr 0 [B]` is rejected on both sides (verdicts match); the bare `I 7` datum is rejected on both sides (verdicts match).

- valid_before(validity_range, expires) (identity.ak:94) is only reachable on the fail-closed AddDelegate arm; the battery's add-delegate rows keep the transaction upper bound away from `expires` (the pinned cocktail source was not re-derived).
- Native-asset conservation (identity.ak:80) is the wrong-accept above; deployments that hold native assets in the identity cell are not covered.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## cardalog

- identity.ak:57-63 exactly-one continuing same-address output untranslatable - no outputs/address relation on the locked surface; gapped on all three legs.
- identity.ak:67-68 continuing output's inline IdentityDatum decode into new_state untranslatable - no output-shape relation; gapped on all three legs.
- identity.ak:78,89,103 new_state.owner comparisons (rotation/preservation) untranslatable - new_state unreachable (previous gap).
- identity.ak:79 new_state.delegates == delegates carry-over untranslatable - new_state unreachable.
- identity.ak:80,95,107 input_value == output_value value preservation untranslatable - no value relation on the locked surface.
- Redeemer payloads new_owner/delegate/expires unreadable - no redeemer-payload relation (CLG-15); TransferOwner's target key and AddDelegate's expiry consequently unverifiable.
- identity.ak:90,104 has_delegate membership on the datum-carried list untranslatable - no relation enumerates a datum-carried list; identity.ak:90,105 additionally need negation (unattested, CLG-15).
- identity.ak:92,106 delegate-list length deltas +1/-1 untranslatable - count/2 is pre-lock only and both lists are unreachable.
- identity.ak:93 delegate != owner self-delegation refusal untranslatable - disequality unattested (CU-007 oracle != player1 precedent).
- identity.ak:94 valid_before(validity_range, expires) untranslatable - no upper-bound validity relation (the CLG-16 vodka strict mirror has no spelling) and expires rides in the redeemer payload.
- Net acceptance relation (CLG-17): weaker than the source - owner-signed tag-0/1/2 spends are accepted without the source's continuation, value, membership, length, disequality, and expiry checks; no leg is fail-closed (CU-037 UPDATE precedent: the owner signature is the expressible per-leg authorization).
- Delegate sub-structure Delegate{key,expires} is never spelled - delegates stays an opaque schema-checked ignore; no delegate/2 constructor fact fabricated (no-dead-fact rule).
- Source test blocks identity.ak:114-202 and their mocktail/cocktail test helpers (identity.ak:9-13) are not translated - off-chain test scaffolding, not policy.
- Not machine-checked: no cardalog check/parse/compile was run (forbidden by this lane's ask); locked forms are accepted-pending-route per A6 (HARNESS.md baseline 2026-09-22).

Lane uncertainties for the reviewer: No compiler/parser route was run: the ask forbids builds/parsers (controller verifies), and per the style guide the locked surface fails today's check route anyway, so the artifact is accepted-pending-route (A6). Tag numbering assumes Aiken constructor tags follow declaration order (standard Aiken encoding; consistent with every prior cardalog unit from this repo family, e.g. CU-007/CU-017). The locked just(...) head is taken to require the present, well-formed spent datum, matching the source's expect InlineDatum/IdentityDatum decodes (CU-037 accepted precedent); the guide does not spell out whether it also distinguishes inline vs by-hash datums. identity_datum_v1's exact list typing for delegates is a controller-owned product-library concern (schema modules are not yet resolvable products at the base commit, CLG-15).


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
