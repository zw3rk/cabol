# LIMITATIONS — CU-159-cardano-open-oracle-protocol

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3f (lane w3f-cu-159-cabol, 2026-12-09): artifact byte-identical (Mint arm keyed fail-closed after its prefix). Battery extended 2 -> 4 rows, all verified with the approved pluc at default and -O1 (8/8 observed == expect_cabol: 0 accept, 2 reject/reject, 1 gap, 1 purpose). The 2 new wire REJECT rows pin the redeemer dispatch and the mint-entry presence leg. Class stays RECORDED GAP.

- Burn per-input fold: only the first FsV-keyed input is probe-readable; own-token inputs at non-FsV addresses are unreachable (disclosed narrowing).
- Exact burn equality mint == -(total own spent) inexpressible (no Value decomposition, CU-137 gap class); spelled as presence check only.
- pdatumFromTxOut's datum-hash route narrowed to inline-only probes.
- CERT reference legs keyed on an artifact-introduced CertV script-hash placeholder (source scans by ap'certTokenCs); cert token-name-in-value match and pcontains validity containment unexpressible.
- AUTH per-input scan proxied by aggregate value-spent-of-asset (disclosed incomparability, CU-104 A2 rule); exact -(validated count) burn spelled < 0 on the validated name.
- FS output singleton value (174-185), token name == blake2b_256(consBS idx txId) AUTH-input match (183, 208-220), all-AUTH-used tail (131-136), exact mint equality (138): unexpressible — arm fails closed.
- Full-Address equality on fmp'fsVAddress narrowed to payment-credential hash match (staking credential ignored, CU-142 class).
- fmp'coopAc and ap'certTokenCs not relocated (no live consumer in the expressible subset; CU-060 pyth_id convention).
- Net acceptance: strictly stronger — artifact accepts nothing; both arms reject after their expressible prefixes (keyed fail-closed, no ACCEPT path by policy).

Lane uncertainties for the reviewer: Provenance: shasum -a 256 on the pinned Plutus.hs matched 48299956…4aa344 this ask. FsMpRedeemer tag order (Burn=0/Mint=1) and FsDatum field order come from sibling Types.hs at the same commit (only Plutus.hs is hash-pinned; declaration-order evidence, disclosed in banner). Extended tags (NegInf 0/Finite 1/PosInf 2) grounded at corpus-mirror IntersectMBO/plutus c3077e3665ff Interval.hs:460, not the COOP pin itself. No parser/build run — forbidden by this ask (controller verifies); per A6 the locked typed-usage lines are expected to be rejected by today's pre-lock route (accepted-pending-route, banner note). LIMITATIONS.md not written by this lane (single-artifact constraint); the banner carries the full CBL-26 disclosure for the controller to lift — W5 sibling CU-060 landed identically.

## pascard
- Lane w3f (FAITHFUL, 2026-12-09): the spending validator fsV (Plutus.hs:39-43, body pmustBurnOwnSingletonValue, Aux.hs:415-453) is rendered whole. The own input is found by pfindOwnInput over the inputs (Aux.hs:132-154; rows rej-own-input-missing, rej-minting-purpose, acc-own-among-other-inputs); its non-ada value must be a single policy holding a single token name (rows rej-ada-only-input, rej-two-policies, rej-two-token-names); the transaction mint of that token must be exactly the negated spent quantity (:445-452; rows acc-burn-singleton, acc-burn-quantity-5, rej-burn-too-little, rej-burn-too-much, rej-no-burn, rej-mint-positive-instead, rej-burn-other-token, rej-burn-other-policy); other mint entries are unconstrained here (row acc-burn-with-other-mint); the datum and the redeemer are never read (rows acc-no-datum, acc-inline-datum-ignored). Proven by the 17-row r37 value battery (6 accepts, 11 rejects; pinned pluc, default and -O1).
- Battery refs: r37-batteries/CU-159.json (17 rows: 6 accepts, 11 rejects; runner reports CLAIM-VERIFIED FAITHFUL).
- Subject choice and disclosed dropped alternatives: the pinned file carries six on-chain entries; this artifact renders the spending validator fsV, whose whole policy is the burn of the spent $FS token (certV, Plutus.hs:396-400, runs the same body at the $CERT address and has no separate artifact). The minting policies mkFsMp (:46-139: the burn arm with its submitter signature and gcAfter time fence per spent $FS input, the mint arm with the $AUTH/$CERT validation, the unique $FS token name and the payment to FsV), mkCertMp (:403-505) and mkAuthMp (:507-565) and the consumer exampleConsumer (:608-682) are not rendered and have no artifact here; mkFsMp is the module's core policy and its omission is the unit's largest disclosed gap, never battery-witnessed as a leg of this entry. Every minting or rewarding context rejects here where the source's other entries accept their valid transactions.
- The helper semantics (pfindOwnInput, pmustBurnOwnSingletonValue) are read from coop-plutus/src/Coop/Plutus/Aux.hs at the same pinned commit, outside the pinned path. Source trace messages are dropped: a failed require aborts silently.
- superseded: the r27 refusal battery and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-159.json.
- (retired form, superseded w3f) Lane l88 r27 (batch E2, verified centrally):
- (retired form, superseded w3f) RECORDED GAP: Fail-open (bare accept admits unsigned/early/auth-less spends the source FsMp/CertV gates reject); Fs basket authorization inexpressible; located refusal, no artifact ships
- (retired form, superseded w3f) Honest guard FsVSpendAuthorisedByFsMp: the Fs basket (submitter signature, time validation, mint currency, auth-input validation, Coop/Plutus.hs:60-138; CertV gates :396-530; FsV delegates to FsMp, :64); no joint sig/time/mint/auth-input form exists. [CAP:MINT] [CAP:INPUT-ENUM]
- (retired form, superseded w3f) Whole-body single guard; datum handling is vacuous here (source spending entries are datum-free).
- (retired form, superseded w3f) Battery refs: CU-159.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-159.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded w3f) fsV's burn check (pmustBurnOwnSingletonValue, Aux.hs:419-457) unrenderable: no Value/mint access [CAP:VALUE-SUM] [CAP:MINT] (PAS-15(12), PAS-11) - bare accept, PAS-19(c); posture for whole-policy-inexpressible entries is review-set per PAS-19
- (retired form, superseded w3f) No input iteration (PAS-15(6)), input-datum or reference-input access, output scans (PAS-12), blake2b hashing (PAS-13), map lookups (PAS-15(8)), list/constr introspection, or interval containment - every entry of the source rests on these [CAP:INPUT-ENUM] [CAP:REF-INPUT] [CAP:OUTPUT-SCAN] [CAP:HASH-BLAKE] [CAP:LOOPS]
- (retired form, superseded w3f) Minting purposes of mkFsMp/mkCertMp/mkAuthMp unmapped: one purpose clause per program (PAS-17), one program per file (PAS-01); their Burn=0/Mint=1 redeemer ABIs recorded in prose only
- (retired form, superseded w3f) FsDatum fd'fs/fsId fields dropped (Data/ByteString field types stay unevidenced, PAS-15(10)); kept fields bind at positions 0/1 vs source wire 2/3 - record is unread so the shift causes zero runtime misreads, shift disclosed
- (retired form, superseded w3f) No CurrencySymbol const or parameter type: exampleConsumer's trustedCs has no placeholder form (PAS-15(10), PAS-21(3)); nothing fabricated
- (retired form, superseded w3f) Unit LIMITATIONS.md not written by this lane (single-artifact lane law); the gap record lives in the artifact header for controller consolidation
- (retired form, superseded w3f) Parse gate (dune exec pascard -- parse) not run per ask; not a substitute-checked gate - reported as not run

(retired form, superseded w3f) Lane uncertainties for the reviewer: Parse gate not run: the ask forbids parsers/compilers and lane law L-4 leaves verification to the controller; all body forms are route-register (FC00/FC01-claim/CU-117/CU-050/CU-084) so parse is expected. base-commit 2c2700dc... carried from every prior-wave artifact header (pilot through W4); git inspection was forbidden so not independently re-verified. Lane id spelled w5-cu-0159-pascard matching the accepted W1-W4 headers; PAS-21(2)'s literal template reads wave-<unit-slug>-pascard - controller may prefer that spelling. Subject choice (fsV over mkFsMp/certV/exampleConsumer) was made under PAS-20 with full disclosure; sibling karda/clog artifacts exist in the unit dir but were not read (L-1), so the controller should reconcile per-unit subject consistency. The declared-but-unread FsDatum record follows CU-117 shape preservation; a reviewer could prefer the record-less CU-084 shell.
- (retired form, superseded w3f) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-159-cardano-open-oracle-protocol agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- Wave 3f re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR FsPolicy MINTING CONTEXT Ctx` for mkFsMp) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling and its recorded refusal are replaced. Result: FAITHFUL, 24 battery rows (6 accept/accept, 18 reject/reject, 0 disclosed; approved pluc, default and -O1 agree).
- Redeemer: FsMpBurn = Constr 0 [] | FsMpMint = Constr 1 [] (Types.hs:64-66, dispatched Plutus.hs:51-53); the datum is never the script datum but is read off inputs, outputs and reference inputs (Plutus.hs:46-53).
- Burn arm: fsMpBurn (Plutus.hs:66-97) accumulates the negated spent own-symbol sums per token and checks the mint part equality (pmustMintCurrency, Aux.hs:246-256); every spent input holding the own symbol carries a Fact Statement datum inline or hash-resolved through the transaction datums (pdatumFromTxOut, Aux.hs:230-243) whose submitter signs (pmustBeSignedBy, Aux.hs:295-305) and whose gcAfter fences the range (pmustValidateAfter, Aux.hs:257-268).
- Mint arm: fsMpMint (Plutus.hs:105-139) validates authentication inputs against cert reference inputs (validateAuthInputs, Plutus.hs:233-263; parseCertReferences, Plutus.hs:311-331; parseInputWithAuth, Plutus.hs:270-309), burns the spent authentication tokens, then requires every output holding the own symbol to sit at the FsV address with a valid Fact Statement datum and exactly the auth-derived singleton token (fsMintParseOutputWithFs, Plutus.hs:148-206; phashInput, Plutus.hs:208-220) and the mint to match (Aux.hs:246-256). The spending validators and certificate policies are disclosed dropped alternatives. Other purposes reject.
- Stated limits, none battery-witnessed: the FsV address match is credential-only (the staking part is unreadable); validity containment is spelled with effective-bound fences over closed battery bounds; datum decoding is strict where the source reads fields lazily. The auth/cert/FsV credentials are deployment-applied PARAMETERs bound at compile time. Per-asset lookups are exact; no sum stands in place of a per-entry equality. Fail-open audit: no battery row where the original rejects and the artifact accepts.

## karda

- Wave 3f (FAITHFUL, 2026-12-09): `PlutusV3.spending[`data; fsLogic]` for the @FsV spending validator fsV (Plutus.hs:39-43), the holder of the $FS fact-statement tokens. fsV ignores its datum and redeemer (plam $ \_ _ ctx, :41); a spend without a datum and any redeemer value are accepted. Its whole body is pmustBurnOwnSingletonValue (Aux.hs:419-453): the spent own input (found by the spending out-reference, pfindOwnInput Aux.hs:132-143) must hold exactly one non-ADA currency symbol with exactly one token name, and the quantity q must equal the negated minted quantity of that asset class (pnegate # q #== pvalueOf # mint # cs # tn, :447). The non-ADA part of the value is walked with `PlutusV3.mapFold` (policy count, token count, and the policy, token name and quantity of the walk) and the minted quantity is `PlutusV3.valueOf` over `tx.mintdata`. Other inputs (including a second input holding the same token, the attack the source WARNs about at Aux.hs:409-417), outputs, signatures, the validity range and foreign mints are not examined, as in the source; other purposes have no spending reference and reject.
- Entry selection: the file ships six endpoints (@FsV, $FS / $CERT / $AUTH minting policies, @CertV, exampleConsumer); the unit's spending entry is fsV. @CertV (:396-400) has the byte-identical body; the three minting policies are minting purposes with their own transaction-shape rules and are not this unit's entry; exampleConsumer is a separate validator. Their records stay in the source, not in this artifact.
- Stated limit (battery shape): fsV is a Plutarch validator that ignores its datum, and the corpus checker derives a unit wire only from a Haskell data declaration, so the battery declares no wire and its rows carry no datum; the datum is shown ignored by the accepting datum-less spends (a program that read the datum would reject them). A spend with an inline datum takes the same path, since the datum is never decoded.
- Stated limit: pnoAdaValue is a Plutarch library function outside the pinned tree; it is read as dropping the ADA entry of the sorted ledger value (ledger values carry no zero quantities). The Plutarch trace strings have no output channel and are dropped.
- Net acceptance relation: 25-row original-shaped battery, 12 original accepts, 13 original rejects, 25 MATCH + 0 disclosed DIFFs. Claim: FAITHFUL.
- (retired form, superseded w3f) the earlier locked-surface record (reject-all body, KARD-E2905 refusal at the SingletonBurnQuantityMatchesMint call) described the retired surface and is withdrawn; the appendix sections below that record the r31 conversion are historical.

## cardalog

- Wave 3f open-world re-expression (FAITHFUL; was RECORDED-GAP): the fsV spending validator (Plutus.hs:39-43) is one spending clause; the datum and redeemer are ignored, as in the source. The spent own input (out-ref equal to the spending purpose reference) with the ADA entry removed must hold exactly one non-ADA currency symbol with exactly one token name, and the minted quantity of that asset class must be its negation (Aux.hs:419-453, :426, :431-441, :447). Other inputs, outputs, signatures and the validity range are not examined. 25-row battery (12 accept / 13 reject / 0 disclosed) passes live at default and -O1 with agreement.
- Scope: the pinned file's other five endpoints (mkFsMp, mkCertMp, mkAuthMp minting policies; certV, whose body is byte-identical to fsV's; exampleConsumer) are separate entries and are not this unit's spending subject. A minting purpose therefore rejects.
- Net acceptance relation: equal on the battery classes; no row differs.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- pascard #2: - No input iteration (PAS-15(6)), input-datum or reference-input access, output scans (PAS-12), blake2b hashing (PAS-13), map lookups (PAS-15(8)), list/constr introspection, or interval containment - every entry of the source rests on these
- adabasic #2: - The whole oracle-authentication policy is inexpressible: no reference-input access, value/currency predicates, reference-output datum decode, map/Data-shape assertions, iteration, byte-string/hash literals, or crypto predicates on the locked surface - artifact is fail-closed REJECT-all.
- karda #3: - exampleConsumer untranslated: datum-less spending unattested (KRD-15(3)), trustedCs parameter has no locked construct (KRD-19(3)), reference-inputs/datum/map-lookup core outside sanctioned views (:612-678). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.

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
