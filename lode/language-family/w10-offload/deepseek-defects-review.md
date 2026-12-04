Here is the review of the Wave 10 family portfolio defect list:

### (1) Missing Defect Rows
- **FC02 datum `residual_sc_surface` field existence vs. message residual**: D001 describes the *message* residual missing, but does not explicitly flag whether the `residual_sc_surface` field itself is absent from the datum schema (causing deserialization failures) or merely left unset. Split into two rows or clarify.
- **FC05 (if exists) – residual field missing**: The list jumps from FC04 (D003) to FC06 (D004). If FC05 is a separate script (e.g., a withdraw or burn script), no residual row exists for it.
- **FC01 or script-level datum `residual_metadata` hash missing**: D004 covers FC06 hash residual, but no row covers a generic datum-level metadata hash (e.g., `residual_metadata_hash`) if that field exists in other family scripts.
- **Multisig threshold residual – datum field vs. on-chain contract mismatch**: D002 states count is missing, but does not disclose whether the field exists but is zero‑filled, or entirely absent from the datum type. Add a sub-note to D002.
- **Vesting deadline teaching constants – datum residual null vs. wrong epoch**: D008 covers "not datum residual" but does not distinguish between `Nothing` vs. a hardcoded wrong constant. Add severity-based sub-row.
- **Missing sanity check: FC04 mint residual portfolio port is type-mismatched** (e.g., `Integer` vs `ByteString`) – not a closed bug, but an uncovered possibility (low priority).

### (2) Severity Adjustments
- **W10-D004 (FC06 hash residual missing)**: Should be **CRITICAL**, not HIGH — a missing hash breaks off-chain verification loops and causes total redemption failure, not just partial value loss.
- **W10-D002 (multisig threshold residual count)**: Upgrade to **CRITICAL** — without the threshold count, the validator cannot verify quorum, making the entire multisig logic unenforceable (security-hole level).
- **W10-D003 (FC04 mint residual portfolio port)**: Downgrade to **MEDIUM** — the mint itself may still succeed with a zero port; the residual is only lost on redemption, not a hard failure.
- **W10-D008 (vesting deadline constants)**: Keep as **LOW** — if constants are only teaching helpers, they are not on-chain security relevant; current MED is too high for honesty-only issue.
- **W10-D005/6/7 (teaching residual honesty)**: Keep as LOW, but add a note that ANY teaching residual that leaks into on-chain datum should be treated as a **process defect**, not a code defect — adjust wording but severity OK.

### (3) One-Line Next-Fix Priority Order
Fix order: **D002 (CRITICAL – quorum broken) → D004 (CRITICAL – redemption fails) → D001 (HIGH – surface data gap) → D003 (MEDIUM – residual loss) → D008 (LOW – constant cleanup) → D005/6/7 (LOW – honesty pass).**