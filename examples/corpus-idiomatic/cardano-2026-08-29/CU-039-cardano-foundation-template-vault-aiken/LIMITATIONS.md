# LIMITATIONS — CU-039-cardano-foundation-template-vault-aiken

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3c-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Vault SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the recorded gap is retired. Result: PARTIAL, 49 battery rows (13 accept/accept, 31 reject/reject, 5 disclosed; approved pluc, default and -O1).
- WITHDRAW (vault.ak:45-69) and CANCEL (vault.ak:85-97) are stated in full: the own input is located by reference (`find_input`, :46/:86), the lovelace of every output at the spent input's full address must equal the spent lovelace (:47-51, :66, :88-94), the owner signs (:67, :95), and for WITHDRAW every continuing output at that address with a datum must carry an inline `WithdrawDatum` whose `lock_time` is strictly before the validity lower bound (`valid_after`, :55-62). FINALIZE (vault.ak:74-80) requires a present datum, the owner signature, and a validity lower bound strictly after `waitTime + lock_time`. The catch-all `else(_) fail` (:101-103) is the SPENDING purpose of the validator.
- The source validator parameters owner and waitTime (vault.ak:30) are the typed `PARAMETER Owner` / `PARAMETER WaitTime` deployment values from the `--params` sidecar, not datum fields.
- DISCLOSED (2 rows, datum-less spends): the source reads the datum only in FINALIZE (:75), so it accepts a datum-less WITHDRAW or CANCEL spend that conserves value and carries the owner signature. The AdaBasic spending preamble unwraps the datum for the whole validator once any arm declares `Ctx.Datum`, so the artifact rejects a datum-less spend on every leg (family ruling: datum readers reject datum-less spends). Rows cited to :45-69 and :85-97.
- DISCLOSED (3 rows, strict shapes): the artifact decodes the FINALIZE datum and the redeemer strictly (family ruling: datum/redeemer shape strict family-wide). The source's FINALIZE arm reads the Option<WithdrawDatum> argument by field access (:75-78) and its `when redeemer is` (:39) switches on the constructor index; a datum with an extra field or constructor tag 1, or a WITHDRAW redeemer carrying a field, is accepted by the source oracle and rejected by the artifact (fail-closed). These source verdicts are derived from the cited lines; the Aiken original was not executed on those shapes.
- Original verdicts on all rows are source-derived from the cited vault.ak lines (the Aiken original was not executed on this wire). The inline-datum decode in WITHDRAW (:61) is checked on a non-constructor datum and a non-integer lock_time only; extra-field continuing datums are not fed.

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

- Wave 3a (open-world re-expression): `PlutusV3.spending[Vault; Action; vault]` with `Vault: PlutusV3.constr[0; `owner`waitTime`lockTime ! (`pkh;`int;`int)]`, `Action: PlutusV3.variant[`Withdraw`Finalize`Cancel ! (constr 0; 1; 2)]` and FINALIZE = `((tx.sigs ? d.owner) < #tx.sigs) & tx.valid.from > d.waitTime + d.lockTime`; WITHDRAW and CANCEL are `0b`. The v0.1.0 `PlutusV3.anyValidator` / `on[...]` route no longer exists; this artifact replaces it.
- Relocation (disclosed trust-model change): the source's validator parameters owner and waitTime travel in the datum ahead of lock_time (Constr 0 [B, I, I]) instead of the script hash, so a depositor configures them.
- WITHDRAW/CANCEL (vault.ak:45-67, 85-97): lovelace conservation over the outputs at the spent input's address and the continuing inline-datum decode are not stated, so both fail closed (disclosed DIFFs on the conserving owner rows).
- Strict decode (FAM-2): the source's FINALIZE arm reads only the datum's lock_time field; datums with another tag or a trailing field that the source accepts are rejected by the artifact (fail-closed DIFFs).
- Net acceptance relation: 14-row original-shaped battery, 7 original accepts, 7 original rejects, 9 MATCH + 5 disclosed DIFFs at default and -O1. Claim: PARTIAL.

Off-wire datum shape Constr 0 [B, I, I] (tag-0): accepted on both sides (verdicts match); rows accept-finalize-late-owner, accept-finalize-open-boundary.

Off-wire datum shape Constr 0 [B, I, I] (tag-0): the source accepts it and the artifact rejects it (fail-closed DIFF); rows disclosed-withdraw-conserving-owner, disclosed-cancel-conserving-owner.

Off-wire datum shape Constr 0 [B, I, I] (tag-0): rejected on both sides (verdicts match); rows reject-finalize-exact-boundary, reject-finalize-stranger, reject-junk-redeemer, reject-redeemer-I0.

Off-wire datum shape Constr 0 [B, I, I, I] (tag-0): the source accepts it and the artifact rejects it (fail-closed DIFF); rows extra-datum-extra-field.

Off-wire datum shape Constr 1 [] (tag-1): rejected on both sides (verdicts match); rows reject-finalize-none-datum.

Off-wire datum shape Constr 1 [B, I, I] (tag-1): the source accepts it and the artifact rejects it (fail-closed DIFF); rows extra-datum-tag1.

Off-wire datum shape Constr 2 [B, I, I] (tag-2): the source accepts it and the artifact rejects it (fail-closed DIFF); rows extra-datum-tag2.

- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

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
