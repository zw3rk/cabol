# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-125-hydra-on-chain-scripts
#   original: cardano-scaling/hydra @ 59737ae56946d1acb57e3c1aa536e1ff3395285d : hydra-plutus/validators/deposit.ak
#   fetched blob sha: d58d7aea68f91271f51bffd07b3d6f5eb86181ab (origin: github; bytes fetched at the pinned commit)
#   source sha256: 40992a4543b4a30d69987dfd2be9f89274e30a4f48a9aac8dc780ab5a224e33f (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params). Battery SRC = repo (compiles
# default + -O1; entry clauses guarded by loud-empty carriers).
# WIRE SHAPE (verified row-by-row against the fetched original deposit.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Datum{head_id: PolicyId, deadline: Int, commits: List<Commit>} = Constr 0 [bytes28, int, list]
#     (deposit.ak:19-23); Commit{input: OutputReference, preSerializedOutput: ByteArray} = Constr 0 [outref, bytes] (:12-16)
#   redeemer: Redeemer{Claim, Recover(Int)} = Constr 0 [] | Constr 1 [int] (deposit.ak:25-28)
#   accept rules: Claim: before_deadline + expect_increment_redeemer (head input + Spend-redeemer Increment
#     claiming own_ref) (:66-71,85-140); Recover(n): after_deadline + only_own_deposit_spent +
#     recover_outputs hash compare (:72-76,160-199)
# WIRE-DATUM: Constr 0 [bytes28, int, list] @ deposit.ak:19-23
# WIRE-REDEEMER: Constr 0 [] | Constr 1 [int] @ deposit.ak:25-28
#   row 1: deposit.ak:66-71 (timely Claim with head increment: source ACCEPT; artifact REJECT: disclosed)
#   row 2: deposit.ak:170-175 (late Claim past deadline: both REJECT)
#   row 3: deposit.ak:72-76 (timely Recover: source ACCEPT; artifact REJECT: disclosed)
#   row 4: deposit.ak:177-179 (early Recover: both REJECT)
#   row 5: deposit.ak:80-83 (non-spending purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-125-hydra-on-chain-scripts (RECORDED GAP).

Oracle: pinned hydra-plutus/validators/deposit.ak @ 59737ae5 (fetched
40992a45... bytes). Claim requires the upper bound at-or-before the
deadline plus the head-input Increment claim (deposit.ak:66-71,85-140);
Recover(n) requires the lower bound past the deadline, no sibling
deposit spent, and the first-n-outputs hash matching the commits
(deposit.ak:72-76,160-199).

The repo artifact compiles (fences real) but its carriers are loud-empty,
so every context rejects. No rewrite narrows it: the Claim leg needs
another input's Spend-purpose redeemer lookup (probe-cap-redeemer-map)
and the Recover leg needs output serialisation for hashing
(probe-cap-output-hash); both missing with the arithmetic half covered
by probe-cap-int-mul only where lists/sort are concerned. Source-accept
rows DISCLOSED.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-125-hydra-on-chain-scripts"
TAG = "cu125"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
HEAD = bytes.fromhex("11" * 28)
DEADLINE = 1000
COMMIT = C.Constr(0, (C.tx_out_ref(bytes.fromhex("bb" * 32), 0), C.b(b"preser")))
DATUM = C.Constr(0, (C.b(HEAD), C.i(DEADLINE), C.List((COMMIT,))))
CLAIM = C.Constr(0, ())
RECOVER = C.Constr(1, (C.i(1),))


def ctx(lower=None, upper=None, datum=DATUM, redeemer=CLAIM, purpose=None):
    lo = C.bound(C.finite(lower), True) if lower is not None else C.bound(C.pos_inf(), True)
    hi = C.bound(C.finite(upper), True) if upper is not None else C.bound(C.pos_inf(), True)
    validity = C.Constr(C.INTERVAL_TAG, (lo, hi))
    info = C.tx_info(tx_id=TXID, validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("timely Claim with head increment (source ACCEPT; artifact REJECT: disclosed)", ctx(lower=0, upper=900), DATUM, CLAIM, "accept", "reject"),  # deposit.ak:66-71
    ("late Claim past deadline (both REJECT)", ctx(lower=0, upper=1100), DATUM, CLAIM, "reject", "reject"),  # deposit.ak:170-175
    ("timely Recover (source ACCEPT; artifact REJECT: disclosed)", ctx(lower=1100, redeemer=RECOVER), DATUM, RECOVER, "accept", "reject"),  # deposit.ak:72-76
    ("early Recover (both REJECT)", ctx(lower=900, redeemer=RECOVER), DATUM, RECOVER, "reject", "reject"),  # deposit.ak:177-179
    ("non-spending purpose (both REJECT)", ctx(lower=0, upper=900, purpose=MINT), DATUM, CLAIM, "reject", "reject"),  # deposit.ak:80-83
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
