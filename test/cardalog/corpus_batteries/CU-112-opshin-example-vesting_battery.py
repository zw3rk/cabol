# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-112-opshin-example-vesting
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/vesting.py
#   fetched blob sha: 2f3f9bab877b85c0c7f505ced9beefb668dc355c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (validator takes no parameters; beneficiary/deadline ride the datum).
# REWRITE (ADDENDUM 16, disclosed): repo SRC failed compile with
# CLOG-E3102 on `vesting_params_v1` (no such product in src/cardalog/lib).
# Batch copy swaps the import to the shipped `vesting_datum_v1`
# (constructor vesting_datum/0, fields (payment_key_hash, integer)) and the
# head functor vesting_params -> vesting_datum. Field order is unchanged
# (beneficiary, deadline), matching VestingParams declaration order
# (vesting.py:4-7). Battery SRC = batch copy; see ledger row.
# WIRE SHAPE (verified against fetched vesting.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: VestingParams(PlutusData) {beneficiary: bytes, deadline: POSIXTime} (vesting.py:4-7);
#   validator(context) reads datum via resolve_datum_unsafe (vesting.py:35), no redeemer.
# WIRE-DATUM: Constr(tags=0;arity=2) @ vesting.py:4-7 | none @ vesting.py:35
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ vesting.py:31-33
#   row 1: vesting.py:10-11,19-31 (beneficiary signs, range after deadline)
#   row 2: vesting.py:10-11,19-31 (beneficiary signs, later range)
#   row 3: vesting.py:19-31 (range starts before deadline -> reject)
#   row 4: vesting.py:10-11 (stranger signs -> reject)
#   row 5: vesting.py:10-11 (nobody signs -> reject)
#   row 6: vesting.py:35 (non-Spending purpose -> reject)
#   row 7: vesting.py:19-20 (open lower bound at deadline)
#   row 8: vesting.py:19-20 (infinite lower bound)
#   row 9: vesting.py:35 (no datum)
#   row 10: vesting.py:5-8 (non-bytes beneficiary)
#   row 11: vesting.py:19-20 (ledger-unreachable open lower bound (LD-A3): open at deadline-1, disclosed)
#!/usr/bin/env python3
"""Battery CU-112-opshin-example-vesting (PARTIAL: one ledger-unreachable disclosed row).

Oracle: pinned examples/smart_contracts/vesting.py @ 87081774. The
validator asserts Spending purpose, resolves VestingParams from the own
input datum, and requires beneficiary signature plus whole-range-after
deadline. The artifact (open-world port) strict-casts the datum to
vesting_params(pkh, posix_time) and checks the same two conjuncts.

Disclosed row 11 (ledger-unreachable open lower bound (LD-A3)): an OPEN lower bound at
deadline-1 is accepted by the artifact where the source's contains(make_from(deadline),
range) rejects it. validity_starts_at_or_after/2 reads the effective lower bound (t+1
for an open bound), so this is fail-open by 1 ms, and only for an open lower bound,
which the V3 ledger cannot produce. Closed bounds, the open bound at the deadline and
the infinite bound match the source (rows 1-2, 7-8).
"""
import os
import sys
import os as _os
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-112-opshin-example-vesting"
TAG = "cu112"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

BEN = bytes.fromhex("11" * 28)
STRANGER = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("bb" * 32)
DEADLINE = 1000
UNIT_DATA = C.Constr(0, ())


def vesting_datum(ben, deadline=DEADLINE):
    return C.Constr(0, (C.b(ben), C.i(deadline)))


def interval(lo=None, lo_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(C.Constr(2, ()), True)))


def ctx(signers, lower, datum=None, purpose=None, spend_datum=True):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5_000_000)],
                     signatories=list(signers),
                     validity=(lower if isinstance(lower, C.Constr)
                               else C.interval_closed_from(lower)))
    si = purpose if purpose is not None else C.spending_script_info(
        TXID, 0, (vesting_datum(BEN) if datum is None else datum)
        if spend_datum else None)
    return C.script_context(info, UNIT_DATA, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("beneficiary signs range from deadline (source ACCEPT)", ctx([BEN], 1000), vesting_datum(BEN), UNIT_DATA, "accept", "accept"),  # vesting.py:10-11,19-31
    ("beneficiary signs later range (source ACCEPT)", ctx([BEN], 5000), vesting_datum(BEN), UNIT_DATA, "accept", "accept"),  # vesting.py:10-11,19-31
    ("range starts before deadline (source REJECT)", ctx([BEN], 500), vesting_datum(BEN), UNIT_DATA, "reject", "reject"),  # vesting.py:19-31
    ("stranger signs (source REJECT)", ctx([STRANGER], 5000), vesting_datum(BEN), UNIT_DATA, "reject", "reject"),  # vesting.py:10-11
    ("nobody signs (source REJECT)", ctx([], 5000), vesting_datum(BEN), UNIT_DATA, "reject", "reject"),  # vesting.py:10-11
    ("minting purpose (source REJECT non-spending)", ctx([BEN], 5000, purpose=MINT), vesting_datum(BEN), UNIT_DATA, "reject", "reject"),  # vesting.py:35
    ("open lower bound at deadline (source ACCEPT, closed bound orders first)", ctx([BEN], interval(DEADLINE, False)), vesting_datum(BEN), UNIT_DATA, "accept", "accept"),  # vesting.py:19-20
    ("infinite lower bound (source REJECT)", ctx([BEN], interval(None)), vesting_datum(BEN), UNIT_DATA, "reject", "reject"),  # vesting.py:19-20
    ("no datum attached (source REJECT resolve_datum_unsafe)", ctx([BEN], 5000, spend_datum=False), None, UNIT_DATA, "reject", "reject"),  # vesting.py:35
    ("datum non-bytes beneficiary Constr 0 [I, I] (source REJECT)", ctx([BEN], 5000, datum=C.Constr(0, (C.i(1), C.i(DEADLINE)))), C.Constr(0, (C.i(1), C.i(DEADLINE))), UNIT_DATA, "reject", "reject"),  # vesting.py:5-8
    ("ledger-unreachable open lower bound (LD-A3): open at deadline-1 (source REJECT)", ctx([BEN], interval(DEADLINE - 1, False)), vesting_datum(BEN), UNIT_DATA, "reject", "accept"),  # vesting.py:19-20 (disclosed row 12)
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
