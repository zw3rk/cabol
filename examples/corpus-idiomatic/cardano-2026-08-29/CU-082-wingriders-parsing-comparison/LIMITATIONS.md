# LIMITATIONS — CU-082-wingriders-parsing-comparison

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Request walk (pool.ak:60-93) rejects at dispatch — artifact is total (reject) on every invocation; net relation stronger than the source (CBL-28(b), CU-128 ApplyPool-arm posture). — R5 waiver CAP-02: list traversal over the redeemer-embedded request list is control-flow (CBL-25), not a value probe; no CALL spelling can express a walk, so the gap carries an explicit structured waiver in B.CAP_WAIVERS (checker CR-013 + DEBT.md) instead of a probe program.
- Request-input selection by runtime redeemer indices (pool.ak:62-69) inexpressible: index probes take compile-time literals (transform.ml:2683-2716), no list traversal (CBL-25)
- tail_list output pairing and zip fail-on-short (pool.ak:70-71, utils.ak:80-91) inexpressible
- Request-datum decode inline-or-witness-dict (pool.ak:222-238) inexpressible: probes read the FIRST input at a hash, INLINE only, no dict access
- Oil/flat-assets accounting (utils.ak:15-63) inexpressible; request_oil_ada + agent_fee_ada = 4_000_000 / 2_000_000 (constants.ak:2-5) recorded, not declared (feeds only inexpressible legs)
- Compensation-address leg output.address == beneficiary (pool.ak:165-167) inexpressible
- Deadline leg validity END strictly before deadline (pool.ak:169, README.md:70) inexpressible; CBL-27 upper-bound mirror pinned STRICTLY BEFORE for any future spelling
- Request-hash equality of input payment credential (pool.ak:137,171) inexpressible per input
- A/B policy-id/asset-name identity equalities (pool.ak:172-179) inexpressible
- Compensation-datum leg: enforced_script_output_datum_hash vs NoDatum (pool.ak:139-146,180) inexpressible — no output-datum-hash probe
- Action gate (pool.ak:148-163, 201-220): ExtractTreasury treasury-holder check and AddStakingRewards ADA-pool + reward-token quantity-1-in-both-values legs inexpressible
- Duplicate-index guard (utils.ak:119-133) and at-least-one-request guard (pool.ak:88-93) inexpressible (no list length intrinsic, CBL-25)
- Share-class sha3_256 derivation (utils.ak:150-171) not restated — pure, all consumers inexpressible, no acceptance effect
- PoolConfig parameters (types.ak:6-15) recorded, not relocated or instantiated (CBL-30(3) alternative, CU-048/CU-128 precedent)
- Hash-witnessed pool datum rejects (INLINE-only OPTIONAL decode) where the source's Option<Data> resolves witness datums — fail-closed decode deviation (CU-110/CU-128 shape)
- AssetName leaves opaque USAGE DATA: non-ByteArray data passes decode where the source's PoolDatum downcast rejects (weaker decode corner)
- trace @"Pool run" (pool.ak:26) dropped (no acceptance effect, no corpus precedent renders traces); else(_) { fail } (pool.ak:34-36) maps to the surface's rejection path
- WS probe receivers are S9(18) COMP-5 (CBL-22): POSIX bounds beyond 18 digits are out-of-spec for the surface

Lane uncertainties for the reviewer: Parse check NOT run — the work order forbids running the parser/compiler; the controller verifies. The locked forms (TAG/OPTIONAL/OCCURS DYNAMIC/USAGE INTEGER/BYTE-STRING) mirror accepted CU-110/CU-128 spellings and per A6 are expected to be rejected by today's pre-lock route (accepted-pending-route). License recorded verbatim as Apache-2.0 per the work order (W7 user-ruling promotion); I did not independently verify upstream licensing. Exact-width decode of PIC X(n) USAGE BYTE-STRING is taken from CU-110's recorded banner claim, not from executing the compiler. The pascard sibling cell took documented fail-open under PAS-19(c); cabol's CBL-28(b) ladder forces fail-closed here (accepting would authorize unverified pool spends, pool.ak:89) — controller should reconcile the unit-level posture story.

## pascard

- Lane l88 r27 (batch C5, verified centrally):
- RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22
  bare-accept shell was fail-OPEN: it accepted an empty request set and a
  duplicated request index, both rejected by the source (pool.ak:88-93) —
  value-proven by r27 battery CU-082.prefail (reject rows mismatch at -O1:
  retired form accepted, source rejects). Non-Evolve (non-Constr-0) redeemers,
  which the source's downcast rejects (:29-30), also pass here.
- The whole policy is inexpressible: index-addressed input selection, [CAP:INPUT-ENUM] [CAP:LOOPS] [CAP:VALUE-SUM] [CAP:ARITH]
  output pairing and zipping are collection iteration with Option/Some
  partial lookups (PAS-15(6)/(8)); asset/oil accounting needs Value
  operations and arithmetic (PAS-15(11)/(12), PAS-11 bars invented value
  accessors); address/hash legs need credential/hash vocabulary and
  equality (the '=' comparison form ships, CU-058 precedent; over the
  arithmetic operands only >= evidenced, PAS-15(10)/(11)); the deadline
  guard tx_validity_end < request deadline (:169) is an upper-bound
  validity leg left unfenced — EndsBefore ships over per-instance
  literals (CU-136 precedent) but the datum-driven fence is not rendered
  here (PAS-10); the action gate needs
  payload variants and if/then/else (PAS-15(3)/(5)).
- Honest guard: require(RequestCompensationValid(ctx.TxInfo,
  ctx.Redeemer)) spells the per-request compensation gate (Evolve scan
  :62-93 with the deadline, asset-equality and action legs :148-192).
  RequestCompensationValid has no surface predicate, so check/compile
  refuse located [PASC-EP-E008] naming it (the redeemer carries the
  source's request_indices payload; no datum is declared and none is
  fabricated, A7).
- Net acceptance relation vs source: the unit accepts nothing (no artifact
  ships); the recorded cost is the pool-evolve flow's liveness. Review
  sets the posture (PAS-19).

- Whole policy inexpressible -> bare accept (redeemer dispatch left unmapped: the single-constructor source shape is formable only by fabricating constructors the source does not declare, CU-124/CU-207 record), documented fail-open (PAS-19(c), review-set per PAS-19's closing rule); net acceptance relation vs source: weaker (recorded in header) - every spending execution is accepted, and non-Evolve (non-Constr-0) redeemers pass too, since the Constr-0 decode gate is left uncarried; the relation is widened beyond the r1 draft's Evolve-only redeemer domain.
- W7 r1 senior review (F-1, REVISE): the r1 draft's single-constructor action enum + one-arm case was unsanctioned - no register instance declares a one-constructor action enum (review census: sole occurrence across all 154 corpus .pascard artifacts), and the surface rejects it by design (PASC-P5-E016 "case action type must declare at least two constructors", negative-tested in the route's own test authority). Removed per the review's primary correction - the CU-124 accepted-precedent route (no dispatch formable without fabricating constructors; bare accept), not re-spelled; the alternative padding-enum route was not taken (its vehicle CU-114 is itself W7-pending, not precedent).
- Index-addressed request-input scan (list.map/list.at, pool.ak:62-69) untranslated - PAS-15(6)/(8).
- tail_list output pairing and fail-on-short zip. tail_list first output pool rest compensations (pool.ak:70-71, utils.ak:80-91) untranslated - PAS-15(6)/(8).
- Request-datum decode, inline or DatumHash dict lookup (pool.ak:222-238), untranslated - PAS-15(8).
- Asset/oil accounting flat_assets_from_value + quantity_of_with_oil_check (utils.ak:15-63) untranslated - PAS-15(11)/(12); no invented value accessors (PAS-11).
- request_oil_ada/agent_fee_ada 2_000_000 (constants.ak:2,5) recorded in header only, never declared (CU-110 fee_den precedent) - feed legs dropped on other gaps.
- Deadline guard tx_validity_end < deadline. upper bound guard reference (pool.ak:169), untranslated - the EndsBefore view ships over per-instance literals (CU-136 precedent) with the datum-driven deadline unaddressable; strict < stays unevidenced (PAS-15(11)) [CAP:ARITH].
- Script-hash legs script_hash_from_address/is_script_address/request_hash/enforced datum hash/treasury holder (pool.ak:81-146,171, utils.ak:65-75) untranslated — the '=' comparison form ships (CU-058 precedent) but the address/credential/hash vocabulary to feed it is absent from the surface [CAP:HASH-BLAKE] (PAS-15(10)/(11)).
- Action gate ExtractTreasury/AddStakingRewards/_->True (pool.ak:148-163) untranslated - RequestAction payload variants (types.ak:57-68) are PAS-15(3), runtime action sits in request output datum, selection is if/else (PAS-15(5)).
- AddStakingRewards value conditions ada_policy_id == a_policy_id and quantity_of == 1 in request and compensation (pool.ak:201-220) untranslated - PAS-15(11)/(12).
- Duplicate-index and at-least-one-request guards. no_request_duplicated contains_duplicate request request_indices (pool.ak:60,88-93, utils.ak:119-133) untranslated - PAS-15(6)/(11).
- PoolDatum record not declared (ScriptHash + PolicyId/AssetName fields, types.ak:23-36; field-type forms unevidenced PAS-15(10), consuming guard absent) - CU-110/CU-044/CU-016 convention; the Option<Data> spent-datum decode (pool.ak:27-28) drops with it.
- PoolConfig parameters (validity_policy_id, staking_rewards_policy_id, enforced_script_output_datum_hash, treasury_holder_script_hash, types.ak:6-15) recorded, not relocated or instantiated - no fabricated literals (PAS-21(3)).
- trace @"Pool run". source log line reference (pool.ak:26), and explicit else(_) { fail } (pool.ak:34-36) dropped - no trace/reject channel (PAS-07).
- Redeemer ABI unbound: the source redeemer arrives as Data downcast to PoolRedeemer plus Evolve{request_indices} destructuring (pool.ak:29-30; single constructor, types.ak:18-20); no dispatch is formable without fabricating constructors the source does not declare (PAS-18; the CU-124/CU-207 record for this same one-constructor source shape), so the Constr-0 decode gate is not carried; constr payloads bind for Bytes/Integer fields (CU-022 precedent) but List-typed fields do not bind — the surface carries no list types (PAS-15(9)) — so the request_indices operand is dropped (PAS-15(3)); source decode failures - non-Evolve (non-Constr-0) redeemers - pass here.

Lane uncertainties for the reviewer: License: W7 user-ruling promotion row - license recorded exactly as the ask gave (Apache-2.0), never invented or upgraded; the pinned checkout root has no LICENSE file (checked), so I could not corroborate the value, and the corpus license registry is controller-owned (not consulted). The r1 draft's single-constructor-enum uncertainty is RESOLVED against the draft by the W7 r1 senior review (REVISE F-1): the form is unsanctioned (E016 negative-tested; sole single-constructor enum in the corpus census) and was removed per the review's primary correction (CU-124 route, bare accept). Parse gate: the reviewer reproduced the r1 draft's rejection (exit 1, first diagnostic 138:6 PASC-P5-E016 - a designed >=2-constructor surface invariant, NOT route prelock; review F-2 corrects the r1 "parse-rejected-route-prelock" misattribution) and parsed the CU-044 sibling (identical shell) clean; the REVISED artifact was NOT re-gated by this lane (the ask forbids parser/build/compiler runs) - the controller re-gates and records the mechanical state the route actually reports. Source line cites are from the local pinned checkout. summary reference (README.md:70); independently corroborates the deadline guard reading (upper range limit before request deadline).
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-082-wingriders-parsing-comparison agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- Whole evolve policy inexpressible -> fail-closed ladder (ABA-22 rung b): CASE Evolve rejects; no spend is accepted here, strictly stronger than the source
- No tx input/output/value/datums-dict access (ABA-08): ordered_inputs, tail_list compensations, output address/value/datum checks (pool.ak:62-71, :113, :137, :167, :181) untranslatable
- No iteration (ABA-13): list.map over request_indices and the zip walk (pool.ak:62-69, :111; utils.ak:80-91) untranslatable
- Deadline fence direction spellable (ABA-20): the deadline gate reads validity END (:57-58, :169) and the ValidityEnd fence spells that direction (probe ABA-21-validity-end-fence.abas pins `REQUIRE Ctx.ValidityEnd < Deadline`); no deadline REQUIRE is written because the arm is fail-closed at dispatch on the input/output/iteration legs above — a fence alone would authorize nothing
- Redeemer payload request_indices unreadable (ABA-12/ABA-20): scalar key/time
views spell in REQUIRE positions (probe ABA-08-redeemer-key-view.abas); record
payloads read only by bare SELECT CASE constructor selection, and these types are
records
- Oil/fee legs (request_oil_ada + agent_fee_ada = 4000000 vs 2000000; utils.ak:36-63) untranslatable: the operands live in iterated request datums (no iteration ABA-13, no datum access ABA-08) -- Int arithmetic itself is expressible
- No address/payment-credential inspection: script_hash_from_address / is_script_address (utils.ak:65-75) untranslatable
- No sha3_256: share_class_asset_name share identity (utils.ak:155-171) untranslatable
- No datum-variant equality: expected DatumHash vs NoDatum compensation-datum
check (:139-146, :181) untranslatable (SHA2_256 spells, probe ABA-20-sha2-ok.abas,
but neither side here is computable from it)
- Nine-conjunct block (:165-184) and staking-rewards conjunction (:215-219) untranslatable: AND/OR keywords exist, but the conjuncts read iterated inputs/datums (ABA-08, ABA-13)
- Four PoolConfig parameters not carried (ABA-16/FAM-2/ABA-24(3), CU-044/CU-128
posture): CONST literals spell (probes ABA-16-const-bytes.abas,
ABA-20-keyhash-eq.abas) but baking instance config into them is a trust-model
change; datum relocation would distort trust model
- Helper structure (validate_pool_evolve, parse_requests..., is_authorized..., unsafe_request_datum) flattened into owed-policy comments: the helpers range over request lists and datum structures (no iteration ABA-13; no Data-typed FUNCTION params) -- named scalar FUNCTIONs exist but cannot carry these shapes
- Source trace @"Pool run" (:26) dropped: diagnostic only, no policy content
- CASE ELSE "invalid redeemer" is the artifact-side spelling of the source's typed decode failure (:29); the else(_) { fail } arm (:34-36) is subsumed by the fail-closed ladder
- Parse route not executed by this lane (ask forbade compiler runs); conformance verified statically against fixture/authority forms only

Lane uncertainties for the reviewer: License: header records Apache-2.0 exactly as the ask directed for this W7 user-ruling (promotion) row. Observed corroboration: pinned aiken.toml declares license = "Apache-2.0"; the pinned tree has no root LICENSE file (only plutus-tx/LICENSE.md, not read). Reviewer token stays "queued" per ABA-24(1); senior review pending, never self-accepted. Parse route NOT run -- the ask forbade parser/compiler execution; verification is controller-owned, so the artifact is an accepted-pending-route candidate (A5/A6) until the controller runs `dune exec adabasic -- parse`. Header date 2026-09-30 used as the ask directed (session date is 2026-10-02). One stray non-ASCII fragment slipped into a comment during drafting and was fixed immediately; the final file verified ASCII-clean. Net relation (unreached -- refuses at :149:22, no artifact ships): the text
would reject every spend -- strictly stronger than the source.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-082-wingriders-parsing-comparison.abas:149:22 (ledger diagnostic; r29 B4 record).

## karda

- Redeemer Evolve{request_indices} (types.ak:18-20, pool.ak:29-30) is boundary-invisible — the locked policy signature [tx;datum] has no redeemer parameter (KRD-15(4)/(6)); the Evolve leg is unreachable.
- Request-index input extraction (pool.ak:62-69, utils.ak:105-108, absent index fails) and output-tail traversal (pool.ak:71) inexpressible — tx input/output traversal is a KRD-15(5) gap.
- zip of request inputs to compensation outputs incl. fail-on-missing / leftover-tolerant semantics (pool.ak:111, utils.ak:80-91) inexpressible — list-pairing algebra is a KRD-13/KRD-15(5) gap.
- Request-datum resolution inline or via transaction.datums dict (pool.ak:113, 222-238) inexpressible — datums-dict view is a KRD-15(5)/(6) gap.
- flat_assets_from_value oil-checked quantity reads with floors request_oil_ada+agent_fee_ada and request_oil_ada (pool.ak:114-135, utils.ak:15-63, constants.ak:2,5 both 2_000_000) inexpressible — per-asset quantity views are a KRD-15(5) gap; constants documented only.
- script_hash_from_address / is_script_address credential inspection (pool.ak:137,139-146,152, utils.ak:65-75) inexpressible — credential views are pre-lock only (KRD-15(5)).
- share_class_asset_name sha3_256 + bytearray-concat derivation (pool.ak:49-55, utils.ak:155-171) inexpressible — no hash or byte-concat primitive on the surface (KRD-15(5)). — R4BS sharpening (2026-10-13, lane R4BS, fix round 1): the concat fragment is spellable now (bytes[`concat(x;y)]; KRD-34 proposal); sha3_256 still has no primitive (KRD-15(5)), so the derivation stays inexpressible. Stale-corpus decision (2026-10-17, lane family/stale-corpus-text): confirmed NO — a concat-only fragment would state no source rule (surrogate forbidden per the artifact's KRD-17 no-rule mapping); the share-asset-name leg needs sha3_256 (KRD-15(5) gap). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Deadline fence tx_validity_end < request_datum.deadline (pool.ak:169) unspellable: the validity END has no documented checked view (KRD-15(6), CU-006 End-fence precedent) and the deadline is request-datum-carried, not pool-datum-carried; no KRD-16 strictness choice arises.
- In-policy action dispatch ExtractTreasury / AddStakingRewards / wildcard-accept for Swap|AddLiquidity|WithdrawLiquidity (pool.ak:148-163) inexpressible — constructor dispatch is pre-lock route only (KRD-15(4)); the wildcard's trading-invariant omission is faithfully reported, not repaired.
- AddStakingRewards authorization (ada-sided pool, exactly 1 staking-rewards token named by the share asset name on request and compensation, pool.ak:201-220) inexpressible — needs value quantity views (KRD-15(5)).
- Outer conjuncts no-duplicate-request-index and >=1 parsed request (pool.ak:60, 88-93) inexpressible — list membership/count over redeemer-carried and parsed data.
- PoolConfig parameter (types.ak:6-15) not relocated per the CU-010/CU-128 posture: KRD-19(3) datum relocation would reshape the source's five-field datum while every consumer (pool.ak:48,142,152,208) sits in inexpressible legs, and no placeholder identity/byte-string literals exist (KRD-12, KRD-15(1)) — recorded gap, not instantiated. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- PoolDatum byte-string role fields (ScriptHash/PolicyId/AssetName) are module-owned spellings; only PubKeyHash and POSIXTime field spellings are attested on the locked contract (adjudicated module convention, CU-110/CU-128).
- trace @"Pool run" (pool.ak:26) dropped — diagnostic with no policy effect.
- Net acceptance relation: strictly stronger than the source — the artifact admits no spend (0b, liveness loss only); the source admits deadline-respecting, metadata-matching evolve transactions with no duplicated request index.
- Datum module PoolDatumV1 and the PlutusV3 adapter are installed-module stand-ins resolved by qualified name, not written in the artifact (locked convention).

Lane uncertainties for the reviewer: License: the pinned snapshot carries no license file (.corpus-provenance.json has "license_files": []); Apache-2.0 is recorded exactly as the work order gives it — this row is a W7 makeup user-ruling promotion (post-acceptance follow-up, user license rulings of 2026-09-30), disclosed here per the ask. Purpose read directly from pool.ak:20 (spend arm; the file has no other purpose). The deadline fence is not a KRD-16 pinned-helper case: no upper-bound view exists, so no strictness spelling choice arises; the source helper returns the raw Finite t with the inclusivity flag ignored (utils.ak:135-148), noted for the controller. Checks run this ask: shasum -a 256 of the source (matched a3e4fc3d...5353dd exactly), header-token order extraction, and a code-skeleton diff against CU-128. No build/parser/compile was run (lane law; controller owns verification) — locked-form verification stays accepted-pending-route per A6. Reviewer queued; senior review pending.

## cardalog

- Whole-policy posture: CLG-17 rung (b) reject-all - export_validator declared, no clause; net acceptance relation strictly stronger than the source (every conditionally-accepting context rejects, nothing accepted where the source rejects).
- Redeemer payload Evolve{request_indices} (pool.ak:30) unreachable - redeemer-pattern clause heads unattested (CLG-15; fixture _Redeemer).
- Index->input reads list.map/list.at over transaction.inputs (pool.ak:62-69) - no attested tx-input relation (CU-026/CU-097/CU-110/CU-113 no-inputs census; CU-083 list-at gap).
- tail_list(outputs) + zip input/output pairing (pool.ak:71; utils.ak:80-91) - no output scan or list machinery (CU-110/CU-128; pre-lock tx_output/2 shape only).
- contains_duplicate and its negation (pool.ak:60; utils.ak:119-133) - accumulator traversal plus negation, no locked spelling (CLG-15).
- list.length(parsed_requests) > 0 (pool.ak:92) - count/2 rides helper relations, not an unconstructible list (CLG-11).
- Request-datum inline-or-dict resolution (pool.ak:113, 222-238) - per-input output datums and the tx datums dict unexposed (CU-018/CU-050/CU-110 sweeps; CU-116 record).
- Value algebra flat_assets_from_value/quantity_of/lovelace_of + oil-ada checks (pool.ak:114-135; utils.ak:15-63) - no value form (CU-050/CU-026/CU-110/CU-128).
- script_hash_from_address / is_script_address (pool.ak:137,139-146,150-152; utils.ak:65-75) - address credentials unexposed (CU-018/CU-050).
- Deadline leg tx_validity_end < deadline (pool.ak:169) - validity upper bound has no attested read (only tx_validity_start/2 attested; CLG-07/CLG-15; CLG-16's strict view is lower-bound), and the operand is a request-datum field.
- share_class_asset_name sha3_256 derivation (pool.ak:49-55; utils.ak:150-171) - hash/byte-concatenation construction has no construct (CU-108 name-derivation gap).
- Action authorization ExtractTreasury/AddStakingRewards incl. reward-token quantity==1 legs (pool.ak:148-163,197-220) - operands live in unreachable request datums and values.
- PoolConfig parameters relocated nowhere: no deployment facts declared, no policy-id/hash literals fabricated (CLG-19.3, CLG-10; CU-128/CU-150/CU-142 trust-model decline), disclosed here.
- Constants request_oil_ada/agent_fee_ada = 2_000_000 (constants.ak:2,5) recorded in header only - uses sit inside gapped legs, no facts fabricated (CU-116 convention).
- No datum module imported - PoolDatum contract (types.ak:22-36) recorded in header (CU-104/CU-110/CU-113 skeleton precedent).
- LD-D3 predicate/argument/determinism declarations used - authority-sanctioned supplemental forms, not fixture-attested (CLG-12).
- A6 accepted-pending-route: locked-form artifact unverified against today's check route; this lane ran no builds/parsers/compilers (controller verifies).

Lane uncertainties for the reviewer: 1. Evolve's tag id 0 is derived: sole constructor under Aiken's declaration-order Data indexing (the rule behind the family's Just=0/Nothing=1 envelope); the pinned plutus.json pins no explicit indices (verified: raw-Data $ref schemas), so the id rests on that disclosed inference. 2. License recorded exactly as instructed (Apache-2.0); CU-082 is a user-ruling W7 promotion row - controller should reconcile the corpus license record. 3. Siblings aiken/lib/{types,constants,utils}.ak were read from the same pinned-commit snapshot to ground contracts/helpers (CU-051/CU-116 disclosure convention); cited, never re-implemented. 4. The blueprint lists four validators (pool.pool.spend/.else, request.request.spend/.else); only pool.pool is this unit. 5. No builds/parsers/compilers were run (lane law); A6 accepted-pending-route applies - the controller verifies the route.
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the Evolve request-indexing, output-tail, oil-floor, datums-dict, credential and validity-end legs need traversal the locked surface has no spelling for, so the artifact admitted nothing. Battery CU-082-wingriders-parsing-comparison.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-082-wingriders-parsing-comparison.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 EvolveAppliesIndexedRequestBatch).
