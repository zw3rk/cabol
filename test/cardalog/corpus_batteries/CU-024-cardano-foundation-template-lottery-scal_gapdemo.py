# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-024-cardano-foundation-template-lottery-scal
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : lottery/fullstack/scalus/LotteryValidator.scala
#   fetched blob sha: cc4eb4a5d4fa0f1c3a82760e8b4dec37b9fbd6b2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3 (== SOURCE.md cardalog pin and fetch manifest row)
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: spent datum (LotteryState lives in the datum; Empty = Constr 0 [] here;
#     PlayerOneRevealed(length, pkh) = Constr 1, PlayerTwoRevealed = Constr 2,
#     LotteryValidator.scala:23-26). All rows use Empty (the only state the fence-free legs
#     share); the state-payload binding has no locked spelling (disclosed where relevant).
#   redeemer: Action RevealPlayerOne(preimage) = Constr 0 [bytes]
#     | RevealPlayerTwo = Constr 1 [bytes] | Lose(preimage, idx) = Constr 2 [bytes, int]
#     | Timeout(preimage) = Constr 3 [bytes] (LotteryValidator.scala:29-33).
# WIRE-DATUM: Constr:0:0 (Empty) @ LotteryValidator.scala:23-26
# WIRE-REDEEMER: Constr:0:1 | Constr:1:1 | Constr:2:2 | Constr:3:1 @ LotteryValidator.scala:29-33
#   row 1: LotteryValidator.scala:84-89 (Empty + valid RevealPlayerOne: ACCEPT)
#   row 2: LotteryValidator.scala:88-89 (fraudulent preimage: REJECT)
#   row 3: LotteryValidator.scala:174-175 (too-early Timeout in Empty: REJECT)
#   row 4: LotteryValidator.scala:200-207 (Lose without reveal: REJECT)
#   row 5: LotteryValidator.scala (minting purpose: REJECT)
#!/usr/bin/env python3
"""Battery CU-024-cardano-foundation-template-lottery-scal (RECORDED-GAP: reject-all).

Oracle: pinned original LotteryValidator.scala @ cbc86fc5 (fetched 11e89890... bytes). The
spend validator accepts commit-reveal-timeout flows with sha2_256 preimage checks,
continuation outputs, and payout legs. The payload binding, hash relation use, output/value
walks, and upper-bound fence have no locked spelling, so the shard-2 rewrite (phantom
lottery_datum_v1 import dropped; tag facts kept, no entry clauses) rejects everything: row 1
is a DISCLOSED source ACCEPT, rows 2-5 matched rejects. Battery SRC is the batch rewrite.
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
UNIT_NAME = "CU-024-cardano-foundation-template-lottery-scal"
TAG = "cu024"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
EMPTY = C.Constr(0, ())
PRE = bytes([3]) * 32
R1 = C.Constr(0, (C.b(PRE),))
LOSE = C.Constr(2, (C.b(PRE), C.i(0)))
TIMEOUT = C.Constr(3, (C.b(PRE),))
def ctx(redeemer, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], signatories=[H])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, EMPTY)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("valid RevealPlayerOne (source ACCEPT; artifact REJECT: disclosed gap)", ctx(R1), EMPTY, R1, "accept", "reject"),  # LotteryValidator.scala:84-89
    ("fraudulent preimage (source REJECT; artifact REJECT)", ctx(C.Constr(0, (C.b(bytes([4]) * 32),))), EMPTY, C.Constr(0, (C.b(bytes([4]) * 32),)), "reject", "reject"),  # LotteryValidator.scala:88-89
    ("too-early Timeout (source REJECT; artifact REJECT)", ctx(TIMEOUT), EMPTY, TIMEOUT, "reject", "reject"),  # LotteryValidator.scala:174-175
    ("Lose without reveal (source REJECT; artifact REJECT)", ctx(LOSE), EMPTY, LOSE, "reject", "reject"),  # LotteryValidator.scala:200-207
    ("minting purpose (source REJECT; artifact REJECT)", ctx(R1, purpose=MINT), EMPTY, R1, "reject", "reject"),  # LotteryValidator.scala

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
