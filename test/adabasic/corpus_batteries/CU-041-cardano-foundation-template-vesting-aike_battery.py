# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-041-cardano-foundation-template-vesting-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vesting/onchain/aiken/validators/vesting.ak
#   fetched blob sha: d2c8e30a07e5b288b14c44e246505eddba8154f9 (origin: github; == ledger original.blob_sha)
#   source sha256: 88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# vesting.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: vesting.ak:14-19 KIND VestingDatum { lock_until: Int, owner: ByteArray, beneficiary: ByteArray } (Constr tag 0 arity 3)
#   redeemer: vesting.ak:26-26 KIND Data (ignored)
# WIRE-DATUM: Constr(tags=0;arity=3)|none @ vesting.ak:14-19
# WIRE-REDEEMER: Constr(tags=0|1;arity=0)|int|bytes @ vesting.ak:26-26
#   row 1: vesting.ak:32-39
#   row 2: vesting.ak:32-39
#   row 3: vesting.ak:32-39
#   row 4: vesting.ak:32-39
#   row 5: vesting.ak:32-39
#   row 6: vesting.ak:32-39
#   row 7: vesting.ak:32-39
#   row 8: vesting.ak:32-39
#   row 9: vesting.ak:32-39
#   row 10: vesting.ak:32-39
#   row 11: vesting.ak:32-39
#   row 12: vesting.ak:32-39
#   row 13: vesting.ak:22-27
#   row 14: vesting.ak:22-27
#   row 15: vesting.ak:22-27
#   row 16: vesting.ak:22-27
#   row 17: vesting.ak:24-26
#   row 18: vesting.ak:24-26
#   row 19: vesting.ak:24-26
#   row 20: vesting.ak:32-39
#   row 21: vesting.ak:14-19
#!/usr/bin/env python3
"""Battery CU-041 vesting (r33 B3 CONST-schedule rewrite, ADDENDUM 16).

Oracle: vesting.ak @ cbc86fc spend (:22-40): expect Some(datum);
accept iff owner-signed OR (beneficiary-signed AND valid_after
(range, lock_until)); the redeemer is ignored. valid_after is strict
(ValidityStart > lock_until; see LIMITATIONS.md ## adabasic).

The artifact renders the applied schedule instance: CONST Owner,
Beneficiary, LockUntil with OR(owner, AND(beneficiary, start > lock)).
The datum is not decoded (no 3-field USES module exists); the
datum-blindness row is a decided allowance (disclosed).
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as BLIB
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-041-cardano-foundation-template-vesting-aike"
TAG = "cu041"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
TXID = bytes.fromhex("dd" * 32)
O = bytes([0x0A]) * 28
BEN = bytes([0x0B]) * 28
X = bytes([0x0E]) * 28
LOCK = 1_672_843_961_000
D = C.Constr(0, (C.i(LOCK), C.b(O), C.b(BEN)))
R = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, lo, hi=None, datum=D, redeemer=R, purpose=None, validity=None):
    if validity is None:
        validity = C.interval_half_open(lo, hi if hi is not None else lo + 1_000_000)
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, O, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


AFTER = LOCK + 1
BEFORE = LOCK - 1_000_000


NEGINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), False),
                                      C.bound(C.finite(AFTER), False)))
cases = [
    ("owner after", ctx([O], AFTER), D, R, "accept", "accept"),  # vesting.ak:32-39 clawback unconditional
    ("owner before", ctx([O], BEFORE), D, R, "accept", "accept"),  # vesting.ak:32-39 clawback unconditional
    ("owner at lock", ctx([O], LOCK), D, R, "accept", "accept"),  # vesting.ak:32-39 clawback unconditional
    ("beneficiary after", ctx([BEN], AFTER), D, R, "accept", "accept"),  # vesting.ak:32-39 valid_after strict >
    ("beneficiary before", ctx([BEN], BEFORE), D, R, "reject", "reject"),  # vesting.ak:32-39 valid_after fails
    ("beneficiary at lock", ctx([BEN], LOCK), D, R, "reject", "reject"),  # vesting.ak:32-39 strict > fails at equality
    ("both after", ctx([O, BEN], AFTER), D, R, "accept", "accept"),  # vesting.ak:32-39 owner leg
    ("both before", ctx([O, BEN], BEFORE), D, R, "accept", "accept"),  # vesting.ak:32-39 owner leg
    ("other after", ctx([X], AFTER), D, R, "reject", "reject"),  # vesting.ak:32-39 no leg
    ("other before", ctx([X], BEFORE), D, R, "reject", "reject"),  # vesting.ak:32-39 no leg
    ("none after", ctx([], AFTER), D, R, "reject", "reject"),  # vesting.ak:32-39 no leg
    ("none before", ctx([], BEFORE), D, R, "reject", "reject"),  # vesting.ak:32-39 no leg
    ("owner after minting", ctx([O], AFTER, purpose=MINT), D, R, "reject", "reject"),  # vesting.ak:22-27 spend only
    ("owner after rewarding", ctx([O], AFTER, purpose=C.rewarding_script_info()), D, R, "reject", "reject"),  # vesting.ak:22-27 spend only
    ("owner after certifying", ctx([O], AFTER, purpose=C.certifying_script_info()), D, R, "reject", "reject"),  # vesting.ak:22-27 spend only
    ("owner after proposing", ctx([O], AFTER, purpose=C.proposing_script_info()), D, R, "reject", "reject"),  # vesting.ak:22-27 spend only
    ("owner after red=int", ctx([O], AFTER, redeemer=C.i(7)), D, C.i(7), "accept", "accept"),  # vesting.ak:24-26 redeemer ignored
    ("owner after red=bytes", ctx([O], AFTER, redeemer=C.b(bytes([1]))), D, C.b(bytes([1])), "accept", "accept"),  # vesting.ak:24-26 redeemer ignored
    ("owner after red=C1", ctx([O], AFTER, redeemer=C.Constr(1, ())), D, C.Constr(1, ()), "accept", "accept"),  # vesting.ak:24-26 redeemer ignored
    ("beneficiary unbounded", ctx([BEN], AFTER, validity=NEGINF), D, R, "reject", "reject"),  # vesting.ak:32-39 valid_after _ -> False; ValidityStart rejects infinite
    ("owner datum-less", ctx([O], AFTER, datum=None), None, R, "reject", "accept"),  # vesting.ak:29-29 expect Some fails; CONST form ignores datum (decided allowance)
]

if __name__ == "__main__":
    arts = BLIB.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(BLIB.run_cases(TAG, UNIT, cases, arts, prefix=None))
