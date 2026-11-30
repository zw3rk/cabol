# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-204-vesting
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : vesting/contracts/vesting.hl
#   fetched blob sha: fbae6f3e668fc72f1b62abfeae17e0177a7e192c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 035686d82cd54814b8d64a9101b3f4c2847661035d7eccb94a7e9919b54f0992 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params). Battery SRC = batch copy
# (rewrite-CU-204-...clog, reported): locked-surface port with real fences
# (positional deadline read, strict-< flipped) and loud-empty signer
# carriers (probe-cap-datum-pkh).
# WIRE SHAPE (verified row-by-row against the fetched original vesting.hl):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: struct Datum{creator: PubKeyHash, beneficiary: PubKeyHash, deadline: Time}
#     = List [bytes28, bytes28, int] (vesting.hl:3-7; Helios 0.11.x multi-field
#     struct encoding - the vendored compiler (vesting/src/helios.js, v0.11.2)
#     lowers structs to plain lists, StructStatement.getConstrIndex = -1,
#     per the 2022/11/25 changelog; r32 B1 fix)
#   redeemer: enum Redeemer{Cancel, Claim} = Constr 0 [] | Constr 1 [] (vesting.hl:9-12, declaration order)
#   accept rules: Cancel: now < deadline && creator signs (vesting.hl:19-25);
#     Claim: now > deadline && beneficiary signs (vesting.hl:26-32); now = tx.time_range.start (vesting.hl:16)
# WIRE-DATUM: list:3 @ vesting.hl:3-7
# WIRE-REDEEMER: Constr 0 [] | Constr 1 [] @ vesting.hl:9-12
#   row 1: vesting.hl:19-25 (creator cancel before deadline: source ACCEPT; artifact REJECT: disclosed)
#   row 2: vesting.hl:26-32 (beneficiary claim after deadline: source ACCEPT; artifact REJECT: disclosed)
#   row 3: vesting.hl:19-25 (cancel after deadline: both REJECT)
#   row 4: vesting.hl:26-32 (claim by non-beneficiary: both REJECT)
#   row 5: vesting.hl:16,24 (open lower at deadline-1: source ACCEPT raw; artifact REJECT t+1: disclosed tick)
#   row 6: vesting.hl func main (minting purpose: not this spending script; both REJECT)
#!/usr/bin/env python3
"""Battery CU-204-vesting (RECORDED GAP).

Oracle: pinned vesting/contracts/vesting.hl @ 186166e1 (fetched
035686d8... bytes). Cancel admits the creator's spend while now < deadline;
Claim admits the beneficiary's spend once now > deadline, where now =
tx.time_range.start (vesting.hl:16); the .trace wrappers are off-chain
only.

The batch rewrite keeps both fences real (flipped strict-<, positional
deadline) but fail-closed on the datum-sourced signer keys
(probe-cap-datum-pkh, CLOG-E3010). Source-accept rows DISCLOSED.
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


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("creator cancel before deadline (source ACCEPT; artifact REJECT: disclosed)", ctx([CREATOR], 500), DATUM, CANCEL, "accept", "reject"),  # vesting.hl:19-25
    ("beneficiary claim after deadline (source ACCEPT; artifact REJECT: disclosed)", ctx([BENEF], 1500, redeemer=CLAIM), DATUM, CLAIM, "accept", "reject"),  # vesting.hl:26-32
    ("cancel after deadline (both REJECT)", ctx([CREATOR], 1500), DATUM, CANCEL, "reject", "reject"),  # vesting.hl:19-25
    ("claim by non-beneficiary (both REJECT)", ctx([OTHER], 1500, redeemer=CLAIM), DATUM, CLAIM, "reject", "reject"),  # vesting.hl:26-32
    ("cancel open lower at deadline-1 (source ACCEPT raw; artifact REJECT t+1: disclosed)", ctx([CREATOR], validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DEADLINE - 1), False), C.bound(C.pos_inf(), True)))), DATUM, CANCEL, "accept", "reject"),  # vesting.hl:16,24
    ("minting purpose (both REJECT)", C.script_context(C.tx_info(tx_id=TXID), CANCEL, MINT), DATUM, CANCEL, "reject", "reject"),  # vesting.hl func main
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
