# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-204-vesting):
#   unit: CU-204-vesting
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : vesting/contracts/vesting.hl
#   fetched blob sha: fbae6f3e668fc72f1b62abfeae17e0177a7e192c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 035686d82cd54814b8d64a9101b3f4c2847661035d7eccb94a7e9919b54f0992 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params; keys and deadline ride the spent datum).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: positional bare-list datum read,
# raw finite lower bound, per-leg signer).
# WIRE SHAPE (verified row-by-row against the fetched original vesting.hl):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: struct Datum{creator: PubKeyHash, beneficiary: PubKeyHash, deadline: Time}
#     = List [bytes28, bytes28, int] (vesting.hl:3-7; Helios multi-field structs
#     lower to plain lists, no constr index)
#   redeemer: enum Redeemer{Cancel, Claim} = Constr 0 [] | Constr 1 [] (vesting.hl:9-12, declaration order)
#   accept rules: Cancel: now < deadline && creator signs (vesting.hl:19-25);
#     Claim: now > deadline && beneficiary signs (vesting.hl:26-32); now = tx.time_range.start (vesting.hl:16)
# WIRE-DATUM: list:3 @ vesting.hl:3-7
# WIRE-REDEEMER: Constr 0 [] | Constr 1 [] @ vesting.hl:9-12
#   row 1: vesting.hl:19-25 (creator cancel before deadline: both ACCEPT)
#   row 2: vesting.hl:26-32 (beneficiary claim after deadline: both ACCEPT)
#   row 3: vesting.hl:19-25 (cancel after deadline: both REJECT)
#   row 4: vesting.hl:26-32 (claim by non-beneficiary: both REJECT)
#   row 5: vesting.hl:16,24 (open lower at deadline-1 reads raw 999 < 1000: both ACCEPT)
#   row 6: vesting.hl func main (minting purpose: not this spending script; both REJECT)
#   row 7: vesting.hl:19-25 (-inf lower bound: now < deadline, creator signs: both ACCEPT)
#   row 8: vesting.hl:26-32 (-inf lower bound: now < deadline, claim rejects: both REJECT)
#   row 9: vesting.hl:26-32 (+inf lower bound: now > deadline, beneficiary signs: both ACCEPT)
#   row 10: vesting.hl:19-25 (+inf lower bound: now < deadline fails: both REJECT)
#   row 11: vesting.hl:26-32 (claim at deadline, now == deadline: both REJECT strict >)
#   row 12: vesting.hl:19-25 (cancel at deadline, now == deadline: both REJECT strict <)
#!/usr/bin/env python3
"""Battery CU-204-vesting (FAITHFUL: Cancel and Claim exact on the bare-list datum).

Oracle: pinned vesting/contracts/vesting.hl @ 186166e1. Cancel admits the
creator's spend while now < deadline (vesting.hl:19-25); Claim admits the
beneficiary's spend once now > deadline (vesting.hl:26-32), where now =
tx.time_range.start (vesting.hl:16): the raw finite lower bound, closure
unread. Infinite bounds follow the source total order.

The artifact reads the bare-list datum positionally (Wave 3d-3
un_list_data/2 + list_elem/3) and the raw finite lower bound via
tx_validity/2.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-204-vesting"
TAG = "cu204"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

CREATOR = bytes.fromhex("11" * 28)
BENEF = bytes.fromhex("22" * 28)
OTHER = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
DEADLINE = 1000
DATUM = C.List((C.b(CREATOR), C.b(BENEF), C.i(DEADLINE)))
CANCEL = C.Constr(0, ())
CLAIM = C.Constr(1, ())


def ctx(signers, lower=None, validity=None, datum=DATUM, redeemer=CANCEL):
    info = C.tx_info(signatories=list(signers), tx_id=TXID,
                     validity=validity if validity is not None
                     else C.interval_closed_from(lower))
    si = C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


def open_lo(lo):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), False),
                                     C.bound(C.pos_inf(), True)))


def inf_lo():
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), False),
                                     C.bound(C.pos_inf(), True)))


def pinf_lo():
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.pos_inf(), True),
                                     C.bound(C.pos_inf(), True)))


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("creator cancel before deadline (source ACCEPT)", ctx([CREATOR], 500), DATUM, CANCEL, "accept", "accept"),  # vesting.hl:19-25
    ("beneficiary claim after deadline (source ACCEPT)", ctx([BENEF], 1500, redeemer=CLAIM), DATUM, CLAIM, "accept", "accept"),  # vesting.hl:26-32
    ("cancel after deadline (both REJECT)", ctx([CREATOR], 1500), DATUM, CANCEL, "reject", "reject"),  # vesting.hl:19-25
    ("claim by non-beneficiary (both REJECT)", ctx([OTHER], 1500, redeemer=CLAIM), DATUM, CLAIM, "reject", "reject"),  # vesting.hl:26-32
    ("cancel open lower at deadline-1 reads raw (both ACCEPT)", ctx([CREATOR], validity=open_lo(DEADLINE - 1)), DATUM, CANCEL, "accept", "accept"),  # vesting.hl:16,24
    ("minting purpose (both REJECT)", C.script_context(C.tx_info(tx_id=TXID), CANCEL, MINT), DATUM, CANCEL, "reject", "reject"),  # vesting.hl func main
    ("cancel -inf lower bound (both ACCEPT)", ctx([CREATOR], validity=inf_lo()), DATUM, CANCEL, "accept", "accept"),  # vesting.hl:19-25
    ("claim -inf lower bound (both REJECT)", ctx([BENEF], validity=inf_lo(), redeemer=CLAIM), DATUM, CLAIM, "reject", "reject"),  # vesting.hl:26-32
    ("claim +inf lower bound (both ACCEPT)", ctx([BENEF], validity=pinf_lo(), redeemer=CLAIM), DATUM, CLAIM, "accept", "accept"),  # vesting.hl:26-32
    ("cancel +inf lower bound (both REJECT)", ctx([CREATOR], validity=pinf_lo()), DATUM, CANCEL, "reject", "reject"),  # vesting.hl:19-25
    ("claim at deadline strict (both REJECT)", ctx([BENEF], DEADLINE, redeemer=CLAIM), DATUM, CLAIM, "reject", "reject"),  # vesting.hl:26-32
    ("cancel at deadline strict (both REJECT)", ctx([CREATOR], DEADLINE), DATUM, CANCEL, "reject", "reject"),  # vesting.hl:19-25
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
