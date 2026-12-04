# LIMITATIONS — CU-108-opshin-example-nft-minting-policy

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Token-name derivation (source:5-7,24-26) ref.id + bytes([ref.idx]) has no locked-surface spelling - CALL registry has cons-bytestring (prepend) but no bytestring append or slice (src/cps/transform.ml dispatch table); name-match leg not restated. — R4BS sharpening (2026-10-13, lane R4BS): the CALL-table reading is correct (transform.ml carries cons-bytestring + the bitwise family + conversions, no append/slice rows), but the FUNCTION catalogue carries the sanctioned spellings — APPEND-BYTES / SLICE-BYTES / INDEX-BYTES / INTEGER-TO-BYTES (GRAMMAR §6; transform_expr.ml; attested in accepted CU-057/CU-213) — so 'no locked-surface spelling' was stale. The derivation leg still needs the initial-spend input membership (INSPECT TALLYING projects input outRefs only for SELECT UTXO-REFERENCE constants; the seed is redeemer-supplied — bullet below); the artifact already uses MINTING-POLICY-OF and SCRIPT-PURPOSE. MINTING, so no minting-host form is missing (fix round 1 wording corrected in fix round 2). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Minted quantity == 1 (source:23) inexpressible: value-of-mint-asset takes a name operand and the single minted name cannot be enumerated (CU-023/CU-040/CU-020 recorded gap class); only the single-name census is spelled.
- Initial-spend membership (source:28-30) inexpressible: INSPECT TALLYING projects input outRefs only for SELECT UTXO-REFERENCE constants (src/cps/transform_validate.ml project_input_ref); the seed is redeemer-supplied - not restated.
- derive_nft_name helper not inlined: no user-defined FUNCTION/parameterized subroutine on the locked surface (CBL-25); its idx<256 assert IS spelled as guard 1.
- Guard-order deviation: idx<256 checked before the mint census; source evaluates it during derivation - both reject, only the diagnostic order differs.
- Source reason-literal 'Minted ore than one NFT name' (typo 'ore') rendered as campaign-style distinct uppercase literals; message text is not policy.
- Net acceptance relation (CBL-28, also in banner): WEAKER than source - any single-name, any-quantity mint under the policy passes without consuming the redeemer-named input.

Lane uncertainties for the reviewer: Parse/compile not run (lane interlock; controller verifies). Spelling precedents verified in-repo: qualified-OF integer IF (CU-012:299, CU-210:227), ANY ASSET census (CU-201:115-117), typed TxOutRef children (LOCK:33-37). Posture judgment: followed same-wave CU-020's CBL-28(a) treatment of the identical three gap classes (its banner cites the same project_input_ref finding) instead of a CBL-28(b) fail-closed tail; a senior reviewer may prefer fail-closed since accepting without the three legs authorizes unverified minting - the weaker net relation is disclosed either way. The idx<256 guard runs before the census; the source evaluates it during derivation - both orders reject, only the diagnostic differs. Other-language files in the unit dir are sibling lanes' artifacts; untouched.

## pascard
- Lane l88 r27 (batch C6, verified centrally):
- RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. fail-open singleton guard: the corpus body keeps only MintsExactlyOne and drops the minted-name == derive(initial_spend) pin plus the spent-ref check (nft_minting_policy.py:17-29) -- a wrong-named or unanchored +1 mint the source rejects is accepted; the unit refuses instead of shipping the divergent corpus form.
- initial_spend: TxOutRef redeemer operand (:17) has no surface form (PAS-13 predicate-only redeemer; no TxOutRef nominal type PAS-15(10)); the redeemer IS the source's spent-ref value, so the honest gate consumes it with no placeholder invented.
- derive_nft_name ref.id ++ bytes([ref.idx]) with idx < 256 (:5-7) inexpressible -- no function declarations (PAS-15(7)), no byte concatenation or arithmetic [CAP:CONCAT] [CAP:ARITH] (PAS-15(11)).
- minted-name == derived-name equality (:24-26) dropped -- no computed-byte-string comparison form. [CAP:CONCAT]
- no datum exists on a minting endpoint to relocate the redeemer parameter to (PAS-21(3)); nothing fabricated.
- Honest guard: require(MintedNameMatchesSpentRef(ctx.TxInfo, ctx.Redeemer)) after MintsExactlyOne spells the source's name-derivation-plus-spent check (:17-29).
- parse stays exit 0 (route-sweep compatibility); no artifact is written by check or compile.
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- Redeemer initial_spend TxOutRef redeemer (nft_minting_policy.py:17). Operand binds without a consuming predicate (PAS-13 predicate-only redeemer; TxOutRef stays outside the PAS-15(10) nominal-type register); unconsumed - acceptance identical for every redeemer value.
- No datum exists on a minting endpoint to relocate the redeemer parameter to (PAS-21(3)); nothing fabricated.
- derive_nft_name (:5-7): ref.id + bytes([ref.idx]) with assert idx < 256 untranslatable - no function declarations (PAS-15(7)), no byte concatenation or arithmetic (PAS-15(11)). [CAP:CONCAT] [CAP:ARITH]
- Minted-name == derived-name equality (:24-26) dropped - no computed-byte-string comparison form on the surface. [CAP:CONCAT]
- Spent-anchor leg (:28-30) dropped: AuthoritySpent accepts only a frozen compile-time (tx_id, index) literal (v2_teaching_core.ml:209; residual_sc_fragment.ml:1905-1921); reusing it would pin a concrete anchor the source never pins (the CU-104 objection).
- Net acceptance relation vs source: weaker - every source-accepted mint passes; source-rejected mints whose token name is not the derived anchor name or whose anchor UTxO is not spent also pass; no leg stronger (PAS-19). [CAP:MINT] [CAP:INPUT-ENUM]
- isinstance-Minting-or-assert-False leg (:11-15) rendered structurally by `purpose minting`; message-less, since rejection rides on the structural purpose check (PAS-15(4)).
- All five source failure messages dropped: 'Invalid purpose'; 'Minted ore than one NFT name' [sic]; 'Minted one NFT'; 'Minted NFT name does not match derived name'; 'Initial spent is not spent' (PAS-15(4)).
- Intentional deviation: `require Context.Tx.MintsExactlyOne();` emitted as an exact rendering of :18-23, so the r27 artifact was not bare-accept like sibling CU-104; the dropped legs made it weaker, never stronger.
- Parse gate not run (forbidden for this lane): `dune exec pascard -- parse <file>` left to the controller; reported as not run.

Lane uncertainties for the reviewer: Parse gate `dune exec pascard -- parse` NOT run (this lane is forbidden to run parsers/compilers; controller verifies). Shell: the lane authored a plutus v3-pragma variant of this program; the controller r1 gate normalized it to the canonical minting shell (program / params Context / purpose minting / begin — the CU-020/CU-137 arrangement), which now route-parses clean; the lane's require line is unchanged. Recorded in VERIFICATION.md and the coverage controller_fix. One judgment call: I emitted `MintsExactlyOne()` rather than CU-104's bare accept because its enrolled backend semantics equal the source's :18-23 legs exactly (contrast CU-084's header, which non-reuses the same guards where source semantics diverge) - senior review adjudicates. Source failure messages quoted verbatim in the header with [sic] for the 'ore than one' typo. Phase 8 authority read via HTML-to-text extraction; purpose-preservation and ScriptContext wire-fact passages read in full, boilerplate/CSS portions not line-read.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked `as` conversions, constr dispatch in source arm order). Preserved checks: accept-all (zero preserved). Verdict battery pairs-5.json CU-108 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 10 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2218] at line 60 of the .abas. Needs source guard per the in-body RECORDED GAP comment.
- Diagnostic-vs-capability: the [ABAS-E2218] diagnostic names the missing capability MintEntryCount (the exactly-one-token-name mint census); the gap is the one-shot UTxO-bound NFT mint gate per the in-body comment.
- Purpose: source is MINTING; MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm, so the file is an unreached record, not a deployable policy (check refuses; the unit ships nothing); nothing is accepted, rejected, or fail-closed by it (reject-all note, ABA-22).
- Mint leg (exactly one token-name entry under own_symbol) inexpressible: own-policy exact pins spell (probe ABA-20-minting-own.abas) but the single-entry census, map indexing by policy id, and length/iteration do not.
- Amount==1 leg inexpressible: no minted-quantity comparison. — R4MV (2026-10-13): superseded as a gap — MINTS_ASSET_EXACTLY(Policy, TokenName, Quantity) (ABA-37) states the equality (and an exact -1 burn); the unit's standing residual is the sibling census leg (exactly one token-name entry under own_symbol), which needs an adabasic per-policy mint census form — the named residual this record leaves for a future wave.
- Name-derivation leg inexpressible: derive_nft_name needs helper functions, TxOutRef field projection (ref.id, ref.idx), bytestring concatenation, and index-to-byte construction - all unsanctioned (ABA-20); the ref.idx < 256 guard and 'Invalid purpose' assert are subsumed by the reject-all.
- One-shot spend leg (initial_spend equals some input's out_ref) inexpressible: no transaction-input access, scan, or TxOutRef equality. (probe ABA-08-ctx-inputs.abas)
- Redeemer (raw TxOutRef) unbound: only LD-A4's variant SELECT CASE REDEEMER is sanctioned; not relocated into a datum because using it would still need the missing mint, input, and bytestring machinery (ABA-24(3), CU-104 pattern).
- No USES/DIM: the source defines no datum schema (redeemer-only policy).
- REJECT message text is campaign-authored, not a source string; source assert messages are recorded descriptively in the comment block.
- Parse route (dune exec adabasic -- parse) NOT run per ask (controller verifies); conformance is by checklist against fixture/authority forms.

Lane uncertainties for the reviewer: Posture and layout follow same-repo same-wave precedent CU-104 (.abas, untracked in git, so its review outcome is not visible to me) and pilot CU-201 (.abas): single REJECT for a single-body policy, comment block inside the validator, header immediately before CONTRACT. Cosmetic divergence exists among siblings: CU-095 places its record block above CONTRACT and CU-201/CU-095 have a blank line after the header. Parse route not run: the ask forbids running any parser/compiler (controller verifies), and per the style guide the pre-lock route rejects locked-surface artifacts anyway (A5/A6 accepted-pending-route). The source's typo 'Minted ore than one NFT name' is described rather than quoted; not load-bearing.

## karda

- A minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired): the source's minting-endpoint logic stays unstated (recorded gap stands); no entry is registered and nothing is exported (KRD-17 no-export posture, CU-084/CU-201 disposition) — open improvement (R3-MK report §5: the tx mint view and the own-policy hash are now hostable; per-input out_ref access, redeemer access, TxOutRef equality and byte construction still block), not pursued in this lane.
- Net acceptance relation: the artifact admits NO transaction - strictly stronger than the source, which admits exactly the one-shot mint transaction shape.
- Purpose preserved as minting; a spendingValidator registration was rejected as a purpose swap (source asserts Minting and assert False on every other purpose, lines 12-15).
- All five policy decisions kept as contract-not-code comments (PURPOSE, MINT-SHAPE, NAME-DERIVATION, ONE-SHOT, redeemer-as-TxOutRef); no weaker surrogate lambda written (CU-201 precedent).
- tx.mint, tx.inputs/per-input out_ref, script purpose/current policy hash, and redeemer inspection are unsanctioned views (KRD-15(6), KRD-06); only documented views like tx[`validity;`from] exist.
- derive_nft_name's byte-array construction bytes([ref.idx]) and concatenation ref.id + ... (lines 5-7) are unattested on the surface; byte-array/identity literals have no frozen spelling (KRD-12, KRD-15(1)). — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); indexing (bytes[`at]), binary decode (bytes[`int]) and concat (bytes[`concat]) landed, but at and int return an Integer, so the integer-to-single-byte construction bytes([ref.idx]) needs is still missing (bytes[`concat(x;bytes[`at(y;0)])] refuses KARD-E2833: argument 2 of bytes[`concat(…)] is Integer; bytes[`fromint(...)] refuses KARD-E2801 unknown byte view) — the round-1 wording "construction/concatenation landed" is corrected in fix round 3 (2026-10-13); the per-input out_ref access (tx`inputs refuses KARD-E2827) and the string-literal-only mint view still block; the minting host is live (mintingValidator[BankDatumV1.BankDatum; p] checks green) and is not a blocker — the "minting host still blocks" wording of fix round 1 was wrong and is corrected here. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- TxOutRef field access (.id/.idx) and TxOutRef equality (lines 28-30) are unattested on the locked surface.
- No parameter relocation applies (KRD-19(3)): the source takes no validator parameter to relocate, so no amount==1 helper over relocated parameters was fabricated.
- Syntax check NOT run - prohibited by this ask (no parsers/compilers; controller verifies); A6 accepted-pending-route applies at the integration gate.
- Source assert-message typo 'Minted ore than one NFT name' (line 19) preserved verbatim in the MINT-SHAPE comment.

Lane uncertainties for the reviewer: Disposition rests on the Phase 8 frozen extension list and the CU-084/CU-201 pilot precedents; a minting combinator is sanctioned since KRD-27 (R3-MK lane, merged 2026-10-08), so translating the four contract comments into require guards is an open improvement (not done in this lane). minted_names[0] is read as 'the single mint-map entry' (len==1 asserted first, so Python dict ordering is not semantic). No syntax route was run: the ask forbids running parsers/compilers (controller verifies), and the style guide's verification note records the base-commit route rejects locked forms regardless (A6 accepted-pending-route at the integration gate).

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-108-karda)

- Locked rewrite landed: the mintingValidator combinator over GiftDatumV1.GiftDatum (the minting ScriptInfo's Constr-0 shape; field 0 = the context-derived own policy id; R3 purpose blocker retired). PURPOSE is stated as code. The module is refused at the NAME-DERIVATION redeemer read: the [tx;policy] channel is redeemer-blind, so `karda check` exits 1 with the located `KARD-E2821 line 82 ... unknown name `redeemer`` (the recorded-gap note's named refusal). The recorded gap stays a gap; nothing is fabricated.
- MINT-SHAPE single-name census is stated as code (checks clean); the quantity leg has no name to key it by until the derivation lands. NAME-DERIVATION's payload projection to bytes and ONE-SHOT's per-input out_ref comparison ride unchecked behind the refusal (under anyValidator ctx`redeemer is readable with constrTag green, but the projection fails emission and the script info must be narrowed first). No weaker surrogate.

## cardalog

- Whole policy inexpressible on the locked surface: minting-purpose narrowing (would-be minting_script/1) unattested — the purpose gate is not spelled; purpose preserved as metadata only (CLG-15, CLG-17 rung (b)).
- Redeemer is policy-bearing TxOutRef payload (source line 17); redeemer-pattern clause heads unattested — initial_spend cannot bind (CLG-15).
- TxInfo mint field (field 4) and its per-policy token entries (source line 18) expose no locked relation — len==1 (line 19) and amount==1 (line 23) checks unexpressible; count/2 is pre-lock only (CLG-11). — R4MV (2026-10-13): superseded as a gap at the checked level — mint_policy_asset_count(P, 1) (CLG-29, the per-policy mint census) states len==1 and tx_mint_asset(P, T, Q), Q = 1 states amount==1; the family's accepted-pending-route (A6) status is unchanged.
- Token-name derivation ref.id + bytes([ref.idx]) with the idx<256 bound (source lines 5-7) needs byte concatenation and integer-to-byte conversion — no construct exists on the surface.
- Provenance-consumption check initial_spend ∈ inputs' out_ref (source lines 28-30) unexpressible; pre-lock FC04 authority_spent/2 has no locked counterpart and no dead fact was fabricated (CLG-10).
- Posture is reject-all (export_validator with no clause): net acceptance relation strictly stronger than the source — stated in the artifact header per CLG-17; the source conditionally accepts, the artifact never accepts.
- accepted-pending-route per A6: not compiled or checked by any route (ask forbids running builds/parsers); the controller owns route verification and no semantic-equivalence claim is made.
- assert diagnostic strings (source lines 19/23 typo 'ore', lines 15/26/30) are off-chain error text with no on-chain counterpart; the source typo is quoted in the header, not carried as code.
- Scope note: unrelated modified files visible in the shared worktree (lode/, src/blaster_model_internal.ml, test/test_blaster_theorem.ml) are not this lane's writes — this lane's footprint is exactly the one artifact file.

Lane uncertainties for the reviewer: Provenance: I ran shasum -a 256 on the local source this session; output equals the pinned hash. I ran no parser/compiler/check route (the ask forbids it; the controller verifies), so locked-surface legality is argued from the style guide, the locked fixture, the Phase 8 authority, and sibling precedents read this session (CU-104, CU-112, CU-201, CU-084, CU-095 cardalog headers) — not machine-checked. Posture: binding CLG-17 rung (b) reject-all follows CU-104/CU-095; CU-201's pre-CLG-17 fail-open _ScriptInfo posture was rejected with reasons recorded in the header — a reviewer preferring that reading for one-shot-mint rows is a posture call above this lane. opshin's ref.id byte-width is taken from the source's own typing; I did not read opshin/prelude.py.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (updated): the minting purpose has its combinator (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); of its legs the tx mint view and the own-policy-hash discrimination are now hostable (R3-MK report §5) while per-input out_ref access, redeemer access, TxOutRef equality and byte-array construction/concatenation stay unsanctioned (KRD-12). Unblocks at the traversal/redeemer/byte legs (the R3-purposes half retired with KRD-27). R4-P2 parameterization finding: none — the unit's census bullet records that the source takes NO validator parameter to relocate ('no parameter relocation applies'), so there is no parameterization subject for the KRD-29 channel on this row; the refusal is wholly the purpose/view class above.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #4: derive_nft_name not inlined: no user-defined FUNCTION/parameterized subroutine (CBL-25).
  - pascard #3: derive_nft_name untranslatable — no function declarations (PAS-15(7)).
  - adabasic #4: derive_nft_name needs helper functions, unsanctioned (ABA-20).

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

  - cabol — inline the callee body as named paragraphs under PERFORM (passes nothing, CBL-25) plus CALL builtin probes for the intrinsic parts (LD-C4 catalogue); what cannot inline records the gap (CBL-26, citing CBL-25).
  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).
  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).

Single-bullet unit at the dossier's mesh (the CBL-25 disclosure — the dossier's named exemplar). The karda cell's derive_nft_name bullet blocks on byte-array construction/identity literals (KRD-12, KRD-15(1)), not the function form — mesh edge disclosed.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.
