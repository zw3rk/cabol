# PROVENANCE (Wave 3a open-world re-expression, mechanically checked):
#   unit: CU-212-pebble-two-party-escrow
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/two-party-escrow/src/index.pebble
#   fetched blob sha: 00b80153a11b517f35549c78f89f3bbf409e65e6 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: index.pebble:37-38 KIND Constr 0 [deadline: Int] (state Escrow { deadline })
#   redeemer: index.pebble:41-92 KIND spend endpoints accept = Constr 0 [] | refund = Constr 1 [] | settle = Constr 2 [] (recover = Constr 0 [] iff datum does not parse, :92-95)
# WIRE-DATUM: Constr(tags=0|1;arity=1)|int|bytes|list|map|none @ index.pebble:37-38
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0) @ index.pebble:41-95
#   row 1: index.pebble:37-38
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
#   row 13: index.pebble:45-69
#   row 14: index.pebble:49-50
#   row 15: index.pebble:64
#   row 16: index.pebble:61-69
#   row 17: index.pebble:54-56
#   row 18: index.pebble:50
#   row 19: index.pebble:49-50
#   row 20: index.pebble:49
#   row 21: index.pebble:45
#   row 22: index.pebble:45
#   row 23: index.pebble:64
#   row 24: index.pebble:61-63
#   row 25: index.pebble:69
#   row 26: index.pebble:68
#   row 27: index.pebble:66
#   row 28: index.pebble:66
#   row 29: index.pebble:67
#   row 30: index.pebble:61-64
#   row 31: index.pebble:61-64
#   row 32: index.pebble:56
#   row 33: index.pebble:55-56
#   row 34: index.pebble:54
#   row 35: index.pebble:41-95
#   row 36: index.pebble:41-70
#   row 37: index.pebble:41-70
#   row 38: index.pebble:41-70
#   row 39: index.pebble:76
#   row 40: index.pebble:92-95
#   row 41: index.pebble:92-95
#   row 42: index.pebble:80-81
#   row 43: index.pebble:80-81
#   row 44: index.pebble:49
#   row 45: index.pebble:80
#   row 46: index.pebble:92-95
#   row 47: index.pebble:92-95
#   row 48: index.pebble:92-95
#   row 49: index.pebble:92-95
#   row 50: index.pebble:92-95
#   row 51: index.pebble:92-95
#   row 52: index.pebble:92-95
#   row 53: index.pebble:92-95
#   row 54: index.pebble:92-95
#   row 55: index.pebble:76-81
#   row 56: index.pebble:76
#   row 57: index.pebble:45-69
#   row 58: index.pebble:92-95
#!/usr/bin/env python3
"""Value battery CU-212 two-party escrow (pebble index.pebble) (adabasic).

Oracle: pinned original index.pebble @ 9f1ee2e: parameters buyer,
seller, price applied as script constants (:31-35); datum is the
one-field deadline state Constr 0 [I deadline] (:37-38); redeemers
accept = Constr 0 [], refund = Constr 1 [], settle = Constr 2 [];
recover fires on redeemer tag 0 only when the datum does not parse as
a state (:92-95). Instance: buyer = K_A, seller = K_B, price =
75_000_000.

Dual-verdict rows: each row carries the ORIGINAL's verdict (index.pebble
body, one cite per row) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.

The artifact is the Wave 3a open-world rewrite: Buyer/Seller/Price travel
in the --params deployment sidecar (generated here at runtime); the datum
is the source one-field deadline; accept states all five source legs
(seller signature, upper bound, exactly-one-escrow-input census by payment
credential, first seller payout of at least price, inline datum equal to
the spent TxOutRef). Wave 3d-2: the deadline comparisons read the raw
validity interval (Ctx.RawValidity), so the closed-upper-at-deadline accept
shapes and the open-lower corner of refund now match. Wave 3d-3: the
recover endpoint (:92-95) is rendered. The artifact reads the datum from
the spent input's output (inline, or resolved through the witness-set
datum map by its hash; no datum or an unsupplied hash leaves none), so
the recover rows (a missing datum, an integer, bytes, list, map or
Constr-1 datum) accept under redeemer tag 0 exactly as the source does and
nothing is disclosed. Because the datum is the spent output's, every row
carries the datum on its own input as well as in the ScriptInfo (the
ledger guarantees both agree).

DROPS (never labelled with an unverified original verdict): redeemer
Constr 1/2 with an extra field and an over-long datum (pebble nullary
endpoint / state decode with extra fields is not fixed by the pinned
source); a tag datum with a wrong constructor tag or extra fields
(pebble's `as TxOutRef` cast on Data is not fixed by the pinned source).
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

import json as _json
K_A = bytes.fromhex("a1" * 28)
K_B = bytes.fromhex("b2" * 28)
DL = 1700000000000
PRICE = 75_000_000
# Lane 99 r31 B1: batteries create their own dirs so the reverify gate
# passes on a clean tree.
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu212.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"Buyer": K_A.hex(), "Seller": K_B.hex(), "Price": PRICE}, f)

TXID = bytes.fromhex("aa" * 32)
OTHER_TXID = bytes.fromhex("ab" * 32)
ORIG = C.Constr(0, (C.i(DL),))
OTH = bytes.fromhex("e5" * 28)
ACC, RFD, STL = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
R3 = C.Constr(3, ())
I7 = C.i(7)
MINT = C.minting_script_info(bytes([5]) * 28)
CERT = C.certifying_script_info()
INF_HI = C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL - 100), True), C.bound(C.pos_inf(), False)))
SCRIPT_HASH = bytes([0x5C]) * 28
OTHER_SCRIPT = bytes([0x5D]) * 28
SADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT_HASH),)), C.nothing()))
SADDR_STAKED = C.Constr(0, (C.Constr(1, (C.b(SCRIPT_HASH),)),
                            C.just(C.Constr(0, (C.Constr(0, (C.b(bytes([0x11]) * 28),)),)))))
OADDR = C.Constr(0, (C.Constr(1, (C.b(OTHER_SCRIPT),)), C.nothing()))

def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))

def out(addr, lovelace, datum=None, hashed=False):
    if hashed:
        od = C.Constr(1, (C.b(bytes([0xEE]) * 32),))
    elif datum is None:
        od = C.Constr(0, ())
    else:
        od = C.Constr(2, (datum,))
    return C.Constr(0, (addr, C.ada_value(lovelace), od, C.nothing()))

def inp(txid, index, addr, lovelace=5_000_000):
    return C.Constr(0, (C.tx_out_ref(txid, index), out(addr, lovelace)))

def pay(lovelace=PRICE, key=K_B, tag=None):
    """An output to the seller carrying the spent ref as inline datum."""
    t = tag if tag is not None else C.tx_out_ref(TXID, 0)
    return out(C.ledger_address(key), lovelace, t)

OWN = inp(TXID, 0, SADDR)

HASH = bytes([0xEE]) * 32

def ctx(signers, redeemer, datum, validity, purpose=None, inputs=None, outputs=(), by_hash=False, supplied=True):
    """Spending context. The spent (own) input carries the datum the
    ledger hands the script: inline by default, or a datum hash resolved
    through the witness-set map (by_hash; supplied=False leaves the hash
    unresolved, so no datum reaches the script)."""
    if datum is None:
        own = OWN
    elif by_hash:
        own = C.Constr(0, (C.tx_out_ref(TXID, 0), out(SADDR, 5_000_000, hashed=True)))
    else:
        own = C.Constr(0, (C.tx_out_ref(TXID, 0), out(SADDR, 5_000_000, datum)))
    ins = [own if x is OWN else x for x in (inputs if inputs is not None else [OWN])]
    dmap = C.Map(((C.b(HASH), datum),)) if (by_hash and supplied and datum is not None) else None
    si_datum = datum if (not by_hash or supplied) else None
    info = C.tx_info(inputs=ins, outputs=list(outputs),
                     signatories=list(signers), validity=validity, datums=dmap)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, si_datum)
    return C.script_context(info, redeemer, si)

OKV = iv(DL - 100000, True, DL, True)

cases = [
    ("refund buyer-signed lo=DL+1 closed ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 1, True, DL + 1000000, False)), ORIG, RFD, "accept", "accept"),  # index.pebble:37-38,76-81 deadline datum, fence and signature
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
    ("accept valid: seller signs, hi=DL closed, paid + tagged", ctx([K_B], ACC, ORIG, OKV, outputs=[pay()]), ORIG, ACC, "accept", "accept"),  # index.pebble:45-69 every leg holds
    ("accept valid with open upper hi=DL", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False), outputs=[pay()]), ORIG, ACC, "accept", "accept"),  # index.pebble:49-50 raw upper point DL <= DL
    ("accept payout above price", ctx([K_B], ACC, ORIG, OKV, outputs=[pay(PRICE + 5_000_000)]), ORIG, ACC, "accept", "accept"),  # index.pebble:64 at least price
    ("accept payout among other outputs, seller output first", ctx([K_B], ACC, ORIG, OKV, outputs=[pay(), out(C.ledger_address(OTH), 2_000_000)]), ORIG, ACC, "accept", "accept"),  # index.pebble:61-69 find picks the first seller output
    ("accept second input at another script credential", ctx([K_B], ACC, ORIG, OKV, inputs=[OWN, inp(OTHER_TXID, 1, OADDR)], outputs=[pay()]), ORIG, ACC, "accept", "accept"),  # index.pebble:54-56 only inputs with the own payment credential are counted
    ("accept hi=DL+1 closed", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL + 1, True), outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:50 txLatest <= deadline
    ("accept hi=DL+1 open", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL + 1, False), outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:49-50 raw upper point DL+1 > deadline; the artifact compares the raw upper bound too
    ("accept hi=+inf ORIG datum", ctx([K_B], ACC, ORIG, INF_HI, outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:49 infinite upper fails destructure
    ("accept buyer-signed only", ctx([K_A], ACC, ORIG, OKV, outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:45 seller signs
    ("accept unsigned", ctx([], ACC, ORIG, OKV, outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:45 seller signs
    ("accept underpaid by 1 lovelace", ctx([K_B], ACC, ORIG, OKV, outputs=[pay(PRICE - 1)]), ORIG, ACC, "reject", "reject"),  # index.pebble:64 at least price
    ("accept missing seller payout", ctx([K_B], ACC, ORIG, OKV, outputs=[out(C.ledger_address(OTH), PRICE, C.tx_out_ref(TXID, 0))]), ORIG, ACC, "reject", "reject"),  # index.pebble:61-63 no output pays the seller
    ("accept payout tag index differs", ctx([K_B], ACC, ORIG, OKV, outputs=[pay(tag=C.tx_out_ref(TXID, 1))]), ORIG, ACC, "reject", "reject"),  # index.pebble:69 tag index must equal the spent ref
    ("accept payout tag txid differs", ctx([K_B], ACC, ORIG, OKV, outputs=[pay(tag=C.tx_out_ref(OTHER_TXID, 0))]), ORIG, ACC, "reject", "reject"),  # index.pebble:68 tag id must equal the spent ref
    ("accept payout without datum", ctx([K_B], ACC, ORIG, OKV, outputs=[out(C.ledger_address(K_B), PRICE)]), ORIG, ACC, "reject", "reject"),  # index.pebble:66 InlineDatum destructure
    ("accept payout with datum hash", ctx([K_B], ACC, ORIG, OKV, outputs=[out(C.ledger_address(K_B), PRICE, hashed=True)]), ORIG, ACC, "reject", "reject"),  # index.pebble:66 InlineDatum destructure
    ("accept payout tag datum is an integer", ctx([K_B], ACC, ORIG, OKV, outputs=[out(C.ledger_address(K_B), PRICE, I7)]), ORIG, ACC, "reject", "reject"),  # index.pebble:67 tag datum cast to TxOutRef
    ("accept first seller output underpaid, second complete", ctx([K_B], ACC, ORIG, OKV, outputs=[out(C.ledger_address(K_B), 1_000_000, C.tx_out_ref(TXID, 0)), pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:61-64 find takes the first seller output
    ("accept first seller output complete, second underpaid", ctx([K_B], ACC, ORIG, OKV, outputs=[pay(), out(C.ledger_address(K_B), 1_000_000)]), ORIG, ACC, "accept", "accept"),  # index.pebble:61-64 only the first seller output is checked
    ("accept two escrow inputs at the same credential", ctx([K_B], ACC, ORIG, OKV, inputs=[OWN, inp(OTHER_TXID, 1, SADDR)], outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:56 exactly one input per payment credential
    ("accept second input same credential other staking part", ctx([K_B], ACC, ORIG, OKV, inputs=[OWN, inp(OTHER_TXID, 1, SADDR_STAKED)], outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:55-56 the census compares the payment credential only
    ("accept own input missing", ctx([K_B], ACC, ORIG, OKV, inputs=[inp(OTHER_TXID, 1, SADDR)], outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:54 own input find fails
    ("redeemer Constr 3 buyer+seller ORIG datum", ctx([K_A, K_B], R3, ORIG, iv(0, True, 1000000, False)), ORIG, R3, "reject", "reject"),  # index.pebble:41-95 no 4th state endpoint
    ("refund minting purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=MINT), ORIG, RFD, "reject", "reject"),  # index.pebble:41-70 spend endpoint only
    ("refund rewarding purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=C.rewarding_script_info()), ORIG, RFD, "reject", "reject"),  # index.pebble:41-70 spend endpoint only
    ("refund certifying purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=CERT), ORIG, RFD, "reject", "reject"),  # index.pebble:41-70 spend endpoint only
    ("refund other-party signs ORIG datum", ctx([OTH], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False)), ORIG, RFD, "reject", "reject"),  # index.pebble:76 buyer must sign
    ("recover datum I 7 tag-0", ctx([], ACC, I7, iv(0, True, 1000000, False)), I7, ACC, "accept", "accept"),  # index.pebble:92-95,offchain/escrow.ts:16-17 recover accepts an unparsable datum; the artifact routes a non-Constr datum to recover
    ("recover no datum tag-0", ctx([], ACC, None, iv(0, True, 1000000, False)), None, ACC, "accept", "accept"),  # index.pebble:92-95,offchain/escrow.ts:16-17 recover accepts a missing datum; the artifact reads the spent output datum and routes none to recover
    ("refund open lower bound (DL,False) ORIG datum (raw point DL is not past the deadline)", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL), False), C.bound(C.finite(DL + 1000000), False)))), ORIG, RFD, "reject", "reject"),  # index.pebble:80-81 raw lower point DL is not > deadline; the artifact compares the raw bound
    ("refund open lower bound (DL+1,False) ORIG datum", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL + 1), False), C.bound(C.finite(DL + 1000000), False)))), ORIG, RFD, "accept", "accept"),  # index.pebble:80-81 raw lower point DL+1 > deadline whatever the closure flag
    ("accept NegInf upper bound ORIG datum", ctx([K_B], ACC, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL - 100000), True), C.bound(C.Constr(C.NEG_INF_TAG, ()), False))), outputs=[pay()]), ORIG, ACC, "reject", "reject"),  # index.pebble:49 a non-finite upper bound fails the Finite destructure
    ("refund PosInf lower bound ORIG datum", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.pos_inf(), True), C.bound(C.pos_inf(), True)))), ORIG, RFD, "reject", "reject"),  # index.pebble:80 a non-finite lower bound fails the Finite destructure
    ("recover datum bytes tag-0", ctx([], ACC, C.b(b"abc"), iv(0, True, 1000000, False)), C.b(b"abc"), ACC, "accept", "accept"),  # index.pebble:92-95,offchain/escrow.ts:16-17 a bytes datum does not parse as a state
    ("recover datum Constr 1 tag-0", ctx([], ACC, C.Constr(1, (C.i(DL),)), iv(0, True, 1000000, False)), C.Constr(1, (C.i(DL),)), ACC, "accept", "accept"),  # index.pebble:92-95,offchain/escrow.ts:10,16-17 the only state is Constr 0
    ("recover datum list tag-0", ctx([], ACC, C.List((C.i(1),)), iv(0, True, 1000000, False)), C.List((C.i(1),)), ACC, "accept", "accept"),  # index.pebble:92-95 a list datum does not parse as a state
    ("recover datum map tag-0", ctx([], ACC, C.Map(((C.i(1), C.i(2)),)), iv(0, True, 1000000, False)), C.Map(((C.i(1), C.i(2)),)), ACC, "accept", "accept"),  # index.pebble:92-95 a map datum does not parse as a state
    ("recover integer datum by hash tag-0", ctx([], ACC, I7, iv(0, True, 1000000, False), by_hash=True), I7, ACC, "accept", "accept"),  # index.pebble:92-95 a hash-resolved integer datum does not parse as a state
    ("recover datum hash unsupplied tag-0", ctx([], ACC, ORIG, iv(0, True, 1000000, False), by_hash=True, supplied=False), None, ACC, "accept", "accept"),  # index.pebble:92-95 an unresolved datum hash leaves no datum: recover
    ("recover integer datum refund redeemer", ctx([K_A], RFD, I7, iv(DL + 1, True, DL + 1000000, False)), I7, RFD, "reject", "reject"),  # index.pebble:92-95,offchain/escrow.ts:16 recover is Constr 0 only
    ("recover integer datum settle redeemer", ctx([K_A, K_B], STL, I7, iv(0, True, 1000000, False)), I7, STL, "reject", "reject"),  # index.pebble:92-95,offchain/escrow.ts:16 recover is Constr 0 only
    ("recover no datum settle redeemer", ctx([K_A, K_B], STL, None, iv(0, True, 1000000, False)), None, STL, "reject", "reject"),  # index.pebble:92-95,offchain/escrow.ts:16 recover is Constr 0 only
    ("refund state datum by hash buyer signed", ctx([K_A], RFD, ORIG, iv(DL + 1, True, DL + 1000000, False), by_hash=True), ORIG, RFD, "accept", "accept"),  # index.pebble:76-81 a hash-resolved state dispatches like an inline one
    ("refund state datum by hash unsigned", ctx([], RFD, ORIG, iv(DL + 1, True, DL + 1000000, False), by_hash=True), ORIG, RFD, "reject", "reject"),  # index.pebble:76 buyer must sign
    ("accept state datum by hash all legs", ctx([K_B], ACC, ORIG, OKV, outputs=[pay()], by_hash=True), ORIG, ACC, "accept", "accept"),  # index.pebble:45-69 a hash-resolved state dispatches like an inline one
    ("state datum hash unsupplied refund redeemer", ctx([K_A], RFD, ORIG, iv(DL + 1, True, DL + 1000000, False), by_hash=True, supplied=False), None, RFD, "reject", "reject"),  # index.pebble:92-95 no datum: only recover (Constr 0) applies
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
