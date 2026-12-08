# LIMITATIONS — CU-039-cardano-foundation-template-vault-aiken

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3d-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Vault SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering. Result: FAITHFUL, 59 battery rows (24 accept/accept, 35 reject/reject, 0 disclosed; approved pluc, default and -O1 agreeing; Wave 3d-3).
- WITHDRAW (vault.ak:45-69) and CANCEL (vault.ak:85-97) are stated in full: the own input is located by reference (`find_input`, :46/:86), the lovelace of every output at the spent input's full address must equal the spent lovelace (:47-51, :66, :88-94), the owner signs (:67, :95), and for WITHDRAW every continuing output at that address with a datum must carry an inline `WithdrawDatum` whose `lock_time` is strictly before the validity lower bound (`valid_after`, :55-62). FINALIZE (vault.ak:74-80) requires a present datum, the owner signature, and a validity lower bound strictly after `waitTime + lock_time`. The catch-all `else(_) fail` (:101-103) is the SPENDING purpose of the validator.
- The source validator parameters owner and waitTime (vault.ak:30) are the typed `PARAMETER Owner` / `PARAMETER WaitTime` deployment values from the `--params` sidecar, not datum fields.
- The spent datum (`Option<WithdrawDatum>`, :32) is read in the FINALIZE leg only (:75), exactly as the source does. The artifact therefore does not declare `Ctx.Datum` (whose spending preamble unwraps the datum for every leg); FINALIZE reads the ScriptInfo datum from the resolved spent input, where the ledger takes it from: an inline datum, or the witness-set datum named by a datum hash (`TX_DATUM_BY_HASH`); a datum-less UTxO or an unsupplied hash is no datum and FINALIZE rejects (`expect Some`, :75). WITHDRAW and CANCEL accept datum-less and unsupplied-hash spends, as the source does.
- The source reads `lock_time` by position (:75-78), so the FINALIZE datum is normalised to `Constr 0` over its own fields (`CONSTR_DATA(0, UN_CONSTR_FIELDS(..))`) and decoded as the `OPEN` `WithdrawDatum`: a tag-1 datum or one with trailing fields is read like the source. The redeemer is read as raw `Data` and dispatched on `UN_CONSTR_TAG` (`when redeemer is` switches on the constructor index alone, :39): a WITHDRAW/FINALIZE/CANCEL redeemer carrying a field is accepted as in the source; an unknown index or a non-constructor redeemer rejects.
- Original verdicts on all rows are source-derived from the cited vault.ak lines (the Aiken original was not executed on this wire). Not asserted: whether Aiken's validator boundary casts a present but malformed `Option<WithdrawDatum>` before the body (the existing rows assume lazy field access, `W spent datum Some(Int 5)` accepts); vodka's `valid_after` is the strict reading pinned by the template's aiken.toml (the library source is not in the fetched file). The inline-datum decode in WITHDRAW (:61) is checked on a non-constructor datum and a non-integer lock_time only; extra-field continuing datums are not fed. Error strings are not carried.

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
- Lane w3d2 (PARTIAL, Wave 3d-2, open-world re-expression on the original wire shape): the zero-placeholder owner gate is retired. The validator parameters `owner` (VerificationKeyHash) and `waitTime` (Int) are the two typed script parameters (vault.ak:30) delivered in the `--params` sidecar (r37-batteries/CU-039.params.json); the redeemer is the nullary Action variant WITHDRAW/FINALIZE/CANCEL = Constr 0/1/2 (:20-24). WITHDRAW (:45-69): the spent UTxO is the first input named by the spent out-ref (find_input, :46); the lovelace of every output at the spent input's whole address equals the spent lovelace (:47-51, :66); every continuing output with a datum other than NoDatum carries an inline WithdrawDatum (a datum hash or malformed datum rejects, :60-61) whose lock_time is strictly before the validity lower bound (vodka valid_after, :62, on the raw validity Interval, `Ctx.TxInfo.Validity as TInterval`); the owner signs (:67). FINALIZE (:74-80): a present datum (a datum-less vault rejects, :75), the owner signs, and the lower validity bound is strictly after waitTime + lock_time. CANCEL (:85-97): the same conservation rule and the owner signature, no continuing-output datum check. Other purposes reject. Battery r37-batteries/CU-039.json: 42 rows (18 original accepts, 24 original rejects), 41 MATCH + 1 disclosed fail-closed DIFF, default and -O1 agree under the pinned pluc.
- Lane w3d3 (FAITHFUL, datum-hash closure): FINALIZE reads the spent datum as the ScriptInfo datum does: the inline datum of the resolved spent input, or the witness-set datum named by the datum hash through Tx.DatumByHash, and rejects when there is none (a datum-less UTxO or an unsupplied hash; vault.ak:75, rows rej-finalize-no-datum, rej-finalize-hash-datum-unsupplied, rej-finalize-hash-datum-other-hash). A supplied hash datum is exact (rows acc-finalize-hash-datum-utxo, rej-finalize-hash-datum-in-cooldown, rej-finalize-hash-datum-malformed); WITHDRAW and CANCEL are exact on datum-hash UTxOs (rows acc-withdraw-hash-datum-utxo, acc-cancel-hash-datum-utxo). The former disclosed row disclosed-finalize-hash-datum-utxo is closed and retired.
- Disclosed (all battery-neutral): (1) vodka's valid_after is the strict reading pinned by the template's aiken.toml (vodka 0.1.23): the lower bound must be finite and the lock time strictly below it; the library source is not in the fetched file. (2) The spent datum is not read in WITHDRAW and CANCEL, as in the source text; whether the Aiken validator boundary casts a present but malformed Option<WithdrawDatum> before the body is a compiler behaviour not in the fetched file, so no row asserts it. (3) The redeemer and the FINALIZE datum decode strictly (FAM-2); no row asserts extra-field or wrong-tag corners. (4) Error strings are not carried (a failed `require` rejects without a message). (5) `owner` is typed PaymentKeyHash (28 bytes), the surface's one key-hash type.
- (retired form, superseded w3d2) Lane l88 r2/r27 form: owner as a typed 56-zero placeholder constant, waitTime dropped, WITHDRAW/CANCEL gated only by the owner signature and FINALIZE by StartsAfter(lock_time); the replacement with source-order parameters was refused on the first (unknown script parameter type 'VerificationKeyHash') and the unit refused to compile (RECORDED GAP, refusal r27-batteries/CU-039.json, vacuity proof r27-batteries/CU-039.prefail.json). Replaced by the w3d2 form above; Git history holds the text.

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
