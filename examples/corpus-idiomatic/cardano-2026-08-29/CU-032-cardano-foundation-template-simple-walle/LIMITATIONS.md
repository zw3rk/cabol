# LIMITATIONS — CU-032-cardano-foundation-template-simple-walle

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Source defines no Plutus validator: SimpleWalletTransactions is off-chain-only (pubkey wallet), so transfer/withdrawAll have no validator to translate; amount/recipient/change are off-chain tx parameters, not on-chain policy.
- MultiSigWallet's policy is a native Timelock m-of-n script, not Plutus; the locked surface has no native-script spelling, so it is represented by a Plutus SPENDING VALIDATOR whose body fails closed with the policy documented in comments.
- Semantic deviation: the source native script accepts when the required owners sign; this artifact always rejects — fail-closed chosen over accepting an unproven spend (CU-029/CU-005 precedent).
- Owner identities (IndexedSeq[AddrKeyHash]) and the required threshold are constructor parameters with no datum in the source; locked surface has no validator-parameter declaration and no sanctioned key-hash constant spelling (ABA-16/FAM-2 gap), so no signer REQUIRE can be written.
- m-of-n threshold check needs signature counting or threshold logic; locked surface has no loop (ABA-13) and no AND/OR combination (ABA-20 gap table).
- No USES module declared: the source carries no datum type and none was invented.
- Parse route not run per ask (controller verifies); artifact is accepted-pending-route subject to the controller's A5/A6 checklist.

Lane uncertainties for the reviewer: Purpose reading: the file contains no Plutus validator; the only on-chain script is the multisig native script used as a spending credential (ShelleyPaymentPart.Script, L62-66) and all flows are spends, so purpose=spending; if the campaign maps builder-only rows differently, that is the controller's call. Single-validator shape is a judgment call: the script-less pubkey wallet produced no second validator because the source states no contract is required; adding one would fabricate an on-chain component. The parse route was not run (forbidden by the ask); locked-surface forms are fixture/authority-sanctioned by inspection; controller verifies per A5/A6 accepted-pending-route.

## cabol

- Source defines no Plutus/compiled validator (plain pubkey wallet + native script); policy re-expressed as a spending validator, the only on-chain form the locked CABOL surface offers.
- owners/required are wallet-instance constructor parameters baked into the native script; locked entry has no validator-parameter construct (LD-C3), so they are carried in the spending datum (FC03 canonical shape).
- No list/occurs-length intrinsic (CBL-25): owner table fixed at OCCURS 5 TIMES with matching literal loop bound 5 (FC03's canonical bound); the source allows arbitrary n, so a datum listing more than 5 owners cannot be fully counted.
- Off-chain transaction assembly (TxBuilder payTo/complete/sign, change back to wallet, transfer/withdrawAll) has no on-chain expression; only the authorization predicate is translated.
- No time policy exists in the source; TxInfo field 7 kept as the locked anchor's typed TIME-RANGE view but unreferenced (CU-029 precedent).
- Redeemer declared opaque: the source's requiredSigners/signers are transaction witnesses, not redeemer data.
- Native-script script-hash address derivation (ShelleyAddress from policy.scriptHash, lines 62-66) is not expressible; wallet address is implicit in deployment.

Lane uncertainties for the reviewer: Framing: the source ships no validator at all, so the faithful on-chain kernel is the native-script signature-threshold policy re-expressed as a spending validator; reviewer should confirm this reading for CC-0032. Form choices with precedent on both sides: REQUIRED-SIGNERS typed USAGE INTEGER (LOCK:37 spelling) vs FC03's PIC S9(18) COMP-5 threshold; bare data references in the procedure (FC03 canonical loop) vs CU-041's qualified CONTAINS operands. Parse status not run here (parser runs barred for this lane); per style-guide A6 the locked forms are expected to be rejected by today's pre-lock route and should be recorded accepted-pending-route. Sibling language lanes wrote this unit's .abas/.pascard/.karda/.clog concurrently; I touched only the .cabol.

## cardalog

- Source defines no Plutus validator; its one on-chain artifact is the native Timelock.MOf script, rendered here as the idiomatic CardaLog spending validator (rendering decision, recorded not silent)
- SimpleWalletTransactions.transfer/withdrawAll are off-chain TxBuilder builders (UTxO selection, change, signing); not translated - no on-chain validator exists for them; their owner-signature authorization is native pubkey ledger enforcement (source lines 11-13)
- owners/required have no literals in the source; instantiated as disclosed placeholders: three pairwise-distinct 56-hex pkh facts and signature_threshold(2) - not source values
- count/2 aggregate is route-carried on the locked check route since the L2A aggregate landing (residual-closure 2026-10-05; the CLG-11 caveat is closed on this route); lowering remains accepted-pending-route (A6)
- The locked-surface forms check on the base `cardalog check` route (CLG-21 landing; re-gated at the L2A HEAD, exit 0 - see VERIFICATION); lowering remains accepted-pending-route (A6)
- LD-D3 Prolog-shaped directive forms used for local helper relations are authority-sanctioned supplemental forms, not fixture-attested (CLG-12)
- No semantic-equivalence claim: artifact authored and text-checked only; compilation/equivalence is controller-owned

Lane uncertainties for the reviewer: The corpus row is titled 'Simple wallet', but the module's only on-chain artifact is the MultiSigWallet native script; the plain-wallet leg is deliberately contract-free (source lines 11-13). I rendered the multisig spending policy; if the campaign intends the row as the plain wallet alone, there is no on-chain contract to translate. Whether the off-chain transfer/withdrawAll builders need any other representation is controller-owned; no on-chain target exists. Placeholder instantiation (2-of-3, three 56-hex owner hashes) has no source-derived values. No check route was run (forbidden for this lane); count/2 and the locked forms are pending-route, so acceptance status is the controller's call.

## karda

- Datumless owner-signature spend (lane 90 r36 fix, supersedes the r36 gap record below): the purpose-agnostic anyValidator form pins spending purpose with an explicit Spending cast of ctx`scriptInfo, never decodes a datum, never dispatches on a redeemer (the source defines no redeemer schema; every redeemer shape is accepted). The artifact's gate is the owner's key hash among the transaction signatories; the source itself authorizes by vkey witness (.sign, SimpleWalletTransactions.scala:31,45), which never appears in txInfo.signatories — a disclosed deviation (battery row source-built-no-required-signers).
- Owner-carrier evidence: the quoted-string owner attempt is refused with KARD-E2825, whose diagnostic attests the key-literal spelling on the locked surface ("A key is a 0x literal (0x followed by 56 hex characters, 28 bytes), a declared PubKeyHash field, or a name bound to one — a quoted string is bytes, never a key (FAM-2)"). The artifact pins the owner as the instance 0x literal 0xaa…aa (28 bytes) — one artifact per owner. This overturns the prior "no identity-literal spelling exists" record: PubKeyHash identity literals exist on the locked surface; the R4-P2 sharpening's "identity arrives only from the script context" stands corrected for this class (ScriptHash literals and validator-parameter forms remain unattested, so the MultiSigWallet half stays untranslated).
- Off-chain halves untranslated (unchanged): TxBuilder payTo/complete/sign, UTxO selection, change routing, witness attachment (transfer/withdrawAll, SimpleWalletTransactions.scala:21-44) are off-chain API orchestration with no on-chain counterpart.
- MultiSigWallet m-of-n native (Timelock) policy (SimpleWalletTransactions.scala:47+) remains untranslated (unchanged): needs a list-of-PubKeyHash datum field, an integer `required` field, and a native-script combinator; none exists on the locked surface.
- The plain-pubkey-address deployment property ("No Plutus contract is required", SimpleWalletTransactions.scala:13) does not survive translation onto a script surface — recorded deviation, not a silent change. One artifact per owner is the instance/trust-model change.
- Net acceptance relation: PARTIAL (conservative — FAITHFUL would overclaim coincidence with a wire shape the source never defines). On datum-less inputs owner-signed spends accept whatever redeemer the ScriptContext carries (proven by owner-spends-constr-redeemer), all others reject, except source-built spends (witness-signed, empty required-signers: source-accepted by vkey witness, rejected at the signatories gate — battery row source-built-no-required-signers); non-spend purposes reject here where the source model is silent (no minting path exists in the source). Battery: 8 original-shaped (datum-less) rows via the pinned pluc, 5 original accepts, 3 original rejects, 7 MATCH + 1 disclosed DIFF at both levels, 0 wrong-accepts.
- Undisclosed-until-r38 reject class (review r37 B2, now disclosed): the source is off-chain only — the owner authorizes by vkey witness (`.sign`, SimpleWalletTransactions.scala:31,45), which never appears in `txInfo.signatories`. The artifact requires the owner in `ctx`tx`signatories (artifact line 54), so a source-built spend (witness-signed, empty required-signers) rejects here. Battery row source-built-no-required-signers pins the class (expect accept under the source model, reject here at default and -O1, pinned pluc rc=6 — disclosed DIFF). The accept rows populate signatories to exercise the gate; they are gate-shaped, not source-built-shaped.
## pascard

- Source has no Plutus validator (tx-builder + native-script code); policy rendered as an equivalent Plutus spending validator — rendering choice, no semantic-equivalence claim made.
- MultiSigWallet m-of-n native-script policy (SimpleWalletTransactions.scala:49-88) untranslated: one program per file fixes one policy and the artifact covers the unit's namesake simple wallet.
- m-of-n over script-parameterized owners is not expressible on this surface without fabricated owner key literals (FC03 const-set form) or an unevidenced set-typed datum field — capability gap recorded, no syntax invented.
- Owner moved from wallet configuration parameter to spending datum field SimpleWalletDatum.owner — intentional deviation, no owner key hash invented (CU-029 precedent).
- transfer/withdrawAll tx-builder mechanics (UTxO selection, amount to recipient, change to owner, withdraw-all, signing) are off-chain and unrepresentable in a validator — recorded, not silently dropped.
- Source has no validity-interval, value, output, or mint constraint; none was added.
- Redeemer left unconstrained (no case dispatch) — the source wallet policies carry no redeemer.
- Parse gate (dune exec pascard -- parse) not run: the ask forbids running parsers/compilers; controller owns verification.

Lane uncertainties for the reviewer: The source declares no explicit script purpose (builder code, not a validator); purpose: spending was chosen because both wallet policies gate spending UTxOs — flagged for the queued senior review. Program name expands the truncated slug (simple-walle -> CardanoFoundationTemplateSimpleWallet), following CU-029's handling of its truncated slug (simple-trans -> SimpleTransfer); CU-019 instead dropped its truncated suffix (-aike), so convention varies. I chose the unit's namesake simple-wallet policy as the artifact subject and recorded MultiSigWallet as a gap; a reviewer could prefer the multisig half since it is the only part with an on-chain (native) script. Parse gate NOT run: the ask forbids running parsers; the controller verifies. Hash check ran: `shasum -a 256` output equals 689b3c2f…f5e359 exactly.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.owner). Verdict battery pairs-2.json CU-032-cardano-foundation-template-simple-walle agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## karda-r34 battery (CU-032-cardano-foundation-template-simple-walle)

- Proven subset: single-owner authorization subset: owner-signed spends accept; stranger-signed and unsigned spends reject.
- Rows: 3 tested (default and -O1, pinned pluc); all match at both levels (CLAIM-VERIFIED, r34-batteries/CU-032-cardano-foundation-template-simple-walle.log).
- Unmodeled: owner travels as the datum field (required-Just decode) where the source uses no datum; off-chain TxBuilder halves (UTxO selection, payment construction, change routing, witness signing) untranslated; MultiSigWallet native m-of-n script untranslated (no list datum field, no native-script combinator).

## karda-r36 battery (CU-032-cardano-foundation-template-simple-walle)

- Supersedes the karda-r34 battery record: the r36 datumless anyValidator form replaces the datum-requiring pre-gap form (converted RECORDED-GAP overturned by the fix pattern).
- Proven: owner-signed datum-less spends accept across validity windows, redeemer shapes, and datum presence/absence; stranger-signed, unsigned, and minting-purpose spends reject.
- Rows: 7 tested (default and -O1, pinned pluc); 7 match at both levels, 0 wrong-accepts.

## karda-r37 battery (CU-032-cardano-foundation-template-simple-walle)

- The r37 battery carries the ORIGINAL's verdict in `expect` -- 8 rows, 5 original accepts, 3 original rejects: 7 MATCH (owner-gated exact on listed-signers inputs) + 1 disclosed DIFF (source-built-no-required-signers: source-built witness-only spend rejects at the signatories gate), 0 wrong-accepts at default and -O1.
