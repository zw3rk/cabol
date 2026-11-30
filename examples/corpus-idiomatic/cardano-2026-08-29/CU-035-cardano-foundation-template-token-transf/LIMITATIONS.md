# LIMITATIONS — CU-035-cardano-foundation-template-token-transf

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Anti-batching leg (source 41-62) unenforceable: no output policy-set/name-set enumeration, no output-address-equality probe, no whole-departure-value probe (CBL-25/26) — not restated; net relation weaker here.
- Branch test approximated: no own-input-resolution probe (no probe takes the TxOutRef), so value-spent-of-asset folds ALL spent inputs instead of the script's own UTxO — a tx whose other inputs carry the target asset is guarded where the source accepts unconditionally (stronger corner).
- Script UTxOs holding a different name under the expected policy: the source locks them unconditionally (Some branch + failed has_key, even when signed); the artifact accepts them by anyone when no spent input carries (policy, assetName) — weaker corner.
- expected_policy == policy conjunct (source 65) is subsumed by the probe's exact (policy, assetName) test; not separately restated.
- Parameters are deployment placeholders (VALUE SPACES, CBL-30(3)) rather than datum-relocated, because relocation would change the escape-hatch policy; WS-ASSET-NAME caps asset names at 32 bytes vs the source's unbounded ByteArray. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — exactly the policy-change-refusal alternative the design reserves the channel for (datum relocation would have changed the escape-hatch policy; a declared parameter does not); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression). The X(32) asset-name width pin is an artifact-level deviation that stands (a sidecar Data value is variable-length).
- Datum (_datum_opt) and redeemer (_redeemer) are unused by the source; declared opaque (FILLER / USAGE DATA) and never consulted — no OMITTED policy exists to restate.
- Aiken test blocks (84-218) are property tests, not on-chain policy — not translated.
- Non-spend purposes: source else(_) { fail }; artifact rejects at the SPENDING-INFO TAG 1 boundary decode (LD-C3).

Lane uncertainties for the reviewer: Parse not run (non-goal; controller verifies). Two surface points for the parse gate: (1) FILLER replacing the Maybe-datum slot inside SPENDING-INFO — CBL-09's sanctioned skip mechanism, but that exact position is unprecedented (I avoided CU-014's flagged OPTIONAL-without-TAG composition); (2) VALIDATE SIGNATURE OF a WORKING-STORAGE item (FC07/LOCK bind datum fields). value-spent-of-asset fold semantics cited from src/cps/transform.ml:2715-2732 and its single prior exercise (CU-152), not executed here. Deployment-fill semantics of VALUE SPACES inherited from the CU-084/CU-016 convention: the deployer must fill WS-ASSET-NAME consistently with the probe's byte comparison (X(32) padding).

## pascard
- Lane l88 r27 (batch B3, verified centrally):
- RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): The pre-conversion unit is vacuous: the typed 56-zero receiver placeholder satisfies no real key, so the artifact rejects everything — including the receiver-signed asset-present claims and the dust-escape claims the source accepts (token-transfer.ak:40-74) — value-proven by r27 battery CU-035.prefail (2 source-accept rows rejected at default and -O1, pinned pluc). The honest guard is the source's validator parameter list `token_transfer(receiver: VerificationKeyHash, policy: PolicyId, assetName: ByteArray)` (token-transfer.ak:20-24): each script instance escrows one specific token for one receiver. The proposed replacement declares all three parameters in source order (dropping the invented zero const) and refuses on the first: `CU-035…pascard:60:47: error: [PASC-EP-E005] unknown script parameter type 'VerificationKeyHash'`. The asset-presence conditionality (Option matching, if/else), the has_key check on the spent value, and the anti-batching output scan stay inexpressible (PAS-15(5)(6)(8)(12)). `pascard parse` still exits 0. R27 battery CU-035.json verifies the refusal (CLAIM-VERIFIED RECORDED-GAP).

- Validator parameters (receiver, policy, assetName): receiver is instantiated as a 56-zero typed placeholder const (PAS-21(3); datum relocation rejected as a trust-model change); policy and assetName stay uninstantiated (PolicyId/ByteArray const forms stay outside the evidenced register; CU-019 precedent).
- Asset-presence conditionality (found_policy Some/None, token-transfer.ak:34-36): Option matching stays outside the surface register (PAS-15(8)) and the conditional takes the unconditional receiver-signature form (PAS-15(5)) instead. The None arm (token-transfer.ak:73).
- dict.has_key(expected_tokens, assetName) on the spent value (token-transfer.ak:66) unexpressible — no value inspection (PAS-15(12)). [CAP:VALUE-SUM]
- Anti-batching scan — no output departing the script address may carry a foreign policy or unexpected asset name (token-transfer.ak:42-62) — unexpressible: no output iteration (PAS-15(6)), no value/address comparison forms. [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Net acceptance relation (PAS-19): neither weaker nor stronger — weaker on the asset-present leg (drops anti-batching and asset-presence beyond the signature), stronger on the dust escape hatch (source `None -> True` lets anyone spend; artifact keeps it receiver-gated, fail-closed there).
- Tautological belt-and-braces check `expected_policy == policy` (token-transfer.ak:65) dropped as semantically vacuous (the list.find equality predicate already enforces it; equality spells with =, CU-022/CU-058).
- Source datum (_datum_opt) and redeemer (_redeemer) are unused in the source; the artifact mirrors that with the datum channel left unbound and redeemer arms undispatched (faithful — ABI preservation is vacuous here).
- Four Aiken test blocks are test scaffolding, not on-chain policy, and are not translated.
- else(_) { fail } (every non-spend purpose fails) is realized by the single-purpose `purpose spending` artifact (purpose pinning).

Lane uncertainties for the reviewer: Parse gate NOT run — the ask forbids running the parser; controller verifies via `dune exec pascard -- parse <file>`. `reviewer:` written as bare `queued` per PAS-21(1), treating the ask's parenthetical as instruction (3 of 4 W3 sibling headers match; CU-013 wrote the full string instead). Program name expands the truncated slug word `transf` -> `TokenTransfer` per the CU-025 `PaymentSplitter` precedent. A sibling-language artifact (CU-035-….abas, another lane) sits in the same unit directory — untouched per I-6. Datum relocation for the receiver was judged a trust-model change (the locker would choose the receiver, unlike address instantiation); a reviewer could instead hold datum relocation equivalent at lock time, which would swap the placeholder const for a datum record.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(receiver zero-key const). Verdict battery pairs-2.json CU-035-cardano-foundation-template-token-transf agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.
## adabasic

- RECORDED GAP (lane 99 r30 B3): the source spend policy needs per-output asset decomposition and scan beyond the sanctioned
asset predicates INPUTS_/OUTPUTS_PAY_ASSET_AT_LEAST(policy, name, min) and bounded scans (probes
ABA-20-value-predicate.abas, ABA-13-foreach-ok.abas; asset-presence test,
target-asset-name check, anti-batching scan over the outputs,
token-transfer.ak:26-58), none of it sanctioned (ABA-13/ABA-20). A signer-only template would accept the 4 anti-batching classes the source rejects (class (c)), so no rewrite closes the gap. The source-declared `TYPE TokenTransferDatum AS RECORD` plus `DIM TransferDatum AS TokenTransferDatum = Ctx.Datum` is the record's located anchor, refused with [ABAS-E2279] at the DIM line (CU-208 pattern; recorded in the ledger diagnostic with the live file:line:col). The r29 relocation is withdrawn.
- The source ignores its datum (spend takes Option<Data>, token-transfer.ak:26-27) and its redeemer; the dust arm (None -> True) is fail-closed by the kept signer leg (unreached).
- The spent output's address and value contents are not exposed by the locked context beyond Ctx.Datum/Ctx.Signers/Ctx.ValidityStart (ABA-08); the value-derived legs share this root gap.
- Source's four Aiken test definitions are off-chain test scaffolding, not on-chain policy; not translated.
## karda

- Spent-output policy scan (assets.policies piped into list.find, source :33-35) has no locked TxInfo view — dropped (KRD-15(5)/(6)); the policy-present branch condition is unreadable.
- Target-assetName membership in the spent value (assets.tokens + dict.has_key, :41, :66) inexpressible — dropped; a receiver-signed spend no longer proves the target token is held.
- Anti-batching sweep (list.any over outputs: without_lovelace, foreign-policy/foreign-name detection, script-address exemption, :42-62) inexpressible — dropped; a receiver-signed transaction may route foreign tokens to other addresses where the source rejects.
- Two-branch disjunction (policy present vs absent, :36-74) has no spelling; the receiver signature gate is enforced unconditionally (KRD-17(a) expressible subset) — no surrogate condition stands in for the dropped legs.
- None->True escape hatch (:70-73) dropped: UTxOs lacking the target asset now require the receiver's signature where the source let anyone spend; net acceptance relation vs source: neither weaker nor stronger (stronger on no-target-asset UTxOs, weaker on target-asset UTxOs).
- expected_policy == policy conjunct (:65) untranslated — trivially true by construction of the list.find equality; defensive tautology with no semantic content.
- Datum-presence deviation forced by the surface (KRD-15(3)): a spend here requires a Just TokenTransferDatum on the spent output; the source ignores _datum_opt (:26) and its tests pass None.
- Validator parameters relocated to the datum (KRD-19(3), CU-029/CU-148 disposition): the (receiver, policy, assetName) instance is chosen per lock-up via output datum instead of at script creation; the per-instance distinct-script-address deployment property does not survive (instance/trust-model change).
- policy (PolicyId) and assetName (ByteArray) datum fields are byte-string identities with no sanctioned locked type spelling (KRD-12, KRD-15(1)) — the datum module owns their structure; both fields are unread because their consuming legs are the inexpressible ones (CU-152 unread-field precedent).
- The four mocktail/cocktail Aiken tests (:85-218) are host-side test code with no locked-surface counterpart — not translated.
- Syntax route not run (ask forbids parser/compiler execution): locked-form artifact stands accepted-pending-route (A6) per the style guide's verification note; controller verifies at the wave integration gate.

Lane uncertainties for the reviewer: TokenTransferDatumV1 is referenced per the CU-029/CU-152 convention (resolved from the installed module set like the fixture's VestingDatumV1); the artifact does not spell the module (one-file lane law), so its three-field shape — receiver PubKeyHash (sanctioned spelling), policy/assetName byte-string structures the module owns — is described in header comments only; if the controller's installed module set differs in name or shape, the imports line needs controller reconciliation. Posture KRD-17(a) (unconditional receiver gate) over CU-017-style fail-closed 0b is a judgment call: the signature leg is source-stated and spellable, so rung (a) applies, but a reviewer may prefer (b) given the anti-batching drop. No parser/compiler route was run — the ask forbids it; locked forms stand accepted-pending-route (A6) per the style guide's verification note; the controller verifies.

## cardalog

- Anti-batching sweep (source 42-68: no departing output may carry a foreign policy or a foreign asset name of the expected policy) unexpressed - needs per-output value decomposition, address/policy/name inequality and a negated any-scan; translation accepts receiver-signed spends the source's anti-batching rejects (CLG-15).
- Target-token presence check dict.has_key(expected_tokens, assetName) (source 66) unexpressed - needs spent-value token reads (CLG-15).
- Asset-absent escape hatch (source 73: anyone may spend UTxOs lacking the target asset) fail-closed: guard inexpressible; net acceptance neither weaker nor stronger than the source (header sentence, CLG-17).
- expected_policy == policy conjunct (source 65) is tautological after list.find; no separate expression.
- Validator parameters: receiver -> deployment relation token_receiver/1 (clauseless, value fixed at deployment, no fabricated literal, CLG-19.3); policy and assetName have no call site and no datum-relocation target (source declares no datum type). R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): the declaration is now spellable (`:- param(token_receiver/1).`), but the parameter's value is a key hash and SUB-PARAM-1 forbids identity literals in source AND sidecars, so no provisioned value exists in this artifact; r7 (lane 91, B4/CLOG-E3013): clauseless-called now refuses at check time, and :- param refuses at lowering (CLOG-LOCKED-ROUTE: the lowering binds no deployment parameters yet), so token_receiver/1 keeps its documented declaration with an explicitly empty clause — the receiver-gated legs reject loudly with unchanged verdicts; the byte-freeze is superseded for this relation.
- find_input + expect Some (source 32) is structural only (_TxOutRef); the spent output's value/address reads it feeds are unexpressed (CLG-15).
- Aiken test block (source 82-218, mocktail/cocktail scaffolding) not translated - no locked-surface counterpart (CU-041 precedent).
- No datum schema module imported - the source declares no datum type; inventing one would fabricate a schema (CLG-02/CLG-15 inline-schema row).
- accepted-pending-route (A6): locked forms fail today's check route (HARNESS.md baseline 2026-09-22, exit 1 CLOG-LC2-E-PARSE); no check route was run by this lane.

Lane uncertainties for the reviewer: The None-arm fail-closed posture is a CLG-17 judgment call: the arm's body is a bare accept and its guard inexpressible; I took rung (b) because an unguarded clause would also accept asset-present spends the source's signature and anti-batching conjuncts forbid. A reviewer could instead read CLG-17(c) (documented fail-open, the CU-084 case) as covering a bare accept conditional on an inexpressible guard; the alternative and my rejection reason are recorded in the artifact header. token_receiver/1 is clauseless: as authored the entry rejects every context until deployment facts extend it (CU-019 precedent) - flagged so it is not misread as designed reject-all (the CU-033 form). Checks run this session: shasum -a 256 on the source (exact match) and textual self-checks; no check route or build was run (lanes never run builds; locked forms are accepted-pending-route per A6). Sibling-lane artifacts (.abas/.karda/.pascard) sat in the unit dir; untouched.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=2/3 rejects=2/3 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-035-cardano-foundation-template-token-transf_battery.py.
- Disclosure: Sidecar receiver disclosed; receiver-only gate discloses dust escape-hatch and anti-batch looseness (2 rows), 2 rejects matched.

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=6 accepts=0/3 rejects=3/3 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-035-cardano-foundation-template-token-transf_battery.py.
- Rewrite: the r31 receiver-gated Some-arm clause is dropped (CU-214 precedent) - its
  anti-batching and target-token conjuncts are inexpressible (CLG-11/CLG-15) and it
  accepted a receiver-signed foreign-departure spend the source rejects. The entry
  predicate has no clause (fail-closed; the compiler emits the CLG-17(b) notice).
  The three source accepts are disclosed under-accepts; every source reject rejects
  on both sides. The r32 sentinel import (cu035_value_policy_v1, no such module) is
  removed; no fake E3102 import is reintroduced.
## r31 recorded-gap appendix (lane 90 r31 batch-07)
Target-branch value-inspection legs behind the receiver gate: value battery CU-035-cardano-foundation-template-token-transf.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `TokenTransferOutputsClean` at
check/compile (default and -O1) with no artifact shipped (battery
CU-035-cardano-foundation-template-token-transf.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
