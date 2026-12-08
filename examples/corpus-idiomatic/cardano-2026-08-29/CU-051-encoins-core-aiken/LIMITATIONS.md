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

- Lane w3d3 (FAITHFUL, 2026-12-09, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. One dual-purpose script carries both source validators. MINTING (encoinsPolicyCheck) spells every conjunct of encoins.ak:164 in source order: cond0 (the mint holds exactly one policy, the own one, and its token map equals the redeemer deposit map in order), cond1 (real ed25519 over sha2_256 of the serialised redeemer triple params/input/proofHash, the signed bytes rebuilt as 0x9f ++ the three element serialisations ++ 0xff), cond2 (a reference input at the ledger address holds at least the beacon), cond3/cond4 (Wallet and Ledger mode value equalities as per-(policy, token) totals over the Void-inline-datum outputs at the ledger address, the ledger inputs keeping at least 4000000 lovelace, the mint in Ledger mode and the ADA term v*1000000, plus deposits*4000000 in Ledger mode), cond5 (the first produced ledger output has at most 2 assets and at least 1000 ADA, every later one exactly 2 assets and exactly 4 ADA), cond6 (the skim v*1e6 + abs(fees)*1e6 + depositsOrZero*4e6 is non-negative or an output at changeAddr covers it) and cond7 (every minted or burnt quantity has abs 1). SPENDING (ledgerValidatorCheck) accepts iff the transaction redeemers map holds Mint(policyId) = Constr 0 [policyId], ignoring the Void datum and Void redeemer; other purposes reject. The redeemer is read on its original wire shape, the Aiken 4-tuple as a Data list with the deposits as a Data map (rows acc-m01-ledger-mode-signed-2-deposits-balanced, acc-m02-wallet-mode-signed-balanced-by-v, acc-m54-ledger-mode-burn-one-unit-abs, acc-l01-ledger-spend-mint-policy-redeemer-present accept; rows rej-m03-ledger-mode-no-reference-input, rej-m12-two-units-minted-redeemer-deposit-list, rej-m16-wallet-mode-signature-by-another-key, rej-m19-ledger-mode-produced-ada-short-by, rej-m37-second-produced-output-5-ada-plus, rej-m45-v-3-fees-2-no-change, rej-m53-wallet-mode-mint-2-units-one, rej-l02-ledger-spend-no-redeemers reject). The parameter tuple par = (beacon Value, verifierPKH) rides as two script parameters (beacon, verifier) and EncoinsLedgerValidatorParams { policyId } as the third (ledgerParams), all valued from r37-batteries/CU-051.params.json. 68 rows (24 accepts, 44 rejects), default and -O1 agree.
- Disclosed out-of-battery corners (lane w3d3): Aiken Value equality needs both sides in canonical form; ledger Values are, so equality of per-key totals is the same relation; a transaction whose ADA term is exactly zero depends on the stdlib merge of zero entries and is not asserted; isNonnegativeValue (library value_extra.ak, read at the pinned commit, not in the pinned blob) is applied to ledger output values whose quantities the ledger keeps positive, so the artifact checks the entries the arithmetic adjusts (the ADA term of a spent input and of a change output, and every beacon key) and does not re-check the other entries for negativity; the original is built against a V2 context, so every verdict is a source-derived oracle fed through V3 contexts (the V3 mint has no zero ADA entry); the redeemer is decoded by position where it is read (proof hash and signature forced to bytes, fees and v to integers), extra list elements and the shape of the two addresses beyond equality are not asserted by any row; the deployment tuple par is split into two parameters.
- Datum encoding, consumed-subset rows (decided subset rule, review r31 B2(a)): the source Void datum is Constr 0 [] with zero fields. The spending validator never reads its datum. _datum: Void (encoins.ak:174), so the spending rows acc-l01-ledger-spend-mint-policy-redeemer-present, acc-l05-ledger-spend-spending-redeemer-then-mint and acc-l07-ledger-spend-mint-policy-present-redeemer carry the Constr 0 [] datum of the source type. The datum-shape check anchors instead on the only declared record. EncoinsLedgerValidatorParams (encoins.ak:168-170) has one field policyId and is the validator parameter bound from the params sidecar, not the spending datum, so those rows fall under the consumed-subset rule. The row acc-l06-ledger-spend-mint-policy-present-datum carries a non-Void integer datum, a datum encoding the source never decodes, and the artifact ignores it as well.
- (retired form, superseded w3d3) Lane l88 r27 (batch C4, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: this unit ships no artifact. cond1 verify_ed25519_signature(verifierPKH, sha2_256(serialise_data((params,input,proofHash)))) is replaced by a tx-witness stand-in plus an unsatisfiable zero-key const: the unit rejects every source-shaped input (CU-051.prefail.json logs the two accept-mismatches). No source literal exists for verifierPKH; nothing is fabricated.
- (retired form, superseded w3d3) Honest guard: require(EncoinsProofSignatureValid(ctx.TxInfo)), naming the redeemer-bound ed25519 check. Expressible prefix kept: MintsExactlyOne.
- (retired form, superseded w3d3) Measured refusal: proposed-CU-051.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 133:11; no artifact is written. See CU-051.verification.md for commands, exits and the runner logs.
- (retired form, superseded w3d3) Batteries: CU-051.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-051.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- (retired form, superseded w3d3) Sibling spending validator ledgerValidatorCheck (encoins.ak:168-184) untranslated - one-artifact lane law (I-6) forbids a second program (PAS-01); its only policy has_key(rdmrs, Mint(policyId)) (:180-182) reads the redeemer list for purpose membership (PAS-13/PAS-11); a rendering without that read is a bare fail-open accept; dropped as the disclosed alternative (PAS-20, CU-020 precedent).
- (retired form, superseded w3d3) cond0's actual == inputs (minted list equals redeemer-declared list, :84-85) dropped: list equality over the two lists stays unwritten [CAP:LOOPS]; the redeemer-declared list binds via constr (CU-022 precedent) with the mint-side comparison needing mint reads [CAP:MINT] (PAS-13 noted for the payload ride).
- (retired form, superseded w3d3) cond1 substituted, not translated: verify_ed25519_signature(verifierPKH, hashRedeemer(red), sig) (:88) has no signature or serialise form (PAS-13); stand-in Context.Tx.SignedBy(verifier) is weaker (tx witness, not the redeemer-bound ed25519 over sha2_256(serialise_data((params,input,proofHash))), :40-43) yet also demands evidence the source does not (tx witness).
- (retired form, superseded w3d3) verifierPKH validator parameter (:21-22, without a source literal anywhere in the file) relocated to the typed 56-zero placeholder const verifier (PAS-21(3)); ByteArray nominally coarsened to PaymentKeyHash (PAS-15(10)) - an instance/trust-model change.
- (retired form, superseded w3d3) Beacon Value parameter (EncoinsPolicyParams, :21-22) unmapped: no Value type or validator-parameterization form (PAS-15(12)). [CAP:VALUE-SUM]
- (retired form, superseded w3d3) cond2 (a reference input at the Ledger address holds the beacon, :91-100) dropped: no reference-input access, address comparison, or Value arithmetic (PAS-15(11)/(12)). [CAP:REF-INPUT] [CAP:VALUE-SUM] [CAP:ARITH]
- (retired form, superseded w3d3) cond3/cond4 Wallet/Ledger-mode conservation (:103-130) dropped: no input/output scanning (PAS-12), no merge/negate/from_lovelace/value-equality forms (PAS-15(11)/(12)); the deposits fold (:79) and ADA multiplier (:77-78) are loops/arithmetic (PAS-15(6)/(11)). [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM] [CAP:ARITH] [CAP:LOOPS]
- (retired form, superseded w3d3) cond5 ledger output-shape recursion (:45-63, :132) dropped: functions/recursion (PAS-15(7)).
- (retired form, superseded w3d3) cond6 fees-and-deposits payment to the change address (:135-151) dropped: redeemer payload feesWithSign binds via constr (CU-022 precedent) with uses needing abs/arithmetic [CAP:ARITH] and output scan [CAP:OUTPUT-SCAN] (PAS-12); the if-expression ships, so the branch shape is expressible and the operand legs are the dropped part.
- (retired form, superseded w3d3) Own-policy symbol equality expect Mint(encoinsSymb) = context.purpose (:73) and policies(vMint) == [encoinsSymb] (:85) dropped: no OwnPolicyId form (PAS-11) and no parameterization; own-symbol confinement survives only via MintsExactlyOne's own-policy reading. [CAP:MINT]
- (retired form, superseded w3d3) cond7 batch arm (N tokens each |1|, :154-161) tightened to exactly one token at quantity 1 (MintsExactlyOne): stronger, liveness loss for every source-valid burn and multi-asset mint (disclosed).
- (retired form, superseded w3d3) Redeemer EncoinsRedeemerOnChain 4-tuple (:37-38) unbindable: no redeemer declaration/dispatch, acceptance is redeemer-independent (PAS-13); not an enum, so PAS-18 does not apply.
- (retired form, superseded w3d3) Source constants minAdaTxOutInLedger=4000000 and minMaxAdaTxOutInLedger=1000000000 (:16,:18) recorded in the header, not instantiated - the dropped legs are their only uses (CU-048 precedent).
- (retired form, superseded w3d3) Source error strings dropped: a failed require aborts silently (no reject channel, PAS-07).
- (retired form, superseded w3d3) Net acceptance relation vs the source minting policy on the artifact's re-spelled evidence: neither weaker nor stronger - weaker corners (a single +1 mint with verifier tx witness passes without list-match/beacon/conservation/output-shape/fee evidence; any redeemer value accepted) and stronger corners (burns and multi-asset mints rejected; tx-level verifier witness demanded) are spelled in the artifact header.

- (retired form, superseded w3d3) Lane uncertainties for the reviewer: 1) At the pinned commit the policy body references encoinsSymb (:73,:85) though that name is declared only as the sibling validator's parameter (:172); I read it as the policy's own id by intent and could not compile the Aiken source to confirm (corpus execution is out of lane scope). The sibling cardalog artifact (same unit dir, pre-existing) resolves it the same way ('bound from the purpose'). 2) MintsExactlyOne's exact route semantics are attested by the accepted CU-020 artifact (one token at quantity 1 under the own symbol), but whether it also constrains other policies' mints is route-internal; no compiler was run (lane law: the controller verifies). 3) The SignedBy-for-ed25519 stand-in is a PAS-19(b) judgment: it demands tx-witness evidence the source does not demand while failing to bind evidence to the redeemer contents; the alternative (leave cond1 unmapped, bare fail-open) was rejected as authorizing unverified issuance.
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(verifier). Verdict battery pairs-5.json CU-051 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.
## adabasic

- Wave 3d-3 state: FAITHFUL. 68-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 24 accept/accept, 44 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR Encoins MULTI CONTEXT Ctx`, one CASE per purpose) through the shared `Cardano_ir` lowering, with no per-contract recognizer.
- Deployment: the verifier key, the beacon Value (three parallel PARAMETER lists: policy, token name, quantity) and the Ledger policy id are applied through the `--params` sidecar; the blueprint record wrapper of EncoinsLedgerValidatorParams is a deployment detail, so `LedgerPolicy` is the bare policy id.
- Minting (encoins.ak:65-165), every conjunct of :164 in source order: cond0 (the mint holds the one own policy and its token map equals the redeemer deposit map pair by pair in order, :84-85), cond1 (ed25519 over sha2_256 of the Plutus CBOR of (params, input, proofHash), rebuilt as 0x9f ++ the three wire elements ++ 0xff, :40-43, :88), cond2 (a reference input at the ledger address holds the beacon, :91-100), cond3/cond4 (per-key Value equality over the Void-datum outputs at the ledger address and the spent ledger inputs of at least 4000000 lovelace, with the mint and the deposits term in Ledger mode only, :103-130), cond5 (first produced ledger output at most two assets and at least 1000000000 lovelace, the rest exactly two assets and 4000000 lovelace, :45-63, :132), cond6 (the skim v*1e6 + abs(fees)*1e6 + depositsOrZero*4e6 non-negative or covered by a change-address output, :135-151) and cond7 (every minted quantity abs 1, :154-161). The redeemer is the Aiken 4-tuple as a Data list and the deposits are a Data map (the wire shape of the original's blueprint).
- Ledger spend (encoins.ak:172-183): the datum and redeemer are never read (`_datum`, `_redeemer`), so any datum or redeemer is admitted; the leg accepts when the transaction redeemers map holds the key Mint(policyId) (TX_REDEEMER_OF over the Constr 0 [policyId] purpose Data). Other purposes reject.
- Disclosed differences: none (0 rows). Not battery-witnessed and not claimed: a transaction whose ADA term is exactly zero (it depends on the stdlib merge of zero entries); negative quantities in ledger output values other than the ADA and beacon terms (the ledger keeps output quantities positive, so isNonnegativeValue over them is not re-checked); a redeemer list longer than the declared arity and a non-byte proof hash (hashed as its wire Data). The original is an Aiken script compiled for a V2 context, so every original verdict is a source-derived oracle fed through V3 contexts; value_extra.ak (the same pinned commit) only supplies isNonnegativeValue.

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
