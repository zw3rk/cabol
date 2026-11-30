# LIMITATIONS — CU-235-imperator-proof-of-concept-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Datum encoding delta: the source accepts a bare key-hash bytestring datum; the artifact requires Just Constr 0 [28-byte key hash] — bare-bytestring datums reject at the boundary decode (fail-closed at the encoding, CU-231 precedent).
- Datum-absence REJECT branch ("BENEFICIARY KEY DATUM IS REQUIRED") is unreachable in the V1 source (spending always binds a datum); it is the locked OPTIONAL envelope's explicit absence path (CBL-07).
- Source's observational traces ("found sigs", "checking sig", "sig valid") and the OOB Error arm are dropped — no acceptance effect; malformed contexts reject at the boundary decode.
- The "beneficiary sig missing" failure literal cannot attach to VALIDATE (no ON-failure phrase on the locked surface); preserved in the banner, failure carried by VALIDATE SIGNATURE itself.
- Name dispatch ("main" selector plus VNI error arm) has no locked counterpart; the entry ABI is declared by PROCEDURE DIVISION USING SCRIPT-CONTEXT (AUTH: entry never name-derived).
- Era mapping: source reads Plutus V1 TxInfo position 7 (signatories); artifact declares the locked V3 sixteen-field TxInfo layout (LOCK:10-29; CU-031:56-59/CU-231:95-98 precedent).
- No parser/build executed (lane interlock; ask forbids it): locked-surface forms are expected to be rejected by today's pre-lock route (style-guide A6) — the controller verifies; checks run were hash (shasum -a 256, match) and textual self-checks (token order, columns, division structure, no foreign syntax).
- Net acceptance relation (CBL-28), stated not claimed as proof: neither weaker nor stronger as a policy relation — accept iff a spending datum is present and the beneficiary key it carries is among the signatories; the encoding delta is fail-closed.

Lane uncertainties for the reviewer: License recorded exactly as given (unknown): CC-0235's corpus license record is empty and the row is a W7 user-ruling promotion — disclosed here per the ask's license caveat; never upgraded or invented. Purpose `spending` is inferred from the row's deployment artifacts (validator.addr testnet script address; validator.plutus declaring "PlutusScriptV1"), since the pinned pluto term itself is purpose-agnostic. The source is compiled output; policy was read from validator.pluto:1 with its readable twin validator.imp (same pinned commit) as ground truth. Lane id `w7-cu-0235-cabol` is used exactly as the ask directs; W7 sibling CU-231 used a `wave-cu-...` spelling — the controller reconciles coverage ids. Reviewer stays `queued`; no self-acceptance. The CU-235 directory pre-existed with sibling-language artifacts from parallel lanes; this lane wrote only the .cabol.

## pascard

- RECORDED GAP (lane 88 r30, supersedes the r27 FAITHFUL below): the source binds the bare key-hash datum and compares it with the signatories (`==d` walk); the surface decodes Constr-0 records only and a scalar bind refuses ([PASC-EP-E005]), so the retired one-field-record artifact rejected every source-shaped transaction and accepted Constr-0 datums the source rejects (r30 wire probes, r30-batteries/cu231_235_bare.r30.log). The honest DatumIsBareKeyHash guard trips the located [PASC-EP-E008] refusal; no artifact ships. Net relation liveness-only. Battery refs: r30 refusal battery CU-235.json (CLAIM-VERIFIED RECORDED-GAP) with the retired r27 battery superseded.
- Datum ABI (retired form; superseded by the RECORDED GAP bullet above): the source datum is the bare key-hash Data itself while the retired artifact decoded the campaign stand-in one-field record BeneficiaryDatum — the "corresponding encodings" note was wrong about the consequence (it rejected every source-shaped transaction), and no artifact ships now.
- Trace statements have no surface form (PAS-07): "found sigs", "checking sig", "sig valid", "beneficiary sig missing" dropped; a failed require aborts silently (no reject statement, PAS-15(4)).
- Entry-name dispatch ("main" check, "VNI" error) is imperator's compiler machinery, not policy — rendered as the fixed program entry.
- Manual signer-count fold (valid_sigs := 0; +1 per Data-equal sig; <i 1 -> Error) rendered as the sanctioned membership gate SignedBy; count >= 1 is exactly membership (no loops on surface, PAS-15(6)/PAS-09). [CAP:LOOPS]
- Indexed field reads fields(ctx)[0]/fields(tx_info)[7] incl. the fold's "OOB" error path rendered by SignedBy's checked decode; source reads V1 signatories at field 7, surface's V3 profile carries them at field 8.
- Era uplift: source is PlutusScriptV1; artifact declares plutus v3 (surface law; CU-231 precedent).
- Net acceptance relation (retired form; superseded: the retired form was not "neither weaker nor stronger" — it rejected every source-shaped datum; the current unit ships no artifact).
- Parse gate not run by this lane (interlock: controller verifies); reviewer: queued pending senior review.

Lane uncertainties for the reviewer: License recorded verbatim as "unknown": this is a user-ruling W7-makeup promotion row whose corpus license record is empty; never invented or upgraded. purpose: spending is inferred from artifact shape, not a declaration in the pinned .pluto: three on-chain args with ctx third (README:65-79 shows main's params bind runtime args directly), PlutusScriptV1 validator.plutus and script-address validator.addr ship alongside, and a minting policy takes two args — the datum-carried-key reading rests on this 3-arg shape; unlike CU-231, the repo has no off-chain driver fixing the datum position. Parse gate NOT run (lanes may not run parsers/compilers; controller verifies) — shell 3 is the route-register form expected to parse.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.beneficiary). Verdict battery pairs-2.json CU-235-imperator-proof-of-concept-contracts agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.
## adabasic

- RECORDED GAP (lane 99 r30 B3): the source passes the key hash positionally as the bare datum (function(pkh, _, ctx) at validator.pluto:1; validator.imp:1-18) — bytes, not a Constr record. The locked DIM decodes only tag-0 Constr records through USES modules; a bare-bytes DIM (`DIM Pkh AS ByteString = Ctx.Datum`) has no checked lowering and is refused with [ABAS-E2279] (recorded in the ledger diagnostic with the live file:line:col). The r29 one-field relocation is withdrawn: it decoded Constr 0 datums the source rejects and rejected every positional datum the source accepts. (probe ABA-03-bare-datum.abas)
- No factory-PARAMETER rewrite: the source takes its redeemer positionally ("_", read by position at validator.pluto:1), which a datum/redeemer-blind parameter template would mis-handle (class (c)).
- Counting loop and counter (validator.imp:5-12) have no locked-surface loop (ABA-13); folded into the exact membership form, unreached here.
- Four trace statements (found sigs / checking sig / sig valid / beneficiary sig missing) have no locked-surface trace construct; dropped as observational-only (ABA-22(a)).
- Compiled artifact's entry-name dispatch shell not translated — compiler harness, not policy.
- Target era: source ships PlutusScriptV1; locked surface fixes TARGET PlutusV3 (ABA-03).
- License recorded exactly as given: unknown (corpus provenance license_files: []).
## karda

## karda

- FAITHFUL (lane 90 r36): the whole single-gate policy (validator.imp:6-16) on the source's exact wire shape —
  the datum is the bare key-hash Data in the first ABI argument, compared with ==d against each signatory.
  The prior BeneficiaryDatumV1 record form is retired: the policy peels the required-Just datum cell to the raw
  Data and states the valid_sigs fold as plain membership (KRD-10 single-signer idiom). Battery
  r36-batteries/CU-235-imperator-proof-of-concept-contracts.log proves the rows at default and -O1 (pinned
  pluc), each source verdict corroborated by the original PlutusScriptV1 program under pluc.
- Net acceptance relation: identical to the source — accept iff the datum Data-equals a signatory; non-bytes
  datums (Constr, Int, ...) refuse on both sides (source: ==d False; artifact: bytewise-membership fault).
  No datum-presence/record-shape strengthening remains.
- Diagnostic traces "found sigs", "checking sig", "sig valid" dropped — no trace construct on the locked
  surface (KRD-15 frozen extension list); no acceptance-relation change; failure-path message preserved as the
  require message.
- Generated-code counting accumulator (valid_sigs fold, +i 1) degenerated to membership; identical acceptance
  predicate (count >= 1 <=> at least one occurrence).
- Entry-name gate ("main"/"VNI" error) mapped to explicit exportValidator registration; the invalid-name error
  path is unreachable by construction (KRD-05).
- Unused redeemer parameter _ has no policy ABI on this surface ([ctx] takes the context alone); source never
  reads it — no behavior change.
- Raw UnConstrData/SndPair/index-7 walk incl. the generated "OOB" error mapped to the checked signatory view
  and the Maybe-cell peel — boundary work per LD-K3, not policy code.
- Era note: the source ships PlutusScriptV1 (validator.plutus); the surface lowers to Plutus V3 ScriptContext
  shapes. The policy reads only the signatories, whose V1/V3 encodings coincide as key-hash lists; every row's
  source verdict was executed on the V1 original, artifact verdicts on V3 contexts.
- reviewer header token left 'queued'; no self-acceptance.
## cardalog

- Trace messages (VNI, found sigs, checking sig, sig valid, beneficiary sig missing, OOB) dropped as instrumentation — no trace spelling exists on any .clog code line (CU-231 precedent); no acceptance effect.
- Compiler entrypoint-name wrapper (==b "main" / VNI-Error arm, dead for the applied "main") not translated — program ABI, not policy; entry selection is export_validator/1 (CLG-03).
- Count-then-threshold leg (valid_sigs >= 1) rendered as tx_signer/2 membership — logically equivalent (fixed key counted ≥ 1 iff present); count/2 unused to stay on the locked aggregate-free surface (CLG-11 caveat).
- Hand at-index decodes (ctx field 0, tx_info field 7) and their OOB guard replaced by the schema-checked clause head (LD-D1) — OOB decode unreachable; mismatch is ordinary clause failure.
- Bare-Data datum wrapped as one-field product imperator_datum(Beneficiary) via imported imperator_datum_v1 (datum schema modules not resolvable products at the base commit) — datum-ABI change, not policy; on the source's bare encoding the artifact is strictly stronger, on the wrapped shape neither weaker nor stronger (net-relation sentence in header, CLG-17).
- Explicit Error () rejection → no-solution rejection (LD-D1/CLG-03 ordinary clause failure).
- Redeemer never read in the source (twin `_`, compiled 0x5f) → named ignore _Redeemer, no redeemer tag facts.
- Whole artifact is accepted-pending-route per A6: today's check route rejects the locked surface (HARNESS.md baseline); the lane ran no builds/parsers/compilers per the work order — the controller verifies.

Lane uncertainties for the reviewer: License recorded exactly 'unknown' per the work order's caveat; the pinned commit's own .corpus-provenance.json has license_files: [], consistent — this W7 row is a user-ruling promotion, disclosed here for the controller. The pinned .pluto is the imperator compiler's Pluto output (README.md:4,60); the human-readable twin validator.imp:1-17 (policy-identical) and same-directory validator.plutus/validator.addr grounded the ABI/purpose reading — none is the pinned artifact, cited as dependency facts per the CU-085/CU-231 sibling practice. The 'VNI' acronym expansion is not asserted; the compiler-ABI reading of the wrapper is grounded in the README showcase's identical wrapper. date 2026-09-30 is the work-order-pinned value (session date 2026-10-02). No cardalog check/parse run — the work order forbids builds/parsers/compilers; the controller verifies.

Controller unit-level note (2026-09-30, W7 r1 revise adjudication): the pinned `examples/validator/validator.addr` is a testnet enterprise SCRIPT address (bech32 header 0x70 = CIP-19 type 7, verified by decode) — the karda section's 'payment address' reading below is corrected to 'script address' by this note. Additionally, the address credential matches none of the blake2b224 variants of the shipped validator.plutus (r1-reviewer finding, verified) — the shipped .addr is not demonstrably the on-chain address of that script file; recorded as an identity nuance, non-blocking (the artifact asserts only the address kind).

# lane-90-r36 addendum for CU-235-imperator-proof-of-concept-contracts

- FAITHFUL (single sig gate on bare key-hash datum, 7 rows): karda artifact rewritten (locked surface, no src/ changes); full account in T/l90-karda/r36/CU-235-imperator-proof-of-concept-contracts/verdict.md; the rewritten `## karda` section above supersedes the prior section.

## karda-r37 battery (CU-235-imperator-proof-of-concept-contracts)

- Schema migration only (no verdict change): the r37 battery carries the ORIGINAL's verdict in `expect` (identical here — every row MATCHes), purpose, source_lines, encoder def: quotes, and datum_shape per the r37 format. 7 rows, 2 original accepts, 5 original rejects, 0 DIFFs, 0 wrong-accepts at default and -O1. membership exact on the original V1 wire shape.
