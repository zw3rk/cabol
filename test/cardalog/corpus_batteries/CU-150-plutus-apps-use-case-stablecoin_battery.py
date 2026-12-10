# PROVENANCE (lane w3f-cardalog-pa, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-150-plutus-apps-use-case-stablecoin):
#   unit: CU-150-plutus-apps-use-case-stablecoin
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs
#   fetched blob sha: a60f231d2de4d796b12d4a5120f58147703a4e05 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3569f4eb7b4d023dba310f7cf44bd61fca82522f274b9d87ce0d89f89481273c (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3f re-expression): the spend is parameterized by the
# Stablecoin record (Stablecoin.hs:193-205). `:- param(sc_params, data)`
# binds the whole record from the sidecar
# CU-150-plutus-apps-use-case-stablecoin.params.json (SUB-PARAM-1;
# deployment configuration, sha256 bound by the checker): oracle key
# 03a107bf...531b8 (the Ed25519 public key of the seed 00..1f signing
# key; signatures in this battery are produced with that key), fee
# 1/100, min reserve ratio 3/2, max reserve ratio 10/1, reservecoin
# default price BC 1000, base currency (ba*28, BASE), stablecoin token
# SC, reservecoin token RC. Only the spending purpose exists
# (:369-373); every other purpose rejects.
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression).
# WIRE SHAPE (verified row-by-row against the fetched original
# Stablecoin.hs; tags from the unstableMakeIsData declarations
# :437-444 and the Oracle SignedMessage/Observation declarations):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum BankState Constr 0 [BC Integer, SC Integer, RC Integer,
#     MintingPolicyHash] (:144-150), each amount Constr 0 [Integer]
#     (:116-141)
#   redeemer Input Constr 0 [SCAction, SignedMessage] (:263-269);
#     SCAction MintStablecoin Constr 0 [SC Integer] | MintReserveCoin
#     Constr 1 [RC Integer] (:246-250); SignedMessage Constr 0
#     [signature, messageHash, Observation datum]; Observation
#     Constr 0 [Rational, obsTime]
# WIRE-DATUM: Constr(tags=0;arity=4) @ Stablecoin.hs:144-150 | int @ Stablecoin.hs:144-150 | none @ Stablecoin.hs:144-150
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ Stablecoin.hs:263-269 | Constr:0:1 (row 56 missing signed message) @ Stablecoin.hs:263-269 | int @ Stablecoin.hs:263-269
#   row 1: Stablecoin.hs:300-304 (mint reservecoin from empty at default price: both ACCEPT)
#   row 2: Stablecoin.hs:294-298 (mint stablecoin after reservecoins: both ACCEPT)
#   row 3: Stablecoin.hs:238-243,294-298 (second stablecoin batch priced by liabilities cap: both ACCEPT)
#   row 4: Stablecoin.hs:230-232,300-304 (mint reservecoin priced by equity: both ACCEPT)
#   row 5: Stablecoin.hs:294-298 (redeem stablecoin, negative amount burns: both ACCEPT)
#   row 6: Stablecoin.hs:300-304 (redeem reservecoin at equity price: both ACCEPT)
#   row 7: Stablecoin.hs:296 (round half even tie down 50.5 to 50: both ACCEPT)
#   row 8: Stablecoin.hs:296 (round half even tie up 151.5 to 152: both ACCEPT)
#   row 9: Stablecoin.hs:167-169,296 (fractional rate 3/7: both ACCEPT)
#   row 10: Stablecoin.hs:167-169 (rate 4/10 not lowest terms behaves as 2/5: both ACCEPT)
#   row 11: Stablecoin.hs:305 (validity from later than observation time: both ACCEPT)
#   row 12: Stablecoin.hs:274-276 (continuation value overpaid: both ACCEPT)
#   row 13: OnChain.hs:137-139 (foreign outputs and datums ignored: both ACCEPT)
#   row 14: OnChain.hs:137-139 (continuation datum on another output: both ACCEPT)
#   row 15: Stablecoin.hs:294-298,342-349 (redeem all stablecoins to zero lifts band: both ACCEPT)
#   row 16: Stablecoin.hs:294-298 (zero amount mint: both ACCEPT)
#   row 17: Stablecoin.hs:305 (validity lower bound positive infinity: both ACCEPT)
#   row 18: Stablecoin.hs:296 (negative tie -49.5 rounds to even -50: both ACCEPT)
#   row 19: Stablecoin.hs:342-349 (new reserves exactly at minimum ratio: both ACCEPT)
#   row 20: Stablecoin.hs:342-349 (new reserves exactly at maximum ratio: both ACCEPT)
#   row 21: Stablecoin.hs:290 (signature byte flipped: both REJECT)
#   row 22: Stablecoin.hs:290 (signed by another key: both REJECT)
#   row 23: Stablecoin.hs:290 (observation datum not in tx datums: both REJECT)
#   row 24: Stablecoin.hs:290 (different datum under the message hash: both REJECT)
#   row 25: Stablecoin.hs:290 (datum under a different hash: both REJECT)
#   row 26: Stablecoin.hs:290 (malformed observation datum: both REJECT)
#   row 27: Stablecoin.hs:305 (validity before observation time: both REJECT)
#   row 28: Stablecoin.hs:305 (validity lower bound unbounded: both REJECT)
#   row 29: Stablecoin.hs:298 (mint field missing: both REJECT)
#   row 30: Stablecoin.hs:298 (minted one short: both REJECT)
#   row 31: Stablecoin.hs:298 (minted one more: both REJECT)
#   row 32: Stablecoin.hs:298 (wrong token name minted: both REJECT)
#   row 33: Stablecoin.hs:298 (minted under another policy: both REJECT)
#   row 34: Stablecoin.hs:294-298 (burn sign flipped on a redeem: both REJECT)
#   row 35: OnChain.hs:137-139 (no continuation datum: both REJECT)
#   row 36: Stablecoin.hs:296-298 (continuation reserves one off: both REJECT)
#   row 37: Stablecoin.hs:296 (continuation reserves unrounded: both REJECT)
#   row 38: Stablecoin.hs:296 (tie rounded half up instead of even: both REJECT)
#   row 39: Stablecoin.hs:295 (stablecoins field not updated: both REJECT)
#   row 40: Stablecoin.hs:301 (reservecoins field not updated: both REJECT)
#   row 41: Stablecoin.hs:144-150 (continuation minting policy changed: both REJECT)
#   row 42: Stablecoin.hs:274-276 (continuation value short one: both REJECT)
#   row 43: Stablecoin.hs:274-276 (continuation wrong base token name: both REJECT)
#   row 44: Stablecoin.hs:274-276 (continuation ada only: both REJECT)
#   row 45: Stablecoin.hs:274-276 (continuation value at other address: both REJECT)
#   row 46: OnChain.hs:137 (continuation datum by hash only: both REJECT)
#   row 47: Stablecoin.hs:336 (new reservecoins negative: both REJECT)
#   row 48: Stablecoin.hs:342-349 (new reserves below minimum ratio: both REJECT)
#   row 49: Stablecoin.hs:342-349 (new reserves above maximum ratio: both REJECT)
#   row 50: Stablecoin.hs:338 (redeem more stablecoins than exist: both REJECT)
#   row 51: Stablecoin.hs:339 (negative conversion rate: both REJECT)
#   row 52: Stablecoin.hs:108 (zero denominator rate: both REJECT)
#   row 53: OnChain.hs:117 (spent datum absent: both REJECT)
#   row 54: Stablecoin.hs:144-150 (spent datum malformed: both REJECT)
#   row 55: Stablecoin.hs:246-250 (unknown action tag: both REJECT)
#   row 56: Stablecoin.hs:263-269 (redeemer missing signed message: both REJECT)
#   row 57: OnChain.hs:118 (own input missing: both REJECT)
#   row 58: Stablecoin.hs:369-373 (minting purpose: both REJECT)
#   row 59: Stablecoin.hs:279-282 (continuation carries the old state: both REJECT)
#   row 60: Stablecoin.hs:337 (new reserves negative: both REJECT)
#   row 61: Stablecoin.hs:263-269 (integer redeemer: both REJECT)
#!/usr/bin/env python3
"""Battery CU-150-plutus-apps-use-case-stablecoin.

Oracle: pinned Stablecoin.hs @ dbafa0ffdc (applyInput/step
:288-314, checkValidState :334-349, prices :167-260) plus the pinned
state-machine machinery and Oracle verification. Expected new states
are recomputed here with exact Fraction arithmetic (round() is
half-even, PlutusTx.Ratio.round). Dual-verdict rows: (name, data,
datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
from fractions import Fraction as F

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
from nacl.signing import SigningKey

EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-150-plutus-apps-use-case-stablecoin"
TAG = "cu150"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

SK = SigningKey(bytes(range(32)))
SK2 = SigningKey(bytes([9]) * 32)
SH = bytes.fromhex("5c" * 28)
MPH = bytes.fromhex("c0" * 28)
MPH2 = bytes.fromhex("c1" * 28)
BASECS = bytes.fromhex("ba" * 28)
BASETN = b"BASE"
SCTOK = b"SC"
RCTOK = b"RC"
TXID = bytes.fromhex("ef" * 32)
OTHER_TX = bytes.fromhex("32" * 32)
TRAILER = {"mint": None}
FEE = F(1, 100)
OBSTIME = 1000
NEG_INF = C.Constr(0, ())


def key_addr(pkh):
    return C.Constr(0, (C.pubkey_credential(pkh), C.nothing()))


def sc_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


SCRIPT = sc_addr(SH)
OTHER_ADDR = key_addr(bytes.fromhex("99" * 28))


def amt(v):
    return C.Constr(0, (C.i(v),))


def bank(res, sc, rc, mph=MPH):
    return C.Constr(0, (amt(res), amt(sc), amt(rc), C.b(mph)))


def rat(n, d):
    return C.Constr(0, (C.i(n), C.i(d)))


def obs(n, d, t=OBSTIME):
    return C.Constr(0, (rat(n, d), C.i(t)))


def smsg(sig, h, datum):
    return C.Constr(0, (C.b(sig), C.b(h), datum))


def act_sc(i):
    return C.Constr(0, (amt(i),))


def act_rc(i):
    return C.Constr(1, (amt(i),))


def inp(action, sm):
    return C.Constr(0, (action, sm))


def value(lovelace, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    for pol in sorted(inner):
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in inner[pol]))))
    return C.Map(tuple(pairs))


def interval(lo, hi=("pos",)):
    def bound(x):
        if x[0] == "neg":
            return C.bound(NEG_INF, True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (bound(lo), bound(hi)))


def fin(t, closed=True):
    return ("fin", t, closed)


def txout(addr, lovelace, assets=(), datum=None, slot=None):
    if slot is not None:
        s = slot
    elif datum is None:
        s = C.Constr(0, ())
    else:
        s = C.Constr(2, (datum,))
    return C.Constr(0, (addr, value(lovelace, assets), s, C.nothing()))


def mintmap(entries):
    inner = {}
    for pol, tok, qty in entries:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = []
    for pol in sorted(inner):
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in sorted(inner[pol])))))
    return C.Map(tuple(pairs))


def hash_slot():
    return C.Constr(1, (C.b(bytes([0x77]) * 32),))


def expect(res, sc, rc, rate, kind, i):
    def liab(r_, s_):
        return min(F(r_), rate * s_)
    if kind == "SC":
        price = rate if sc == 0 else min(rate, liab(res, sc))
    else:
        price = F(1000) if rc == 0 else (F(res) - liab(res, sc)) / rc
    tot = price * FEE * abs(i) + price * i
    nres = res + round(tot)
    return (nres, sc + i if kind == "SC" else sc, rc + i if kind == "RC" else rc)


def msghash(tag):
    return hashlib.sha256(b"cu150-" + tag.encode()).digest()


def spend(state, kind, i, rate=(2, 1), obstime=OBSTIME, lo=None, hi=("pos",),
          mint="auto", sigmode="good", txdatum="auto", cont="auto",
          cont_value=None, cont_addr=SCRIPT, info=None, slot_datum="auto",
          ref_tx=TXID, extra_outs=(), red=None, mph=MPH):
    res, sc, rc = state
    h = msghash("%s-%s-%s-%s" % (kind, i, rate, obstime))
    obsd = obs(rate[0], rate[1], obstime)
    if sigmode == "good":
        sig = bytes(SK.sign(h).signature)
    elif sigmode == "flip":
        s = bytearray(SK.sign(h).signature)
        s[0] ^= 1
        sig = bytes(s)
    elif sigmode == "other":
        sig = bytes(SK2.sign(h).signature)
    else:
        sig = sigmode
    if red is None:
        red = inp(act_sc(i) if kind == "SC" else act_rc(i), smsg(sig, h, obsd))
    tok = SCTOK if kind == "SC" else RCTOK
    if mint == "auto":
        mintd = mintmap([(mph, tok, i)]) if i != 0 else C.empty_map() if i == 0 else None
        mintd = mintmap([(mph, tok, i)])
    elif mint == "none":
        mintd = None
    else:
        mintd = mint
    if txdatum == "auto":
        datums = C.Map(((C.b(h), obsd),))
    elif txdatum == "none":
        datums = C.empty_map()
    elif txdatum == "otherhash":
        datums = C.Map(((C.b(msghash("other")), obsd),))
    else:
        datums = C.Map(((C.b(h), txdatum),))
    exp = expect(res, sc, rc, F(rate[0], rate[1]) if rate[1] != 0 else F(0), kind, i) \
        if rate[1] != 0 else (res, sc, rc)
    if cont == "auto":
        contd = bank(*exp, mph=mph)
    elif cont == "none":
        contd = None
    else:
        contd = cont
    if cont_value is None:
        cont_value = exp[0]
    outs = []
    if contd is not None or cont == "hash":
        slot = hash_slot() if cont == "hash" else None
        outs.append(txout(cont_addr, 2_000_000, ((BASECS, BASETN, cont_value),) if cont_value else (), contd, slot=slot))
    outs.extend(extra_outs)
    own_datum = state[3] if len(state) > 3 else bank(res, sc, rc, mph)
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), txout(SCRIPT, 2_000_000, (), own_datum)))
    held = own_datum if slot_datum == "auto" else slot_datum
    if info is None:
        info = C.spending_script_info(ref_tx, 0, held)
    loreq = fin(obstime) if lo is None else lo
    ti = C.tx_info(inputs=[own], outputs=outs, mint=mintd, validity=interval(loreq, hi),
                   datums=datums, tx_id=TXID)
    return C.script_context(ti, red, info)


def row(name, data, datum, redeemer, verdict):
    return (name, data, datum, redeemer, verdict, verdict)


def bankd(state):
    return bank(state[0], state[1], state[2])


def mk(state, kind, i, rate=(2, 1), obstime=OBSTIME, sigmode="good", **kw):
    h = msghash("%s-%s-%s-%s" % (kind, i, rate, obstime))
    obsd = obs(rate[0], rate[1], obstime)
    if sigmode == "good":
        sig = bytes(SK.sign(h).signature)
    elif sigmode == "flip":
        s = bytearray(SK.sign(h).signature)
        s[0] ^= 1
        sig = bytes(s)
    elif sigmode == "other":
        sig = bytes(SK2.sign(h).signature)
    else:
        sig = sigmode
    red = kw.pop("red", inp(act_sc(i) if kind == "SC" else act_rc(i), smsg(sig, h, obsd)))
    data = spend(state, kind, i, rate, obstime, sigmode=sigmode, red=red, **kw)
    return data, bankd(state), red


def A(name, state, kind, i, rate=(2, 1), **kw):
    d, dt, rd = mk(state, kind, i, rate, **kw)
    return row(name, d, dt, rd, "accept")


def R(name, state, kind, i, rate=(2, 1), datum=None, **kw):
    d, dt, rd = mk(state, kind, i, rate, **kw)
    return row(name, d, datum if datum is not None else dt,
               kw.get("red") if "red" in kw else rd, "reject")


cases = [
    # ---- accepts (rows 1-20) ----
    A("mint reservecoin from empty", (0, 0, 0), "RC", 10),
    A("mint stablecoin after reservecoins", (10100, 0, 10), "SC", 100, rate=(100, 1)),
    A("mint stablecoin second batch", (20200, 100, 10), "SC", 100, rate=(100, 1)),
    A("mint reservecoin priced by equity", (30300, 200, 10), "RC", 10, rate=(100, 1)),
    A("redeem stablecoin", (40703, 200, 20), "SC", -50, rate=(100, 1)),
    A("redeem reservecoin", (35753, 150, 20), "RC", -5, rate=(100, 1)),
    A("rounding tie to even down", (40, 0, 0), "SC", 100, rate=(1, 2)),
    A("rounding tie to even up", (110, 0, 0), "SC", 300, rate=(1, 2)),
    A("fractional rate", (100, 0, 0), "SC", 70, rate=(3, 7)),
    A("rate not lowest terms", (100, 0, 0), "SC", 50, rate=(4, 10)),
    A("valid from later than observation", (0, 0, 0), "RC", 10, lo=fin(1500)),
    A("continuation value overpaid", (0, 0, 0), "RC", 10, cont_value=10877),
    A("foreign outputs ignored", (0, 0, 0), "RC", 10,
      extra_outs=[txout(OTHER_ADDR, 2_000_000, (), C.i(7))]),
    A("continuation datum elsewhere", (0, 0, 0), "RC", 10, cont_addr=OTHER_ADDR,
      extra_outs=[txout(SCRIPT, 1_000_000, ((BASECS, BASETN, 10100),))], cont_value=0),
    A("redeem all stablecoins to zero", (35753, 150, 20), "SC", -150, rate=(100, 1)),
    A("zero amount mint", (100, 10, 5), "SC", 0),
    A("lower bound posinf", (0, 0, 0), "RC", 10, lo=("pos",)),
    A("negative tie rounds to even", (1000, 100, 0), "SC", -100, rate=(1, 2)),
    A("band minimum exactly", (25, 0, 0), "SC", 100, rate=(1, 2)),
    A("band maximum exactly", (450, 0, 0), "SC", 100, rate=(1, 2)),
    # ---- rejects (rows 21-61) ----
    R("signature flipped", (0, 0, 0), "RC", 10, sigmode="flip"),
    R("signed by other key", (0, 0, 0), "RC", 10, sigmode="other"),
    R("observation not in tx", (0, 0, 0), "RC", 10, txdatum="none"),
    R("different datum under hash", (0, 0, 0), "RC", 10, txdatum=obs(2, 1, 999)),
    R("datum under other hash", (0, 0, 0), "RC", 10, txdatum="otherhash"),
    R("malformed observation", (0, 0, 0), "RC", 10,
      txdatum=C.Constr(1, (rat(2, 1), C.i(OBSTIME))),
      red=inp(act_rc(10), smsg(bytes(SK.sign(msghash("RC-10-(2, 1)-1000")).signature),
                               msghash("RC-10-(2, 1)-1000"),
                               C.Constr(1, (rat(2, 1), C.i(OBSTIME)))))),
    R("validity before observation", (0, 0, 0), "RC", 10, lo=fin(999)),
    R("lower bound unbounded", (0, 0, 0), "RC", 10, lo=("neg",)),
    R("mint missing", (0, 0, 0), "RC", 10, mint="none"),
    R("minted one short", (0, 0, 0), "RC", 10, mint=mintmap([(MPH, RCTOK, 9)])),
    R("minted one more", (0, 0, 0), "RC", 10, mint=mintmap([(MPH, RCTOK, 11)])),
    R("wrong token name minted", (0, 0, 0), "RC", 10, mint=mintmap([(MPH, SCTOK, 10)])),
    R("minted under other policy", (0, 0, 0), "RC", 10, mint=mintmap([(MPH2, RCTOK, 10)])),
    R("burn sign flipped", (40703, 200, 20), "SC", -50, rate=(100, 1),
      mint=mintmap([(MPH, SCTOK, 50)])),
    R("no continuation datum", (0, 0, 0), "RC", 10, cont=None),
    R("continuation reserves one off", (0, 0, 0), "RC", 10, cont=bank(10101, 0, 10)),
    R("continuation reserves unrounded", (100, 0, 0), "SC", 70, rate=(3, 7), cont=bank(129, 70, 0)),
    R("tie rounded half up", (40, 0, 0), "SC", 100, rate=(1, 2), cont=bank(91, 100, 0)),
    R("stablecoins field stale", (10100, 0, 10), "SC", 100, rate=(100, 1), cont=bank(20200, 0, 10)),
    R("reservecoins field stale", (30300, 200, 10), "RC", 10, rate=(100, 1), cont=bank(40703, 200, 10)),
    R("continuation policy changed", (0, 0, 0), "RC", 10, cont=bank(10100, 0, 10, mph=MPH2)),
    R("continuation value short one", (0, 0, 0), "RC", 10, cont_value=10099),
    R("continuation wrong token", (0, 0, 0), "RC", 10,
      extra_outs=[txout(SCRIPT, 2_000_000, ((BASECS, b"BASEX", 10100),))], cont_value=0),
    R("continuation ada only", (0, 0, 0), "RC", 10, cont_value=0),
    R("continuation at other address", (0, 0, 0), "RC", 10, cont_addr=OTHER_ADDR),
    R("continuation datum by hash", (0, 0, 0), "RC", 10, cont="hash"),
    R("negative reservecoins after", (30300, 200, 10), "RC", -15, rate=(100, 1)),
    R("reserves below minimum ratio", (0, 0, 0), "SC", 1, rate=(100, 1)),
    R("reserves above maximum ratio", (100000, 0, 0), "SC", 10, rate=(1, 1)),
    R("redeem too many stablecoins", (100, 10, 5), "SC", -20),
    R("negative rate", (1000, 0, 0), "SC", 10, rate=(-1, 1)),
    R("zero denominator rate", (1000, 0, 0), "SC", 10, rate=(1, 0)),
    R("spent datum absent", (0, 0, 0), "RC", 10, slot_datum=None),
    R("spent datum malformed", (0, 0, 0), "RC", 10, slot_datum=C.i(7), datum=C.i(7)),
    R("unknown action tag", (0, 0, 0), "RC", 10,
      red=inp(C.Constr(2, (amt(10),)),
              smsg(bytes(SK.sign(msghash("RC-10-(2, 1)-1000")).signature),
                   msghash("RC-10-(2, 1)-1000"), obs(2, 1)))),
    R("redeemer missing signed message", (0, 0, 0), "RC", 10,
      red=C.Constr(0, (act_rc(10),))),
    R("own input missing", (0, 0, 0), "RC", 10, ref_tx=OTHER_TX),
    R("minting purpose", (0, 0, 0), "RC", 10, info=C.minting_script_info(MPH)),
    R("continuation carries old state", (0, 0, 0), "RC", 10, cont=bank(0, 0, 0)),
    R("negative reserves after", (50, 10, 0), "SC", -100, rate=(1, 1)),
    R("integer redeemer", (0, 0, 0), "RC", 10, red=C.i(1)),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
