# LIMITATIONS — CU-051-encoins-core-aiken

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Spending ledgerValidatorCheck (source 172-184) is the dropped subject: one LINKAGE purpose per artifact (LD-C3); its has_key(redeemers, Mint(policyId)) leg has no locked spelling either (CBL-25)
- cond0's actual == inputs leg (85) not restated: no list iteration/length intrinsic and no structural list equality (CBL-25); minted token names cannot be enumerated (the CU-023/CU-040 gap class)
- cond1 (88) restated (W3 review round 1, F-1: the earlier CALL-table-only gap record rested on a false expressibility premise and is withdrawn): the FUNCTION route ships the leg — CONSTR-DATA/LIST-DATA/SERIALISE-DATA/SHA2-256/VERIFY-ED25519-SIGNATURE are all in the GRAMMAR §6 catalogue and the base-pin FUNCTION dispatch (src/cps/transform_expr.ml) — spelled as the CU-086 W1-accepted MOVE-FUNCTION chain (its review ruling R-2) in the bank_11 nesting form, rebuilding hashRedeemer's sha2_256(serialise_data((params, input, proofHash))) byte-exactly (an Aiken 3-tuple serialises as Constr 0, the encoding the LINKAGE already declares)
- verifierPKH is instantiated as the disclosed deployment placeholder WS-VERIFIER-PKH PIC X(32) VALUE SPACES (CBL-30(3), the CU-084/CU-086 convention; ed25519 public keys are 32 bytes, CBL-22): no key literal fabricated; with the placeholder unresolved the condition-1 check fails on every redeemer — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — VERIFIER-PKH as a declared leading Data binder with the verifier's 32-byte key applied from the sidecar; the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- VALIDATE SIGNATURE (the tx signatory set) stays unused: a semantic swap for the raw-payload ed25519 verification (CBL-17's raw-payload builtin is the spelling used instead)
- cond2 (92-100) not restated: no reference-input value probes, no whole-Address equality, and the beacon is an undeclarable Value parameter (CBL-25)
- cond3/cond4 (127, 130) not restated: no value merge/construction/equality spelling; ledgerAddr undeclarable
- cond5 (132, helpers 45-63) not restated: no per-output asset census or exact-lovelace probe
- cond6 (134-151) not restated: value construction/arithmetic unavailable; changeAddr undeclarable
- cond7 (154-161) not restated: per-asset quantity enumeration gap (no inner-map or list iteration)
- Validator parameter beacon (Value) not declared (CBL-30(3)): a minting policy has no datum to relocate to and its only consumers (cond2's beacon containment) are recorded gaps (the CU-048 precedent); verifierPKH is no longer in this class — declared as the placeholder above
- Redeemer addresses and assets-list pair elements carried opaque: no whole-Address spelling and no exact PIC for arbitrary-length ByteArray asset names (CBL-25)
- Net acceptance relation: the artifact accepts nothing — strictly stronger than the source (reject-all, CBL-28(b), the CU-001 shape); the census legs, the redeemer boundary shape and the spelled condition-1 chain are exact restatements, and with the placeholder key unresolved the signature check fails on every redeemer, so net acceptance is unchanged from the all-gaps reading
- Deep-typed LINKAGE REDEEMER (TAG 0 with children) is a first-instance form for the campaign (prior artifacts kept the redeemer opaque); justified by LD-C3's atomic boundary check
- Locked-surface forms are expected to be rejected by today's pre-lock route (plan §8 A6, accepted-pending-route); the controller owns the route check

Lane uncertainties for the reviewer: Aiken tuple-to-Constr 0 Data encoding is assumed for the redeemer's alias-of-tuple types (37-38, 75) and now also for the rebuilt (params, input, proofHash) triple's serialisation; it underlies the LINKAGE shape and the condition-1 chain and was checked against Aiken's documented Data encoding, not executed. The deep-typed LINKAGE REDEEMER (TAG 0 with children) is a first-instance form for this campaign (prior artifacts kept the redeemer opaque); justified by LD-C3's atomic boundary check but unexercised by LOCK/FC. The round-1 review (F-1, REVISE) established that the FUNCTION route — not the CALL table — is the shipped spelling for the serialise-data leg, falsifying the earlier record's expressibility premise (the CALL-table half of the old claim was true; the conclusion drawn from it was not); cond1 is now spelled accordingly and the CU-020-adjudication citation is gone. Scratch carriers WS-TRIPLE/WS-CBOR are USAGE DATA (data-domain FUNCTION results; the triple's CBOR is unbounded and no variable-length PIC exists, CBL-25). Parser acceptance was not run (lane law forbids it); route status is the controller's.


## pascard
- Lane l88 r27 (batch C4, verified centrally):
- RECORDED GAP: this unit ships no artifact. cond1 verify_ed25519_signature(verifierPKH, sha2_256(serialise_data((params,input,proofHash)))) is replaced by a tx-witness stand-in plus an unsatisfiable zero-key const: the unit rejects every source-shaped input (CU-051.prefail.json logs the two accept-mismatches). No source literal exists for verifierPKH; nothing is fabricated.
- Honest guard: require(EncoinsProofSignatureValid(ctx.TxInfo)), naming the redeemer-bound ed25519 check. Expressible prefix kept: MintsExactlyOne.
- Measured refusal: proposed-CU-051.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 133:11; no artifact is written. See CU-051.verification.md for commands, exits and the runner logs.
- Batteries: CU-051.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-051.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- Sibling spending validator ledgerValidatorCheck (encoins.ak:168-184) untranslated - one-artifact lane law (I-6) forbids a second program (PAS-01); its only policy has_key(rdmrs, Mint(policyId)) (:180-182) reads the redeemer list for purpose membership (PAS-13/PAS-11); a rendering without that read is a bare fail-open accept; dropped as the disclosed alternative (PAS-20, CU-020 precedent).
- cond0's actual == inputs (minted list equals redeemer-declared list, :84-85) dropped: list equality over the two lists stays unwritten [CAP:LOOPS]; the redeemer-declared list binds via constr (CU-022 precedent) with the mint-side comparison needing mint reads [CAP:MINT] (PAS-13 noted for the payload ride).
- cond1 substituted, not translated: verify_ed25519_signature(verifierPKH, hashRedeemer(red), sig) (:88) has no signature or serialise form (PAS-13); stand-in Context.Tx.SignedBy(verifier) is weaker (tx witness, not the redeemer-bound ed25519 over sha2_256(serialise_data((params,input,proofHash))), :40-43) yet also demands evidence the source does not (tx witness).
- verifierPKH validator parameter (:21-22, without a source literal anywhere in the file) relocated to the typed 56-zero placeholder const verifier (PAS-21(3)); ByteArray nominally coarsened to PaymentKeyHash (PAS-15(10)) - an instance/trust-model change.
- Beacon Value parameter (EncoinsPolicyParams, :21-22) unmapped: no Value type or validator-parameterization form (PAS-15(12)). [CAP:VALUE-SUM]
- cond2 (a reference input at the Ledger address holds the beacon, :91-100) dropped: no reference-input access, address comparison, or Value arithmetic (PAS-15(11)/(12)). [CAP:REF-INPUT] [CAP:VALUE-SUM] [CAP:ARITH]
- cond3/cond4 Wallet/Ledger-mode conservation (:103-130) dropped: no input/output scanning (PAS-12), no merge/negate/from_lovelace/value-equality forms (PAS-15(11)/(12)); the deposits fold (:79) and ADA multiplier (:77-78) are loops/arithmetic (PAS-15(6)/(11)). [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM] [CAP:ARITH] [CAP:LOOPS]
- cond5 ledger output-shape recursion (:45-63, :132) dropped: functions/recursion (PAS-15(7)).
- cond6 fees-and-deposits payment to the change address (:135-151) dropped: redeemer payload feesWithSign binds via constr (CU-022 precedent) with uses needing abs/arithmetic [CAP:ARITH] and output scan [CAP:OUTPUT-SCAN] (PAS-12); the if-expression ships, so the branch shape is expressible and the operand legs are the dropped part.
- Own-policy symbol equality expect Mint(encoinsSymb) = context.purpose (:73) and policies(vMint) == [encoinsSymb] (:85) dropped: no OwnPolicyId form (PAS-11) and no parameterization; own-symbol confinement survives only via MintsExactlyOne's own-policy reading. [CAP:MINT]
- cond7 batch arm (N tokens each |1|, :154-161) tightened to exactly one token at quantity 1 (MintsExactlyOne): stronger, liveness loss for every source-valid burn and multi-asset mint (disclosed).
- Redeemer EncoinsRedeemerOnChain 4-tuple (:37-38) unbindable: no redeemer declaration/dispatch, acceptance is redeemer-independent (PAS-13); not an enum, so PAS-18 does not apply.
- Source constants minAdaTxOutInLedger=4000000 and minMaxAdaTxOutInLedger=1000000000 (:16,:18) recorded in the header, not instantiated - the dropped legs are their only uses (CU-048 precedent).
- Source error strings dropped: a failed require aborts silently (no reject channel, PAS-07).
- Net acceptance relation vs the source minting policy on the artifact's re-spelled evidence: neither weaker nor stronger - weaker corners (a single +1 mint with verifier tx witness passes without list-match/beacon/conservation/output-shape/fee evidence; any redeemer value accepted) and stronger corners (burns and multi-asset mints rejected; tx-level verifier witness demanded) are spelled in the artifact header.

Lane uncertainties for the reviewer: 1) At the pinned commit the policy body references encoinsSymb (:73,:85) though that name is declared only as the sibling validator's parameter (:172); I read it as the policy's own id by intent and could not compile the Aiken source to confirm (corpus execution is out of lane scope). The sibling cardalog artifact (same unit dir, pre-existing) resolves it the same way ('bound from the purpose'). 2) MintsExactlyOne's exact route semantics are attested by the accepted CU-020 artifact (one token at quantity 1 under the own symbol), but whether it also constrains other policies' mints is route-internal; no compiler was run (lane law: the controller verifies). 3) The SignedBy-for-ed25519 stand-in is a PAS-19(b) judgment: it demands tx-witness evidence the source does not demand while failing to bind evidence to the redeemer contents; the alternative (leave cond1 unmapped, bare fail-open) was rejected as authorizing unverified issuance.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(verifier). Verdict battery pairs-5.json CU-051 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.
## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 79 (`DIM LedgerInputs AS Integer = Ctx.Inputs`); the gap needs a source guard per the line-1 comment.
- Diagnostic-vs-capability note: the diagnostic is a shape refusal (only `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator is sanctioned); the gap is the paired-mint redeemer proof via the TxInfo.redeemers projection per the line-1 comment.
- Minting-policy leg unrendered: MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas); heading encoinsPolicyCheck (encoins.ak:65-165) as a spending validator would swap its purpose, so it is carried by the artifact header only.
- cond0 (minted token list equals redeemer deposit list and no other policy mints; encoins.ak:84-85) inexpressible: whole-mint census and token-list equality exceed per-asset exact pins (probe ABA-20-spend-mint-watch.abas); no tx mint-field projection.
- cond1 (ed25519 verifier signature over sha2_256(serialise_data(...)); encoins.ak:40-43,88) inexpressible: sha2_256 spells (probe ABA-20-sha2-ok.abas) but the serialise_data byte-framing and the ed25519 verification exceed that pin — no serialisation or signature-verification predicate spells here.
- cond2 (some reference input at ledgerAddr holds the beacon; encoins.ak:91-100) inexpressible: no reference-input or value merge/negate projection. (probe ABA-08-ctx-inputs.abas)
- cond3/cond4 Wallet/Ledger-mode balance equalities (encoins.ak:127,130) inexpressible: no input/output value merge/equality or abs/scaling legs (per-asset predicates and Int arithmetic spell per probes ABA-20-value-predicate.abas, ABA-20-let-arith.abas).
- cond5 (per-output lovelace/asset-count ladder via recursive checkLedgerOuputValue1/2; encoins.ak:18,45-63,132) inexpressible: general per-output iteration refuses (probe ABA-13-foreach.abas) and recursion refuses (probe ABA-20-recursion.abas); named FUNCTIONs (probe ABA-20-function-ok.abas) and the bounded paid-to+SUM scan (probe ABA-13-foreach-ok.abas) spell but cannot carry the ladder.
- cond6 (protocol skim covered by a changeAddr output; encoins.ak:134-151) inexpressible: no output-address or lovelace predicates (OUTPUT_PAID_TO family is pre-lock, ABA-20).
- cond7 (every minted/burnt quantity abs==1; encoins.ak:154-161) inexpressible: no mint-value enumeration or abs leg (Int arithmetic spells per probe ABA-20-let-arith.abas).
- Ledger leg's sole condition has_key(info.redeemers, Mint(policyId)) (encoins.ak:178-182) inexpressible: locked context exposes only Signers/ValidityStart/Datum (ABA-08); the leg keeps its REJECT statement below the check refusal (unreached; ABA-22 rung b) since spelling an accept would authorize unverified ledger-UTxO spends. The unit ships nothing, so no fail-closed posture is deployed.
- Recorded gap: the unit ships no artifact; nothing is accepted, rejected, or fail-closed by it. The source conditionally accepts verifier-signed, correctly balanced ENCOINS operations and their paired ledger spends.
- Validator parameters (beacon: Value, verifierPKH: ByteArray, policyId: PolicyId) have no locked parameter form (ABA-24.3); used only inside gapped conditions, so recorded in the header, not datum-relocated, with no key/policy literal fabricated (ABA-16, FAM-2).
- Void datum/redeemer ignored: no USES module or DIM declared (no Void schema exists, ABA-03; CU-084 datum-agnostic convention).
- Source constants minAdaTxOutInLedger=4000000 and minMaxAdaTxOutInLedger=1000000000 (encoins.ak:16,18) unrepresented (Int CONST literals unattested; ByteString/key-hash CONSTs spell per probes ABA-16-const-bytes.abas, ABA-20-keyhash-eq.abas; FAM-2 open decision); consumed only by gapped conditions.
- Helper encoins_core_aiken/value_extra.isNonnegativeValue (encoins.ak:14) lies outside the pinned source path; its non-negativity checks are covered by the value-inspection gaps above.
- No parser/build run per the work order (controller verifies): locked-surface artifact is accepted-pending-route pending the controller's route check.

Lane uncertainties for the reviewer: Reviewer token written verbatim from the ask ('queued (a senior review is pending; you never self-accept)'); sibling CU-048 carries only 'queued' — controller may normalize. purpose is 'minting+spending', matching the cardalog sibling for this unit and the ask's 'spending/minting' example for a two-purpose file. Header keys are lowercase exactly as the ask lists them (ABA-02's PascalCase keys are convention, not syntax; sibling artifacts use lowercase). The minting leg is dropped, not mis-purposed — the cardalog sibling made the identical disposition; no locked heading exists under which a second validator could be rendered. No parse route or build was run (work order forbids); route acceptance is the controller's check.

## karda

- Mint endpoint encoinsPolicyCheck (encoins.ak:65-166) has no locked statement: a minting combinator is sanctioned since KRD-27 (R3-MK lane, merged 2026-10-08; KRD-15(2) minting half retired); no entry stated or exported (recorded gap stands, CU-084/CU-201 disposition); cond0-cond7 and the encoins.ak:164 conjunction are kept as contract-not-code header comments — open improvement (R3-MK report §5: the mint-quantity leg is now hostable; Value algebra and crypto primitives still block), not pursued in this lane.
- Spend endpoint ledgerValidatorCheck (encoins.ak:172-184) has no locked statement either: its datum is the source's Void (no attested zero-field constrType spelling; KRD-14/KRD-15(3)) and its sole check needs the TxInfo redeemers view, ScriptPurpose value construction of Mint(policyId), and dict has_key (KRD-15(6)).
- Net acceptance relation against the source: strictly stronger, vacuously — the artifact registers no entry and admits nothing, so its stated acceptance set is empty, a strict subset of the source's.
- Validator parameters par (beacon Value, verifierPKH ByteArray) and policyId are recorded gaps (KRD-19(3)): no Value spelling and no frozen byte-array/key-hash literal (KRD-12); not relocated (no datum module exists here) and not left unresolved symbols.
- No expressible fragment extracted: every leg depends on unsanctioned mint inspection, Value algebra (merge/negate/from_lovelace/lovelace_of/flatten/policies/tokens/add), redeemer access (KRD-15(4)), or the primitives verify_ed25519_signature/sha2_256/serialise_data; a standalone restatement would be decoration (CU-201 rule).
- KRD-16 n/a: the source carries no validity-range leg, so no time fence is mapped.
- Syntax route not run (ask forbids running parsers/compilers; controller verifies). In-session checks run: shasum -a 256 (source hash matched exactly), grep/head/wc shape checks (header token order OK; every content line a q slash comment).
- No semantic-equivalence claim: policy decisions are preserved as documentation; the artifact's on-chain behavior is absence of an entry, per the stated net relation.

Lane uncertainties for the reviewer: Aiken `expect Mint(encoinsSymb) = context.purpose` (encoins.ak:73) is read as the standard purpose pattern-binding of the policy's own symbol — no other binding of encoinsSymb exists in the first validator block, so a free-variable reading would not compile; verified against Aiken idiom, not a compiler (none run, per ask). Purpose-token order: I wrote `minting/spending` primary-first (the spend endpoint merely gates on the mint); all 10 attested dual-purpose karda artifacts happen to read `spending/minting` — order there follows each file's primary. Sibling clog lane wrote `minting+spending` (plus separator); controller reconciles the unit convention. isNonnegativeValue semantics taken from sibling value_extra.ak:11-13 in the same snapshot. Syntax route not run: ask forbids parsers/compilers; artifact is comments-only so there is no executable surface to check; the route rejects the locked surface at base commit anyway (style-guide verification note).

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-051-karda)

- Locked rewrite landed: anyValidator with the Minting purpose cast for the file's primary policy (the mint endpoint; the R3 blocker (KRD-15(2)) is retired and the own policy id derives from the ScriptInfo (m`currencySymbol, FAM-2)). The module is refused at the first locked view cond0 needs: `karda check` exits 1 with the located `KARD-E2827 ... unknown TxInfo view `tx`mint`` (line 138) -- the whole mint map read against which the redeemer's inputs list would be compared (recorded-gap note's first named mint need). The recorded gap stays a gap; nothing is fabricated.
- cond0 remainder (still missing): the equality itself needs the redeemer side, and the redeemer never reaches a locked policy (KRD-15(4)); the per-name scalar views and censuses cannot state the list equality without it. Stated after the whole-mint read, so the checker stops at the whole-mint read first; recorded here, not silenced.
- cond1-cond7 remainder (still missing): cond1 needs the crypto/hash primitives (KARD-E2905 class); cond2-cond6 need Value algebra, reference-input value probes and whole-Address comparison; cond7 needs per-asset quantity enumeration. No fragment extracted (CU-201 rule: every quantity is read from the mint field or the redeemer).
- Spend endpoint remainder (still missing): Void datum has no attested constrType spelling (KRD-14, KRD-15(3)); its sole check needs the TxInfo redeemers view, ScriptPurpose construction of Mint(policyId), and dict has_key (KRD-15(6)). No entry stated for it.
- Validator parameters stay recorded gaps (KRD-19(3)): beacon (Value) and verifierPKH (32-byte ed25519 key, outside the FAM-2 28-byte key-hash spelling) and the spend endpoint's policyId -- no placeholder invented.
- Net acceptance: the checker refuses the module, so it admits nothing; the source rule (wallet- and ledger-mode mint/spend pairs meeting the seven conditions and the redeemers gate) is contract prose. No weaker surrogate (CU-201 law).

## cardalog

- Minting policy (source lines 65-165) has no clause and no entry: the Mint purpose has no locked head constructor (would-be minting_script/1) and a spending_script head would swap the purpose — leg carried header-only (CU-201/CU-084 disposition).
- cond0 (minted tokens == redeemer deposit list, single-policy mint; lines 84-85) inexpressible: no tx mint-field relation, no token-list equality.
- cond1 (verifier ed25519 signature over sha2_256(serialise(redeemer payload)); lines 40-43, 88) inexpressible: no crypto or hash-of-serialisation relation, no redeemer-payload head (CLG-15).
- cond2 (reference input at ledgerAddr holding beacon; lines 91-100) inexpressible: no reference-input, output-address, or Value relations; beacon parameter has no expressible use.
- cond3/cond4 (Wallet/Ledger value balance at the ledger address; lines 102-130) inexpressible: no input/output value relations at a script address, no Value merge/negate; amounts ride the unreadable redeemer.
- cond5 (produced ledger value shapes: 1000000000/4000000 lovelace and 2-asset bounds; lines 18, 45-63, 132) inexpressible: no output-value or asset-count relations.
- cond6 (protocol skim covered by mint or a changeAddr output; lines 134-151) inexpressible: redeemer amounts, multiplication, and the change-address output scan are all unattested.
- cond7 (every minted quantity abs == 1; lines 154-161) inexpressible: no mint-field relation.
- Ledger gate body has_key(redeemers, Mint(policyId)) (lines 178-182) inexpressible: no tx redeemers-list relation (the CU-084 recorded gap); spelled as declared clauseless ledger_mint_redeemer_present/1 — net fail-closed.
- Deviation (disclosed): reject-all spelled as entry clause + LD-D3-declared clauseless helper rather than zero-clause export or no-export; net acceptance unchanged — accepts nothing.
- Parameters beacon: Value, verifierPKH: ByteArray (ed25519 key, not a 28-byte PKH so pkh/1 cannot carry it), policyId: PolicyId have no locked form and no expressible call site — recorded, not relocated, not instantiated, no fabricated literals (CLG-19.3).
- Net acceptance relation (CLG-17): strictly STRONGER than the source — the artifact accepts nothing where the source conditionally accepts verifier-signed, correctly balanced operations and their paired ledger spends.
- Helper module encoins_core_aiken/value_extra (isNonnegativeValue, line 14) is outside the pinned source path; its checks fall inside the recorded value-relation gaps (not translated).
- Accepted-pending-route per A6: the locked surface fails today's check route (HARNESS.md baseline 2026-09-22); lane ran no builds/parsers/compilers — the controller verifies.

Lane uncertainties for the reviewer: The reject-all spelling is this unit's judgment call: CLG-17 sanctions "reject-all as the entry relation ... no satisfying clause" and "no-export", but no accepted cardalog artifact exports an entry whose body always fails via a declared clauseless helper. I chose the helper: the entry keeps its schema-checked clause head (CLG-03), the missing condition is named and LD-D3-declared, and an always-failing body is ordinary Prolog failure — no new syntax. A reviewer preferring a bare no-clause export or no-export can delete clause+helper without changing net acceptance (still accepts nothing). Today's check route rejects all locked forms (A6 accepted-pending-route), so neither spelling is machine-verified; per the work order this lane ran no builds, parsers, or compilers — the controller verifies. Aiken Void datums on-chain are Constr 0 []; the head leaves the datum polymorphic (_Datum), matching CU-084.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (unchanged): both endpoints wholly inexpressible — the mint endpoint's seven conditions need mint inspection, Value algebra and ed25519/sha2_256 crypto; the spend endpoint's datum is the source's Void (no attested constrType spelling) and its sole check needs the TxInfo redeemers view and ScriptPurpose construction (R3/R4 classes). R4-P2 parameterization finding: the census bullet's parameters par (beacon Value, verifierPKH ByteArray) and policyId split two walls — the Value/ByteArray payloads are non-integer Data the landed KRD-29 channel cannot consume (declared parameters read as integer bounds through unIData; a parameter datum-destructuring form is the unblocking stage), and policyId/verifierPKH are identity values, unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged).
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #6: - cond2 (92-100) not restated: no reference-input value probes, no whole-Address equality, and the beacon is an undeclarable Value parameter (CBL-25)
- pascard #6: - cond2 (a reference input at the Ledger address holds the beacon, :91-100) dropped: no reference-input access, address comparison, or Value arithmetic (PAS-15(11)/(12)).
- adabasic #4: - cond2 (some reference input at ledgerAddr holds the beacon; encoins.ak:91-100) inexpressible: no reference-input or value merge/negate projection.
- cardalog #4: - cond2 (reference input at ledgerAddr holding beacon; lines 91-100) inexpressible: no reference-input, output-address, or Value relations; beacon parameter has no expressible use.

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
