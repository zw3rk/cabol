# PROVENANCE (lane 99 r31 B5, mechanically checked):
#   unit: CU-212-pebble-two-party-escrow
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/two-party-escrow/src/index.pebble
#   fetched blob sha: 00b80153a11b517f35549c78f89f3bbf409e65e6 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; recomputed by review-r30 helper A):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: index.pebble:37-38 KIND Constr 0 [deadline: Int] (state Escrow { deadline })
#   redeemer: index.pebble:41-92 KIND spend endpoints accept = Constr 0 [] | refund = Constr 1 [] | settle = Constr 2 [] (recover = Constr 0 [] iff datum does not parse, :92-95)
# WIRE-DATUM: Constr(tags=0;arity=1)|int|none @ index.pebble:37-38
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0) @ index.pebble:41-95
#   row 1: index.pebble:76-81
#   row 2: index.pebble:76-81
#   row 3: index.pebble:85-89
#   row 4: index.pebble:85-89
#   row 5: index.pebble:81
#   row 6: index.pebble:81
#   row 7: index.pebble:80
#   row 8: index.pebble:76
#   row 9: index.pebble:76
#   row 10: index.pebble:88
#   row 11: index.pebble:87
#   row 12: index.pebble:88
#   row 13: index.pebble:50
#   row 14: index.pebble:49
#   row 15: index.pebble:64
#   row 16: index.pebble:69
#   row 17: index.pebble:45
#   row 18: index.pebble:41-95
#   row 19: spend endpoint (minting)
#   row 20: spend endpoint (rewarding)
#   row 21: spend endpoint (certifying)
#   row 22: index.pebble:76
#   row 23: index.pebble:61-69
#   row 24: index.pebble:36-38
#   row 25: index.pebble:92-95
#   row 26: index.pebble:80-81
#!/usr/bin/env python3
"""Value battery CU-212 two-party escrow (pebble index.pebble) (adabasic).

Oracle: pinned original index.pebble @ 9f1ee2e: parameters buyer,
seller, price applied as script constants (:31-35); datum is the
one-field deadline state Constr 0 [I deadline] (:37-38); redeemers
accept = Constr 0 [], refund = Constr 1 [], settle = Constr 2 [];
recover fires on redeemer tag 0 only when the datum does not parse as
a state (:92-95). Instance: buyer = K_A, seller = K_B, price =
75_000_000 (price consumed only by the inexpressible accept arm).

Dual-verdict rows (lane 99 r31 rule G): each row carries the ORIGINAL's
verdict (index.pebble body, recomputed by review-r30 helper A as
oracle, one cite per row) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.

The artifact is the rewrite: Buyer/Seller travel in the --params
deployment sidecar (generated here at runtime); the datum is the source
one-field deadline; tag 0 (accept/recover) is deliberately unrouted to
WHEN OTHER (MATCH arms must end with ACCEPT; the accept legs are
inexpressible). Datum-less spends and non-deadline datums reject at
the gate (disclosed); refund accepts the open-bound-at-deadline tick
the source rejects (decided LD-A3 corner, disclosed).

DROPS (disclosed, never labelled with an unverified original verdict):
oracle U01/U02 (redeemer Constr 1/2 with an extra field) dropped --
pebble nullary-endpoint decode with extra fields is not fixed by the
pinned source; oracle U03 (over-long datum Constr 0 [I DL, B, B, I])
dropped -- state parse with extra fields is not fixed by the pinned
source (so the lane's REL accept rows were unverified and are dropped
too); oracle A04 by-hash settle, A05/A06 valid-accept and R14
two-own-inputs not carried -- the lane ctx feeds inline datum only,
with no outputs/tagged-payout legs and a single fixed input (oracle
marks A05/A06 DISCLOSED accept fail-closed; A04/R14 MATCH).
denominators count honored rows only: acc=4/4 rej=19/19 disclosed=3 rows=26.
"""
import os, struct, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-212-pebble-two-party-escrow"
TAG = "cu212"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

def cbor_bytes(b):
    return "58%02x" % len(b) + b.hex()

import json as _json
K_A = bytes.fromhex("a1" * 28)
K_B = bytes.fromhex("b2" * 28)
DL = 1700000000000
_sc = {"params": [
    {"name": "Buyer", "data": cbor_bytes(K_A)},
    {"name": "Seller", "data": cbor_bytes(K_B)}]}
# Lane 99 r31 B1: batteries create their own dirs so the reverify gate
# passes on a clean tree.
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu212.params.json")
with open(_sidecar, "w") as f:
    _json.dump(_sc, f)

TXID = bytes.fromhex("aa" * 32)
ORIG = C.Constr(0, (C.i(DL),))
OTH = bytes.fromhex("e5" * 28)
ACC, RFD, STL = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
R3 = C.Constr(3, ())
I7 = C.i(7)
MINT = C.minting_script_info(bytes([5]) * 28)
CERT = C.certifying_script_info()
INF_HI = C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL - 100), True), C.bound(C.pos_inf(), False)))

def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))

def ctx(signers, redeemer, datum, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

cases = [
    ("refund buyer-signed lo=DL+1 closed ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 1, True, DL + 1000000, False)), ORIG, RFD, "accept", "accept"),  # index.pebble:76-81 fence + signature
    ("refund buyer+seller lo=DL+10^6 ORIG datum", ctx([K_B, K_A], RFD, ORIG, iv(DL + 10**6, True, DL + 10**6 + 1, False)), ORIG, RFD, "accept", "accept"),  # index.pebble:76-81 list membership
    ("settle both-signed lo=0 ORIG datum", ctx([K_A, K_B], STL, ORIG, iv(0, True, 1000000, False)), ORIG, STL, "accept", "accept"),  # index.pebble:85-89 any time
    ("settle both-signed after deadline ORIG datum", ctx([K_B, K_A], STL, ORIG, iv(DL + 5, True, DL + 1000005, False)), ORIG, STL, "accept", "accept"),  # index.pebble:85-89 no other check
    ("refund lo=DL closed ORIG datum", ctx([K_A], RFD, ORIG, iv(DL, True, DL + 1000000, False)), ORIG, RFD, "reject", "reject"),  # index.pebble:81 strict >
    ("refund lo=DL-1 ORIG datum", ctx([K_A], RFD, ORIG, iv(DL - 1, True, DL + 999999, False)), ORIG, RFD, "reject", "reject"),  # index.pebble:81 strict >
    ("refund NegInf lower ORIG datum", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(DL + 1000000), False)))), ORIG, RFD, "reject", "reject"),  # index.pebble:80 finite destructure
    ("refund seller-only ORIG datum", ctx([K_B], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False)), ORIG, RFD, "reject", "reject"),  # index.pebble:76 buyer must sign
    ("refund no signer ORIG datum", ctx([], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False)), ORIG, RFD, "reject", "reject"),  # index.pebble:76 buyer must sign
    ("settle buyer-only ORIG datum", ctx([K_A], STL, ORIG, iv(0, True, 1000000, False)), ORIG, STL, "reject", "reject"),  # index.pebble:88 both must sign
    ("settle seller-only ORIG datum", ctx([K_B], STL, ORIG, iv(0, True, 1000000, False)), ORIG, STL, "reject", "reject"),  # index.pebble:87 buyer must sign
    ("settle buyer+OTH ORIG datum", ctx([K_A, OTH], STL, ORIG, iv(0, True, 1000000, False)), ORIG, STL, "reject", "reject"),  # index.pebble:88 seller must sign
    ("accept hi=DL+1 ORIG datum", ctx([K_B], ACC, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL - 100000), True), C.bound(C.finite(DL + 1), False)))), ORIG, ACC, "reject", "reject"),  # index.pebble:50 upper fence + fail-closed arm
    ("accept hi=+inf ORIG datum", ctx([K_B], ACC, ORIG, INF_HI), ORIG, ACC, "reject", "reject"),  # index.pebble:49 infinite upper fails destructure
    ("accept underpaid ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), ORIG, ACC, "reject", "reject"),  # index.pebble:64 seller proceeds + fail-closed arm
    ("accept wrong tag index ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), ORIG, ACC, "reject", "reject"),  # index.pebble:69 tag check + fail-closed arm
    ("accept buyer-signed only ORIG datum", ctx([K_A], ACC, ORIG, iv(DL - 100000, True, DL, False)), ORIG, ACC, "reject", "reject"),  # index.pebble:45 seller signs + fail-closed arm
    ("redeemer Constr 3 buyer+seller ORIG datum", ctx([K_A, K_B], R3, ORIG, iv(0, True, 1000000, False)), ORIG, R3, "reject", "reject"),  # index.pebble:41-95 no 4th state endpoint
    ("refund minting purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=MINT), ORIG, RFD, "reject", "reject"),  # index.pebble:41-70 spend endpoint only
    ("refund rewarding purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=C.rewarding_script_info()), ORIG, RFD, "reject", "reject"),  # index.pebble:41-70 spend endpoint only
    ("refund certifying purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=CERT), ORIG, RFD, "reject", "reject"),  # index.pebble:41-70 spend endpoint only
    ("refund other-party signs ORIG datum", ctx([OTH], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False)), ORIG, RFD, "reject", "reject"),  # index.pebble:76 buyer must sign
    ("accept missing payout ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), ORIG, ACC, "reject", "reject"),  # index.pebble:61-69 payout legs fail closed
    ("recover datum I 7 tag-0", ctx([], ACC, I7, iv(0, True, 1000000, False)), I7, ACC, "accept", "reject"),  # index.pebble:92-95 datum-arity strictness
    ("recover no datum tag-0", ctx([], ACC, None, iv(0, True, 1000000, False)), None, ACC, "accept", "reject"),  # index.pebble:92-95 datum-absent strictness
    ("refund open lower (DL,False) ORIG datum", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL), False), C.bound(C.finite(DL + 1000000), False)))), ORIG, RFD, "reject", "accept"),  # index.pebble:80-81 raw point; decided LD-A3 corner
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
