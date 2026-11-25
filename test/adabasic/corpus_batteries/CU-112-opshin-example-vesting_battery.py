# PROVENANCE (lane 99 r31 B3, mechanically checked):
#   unit: CU-112-opshin-example-vesting
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/vesting.py
#   fetched blob sha: 2f3f9bab877b85c0c7f505ced9beefb668dc355c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; tag derived per opshin/type_inference.py:1877-1884
# and pycardano/plutus.py:541-555, recomputed by review-r30 helper A):
# ENCODER (original type definitions; datum tag fixed by the original encoder):
#   datum: vesting.py:5-8 KIND Constr 1441327542 [beneficiary: bytes, deadline: int]
#   redeemer: vesting.py:31-32 KIND any (validator takes ScriptContext only; redeemer unchecked)
# WIRE-DATUM: Constr(tags=0|1|1441327542;arity=2)|Constr(tags=0;arity=3)|none @ vesting.py:5-8
# WIRE-REDEEMER: int|Constr(tags=0;arity=0) @ vesting.py:31-32
# TAG NOTE: tag-0/tag-1 rows exercise the original's tag-blind positional read
#   (r29 type_impls.py:596-617), NOT the encoder; only tag 1441327542 is encoder-shaped.
# INPUTS: every spending row carries the spent own input (TXID,0 at the script
#   address, datum == script-info datum, inline or by-hash with datums map) plus a
#   fee input, sorted (ledger-realistic per review-r30 helper-A harness). The original
#   resolves its datum via own_spent_utxo + resolve_datum_unsafe (vesting.py:34-35,
#   prelude.py:111-119,77-90); input-absent rows would be original-reject, so none remain.
#   row 1: vesting.py:5-8
#   row 2: vesting.py:37
#   row 3: vesting.py:37
#   row 4: vesting.py:12
#   row 5: prelude.py:83-84
#   row 6: vesting.py:31-32
#   row 7: vesting.py:37
#   row 8: prelude.py:111-115
#   row 9: vesting.py:37
#   row 10: vesting.py:37
#   row 11: vesting.py:36
#   row 12: vesting.py:36
#   row 13: vesting.py:12
#   row 14: vesting.py:37
#   row 15: vesting.py:33
#   row 16: vesting.py:33
#   row 17: prelude.py:88-89
#   row 18: vesting.py:12
#   row 19: vesting.py:31-37
#   row 20: vesting.py:31-37
#   row 21: vesting.py:37
#   row 22: vesting.py:36
#   row 23: vesting.py:33
#   row 24: vesting.py:31-37
#   row 25: vesting.py:31-37
#   row 26: vesting.py:37
#   row 27: vesting.py:37
#   row 28: prelude.py:83-84
#!/usr/bin/env python3
"""Value battery CU-112 vesting spending over VestingParams (beneficiary, deadline) (opshin vesting.py).

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict (vesting.py + opshin prelude/type_inference/interval, recomputed by
review-r30 helper A on ledger-realistic contexts) and the ARTIFACT's
documented verdict; the harness asserts the artifact behaves as documented
at default and -O1.

The artifact enforces a strict tag-0 datum DIM, so it rejects every datum
the original's encoder produces (tag 1441327542): rows A01-A08 are
original-accept / artifact-reject (unit class RECORDED GAP per r30 B3 until
a nonzero datum tag can be declared: in-file `TYPE ... AS CONSTR 1441327542`
is refused at the WITH-DATUM-AS line with ABAS-E2201, and USES modules with
a nonzero Constr tag are refused with E2289). Tag-0 rows match the original
(both accept tag 0; the original reads fields positionally, tag-blind).
X01/X02 are DECIDED datum-shape strictness (original accepts tag-1 and
extra-field datums; the artifact rejects). X03 is DECIDED open-lower
(original rejects open lower 999; the artifact accepts).
denominators count honored rows only: acc=4/4 rej=13/13 disclosed=11 rows=28.
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-112-opshin-example-vesting"
TAG = "cu112"
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-112-opshin-example-vesting")
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas")


TXID = bytes.fromhex("a1" * 32)
OTHER_TXID = bytes.fromhex("b2" * 32)
THIS_TX = bytes.fromhex("c3" * 32)
SCRIPT_HASH = bytes([0x5C]) * 28
BEN = bytes([0x42]) * 28
OTH = bytes([0x43]) * 28
NEAR = bytes([0x42]) * 27 + bytes([0x43])
DTAG = 1441327542
D = 1000
def vd(ben=BEN, dl=D, tag=DTAG, extra=()):
    return C.Constr(tag, (C.b(ben), C.i(dl)) + tuple(extra))
D144 = vd()
D0 = vd(tag=0)
R0 = C.Constr(0, ())
def neg_inf(): return C.Constr(0, ())
def iv(lo, hi=None, lo_closed=True, hi_closed=False):
    lower = C.bound(neg_inf(), True) if lo is None else C.bound(C.finite(lo), lo_closed)
    upper = C.bound(C.pos_inf(), True) if hi is None else C.bound(C.finite(hi), hi_closed)
    return C.Constr(0, (lower, upper))
def script_addr(h=SCRIPT_HASH):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))
def pk_addr(k): return C.ledger_address(k)
def txout(addr, lovelace, datum=None, datum_hash=None, od=None):
    if od is None:
        if datum is not None: od = C.Constr(2, (datum,))
        elif datum_hash is not None: od = C.Constr(1, (C.b(datum_hash),))
        else: od = C.Constr(0, ())
    return C.Constr(0, (addr, C.ada_value(lovelace), od, C.nothing()))
def txin(txid, idx, out): return C.Constr(0, (C.tx_out_ref(txid, idx), out))
def fee_in(): return txin(OTHER_TXID, 3, txout(pk_addr(bytes([0xF0]) * 28), 20_000_000))
def own_in(datum): return txin(TXID, 0, txout(script_addr(), 5_000_000, datum=datum))
def own_by_hash(h): return txin(TXID, 0, txout(script_addr(), 5_000_000, datum_hash=h))
other_in = txin(OTHER_TXID, 0, txout(script_addr(), 7_000_000, datum=vd(ben=OTH, dl=99999)))
outs3 = [txout(pk_addr(BEN), 3_000_000), txout(pk_addr(OTH), 4_000_000)]
def ctx(redeemer, datum, signers, validity, extra_inputs=(), outputs=None,
        purpose=None, datums_map=None, own=None):
    if datum is None:
        own_tx = txin(TXID, 0, txout(script_addr(), 5_000_000))
    elif own is not None:
        own_tx = own(datum)
    else:
        own_tx = own_in(datum)
    ins = list(extra_inputs) + [own_tx, fee_in()]
    ins.sort(key=lambda t: (t.fields[0].fields[0].value, t.fields[0].fields[1].value))
    if outputs is None: outputs = [txout(pk_addr(bytes([0xE0]) * 28), 24_000_000)]
    si = {"minting": C.minting_script_info(SCRIPT_HASH),
          "rewarding": C.rewarding_script_info(SCRIPT_HASH),
          "voting": C.voting_script_info()}[purpose] if purpose else C.spending_script_info(TXID, 0, datum)
    purp_key = C.Constr(1, (C.tx_out_ref(TXID, 0),)) if not purpose else C.Constr(0, (C.b(SCRIPT_HASH),))
    rmap = C.Map(((purp_key, redeemer),))
    info = C.tx_info(inputs=ins, outputs=outputs, fee=1_000_000, validity=validity,
                     signatories=sorted(signers), redeemers=rmap, datums=datums_map, tx_id=THIS_TX)
    return C.script_context(info, redeemer, si)
H = b"\x99" * 32
cases = [
    # ---- original-encoder-shaped rows (tag 1441327542): original accepts, artifact rejects (tag DIM) ----
    ("A01 tag1441327542 ben signs [1000,+inf) lower==deadline", ctx(R0, D144, [BEN], iv(1000)), D144, R0, "accept", "reject"),  # vesting.py:36-37
    ("A02 tag1441327542 ben signs [1000,5000)", ctx(R0, D144, [BEN], iv(1000, 5000)), D144, R0, "accept", "reject"),  # vesting.py:37
    ("A03 tag1441327542 ben signs [1001,1100)", ctx(R0, D144, [BEN], iv(1001, 1100)), D144, R0, "accept", "reject"),  # vesting.py:37
    ("A04 tag1441327542 ben among 3 signers", ctx(R0, D144, [OTH, BEN, bytes([1]) * 28], iv(1500, 2000)), D144, R0, "accept", "reject"),  # vesting.py:12
    ("A05 tag1441327542 datum by hash", ctx(R0, D144, [BEN], iv(2000, 3000), datums_map=C.Map(((C.b(H), D144),)), own=lambda d: own_by_hash(H)), D144, R0, "accept", "reject"),  # vesting.py:34-35 prelude.py:83-84 datum via hash
    ("A06 tag1441327542 redeemer I 42", ctx(C.i(42), D144, [BEN], iv(2000)), D144, C.i(42), "accept", "reject"),  # vesting.py:31-38 redeemer unread
    ("A07 tag1441327542 realistic deadline", ctx(R0, vd(dl=1735689600000), [BEN], iv(1735689600000, 1735689700000)), vd(dl=1735689600000), R0, "accept", "reject"),  # vesting.py:37
    ("A08 tag1441327542 multi-input + outputs", ctx(R0, D144, [BEN], iv(2000, 3000), extra_inputs=[other_in], outputs=outs3), D144, R0, "accept", "reject"),  # vesting.py:34-35 prelude.py:111-115 own input present
    # ---- reject rows (both reject) ----
    ("R01 tag1441327542 lower 999", ctx(R0, D144, [BEN], iv(999, 5000)), D144, R0, "reject", "reject"),  # vesting.py:37
    ("R02 tag1441327542 lower NegInf", ctx(R0, D144, [BEN], iv(None, 5000)), D144, R0, "reject", "reject"),  # vesting.py:37
    ("R03 tag1441327542 wrong signer", ctx(R0, D144, [OTH], iv(2000)), D144, R0, "reject", "reject"),  # vesting.py:36
    ("R04 tag1441327542 no signers", ctx(R0, D144, [], iv(2000)), D144, R0, "reject", "reject"),  # vesting.py:36
    ("R05 tag1441327542 near-miss signer", ctx(R0, D144, [NEAR], iv(2000)), D144, R0, "reject", "reject"),  # vesting.py:12
    ("R06 tag1441327542 deadline 2001 lower 2000", ctx(R0, vd(dl=2001), [BEN], iv(2000, 9000)), vd(dl=2001), R0, "reject", "reject"),  # vesting.py:37
    ("R07 tag1441327542 minting purpose", ctx(R0, D144, [BEN], iv(2000), purpose="minting"), D144, R0, "reject", "reject"),  # vesting.py:33
    ("R08 tag1441327542 rewarding purpose", ctx(R0, D144, [BEN], iv(2000), purpose="rewarding"), D144, R0, "reject", "reject"),  # vesting.py:33
    ("R09 datum-less spend", ctx(R0, None, [BEN], iv(2000)), None, R0, "reject", "reject"),  # vesting.py:34-35 prelude.py:88-89 resolve fails
    ("R10 tag1441327542 29-byte beneficiary", ctx(R0, vd(ben=BEN + b"\x00"), [BEN], iv(2000)), vd(ben=BEN + b"\x00"), R0, "reject", "reject"),  # vesting.py:12
    # ---- tag-0 rows (original reads tag-blind; both agree) ----
    ("T01 tag0 ben signs [1000,+inf)", ctx(R0, D0, [BEN], iv(1000)), D0, R0, "accept", "accept"),  # vesting.py:31-37 tag-blind read
    ("T02 tag0 ben signs [5000,6000) I-redeemer", ctx(C.i(0), D0, [BEN], iv(5000, 6000)), D0, C.i(0), "accept", "accept"),  # vesting.py:31-37 tag-blind read
    ("T03 tag0 lower 999", ctx(R0, D0, [BEN], iv(999)), D0, R0, "reject", "reject"),  # vesting.py:37
    ("T04 tag0 wrong signer", ctx(R0, D0, [OTH], iv(2000)), D0, R0, "reject", "reject"),  # vesting.py:36
    ("T05 tag0 voting purpose", ctx(R0, D0, [BEN], iv(2000), purpose="voting"), D0, R0, "reject", "reject"),  # vesting.py:33
    # ---- decided rows ----
    ("X01 tag1 ben signs", ctx(R0, vd(tag=1), [BEN], iv(2000)), vd(tag=1), R0, "accept", "reject"),  # vesting.py:31-37 DECIDED datum-shape tag-blind
    ("X02 tag0 extra field", ctx(R0, vd(tag=0, extra=(C.i(0),)), [BEN], iv(2000)), vd(tag=0, extra=(C.i(0),)), R0, "accept", "reject"),  # vesting.py:31-37 DECIDED datum-shape positional read
    ("X03 tag0 open lower 999 (t+1)", ctx(R0, D0, [BEN], iv(999, 5000, lo_closed=False)), D0, R0, "reject", "accept"),  # vesting.py:37 DECIDED open-lower t+1 ACCEPT-OF-ORIG-REJECT
    ("X04 tag0 open lower 1000", ctx(R0, D0, [BEN], iv(1000, 5000, lo_closed=False)), D0, R0, "accept", "accept"),  # vesting.py:37 interval.py open-1000-contained
    # ---- tag-0 datum by hash (original resolves via datums map; both accept) ----
    ("A28 tag0 datum by hash", ctx(R0, D0, [BEN], iv(2000, 3000), datums_map=C.Map(((C.b(H), D0),)), own=lambda d: own_by_hash(H)), D0, R0, "accept", "accept"),  # vesting.py:34-35 prelude.py:83-84 datum via hash
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
