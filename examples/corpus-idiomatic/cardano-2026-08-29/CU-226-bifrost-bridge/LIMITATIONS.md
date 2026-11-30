# LIMITATIONS — CU-226-bifrost-bridge

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Withdrawal purpose dropped (LD-C3 one-purpose rule, CU-062 disclosure): Close NeverSwept/Duplicate and CompletePegIn reject at the MINTING-INFO TAG 0 boundary decode; their mpf.has/mpf.miss/mpf.insert, bip322.verify_keypath and config-NFT-gate legs have no locked spelling.
- Spend handler dropped: the withdrawal-forcing stub (peg-in.ak 499-519) has no withdrawal-enumeration probe; boundary-decode reject.
- Positive-mint filter inexpressible: the census counts entries, not signs — all-negative burn-only mints (including the real [CPI-8]/[CLR-10] burns) reject where the source's mint handler accepts; the artifact accepts only census==0, keeping its global acceptance a subset of the source's.
- is_input_ref_spent (100-103) unexpressed: no OutputReference-identity input probe (count-tx-inputs-at-* key on addresses).
- block_header_included_in_source_chain (152-159) unexpressed: no merkle-patricia verifier; the oracle confirmed_blocks_root read is performed but unconsumed (CU-083 no-consumer disclosure).
- peg_in_request_tx_included_in_block_header (160-169) unexpressed: bitcoin.verify_tx_merkle_proof (sha256d merkle doubling) has no locked spelling.
- deposit_bound (179-186) unexpressed: bitcoin.deposit_binding_ok (witness-stripped sha256d txid, output scan, OP_RETURN beacon commit) has no locked spelling.
- Oracle reference input located by address-keyed stand-in WS-ORACLE-HASH, not the source's oracle-token find; no reference-input value probe exists for the token gate.
- Parameters oracle_policy_id/config_nft_policy_id relocated to VALUE SPACES placeholders (CBL-30(3)); WS-CONFIG-HASH is provenance-only (its use is the dropped withdraw side). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS for the two policy ids — declared leading Data binders with sidecar values; WS-CONFIG-HASH stays provenance-only: a declared-but-unconsumed parameter adds sidecar obligation, not capability — these stay undeclared; their consumers are the recorded gaps, not the parameter channel; the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- WS-OWN-HASH is a disclosed placeholder (a minting entry has no self-hash binding, CU-007/CU-062 convention); unresolved, every entry-carrying mint rejects (fail-closed), while the census==0 accept is placeholder-independent.
- Created pin one tick weaker on open upper bounds: tx-valid-to returns the normalized finite bound vs the source's raw Finite (exact on closed bounds); infinite bounds error the probe and reject (= the source's expect Finite).
- The source's shape-arm '_' verdicts (multi-entry or qty!=1 mints) coincide with the artifact's but arise via the keyed reject rather than the source's discrimination.
- BIP-322 not rendered even as raw verify-schnorr-secp256k1-signature: not decision-equivalent to bip322.verify_keypath (BIP-322 witness/tagged-message-hash structure); recorded, on the dropped side.
- Aiken test module (peg-in.ak 526-1333) is test harness, not on-chain policy; not translated (CU-062 convention).

Lane uncertainties for the reviewer: Reviewer token is 'queued'; a senior review is pending and I never self-accept. License recorded verbatim as 'unknown' under the W7 user-ruling promotion (corpus license record empty) — disclosed in the banner per the CU-114 license-note template. Datum/redeemer constructor tags and field orders were pinned from the same-commit snapshot modules onchain/lib/bifrost/types/{peg-in,general}.ak, not the pinned source-path file itself (the CU-062 support-module convention); Aiken single-record types are assumed Constr 0. The purpose render (minting over withdrawal/spending) follows the CU-062 selection rule (prefer the render that decides a leg exactly) but is this lane's judgment call — flagged for the senior reviewer. Peer W7 artifacts (CU-062, CU-114) supplied wave-uniform shapes and are themselves queued for review. Only the .cabol was written; LIMITATIONS.md and registries are controller-owned. No parse/build run (controller verifies; interlock honored).

## pascard
- Lane l88 r27 (batch E5, verified centrally):
- RECORDED GAP: Fail-open (guard-free source-rejecting paths accept); located refusal, no artifact ships
- Close arm (constr 0) honest guard CloseBurnsPirAfterTimeoutWithoutBridgedMint: the never-swept timeout (:262-300), the PIR NFT burn (:301-324), and the no-bridged-token-mint constraint (:328-329, spec CLR-11); all unread on the surface. [CAP:MINT] [CAP:OUTPUT-SCAN]
- CompletePegIn arm (constr 1) fails closed on the nobody placeholder (disclosed liveness loss); the mint and spend handlers are disclosed dropped alternatives (capability gap, never swapped purpose).
- Battery refs: CU-226.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-226.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- rewarding purpose undeclarable (PAS-15(13) gap 13): withdraw handler rendered in the clauseless shell with purpose in header only (CU-166 convention); the program route-runs at spending.
- mint handler dropped entirely (disclosed alternative): the burn-only arm ([] -> True, peg-in.ak:109-115) and the single-mint arm's twelve conjunctions (:198-208) are all inexpressible (oracle ref-input lookup PAS-15(8), ChainState decode PAS-15(3), script-output match PAS-12/PAS-15(10), amount>0/name-equality PAS-15(11), value quantities PAS-15(12), MPF block inclusion :152-159, tx merkle proof :160-169, deposit_binding_ok :179-186, created-pinned-to-finite-upper-bound :194-197 CLR-7). [CAP:REF-INPUT] [CAP:DATUM-NESTED] [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] [CAP:ARITH] [CAP:VALUE-SUM] [CAP:MINT] [CAP:HASH-BLAKE]
- spend handler dropped: the withdrawal-route force (own-credential withdrawal scan, peg-in.ak:499-519) has no input/withdrawal accessor (CU-087/CU-088 gap). [CAP:INPUT-ENUM]
- Close fail-open remainder: no timeout arithmetic (created + peg_in_close_timeout_ms = 2_592_000_000, :262-265; PAS-15(11) - StartsAfter(Datum.created) not written, it would fabricate a fence the source never states) and no mpf.miss/mpf.has merkle proofs (:277-281, :304-309): an owner-signed close of a LIVE request passes here and fails the source.
- Close PIR-NFT presence, exact -1 burn and no-bridged-token-mint legs (:313-329, CLR-10/CLR-11) unrenderable (no mint-value accessor, PAS-15(12)): artifact-accepted closes carry neither the burn nor the fBTC-mint prohibition another bridge validator's delegation soundness relies on. [CAP:MINT] [CAP:VALUE-SUM]
- Close authorization rendered for the CardanoSignature method only; the four other AuthorizationMethod arms (spend/withdraw/mint script, token ownership, authorizer.ak:48-89) reject here - fail-closed against those source methods.
- CompletePegIn fail-closed (PAS-19(b), CU-128 nobody mechanism): every leg inexpressible (CPI-8 single-NFT auth + burn :362-367, CPI-10 singleton ref input :50-77/:373-378, CPI-9 swept membership :384-389, CPI-3 BIP-322 taproot signature over the constructed digest :400-414 - a Bitcoin Schnorr check, not a Cardano signer, so SignedBy would fabricate, CPI-6 recipient binding + exact amount :417-423/:478-482, CPI-trie insert/exclusion/value-address constancy :432-475) - all completions reject; disclosed liveness loss.
- datum ABI coarsened: PegInDatum flattened to owner_auth: PaymentKeyHash (CardanoSignature.hash nominal coarsening, CU-029/CU-037 precedent); source_chain_peg_in_raw_tx/_index, peg_in_utxo_id, peg_in_amount, user_source_chain_pub_key, created dropped with the legs they feed (CU-142 trim convention).
- withdrawal-context datum relocation: the source reads the PIR input's inline datum inside the rewarding context; the artifact reads the implicit program datum (PAS-21(3)-style instance/trust-model disclosure).
- ClosePegInProof (NeverSwept=0/Duplicate=1, types/peg-in.ak:46-68) arrives as a redeemer payload without nested-dispatch form - its two branches recorded, never dispatched (PAS-15(3)).
- all redeemer payloads (burnt_peg_in_nft_asset_name, recipient, indices, sweeping_tm_input_0, depositor_signature) bind via constr (CU-022 precedent); the operand uses die at the ABI for lack of input/output indexing and mint reads [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] [CAP:MINT] (PAS-13 noted for the payload ride).
- validator parameters oracle_policy_id/config_nft_policy_id and the Config runtime policy reads (:219-231) dropped - parameters have no form; not relocated, no constants fabricated (PAS-21(3), CU-110 precedent).
- wire-position provenance caveat: the ActionType constructor order is taken from the sibling type declaration, which lies outside the pinned sha256. Close (types/peg-in.ak:74). CompletePegIn (types/peg-in.ak:85). The pinned validator's match order agrees (peg-in.ak:237,338).
- source inline test suite (peg-in.ak:526-1333) not translated (host-side, A7).
- license record empty: 'unknown' carried exactly as given; the row is a W7 user-ruling promotion - disclosed, not upgraded.
- parse gate not run (the ask bars running parsers/builds; controller verifies) - shell-1 route-register forms per PAS-17(1) are expected to parse.
- net acceptance relation: neither weaker nor stronger overall - Close weaker on the CardanoSignature arm (superset) and stronger on the four non-signature methods; CompletePegIn strictly stronger (accepts nothing); the minting and spending handlers are unrendered.

Lane uncertainties for the reviewer: License: the corpus record is empty; the row reaches this wave as a user-ruling promotion (2026-09-30). license: unknown carried verbatim and disclosed in header + limitations - never upgraded or omitted. Subject selection: the withdraw handler was rendered over the declarable minting/spending handlers because it is the policy home and carries the only expressible leg; per PAS-20 the controller should reconcile this choice with CU-226's sibling languages. Wire positions Close=0/CompletePegIn=1 verified against the sibling type declaration, which lies outside the pinned sha256. Close (types/peg-in.ak:74). CompletePegIn (types/peg-in.ak:85). The pinned file's match order agrees (peg-in.ak:237,338). Sibling modules (types/peg-in.ak, authorizer.ak) were read only to ground called-helper semantics per the CU-083/CU-128 citation precedent; only the pinned file was translated. Parse gate NOT run - the ask bars running parsers/builds; the controller verifies.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner_auth), SignedBy(nobody); 2-arm constr dispatch. Verdict battery pairs-3.json CU-226 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 168 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Mint projection the policy needs (DIM BridgedMint AS Integer = Ctx.Mint); the gap is the mint endpoint (oracle proofs) per the line-1 header guard — the withdraw legs are separate reference-read/auth gaps, also per the header.
- Non-spending purposes: the source's mint (:99) and withdraw (:214) endpoints have no purpose boundary on this surface (ABA-20); the file renders a spending shell, so those policy legs are recorded REJECTs here, not executable.
- Wire tag (r4 B3): the spending shell declares exactly one outer label, Withdraw AS CONSTR 0, matching the source withdraw redeemer PegInWithdrawRedeemer (types/peg-in.ak:113-117). No Mint label is declared (the mint redeemer belongs to the minting purpose); Close/CompletePegIn are nested ActionType tags (types/peg-in.ak:74, :85), not outer tags, and are not declared (no invented or merged tags, ABA-12).
- Withdraw arm (:214-495) wholly inexpressible — Close (:237-337: PegInDatum decode, authorize_action owner gate, is_entirely_after 30-day timeout, spi mpf.miss exclusion, CPI mpf.has membership, PIR-NFT burn and no-bridged-mint checks) and CompletePegIn (:338-495: PIR-NFT burn, sweep membership in spi_root, BIP-322 keypath verify over the sha2_256 binding digest, exact fBTC mint to recipient, CPI-trie insert/value/address invariants) — REJECT record. The mint endpoint (:99-212) is outside this spending shell's purpose: oracle reference-input read, ChainState decode, MPF block inclusion, tx merkle proof, deposit_binding_ok, created pin, output datum/asset-name/quantity checks — no arm, no accept; this unit ships no artifact (see RECORDED GAP above). (probe ABA-08-ctx-outputs.abas)
- Spend endpoint's same-script-withdrawal guard (:499-519) inexpressible (no withdrawals projection, no own-input scan); it shares CASE ELSE with the else fallback, so no dedicated leg exists. (probe ABA-08-ctx-inputs.abas)
- No USES: PegInDatum/BridgeState schemas live in bifrost/types/peg_in.ak and companion modules, not in the source file; a stand-in module would fabricate a construct (ABA-03; CU-083/CU-095/CU-225 precedent); the file's only DIM (line 168) is the refused Ctx.Mint projection.
- Validator parameters oracle_policy_id and config_nft_policy_id are not rendered: PARAMETER declarations exist in the legacy shell (probe ABA-13-foreach-ok.abas declares PARAMETERs) but cannot be consumed in a SPENDING CONTEXT body (probe ABA-20-param-select.abas → [ABAS-CTX-CORE]); Integer/key CONSTs spell as values (probes ABA-16-const-int.abas, ABA-16-const-key.abas) but no const literal is invented for the policy pins (FAM-2 open); ABA-24(3) datum relocation inapplicable: no datum decodes and the parameters change policy.
- Constants mint_tag 'BFR-mint-v1' (:32) and peg_in_close_timeout_ms 2_592_000_000 (:36) recorded in prose only — Integer/bytes CONSTs spell (probes ABA-16-const-int.abas, ABA-16-const-bytes.abas) but no consuming leg renders them (FAM-2 open decision).
- Source Aiken test suite (:526-1333) untranslated — corpus artifacts record on-chain policy only.
- Source acceptance (record, not a claim): the source accepts a block-confirmed bound mint, a never-swept/duplicate close, a BIP-322-authorized completion, and same-script withdrawal spends. This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Checks run: shasum -a 256 on the source (matches 68a46ce2...74c6); header token-order, comment-form, tab, ASCII and layout checks on the artifact. Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 168; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: License recorded exactly as the work order gives it — 'unknown' — never invented or upgraded; CU-226 is a W7 user-ruling promotion whose corpus license record I could not independently confirm (the pinned source file itself carries no license header); disclosed here per the license caveat. Row-subject judgment (r4 B3): the shell declares exactly one CASE leg, the authentic outer withdraw tag (Constr 0), while the spend endpoint's guard is unconditional and redeemer-less, so it sits under CASE ELSE with the else fallback; nested Close/CompletePegIn and purpose-foreign Mint carry no labels — a reviewer may prefer a dedicated spend leg; the choice is disclosed in the artifact prose. The purpose-header spelling follows multi-purpose precedent lines (e.g. 'minting/spending/rewarding (multi-purpose; built as spending)'); Aiken's withdraw endpoint is labeled 'rewarding' per CU-083/CU-050 usage. Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 168; no artifact ships.

## karda

- No minting/withdrawing combinator in the locked frozen extension list (KRD-15(2)): the source's mint (:99-212) and withdraw (:214-497) arms — all lifecycle policy content — are unstatable; CU-084/113/201/115 no-export posture.
- Spend arm also unregistered: its whole body needs the inputs view, credential unwrap, and withdrawals view (:505-518, KRD-15(5)/(6)); an empty policy body would be forbidden fail-open (KRD-17), and the combinator's required-Just datum fabricates a constraint the source's ignored Option<Data> does not state (KRD-15(3)).
- Redeemer dispatch (PegInWithdrawRedeemer → Close/CompletePegIn; ClosePegInProof → NeverSwept/Duplicate) is in-policy constructor dispatch, pre-lock route only (KRD-15(4)) — kept as contract.
- Reference-input fetch/auth/typed decode (read_bridge_state :50-77, oracle :118-125, Config :219-231) unstatable: no reference-inputs view, no expect/cast in artifact code (KRD-15(5)/(6), KRD-04).
- Bitcoin/crypto machinery unstatable (CU-229 survey record): sha256d, tx merkle proof, deposit_binding_ok, BIP-322 keypath verification, binding digest, byte concat/hex — kept as contract, no weaker surrogate. — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); concat landed; the sha256d/BIP-322 crypto machinery still block (no hash function: sha256d-style calls refuse KARD-E2905 unknown function); the tri-purpose claim stays as the unit's own recorded section states it (one purpose combinator per artifact, KARD-E2831; not re-derived in this round). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Mint/value/output inspection unstatable (KRD-15(5)/(6)): asset-name==input-ref-hash (:139), output token/datum checks (:142-150), minted-positive/burn-only dispatch (:105-116), [CLR-11] no-fBTC-on-close (:328-329), CPI value/address preservation equalities (:465-469) — kept as contract.
- Validity upper bound and integer addition unstatable (CU-089 record): createdPinnedToUpperBound takes the bound by parameter; closeTimeoutElapsed takes created+2_592_000_000 pre-summed.
- closeTimeoutElapsed strictness pinned by the source's own boundary test (:1076-1087), not by vendored stdlib source.
- Validator parameters oracle_policy_id/config_nft_policy_id remain named parameters only — no identity-literal spelling (KRD-12), no datum module to relocate into on the no-export path (KRD-19(3)).
- Source's Aiken test suite (:526-1333) not translated — outside artifact scope per campaign precedent.
- license: unknown recorded verbatim; W7 user-ruling promotion with empty corpus license record (see uncertainties).
- Net acceptance relation: no entry registered — artifact accepts nothing, rejects nothing; strictly stronger than the source, never weaker (KRD-17).

Lane uncertainties for the reviewer: License recorded exactly as given (unknown): CC-0226 is a W7 user-ruling promotion whose corpus license record is empty — disclosed here per the ask's caveat, never upgraded or invented. closeTimeoutElapsed's strict > is pinned by the source's own tests (:1076-1087), not by vendored aiken-stdlib source (interval.is_entirely_after upstream source not in the pinned checkout; not read). authorize_action's CardanoSignature arm is grounded in sibling authorizer.ak (facts only, off-surface, CU-083/CU-115 convention); the other four AuthorizationMethod arms are kept as contract. Reviewer stays queued — no self-acceptance. No route check run (work order forbids running the compiler); locked-form accepted-pending-route per A6, controller verifies at the integration gate.

## cardalog

- Whole-policy CLG-17 rung (b) reject-all: export declared, tag ladder kept, no clause — net acceptance strictly STRONGER than source (accepts nothing; source conditionally accepts all three handlers); not deployable in the source's place.
- No purpose constructor instantiated: only spending_script attested corpus-wide (197/197 code positions); would-be minting_script/1 and rewarding_script/1 heads do not exist (CU-084/CU-083 records); purpose carried in header token only.
- MPF trie proofs mpf.has/miss/insert/from_root (source :154-159, :277-281, :304-309, :384-389, :458-463, :471-475) have no Horn spelling (CU-229 record).
- Cryptography gapped: crypto.sha2_256 (:404), bip322.verify_keypath (:410-414), bip322.hex_lower (:408), utils.bitcoin_hash double-SHA256 (:152, :160; utils.ak:107).
- Reference-input reads gapped: oracle (:118-125), bridge-state singleton (:269-274, :373-378), Config (:219-223), CPI trie (:294-297) — no attested relation.
- Mint-field reads gapped: tokens/quantity_of over self.mint (:105-108, :313-329, :362-367, :478-482) — no attested mint relation.
- Asset-level value accounting gapped: value quantities (:142-146, :298-303, :419-423, :432-451) and without_lovelace preservation (:465-467); tx_output/2 (lovelace-only) not substituted.
- Input/output discovery gapped: find_input (:101-103), credential-filtered list.filter (:127-130, :232-235), safe_list_at positional reads (:294-297, :417, :427-444).
- Output-datum equality gapped (:148-150): the head exposes only the spent output's datum.
- Withdrawals-field scan gapped (:510-518) — the spend handler's whole gate has no attested relation.
- Self-script-hash decode gapped (:509) — no own-credential accessor exists.
- Redeemer payloads unexposed (types/peg-in.ak :25-40, :46-117): redeemer-pattern heads unattested; tx_redeemer_constr/1 yields only the current tag.
- Validity UPPER bound gapped (:194-195): only lower-bound views attested, so the [CLR-7] created pin has no spelling.
- Close NeverSwept timeout (:262-265) has a would-be tx_validity_strict_after/1 spelling but its operand datum.created + 2_592_000_000 is unreachable through the gaps — recorded, never instantiated (no CLG-16 pin binds: aiken/interval, not vodka/opshin).
- Owner-authorization combinator authorize_action/create_auth (:243-252; authorizer.ak:16,42) spans inputs/ref-inputs/withdrawals/signatories/mint — no Horn spelling; tx_signer/2 alone not substituted.
- ByteArray/serialisation/address equality gapped: bytearray.concat (:401-408), serialise_data (:403), un_i_data (:134-136), address == recipient (:418), address == Script(policy) filters (:129, :234).
- Protocol constants recorded, not instantiated (no expressible consumer): mint_tag 'BFR-mint-v1' (:29-32), peg_in_close_timeout_ms 2_592_000_000 (:34-36), 'BIFCFG'/'CPI'/'BSS'/'fSAT' (constants.ak:17,24,31,35).
- Validator parameters oracle_policy_id/config_nft_policy_id (:95-98) have no call site (all consuming legs gapped) — not relocated to a datum, no literals fabricated (CLG-19.3/CLG-10).
- Tag numbers 0/1 derive from Aiken declaration order in sibling types/peg-in.ak (:46-111) per the CU-089 precedent — not stated in the pinned source file itself.
- The `predicate/argument/determinism` directive forms used for the four tag facts are authority-sanctioned supplemental forms (LD-D3), not fixture-attested — pending-route (A6).
- Source's Aiken test module (:526-1333) and error strings are off-surface — not translated (no test/message channel on the locked skeleton).

Lane uncertainties for the reviewer: License recorded exactly as the ask gives ('unknown'); CU-226 is a W7 user-ruling promotion whose corpus license record is not affirmative — controller owns the registry value. Constructor tag numbers (Close=0/CompletePegIn=1, NeverSwept=0/Duplicate=1) are declaration-order facts read from the pinned sibling types/peg-in.ak (CU-089 precedent), not from the pinned source file itself. Net acceptance relation: strictly stronger (accepts nothing) — artifact must not be deployed in the source's place. Sibling-language artifacts (pascard/karda/abas, same directory, written this session) observed fail-closed with purposes header-only; cross-language token/posture reconciliation is controller business. Route check NOT run: per the work order this lane ran no builds, parsers, or compilers — the controller verifies; artifact is accepted-pending-route (A6).


## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: ONE tri-purpose validator (Minting + Spending + a withdrawal-coupled spending leg): a minting combinator is sanctioned (KRD-27 retired the KRD-15(2) minting bar) and KRD-05 still fixes exactly one purpose combinator; the spending leg is itself a real withdrawal-coupling check needing the unsanctioned withdrawals view, so it has no honest body alone — an accepting body would be the forbidden fail-open posture (KRD-17).
- Unblocks at: the withdrawals view + a sanctioned multi-entry form (the R3-purposes half retired with KRD-27, R3-MK lane merged 2026-10-08).
- Net acceptance relation: no entry is registered — the artifact accepts nothing and rejects nothing; the kernels never accept a transaction the source would reject (the artifact's own note).
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (updated): ONE tri-purpose validator (Minting + Spending + a withdrawal-coupled spending leg): a minting combinator is sanctioned (KRD-27 retired the KRD-15(2) minting bar) and KRD-05 still fixes exactly one purpose combinator; the spending leg is itself a real withdrawal-coupling check needing the withdrawals view. Unblocks at the withdrawals view (the R3-purposes half retired with KRD-27). R4-P2 parameterization finding: the census parameters oracle_policy_id and config_nft_policy_id are identity-valued (PolicyIds) — KRD-12/SUB-PARAM-1 forbid identity values in source AND sidecar (FAM-2 unchanged); the expressible kernels take relocated values as lambda binders, not declared script parameters.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #8: - Oracle reference input located by address-keyed stand-in WS-ORACLE-HASH, not the source's oracle-token find; no reference-input value probe exists for the token gate.
- pascard #2: - mint handler dropped entirely (disclosed alternative): the burn-only arm ([] -> True, peg-in.ak:109-115) and the single-mint arm's twelve conjunctions (:198-208) are all inexpressible (oracle ref-input lookup PAS-15(8), ChainState decode PAS-15(3), script-output match PAS-12/PAS-15(10), amount>0/name-equality PAS-15(11), value quantities PAS-15(12), MPF block inclusion :152-159, tx merkle proof :160-169, deposit_binding_ok :179-186, created-pinned-to-finite-upper-bound :194-197 CLR-7).
- pascard #7: - CompletePegIn fail-closed (PAS-19(b), CU-128 nobody mechanism): every leg inexpressible (CPI-8 single-NFT auth + burn :362-367, CPI-10 singleton ref input :50-77/:373-378, CPI-9 swept membership :384-389, CPI-3 BIP-322 taproot signature over the constructed digest :400-414 - a Bitcoin Schnorr check, not a Cardano signer, so SignedBy would fabricate, CPI-6 recipient binding + exact amount :417-423/:478-482, CPI-trie insert/exclusion/value-address constancy :432-475) - all completions reject; disclosed liveness loss.
- adabasic #2: - Mint leg (:99-212) wholly inexpressible — oracle reference-input read, ChainState decode, MPF block inclusion, tx merkle proof, deposit_binding_ok, created pin, output datum/asset-name/quantity checks — REJECT fail-closed.
- karda #4: - Reference-input fetch/auth/typed decode (read_bridge_state :50-77, oracle :118-125, Config :219-231) unstatable: no reference-inputs view, no expect/cast in artifact code (KRD-15(5)/(6), KRD-04).
- cardalog #5: - Reference-input reads gapped: oracle (:118-125), bridge-state singleton (:269-274, :373-378), Config (:219-223), CPI trie (:294-297) — no attested relation.
- cardalog #15: - Owner-authorization combinator authorize_action/create_auth (:243-252; authorizer.ak:16,42) spans inputs/ref-inputs/withdrawals/signatories/mint — no Horn spelling; tx_signer/2 alone not substituted.

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.
