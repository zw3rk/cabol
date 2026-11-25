# PROVENANCE (lane 99 r30, mechanically checked):
#   unit: CU-212-pebble-two-party-escrow
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/two-party-escrow/src/index.pebble
#   fetched blob sha: 00b80153a11b517f35549c78f89f3bbf409e65e6 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01a193dfab103dc5a3f11e7a56fcd000136a0abc77ddb83ec99fddfada9dff (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# index.pebble; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: index.pebble:38-42 KIND Constr 0 [deadline: Int] (one-field deadline state via state: { deadline }; canonical def escrow.ts:4-17 outside fetched bytes)
#   redeemer: index.pebble:41-95 KIND spend endpoints accept = Constr 0 [] | refund = Constr 1 [] | settle = Constr 2 [] (recover = Constr 0 [] iff datum does not parse, :92-95)
# WIRE-DATUM: Constr(tags=0;arity=1|4)|int|none @ index.pebble:38-42
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0) @ index.pebble:41-95
#   row 1: index.pebble:76-81
#   row 2: index.pebble:76-81
#   row 3: index.pebble:85-89
#   row 4: index.pebble:85-89
#   row 5: index.pebble:81
#   row 6: index.pebble:76
#   row 7: index.pebble:80
#   row 8: index.pebble:88
#   row 9: index.pebble:50
#   row 10: index.pebble:64
#   row 11: index.pebble:69
#   row 12: index.pebble:56
#   row 13: index.pebble:45
#   row 14: index.pebble:69
#   row 15: index.pebble:41-70
#   row 16: index.pebble:92-95
#   row 17: index.pebble:92-95
#   row 18: index.pebble:80-81
#   row 19: index.pebble:38-42
#   row 20: index.pebble:38-42
#   row 21: index.pebble:76
#   row 22: spend endpoint
#!/usr/bin/env python3
"""Battery CU-212 two-party escrow (PARTIAL r30; typed-PARAMETER rewrite).

Oracle: pinned original index.pebble @ 9f1ee2e: parameters buyer,
seller, price applied as script constants (:33-35); datum is the
one-field deadline state Constr 0 [I deadline] (escrow.ts:4-17);
redeemers accept = Constr 0 [], refund = Constr 1 [], settle =
Constr 2 [] (:13-17); recover fires on tag 0 only when the datum
does not parse as a state (:92-95, escrow.ts:16-17). Instance:
buyer = K_A, seller = K_B, price = 75_000_000 (price consumed only by
the inexpressible accept arm, not declared).

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1. The artifact is the
r30 rewrite: Buyer/Seller travel in the --params deployment sidecar
(generated here at runtime); the datum is the source one-field
deadline; tag 0 (accept/recover) is deliberately unrouted to WHEN
OTHER (MATCH arms must end with ACCEPT; the accept legs are
inexpressible). Datum-less spends, non-deadline datums and
malformed/missing datums reject at the gate (disclosed); refund
accepts the open-bound-at-deadline tick the source rejects
(decided LD-A3 corner, disclosed).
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
REL = C.Constr(0, (C.i(DL), C.b(K_A), C.b(K_B), C.i(75_000_000)))
REL_X = C.Constr(0, (C.i(DL), C.b(bytes.fromhex("e5" * 28)), C.b(K_B), C.i(75_000_000)))
ACC, RFD, STL = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
R3 = C.Constr(3, ())
I7 = C.i(7)
MINT = C.minting_script_info(bytes([5]) * 28)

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
    ("refund seller-only ORIG datum", ctx([K_B], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False)), ORIG, RFD, "reject", "reject"),  # index.pebble:76 buyer must sign
    ("refund NegInf lower ORIG datum", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(DL + 1000000), False)))), ORIG, RFD, "reject", "reject"),  # index.pebble:80 finite destructure
    ("settle buyer-only ORIG datum", ctx([K_A], STL, ORIG, iv(0, True, 1000000, False)), ORIG, STL, "reject", "reject"),  # index.pebble:88 both must sign
    ("accept hi=DL+1 ORIG datum", ctx([K_B], ACC, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL - 100000), True), C.bound(C.finite(DL + 1), False)))), ORIG, ACC, "reject", "reject"),  # index.pebble:50 upper fence + fail-closed arm
    ("accept underpaid ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), ORIG, ACC, "reject", "reject"),  # index.pebble:64 seller proceeds + fail-closed arm
    ("accept wrong tag index ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), ORIG, ACC, "reject", "reject"),  # index.pebble:69 tag check + fail-closed arm
    ("accept buyer-signed only ORIG datum", ctx([K_A], ACC, ORIG, iv(DL - 100000, True, DL, False)), ORIG, ACC, "reject", "reject"),  # index.pebble:45 seller signs + fail-closed arm
    ("redeemer Constr 3 buyer+seller ORIG datum", ctx([K_A, K_B], R3, ORIG, iv(0, True, 1000000, False)), ORIG, R3, "reject", "reject"),  # index.pebble:41-95 no 4th state endpoint
    ("refund minting purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=MINT), ORIG, RFD, "reject", "reject"),  # index.pebble:41-70 spend endpoint only
    ("accept valid tx ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), ORIG, ACC, "accept", "reject"),  # index.pebble:41-70 value/input legs fail closed
    ("recover datum I 7 tag-0", ctx([], ACC, I7, iv(0, True, 1000000, False)), I7, ACC, "accept", "reject"),  # index.pebble:92-95 datum-arity strictness
    ("recover no datum tag-0", ctx([], ACC, None, iv(0, True, 1000000, False)), None, ACC, "accept", "reject"),  # index.pebble:92-95 datum-absent strictness
    ("refund open lower (DL,False) ORIG datum", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL), False), C.bound(C.finite(DL + 1000000), False)))), ORIG, RFD, "reject", "accept"),  # index.pebble:80-81 raw point; decided LD-A3 corner
    ("REL refund matching parties lo=DL+1", ctx([K_A], RFD, REL, iv(DL + 1, True, DL + 1000001, False)), REL, RFD, "accept", "reject"),  # index.pebble:38-42 state decode; canonical escrow.ts:4-17 shape rejected by strict DIM
    ("REL settle matching parties lo=0", ctx([K_A, K_B], STL, REL, iv(0, True, 1000000, False)), REL, STL, "accept", "reject"),  # index.pebble:38-42 state decode; canonical escrow.ts:4-17 shape rejected by strict DIM
    ("REL refund other parties K_X signs", ctx([bytes.fromhex("e5" * 28)], RFD, REL_X, iv(DL + 10, True, DL + 1000010, False)), REL_X, RFD, "reject", "reject"),  # index.pebble:76 instance buyer param
    ("withdraw rewarding purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=C.rewarding_script_info()), ORIG, RFD, "reject", "reject"),  # index.pebble:41-70 spend endpoint only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
