# PROVENANCE (lane w3d3 pass 3, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-125-hydra-on-chain-scripts):
#   unit: CU-125-hydra-on-chain-scripts
#   original: cardano-scaling/hydra @ 59737ae56946d1acb57e3c1aa536e1ff3395285d : hydra-plutus/validators/deposit.ak
#   fetched blob sha: d58d7aea68f91271f51bffd07b3d6f5eb86181ab (origin: github)
#   source sha256: 40992a4543b4a30d69987dfd2be9f89274e30a4f48a9aac8dc780ab5a224e33f
#     (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect), no parameters. The
# head token name util.ak:3 hydra_head_v2 = "HydraHeadV2"; stdlib list.sort,
# list.reduce, list.take, output_reference.compare, bytearray.compare and
# pairs.get_first are read from aiken-lang/stdlib 2.1.0 (hydra-plutus
# aiken.toml): list.ak:1077-1096 sort/insert (equal elements keep the LATER
# one first), list.ak:1346-1348 reduce, list.ak:791-800 take (n <= 0 is empty),
# output_reference.ak:5-10, bytearray.ak:410-418, pairs.ak:69-79.
# The preSerializedOutput bytes of every Recover row are the CBOR
# serialiseData encoding of the recovered outputs, built by plutus_cbor() below
# from the same shell-DATA trees fed to the script.
# WIRE SHAPE (verified row-by-row against the fetched original deposit.ak):
# ENCODER (original type definitions fixing tag/arity/field order): Commit, Datum and Redeemer types (deposit.ak:12-28)
#   datum: Datum = Constr 0 [head_id, deadline, commits], Commit = Constr 0 [OutputReference, preSerializedOutput] (deposit.ak:12-23)
#   redeemer: Redeemer = Claim Constr 0 [] | Recover(Int) Constr 1 [I n] (deposit.ak:25-28)
#   (an integer datum, an absent datum and a tag-2 redeemer ride the negative rows)
# WIRE-DATUM: Constr(tags=0;arity=3) | int | none @ deposit.ak:19-23
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..1) @ deposit.ak:25-28
#   row 1: deposit.ak:67-71 (claim honest: upper bound 1000, head input redeemer Increment names this deposit: both ACCEPT)
#   row 2: deposit.ak:170-175 (claim: upper bound 500 before the deadline: both ACCEPT)
#   row 3: deposit.ak:170-175 (claim: open upper bound at the deadline, closure not read: both ACCEPT)
#   row 4: deposit.ak:136 (claim: IncrementRedeemer with exactly three fields: both ACCEPT)
#   row 5: deposit.ak:86-91 (claim: head input is not the first input: both ACCEPT)
#   row 6: deposit.ak:86-91 (claim: an input with two head tokens is skipped, the next one is the head: both ACCEPT)
#   row 7: deposit.ak:98-103 (claim: other redeemer entries ignored: both ACCEPT)
#   row 8: deposit.ak:170-175 (claim: upper bound 1001 after the deadline: both REJECT)
#   row 9: deposit.ak:172-173 (claim: unbounded upper bound: both REJECT)
#   row 10: deposit.ak:172-173 (claim: negative-infinity upper bound: both REJECT)
#   row 11: deposit.ak:86-95 (claim: no input holds a head token: both REJECT)
#   row 12: deposit.ak:86-91 (claim: head token under another policy: both REJECT)
#   row 13: deposit.ak:86-91 (claim: only head input holds two tokens: both REJECT)
#   row 14: deposit.ak:98-103 (claim: head input has no redeemer: both REJECT)
#   row 15: deposit.ak:98-103 (claim: head redeemer keyed by a Mint purpose: both REJECT)
#   row 16: deposit.ak:118-120 (claim: head redeemer tag 1 is not Increment: both REJECT)
#   row 17: deposit.ak:135-138 (claim: Increment names another deposit: both REJECT)
#   row 18: deposit.ak:137-138 (claim: Increment names the same tx id, output index 1: both REJECT)
#   row 19: deposit.ak:135 (claim: Increment wraps two fields: both REJECT)
#   row 20: deposit.ak:136 (claim: IncrementRedeemer has two fields: both REJECT)
#   row 21: deposit.ak:137 (claim: claimed field is an integer: both REJECT)
#   row 22: deposit.ak:86-91 (claim: first head input has no redeemer, a second head input has: both REJECT)
#   row 23: deposit.ak:189-198 (recover honest: two commits, first two outputs: both ACCEPT)
#   row 24: deposit.ak:206-210 (recover: commits listed in descending reference order: both ACCEPT)
#   row 25: deposit.ak:207-209 (recover: output index breaks a tx id tie: both ACCEPT)
#   row 26: deposit.ak:206-210 (recover: three commits sorted by reference: both ACCEPT)
#   row 27: deposit.ak:189 (recover: n = 1 ignores the extra outputs: both ACCEPT)
#   row 28: deposit.ak:189 (recover: n beyond the outputs takes all: both ACCEPT)
#   row 29: deposit.ak:189-198 (recover: n = 0, no commits, empty hashes equal: both ACCEPT)
#   row 30: deposit.ak:189 (recover: negative n takes nothing: both ACCEPT)
#   row 31: deposit.ak:211-213 (recover: one commit carrying two output encodings: both ACCEPT)
#   row 32: deposit.ak:206-210 (recover: equal references, later list element first: both ACCEPT)
#   row 33: deposit.ak:160-167 (recover: inputs at other credentials do not count: both ACCEPT)
#   row 34: deposit.ak:177-182 (recover: validity upper bound is ignored: both ACCEPT)
#   row 35: deposit.ak:177-182 (recover: lower bound at the deadline: both REJECT)
#   row 36: deposit.ak:179-181 (recover: unbounded lower bound: both REJECT)
#   row 37: deposit.ak:179-181 (recover: positive-infinity lower bound: both REJECT)
#   row 38: deposit.ak:160-167 (recover: second input at the deposit credential: both REJECT)
#   row 39: deposit.ak:160-167 (recover: second input at the credential with a stake part: both REJECT)
#   row 40: deposit.ak:206-210 (recover: outputs in datum order, not sorted order: both REJECT)
#   row 41: deposit.ak:206-210 (recover: equal references, outputs in list order: both REJECT)
#   row 42: deposit.ak:189-198 (recover: first output differs by one lovelace: both REJECT)
#   row 43: deposit.ak:189-198 (recover: output at another address: both REJECT)
#   row 44: deposit.ak:189-198 (recover: two commits but n = 1: both REJECT)
#   row 45: deposit.ak:189-198 (recover: one commit but n = 2: both REJECT)
#   row 46: deposit.ak:189-198 (recover: a commit but no outputs: both REJECT)
#   row 47: deposit.ak:211-213 (recover: swapped chunk order inside one commit: both REJECT)
#   row 48: deposit.ak:161-162 (recover: the own input is missing: both REJECT)
#   row 49: deposit.ak:65 (no datum: both REJECT)
#   row 50: deposit.ak:19-23 (integer datum: both REJECT)
#   row 51: deposit.ak:25-28 (redeemer tag 2: both REJECT)
#   row 52: deposit.ak:80-82 (minting purpose: both REJECT)
#   row 53: deposit.ak:80-82 (rewarding purpose: both REJECT)
#   row 54: deposit.ak:211-213 (recover: commit boundary splits an output encoding at a zero byte: both ACCEPT)
#   row 55: deposit.ak:211-213 (recover: a commit with empty bytes, n = 0: both ACCEPT)
#   row 56: deposit.ak:207-209 (recover: a tx id that is a prefix of another sorts first: both ACCEPT)
#   row 57: deposit.ak:207-209 (recover: prefix tx id listed after its extension in the outputs: both REJECT)
#   row 58: deposit.ak:207-209 (recover: tx ids of 32 bytes differing in the last byte: both ACCEPT)
#   row 59: deposit.ak:207-209 (recover: tx id with a leading zero byte sorts before a one-byte id: both ACCEPT)
"""Battery CU-125-hydra-on-chain-scripts (FAITHFUL).

Oracle: pinned deposit.ak @ 59737ae5. Every row verdict is read from the
original (cites in the header), never from the artifact.
"""
import os
import re
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-125-hydra-on-chain-scripts"
TAG = "cu125"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "deposit.ak"


# ---- CBOR serialiseData of a shell-DATA tree (Plutus Data CBOR) ----------
def _toks(s):
    return re.findall(r"Constr|List|Map|I|B|-?\d+|#[0-9a-f]*|[\[\](),]", s)


def _parse(ts):
    t = ts.pop(0)
    if t == "Constr":
        n = int(ts.pop(0))
        return ("C", n, _items(ts))
    if t == "List":
        return ("L", _items(ts))
    if t == "Map":
        ts.pop(0)
        ps = []
        while ts[0] != "]":
            ts.pop(0)
            k = _parse(ts)
            ts.pop(0)
            v = _parse(ts)
            ts.pop(0)
            if ts[0] == ",":
                ts.pop(0)
            ps.append((k, v))
        ts.pop(0)
        return ("M", ps)
    if t == "I":
        return ("I", int(ts.pop(0)))
    if t == "B":
        return ("B", bytes.fromhex(ts.pop(0)[1:]))
    raise ValueError(t)


def _items(ts):
    ts.pop(0)
    out = []
    while ts[0] != "]":
        out.append(_parse(ts))
        if ts[0] == ",":
            ts.pop(0)
    ts.pop(0)
    return out


def _hdr(major, n):
    if n < 24:
        return bytes([major << 5 | n])
    for ai, w in ((24, 1), (25, 2), (26, 4), (27, 8)):
        if n < 1 << (8 * w):
            return bytes([major << 5 | ai]) + n.to_bytes(w, "big")
    raise ValueError(n)


def _cbor(d):
    k = d[0]
    if k == "I":
        n = d[1]
        return _hdr(0, n) if n >= 0 else _hdr(1, -1 - n)
    if k == "B":
        b = d[1]
        if len(b) <= 64:
            return _hdr(2, len(b)) + b
        return b"\x5f" + b"".join(_hdr(2, len(b[i:i + 64])) + b[i:i + 64] for i in range(0, len(b), 64)) + b"\xff"
    if k == "L":
        return b"\x80" if not d[1] else b"\x9f" + b"".join(_cbor(x) for x in d[1]) + b"\xff"
    if k == "M":
        return _hdr(5, len(d[1])) + b"".join(_cbor(a) + _cbor(b) for a, b in d[1])
    if k == "C":
        assert 0 <= d[1] <= 6
        tag = _hdr(6, 121 + d[1])
        return tag + (b"\x80" if not d[2] else b"\x9f" + b"".join(_cbor(x) for x in d[2]) + b"\xff")
    raise ValueError(k)


def ser(shell):
    """serialiseData bytes of a shell-DATA string."""
    return _cbor(_parse(_toks(shell)))


# ---- fixtures ------------------------------------------------------------
HID = "44" * 28            # head_id (policy)
HEAD_TN = "4879647261486561645632"   # util.ak:3 "HydraHeadV2"
DEP_H = "5c" * 28          # deposit script hash
OTH_H = "66" * 28
OWNTX = "aa" * 32
HEADTX = "bb" * 32
FEETX = "cc" * 32
SIGB = "5e" * 64
DL = 1000
CLAIM = "Constr 0 []"


def RECOVER(n):
    return "Constr 1 [I %d]" % n


def datum(commits=(), deadline=DL, head=HID):
    return "Constr 0 [B #%s, I %d, List [%s]]" % (head, deadline, ", ".join(commits))


def commit(txid_hex, idx, pre_bytes):
    return "Constr 0 [Constr 0 [B #%s, I %d], B #%s]" % (txid_hex, idx, pre_bytes.hex())


def addr_script(h, stake=None):
    st = "Constr 1 []" if stake is None else "Constr 0 [Constr 0 [Constr 0 [B #%s]]]" % stake
    return "Constr 0 [Constr 1 [B #%s], %s]" % (h, st)


def dep_out(dat, stake=None):
    return "Constr 0 [%s, %s, Constr 2 [%s], Constr 1 []]" % (addr_script(DEP_H, stake), value({("", ""): 5000000}), dat)


def head_out(qty=1, policy=HID):
    return "Constr 0 [%s, %s, Constr 2 [Constr 0 []], Constr 1 []]" % (
        addr_script("88" * 28), value({("", ""): 20000000, (policy, HEAD_TN): qty}))


OWN_REF = "Constr 0 [B #%s, I 0]" % OWNTX


def inc_inner(claimed=OWN_REF, n=4):
    fs = ["B #%s" % SIGB, "I 7", claimed, "B #%s" % ("00" * 32)][:n]
    return "Constr 0 [%s]" % ", ".join(fs)


def inc(claimed=OWN_REF, n=4):
    return "Constr 0 [%s]" % inc_inner(claimed, n)


def spend_key(txid, idx=0):
    return "Constr 1 [Constr 0 [B #%s, I %d]]" % (txid, idx)


def ctxr(inputs, outputs, validity, redeemers, redeemer, purpose, txid="77" * 32):
    return ("(con data (Constr 0 [Constr 0 [List [%s], List [], List [%s], I 0, Map [], List [], Map [], "
            "%s, List [], Map [%s], Map [], B #%s, Map [], List [], Constr 1 [], Constr 1 []], %s, %s]))"
            % (", ".join(inputs), ", ".join(outputs), validity,
               ", ".join("(%s, %s)" % kv for kv in redeemers), txid, redeemer, purpose))


def row(inputs, outputs, validity, redeemers, redeemer, dat, purpose=None):
    p = purpose if purpose is not None else spend(OWNTX, 0, dat)
    return (ctxr(inputs, outputs, validity, redeemers, redeemer, p), dat, redeemer)


FEE_IN = txin(FEETX, 0, txout("11" * 28, 9000000))


def own_in(dat):
    return txin(OWNTX, 0, dep_out(dat))


def head_in(qty=1, policy=HID, tx=HEADTX):
    return txin(tx, 0, head_out(qty, policy))


def claim(upper=(fin(1000), True), inputs=None, redeemers=None, dat=None, redeemer=CLAIM):
    d = dat if dat is not None else datum()
    ins = inputs if inputs is not None else [own_in(d), head_in(), FEE_IN]
    rs = redeemers if redeemers is not None else [(spend_key(HEADTX), inc())]
    hi = POSINF_V if upper is None else upper[0]
    return row(ins, [], rngv(NEGINF, True, hi, True if upper is None else upper[1]), rs, redeemer, d)


O1 = txout("11" * 28, 2000000)
O2 = txout("12" * 28, 3000000, {(HID, "54"): 5}, datum="Constr 2 [I 42]")
O3 = txout("11" * 28, 1500000, datum="Constr 1 [B #%s]" % ("7a" * 32))
S1, S2, S3 = ser(O1), ser(O2), ser(O3)
T1, T2 = "01" * 32, "02" * 32


def rec(n, commits, outputs, lower=(fin(1001), True), upper=None, inputs=None, dat=None, redeemer=None):
    d = dat if dat is not None else datum(commits)
    ins = inputs if inputs is not None else [own_in(d), FEE_IN]
    lo = lower[0]
    hi = POSINF_V if upper is None else upper
    return row(ins, outputs, rngv(lo, lower[1], hi, True), [], redeemer if redeemer is not None else RECOVER(n), d)


rows = []


def add(name, orig, fed, cite):
    rows.append((name, orig, orig, fed, cite))


A, R = "accept", "reject"
add("acc-claim-honest", A, claim(), ORIG + ":67-71")
add("acc-claim-upper-bound-before-deadline", A, claim((fin(500), True)), ORIG + ":170-175")
add("acc-claim-upper-bound-open-at-deadline", A, claim((fin(1000), False)), ORIG + ":170-175")
add("acc-claim-three-field-increment-redeemer", A, claim(redeemers=[(spend_key(HEADTX), inc(n=3))]), ORIG + ":136")
add("acc-claim-head-input-not-first", A, claim(inputs=[FEE_IN, own_in(datum()), head_in()]), ORIG + ":86-91")
add("acc-claim-head-token-quantity-two-skipped", A,
    claim(inputs=[own_in(datum()), head_in(2, tx="dd" * 32), head_in(), FEE_IN]), ORIG + ":86-91")
add("acc-claim-other-redeemers-ignored", A,
    claim(redeemers=[(spend_key(FEETX), "Constr 5 []"), ("Constr 0 [B #%s]" % HID, "Constr 0 []"),
                     (spend_key(HEADTX), inc())]), ORIG + ":98-103")
add("rej-claim-after-deadline", R, claim((fin(1001), True)), ORIG + ":170-175")
add("rej-claim-no-upper-bound", R, claim(None), ORIG + ":172-173")
add("rej-claim-neg-inf-upper-bound", R,
    row([own_in(datum()), head_in(), FEE_IN], [], rngv(NEGINF, True, NEGINF, True),
        [(spend_key(HEADTX), inc())], CLAIM, datum()), ORIG + ":172-173")
add("rej-claim-no-head-input", R, claim(inputs=[own_in(datum()), FEE_IN], redeemers=[]), ORIG + ":86-95")
add("rej-claim-head-token-wrong-policy", R,
    claim(inputs=[own_in(datum()), head_in(1, "99" * 28), FEE_IN]), ORIG + ":86-91")
add("rej-claim-head-token-quantity-two-only", R,
    claim(inputs=[own_in(datum()), head_in(2), FEE_IN]), ORIG + ":86-91")
add("rej-claim-no-head-redeemer", R, claim(redeemers=[]), ORIG + ":98-103")
add("rej-claim-head-redeemer-under-other-purpose", R,
    claim(redeemers=[("Constr 0 [B #%s]" % HID, inc())]), ORIG + ":98-103")
add("rej-claim-head-redeemer-not-increment", R,
    claim(redeemers=[(spend_key(HEADTX), "Constr 1 [%s]" % inc_inner())]), ORIG + ":118-120")
add("rej-claim-increment-claims-other-deposit", R,
    claim(redeemers=[(spend_key(HEADTX), inc("Constr 0 [B #%s, I 0]" % ("ee" * 32)))]), ORIG + ":135-138")
add("rej-claim-increment-claims-other-index", R,
    claim(redeemers=[(spend_key(HEADTX), inc("Constr 0 [B #%s, I 1]" % OWNTX))]), ORIG + ":137-138")
add("rej-claim-increment-two-payload-fields", R,
    claim(redeemers=[(spend_key(HEADTX), "Constr 0 [%s, I 1]" % inc_inner())]), ORIG + ":135")
add("rej-claim-increment-too-few-fields", R,
    claim(redeemers=[(spend_key(HEADTX), inc(n=2))]), ORIG + ":136")
add("rej-claim-increment-claim-not-an-outref", R,
    claim(redeemers=[(spend_key(HEADTX), inc("I 3"))]), ORIG + ":137")
add("rej-claim-first-head-input-has-no-redeemer", R,
    claim(inputs=[own_in(datum()), head_in(), head_in(tx="dd" * 32), FEE_IN],
          redeemers=[(spend_key("dd" * 32), inc())]), ORIG + ":86-91")

c1 = commit(T1, 0, S1)
c2 = commit(T2, 0, S2)
add("acc-recover-honest", A, rec(2, [c1, c2], [O1, O2]), ORIG + ":189-198")
add("acc-recover-commits-sorted-by-reference", A, rec(2, [c2, c1], [O1, O2]), ORIG + ":206-210")
add("acc-recover-index-breaks-txid-tie", A,
    rec(2, [commit(T1, 1, S2), commit(T1, 0, S1)], [O1, O2]), ORIG + ":207-209")
add("acc-recover-three-commits", A,
    rec(3, [c2, c1, commit(T1, 1, S3)], [O1, O3, O2]), ORIG + ":206-210")
add("acc-recover-extra-outputs-ignored", A, rec(1, [c1], [O1, O2]), ORIG + ":189")
add("acc-recover-n-exceeds-outputs", A, rec(5, [c1, c2], [O1, O2]), ORIG + ":189")
add("acc-recover-nothing-to-recover", A, rec(0, [], []), ORIG + ":189-198")
add("acc-recover-negative-n-takes-nothing", A, rec(-2, [], [O1]), ORIG + ":189")
add("acc-recover-one-commit-two-outputs", A, rec(2, [commit(T1, 0, S1 + S2)], [O1, O2]), ORIG + ":211-213")
add("acc-recover-duplicate-references-later-first", A,
    rec(2, [commit(T1, 0, S1), commit(T1, 0, S2)], [O2, O1]), ORIG + ":206-210")
far_in = txin("a3" * 32, 0, "Constr 0 [%s, %s, Constr 0 [], Constr 1 []]" % (addr_script(OTH_H, "77" * 28), value({("", ""): 4000000})))
add("acc-recover-staked-foreign-input-other-credential", A,
    rec(1, [c1], [O1], inputs=[own_in(datum([c1])), far_in, FEE_IN]), ORIG + ":160-167")
add("acc-recover-validity-upper-bound-ignored", A, rec(2, [c1, c2], [O1, O2], upper=fin(500)), ORIG + ":177-182")
add("rej-recover-at-deadline", R, rec(2, [c1, c2], [O1, O2], lower=(fin(1000), True)), ORIG + ":177-182")
add("rej-recover-no-lower-bound", R, rec(2, [c1, c2], [O1, O2], lower=(NEGINF, True)), ORIG + ":179-181")
add("rej-recover-pos-inf-lower-bound", R, rec(2, [c1, c2], [O1, O2], lower=(POSINF_V, True)), ORIG + ":179-181")
d_one = datum([c1])
add("rej-recover-second-deposit-same-credential", R,
    rec(1, [c1], [O1], inputs=[own_in(d_one), txin("a2" * 32, 0, dep_out(d_one)), FEE_IN], dat=d_one), ORIG + ":160-167")
add("rej-recover-second-deposit-with-stake-part", R,
    rec(1, [c1], [O1], inputs=[own_in(d_one), txin("a2" * 32, 0, dep_out(d_one, stake="66" * 28)), FEE_IN], dat=d_one),
    ORIG + ":160-167")
add("rej-recover-outputs-in-datum-order", R, rec(2, [c1, c2], [O2, O1]), ORIG + ":206-210")
add("rej-recover-duplicate-references-wrong-tie-order", R,
    rec(2, [commit(T1, 0, S1), commit(T1, 0, S2)], [O1, O2]), ORIG + ":206-210")
O1b = txout("11" * 28, 2000001)
add("rej-recover-output-differs", R, rec(1, [c1], [O1b]), ORIG + ":189-198")
O1c = txout("13" * 28, 2000000)
add("rej-recover-output-address-differs", R, rec(1, [c1], [O1c]), ORIG + ":189-198")
add("rej-recover-too-few-outputs", R, rec(1, [c1, c2], [O1, O2]), ORIG + ":189-198")
add("rej-recover-extra-output-in-n", R, rec(2, [c1], [O1, O2]), ORIG + ":189-198")
add("rej-recover-no-outputs", R, rec(1, [c1], []), ORIG + ":189-198")
add("rej-recover-order-of-chunks-matters", R, rec(2, [commit(T1, 0, S2 + S1)], [O1, O2]), ORIG + ":211-213")
add("rej-recover-own-input-missing", R, rec(1, [c1], [O1], inputs=[FEE_IN]), ORIG + ":161-162")
add("rej-no-datum", R, (ctxr([own_in(datum()), head_in(), FEE_IN], [], rngv(NEGINF, True, fin(1000), True),
                             [(spend_key(HEADTX), inc())], CLAIM, spend(OWNTX, 0, None)), None, CLAIM), ORIG + ":65")
add("rej-datum-malformed", R, claim(dat="I 5"), ORIG + ":19-23")
add("rej-redeemer-unknown-constructor", R, claim(redeemer="Constr 2 []"), ORIG + ":25-28")
add("rej-purpose-minting", R,
    (ctxr([own_in(datum()), head_in(), FEE_IN], [], rngv(NEGINF, True, fin(1000), True),
          [(spend_key(HEADTX), inc())], CLAIM, "Constr 0 [B #%s]" % HID), datum(), CLAIM), ORIG + ":80-82")
add("rej-purpose-rewarding", R,
    (ctxr([own_in(datum()), head_in(), FEE_IN], [], rngv(NEGINF, True, fin(1000), True),
          [(spend_key(HEADTX), inc())], CLAIM, "Constr 2 [Constr 0 [B #%s]]" % HID), datum(), CLAIM), ORIG + ":80-82")

# Extra rows exercising the artifact's concatenation and ordering corners.
# The boundary inside S2 is placed before its first zero byte after offset 1.
zi = S2.index(b"\x00", 1)
add("acc-recover-commit-boundary-splits-at-zero-byte", A,
    rec(1, [commit(T1, 0, S2[:zi]), commit(T2, 0, S2[zi:])], [O2]), ORIG + ":211-213")
add("acc-recover-empty-commit-bytes-nothing-taken", A, rec(0, [commit(T1, 0, b"")], [O1]), ORIG + ":211-213")
P1, P2 = "01", "0100"
add("acc-recover-prefix-txid-sorts-first", A,
    rec(2, [commit(P2, 0, S2), commit(P1, 0, S1)], [O1, O2]), ORIG + ":207-209")
add("rej-recover-prefix-txid-listed-after-extension", R,
    rec(2, [commit(P2, 0, S2), commit(P1, 0, S1)], [O2, O1]), ORIG + ":207-209")
LA, LB = "11" * 31 + "01", "11" * 31 + "02"
add("acc-recover-last-byte-differs", A,
    rec(2, [commit(LB, 0, S2), commit(LA, 0, S1)], [O1, O2]), ORIG + ":207-209")
add("acc-recover-leading-zero-byte-txid-before-one-byte-id", A,
    rec(2, [commit("01", 0, S2), commit("0001", 0, S1)], [O1, O2]), ORIG + ":207-209")

if __name__ == "__main__":
    br = [(n, "accept" if o == A else "reject", "accept" if a == A else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
