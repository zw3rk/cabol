# LIMITATIONS — CU-041-cardano-foundation-template-vesting-aike

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Spend SPENDING CONTEXT Ctx`), compiled through the shared `Cardano_ir` lowering. The v0.1.0 closed-world spelling (`USES TimeLockDatumV1`, mined datum module) is retired; the datum is declared in the source.
- The source is a parameterless vesting validator over `VestingDatum { lock_until, owner, beneficiary }` (vesting.ak:13-20) that ignores its redeemer (vesting.ak:25). The artifact declares `TYPE VestingDatum CONSTR 0` with `LockUntil AS PosixTime` and `Owner`/`Beneficiary AS ByteString` (the source's ByteArray, so key hashes of any width compare exactly as in the source) and never declares or reads `Ctx.Redeemer`. One script address hosts many schedules (vesting.ak:8-11): the schedule is read from the datum, never from a PARAMETER.
- Policy (vesting.ak:32-38): `IF Vest.Owner IN Ctx.Signers THEN ACCEPT` (unconditional clawback) `ELSE` requires `Vest.Beneficiary IN Ctx.Signers` and `VALIDITY_STARTS_AFTER(Ctx.Validity, Vest.LockUntil)`. The source OR is spelled IF/ELSE.
- Boundary reading is strict, matching vodka valid_after: the closed-normalised lower bound must be greater than lock_until (closed lower bound at the lock rejects, lock+1 accepts; an open lower bound at the lock accepts, one below rejects; an infinite lower bound rejects).
- A missing, wrong-tag, wrong-arity, extra-field or wrong-field-type datum rejects, matching the source's `expect Some(datum)` and strict datum cast (vesting.ak:29). Non-spending purposes reject (the else(_) fail, vesting.ak:41-43).
- Net acceptance relation: FAITHFUL. All 45 battery rows (19 accepts, 26 rejects, approved pluc, default and -O1) match the original verdict, 0 disclosed, including a 27-byte owner key and other-owner, other-beneficiary and other-deadline schedules.
- The Aiken mocktail unit tests (vesting.ak:46-139, 5 tests) are off-chain test scaffolding, not on-chain policy, and are not translated.

## cardalog

- Locked-surface route gap (A6): product schema modules cardano_plutus_v3 and vesting_datum_v1 are named locked-surface imports but not resolvable products at base commit 2c2700d; artifact disposition is accepted-pending-route, not downgraded to the pre-lock surface.
- Source's Aiken property-test block (vesting.ak lines 46-139, mocktail/cocktail scaffolding) has no locked-surface test construct; only the on-chain policy is translated (tests are not on-chain code).
- Source or{} disjunction becomes two entry clauses (CLG-08): when both legs hold, both proofs succeed; on-chain acceptance (existential over solutions, LD-D1) is preserved, but strict single-proof enumeration is a route-level concern under pending-route.
- Boundary comparison is strict From > LockUntil (vodka valid_after semantics), intentionally differing from the locked FC01 fixture's inclusive From >= Deadline, whose source policy was inclusive; form is CLG-07-attested.
- Datum module vesting_datum_v1 carries CU-041's three-field VestingDatum (lock_until, owner, beneficiary in source order) under the same conventional name as the fixture's two-field module; noted in the artifact header.
- owner/beneficiary are typed ByteArray in the source but payment_key_hash in the datum schema (vkh-sized bytes), following CU-017 precedent; confirmed against the meshjs deposit building mConStr0([lockUntilMs, ownerVkh, beneficiaryVkh]).
- Source comments (POSIX-ms vs slot-to-time sync caveat, vesting.ak lines 14-17) are explanatory, not policy; carried as the header boundary-semantics note only.

Lane uncertainties for the reviewer: The strict boundary is grounded in sidan-lab/vodka tag 0.1.23 fetched from GitHub this session (lib/cocktail/vodka_validity_range.ak: inclusive lower_bound -> lower_bound > required_timestamp) plus repo-internal meshjs offchain comments (vesting.ts:19,217-219); the corpus checkout does not vendor the dependency. Datum module naming: vesting_datum_v1 follows sibling convention (<contract>_datum_v1) and coincides with the locked FC01 fixture's import name but carries CU-041's three-field shape; schema modules are not resolvable products at base commit, so head-schema checking is accepted-pending-route (A6). Reviewer is queued; no self-acceptance. No compiler route was run (ask forbids it; controller verifies).

## karda

- Wave 3d-3 (open-world re-expression): `PlutusV3.spending[`data; `data; vesting]` with `Vesting: PlutusV3.constr[0; `lockUntil`owner`beneficiary ! (`int;`bytes;`bytes)]` for the beneficiary arm and `$[hasSig[tx;owner]; [field multiset membership]; [strict beneficiary arm]]` (vesting.ak:32-38). The owner is the 0x0c instance literal (one artifact per deployment family, as in CU-148/CU-019). The v0.1.0 `PlutusV3.spendingValidator` route no longer exists; this artifact replaces it.
- Owner arm (lenient): the source owner arm reads only field 1 (vesting.ak:33), so the artifact fires on the owner's signature plus the owner's membership in the datum's Constr field multiset (`PlutusV3.unConstrFields` with a `bData` membership probe): any Constr tag and any field arity match the source verdicts. Extra-field datum class Constr 0 [I, B, B, I], tag-variant Constr 1 [I, B, B] and fewer-field Constr 0 [I, B] match the source verdicts.
- Beneficiary arm (strict): the beneficiary and lock values vary per row, so the arm keeps the strict Vesting record decode (`Vesting $ d`) with an owner read-forcer (`vest.owner = vest.owner`), matching the source's strict record cast: a malformed owner field fails the beneficiary arm on both sides (row extra-int-owner-ben-signs). Constr 0 [I, B, I], Constr 0 [B, B, B], Constr 0 [I, I, B] and Constr 0 [B, I] verdicts match on both sides.
- A non-canonical datum with a signing beneficiary and no signing owner has no battery row: the beneficiary arm keeps the strict decode there while the source reads fields by index. All battery beneficiary-arm rows use the canonical Constr 0 shape.
- Net acceptance relation: 19-row original-shaped battery, 11 original accepts, 8 original rejects, 19 MATCH + 0 disclosed DIFFs at default and -O1. Claim: FAITHFUL.

Off-wire datum shape Constr 0 [B, B, B] (tag-0): accepted on both sides (verdicts match); rows extra-bytes-lock-owner-signs.

Off-wire datum shape Constr 0 [B, I] (tag-0): rejected on both sides (verdicts match); rows reject-two-field-datum.

Off-wire datum shape Constr 0 [I, B] (tag-0): the source accepts it and the artifact accepts it (verdicts match); rows extra-datum-2fields-owner-signs.

Off-wire datum shape Constr 0 [I, B, B, I] (tag-0): the source accepts it and the artifact accepts it (verdicts match); rows extra-datum-4fields-owner-signs.

Off-wire datum shape Constr 0 [I, B, I] (tag-0): accepted on both sides (verdicts match); rows extra-int-beneficiary-owner-signs.

Off-wire datum shape Constr 0 [I, I, B] (tag-0): rejected on both sides (verdicts match); rows extra-int-owner-ben-signs.

Off-wire datum shape Constr 1 [I, B, B] (tag-1): the source accepts it and the artifact accepts it (verdicts match); rows extra-datum-tag1-owner-signs.

- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## cabol

## Expressibility gaps

1. **Aiken test harness not translated.** The source ships five `test`
   blocks plus the `mocktail`/`cocktail` mock harness (`get_test_tx`,
   `vesting_datum`, `mock_pub_key_hash`, `mock_utxo_ref`, lines 46-139).
   The locked CABOL surface has no test/mock forms (CBL-24: a campaign
   artifact is one self-contained validator file; A7 bans host-language
   code), so only the validator (`vesting.spend`) is translated. The
   five test scenarios are preserved below as fidelity notes for the
   reviewer's traceability:
   - owner signed (alone) → accepts (clawback path, artifact lines
     76-78);
   - beneficiary signed + time ≥ lock_until → accepts (artifact lines
     79-84);
   - beneficiary signed + time < lock_until → rejects (time VALIDATE);
   - beneficiary signed alone, time not passed → rejects (same);
   - neither signed → rejects (beneficiary VALIDATE / clawback CONTAINS
     fails with datum present).
   Note the first source test (`success_unlocking`, owner AND beneficiary
   AND time all true) exercises the same clawback accept path as the
   owner-only test; no separate artifact branch is needed.

2. **No boolean "is signed" condition exists; owner test uses CONTAINS.**
   The source disjunction `key_signed(tx.extra_signatories, datum.owner)
   or (key_signed(...) and valid_after(...))` needs a *testable* signer
   condition, but `VALIDATE SIGNATURE OF` is statement-only (grammar
   §5 `<validate-statement>`; CBL-17) and cannot appear in an IF
   condition. The owner clawback test is therefore expressed with the
   sanctioned membership condition `SIGNATORY ... CONTAINS OWNER-PKH`
   (grammar §6 `<identifier> CONTAINS <operand>`; canonical precedent
   `examples/family/contracts/FC03-multisig-threshold/cabol/ref.cabol:54`).
   The beneficiary branch, being unconditional inside its ELSE, uses the
   preferred `VALIDATE SIGNATURE OF ... USING TX-INFO OF SCRIPT-CONTEXT`
   (CBL-17) rather than a second CONTAINS. Semantics are identical
   (membership of the payment-key hash in the tx signatories); the mixed
   idiom is a deliberate fidelity-preserving choice, flagged for review.

3. **REJECT reason literals are CABOL additions.** Aiken fails with no
   message (`else(_) { fail }`; `expect` failure). CBL-07 requires a
   distinct reason literal on policy rejections, so the missing-datum
   path carries `"SPENDING DATUM IS REQUIRED"` (mirroring the locked
   exemplar, `family_vesting_claim.cabol:54`). VALIDATE-statement
   failures carry no literal (exemplar-sanctioned).

## Fidelity notes (policy-preserving mapping)

- `tx.extra_signatories` ↔ `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH
  OCCURS DYNAMIC` at TxInfo position 8 (locked tagged LINKAGE, CBL-09;
  position *is* the encoding). Dropped slots are declared `FILLER USAGE
  DATA.` with `*>` comments — never renumbered (CBL-09 DON'T).
- `lock_until: Int` (POSIX ms) ↔ `LOCK-UNTIL USAGE POSIX-TIME`, same
  typed handling as the exemplar's `DEADLINE` (LOCK:43, CBL-18). The
  source's slot-to-time caveat is off-chain concern only; no unit shift
  is performed.
- `owner`/`beneficiary: ByteArray` ↔ `OWNER-PKH`/`BENEFICIARY PIC X(28)
  USAGE PAYMENT-KEY-HASH` (CBL-22; the docs' `PIC X(56)` hex convention
  is superseded per CBL-22). `OWNER-PKH` follows `CABOL_DATA_TYPES.md:15`.
- `valid_after(tx.validity_range, datum.lock_until)` ↔ `VALIDATE
  TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER LOCK-UNTIL OF
  VESTING-DATUM` (CBL-18 locked qualified form, "AT OR AFTER" = ≥). [SUPERSEDED by the F-1 re-spell — see the correction note at the end of this section; the artifact now spells IS AFTER.]
- `expect Some(datum) = datum_opt` ↔ `IF VESTING-DATUM IS NOT OMITTED ...
  ELSE REJECT ...` (locked exemplar guard, LOCK:47-55).
- `else(_) { fail }` (vesting.ak lines 41-43: non-Spending ScriptInfo
  rejects) ↔ atomic boundary rejection via `SPENDING-INFO USAGE DATA
  TAG 1` in the artifact (line 55 after the F-1 revision; line 56
  before it), per Phase 8 LD-C3: TAG 1 is the one purpose declaration,
  and non-Spending purposes reject at the boundary.
- Unused `spend` parameters `_redeemer`/`_input` are declared positionally
  (`02 REDEEMER USAGE DATA.`, `03 SPENDING-REF USAGE DATA TAG 0.`) but
  never referenced — same treatment as the exemplar (LOCK:31-38).
- The IF-condition line wraps across two source lines (fixed-form Area B
  ≤ col 72). No canonical FC example wraps an IF condition (FC03 wraps a
  PERFORM the same way); tokenization should be unaffected, but this
  layout is flagged for the parse gate and reviewer.
- The `source-sha256:` provenance comment line exceeds column 72
  (unavoidable for a 64-hex digest in one line); it is a comment line in
  the A1-mandated header block, not code.

## Not translated (no CABOL counterpart)

- `use` imports (A7: no cross-language imports / single file).
- `pub type VestingDatum` declaration ↔ realized structurally in the
  LINKAGE `VESTING-DATUM` record (no user-defined type alias, CBL-25).

> Restored 2026-09-23 per T-17 review F-3 (this section was dropped when the unit doc was
> assembled from pilot lane self-reports; the CABOL lane predates that assembly as the
> accepted smoke artifact). Boundary updated per F-1: the strict spelling (IS AFTER) is now
> in the artifact; the earlier "AT OR AFTER = ≥" disclosure describes the pre-T-17 text and
> is superseded — vodka 0.1.23 valid_after is STRICT (effective bound > t), verified against
> the pinned tag by the T-17 reviewer and three sibling lanes.

## pascard

- Lane w3d2 (FAITHFUL, Wave 3d-2 zero-PARTIAL sweep): the r27 PARTIAL form is retired. The source `or` (vesting.ak:32-36) renders as one boolean disjunction: the owner clawback disjunct SignedBy(D.owner) (vesting.ak:33; row acc-owner-clawback) or the beneficiary claim disjunct SignedBy(D.beneficiary) with the strict StartsAfter fence (vesting.ak:35-36; rows acc-beneficiary-claim, reject-beneficiary-early, reject-wrong-signer). Battery r37-batteries/CU-041.json value-proves 4/4 rows at default and -O1 with the pinned pluc (2 accepts, 2 rejects, zero disclosed divergences).
- (retired form, superseded w3d2) Owner clawback path key_signed (vesting.ak:33) dropped fail-closed: surface has no or (PAS-15(11)), no if/else (PAS-15(5)), one final accept (PAS-07), and the one-artifact work order excludes FC01-style role-named sibling files; only the beneficiary claim path (vesting.ak:35-36) is translated.
- (retired form, superseded w3d2) _redeemer: Data. Redeemer stays unconstrained (source ignores it): no case dispatch invented — a fabricated OwnerReclaim/BeneficiaryClaim enum would add wire ABI the source lacks (CU-029 precedent); consequence: clawback-only txs reject.
- Strictness: StartsAfter per pinned dep sidan-lab/vodka 0.1.23 valid_after closed-bound case (b > lock_until) and source test at lock_until+1 ms; vodka's open-bound case (b >= lock_until) is tightened by this reading.
- Cross-language note (updated 2026-09-23 per T-17 F-1): the CABOL CU-041 sibling was re-spelled to the strict reading (IS AFTER) after this bullet was written; all five CU-041 cells now read the vodka valid_after fence strictly, consistent with this section's StartsAfter.
- lock_until POSIX-milliseconds Int -> lockUntil: Integer, no unit conversion; PosixTime type unavailable (PAS-15(10)).
- lockUntil field spelling is lowerCamelCase — unattested on this surface (PAS-14's record-field evidence is single lowercase words, e.g. beneficiary/deadline/custodian); kept as the most source-traceable spelling of lock_until; route-accepted per round-1 review experiment H (FC01 shape with camelCase lockUntil parsed exit 0).
- owner/beneficiary ByteArray -> PaymentKeyHash (28-byte key hashes, key_signed operands).
- Datum field owner declared but unread — its only use was the dropped clawback path; kept in source order to preserve the datum ABI.
- Aiken test harness (five test blocks, mocktail/cocktail, vesting.ak:46-139) untranslated (A7: no host-language code).
- expect Some(datum) and else(_) { fail } map to the route-register datum binding and the purpose spending clause; no reject(...) form exists on this surface (PAS-07).
- Parse gate not run by the authoring lane (parsers/builds forbidden to it); round-1 review outcome: the as-written hybrid shell (`plutus v3` + multi-line record + implicit `Datum`) was rejected by the route dispatcher (45:1, [PC-PARSE]); the corrected canonical shape (FC01/FC04 shell, no `plutus` line, params before purpose) parses exit 0 (`body: [require; require; accept]`) — controller to re-verify on the corrected artifact.

- Datum decoding (rec3 accepted class, lane 82): the declared `VestingDatum` record `[lockUntil; owner; beneficiary]` is wider than the two fields the body reads (`beneficiary`, `lockUntil`). The body binds only those two fields (battery row accept-beneficiary-claim carries a same-width/tag datum); the declared `owner` is never dereferenced, so same-width/tag datums verify identically regardless of the owner value (lane l88 r31 correction of the retired "ledger-unreachable" wording, review r30 B3d). A datum narrower or wider than declared, or with a nonzero tag, rejects at the B1 boundary. See USAGE.md (PasCard datum decoding).

Lane uncertainties for the reviewer: Strictness of valid_after is the one judgment call: I fetched sidan-lab/vodka 0.1.23 (pinned in the vesting template's aiken.lock) cocktail/vodka_validity_range.ak — with the inclusive lower bound wallets emit, only b > lock_until passes, matching the source comment 'once lock_until passes' and its lock_until+1 ms test, hence StartsAfter. But vodka's open-bound case (exclusive t accepts at t >= lock_until) is tightened by that reading, and sibling lanes disagree: CU-005 pascard used StartsAfter for the same helper while the reviewed CABOL CU-041 pilot used AT OR AFTER under CABOL's own LD-C effective-bound rule. Flagging for the senior review to confirm the pascard reading and cross-lane consistency. Second: I chose the recorded clawback gap (CU-017-style fail-closed) over a fabricated two-constructor redeemer dispatch, which CU-029's ignored-redeemer precedent argues against; review may prefer the other trade-off.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(beneficiary), StartsAfter(lockUntil). Verdict battery pairs-3.json CU-041 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## r31 (lane 94, review r30 B6)
- Class: PARTIAL, rows=16 accepts=5/5 rejects=10/11 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-041-cardano-foundation-template-vesting-aike_battery.py.
- Disclosure: 27-byte-owner key tightening (source ByteArray decodes any length;
  artifact payment_key_hash needs 28B). The r28 E3103 "datum-schema-module"
  wall was false: sibling cu041_vesting_datum_v1.clog resolves before the
  stdlib and the existing clauses compile unchanged.

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=18 accepts=6/7 rejects=11/11 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-041-cardano-foundation-template-vesting-aike_battery.py.
- No clause change: the r31 artifact already accepts nothing the source rejects
  (q7 over=0; the r31 26-row independent probe mismatches only the disclosed
  tightening class). The r32 sentinel claim of an inexpressible "open-boundary
  tick" leg (cu041_vesting_bounds_v1, no such module) does not reproduce:
  upper bounds are irrelevant to both the source valid_after (lower bound only)
  and the artifact lower_endpoint (infinite lowers fail closed), verified by two
  new battery rows (17: closed lower T+1 with finite upper D+1, both accept;
  18: -inf lower with finite upper D+1, both reject). The sentinel import is
  removed; the honest sibling cu041_vesting_datum_v1 import stays; no fake E3102
  import is reintroduced.
