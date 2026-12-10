# LIMITATIONS — CU-088-linked-list

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Mint-side structural helpers (init 519, deinit 575, insert_ascending 648, insert_descending 676, append_unordered 720, prepend_unordered 829, remove 913, fold_from_root 1067) not rendered: paired minting policy at a different ScriptInfo constructor (LD-C3); the structural arm is deliberately only the source's spend-side gate (source 36-40).
- Exact-input scanners (validate_singular_authentic_input 1552, validate_dual_authentic_inputs 1627, whole ledger-order folds) inexpressible (CBL-25 list-length gap); inputs slot carried FILLER; census/sum probes are address-keyed proxies — stricter on non-list UTxOs at the credential, blind to list assets at other credentials.
- Higher-order reader architecture (ElementEval/RootEval/NodeEval, run_*_with 219-237/407-443) inexpressible (CBL-25 user functions); wiring constants pinned as CBL-41 SCRIPT-PARAMETERS from the CU-088-*.params.json sidecar (Stage-A instance LIST-SCRIPT H88/LIST-POLICY POLICY_P/ROOT-KEY RK88; Wave-3f re-expression).
- Node-namespace legs (bytearray.take/drop prefix membership 1296-1298, node-key derivations) unverifiable — asset names unreadable on this surface; Node branch renders role + link preservation only.
- Asset-name equality element<->continuation (1268) proxied by (policy, root-key) custody sums on the Root branch; unverifiable for nodes.
- Full-address equality including staking credential (1969) unverifiable: probes match the payment credential only (CU-053 disclosure).
- Singleton value-authentication legs on input (1249-1252) and continuation output (1261-1264): exactly ADA + one policy NFT and reference-script rejection (1484, doc 59-61) have no probe; inline-datum leg enforced fail-closed by read probes; root branch pins the root-key quantity at 1.
- Application callbacks (root_validator 523/578, additional_validations 653/918/1072/1223) and the Lovelace/data transitions they police not restated (CBL-25 parameterized subroutines); library imposes no delta policy (169-177).
- one_to_one output-index selection (1217-1218) replaced by census==1 first-at-script pinning: stronger (multi-update txs with several list outputs at the credential reject) and not generalizable.
- Element decode level (W4 r1 review F-1): SPENDING-DATUM is the Maybe Datum of SpendingScript (Just = Constr 0 [Element] | Nothing = Constr 1 []); the update arm matches at the wrapper level, CU-213 peel style — WHEN CONSTR 0 binds Just's single payload (the Element envelope Constr 0 [ElementData, Link]) and the two fields are peeled with data-constr-field-data inside the arm. Nothing, a missing datum, or any other shape falls to WHEN OTHER and rejects. (The reviewer's alternative — the CU-017/CU-048 OPTIONAL rendering with an IS NOT OMITTED guard — was sanctioned but not taken.)
- Redeemer shape AddOrRemove=Constr 0 [] | UpdateData=Constr 1 [] is an artifact instantiation; source helpers take no redeemer.
- get_*_info readers (1343/1396/1425) not restated (conveniences, no fixed policy beyond rendered legs); linked_list/advanced module out of row scope; root/node namespace disjointness (50-52, 88-92) inherited as a soft deployment precondition as in source.
- Net acceptance (CBL-28): parameters pinned -> exact on rendered fixed legs (both spend arms accept well-formed transactions; 4-row Stage-A battery), weaker on the gaps above (staking-credential divergence proven by the staking-divergence gap row), stronger on census pinning (multi-update txs reject).
- Wave-3f Stage-A (PARTIAL, executed default and -O1, approved pluc): the 4-row battery passes on both levels (uplc shas in VERIFICATION.md): no-mint-update and add-step ACCEPT with the pinned instance, staking-divergence ACCEPTs where the source rejects (recorded gap row), minting-purpose rejects. INSPECT `OF` operand finding (probed): `OF LIST-POLICY` (the DATA sidecar param) is the working spelling — `OF <PIC X WS identifier>` faults at runtime ("Type mismatch: Expected data constant"; V1 probe), so the pre-3f `OF WS-LIST-POLICY` shape never executed past the census (it rejected every row, masking the downstream legs). EVALUATE MATCHING inside a PERFORMed paragraph executes as in accepted pilot artifact CU-017.

Lane uncertainties for the reviewer: Redeemer shape is an artifact instantiation (source helpers take no redeemer; usage guideline 33-35 mandates the two-branch split) — a reviewer may prefer a different shape. one_to_one's output-index selection is replaced by census==1 first-at-script pinning (disclosed stronger); dropping the census instead would be weaker — a review call. Root/Node Constr tags follow Aiken declaration order and Some/None follow the Phase 8 wire facts; not re-derived from a corpus twin. The staking-divergence gap row is the only constructible fail-open divergence exercised; node-namespace and singleton-value legs have no constructible wire divergence on this surface and stay prose-only.


## pascard
- Lane l88 r27 (batch C5, verified centrally):
- RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22
  bare-accept shell was fail-OPEN at consumer level: it accepted spends with
  no list-policy mint and spends minting under a foreign policy only, both
  rejected by the spend-side tokens check (linked-list.ak:1197) —
  value-proven by
  r27 battery CU-088.prefail (reject rows mismatch at -O1: retired form accepted,
  consumer rejects).
- Every leg is inexpressible: mint inspection (is_only_mint_under_policy, [CAP:MINT] [CAP:VALUE-SUM] [CAP:LOOPS] [CAP:INPUT-ENUM]
  !(assets.tokens(tx_mint, policy) |> dict.is_empty) :1197) needs Value
  operations with invented accessors barred (PAS-11, PAS-15(12)); the input
  scanners' list.foldr walks, take/drop and dict reads need loops and
  collection access (PAS-15(6)) with no transaction accessor; asset-name,
  address/key equality, byte-array ordering, take/drop/length/concat, and
  negation sit outside the operator surface (the '=' comparison form ships,
  CU-058 precedent, but the credential/hash vocabulary and byte-string
  operators feeding it are absent here [CAP:HASH-BLAKE] [CAP:CONCAT],
  PAS-15(11)); credential/Script-hash equality reads address internals no
  form reaches; the generic Element/linked types and callbacks are
  undeclarable (PAS-04, PAS-15(3)/(7)/(8)/(10)).
- Honest guard: require(ListPolicyMintOrBurn(ctx.TxInfo, ctx.Redeemer))
  spells the spend-side gate — some mint/burn exists under the list policy
  (spend_for_adding_or_removing_an_element, linked-list.ak:1193-1197; the
  structural proof lives in the paired minting policy). ListPolicyMintOrBurn
  has no surface predicate, so check/compile refuse located [PASC-EP-E008]
  naming it (policy id, root key and prefixes are parameters, none
  fabricated, A7).
- Net acceptance relation vs the source module: neither stronger nor weaker
  (the module defines no acceptance relation of its own); strictly weaker
  against any consumer spend script or minting policy built on these helpers.
  The recorded cost is the structural check's liveness. Review sets the
  posture (PAS-19).

- PAS-15(1): without a library/module form — 13 exported helpers plus internal scanners render as one bare-accept entry program; helper boundaries unrepresentable (CU-085 subject choice, PAS-20).
- PAS-15(7): helper functions and all higher-order callbacks (root_validator, additional_validations, ElementEval/RootEval/NodeEval reader aliases, the six *Validation callback types) stay unwritten.
- PAS-04/PAS-15(3)/(10): generic Element<root_data,node_data>/ElementData Root-Node variants and GenericElement aliases undeclarable; no datum record declared (payload generic, link Option — no expressible scalar field). [CAP:DATUM-NESTED]
- PAS-15(8): Link = Option<NodeKey> successor pointers inexpressible; the link-preservation/splice discipline of every structural operation renders nowhere. [CAP:DATUM-NESTED]
- PAS-15(6): scanners' list.foldr walks, take/drop, dict reads and the exact-one/exact-two authentic-input claims inexpressible; no evidenced accessor exposes tx inputs/outputs/mint value [CAP:LOOPS] [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM].
- PAS-15(12)+PAS-11: mint inspection (is_only_mint_under_policy quantities +1/-1) and the spend-gate non-empty-mint check (assets.tokens |> dict.is_empty) inexpressible; invented mint accessors barred.
- PAS-15(11): equality on asset names/addresses/data, byte-array ordering in key_fits_between, bytearray.take/drop/length/concat, and negation outside the operator surface (only >= evidenced).
- Address{payment_credential} destructuring, Credential/Script-hash equality, and builtin.un_map_data/un_b_data/i_data decoders stay outside the evidenced surface forms.
- init's nonce_validated one-time-authorization parameter has no expressible form and no datum-field landing place; not fabricated (A7).
- No policy id, root key, node prefix, or namespace-disjointness literals exist in the source (all parameters) — none fabricated; PAS-21(3) relocation has no landing place.
- Posture: bare accept, documented fail-open (PAS-19(c)) — strictly weaker (strict superset) vs any consumer spend script/minting policy; neither stronger nor weaker vs the module itself; recorded deviation, not a silence.
- Purpose: the artifact carries a clauseless shell 1 (CU-085 rationale); header token spending/minting discloses the source's spend/mint split — purpose swap never.
- singular_utxo_indexer dependency (:102) is CU-087's unit, outside the pinned source path — not translated here.
- Parse gate not run (lane-forbidden); shell 1 is route-register per PAS-17(1) and expected to parse — controller verifies.

Lane uncertainties for the reviewer: Purpose token: I recorded 'spending/minting' (census-established combined token, CU-061 precedent) with CU-085's clauseless-library treatment, because the module's exports span both consumer purposes by its own design; a reviewer could prefer CU-085's plain 'none' or CU-084's 'spending' (its two spend-side helpers) — the header states the full rationale. CU-085/CU-087 are same-wave W4 siblings (reviewer queued), not accepted prior-wave artifacts; where this artifact goes beyond accepted W1/pilot precedent (CU-084/086/061) it follows CU-085's written rationale, which itself cites the accepted units. Parse gate not run (lanes are forbidden to run parsers; controller verifies): shell 1 is a route-register shell expected to parse per the style guide's parse-gate note.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-088-linked-list agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-088-linked-list.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2107] at CU-088-linked-list.abas:21:5 ('SPENDING' is not a statement: assign with 'SPENDING = expr' or invoke a SUB with CALL SPENDING(...)).
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-08-redeemer-field.abas (ABA-08), ABA-08-redeemer-key-view.abas (ABA-08), ABA-13-foreach-ok.abas (ABA-13), ABA-16-const-bytes.abas (ABA-16), ABA-20-function-helper.abas (ABA-20), ABA-20-function-ok.abas (ABA-20), ABA-20-minting-own.abas (ABA-20), ABA-21-validity-end-fence.abas (ABA-21).

## karda

- Wave 3f (PARTIAL, 2026-12-09): the library declares no validator (2022 lines, ~15 public helpers), so the verdict oracle is the pin's own example instance, validators/examples/linked-list.ak: one multi-purpose validator parameterized by the init nonce out-ref (:65), its list NFT policy equal to its own script hash, `root_key` empty and the node prefix NODE. Rendered as `PlutusV3.dispatch[PlutusV3.spending[SR; spendLogic]; PlutusV3.minting[MR; mintLogic]]` with the nonce as a `PlutusV3.param[`data]` from the `--params` sidecar r36-batteries/CU-088-linked-list.params.json; the Element datum (linked-list.ak:460-478), the redeemers (:45-60) are strict `PlutusV3.constr`/`variant`/`option` codecs; every other purpose rejects (else, :220-222).
- Rendered legs: spend PermitListStateTransition (:150-170) with spend_for_adding_or_removing_an_element (linked-list.ak:1193-1199: a token entry under the policy exists in `tx.mint.pol`); spend UpdateRootData (:172-216) with spend_for_updating_elements_data (linked-list.ak:1216-1318: the double-satisfaction guard :1237, the singular one_to_one out-ref and index expects, the authentic-element reads of internal.ak:29-55 and utils.ak:93-110 stated with nested `PlutusV3.mapFold` probes over the decoded value map, no reference script on the continuation :1484, address/NFT/link preserved :1267-1269, Root stays Root under the empty root key :1275-1278, version + 1, lovelace non-decreasing, and a Node update fails the callback's None check); mint Init (:68-102) with init (linked-list.ak:519-559) and is_only_mint_under_policy (internal.ak:66-86): nonce consumed, the selected output an authentic singleton at the own credential with Root datum {version 0, link None}, exactly the root NFT minted under the policy.
- Surface hole and unstated legs (disclosed, fail-closed): the InsertAscending mint arm (:104-137) runs insert_ascending (linked-list.ak:648-664) through insert_ordered and common_insertion_validations (:1808-2020) over the stateful single-anchor fold validate_singular_authentic_input (:1552-1620: a foldr with a found-state accumulator that also rejects a second singleton list input) plus the neighbour-key ordering (internal.ak:96-117); it is not stated, so an InsertAscending mint rejects where the instance accepts a valid insertion (the two diff-insert-ascending rows are disclosed DIFFs, expect = original accept, artifact = reject). No missing construct is claimed for it: the fold could be stated with the available forms and was left out for scope. insert_descending, append_unordered, prepend_unordered, remove, fold_from_root, deinit, get_*_element_info, the nested and advanced modules are not instantiated by the example and are not rendered.
- The authentic-element value probe checks the ADA policy is present once with a non-empty inner map, and reads the lovelace with `PlutusV3.valueLovelace` (the quantity under the empty name), where utils.ak:101-103 takes the head of the ADA inner map; the two agree on every canonical ledger value.
- Net acceptance relation: 54-row original-shaped battery, 11 original accepts, 43 original rejects, 52 MATCH + 2 disclosed DIFFs. Claim: PARTIAL.

## cardalog

- Wave 3f open-world re-expression (PARTIAL): the structural spend gate spend_for_adding_or_removing_an_element (linked-list.ak:1193-1198) is rendered as a spending consumer: it accepts exactly when the list policy's token map in the mint field is non-empty; list_nft_policy_id is a sidecar param. 9-row battery (5 accept / 4 reject), all matched live at default and -O1.
- Not rendered: spend_for_updating_elements_data (:1216-1314: singular_utxo_indexer.one_to_one pairing, the internal authenticate_element_utxo_and_get_info helpers, the node-key namespace slice compare and the additional_validations callback), the mint-side helpers (init, deinit, insert_*, append_unordered, prepend_unordered, remove, fold_from_root) and the readers and scanners. The internal helper modules are not part of the pinned file, so their semantics are not pinned.
- The gate is not a standalone structural proof (:1169-1182); the paired minting policy proves the list transition. The spent Element datum and the redeemer are unread, other purposes reject.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- (retired form, superseded w3f) this earlier karda record described the retired surface and is withdrawn; see the `## karda` section above.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #3,#8: higher-order reader architecture (ElementEval/RootEval/NodeEval) inexpressible; application callbacks not restated (CBL-25).
  - pascard #2,#9: helper functions and all higher-order callbacks inexpressible (PAS-15(7)); nonce_validated one-time-authorization parameter.
  - adabasic #4: root_validator/additional_validations and reader types unrepresentable (ABA-20).
  - karda #8,#11: callbacks/reader aliases/finalizers kept as contract (no function-valued parameters); nonce_validated leg not rendered.
  - cardalog #9: higher-order callbacks and reader closures, no Horn spelling (CLG-15).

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
  - karda — the KRD-08 fused reductions — a callback-driven fold re-derives as fused `+/`/`&/` reductions over an explicit vector (q lambdas as local binders only, KRD-15); where the walked collection itself needs an unsanctioned TxInfo view, the leg stays contract comments (KRD-17 posture ladder).
  - cardalog — clause-based helpers — one ground clause per case under the export_validator/1 entry (CLG-03/CLG-08/CLG-09); no meta-call, no closure forms (CLG-15).

The karda row's ledger note is refreshed via R4P3-dispositions.json (controller applies). nonce_validated is a caller-supplied Bool — one-time authorization passed as a function-domain argument, the dossier's named (b) subject for this unit.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=2/2 rejects=2/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-088-linked-list_battery.py.
- Disclosure: Accept-all shell; callbacks-true disclosed; superset over gated library documented (2 disclosed rows).

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=6 accepts=0/2 rejects=4/4 dflt_o1_agree=True.
- Rewrite: both spend gates are dropped (no linked_list/1 clause, CLG-17(b) reject-all) — the structural token-map check (:1193-1198), the update continuation and callback checks (:1216-1314), and the input-scan/authentication bodies are all inexpressible (no locked-surface relation reaches inputs, outputs, the mint field, or higher-order callbacks), and the r31 subset clause accepted 2 rows the source rejects (rows 3-4). Rows 1-2 (source ACCEPT under the disclosed always-true callback instantiation) are disclosed under-accepts; rows 3-6 reject on both sides.
