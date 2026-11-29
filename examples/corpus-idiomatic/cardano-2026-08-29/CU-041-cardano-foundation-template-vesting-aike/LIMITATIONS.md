# LIMITATIONS — CU-041-cardano-foundation-template-vesting-aike

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Source boolean OR has no locked-surface spelling (ABA-20 gap); translated as ABA-11 IF/ELSE — owner signature accepts outright, otherwise both beneficiary REQUIREs must hold; same accept/reject set.
- Boundary reading is STRICT: `REQUIRE Ctx.ValidityStart > ClaimDatum.LockUntil` (artifact :41), re-spelled from the pre-T-17 `>=` on 2026-09-23 per T-17 F-2. Ground: sidan-lab/vodka 0.1.23 (pinned in vesting/onchain/aiken/aiken.toml:19-21 and aiken.lock:10-12,21-23; not vendored in the corpus snapshot) `cocktail/vodka_validity_range.valid_after` — inclusive lower bound `b -> b > t`, exclusive `b -> b >= t`, non-finite `-> False`; over LD-A3's effective lower bound F (closed t->t, open t->t+1 ms) every finite arm reduces to `F > t`, which is exactly this REQUIRE. The pinned tree's own off-chain drivers say the same in terms (vesting/offchain/meshjs/vesting.ts:217,219 "invalidBefore strictly after lockShortSlot", `lockShortSlot + 1`; vesting/offchain/pycardano/vesting.py:452,474 "validity_start must be strictly after lock_until_slot (valid_after check)"). Deliberate divergence from the locked FC01 fixture's `>=` (family_vesting_claim.abas:11), whose own source policy was inclusive; the strict form is locked-surface attested for this language (CU-005 .abas:43, r1 ACCEPT) and typechecks as an ordering over PosixTime (src/adabasic/basic_check.ml:438-449). The source's five tests do not discriminate the boundary tick (lower bound exercised at lock_until+1 ms, vesting.ak:59 with lock_until at :65), so they pass under either reading — that fact is no longer the basis of the choice.
- Non-spend purposes (source else(_) { fail }) have no locked-surface spelling; covered by the SPENDING-only purpose constraint (ABA-20 non-spending-purposes gap).
- Datum schema not declarable in-file (TYPE declarations are pre-lock only); referenced via USES VestingDatumV1 with fields mirroring the source datum (LockUntil as PosixTime, Owner/Beneficiary as PaymentKeyHash).
- Aiken mocktail unit tests (vesting.ak:46-139, 5 tests) are off-chain test scaffolding, not on-chain policy — not translated.
- IF condition ClaimDatum.Owner IN Ctx.Signers composes two individually sanctioned forms (ABA-15 membership in ABA-11 IF); the composition itself is unattested on the locked surface — left for senior-review confirmation.
- Parse route not run per lane law (ask forbids builds/parsers; controller verifies) — artifact stands accepted-pending-route per style-guide A5/A6.

Lane uncertainties for the reviewer: The vodka dependency (sidan-lab/vodka 0.1.23, cocktail/vodka_validity_range.valid_after) is pinned only in vesting/onchain/aiken/aiken.lock and is not vendored in the corpus snapshot, so the helper's implementation was not locally readable at authoring time; this lane therefore chose the fixture-normative `Ctx.ValidityStart >=` spelling, and T-17 F-2 superseded that choice — the artifact now spells `>` (strict), grounded in the fetched vodka 0.1.23 text and LD-A3's effective-bound normalization, so no inclusivity uncertainty remains and the earlier "not locally verifiable" wording describes the pre-T-17 state only.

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

- Source or{clawback, and{signed, time}} disjunction is inexpressible on the locked surface (KRD-15-class gap: no dyadic or, no Boolean-vector construction); translated as the expressible subset: the fixture-shaped beneficiary claim path (signature-membership require + strictly-after time require + 1b). The owner clawback path (vesting.ak:30-33, "unconditional clawback path") is dropped fail-closed: owner-signed clawback txs reject under this artifact, so the accept set is strictly narrower than the source on the clawback path (CU-041 pascard sibling precedent, pascard entry 1).
- Clawback/unbounded consequence of the drop: on a tx with no finite validity lower bound the source still accepts via the clawback leg (vodka valid_after `_ -> False` arm, no abort); the artifact rejects every clawback-only tx, bounded or not. No sanctioned conditional/lazy spelling exists on the locked surface (KRD-07/15). Beneficiary leg on an unbounded tx: rejects in both source (valid_after `_ -> False`) and artifact (`tx[`validity;`from]` rejects infinite bounds on access) — same outcome, different stage.
- Boundary reading: effective validity start strictly after lock_until (`tx[`validity;`from] > datum`lock_until`), grounded in sidan-lab/vodka 0.1.23 (pinned in vesting/onchain/aiken/aiken.lock, not vendored in the corpus snapshot; valid_after fetched externally at review/revise time): closed lower bound b gives `b > t`, open b gives `b >= t`; over the effective finite bound F (closed t->t, open t->t+1 ms) both reduce to `F > t`. The source's own tests do not discriminate the boundary (invalid_before exercised at lock_until+1 ms, vesting.ak:59,65). Deliberate divergence from the locked FC01 fixture's `>=` (family_vesting_claim.karda:5): the fixture's own source policy was inclusive, so `>=` is direction-faithful for FC01 but not for CC-0041.
- Source's five mocktail tests (vesting.ak:46-139) are Aiken host-side test code; the locked karda surface has no test combinator, so untranslated.
- Datum type is not declared in the artifact (KRD-14 forbids inline declarations): imported VestingDatumV1 must carry the source's three-field constrType (tag 0; lock_until POSIXTime; owner, beneficiary PubKeyHash) outside this single file.
- Syntax check not run by the lane: the ask forbids running parsers/compilers and the controller verifies; base-commit route rejects the locked surface (karda.md verification note), so the artifact is accepted-pending-route per A6.
- reviewer header token left 'queued'; no self-acceptance (round-2 senior review pending).

Lane uncertainties for the reviewer: 1) Module name VestingDatumV1 follows the CU-005/CU-017 <SourceTypeName>V1 convention but collides with the FC01 fixture module of the same name declaring a different two-field datum; the CU-041 module must declare tag 0 with lock_until (POSIXTime), owner and beneficiary (PubKeyHash). 2) Aiken ByteArray datum fields typed as PlutusV3.PubKeyHash — the source uses them only as key_signed signatory hashes.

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

- Owner clawback path (vesting.ak:33) dropped fail-closed: surface has no or (PAS-15(11)), no if/else (PAS-15(5)), one final accept (PAS-07), and the one-artifact work order excludes FC01-style role-named sibling files; only the beneficiary claim path (vesting.ak:35-36) is translated.
- Redeemer stays unconstrained (source ignores _redeemer: Data, vesting.ak:25): no case dispatch invented — a fabricated OwnerReclaim/BeneficiaryClaim enum would add wire ABI the source lacks (CU-029 precedent); consequence: clawback-only txs reject.
- Strictness: StartsAfter per pinned dep sidan-lab/vodka 0.1.23 valid_after closed-bound case (b > lock_until) and source test at lock_until+1 ms; vodka's open-bound case (b >= lock_until) is tightened by this reading.
- Cross-language note (updated 2026-09-23 per T-17 F-1): the CABOL CU-041 sibling was re-spelled to the strict reading (IS AFTER) after this bullet was written; all five CU-041 cells now read the vodka valid_after fence strictly, consistent with this section's StartsAfter.
- lock_until POSIX-milliseconds Int -> lockUntil: Integer, no unit conversion; PosixTime type unavailable (PAS-15(10)).
- lockUntil field spelling is lowerCamelCase — unattested on this surface (PAS-14's record-field evidence is single lowercase words, e.g. beneficiary/deadline/custodian); kept as the most source-traceable spelling of lock_until; route-accepted per round-1 review experiment H (FC01 shape with camelCase lockUntil parsed exit 0).
- owner/beneficiary ByteArray -> PaymentKeyHash (28-byte key hashes, key_signed operands).
- Datum field owner declared but unread — its only use was the dropped clawback path; kept in source order to preserve the datum ABI.
- Aiken test harness (five test blocks, mocktail/cocktail, vesting.ak:46-139) untranslated (A7: no host-language code).
- expect Some(datum) and else(_) { fail } map to the route-register datum binding and the purpose spending clause; no reject(...) form exists on this surface (PAS-07).
- Parse gate not run by the authoring lane (parsers/builds forbidden to it); round-1 review outcome: the as-written hybrid shell (`plutus v3` + multi-line record + implicit `Datum`) was rejected by the route dispatcher (45:1, [PC-PARSE]); the corrected canonical shape (FC01/FC04 shell, no `plutus` line, params before purpose) parses exit 0 (`body: [require; require; accept]`) — controller to re-verify on the corrected artifact.

- Datum decoding (rec3 accepted class, lane 82): the declared `VestingDatum` record `[lockUntil; owner; beneficiary]` is wider than the two fields the body reads (`beneficiary`, `lockUntil`). The validator accepts any ledger datum of exactly that width and tag, ignoring the unread `owner` field entirely (same values read; the unread value is ledger-unreachable). A datum narrower or wider than declared, or with a nonzero tag, rejects at the B1 boundary. See USAGE.md (PasCard datum decoding).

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
