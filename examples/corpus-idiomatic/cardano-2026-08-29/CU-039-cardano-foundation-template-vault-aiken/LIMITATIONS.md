# LIMITATIONS — CU-039-cardano-foundation-template-vault-aiken

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2207] at line 78 (`REQUIRE Ctx.ValidityStart > VaultState.WaitTime + VaultState.LockTime`); the gap needs a source guard per the arm-level RECORDED GAP comment.
- Diagnostic-vs-capability note: the diagnostic is an arithmetic-operand type refusal naming the `+` the FINALIZE cool-down leg needs; the gap is the valid_after(validity_range, waitTime + lock_time) cool-down sum per the arm-level RECORDED GAP comment.
- Recorded gap (ABA-22b): no arm is expressible; all three arms keep REJECT statements below the check refusal (unreached); the unit ships nothing, so no posture is deployed and nothing is accepted, rejected, or fail-closed by it (the source accepts well-formed WITHDRAW/FINALIZE/CANCEL spends).
- WITHDRAW (vault.ak:45-69): lovelace conservation over outputs back to the vault address and per-datum-bearing-output lock_time stamp checks are inexpressible (no output/address/value access, probe ABA-08-ctx-outputs.abas; no general fold, probe ABA-13-foreach.abas); owed policy documented in comments.
- FINALIZE (vault.ak:74-80): cool-down valid_after(validity_range, waitTime + lock_time) needs integer addition, unattested on the locked surface; the arm keeps its REJECT below the check refusal (unreached) rather than spelling a lock_time-only check.
- CANCEL (vault.ak:85-97): same conservation rule inexpressible; the arm keeps its REJECT below the check refusal (unreached). (probe ABA-08-ctx-outputs.abas)
- Parameter relocation (ABA-24(3)): owner and waitTime move from validator parameters to decoded-datum fields Owner and WaitTime - instance/trust-model change (parameter selection moves to output-datum configuration).
- Option-datum tightening: the DIM requires a present, well-formed datum; source states without a scheduled withdrawal (WITHDRAW/CANCEL with empty datum) stay unreachable here since check refuses first — recorded gap, not a deployed tightening.
- ABA-21 strict mapping recorded but unexercised: vodka 0.1.23 valid_after is strict (validity start > t), grounded in vault aiken.lock:10-11 and off-chain drivers (pycardano/vault.py:392, meshjs/vault.ts:197); no REQUIRE spells it because no arm accepts.
- key_signed(owner) is documented as the Owner IN Ctx.Signers mapping but appears in no REQUIRE (no accepting arm).
- Verification route not run: the ask forbids running parsers/compilers, so 'dune exec adabasic -- parse <file>' was not executed; artifact is accepted-pending-route pending controller verification.

Lane uncertainties for the reviewer: Two judgment calls the reviewer may weigh differently. (1) Posture: ABA-22 rung (b) was recorded over rung (a) for FINALIZE because the expressible subset (Owner signature + Ctx.ValidityStart > LockTime) drops the waitTime extension and would authorize collection during the wait window - the exact transition the inexpressible leg gates; CU-005's Settle revision kept a weakened partial, so precedent cuts both ways. The rung-(b) REJECT sits below the check refusal (unreached) and deploys nothing since the unit ships nothing. (2) Arithmetic: integer + treated as unattested on the locked surface (no fixture/authority instance; grep over all sibling .abas artifacts found none). If the controller reads LD-A3's 'policy uses typed BASIC expressions' as sanctioning addition, FINALIZE could be spelled and only WITHDRAW/CANCEL would keep unreached REJECTs. Field types for the WithdrawDatumV1 schema (Owner/WaitTime/LockTime) are registry-side, not spelled in-artifact.

## cabol

- Script parameters owner and waitTime relocate into the spending datum in source order (CBL-30 default; CU-021 precedent): one address hosts many vault instances, owner/waitTime selection moves to deposit-datum configuration (instance/trust-model change).
- Datum shape deviates from source: WithdrawDatum{lock_time} becomes Constr 0 [owner, wait_time, lock_time] (relocated payload), disclosed in banner.
- WITHDRAW/CANCEL now require the spending datum to carry the relocated owner; the source's datum-less WITHDRAW/CANCEL paths (vault.ak 46, 86 read no datum) reject with SPENDING DATUM IS REQUIRED — narrower than source.
- WITHDRAW conservation leg (lane 53 r2 rung a): total lovelace returning to the full spent address equals the spent output's own lovelace (vault.ak 47-51/66), spelled via the outref-identified spent UTxO, value-of-nth-input-asset and sum-output-value-at-address.
- WITHDRAW per-continuing-output reschedule discipline (lane 53 r2 rung a): each datum-bearing output at the spent address carries an inline WithdrawDatum whose lock_time is already past (vault.ak 53-64), spelled via the output walk with the Constr-2 inline match and the strict IS AFTER fence per output lock_time (CBL-27). WithdrawDatum shape (lane 53 r4): the inline payload must rebuild whole-Data-equal to Constr 0 [lock_time] (source vault.ak 61 expect) — an extra-field WithdrawDatum with a passing lock_time rejects (sweep vectors withdraw-extra-field vs lock99 twin).
- CANCEL conservation leg (lane 53 r2 rung a): funds stay in the vault (vault.ak 88-92/94), same spelling as WITHDRAW's conservation plus the owner signature.
- CBL-28 net acceptance relation (lane 53 r4): WITHDRAW and CANCEL match the source on datum-carrying invocations for every established leg (verified: valid schedule/reschedule/cancel accept; unsigned, wrong-signer, drained, future-lock and hashed-datum cases reject; reviewer vectors CU-039.mismatch-tag0/tag2 still reject; extra-field-datum and redeemer-arity cases reject), narrower on datum-less paths; FINALIZE matches the source (cool-down fence via COMPUTE WS-READY-AT plus owner signature; source vault.ak 71-80 runs no output checks). No weaker corner remains: the WithdrawDatum shape is enforced by rebuild and the nullary redeemer shape (WITHDRAW/FINALIZE/CANCEL, vault.ak 20-24) by a whole-Data entry gate.
- WS-READY-AT is PIC S9(18) USAGE COMP-5 (CBL-22 WS convention): the wait_time + lock_time fence is range-restricted to signed 18 digits where the source uses arbitrary-precision Int.

Lane uncertainties for the reviewer: 1) No parse/lint/build run — the ask bars parsers/compilers; controller verifies; per style-guide A6 the locked forms (USAGE DATA TAG, OPTIONAL, POSIX-TIME-RANGE) are expected to be rejected by today's pre-lock route, so the row should be recorded accepted-pending-route. 2) The COMPUTE continuation breaks after '=' and '+': token_faucet.cabol:53-54 attests the '=' break; a trailing '+' break is unattested in the corpus (COMPUTE <id> = <arith-expr> is grammar-attested, Formal Grammar Specification:143). 3) A WS fence for VALIDATE TIME-RANGE (WS-READY-AT) is attested only in pre-lock examples (defi-staking-example.cabol:72, token_faucet.cabol:55), not in a locked fixture. 4) Aiken Int mapped to USAGE POSIX-TIME per CU-041's lock_until precedent. 5) Lane token uses the ask's explicit w1-cc-0039-cabol (matches W1 sibling CU-021), not the CBL-30(2) unit-based scheme.

## cardalog

- Locked-surface route gap (A6): cardano_plutus_v3 and vault_datum_v1 are named locked-surface imports but not resolvable products at base commit 2c2700d; artifact is accepted-pending-route, not downgraded to the pre-lock surface.
- WITHDRAW/CANCEL conservation check (find_input resolution vault.ak:46,86; own-address output filter and lovelace sum vault.ak:47-51,88-92; equality vault.ak:66,94) has no attested locked-surface relation — recorded capability gap (CLG-15), CU-019 find_input/own-output precedent.
- WITHDRAW continuing-output lock_time-already-past checks (vault.ak:52-64: datum-bearing output filter, InlineDatum decode, valid_after per output) have no attested relations — recorded capability gap, never a silent drop.
- Net acceptance relation (CLG-17): with deployment values bound, FINALIZE is neither weaker nor stronger than the source (source states no output checks on FINALIZE, vault.ak:71-73); WITHDRAW and CANCEL are weaker than the source (conservation and continuing-output checks inexpressible), still gated by the owner signature; as written — deployment values unbound (vault_owner/1 clauseless, vault_wait_time/1 the unvalued param) — the artifact accepts nothing (reject-all pending deployment instantiation, the CU-019 posture).
- Validator parameters owner/waitTime (vault.ak:30) — R4-P2 re-expression (CLG-28/SUB-PARAM-1): waitTime is now the declared deployment fact `:- param(vault_wait_time/1).` (artifact :126) whose integer value binds at compile from the deployment sidecar `CU-039-cardano-foundation-template-vault-aiken.deployment.json` next to the artifact (representative sample 3600 slots, CBOR 190e10, machine-validated through the shared apply path; the source fixes no default — vault.py:244-249 applies waitTime per deployment); owner stays the clauseless deployment relation vault_owner/1 because its key-hash value is identity and SUB-PARAM-1/FAM-2 forbid identity literals in source AND sidecars (the checked key still arrives only from the script context, via tx_signer/2). Datum relocation was rejected for waitTime because it would change the policy (cool-down baked into the address, vault.ak:17-18). The check route still refuses this artifact — sole blocker re-verified 2026-10-13: with the comparison reduced to From > LockTime the module checks clean (exit 0, manifest `declared_params: ["vault_wait_time/1"]`), so the pending infix-+ form below is the only refusal standing between this artifact and a flip.
- Infix + in From > WaitTime + LockTime is unattested in canonical or accepted cardalog artifacts (repo grep this session); it extends the fixture-attested ground comparison (CLG-07) minimally and is recorded pending-route.
- Redeemer tag dispatch (tx_redeemer_constr/1 + tag facts) is the FC05/FC06 pre-lock idiom, pending-route on the locked surface (CLG-15 row).
- The CLG-12 `:- predicate/1` / `:- argument/3` / `:- determinism/2` forms used for the seven
  local relations (artifact :101-121) are LD-D3 authority-sanctioned supplemental forms, not
  fixture-attested (CU-017 cardalog LIMITATIONS bullet 1, CU-019 LIMITATIONS:55 precedent);
  the `payment_key_hash` type atom and the `in`+`semidet` selector shape
  follow CU-019 :64-72 and the pre-lock FC05/FC06 dispatch declarations. `vault_wait_time/1`'s
  former `out`+`semidet` triple — the W1 lane's recorded single-value-producer judgment
  — was replaced by the R4-P2 re-expression with the CLG-28 `:- param(vault_wait_time/1).`
  (artifact :126), the same single-value deployment producer with type-by-use at the
  comparison; no explicit bound is owed (LD-D3).
- FINALIZE timing is intentionally strict (From > ...) per vodka valid_after 0.1.23 (aiken.toml:19-20) and CLG-16 — a deliberate divergence from the locked FC01 fixture's inclusive >=, whose own source policy was inclusive.
- Datum module vault_datum_v1 carries the source type WithdrawDatum{lock_time} under the <contract>_datum_v1 sibling convention (constructor vault_datum/1), so constructor name diverges from the source type name (CU-041 convention note).
- Ignored spent-datum slot _SpentDatum in the WITHDRAW/CANCEL heads (artifact :160, :195; line references shifted +7 by the R4-P2 param re-expression) has no locked-fixture precedent (fixture binds just(...)); chosen because the source leaves the spent datum unread in those branches (read only on FINALIZE, vault.ak:75); schema still validates the position per LD-D1 (disclosed in artifact comments :151-155, :188-190).
- No check/build was run by this lane (ask forbids parsers/compilers); textual self-checks only: header token order (lines 1-12), foreign-token scan (none), paren balance (65/65).

Lane uncertainties for the reviewer: vodka 0.1.23 is not vendored in the corpus snapshot; the STRICT valid_after reading rests on CLG-16's pinned ruling and the vault's own offchain driver (vault/offchain/pycardano/vault.py:392 'lock_time must be < validity_start', :428-430 'tip > lock_time + waitTime', :466 '+1') rather than locally-read helper source — same footing as CU-041's accepted limitation. Aiken enum tags 0/1/2 follow declaration order (standard Aiken semantics); the pinned blueprint was not inspected. vault_wait_time/1 mode out/semidet (vs CU-019's in for factory_owner) is this lane's judgment: the FINALIZE clock consumes the value. No parser/check route was run (ask forbids builds/parsers/compilers; controller verifies), so spelling of the infix + form, the directives, and the head schemas is unverified by machine — accepted-pending-route (A6).

## karda

- Three-way Action redeemer dispatch inexpressible (KRD-15(4)): only the FINALIZE arm is translated as the unconditional policy; WITHDRAW and CANCEL spends reject under this artifact (fail-closed drop).
- WITHDRAW/CANCEL lovelace-conservation leg (sum of outputs filtered to the script address) is a ledger traversal view outside the locked contract (KRD-15(5)) — dropped with its arms.
- WITHDRAW's per-continuing-output InlineDatum lock_time-already-in-the-past inspection (KRD-15(5),(6)) — dropped with its arm.
- Source Option<WithdrawDatum> datum-less idle state unrepresentable: the locked combinator requires a Just WithdrawDatum on every spend (KRD-15(3)); CANCEL's revert-to-datum-less transition lost with its arm — a fail-closed tightening.
- Parameters owner and waitTime relocate into the datum (KRD-19(3)) — instance/trust-model change: per-instance distinct script address and baked-in cool-down do not survive; selection moves to output-datum configuration.
- Net acceptance relation: strictly stronger than the source — every artifact acceptance (owner-signed, tx starting strictly past lockTime+waitTime) is a source FINALIZE acceptance under matching datum contents; source WITHDRAW schedulings, CANCEL aborts, and datum-less idle-state spends reject.
- Datum field names normalized to lowerCamelCase (lock_time -> lockTime); waitTime/lockTime typed POSIXTime where the source has Int.
- Cool-down sum spelled with scalar q addition, not directly attested in a locked artifact (core q per PHASE8-DESIGN-ACTIONS.html:963) — reviewer to confirm.

Lane uncertainties for the reviewer: Scalar q addition ((datum`waitTime)+datum`lockTime) is core q under the honest q/K subset ('all policy expressions remain q-shaped', PHASE8-DESIGN-ACTIONS.html:963) but is not directly attested in any locked artifact — flagged for reviewer confirmation. WithdrawDatumV1 is not a shipped module; like the fixture's VestingDatumV1 it is resolved from the installed module set, so the artifact alone does not prove module availability. POSIXTime stands in for the source's Int time fields (POSIX ms). lock_time normalized to lockTime (KRD-11). The CU-039 adabasic sibling fail-closed all three arms (no arithmetic spelling there); this lane takes the higher KRD-17 rung because karda expresses the FINALIZE legs exactly — controller reconciles per unit. Syntax route not run (ask forbids parsers; locked forms are accepted-pending-route per A6 and the base-commit route rejects them, karda.md verification note).

## pascard
- Lane l88 r27 (batch B3, verified centrally):
- RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): The pre-conversion unit is vacuous: the typed 56-zero owner placeholder satisfies no real key, so the artifact rejects everything — including the owner-signed WITHDRAW/FINALIZE/CANCEL flows the source accepts (vault.ak:39-98) — value-proven by r27 battery CU-039.prefail (1 source-accept row rejected at default and -O1, pinned pluc). The honest guard is the source's validator parameter list `vault(owner: VerificationKeyHash, waitTime: Int)` (vault.ak:30): the authorizing owner and the cool-down baked into each vault address. The proposed replacement declares both parameters in source order (dropping the invented zero const) and refuses on the first: `CU-039…pascard:71:44: error: [PASC-EP-E005] unknown script parameter type 'VerificationKeyHash'`. The lock_time + waitTime addition (no arithmetic, PAS-15(11)), the lovelace conservation scan, and the continuing-output lock_time checks stay inexpressible. `pascard parse` still exits 0. R27 battery CU-039.json verifies the refusal (CLAIM-VERIFIED RECORDED-GAP).

- owner validator parameter -> typed 56-zero const placeholder (PAS-21(3), CU-019), not a source value; artifact fail-closed until instantiated with a real key hash
- owner deliberately NOT relocated to datum: relocation would force Datum reads in WITHDRAW/CANCEL arms whose source preconditions accept datum-less idle vaults (vault.ak:45-69, 85-97 never read the spent datum)
- waitTime validator parameter dropped: its only use needs waitTime + lock_time and no arithmetic operator is evidenced (PAS-15(11)); the cool-down is unenforceable [CAP:ARITH]
- FINALIZE time check spelled StartsAfter(Datum.lock_time) — weaker than source: also accepts the cool-down window (lock_time, lock_time+waitTime] the source rejects (given waitTime >= 0)
- WITHDRAW lovelace-conservation leg (outputs back to script == spent lovelace, vault.ak:47-51,66) dropped: no output scan/aggregation/own-address accessor (PAS-12, PAS-15(6)); with a real owner, WITHDRAW accepts fund-draining txs the source rejects [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- WITHDRAW per-continuing-output inline-datum lock_time check (valid_after strict, vault.ak:52-64) dropped (same scan gap): the source's anti-clock-rollback discipline on re-scheduling is unenforceable
- CANCEL lovelace-conservation leg (vault.ak:88-94) dropped (same gap): CANCEL gated only by the owner signature
- VerificationKeyHash -> PaymentKeyHash nominal coarsening (surface has one key-hash type; CU-029 precedent)
- Net acceptance relation vs source: fail-closed as written (placeholder owner); once instantiated: weaker (limitations 4-7); datum-presence semantics of all three arms preserved exactly

Lane uncertainties for the reviewer: 1) lane id: the ask pins w1-cc-0039-pascard while PAS-21(2) retires CC-row lane ids for wave-<unit-slug>-pascard; I followed the ask, matching same-wave sibling CU-037 (w1-cc-0037-pascard) — controller to reconcile. 2) reviewer token written verbatim 'queued (a senior review is pending; you never self-accept)', matching CU-037's identical header value. 3) Parse gate NOT run — lane law forbids parsers/builds; shell 2 is route-register, expected to parse per the style-guide parse-gate note; controller verifies. 4) owner-as-const vs owner-in-datum is a disclosed posture choice (PAS-21(3) carve-out); a reviewer could prefer CU-032/CU-148-style datum relocation. 5) waitTime >= 0 assumed (cool-down); a negative waitTime would flip limitation 4's direction.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner), StartsAfter(lock_time); 3-arm constr dispatch. Verdict battery pairs-3.json CU-039 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=7 accepts=1/1 rejects=4/6 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-039-cardano-foundation-template-vault-aiken_battery.py.
- Disclosure: FINALIZE faithful via int_add/3 rewrite; WITHDRAW/CANCEL drop conservation (disclosed); owner is LD-D4 placeholder, waitTime from sidecar.

## r31 (lane 94, review r30 B5)
- Class: PARTIAL, rows=28 accepts=6/6 rejects=17/22 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-039-cardano-foundation-template-vault-aiken_battery.py.
- Disclosure: WITHDRAW/CANCEL conservation + continuing-output drops (6 rows,
  disclosed); the r30 arity over-accepts (Some(I 5), Constr 0 [I 1],
  Constr 1 [I 5] + 2 CANCEL analogues) are closed with B1 arity gates
  (`not(redeemer_field_value(Redeemer, 0, _))` on all three legs) and the
  `nothing` | `just(vault_datum(_))` head split matching Option<WithdrawDatum>.

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=28 accepts=2/6 rejects=22/22 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-039-cardano-foundation-template-vault-aiken_battery.py.
- Rewrite: the WITHDRAW (Constr 0) and CANCEL (Constr 2) clauses are dropped
  (CU-214 precedent) - their conservation/continuing-output conjuncts are
  inexpressible (CLG-15) and the r31 clauses accepted five spends the source
  rejects (conservation breaks, drain-to-owner, future/datum-hash continuing
  outputs). FINALIZE (Constr 1) is kept exact with its B1 arity gate; the four
  honest WITHDRAW/CANCEL accepts are disclosed under-accepts. Dead tag/selector
  decls for the dropped legs are removed. The r32 sentinel import
  (cu039_conservation_v1, no such module) is removed; the honest sibling
  cu039_vault_datum_v1 import stays; no fake E3102 import is reintroduced.
