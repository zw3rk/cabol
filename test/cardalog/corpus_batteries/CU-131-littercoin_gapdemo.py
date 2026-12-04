# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-131-littercoin
#   original: lley154/littercoin @ 1e5a9a71d27d493292766601f76a2118124a4fac : src/lcValidator.hl
#   fetched blob sha: a1a2f61b3866b17dd679db94dedd43630ef0cca3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 85592aafe041018bd6dda5e75898a57fec6118672a883a528623df8ffbd5ab80 (== SOURCE.md cardalog pin and fetch manifest row)
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: struct Datum { adaAmount: Int, lcAmount: Int } = List [int, int]
#     (lcValidator.hl:3-5; Helios 0.12.x multi-field struct encoding -
#     lley154/littercoin pins @hyperionbt/helios 0.12.12; 2022/11/25 changelog;
#     r32 B1 sweep fix)
#   redeemer: enum Redeemer AddAda = Constr 0 [] | Mint = Constr 1 []
#     | Burn { pkhBA, tnBA } = Constr 2 [bytes, bytes] (lcValidator.hl: enum Redeemer)
#   AddAda accept rule: exactly one own output with inline datum, locked value == tt+ada,
#     delta >= minAda, rewards minted (LCV1-3, lcValidator.hl:79-81)
#   Mint accept rule: no ada delta, locked value == tt+ada, lc minted, owner signs,
#     0 < lcDelta < outAda (LCV6-10, :94-109)
#   Burn accept rule: outAda >= minAda, withdraw math, merchant outputs, locked value,
#     owner signs (LCV13-21, :125-149).
# WIRE-DATUM: list:2 (adaAmount, lcAmount) @ lcValidator.hl:3-5
# WIRE-REDEEMER: Constr:0:0 (AddAda) | Constr:1:0 (Mint) | Constr:2:2 (Burn) @ lcValidator.hl:12-18 | Constr:9:0 (row 5 unknown tag) @ lcValidator.hl:12-18
#   row 1: lcValidator.hl:79-81 (valid AddAda: ACCEPT)
#   row 2: lcValidator.hl:94-109 (valid Mint: ACCEPT)
#   row 3: lcValidator.hl:125-149 (valid Burn: ACCEPT)
#   row 4: lcValidator.hl:80 (AddAda short delta: REJECT)
#   row 5: lcValidator.hl (unknown redeemer tag: REJECT)
#!/usr/bin/env python3
"""Battery CU-131-littercoin (RECORDED-GAP: reject-all rewrite).

Oracle: pinned original src/lcValidator.hl @ 1e5a9a71 (fetched 85592afe... bytes). The
spending validator accepts exactly-one-output AddAda/Mint/Burn flows with value, mint, and
owner-signature checks (LCV1-21). The output scan, value/mint reads, and merchant legs have no
locked spelling, so the shard-2 rewrite (phantom datum module replaced by datum_field_integer
accessors; helpers fail-closed per CU-125) rejects everything: rows 1-3 are DISCLOSED source
ACCEPTs, rows 4-5 matched rejects. Battery SRC is the batch-dir rewrite (reported).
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
UNIT_NAME = "CU-131-littercoin"
TAG = "cu131"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
def DAT(ada=2000000, lc=2):
    return C.List((C.i(ada), C.i(lc)))
ADD = C.Constr(0, ())
MINT = C.Constr(1, ())
BURN = C.Constr(2, (C.b(bytes([1]) * 28), C.b(b"tok")))
def ctx(datum, redeemer):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], signatories=[H])
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))
cases = [
    ("valid AddAda (source ACCEPT; artifact REJECT: disclosed gap)", ctx(DAT(), ADD), DAT(), ADD, "accept", "reject"),  # lcValidator.hl:79-81
    ("valid Mint (source ACCEPT; artifact REJECT: disclosed gap)", ctx(DAT(), MINT), DAT(), MINT, "accept", "reject"),  # lcValidator.hl:94-109
    ("valid Burn (source ACCEPT; artifact REJECT: disclosed gap)", ctx(DAT(3000000, 12), BURN), DAT(3000000, 12), BURN, "accept", "reject"),  # lcValidator.hl:125-149
    ("AddAda short delta (source REJECT; artifact REJECT)", ctx(DAT(), ADD), DAT(), ADD, "reject", "reject"),  # lcValidator.hl:80
    ("unknown redeemer tag (source REJECT; artifact REJECT)", ctx(DAT(), C.Constr(9, ())), DAT(), C.Constr(9, ()), "reject", "reject"),  # lcValidator.hl: enum Redeemer

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
