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

- Lane w3d2 (FAITHFUL, Wave 3d-2 cross-language parity): the r30 refusal form is retired. The spending datum binds as bare Bytes (`Spend.Datum as Bytes`, strict: Constr and integer datums reject at the boundary, validator.pluto:49-50) and the key must occur among the signatories (the source's own hasElem walk, SignedBy membership, validator.pluto:28-36). The redeemer stays unread (validator.pluto:50); a missing spending datum rejects at the boundary (validator.pluto:49-50); any other purpose fails closed (validator.pluto:50-61). Battery r37-batteries/CU-231.json value-proves 15/15 rows at default and -O1 with the pinned pluc (5 accepts, 10 rejects, zero disclosed divergences). The source list is txInfoSignatories, UnListData of atProduct 7 txInfo (validator.pluto:55). Disclosed era plumbing (shared with the karda and cardalog FAITHFUL cells): SignedBy reads the V3 signatory list of the battery ScriptContext — the same membership relation, and every source verdict is derived from the cited source lines.
- (retired form, superseded w3d2) RECORDED GAP (lane 88 r30, supersedes the r27 FAITHFUL below): the source locks the bare key-hash Data via toBuiltinData. The give locks the bare key hash (Offchain.hs:47); the surface's datum cast decodes Constr 0 only and a scalar `as PaymentKeyHash` bind refuses ([PASC-EP-E005], r30 probe), so the retired one-field-record artifact rejected every source-shaped transaction and accepted Constr-0 datums the source rejects (r30 wire probes, r30-batteries/cu231_235_bare.r30.log). The honest DatumIsBareKeyHash guard trips the located [PASC-EP-E008] refusal; no artifact ships. Net relation liveness-only. Battery refs: r30 refusal battery CU-231.json (CLAIM-VERIFIED RECORDED-GAP) with the retired r27 battery superseded.
- No trace form on this surface (PAS-07): the source's five trace labels (Head :14, Tail :15, hasElem: empty :31, hasElem: eq :33, beneficiary's sig missing :58) are dropped; a failed require aborts silently.
- No reject statement (PAS-15(4)): the source's Error () fail path (:60) renders as the failed-require abort — same fail-closed direction, not a silence.
- Datum ABI deviation (retired form; superseded by the RECORDED GAP bullet above): the source locks bare PubKeyHash Data via toBuiltinData. The give locks the bare key hash (Offchain.hs:47) while the retired artifact decoded the campaign stand-in one-field record encoding — the "corresponding encodings" note was wrong about the consequence (it rejected every source-shaped transaction), and no artifact ships now.
- Signatory position: source reads V1-TxInfo field 7 (:55). the V3 target layout carries signatories at field 8 (Phase 8 FC01 profile) — the era-correct decode lives inside SignedBy. — the era-correct decode lives inside SignedBy.
- Dead source let-bindings (compose :3, traceIfTrue :7, cons :12, nil :13, fst :39, snd :40) are library machinery never referenced by the validator body (grep-verified) — untranslated.
- Off-chain driver (give/grab endpoints, tx build/submit/await, Offchain.hs:42-72) and the Haskell twin wrapper are client-side machinery — untranslated (no I/O, PAS-15(14)).
- (retired form, superseded w3d2) Parse gate `dune exec pascard -- parse` not run by this lane (ask forbids parsers/compilers); controller verifies per A5/A6. The w3d2 lane ran the full gate: `pascard check` exit 0, `pascard compile` exit 0 at default and -O1, battery r37-batteries/CU-231.json CLAIM-VERIFIED FAITHFUL with the pinned pluc.

- Constraints.mustSpendScriptOutput oref redeemer (Offchain.hs:61). haskellValidator is mkValidatorScript over mkValidator (Sample/Validator/Haskell.hs:31-32).

Lane uncertainties for the reviewer: Parse gate NOT run — the ask forbids running parsers/compilers; controller verifies (shell-3 route-register forms are the class the style guide expects to parse). Three judgment calls a reviewer may relabel freely: (1) names PlutoAssemblerExamples / BeneficiaryDatum / field beneficiary derive from the unit slug and the source's own 'beneficiary' vocabulary (trace :58; the Haskell twin's traceIfFalse txSignedBy beneficiary-signature check (Sample/Validator/Haskell.hs:27-29)); (2) lane id w6-cu-231-pascard follows the W6 sibling CU-169's `w6-cu-<n>-pascard` form rather than PAS-21(2)'s longer `wave-<unit-slug>-pascard` spelling; (3) purpose `spending` is fixed, since the .pluto file itself names no purpose. The datum carrier is the campaign stand-in record ABI, not the source's bare key-hash Data bytes — recorded in the header with the net-acceptance sentence.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.beneficiary). Verdict battery pairs-2.json CU-231-pluto-assembler-examples agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- Wave 3d-2 re-verification (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Gift SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 recorded gap is withdrawn. Result: FAITHFUL, 15 battery rows (5 accept/accept, 10 reject/reject, 0 disclosed; approved pluc, default and -O1, re-verified this wave). The source is a Plutus V1-layout script (it reads TxInfo field 7, :55): the battery verdicts are source-derived from the signatory check the script intends, and the original was not executed on the V3 wire the artifact consumes; every row is cited to validator.pluto lines and carries the original's verdict.
- The datum is the bare key-hash Data (`DIM Beneficiary AS ByteString = Ctx.Datum`, validator.pluto:49-50) and the decision is the source's hasElem walk (validator.pluto:28-36, applied at :56) as `REQUIRE Beneficiary IN Ctx.Signers`; the redeemer is the ignored second argument (:50) and is never read. A 27-byte datum key matches a 27-byte signer on both sides (EqualsData compares raw bytes whatever their length, :33).
- Era note: the source reads the V1 TxInfo signatory slot (field 7, :55); the battery feeds V3 contexts and the oracle is the signatory membership the source intends on that layout. The trace labels (:14, :15, :31, :33, :58) are observational and omitted; Error () (:60) is the failed REQUIRE.

## karda

- Wave 3a (open-world re-expression): `PlutusV3.spending[`pkh; `data; isBeneficiary]` with the beneficiary membership fold `(tx.sigs ? d) < #tx.sigs`. The datum is the bare key hash the source binds directly (validator.pluto:49-50); the `data redeemer codec ignores the redeemer exactly as the source does (Haskell.hs:25), so every redeemer shape is admitted on both sides. The v0.1.0 `PlutusV3.anyValidator` route no longer exists; this artifact replaces it.
- Net acceptance relation: the decision is the source's own beneficiary-signature gate (validator.pluto:53-58). 7-row original-shaped battery, 2 original accepts, 5 original rejects, 7 MATCH, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- The source's trace diagnostics have no on-chain counterpart; only the failure path survives.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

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
