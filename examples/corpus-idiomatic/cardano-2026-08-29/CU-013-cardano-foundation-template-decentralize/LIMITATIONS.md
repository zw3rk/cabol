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
- Lane l88 r27 (batch B2, verified centrally):
- RECORDED GAP: Fail-open (owner-signed drains/duplicate-delegates accepted); located refusal, no artifact ships
- Transfer arm keeps owner-sig and adds TransferRotatesOwnerInSingleContinuingOutput: exactly-one continuing UTxO, owner rotated, delegates+value unchanged (identity.ak:62-81).
- Add arm adds AddAppendsDelegateWithExpiryInSingleContinuingOutput: duplicates, self-delegation, and valid_before anchoring (identity.ak:86-96) stay unenforced on the kept arm [CAP:OUTPUT-SCAN] [CAP:LOOPS].
- Remove arm adds RemoveDropsDelegateInSingleContinuingOutput: length-delta -1 (identity.ak:100-108).
- Battery refs: CU-013.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-013.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- delegates: List<Delegate> of {key, expires} pairs (identity.ak:20-28) has no surface carrier (no list-of-T, PAS-15(9); no nested records) — datum record keeps owner only, so this artifact's datum ABI is one field vs the source's two [CAP:DATUM-LIST] [CAP:DATUM-NESTED]
- Exactly-one-continuing-output check (identity.ak:57-63) dropped: no output scan or own-address accessor (PAS-12, PAS-15(6)) — the state cell can be consumed without re-creation [CAP:OUTPUT-SCAN]
- Continuing-output inline-datum decode into new_state (identity.ak:64-68) dropped (same scan gap, PAS-15(8)): all output-state legs are unverifiable
- Value conservation input_value == output_value on all three arms (identity.ak:80,95,107) dropped: no value equality (PAS-15(12)) — the cell's value can move [CAP:VALUE-SUM]
- TransferOwner legs new_state.owner == new_owner and delegates-unchanged (identity.ak:78-79) dropped: new_owner binds via constr (CU-022 precedent) and owner equality ships (=); output-datum read [CAP:OUTPUT-SCAN] and datum-list comparison [CAP:DATUM-LIST] carry neither leg — owner can rotate to any key.
- AddDelegate legs owner-unchanged / no-duplicate / present-in-new / length+1 / delegate != owner (identity.ak:86-93) dropped: iteration [CAP:LOOPS] and length arithmetic [CAP:ARITH] are the missing legs; delegate/expiry payloads bind via constr (CU-022 precedent) with uses needing output-datum traversal [CAP:OUTPUT-SCAN] (PAS-13 noted for the payload ride).
- AddDelegate valid_before(validity_range, expires) fence (identity.ak:94) dropped: the EndsBefore view ships over per-instance literals (CU-136 precedent); expires rides the redeemer payload, binding via constr, with the fence comparison needing an upper-bound endpoint read outside the evidenced forms — delegates can be anchored at any time.
- RemoveDelegate membership / length-1 legs (identity.ak:100-106) dropped (same list gaps) — the unrepresented delegate set can be stripped arbitrarily
- fn has_delegate(delegates, key) (identity.ak:36-38) is unmapped: no function declarations (PAS-15(7)). It uses list.any over delegates.
- Two Aiken test blocks (identity.ak:116-202) out of scope: no test form on this surface
- VerificationKeyHash coarsened to PaymentKeyHash — the surface's only key-hash type (CU-029/CU-022 precedent)
- Source inline-datum requirement (expect InlineDatum, identity.ak:54) not distinguishable on this surface: the typed Datum binding carries whatever datum the route provides (inline or hash)
- Net acceptance relation vs source: weaker — every source-accepted tx is accepted, and owner-signed txs violating the continuing-output, delegate-list, or value legs are also accepted (PAS-19 disclosure)

Lane uncertainties for the reviewer: Program name CardanoFoundationTemplateDecentralize derives from the unit slug per PAS-14; the source validator is named identity, so a reviewer could prefer CardanoFoundationTemplateIdentity — controller reconciles cross-language naming. Lane id written verbatim as the ask pins (w3-cu-0013-pascard); PAS-21(2) spells wave-<unit-slug>-pascard — CU-039 had the same tension and followed its ask. Parse gate NOT run (ask/L-4 forbids parsers and builds): shell 2 is the accepted CU-029/CU-022 shape, expected to parse per the style-guide parse-gate note; the controller verifies. Posture is PAS-19(a) expressible-subset with net relation 'weaker'; whether the bare owner signature justifies rung (a) over (b) fail-closed is the senior reviewer's call (CU-039 precedent supports (a)). I rejected a 'set of PaymentKeyHash max N' delegates approximation: it fabricates a set ABI without expiries and invents a bound.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-3.json CU-013 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.
## adabasic

- Continuing-output discovery (list.filter by address, list.length == 1, list.head; identity.ak:57-63) inexpressible — no transaction-output access on the locked surface (ABA-08); dropped, not approximated.
- New-state typed decode (:67-68) and every comparison against it — new_state.owner/delegates (:78-79, :89, :104-105) — inexpressible (no output-datum access); dropped. (probe ABA-08-ctx-outputs.abas)
- Redeemer payload field access (new_owner, delegate, expires; :75-76, :86, :100) unattested beyond bare SELECT CASE variant selection (ABA-20); all payload-dependent legs dropped.
- Delegate-list membership and length-delta legs (has_delegate :37; :90-92, :104-106) inexpressible — no iteration or counting on the locked surface (ABA-13); dropped.
- Value-preservation legs input_value == output_value (:80, :95, :107) inexpressible — no value predicates on the locked surface (ABA-20); dropped.
- valid_before(validity_range, expires) (:94) inexpressible — needs the redeemer's expires field AND the validity upper bound (no sanctioned spelling, ABA-20); when an upper-bound spelling exists, ABA-21 pins vodka valid_before as strict '<' on the effective upper bound.
- Source's and{} conjunction structure has no locked form (boolean combinations unattested, ABA-20); rendered as independent REQUIRE/REJECT control flow instead.
- Source requires inline datums on spent input and continuing output (:54, :67); the DIM constrains presence+decode only, not inline-vs-hashed — residual difference, no acceptance impact (artifact accepts nothing).
- Owner-signature leg hoisted from per-arm conjunction to one REQUIRE before SELECT CASE — mirrors the source's own ordering (owner_signed at :70 precedes the when), disclosed as structural choice, not an acceptance change.
- Net acceptance relation: strictly stronger than the source — the artifact rejects every spend; the source accepts owner-signed transitions satisfying the continuing-output constraints (stated in the artifact banner per ABA-22).
- Posture: reject-all (ABA-22 rung b plus permitted reject-all); each arm's inexpressible remainder fails closed with a distinct quoted REJECT; CASE ELSE kept for explicit totality (unreachable in the source's total three-variant match).
- USES IdentityDatumV1 is a campaign datum-module stand-in (no schema products resolve at this base); shape note mirrors source datum :20-28.
- Source Aiken tests (identity.ak:114-202) not translated — test drivers, not on-chain policy (campaign scope).

Lane uncertainties for the reviewer: Parse gate NOT run: the work order forbids running parsers/builds (controller verifies), so accepted-pending-route evidence (A5/A6) is not reproduced by this lane; per the style guide the pre-lock route rejects the locked TARGET spelling. USES IdentityDatumV1 is a campaign datum-module stand-in — no schema products resolve at this base (same premise the CU-094 reviewer verified by grep for its module); the controller owns the schema registry. The source additionally requires INLINE datums on the spent input and continuing output (:54, :67); the DIM requires presence+decode but cannot distinguish inline from hashed — disclosed, no acceptance impact since the artifact rejects every spend. Reviewer token left 'queued' per ABA-24(1); review provider per current CLAUDE.md substitution law.


- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-013-cardano-foundation-template-decentralize.abas:75:26 (ledger diagnostic; r29 B4 record).

## karda

- Redeemer dispatch (TransferOwner/AddDelegate/RemoveDelegate) dropped: no redeemer reaches the locked policy (KRD-15(4)) -- all three Action arms untranslated.
- new_state decode (continuing-output address filter :57-58, exactly-one count :62, output inline-datum decode :63-68) inexpressible: ledger traversal views outside the locked contract (KRD-15(5),(6)).
- Three input_value == output_value value-conservation legs (:80, :96, :108) inexpressible -- no value views on the locked surface (KRD-15(5)).
- valid_before(validity_range, expires) (:94) inexpressible: needs the redeemer's expires and an effective upper-bound view; only tx[`validity;`from] is documented (KRD-06); KRD-16 strict reading recorded but unspellable.
- has_delegate membership and the +/-1 length-delta legs (:36-38, :92, :106) inexpressible -- they compute over the unreachable new state.
- Posture KRD-17(b) fail-closed: policy body is 0b, rejects every transaction; net acceptance strictly stronger than source (source accepts owner-signed well-formed owner-only transitions; artifact accepts nothing).
- Owner-signature leg is expressible ((datum`owner) in tx`signatories, KRD-10) but not used as an accept path: alone it would be fail-open, accepting arbitrary new_state.
- Datum module: delegates List<Delegate>{key, expires} (:20-28) has no attested constrType spelling -- module owns the structure; capability gap recorded (KRD-14/KRD-15), no invented type.
- Two mocktail tests and cocktail/mocktail helpers (:9-13, :116-202) are host-side Aiken scaffolding with no locked-surface counterpart.
- Syntax route not run: `dune exec karda -- check` prohibited for this lane; artifact verifies per A6 accepted-pending-route at the wave integration gate.

Lane uncertainties for the reviewer: IdentityDatumV1 is referenced, not authored -- resolved from the installed module set per the CU-033/CU-039/CU-152 accepted precedent; no module file was written (none exists in-repo for any unit). How constrType would spell List<Delegate> is unresolved: the header documents the module as owning that structure rather than inventing a spelling; a reviewer may prefer a flattened field list. Whether `expires` is documented POSIXTime vs Int is presentation-only (field never read; POSIX-ms expiry stated). Reviewer stays `queued`; senior review pending. Syntax route NOT run: `dune exec karda -- check` is prohibited for this lane, and the style guide's verification note records the base route rejects locked forms anyway -- verification is A6 accepted-pending-route at the wave integration gate, controller-owned.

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
## r31 recorded-gap appendix (lane 90 r31 batch-07)

Owner-only identity transitions with delegate-list and value legs: value battery CU-013-cardano-foundation-template-decentralize.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `IdentityTransitionPreserved` at
check/compile (default and -O1) with no artifact shipped (battery
CU-013-cardano-foundation-template-decentralize.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
