# LIMITATIONS — CU-231-pluto-assembler-examples

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Datum-encoding delta (fail-closed): source datum is a bare key-hash bytestring (toBuiltinData beneficiary, Offchain.hs:47); the locked OPTIONAL spells the present arm Just = Constr 0 [payload] (PHASE8 LD-C3), so deployments must wrap the key; a bare-bytestring datum the source accepts rejects at the boundary decode here — boundary fail-closed, not a policy branch.
- Signature-failure literal not attachable: the source's "beneficiary's sig missing" trace cannot ride VALIDATE SIGNATURE (no ON-failure phrase on the locked surface; AUTH forbids borrowing ON INVALID); the literal is preserved in the artifact banner and the failure is carried by VALIDATE SIGNATURE itself (LOCK:48 / CU-148:79-80 posture).
- Debug traces dropped as observational: Head/Tail and "hasElem: empty"/"hasElem: eq" traces (validator.pluto:14-15, 31-33) have no acceptance effect; no trace surface was sought on the locked surface.
- Era note: the source reads V1 TxInfo position 7 for signatories; the locked LINKAGE declares the sixteen-field V3 layout (LOCK:10-29), the accepted CU-148:37-56 precedent for reading a V1-era signer check through it.
- Source plumbing quirks vanish: the Y-combinator fix, atIndex's out-of-bounds () return (validator.pluto:20-21), and manual UnConstrData projection are subsumed by the tagged positional LINKAGE; malformed contexts reject at the boundary decode (LD-C3: missing/extra fields reject).
- Net acceptance relation (CBL-28): neither weaker nor stronger as a policy relation — accept iff a datum is present and the beneficiary key it carries is among the transaction signatories; an absent datum fails closed in both (source: hasElem empty arm → traceIfFalse → Error, :30-31,58-61; artifact: IS NOT OMITTED guard), with the encoding wrap as the single disclosed boundary delta.
- Parameter relocation (CBL-30(3)): the beneficiary key is a script parameter with no locked parameterization construct; relocated to the decoded spending datum (parameter selection moves to output-datum configuration) — CU-148 shape, pilot-t17 REVIEW.md:373 precedent, disclosed in banner.
- Parse/compile not run by lane law (ask forbids builds/parsers/compilers; controller verifies): locked-surface forms expected rejected by the pre-lock route (style-guide A6) — accepted-pending-route posture pending senior review and the wave integration gate.

Lane uncertainties for the reviewer: Parse not run (lane interlock): locked-surface forms are expected to hit the style-guide A6 pre-lock rejection (LOCK itself reproduces it) — accepted-pending-route posture for the controller to verify. Datum wrap: the artifact requires Just = Constr 0 [key] while the source spends a bare B pkh datum; no leaf-OPTIONAL spelling is attested on the locked surface, so the CU-148 accepted shape was used and the wrap disclosed as fail-closed — a reviewer preferring a different spelling should say which attested form. The pluto file's own header comment contradicts its binder order; I followed binder order plus both drivers (Haskell.hs:22-29, Offchain.hs:47,61). V1→V3 signatory position mapping follows the LOCK/CU-148 convention. No W6 sibling lane output was read (L-1).

## pascard

- RECORDED GAP (lane 88 r30, supersedes the r27 FAITHFUL below): the source locks the bare key-hash Data via toBuiltinData. The give locks the bare key hash (Offchain.hs:47); the surface's datum cast decodes Constr 0 only and a scalar `as PaymentKeyHash` bind refuses ([PASC-EP-E005], r30 probe), so the retired one-field-record artifact rejected every source-shaped transaction and accepted Constr-0 datums the source rejects (r30 wire probes, r30-batteries/cu231_235_bare.r30.log). The honest DatumIsBareKeyHash guard trips the located [PASC-EP-E008] refusal; no artifact ships. Net relation liveness-only. Battery refs: r30 refusal battery CU-231.json (CLAIM-VERIFIED RECORDED-GAP) with the retired r27 battery superseded.
- No trace form on this surface (PAS-07): the source's five trace labels (Head :14, Tail :15, hasElem: empty :31, hasElem: eq :33, beneficiary's sig missing :58) are dropped; a failed require aborts silently.
- No reject statement (PAS-15(4)): the source's Error () fail path (:60) renders as the failed-require abort — same fail-closed direction, not a silence.
- Datum ABI deviation (retired form; superseded by the RECORDED GAP bullet above): the source locks bare PubKeyHash Data via toBuiltinData. The give locks the bare key hash (Offchain.hs:47) while the retired artifact decoded the campaign stand-in one-field record encoding — the "corresponding encodings" note was wrong about the consequence (it rejected every source-shaped transaction), and no artifact ships now.
- Signatory position: source reads V1-TxInfo field 7 (:55). the V3 target layout carries signatories at field 8 (Phase 8 FC01 profile) — the era-correct decode lives inside SignedBy. — the era-correct decode lives inside SignedBy.
- Dead source let-bindings (compose :3, traceIfTrue :7, cons :12, nil :13, fst :39, snd :40) are library machinery never referenced by the validator body (grep-verified) — untranslated.
- Off-chain driver (give/grab endpoints, tx build/submit/await, Offchain.hs:42-72) and the Haskell twin wrapper are client-side machinery — untranslated (no I/O, PAS-15(14)).
- Parse gate `dune exec pascard -- parse` not run by this lane (ask forbids parsers/compilers); controller verifies per A5/A6.

- Constraints.mustSpendScriptOutput oref redeemer (Offchain.hs:61). haskellValidator is mkValidatorScript over mkValidator (Sample/Validator/Haskell.hs:31-32).

Lane uncertainties for the reviewer: Parse gate NOT run — the ask forbids running parsers/compilers; controller verifies (shell-3 route-register forms are the class the style guide expects to parse). Three judgment calls a reviewer may relabel freely: (1) names PlutoAssemblerExamples / BeneficiaryDatum / field beneficiary derive from the unit slug and the source's own 'beneficiary' vocabulary (trace :58; the Haskell twin's traceIfFalse txSignedBy beneficiary-signature check (Sample/Validator/Haskell.hs:27-29)); (2) lane id w6-cu-231-pascard follows the W6 sibling CU-169's `w6-cu-<n>-pascard` form rather than PAS-21(2)'s longer `wave-<unit-slug>-pascard` spelling; (3) purpose `spending` is fixed, since the .pluto file itself names no purpose. The datum carrier is the campaign stand-in record ABI, not the source's bare key-hash Data bytes — recorded in the header with the net-acceptance sentence.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.beneficiary). Verdict battery pairs-2.json CU-231-pluto-assembler-examples agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- RECORDED GAP (lane 99 r30 B3): the source datum is the bare beneficiary PubKeyHash (Offchain.hs:47 "Datum $ PlutusTx.toBuiltinData beneficiary"; decoded at Haskell.hs:24) — bytes, not a Constr record. The locked DIM decodes only tag-0 Constr records through USES modules; a bare-bytes DIM (`DIM Beneficiary AS ByteString = Ctx.Datum`) has no checked lowering and is refused with [ABAS-E2279] (recorded in the ledger diagnostic with the live file:line:col). The r29 one-field relocation is withdrawn: it decoded Constr 0 datums the source rejects and rejected every bare-pkh datum the source accepts. (probe ABA-03-bare-datum.abas)
- No factory-PARAMETER rewrite: the source strictly decodes its unit redeemer (Haskell.hs:25), which a datum/redeemer-blind parameter template would accept (class (c)).
- Trace plumbing (traceIfFalse "beneficiary's sig missing", validator.pluto:58) untranslated: debug annotation, not policy; failure surfaces as the failed REQUIRE.
- Hand-rolled low-level plumbing (Y combinator, list/pair/product utilities) has no locked-surface counterpart; replaced by sanctioned Ctx.Signers + IN (ABA-15, LD-A3).
- Off-chain give/grab endpoints (Offchain.hs:42-90) are wallet/PAB client code with no on-chain locked-surface counterpart — not translated.
## karda

- Lane 90 r36 fix: the spendingValidator form (whose datum decode rejected the bare key-hash bytes the source carries as its datum, forcing the prior RECORDED-GAP) is rewritten to the purpose-agnostic PlutusV3.anyValidator form with an explicit Spending cast of ctx`scriptInfo and a single Maybe-cell peel of the spending datum. No datum module is used and no redeemer gate exists -- the inner cell is the datum exactly as the source binds it (validator.pluto:50), and both twins ignore the redeemer (validator.pluto:50; Haskell.hs:25). Non-spend purposes fail the cast -- the same boundary the source's spending validator owns.
- The membership check is the source's own hasElem walk (validator.pluto:27-35,56): the peeled datum against the checked TxInfo signatory list, with the source's message ("beneficiary's sig missing", validator.pluto:58). The accept predicate is byte-identical to the source's EqualsData walk, so a non-bytes datum (e.g. Constr 0 [B #aa..]) matches no signatory on either side, and a missing datum fails the peel here exactly as the missing datum position fails there (validator.pluto:50). No explicit shape gate is needed.
- Net acceptance relation: on spends of any redeemer shape, the decision is the source's own -- beneficiary membership over the bare-bytes datum, redeemer-blind on both sides. No undisclosed path remains. Claim: FAITHFUL.
- The sample's off-chain halves (contract clients, QuickCheck ContractModel tests, README.md:279-284) have no on-chain locked-surface representation and are not translated.
- Lane 90 r36: `karda compile` exit 0 at default and -O1; `karda check` exit 0; 7-row original-shaped battery via pluc: 7 match at both levels, 0 wrong-accepts.

Lane uncertainties for the reviewer: the Haskell twin (Haskell.hs:22-29) was read in a prior lane for the ABI pin only and not re-read here; the redeemer-blind reading rests on the on-chain Pluto term (validator.pluto:50), which is what executes. Controller owns accepted-pending-route per A5/A6.

## cardalog

- No trace spelling on the locked surface: the traceIfFalse message "beneficiary's sig missing" (source :58) is dropped, recorded not silenced; sweep found zero trace tokens in code lines tree-wide.
- Z-combinator general recursion (source :2) is a gapped CLG-15 construct; no hand walk is written because the imported tx_signer/2 relation carries the enumeration.
- Datum wire-shape wrap: the source's bare Data datum becomes the one-field product gift_datum(Beneficiary); on the source's bare encoding the artifact is strictly stronger (head rejection where the source accepts) - net acceptance relation stated in header per CLG-17.
- Dead let-bindings compose, traceIfTrue, cons, nil, fst, snd are not translated (occurrence-counted: each appears only at its definition; no policy content).
- Route verified (lane 91 r7): compiles on the locked route (exit 0, stamp RESIDUAL-SC, 651 flat bytes, gift_datum_v1 embedded); the accepted-pending-route posture is closed for the cardalog artifact.
- One artifact file written per lane law (L-7): LIMITATIONS.md/SOURCE.md/VERIFICATION.md companions are controller-owned integration.

Lane uncertainties for the reviewer: The bare-bytestring datum reading rests on the pinned driver's toBuiltinData round trip plus the CU-141 newtype-over-BuiltinByteString precedent; the pin's own PubKeyHash ToData derivation (plutus ae5f8b3, stack.yaml:176-185) is not locally checked out, so the instance line is unverifiable here - if it were Constr-wrapped, the one-field wrap would be wire-exact and the net relation tightens to neither-weaker-nor-stronger on the real ABI (disclosed in header for review). Cardalog route run by lane 91 r7 (exit 0, 651 flat bytes); the accepted-pending-route posture is closed. Datum modules are not resolvable products at the base commit (A6). The tree sweeps cite live counts (125 .clog files at final sweep) while concurrent sibling lanes were still landing; all four CU-231 siblings (pascard/adabasic/cabol/karda) were read post-landing and agree on ABI, subject, and net-relation shape - disclosed in a sibling note for controller reconciliation.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=1/3 rejects=3/3 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-231-pluto-assembler-examples_battery.py.
- Disclosure: Beneficiary relocated into gift datum (just(bytes) wire, measured); datum-ignoring source accepts disclosed on 2 non-gift-datum rows, 3 rejects matched.

## r31 (lane 94 r31, B5)
- Class: PARTIAL, rows=12 accepts=3/4 rejects=8/8 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-231-pluto-assembler-examples_battery.py (rewritten: verify 12-row table).
- Change: bare-datum unwrap rewrite (just(Beneficiary) + locked `=` unwrap, CU-136 shape); the r29 gift_datum_v1 wrap is refuted (disjoint accept sets) and superseded.
- Disclosure: r29 oracle corrected (datum IS the compared value, rows 4-5 now Reject); 27-byte datum key disclosed tightening (row 11, CU-112 N2).
## karda-r36 battery (CU-231-pluto-assembler-examples)
- Proven: full decision -- beneficiary-signed spends accept (including an I 0 redeemer, which the source ignores); stranger-signed, unsigned, datum-less, Constr-datum, and non-spending-purpose spends reject (exactly the source verdicts, validator.pluto:50-58).
- Rows: 7 tested (default and -O1, pinned pluc); all match at both levels, 0 wrong-accepts (see spec.json and verdict.md).
- Supersedes the r31 subset battery (module-datum encoding); the r34 RECORDED-GAP is overturned.
## karda-r37 battery (CU-231-pluto-assembler-examples)
- Schema migration only (no verdict change): the r37 battery carries the ORIGINAL's verdict in `expect` (identical here — every row MATCHes), purpose, source_lines, encoder def: quotes, and datum_shape per the r37 format. 7 rows, 2 original accepts, 5 original rejects, 0 DIFFs, 0 wrong-accepts at default and -O1. bare-key membership exact on any redeemer.
