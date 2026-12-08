# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-125-hydra-on-chain-scripts
#   original: cardano-scaling/hydra @ 59737ae56946d1acb57e3c1aa536e1ff3395285d : hydra-plutus/validators/deposit.ak
#   fetched blob sha: d58d7aea68f91271f51bffd07b3d6f5eb86181ab (origin: github; bytes fetched at the pinned commit)
#   source sha256: 40992a4543b4a30d69987dfd2be9f89274e30a4f48a9aac8dc780ab5a224e33f (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# deposit.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: deposit.ak:12-23 KIND Datum Constr 0 [head_id, deadline, commits]; Commit Constr 0 [OutputReference, preSerializedOutput]
#   redeemer: deposit.ak:25-28 KIND Redeemer Claim Constr 0 [] | Recover Constr 1 [Int]
# WIRE-DATUM: Constr(tags=0;arity=3)|int|none @ deposit.ak:12-23
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|1) @ deposit.ak:25-28
#   row 1: deposit.ak:67-71
#   row 2: deposit.ak:170-175
#   row 3: deposit.ak:172
#   row 4: deposit.ak:136
#   row 5: deposit.ak:86-91
#   row 6: deposit.ak:89
#   row 7: deposit.ak:98
#   row 8: deposit.ak:172
#   row 9: deposit.ak:173
#   row 10: deposit.ak:171-173
#   row 11: deposit.ak:92-95
#   row 12: deposit.ak:89
#   row 13: deposit.ak:89
#   row 14: deposit.ak:100-103
#   row 15: deposit.ak:98
#   row 16: deposit.ak:118-120
#   row 17: deposit.ak:138
#   row 18: deposit.ak:138
#   row 19: deposit.ak:135
#   row 20: deposit.ak:136
#   row 21: deposit.ak:137
#   row 22: deposit.ak:86-91
#   row 23: deposit.ak:72-76
#   row 24: deposit.ak:204-214
#   row 25: deposit.ak:206-210
#   row 26: deposit.ak:206-210
#   row 27: deposit.ak:189
#   row 28: deposit.ak:189
#   row 29: deposit.ak:192-198
#   row 30: deposit.ak:189
#   row 31: deposit.ak:149-154
#   row 32: deposit.ak:206-210
#   row 33: deposit.ak:166
#   row 34: deposit.ak:177-182
#   row 35: deposit.ak:179
#   row 36: deposit.ak:180
#   row 37: deposit.ak:178-180
#   row 38: deposit.ak:164-167
#   row 39: deposit.ak:156-159
#   row 40: deposit.ak:206-210
#   row 41: deposit.ak:206-210
#   row 42: deposit.ak:195-198
#   row 43: deposit.ak:195-198
#   row 44: deposit.ak:189
#   row 45: deposit.ak:189
#   row 46: deposit.ak:192-198
#   row 47: deposit.ak:149-154
#   row 48: deposit.ak:161-162
#   row 49: deposit.ak:65
#   row 50: deposit.ak:19-23
#   row 51: deposit.ak:25-28
#   row 52: deposit.ak:80-82
#   row 53: deposit.ak:80-82
#!/usr/bin/env python3
"""Value battery CU-125 Hydra deposit validator (adabasic).

Oracle: pinned original cardano-scaling/hydra @ 59737ae5
(hydra-plutus/validators/deposit.ak, sha256 match per SOURCE.md); verdicts
hand-derived from the source lines cited on each row, with the aiken-lang
stdlib 2.1.0 helpers (hydra-plutus/aiken.toml): list.sort is the insertion
sort that places an element before an existing one only when strictly Less
(equal references keep the later element first), list.take(n <= 0) is [],
output_reference.compare is bytearray.compare of the transaction ids then
the output index. util.ak: hydra_head_v2 = "HydraHeadV2".
Wire shapes: datum Datum = Constr 0 [head_id, deadline, commits] with
Commit = Constr 0 [OutputReference, preSerializedOutput] (:12-23); redeemer
Claim = Constr 0 [] | Recover(Int) = Constr 1 [n] (:25-28). The head's
Increment redeemer is Constr 0 [IncrementRedeemer] with IncrementRedeemer =
Constr 0 [signature, snapshotNumber, increment, decommitOutputsHash]
(deposit.ak:131-139). preSerializedOutput bytes are the Plutus serialiseData
CBOR of the output Data, encoded by cbor_data below.
Dual-verdict rows: (name, ctx, datum, redeemer, orig, art).
"""
import os
import os as _os
import struct
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-125-hydra-on-chain-scripts"
TAG = "cu125"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)


# Plutus serialiseData: CBOR of a Data value (Constr tags 121-127 /
# 1280-1400 / 102, indefinite non-empty lists, definite maps, bytes chunked
# at 64, bignums beyond 64 bits).
def _head(major, n):
    if n < 24:
        return bytes([major << 5 | n])
    if n < 256:
        return bytes([major << 5 | 24, n])
    if n < 65536:
        return bytes([major << 5 | 25]) + struct.pack(">H", n)
    if n < 2 ** 32:
        return bytes([major << 5 | 26]) + struct.pack(">I", n)
    return bytes([major << 5 | 27]) + struct.pack(">Q", n)


def _bytes(bs):
    if len(bs) <= 64:
        return _head(2, len(bs)) + bs
    out = bytes([0x5f])
    for i in range(0, len(bs), 64):
        chunk = bs[i:i + 64]
        out += _head(2, len(chunk)) + chunk
    return out + bytes([0xff])


def _list(items):
    if not items:
        return bytes([0x80])
    return bytes([0x9f]) + b"".join(items) + bytes([0xff])


def cbor_data(d):
    if isinstance(d, C.Integer):
        v = d.value
        if 0 <= v < 2 ** 64:
            return _head(0, v)
        if -2 ** 64 <= v < 0:
            return _head(1, -1 - v)
        if v > 0:
            n = v
            return _head(6, 2) + _bytes(n.to_bytes((n.bit_length() + 7) // 8, "big"))
        n = -1 - v
        return _head(6, 3) + _bytes(n.to_bytes((n.bit_length() + 7) // 8, "big"))
    if isinstance(d, C.Bytes):
        return _bytes(d.value)
    if isinstance(d, C.List):
        return _list([cbor_data(x) for x in d.items])
    if isinstance(d, C.Map):
        return _head(5, len(d.pairs)) + b"".join(cbor_data(k) + cbor_data(v) for k, v in d.pairs)
    if isinstance(d, C.Constr):
        fs = _list([cbor_data(x) for x in d.fields])
        if 0 <= d.tag <= 6:
            return _head(6, 121 + d.tag) + fs
        if 7 <= d.tag <= 127:
            return _head(6, 1280 + d.tag - 7) + fs
        return _head(6, 102) + _head(4, 2) + _head(0, d.tag) + fs
    raise TypeError(d)


HEAD_ID = bytes.fromhex("44" * 28)
DEADLINE = 1000
SH = bytes.fromhex("dd" * 28)
SH2 = bytes.fromhex("de" * 28)
HEAD_SH = bytes.fromhex("df" * 28)
STAKE = bytes.fromhex("ab" * 28)
KEY = bytes.fromhex("3a" * 28)
KEY2 = bytes.fromhex("3b" * 28)
TXID = bytes.fromhex("aa" * 32)
TXH = bytes.fromhex("bb" * 32)
TXH2 = bytes.fromhex("bc" * 32)
T1 = bytes.fromhex("01" * 32)
T2 = bytes.fromhex("02" * 32)
T3 = bytes.fromhex("03" * 32)
HEADTOK = b"HydraHeadV2"


def script_addr(h=SH, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def key_addr(pkh):
    return C.ledger_address(pkh)


NO_DATUM = C.Constr(0, ())


def out(addr, lovelace=2_000_000, tokens=(), datum=NO_DATUM):
    ents = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, name, q in tokens:
        ents.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Constr(0, (addr, C.Map(tuple(ents)), datum, C.nothing()))


def pay(pkh, lovelace):
    return out(key_addr(pkh), lovelace)


def commit(txid, ix, pre):
    return C.Constr(0, (C.tx_out_ref(txid, ix), C.b(pre)))


def pre_of(o):
    return cbor_data(o)


def datum_of(commits=(), head_id=HEAD_ID, deadline=DEADLINE):
    return C.Constr(0, (C.b(head_id), C.i(deadline), C.List(tuple(commits))))


CLAIM = C.Constr(0, ())


def RECOVER(n):
    return C.Constr(1, (C.i(n),))


OWN_REF = C.tx_out_ref(TXID, 0)
HEAD_REF = C.tx_out_ref(TXH, 0)
HEAD_REF2 = C.tx_out_ref(TXH2, 0)
OWN_IN = C.Constr(0, (OWN_REF, out(script_addr(), 5_000_000)))
HEAD_IN = C.Constr(0, (HEAD_REF, out(script_addr(HEAD_SH), 3_000_000, [(HEAD_ID, HEADTOK, 1)])))


def increment(claimed=OWN_REF, fields=None):
    inc = C.Constr(0, fields if fields is not None else (C.b(b"sig"), C.i(7), claimed, C.b(b"decommit")))
    return C.Constr(0, (inc,))


def spend_key(ref):
    return C.Constr(1, (ref,))


def iv(lo=None, lo_c=True, hi=None, hi_c=True):
    lo = lo if lo is not None else C.Constr(0, ())
    hi = hi if hi is not None else C.pos_inf()
    return C.Constr(0, (C.bound(lo, lo_c), C.bound(hi, hi_c)))


NEG = C.Constr(0, ())
POS = C.pos_inf()
fin = C.finite

HEAD_REDS = C.Map(((spend_key(HEAD_REF), increment()),))


def dctx(redeemer, datum, outs=(), inputs=None, redeemers=None, validity=None, own_ref=(TXID, 0), purpose=None, datum_none=False):
    info = C.tx_info(inputs=inputs if inputs is not None else [OWN_IN, HEAD_IN],
                     outputs=list(outs), validity=validity, redeemers=redeemers)
    sd = None if datum_none else datum
    si = purpose if purpose is not None else C.spending_script_info(own_ref[0], own_ref[1], sd)
    return C.script_context(info, redeemer, si)


CLAIM_V = iv(hi=fin(DEADLINE))
RECOVER_V = iv(lo=fin(DEADLINE + 1))
D0 = datum_of()
O1 = pay(KEY, 2_000_000)
O2 = pay(KEY2, 3_000_000)
O3 = pay(KEY, 4_000_000)
P1, P2, P3 = pre_of(O1), pre_of(O2), pre_of(O3)
C1 = commit(T1, 0, P1)
C2 = commit(T2, 0, P2)
C3 = commit(T3, 0, P3)
D12 = datum_of([C1, C2])


def rec(datum, outs, n, **kw):
    kw.setdefault("validity", RECOVER_V)
    return dctx(RECOVER(n), datum, outs, **kw)


cases = [
    ("acc-claim-honest", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=CLAIM_V), D0, CLAIM, "accept", "accept"),  # deposit.ak:67-71,85-114 upper bound 1000 not after the deadline, head input Increment names this deposit
    ("acc-claim-upper-bound-before-deadline", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=iv(hi=fin(500))), D0, CLAIM, "accept", "accept"),  # deposit.ak:170-175 upper bound 500 <= 1000
    ("acc-claim-upper-bound-open-at-deadline", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=iv(hi=fin(DEADLINE), hi_c=False)), D0, CLAIM, "accept", "accept"),  # deposit.ak:172 the inclusivity flag is not read
    ("acc-claim-three-field-increment-redeemer", dctx(CLAIM, D0, redeemers=C.Map(((spend_key(HEAD_REF), increment(fields=(C.b(b"sig"), C.i(7), OWN_REF))),)), validity=CLAIM_V), D0, CLAIM, "accept", "accept"),  # deposit.ak:136 [_sig, _snap, claimed, ..] matches exactly three fields
    ("acc-claim-head-input-not-first", dctx(CLAIM, D0, inputs=[C.Constr(0, (C.tx_out_ref(TXH2, 5), out(key_addr(KEY), 1_000_000))), OWN_IN, HEAD_IN], redeemers=HEAD_REDS, validity=CLAIM_V), D0, CLAIM, "accept", "accept"),  # deposit.ak:86-91 list.find over all inputs
    ("acc-claim-head-token-quantity-two-skipped", dctx(CLAIM, D0, inputs=[C.Constr(0, (HEAD_REF2, out(script_addr(HEAD_SH), 3_000_000, [(HEAD_ID, HEADTOK, 2)]))), OWN_IN, HEAD_IN], redeemers=HEAD_REDS, validity=CLAIM_V), D0, CLAIM, "accept", "accept"),  # deposit.ak:89 an input with two head tokens fails == 1 and is skipped
    ("acc-claim-other-redeemers-ignored", dctx(CLAIM, D0, redeemers=C.Map(((C.Constr(0, (C.b(HEAD_ID),)), C.i(5)), (spend_key(HEAD_REF), increment()), (spend_key(OWN_REF), CLAIM))), validity=CLAIM_V), D0, CLAIM, "accept", "accept"),  # deposit.ak:98 pairs.get_first reads only Spend(head_input)
    ("rej-claim-after-deadline", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=iv(hi=fin(DEADLINE + 1))), D0, CLAIM, "reject", "reject"),  # deposit.ak:172 upper bound 1001 > 1000
    ("rej-claim-no-upper-bound", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=iv()), D0, CLAIM, "reject", "reject"),  # deposit.ak:173 DepositNoUpperBoundDefined (PosInf)
    ("rej-claim-neg-inf-upper-bound", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=iv(hi=NEG)), D0, CLAIM, "reject", "reject"),  # deposit.ak:171-173 a NegInf upper bound is not Finite
    ("rej-claim-no-head-input", dctx(CLAIM, D0, inputs=[OWN_IN], redeemers=HEAD_REDS, validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:92-95 DepositHeadInputNotFound
    ("rej-claim-head-token-wrong-policy", dctx(CLAIM, D0, inputs=[OWN_IN, C.Constr(0, (HEAD_REF, out(script_addr(HEAD_SH), 3_000_000, [(bytes.fromhex("45" * 28), HEADTOK, 1)])))], redeemers=HEAD_REDS, validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:89 the head token is under head_id
    ("rej-claim-head-token-quantity-two-only", dctx(CLAIM, D0, inputs=[OWN_IN, C.Constr(0, (HEAD_REF, out(script_addr(HEAD_SH), 3_000_000, [(HEAD_ID, HEADTOK, 2)])))], redeemers=HEAD_REDS, validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:89 quantity must be exactly 1
    ("rej-claim-no-head-redeemer", dctx(CLAIM, D0, validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:100-103 HeadInputRedeemerNotFound
    ("rej-claim-head-redeemer-under-other-purpose", dctx(CLAIM, D0, redeemers=C.Map(((C.Constr(0, (C.b(HEAD_ID),)), increment()),)), validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:98 keyed by a Mint purpose, not Spend(head_input)
    ("rej-claim-head-redeemer-not-increment", dctx(CLAIM, D0, redeemers=C.Map(((spend_key(HEAD_REF), C.Constr(1, (increment().fields[0],))),)), validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:118-120 tag 1 is not Increment
    ("rej-claim-increment-claims-other-deposit", dctx(CLAIM, D0, redeemers=C.Map(((spend_key(HEAD_REF), increment(claimed=C.tx_out_ref(TXH2, 0))),)), validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:138 DepositNotClaimedByHead (other tx id)
    ("rej-claim-increment-claims-other-index", dctx(CLAIM, D0, redeemers=C.Map(((spend_key(HEAD_REF), increment(claimed=C.tx_out_ref(TXID, 1))),)), validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:138 same tx id, output index 1
    ("rej-claim-increment-two-payload-fields", dctx(CLAIM, D0, redeemers=C.Map(((spend_key(HEAD_REF), C.Constr(0, (increment().fields[0], C.i(1)))),)), validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:135 expect [increment_redeemer] needs exactly one payload field
    ("rej-claim-increment-too-few-fields", dctx(CLAIM, D0, redeemers=C.Map(((spend_key(HEAD_REF), increment(fields=(C.b(b"sig"), C.i(7)))),)), validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:136 [_sig, _snap, claimed, ..] needs three fields
    ("rej-claim-increment-claim-not-an-outref", dctx(CLAIM, D0, redeemers=C.Map(((spend_key(HEAD_REF), increment(claimed=C.i(3))),)), validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:137 expect claimed_ref: OutputReference fails on an integer
    ("rej-claim-first-head-input-has-no-redeemer", dctx(CLAIM, D0, inputs=[OWN_IN, C.Constr(0, (HEAD_REF2, out(script_addr(HEAD_SH), 3_000_000, [(HEAD_ID, HEADTOK, 1)]))), HEAD_IN], redeemers=HEAD_REDS, validity=CLAIM_V), D0, CLAIM, "reject", "reject"),  # deposit.ak:86-91,98-103 list.find takes the FIRST head-token input, which has no redeemer
    ("acc-recover-honest", rec(D12, [O1, O2], 2), D12, RECOVER(2), "accept", "accept"),  # deposit.ak:72-76,189-198 first 2 outputs hash like the 2 commits sorted by out-ref
    ("acc-recover-commits-sorted-by-reference", rec(datum_of([C2, C1]), [O1, O2], 2), datum_of([C2, C1]), RECOVER(2), "accept", "accept"),  # deposit.ak:204-214 commits listed descending, outputs follow ascending order
    ("acc-recover-index-breaks-txid-tie", rec(datum_of([commit(T1, 1, P2), commit(T1, 0, P1)]), [O1, O2], 2), datum_of([commit(T1, 1, P2), commit(T1, 0, P1)]), RECOVER(2), "accept", "accept"),  # deposit.ak:206-210 same transaction id sorts by output index
    ("acc-recover-three-commits", rec(datum_of([C3, C1, C2]), [O1, O2, O3], 3), datum_of([C3, C1, C2]), RECOVER(3), "accept", "accept"),  # deposit.ak:206-210 three commits listed out of order
    ("acc-recover-extra-outputs-ignored", rec(datum_of([C1]), [O1, O2], 1), datum_of([C1]), RECOVER(1), "accept", "accept"),  # deposit.ak:189 list.take(n) uses only the first n outputs
    ("acc-recover-n-exceeds-outputs", rec(D12, [O1, O2], 5), D12, RECOVER(5), "accept", "accept"),  # deposit.ak:189 list.take(5) over two outputs takes both
    ("acc-recover-nothing-to-recover", rec(datum_of([]), [], 0), datum_of([]), RECOVER(0), "accept", "accept"),  # deposit.ak:192-198 empty hashes are equal
    ("acc-recover-negative-n-takes-nothing", rec(datum_of([]), [O1], -2), datum_of([]), RECOVER(-2), "accept", "accept"),  # deposit.ak:189 list.take(-2) is the empty list
    ("acc-recover-one-commit-two-outputs", rec(datum_of([commit(T1, 0, P1 + P2)]), [O1, O2], 2), datum_of([commit(T1, 0, P1 + P2)]), RECOVER(2), "accept", "accept"),  # deposit.ak:149-154 the hash sees only the concatenated bytes
    ("acc-recover-duplicate-references-later-first", rec(datum_of([commit(T1, 0, P1), commit(T1, 0, P2)]), [O2, O1], 2), datum_of([commit(T1, 0, P1), commit(T1, 0, P2)]), RECOVER(2), "accept", "accept"),  # deposit.ak:206-210 equal references: stdlib 2.1.0 insert puts the later element first
    ("acc-recover-staked-foreign-input-other-credential", rec(D12, [O1, O2], 2, inputs=[OWN_IN, C.Constr(0, (C.tx_out_ref(TXH2, 1), out(script_addr(SH2), 1_000_000))), C.Constr(0, (C.tx_out_ref(TXH, 2), out(key_addr(KEY), 1_000_000)))]), D12, RECOVER(2), "accept", "accept"),  # deposit.ak:166 only inputs at the own payment credential count
    ("acc-recover-validity-upper-bound-ignored", rec(D12, [O1, O2], 2, validity=iv(lo=fin(DEADLINE + 1), hi=fin(DEADLINE - 500))), D12, RECOVER(2), "accept", "accept"),  # deposit.ak:177-182 Recover reads only the lower bound
    ("rej-recover-at-deadline", rec(D12, [O1, O2], 2, validity=iv(lo=fin(DEADLINE))), D12, RECOVER(2), "reject", "reject"),  # deposit.ak:179 lower bound must be strictly after the deadline
    ("rej-recover-no-lower-bound", rec(D12, [O1, O2], 2, validity=iv()), D12, RECOVER(2), "reject", "reject"),  # deposit.ak:180 DepositNoLowerBoundDefined (NegInf)
    ("rej-recover-pos-inf-lower-bound", rec(D12, [O1, O2], 2, validity=iv(lo=POS)), D12, RECOVER(2), "reject", "reject"),  # deposit.ak:178-180 a PosInf lower bound is not Finite
    ("rej-recover-second-deposit-same-credential", rec(D12, [O1, O2], 2, inputs=[OWN_IN, C.Constr(0, (C.tx_out_ref(TXH, 3), out(script_addr(), 1_000_000)))]), D12, RECOVER(2), "reject", "reject"),  # deposit.ak:164-167 MultipleDepositsRecovered
    ("rej-recover-second-deposit-with-stake-part", rec(D12, [O1, O2], 2, inputs=[OWN_IN, C.Constr(0, (C.tx_out_ref(TXH, 3), out(script_addr(stake=STAKE), 1_000_000)))]), D12, RECOVER(2), "reject", "reject"),  # deposit.ak:156-159,166 only the payment credential is compared
    ("rej-recover-outputs-in-datum-order", rec(datum_of([C2, C1]), [O2, O1], 2), datum_of([C2, C1]), RECOVER(2), "reject", "reject"),  # deposit.ak:206-210 outputs follow datum order while commits sort to [out1, out2]
    ("rej-recover-duplicate-references-wrong-tie-order", rec(datum_of([commit(T1, 0, P1), commit(T1, 0, P2)]), [O1, O2], 2), datum_of([commit(T1, 0, P1), commit(T1, 0, P2)]), RECOVER(2), "reject", "reject"),  # deposit.ak:206-210 equal references: outputs in list order hash differently
    ("rej-recover-output-differs", rec(D12, [pay(KEY, 2_000_001), O2], 2), D12, RECOVER(2), "reject", "reject"),  # deposit.ak:195-198 IncorrectDepositHash
    ("rej-recover-output-address-differs", rec(D12, [pay(KEY2, 2_000_000), O2], 2), D12, RECOVER(2), "reject", "reject"),  # deposit.ak:195-198 the output pays another address than committed
    ("rej-recover-too-few-outputs", rec(D12, [O1, O2], 1), D12, RECOVER(1), "reject", "reject"),  # deposit.ak:189 only the first output is hashed
    ("rej-recover-extra-output-in-n", rec(datum_of([C1]), [O1, O2], 2), datum_of([C1]), RECOVER(2), "reject", "reject"),  # deposit.ak:189 the second output joins the hash
    ("rej-recover-no-outputs", rec(datum_of([C1]), [], 1), datum_of([C1]), RECOVER(1), "reject", "reject"),  # deposit.ak:192-198 the empty hash differs
    ("rej-recover-order-of-chunks-matters", rec(datum_of([commit(T1, 0, P2 + P1)]), [O1, O2], 2), datum_of([commit(T1, 0, P2 + P1)]), RECOVER(2), "reject", "reject"),  # deposit.ak:149-154 the concatenation order matters
    ("rej-recover-own-input-missing", rec(D12, [O1, O2], 2, own_ref=(TXH2, 9)), D12, RECOVER(2), "reject", "reject"),  # deposit.ak:161-162 expect Some(own_input) fails
    ("rej-no-datum", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=CLAIM_V, datum_none=True), None, CLAIM, "reject", "reject"),  # deposit.ak:65 expect Some(datum)
    ("rej-datum-malformed", dctx(CLAIM, C.i(5), redeemers=HEAD_REDS, validity=CLAIM_V), C.i(5), CLAIM, "reject", "reject"),  # deposit.ak:19-23,70 datum.deadline cannot be read from an integer
    ("rej-redeemer-unknown-constructor", dctx(C.Constr(2, ()), D0, redeemers=HEAD_REDS, validity=CLAIM_V), D0, C.Constr(2, ()), "reject", "reject"),  # deposit.ak:25-28 only Claim 0 and Recover 1
    ("rej-purpose-minting", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=CLAIM_V, purpose=C.minting_script_info(bytes([5]) * 28)), D0, CLAIM, "reject", "reject"),  # deposit.ak:80-82 else(_) { fail }
    ("rej-purpose-rewarding", dctx(CLAIM, D0, redeemers=HEAD_REDS, validity=CLAIM_V, purpose=C.rewarding_script_info()), D0, CLAIM, "reject", "reject"),  # deposit.ak:80-82 else(_) { fail }
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
