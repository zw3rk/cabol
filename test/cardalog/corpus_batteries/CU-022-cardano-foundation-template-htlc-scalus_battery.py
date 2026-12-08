# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-022-cardano-foundation-template-htlc-scalus):
#   unit: CU-022-cardano-foundation-template-htlc-scalus
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : htlc/fullstack/scalus/HtlcValidator.scala
#   fetched blob sha: f405e07f44fffdf449fcfe4cfa1fd655fea08dff (origin: github; bytes fetched at the pinned commit)
#   source sha256: a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised (committer/receiver/image/timeout ride the
# datum config, declared by the artifact's own `:- data` types).
# SOURCE COPY: repo artifact (open-world: Timeout leg via tx_validity raw
# lower bound, finite(0) sentinel; Reveal leg via raw finite upper bound
# plus receiver signature plus sha3_256 preimage check).
# WIRE SHAPE (verified row-by-row against the fetched original HtlcValidator.scala):
# WIRE-DATUM: Constr(tags=0;arity=4) @ HtlcValidator.scala:14-19 | none @ HtlcValidator.scala:54
#   (rows 10/11 negative controls: malformed Config-envelope datum
#   (int committer) and absent datum: both REJECT;
#   envelope stays Constr 0:4 per :14-19)
# WIRE-REDEEMER: Constr(tags=0..1;arity=0..1) @ HtlcValidator.scala:55 | int @ HtlcValidator.scala:55
#   (row 15 negative control: integer redeemer: both REJECT)
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Config(committer, receiver, image, timeout) (:54)
#   redeemer: Timeout 0 / Reveal(preimage) 1 (:55, nullary/payload dispatch)
#   Timeout: committer signs (:60), validity from timeout (:56-60)
#   Reveal: receiver signs (:65), sha3_256(preimage) == image (:61-66)
# WIRE-DATUM: Constr(tags=0;arity=4) @ HtlcValidator.scala:14-19 | none @ HtlcValidator.scala:54
#   (rows 10/11 negative controls: malformed Config-envelope datum
#   (int committer) and absent datum: both REJECT;
#   envelope stays Constr 0:4 per :14-19)
# WIRE-REDEEMER: Constr(tags=0..1;arity=0..1) @ HtlcValidator.scala:55 | int @ HtlcValidator.scala:55
#   (row 15 negative control: integer redeemer: both REJECT)
#   row 1: HtlcValidator.scala:56-60 (timeout at deadline: both ACCEPT)
#   row 2: HtlcValidator.scala:56-60 (timeout after deadline: both ACCEPT)
#   row 3: HtlcValidator.scala:56-60 (timeout before deadline: both REJECT)
#   row 4: HtlcValidator.scala:60 (receiver signs timeout: both REJECT)
#   row 5: HtlcValidator.scala:55 to[Action] (payload redeemer: both REJECT)
#   row 6: HtlcValidator.scala:61-66 (reveal valid: both ACCEPT)
#   row 18: HtlcValidator.scala:61-66 (reveal, wrong preimage: both REJECT)
#   row 19: HtlcValidator.scala:61 (reveal, closed upper past timeout: both REJECT)
#   row 7: HtlcValidator.scala:65 (reveal committer signs: both REJECT)
#   row 8: HtlcValidator.scala:57 finite(0) (infinite lower: both REJECT)
#   row 9: HtlcValidator.scala:57 finite(0)=0 (sentinel timeout<=0: both ACCEPT)
#   row 20: HtlcValidator.scala:64 (reveal, closed upper equal to timeout: both ACCEPT)
#   row 21: HtlcValidator.scala:64 (reveal, open upper one past timeout: both REJECT)
#   row 10: HtlcValidator.scala:54 (malformed datum content: both REJECT)
#   row 11: HtlcValidator.scala:54 getOrFail (no datum: both REJECT)
#   row 12: HtlcValidator.scala:40-43 (minting purpose: both REJECT)
#   row 13: HtlcValidator.scala:60 (nobody signs: both REJECT)
#   row 14: HtlcValidator.scala:Scalus PubKeyHash FromData (27-byte key: both REJECT)
#   row 15: HtlcValidator.scala:55 (integer redeemer: both REJECT)
#   row 16: HtlcValidator.scala:57 raw bound (open lower timeout-1: both REJECT)
#   row 17: HtlcValidator.scala:57 raw bound (open lower at timeout: both ACCEPT)
"""Battery CU-022-cardano-foundation-template-htlc-scalus (FAITHFUL).

Oracle: pinned original HtlcValidator.scala @ cbc86fc5. Timeout
(:56-60) reads tx.validRange.from.finite(0) and requires timeout <= that
endpoint. Reveal (:61-66) reads tx.validRange.to.finiteOrFail and requires
validTo <= timeout, the receiver signature, and sha3_256(preimage) == image.
Both comparisons use the raw finite endpoint; the closure flag is unread.
21 rows, dflt/-O1 agree, no disclosed difference.
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-022-cardano-foundation-template-htlc-scalus"
TAG = "cu022"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

COM = bytes.fromhex("11" * 28)
REC = bytes.fromhex("22" * 28)
IMG = hashlib.sha3_256(b"preimage-1").digest()
TXID = bytes.fromhex("73" * 32)
TIMEOUT = C.Constr(0, ())
REVEAL = lambda pre: C.Constr(1, (C.b(pre),))
PAYLOAD0 = C.Constr(0, (C.b(b"junk"),))
MINT = C.minting_script_info(bytes([5]) * 28)
PRE = b"preimage-1"


def config(com=COM, rec=REC, img=IMG, to=1000):
    return C.Constr(0, (C.b(com), C.b(rec), C.b(img), C.i(to)))


def inf_lower():
    return C.Constr(C.INTERVAL_TAG,
                    (C.bound(C.Constr(C.NEG_INF_TAG, ()), False),
                     C.bound(C.pos_inf(), True)))


def open_lower(t):
    return C.Constr(C.INTERVAL_TAG,
                    (C.bound(C.finite(t), False),
                     C.bound(C.pos_inf(), True)))


def closed_both(lo, hi):
    return C.Constr(C.INTERVAL_TAG,
                    (C.bound(C.finite(lo), True),
                     C.bound(C.finite(hi), True)))


def open_upper(lo, hi):
    return C.Constr(C.INTERVAL_TAG,
                    (C.bound(C.finite(lo), True),
                     C.bound(C.finite(hi), False)))


def ctx(signers, datum, redeemer, validity=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, COM, 5_000_000)],
                     signatories=list(signers),
                     validity=validity if validity is not None else C.interval_closed_from(0))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    # (name, data, datum, redeemer, orig, art, cite)
    ("timeout at deadline, committer signs",
     ctx([COM], config(), TIMEOUT, validity=C.interval_closed_from(1000)), config(), TIMEOUT,
     "accept", "accept", "HtlcValidator.scala:56-60"),
    ("timeout after deadline, committer signs",
     ctx([COM], config(), TIMEOUT, validity=C.interval_closed_from(1500)), config(), TIMEOUT,
     "accept", "accept", "HtlcValidator.scala:56-60"),
    ("timeout before deadline",
     ctx([COM], config(), TIMEOUT, validity=C.interval_closed_from(999)), config(), TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:56-60"),
    ("timeout, receiver signs only",
     ctx([REC], config(), TIMEOUT, validity=C.interval_closed_from(1500)), config(), TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:60"),
    ("timeout tag with payload redeemer",
     ctx([COM], config(), PAYLOAD0, validity=C.interval_closed_from(1500)), config(), PAYLOAD0,
     "reject", "reject", "HtlcValidator.scala:55 to[Action]"),
    ("reveal valid (preimage+receiver+bound)",
     ctx([REC], config(to=300), REVEAL(PRE),
         validity=C.interval_half_open(100, 200)), config(to=300), REVEAL(PRE),
     "accept", "accept", "HtlcValidator.scala:61-66"),
    ("reveal wrong preimage",
     ctx([REC], config(to=300), REVEAL(b"wrong-preimage"),
         validity=C.interval_half_open(100, 200)), config(to=300), REVEAL(b"wrong-preimage"),
     "reject", "reject", "HtlcValidator.scala:61-66 sha3_256"),
    ("reveal upper bound past timeout",
     ctx([REC], config(to=300), REVEAL(PRE),
         validity=closed_both(100, 400)), config(to=300), REVEAL(PRE),
     "reject", "reject", "HtlcValidator.scala:61 validTo"),
    ("reveal, committer signs only",
     ctx([COM], config(to=300), REVEAL(PRE),
         validity=C.interval_half_open(100, 200)), config(to=300), REVEAL(PRE),
     "reject", "reject", "HtlcValidator.scala:65"),
    ("timeout, infinite lower, timeout>0",
     ctx([COM], config(), TIMEOUT, validity=inf_lower()), config(), TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:57 finite(0)"),
    ("timeout, infinite lower, timeout<=0",
     ctx([COM], config(to=0), TIMEOUT, validity=inf_lower()), config(to=0), TIMEOUT,
     "accept", "accept", "HtlcValidator.scala:57 finite(0)=0"),
    ("malformed datum content (Config envelope, int committer)",
     ctx([COM], C.Constr(0, (C.i(0), C.b(REC), C.b(IMG), C.i(1000))), TIMEOUT,
         validity=C.interval_closed_from(1500)),
     C.Constr(0, (C.i(0), C.b(REC), C.b(IMG), C.i(1000))), TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:54"),
    ("no datum",
     ctx([COM], None, TIMEOUT, validity=C.interval_closed_from(1500)), None, TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:54 getOrFail"),
    ("minting purpose",
     ctx([COM], config(), TIMEOUT, validity=C.interval_closed_from(1500), purpose=MINT), config(), TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:40-43"),
    ("timeout, nobody signs",
     ctx([], config(), TIMEOUT, validity=C.interval_closed_from(1500)), config(), TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:60"),
    ("27-byte committer key",
     ctx([bytes.fromhex("27" * 27)],
         config(com=bytes.fromhex("27" * 27)), TIMEOUT,
         validity=C.interval_closed_from(1500)), config(com=bytes.fromhex("27" * 27)), TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:Scalus PubKeyHash FromData"),
    ("integer redeemer",
     ctx([COM], config(), C.i(0), validity=C.interval_closed_from(1500)), config(), C.i(0),
     "reject", "reject", "HtlcValidator.scala:55"),
    ("open lower bound at timeout-1 (source REJECT raw 1000 < 1001)",
     ctx([COM], config(to=1001), TIMEOUT, validity=open_lower(1000)), config(to=1001), TIMEOUT,
     "reject", "reject", "HtlcValidator.scala:57 raw bound"),
    ("open lower bound at timeout (source ACCEPT raw 1000 >= 1000)",
     ctx([COM], config(to=1000), TIMEOUT, validity=open_lower(1000)), config(to=1000), TIMEOUT,
     "accept", "accept", "HtlcValidator.scala:57 raw bound"),
    ("reveal closed upper equal to timeout",
     ctx([REC], config(to=300), REVEAL(PRE),
         validity=closed_both(100, 300)), config(to=300), REVEAL(PRE),
     "accept", "accept", "HtlcValidator.scala:64 validTo"),
    ("reveal open upper one past timeout",
     ctx([REC], config(to=300), REVEAL(PRE),
         validity=open_upper(100, 301)), config(to=300), REVEAL(PRE),
     "reject", "reject", "HtlcValidator.scala:64 validTo"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    b = d = disclosed = 0
    fails = 0
    agree = True
    for name, data, datum, redeemer, orig, art, cite in cases:
        ds, rs = B.wire_shape(datum), B.wire_shape(redeemer)
        got = {lvl: (B.run(arts[lvl], data) if arts[lvl]
                     else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
        flag = ""
        if got["dflt"] != got["o1"]:
            agree = False
            flag += " DFLT-O1-SPLIT"
        if got["dflt"] != art or got["o1"] != art:
            fails += 1
            flag += " ART-MISMATCH"
        if orig == "accept" and art == "accept":
            b += 1
        elif orig == "reject" and art == "reject":
            d += 1
        else:
            disclosed += 1
        print("ROW %s\t%s\tdatum=%s redeemer=%s original_verdict=%s "
              "artifact_verdict=%s dflt=%s o1=%s%s"
              % (TAG, name, ds, rs, orig, art, got["dflt"], got["o1"], flag),
              flush=True)
    ok = (fails == 0 and agree)
    total = len(cases)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (UNIT, "PASS" if ok else "FAIL",
                                total, b, d, disclosed, agree),
          flush=True)
    raise SystemExit(0 if ok else 1)
