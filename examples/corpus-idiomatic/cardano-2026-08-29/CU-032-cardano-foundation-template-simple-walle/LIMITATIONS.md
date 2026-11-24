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

- Source defines no on-chain Plutus contract (its Scalus docstring: "No Plutus contract is required", SimpleWalletTransactions.scala:13); the artifact expresses the wallet's authorization decision as a locked spendingValidator policy, the only locked form that states a policy.
- Datum relocation: source uses no datum anywhere; the owner travels as datum field `owner (PlutusV3.PubKeyHash) in new module SimpleWalletDatumV1; spends now additionally require a Just datum on the spent UTxO.
- The plain-pubkey-address deployment property (no validator, no datum) does not survive translation onto the locked script surface.
- No validator-parameter form exists on the locked surface, and identity-literal spelling is an open decision (authority lines 190-192, 1280-1281), forcing the datum relocation instead of baking the owner key. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Off-chain halves untranslated: TxBuilder payTo/complete/sign, UTxO selection, change routing, and witness attachment (transfer/withdrawAll, source lines 21-46) are off-chain API orchestration with no on-chain counterpart.
- MultiSigWallet (source lines 49-88) untranslated, capability gap: m-of-n needs a list-of-PubKeyHash datum field and an integer `required` field; only scalar PubKeyHash and POSIXTime constrType field types are attested on the locked surface; no native-script/Timelock combinator exists (only spendingValidator, KRD-15 gap 2); one export per artifact (KRD-05).
- The m-of-n degenerate case required=1 over a single owner coincides with the exported policy; no threshold variant was invented to cover it.
- Failure message "unauthorized" adopted from the locked fixture idiom; the source defines no failure messages.
- No time check exists in the source, so no tx[`validity;`from] view is referenced; the redeemer/spent-output reference stay at the combinator boundary as in the source.
- Syntax route not run by this lane (ask forbids parsers; route rejects locked surface at base commit per HARNESS.md) - verification is A6 accepted-pending-route, pending reviewer and integration gate.

Lane uncertainties for the reviewer: Syntax route NOT run: the ask bars parsers/compilers for this lane (controller verifies); HARNESS.md:64-74 also records `dune exec karda -- check` rejects the locked fixture at the campaign base, so conformance is per checklist A6 accepted-pending-route and re-verifies at the integration gate. Every code form is line-matched to the locked fixture (test/family/locked_fc01/family_vesting_claim.karda:1-16) or the authority's adapter/module contract; no unattested form used (gate is scalar membership, so no vector-left `in` needed). SimpleWalletDatumV1 is an in-artifact module name following the fixture's VestingDatumV1 convention (as the accepted CU-029 karda artifact's SimpleTransferDatumV1); its resolution from the installed module set is assumed, not verifiable here. Header purpose: spending is my judgment: the source declares no script purpose; its only on-chain script (MultiSigWallet's native script) is a spend credential and both source operations authorize spends. Four sibling-language files appeared in the shared CU-032 directory from other lanes; untouched by me.

## pascard
- Lane l88 r27 (batch B3, verified centrally):
- RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): The pre-conversion datum-relocated owner gate is fail-OPEN: a spend from an attacker-configured datum (owner A, signed by A) is accepted where the source wallet demands the owner's signature — the entire authorization policy of the native simple wallet (SimpleWalletTransactions.scala: transfer/withdrawAll) — value-proven by r27 battery CU-032.prefail (1 accept-of-reject row at default and -O1, pinned pluc). The honest guard is the wallet owner itself, an off-chain wallet parameter with no on-chain pinning on this surface. The proposed replacement declares `owner: VerificationKeyHash` as a script parameter (the source key type; PaymentKeyHash is the evidenced coarsening); the surface admits only PaymentKeyHash, Integer, or Data parameters, so `pascard check` and `pascard compile` (default and -O1) refuse with the located diagnostic `CU-032…pascard:48:44: error: [PASC-EP-E005] unknown script parameter type 'VerificationKeyHash'`. The second source policy, the m-of-n native-script threshold over owners: IndexedSeq[AddrKeyHash], is additionally inexpressible (no set-typed datum field; the const-set form would fabricate keys). `pascard parse` still exits 0. R27 battery CU-032.json verifies the refusal (CLAIM-VERIFIED RECORDED-GAP).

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
