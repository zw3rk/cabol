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

- Lane w3c-2 (2026-12-08, Wave 3c-2 FAITHFUL, ADDENDUM 13(3)): the spent UTxO is selected by `In.OutRef = Spend.TxOutRef`, mirroring the source `find_input(inputs, utxo)` (token-transfer.ak:32), with exactly one match required like the source `expect Some`. Battery r37-batteries/CU-035.json value-proves 18 rows at default and -O1 with the pinned pluc: 6 accepts match the source (rows acc-asset-present-receiver-signed, acc-relock-same-address, acc-dust-no-policy-unsigned, acc-dust-ada-only-unsigned, acc-spent-dust-second-input, FAILCLOSED-second-script-input-asset-unsigned) and all 12 source-rejects are rejected (rows rej-asset-present-unsigned, rej-foreign-policy-leaves, rej-foreign-name-leaves, rej-leak-to-staked-variant-of-input-address, rej-spent-asset-unsigned-second-input, rej-unknown-out-ref and the rest of the rej- rows), with no fail-open and no fail-closed row.
- (retired form, superseded w3c) lane w3a (2026-12-07, Wave 3A PARTIAL, ADDENDUM 13(3)): the r27 refusal ([PASC-EP-E005] unknown script parameter type, no value inspection) is replaced by a compositional rendering of the spend handler. The three validator parameters (receiver, policy, assetName, token-transfer.ak:20-24) are typed script parameters ReceiverKey / PolicyHash / TokenName valued from the deployment sidecar r37-batteries/CU-035.params.json; the datum and redeemer stay unread, like the source. Battery r37-batteries/CU-035.json value-proves 15 rows at default and -O1 with the pinned pluc: 4 accepts match the source (rows acc-asset-present-receiver-signed, acc-relock-same-address, acc-dust-no-policy-unsigned, acc-dust-ada-only-unsigned) and all 10 source-rejects are rejected (rows rej-asset-present-unsigned, rej-foreign-policy-leaves, rej-foreign-name-leaves, rej-leak-to-staked-variant-of-input-address, rej-name-absent-from-policy and the rest), with no fail-open row.
- (retired form, superseded w3c) disclosed difference F1 (fail-closed): the retired surface could not decompose the spent TxOutRef, so the rule was applied to every own-script input of the transaction; an invocation the source accepts rejected when a second UTxO of the same script in the transaction would fail the rule (row FAILCLOSED-second-script-input-asset-unsigned).
- The None arm is True (token-transfer.ak:73), so UTxOs without the expected policy accept unsigned (rows acc-dust-no-policy-unsigned, acc-dust-ada-only-unsigned). Output addresses compare as full address Data, so the same script hash with a staking part counts as another address (row rej-leak-to-staked-variant-of-input-address).
- (retired form, superseded w3a) the r27 zero-key placeholder gate accepted nothing; the r27 prefail battery keeps that history.

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR TokenTransfer SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap and its datum relocation are retired.
- The source validator parameters (receiver, policy, assetName) (token-transfer.ak:20-24) are `PARAMETER Receiver AS PaymentKeyHash`, `PARAMETER TargetPolicy AS PolicyId`, `PARAMETER TargetName AS AssetName`, delivered in the `--params` deployment sidecar (SUB-PARAM-1). The source ignores its datum and redeemer (token-transfer.ak:26-27); the artifact reads neither.
- The spent input is found by comparing each input's output reference with `Ctx.OwnRef` (token-transfer.ak:32; a missing input rejects, as `expect Some` does). Inputs and outputs are decoded as the TxInInfo/TxOut wire records `SpentIn`/`ValueOut`, with the value as `MAP OF ByteString TO MAP OF ByteString TO Integer`; `LOOKUP` tests policy presence (token-transfer.ak:34-36) and the target asset name (token-transfer.ak:66).
- Anti-batching (token-transfer.ak:42-62): for every output whose address differs from the spent input's address, the artifact counts the non-lovelace policies and the names under the target policy and rejects when either count exceeds what the target policy and target name account for. This is the count form of the source's `has_unexpected_policies`/`has_unexpected_names` over canonical ledger values (one entry per policy and per name).
- Spent values without the target policy are spendable by anyone and skip the output scan (token-transfer.ak:73); spent values with the policy require the target name, a receiver signature (token-transfer.ak:66-67) and no departure. All 22 battery rows carry the original's verdict (12 accept, 10 reject), non-spending purposes reject (token-transfer.ak:77-79).
- Decoding follows the TxInInfo/TxOut wire records `SpentIn`/`ValueOut` with the value as a policy-to-name-to-integer map, where the source reads fields lazily; inputs and outputs of other shapes are outside the battery rows (ledger-built transactions do not carry them), so the artifact's verdict on them is not measured.

## karda

- Wave 3d-3 (open-world re-expression): the unit is `PlutusV3.spending[`data; guard]`, the datum-unread arm: datum and redeemer are not decoded, exactly as the source ignores its `Option<Data>` datum and `Data` redeemer (token-transfer.ak:26-27). Datum-less spends and spends carrying any datum or redeemer shape verify as the source judges them.
- Parameter position: the source's validator parameters (receiver, policy, assetName; token-transfer.ak:20-24) are instance literals (receiver 0x52 key hash, 0x50 policy id, `TKN` asset name), one artifact per deployment, not datum fields.
- Spent input: the input whose ref equals the ScriptInfo out-ref (`tx.in.ref ~ tx.spent`, find_input at :32); an unknown out-ref rejects (expect Some).
- Policy absent from the spent value: accept (the None arm, token-transfer.ak:73), signature not required.
- Policy present: the asset name must be a key of the policy's token map (dict.has_key, :66), the receiver must be among the signatories (key_signed, :67), and no output at an address other than the spent input's address (full address equality, so a staked variant of the same script hash is a different address, :63) may carry a policy other than ada and the expected one (:44-47) or a token name other than the asset name under the expected policy (:48-62). The output leg is the per-output-value fold `foreign' tx.out.val` over the key lists (`!v`) with membership probes (`ks ? key`), counted with `+/` against the address mask.
- Non-spend `else(_) { fail }` (token-transfer.ak:77-79): the spending combinator rejects minting and the other ScriptInfo purposes (battery row rej-minting-purpose).
- Net acceptance relation: FAITHFUL. 18-row original-shaped battery, 6 original accepts, 12 original rejects, 18 MATCH + 0 disclosed DIFFs, 0 wrong-accepts, default and -O1 agree under the pinned pluc.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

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
