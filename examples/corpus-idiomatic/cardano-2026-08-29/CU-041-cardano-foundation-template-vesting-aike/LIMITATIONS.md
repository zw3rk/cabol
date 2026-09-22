# LIMITATIONS — CU-041-cardano-foundation-template-vesting-aike (CABOL)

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
  VESTING-DATUM` (CBL-18 locked qualified form, "AT OR AFTER" = ≥).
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
