# LIMITATIONS — CU-088-linked-list

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Mint-side structural helpers (init 519, deinit 575, insert_ascending 648, insert_descending 676, append_unordered 720, prepend_unordered 829, remove 913, fold_from_root 1067) not rendered: paired minting policy at a different ScriptInfo constructor (LD-C3); the structural arm is deliberately only the source's spend-side gate (source 36-40).
- Exact-input scanners (validate_singular_authentic_input 1552, validate_dual_authentic_inputs 1627, whole ledger-order folds) inexpressible (CBL-25 list-length gap); inputs slot carried FILLER; census/sum probes are address-keyed proxies — stricter on non-list UTxOs at the credential, blind to list assets at other credentials.
- Higher-order reader architecture (ElementEval/RootEval/NodeEval, run_*_with 219-237/407-443) inexpressible (CBL-25 user functions); constants inlined as deployment placeholders.
- Node-namespace legs (bytearray.take/drop prefix membership 1296-1298, node-key derivations) unverifiable — asset names unreadable on this surface; Node branch renders role + link preservation only.
- Asset-name equality element<->continuation (1268) proxied by (policy, root-key) custody sums on the Root branch; unverifiable for nodes.
- Full-address equality including staking credential (1969) unverifiable: probes match the payment credential only (CU-053 disclosure).
- Singleton value-authentication legs on input (1249-1252) and continuation output (1261-1264): exactly ADA + one policy NFT and reference-script rejection (1484, doc 59-61) have no probe; inline-datum leg enforced fail-closed by read probes; root branch pins the root-key quantity at 1.
- Application callbacks (root_validator 523/578, additional_validations 653/918/1072/1223) and the Lovelace/data transitions they police not restated (CBL-25 parameterized subroutines); library imposes no delta policy (169-177).
- one_to_one output-index selection (1217-1218) replaced by census==1 first-at-script pinning: stronger (multi-update txs with several list outputs at the credential reject) and not generalizable.
- Element decode level (W4 r1 review F-1): SPENDING-DATUM is the Maybe Datum of SpendingScript (Just = Constr 0 [Element] | Nothing = Constr 1 []); the update arm matches at the wrapper level, CU-213 peel style — WHEN CONSTR 0 binds Just's single payload (the Element envelope Constr 0 [ElementData, Link]) and the two fields are peeled with data-constr-field-data inside the arm. Nothing, a missing datum, or any other shape falls to WHEN OTHER and rejects. (The reviewer's alternative — the CU-017/CU-048 OPTIONAL rendering with an IS NOT OMITTED guard — was sanctioned but not taken.)
- Redeemer shape AddOrRemove=Constr 0 [] | UpdateData=Constr 1 [] is an artifact instantiation; source helpers take no redeemer.
- get_*_info readers (1343/1396/1425) not restated (conveniences, no fixed policy beyond rendered legs); linked_list/advanced module out of row scope; root/node namespace disjointness (50-52, 88-92) inherited as a soft deployment precondition as in source.
- Net acceptance (CBL-28): placeholders resolved -> exact on rendered fixed legs, weaker on the gaps above, stronger on census pinning; WS-LIST-SCRIPT or WS-ROOT-KEY unresolved -> affected legs reject (fail-closed); only WS-LIST-POLICY unresolved -> structural arm still rejects but node-branch updates lose the no-mint gate.
- Parse/compile not run — prohibited by the work order (controller verifies); locked-surface LINKAGE forms are expected to be rejected by today's pre-lock route per the style guide's A6 caveat.

Lane uncertainties for the reviewer: Redeemer shape is an artifact instantiation (source helpers take no redeemer; usage guideline 33-35 mandates the two-branch split) — a reviewer may prefer a different shape. one_to_one's output-index selection is replaced by census==1 first-at-script pinning (disclosed stronger); dropping the census instead would be weaker — a review call. Root/Node Constr tags follow Aiken declaration order and Some/None follow the Phase 8 wire facts; not re-derived from a corpus twin. INSPECT-on-mint is attested in accepted W3 artifact CU-092 (with `CURRENT-POLICY-ID`); EVALUATE MATCHING inside a PERFORMed paragraph is attested in accepted pilot artifact CU-017; `FOR ANY ASSET OF <WS-identifier>` is a first use — sanctioned by GRAMMAR §5:147's generic `<identifier>`, unattested by any accepted artifact. None are compiler-run here: the work order forbids parse/compile, so route acceptance is unverified (A6 caveat applies to the locked LINKAGE forms).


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

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 34 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is element transitions over tx.inputs/outputs + mint per the header.
- Minting-policy half unrendered: MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm; the source's authentication boundary (init/deinit/insert/remove/fold mint branches) has no endpoint here — spend side rendered, mint side disclosed, no swap.
- Recorded gap (ABA-22(b)): whole policy inexpressible on this surface; the single REJECT sits below the check refusal (unreached; line 34) and the unit ships no artifact, so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it.
- Iteration/fold gap: validate_singular_authentic_input (:1552) and validate_dual_authentic_inputs (:1627) ledger-order scans need general iteration (refuses per probe ABA-13-foreach.abas) and folds (recursion refuses per probe ABA-20-recursion.abas); the bounded paid-to+SUM scan spells (probe ABA-13-foreach-ok.abas) but cannot carry ledger-order scans.
- Named FUNCTIONs spell (probe ABA-20-function-ok.abas) but cannot carry root_validator, additional_validations, info continuations or higher-order callbacks; generic Element<a,b>/ElementEval readers have no spelling.
- Context projections: Ctx.Signers, Ctx.ValidityStart and Ctx.ValidityEnd spell (probe ABA-21-validity-end-fence.abas); inputs, outputs, mint value, addresses, credentials, output references and contextual datums refuse (probes ABA-08-ctx-inputs.abas, ABA-08-ctx-outputs.abas, ABA-08-ctx-withdrawals.abas).
- No bytearray/asset-name/Option/Data-constructor values: node-namespace take/drop, key_fits_between ordering, Link decode, Root/Node datum match unspellable; SELECT CASE REDEEMER not applicable (source inspects no redeemer) (ABA-12).
- No constant-literal spelling for list policy id, root key, node prefix (FAM-2 open decision, ABA-16).
- No USES module: source defines no concrete application datum schema (Element is generic in raw Data) — follows CU-084/CU-086/CU-087 same-repo precedent (ABA-03).
- No semantic-equivalence claim made; non-goals honored (no compiler changes, no new language features).
- Parse route not executed (interlock: controller verifies); locked-surface artifact is accepted-pending-route per checklist A5/A6.

Lane uncertainties for the reviewer: Parse route NOT run — the ask forbids running parsers/builds; the controller owns verification. Per the style guide the pre-lock route rejects the locked surface anyway, so verification is accepted-pending-route (A5/A6). The `purpose:` token uses CU-087's same-repo library spelling because the source declares no validator and carries both spend and mint halves; if the controller prefers a different token value for the dual-purpose disclosure, the header line is one edit. Sibling-language consistency for CU-088 is unknown to this lane (no other CU-088 artifact existed when I wrote); ABA-23 reconciliation is controller-owned. All cited line numbers were mechanically verified against the source this session.

## karda

- No imports, no combinator, no export: library declares no endpoint; artifact registers no entry and admits nothing on-chain (KRD-15(2)/(3); CU-084/085/086/087 disposition)
- Input-list scanners validate_singular_authentic_input (1552-1605) and validate_dual_authentic_inputs (1627-1806), raw Value decoding (1492-1513), and element authentication (1473-1489) kept as contract: no folds/early return (KRD-07), no input/mint/value/address views (KRD-15(5)-(6))
- Exact mint/burn quantities via imported internal is_only_mint_under_policy (sites 548-554, 594-600, 979-984, 1130-1135, 1989-1995) kept as contract: helper not defined in this file, no mint view
- Ordered-insert key ordering (rules 626-627; internal key_fits_between at 1850-1855, 1883-1888) kept as contract: Option bounds need construction/comparison and None-dispatch, no branching (KRD-07)
- Node-namespace membership and key extraction (bytearray.take/drop at 783, 791, 962, 964, 1017, 1024, 1117, 1120, 1298, 1305, 1377, 1381, 1446, 1447, 1874, 1876, 1984, 1986) kept as contract: no byte-array take/drop attested — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); take/drop landed as bytes[`slice]/[`at]; the node-namespace legs still block on the ledger-traversal/Value-decode/constructor-dispatch classes and the library-only shape (an artifact that applies no purpose combinator refuses KARD-E2832). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Terminality and Some-link naming legs (link == None / == Some(key): 557, 606, 755, 758, 987, 1142, 1998) kept as contract: no None/Some spelling on this surface
- Generic Element/ElementData datums and Root/Node constructor dispatch kept as contract: no generic constrType (CU-086 disposition), in-policy dispatch pre-lock (KRD-15(4)), no expect
- Callbacks, reader aliases, finalizers (219-354, 407-443) kept as contract: no function-valued parameters or generics
- Ledger-derived values (quantities, links, names, addresses, credentials, data) relocated to parameters — recorded deviation per CU-084's amounts precedent; config constants parameterize exactly as the source's own reader API does
- Lovelace deltas (958, 1154, 1271, 1980) not rendered: source imposes no policy on them (172-177); plumbing into dropped callbacks
- init's nonce_validated leg (526) not rendered: caller-supplied Bool parameter, no policy content of its own
- Docstring usage guideline and design constraints (22-92) not translated: prose wiring preconditions, not policy
- Syntax check not run (ask forbids parsers/compilers; controller verifies; A6 accepted-pending-route at wave gate)

Lane uncertainties for the reviewer: Scalar & conjunction over per-leg bindings follows the CU-087 sibling artifact's pinning (same repo/commit/wave, written today); KRD-15's sanctioned list names only +/&/ reductions, so if review strikes CU-087's usage my five conjunctive projections need re-spelling. Purpose value: chose the corpus-dominant dual form spending/minting (13 artifacts) with in-comment disclosure over CU-085's 'none (library module)' because the source's own guideline assigns both halves (lines 32-40) — CU-087's disclose-the-consumer-purpose reasoning; flag if the controller wants uniformity. Syntax check NOT run: the ask forbids running parsers, and the base-commit route rejects the locked surface (karda.md verification note), so A6 accepted-pending-route applies at the wave integration gate.


## cardalog

- Minting half (init/deinit/insert_ascending/insert_descending/append_unordered/prepend_unordered/remove/fold_from_root) has no attested purpose head constructor (would-be minting_script/1) — unrenderable on the locked surface; recorded, never approximated (CLG-15).
- Ledger-order transaction-inputs scan with the exact-one/exact-two authentic-input state machine (validate_singular_authentic_input / validate_dual_authentic_inputs, source lines 1552-1806) — no attested inputs relation on the locked surface.
- Raw aiken/builtin value/datum decodes (un_map_data/un_b_data/un_i_data/i_data/head_list/tail_list/b_data) — no relations; the clause-head datum pattern is the only attested decode.
- Tx mint field reads: is_only_mint_under_policy (internal import), assets.tokens + dict.is_empty, mint quantity +1/-1 equalities — the tx mint field exposes no locked relation.
- Output-side authentication of caller-selected outputs incl. the no-reference-script expect (authenticate_element_utxo_and_get_info, source lines 1473-1489) — no outputs relation.
- Address/payment-credential equalities (full-address continuation, shared node credential) — address internals no attested relation reaches.
- bytearray.take/drop node-namespace membership and key_fits_between ordering — no bytes-slice or bytes-ordering construct on the surface.
- Option-typed link equalities (Some(node_key)/None continuations) — no Element schema module to import (library generic over raw Data) and no option relation.
- Higher-order callbacks (root_validator/additional_validations/info_validations) and reader closures (ElementEval/RootEval/NodeEval + run_*_with finalizers) — no Horn spelling (call/1 excluded).
- Net acceptance: the entry is strictly weaker than the source spend gates (accepts every well-formed spending-purpose context); against the library itself there is no acceptance relation to compare — recorded per CLG-17, not a fail-closed claim.
- Parameters (list_nft_policy_id, root_key, node_key_prefix(_length), nonce_validated, outrefs/indices, tx_mint, selected outputs, callbacks) not relocated to a datum (datum-agnostic library — CLG-19.3 default inapplicable) and no constants fabricated (the source pins none concretely).
- Arity change: 2-9-argument source helpers map onto the one ground context argument of export_validator/1 — nominal, not semantic (LD-D1).
- Accepted-pending-route per A6: locked-form artifact; today's check route rejects the locked surface (HARNESS.md baseline 2026-09-22); route not exercised in-lane — the controller verifies.

Lane uncertainties for the reviewer: Entry name linked_list/1 is my choice within CLG-03/CLG-14 (the atom is free): the two spend-side gates are equal-rank per usage guideline item 3, so neither source function name was picked; controller may reconcile with sibling lanes under CLG-18 — no pascard/adabasic/karda CU-088 sibling artifacts existed at authoring time (directory was empty), so cross-language consistency is unverified from my side. CU-087-utxo-indexer, cited as the sibling shell posture, is same-wave and reviewer-queued, not yet accepted; CU-084 (pilot, accepted precedent) is the primary recorded disposition followed. The check route was deliberately not exercised — the ask forbids running builds/parsers/compilers and the controller verifies; accepted-pending-route status rests on the style guide's recorded HARNESS.md 2026-09-22 baseline, not a fresh run.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a LIBRARY-ONLY module serving consumer spend scripts and minting policies (the source declares no endpoint of its own; KRD-03/KRD-05 give nothing to register): the helpers additionally need input-list scanners, raw Value decoding, and constructor dispatch (KRD-15(4)/(5)/(6)).
- Unblocks at: a queued controller decision — a sanctioned library-module form — on the consumer side (the R3-purposes half retired with KRD-27, R3-MK lane merged 2026-10-08).
- Net acceptance relation: no entry is registered — the artifact accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.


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
