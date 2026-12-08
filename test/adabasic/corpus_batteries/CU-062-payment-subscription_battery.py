# PROVENANCE (Wave 3d-3 re-expression, mechanically checked):
#   unit: CU-062-payment-subscription
#   original: Anastasia-Labs/payment-subscription @ b3bbba982d20610189c58cdddd39ef6e3554ee47 : validators/payment-multi-validator.ak
#   fetched blob sha: e8a772fc6f375cda1c2dc1b6a9ce879df1cf9d32 (origin: github; bytes fetched at the pinned commit)
#   source sha256: af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15 (== SOURCE.md / .abas header)
# DEPLOYMENT: the validator is parameterised over service_policy_id and
# account_policy_id (payment-multi-validator.ak:13). The battery instantiates
# them as 0x71*28 and 0x72*28 through the --params sidecar written next to the
# artifacts (the validator PARAMETERs ServicePolicyId and AccountPolicyId). The
# script's own hash and payment policy is 0x55*28.
# The checks live in lib/payment-subscription/payment-multi-validator/
# validation.ak and utils.ak (cited by basename, `validation.ak:N-M`,
# `utils.ak:N-M`); the Data types are common/types.ak:32-90, 94-104; the CIP-68
# prefixes common/cip68.ak (reference 000643b0, user 000de140, length 4) and the
# token-name swap common/utils.ak:4-18 are outside the fetched bytes.
# WIRE SHAPE (verified row-by-row against the fetched original and its library):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: payment-multi-validator.ak:48-54 KIND Option<PaymentValidatorDatum> = Payment Constr 0 [PaymentDatum Constr 0 [service_ref_tn, subscriber_ref_tn, start, end, original_end, List<Installment Constr 0 [claimable_at, claimable_amount]>]] | Penalty Constr 1 [PenaltyDatum Constr 0 [service_ref_tn, subscriber_ref_tn]] (types.ak:32-54); the service reference input carries ServiceDatum Constr 0 [fee_policy, fee_asset, fee, penalty_policy, penalty_asset, penalty_fee, interval_length, num_intervals, is_active] (types.ak:94-104)
#   redeemer: payment-multi-validator.ak:14-142 KIND mint MintPayment = InitSubscripton Constr 0 [3 ints] | TerminateSubscription Constr 1 [] (types.ak:56-63); spend SpendPayment = Extend Constr 0 [4 ints] | MerchantWithdraw Constr 1 [5 ints] | Unsubscribe Constr 2 [4 ints] | SubscriberWithdraw Constr 3 [3 ints] (types.ak:65-90); rows feed malformed twins (tag 4 / tag 2 mint / wrong arity / integer)
# WIRE-DATUM: Constr(tags=0|1;arity=1)|int|none @ payment-multi-validator.ak:48-54
# WIRE-REDEEMER: Constr(tags=0|1|2|3|4;arity=0|2|3|4|5)|int @ payment-multi-validator.ak:14-142
#   row 1: payment-multi-validator.ak:14-46
#   row 2: payment-multi-validator.ak:14-46
#   row 3: payment-multi-validator.ak:24-45
#   row 4: payment-multi-validator.ak:24-45
#   row 5: payment-multi-validator.ak:24-45
#   row 6: payment-multi-validator.ak:24-45
#   row 7: payment-multi-validator.ak:24-45
#   row 8: payment-multi-validator.ak:24-45
#   row 9: payment-multi-validator.ak:24-45
#   row 10: payment-multi-validator.ak:24-45
#   row 11: payment-multi-validator.ak:24-45
#   row 12: payment-multi-validator.ak:24-45
#   row 13: payment-multi-validator.ak:24-45
#   row 14: payment-multi-validator.ak:24-45
#   row 15: payment-multi-validator.ak:24-45
#   row 16: payment-multi-validator.ak:24-45
#   row 17: payment-multi-validator.ak:24-45
#   row 18: payment-multi-validator.ak:24-45
#   row 19: payment-multi-validator.ak:24-45
#   row 20: payment-multi-validator.ak:24-45
#   row 21: payment-multi-validator.ak:24-45
#   row 22: payment-multi-validator.ak:24-45
#   row 23: payment-multi-validator.ak:24-45
#   row 24: payment-multi-validator.ak:24-45
#   row 25: payment-multi-validator.ak:24-45
#   row 26: payment-multi-validator.ak:24-45
#   row 27: payment-multi-validator.ak:24-45
#   row 28: payment-multi-validator.ak:24-45
#   row 29: payment-multi-validator.ak:24-45
#   row 30: payment-multi-validator.ak:24-45
#   row 31: payment-multi-validator.ak:24-45
#   row 32: payment-multi-validator.ak:24-45
#   row 33: payment-multi-validator.ak:24-45
#   row 34: payment-multi-validator.ak:24-45
#   row 35: payment-multi-validator.ak:24-45
#   row 36: payment-multi-validator.ak:24-45
#   row 37: payment-multi-validator.ak:24-45
#   row 38: payment-multi-validator.ak:24-45
#   row 39: payment-multi-validator.ak:24-45
#   row 40: payment-multi-validator.ak:24-45
#   row 41: payment-multi-validator.ak:24-45
#   row 42: payment-multi-validator.ak:24-45
#   row 43: payment-multi-validator.ak:24-45
#   row 44: payment-multi-validator.ak:24-45
#   row 45: payment-multi-validator.ak:24-45
#   row 46: payment-multi-validator.ak:24-45
#   row 47: payment-multi-validator.ak:24-45
#   row 48: payment-multi-validator.ak:24-45
#   row 49: payment-multi-validator.ak:24-45
#   row 50: payment-multi-validator.ak:24-45
#   row 51: payment-multi-validator.ak:24-45
#   row 52: payment-multi-validator.ak:24-45
#   row 53: payment-multi-validator.ak:24-45
#   row 54: payment-multi-validator.ak:24-45
#   row 55: payment-multi-validator.ak:24-45
#   row 56: payment-multi-validator.ak:24-45
#   row 57: payment-multi-validator.ak:24-45
#   row 58: payment-multi-validator.ak:24-45
#   row 59: payment-multi-validator.ak:14-46
#   row 60: payment-multi-validator.ak:14-46
#   row 61: payment-multi-validator.ak:14-46
#   row 62: payment-multi-validator.ak:14-46
#   row 63: payment-multi-validator.ak:146-148
#   row 64: payment-multi-validator.ak:146-148
#   row 65: payment-multi-validator.ak:24-45
#   row 66: payment-multi-validator.ak:24-45
#   row 67: payment-multi-validator.ak:14-46
#   row 68: payment-multi-validator.ak:44
#   row 69: payment-multi-validator.ak:44
#   row 70: payment-multi-validator.ak:44
#   row 71: payment-multi-validator.ak:44
#   row 72: payment-multi-validator.ak:44
#   row 73: payment-multi-validator.ak:44
#   row 74: payment-multi-validator.ak:44
#   row 75: payment-multi-validator.ak:14-46
#   row 76: payment-multi-validator.ak:48-144
#   row 77: payment-multi-validator.ak:48-144
#   row 78: payment-multi-validator.ak:65-82
#   row 79: payment-multi-validator.ak:65-82
#   row 80: payment-multi-validator.ak:65-82
#   row 81: payment-multi-validator.ak:65-82
#   row 82: payment-multi-validator.ak:65-82
#   row 83: payment-multi-validator.ak:65-82
#   row 84: payment-multi-validator.ak:65-82
#   row 85: payment-multi-validator.ak:65-82
#   row 86: payment-multi-validator.ak:65-82
#   row 87: payment-multi-validator.ak:65-82
#   row 88: payment-multi-validator.ak:65-82
#   row 89: payment-multi-validator.ak:65-82
#   row 90: payment-multi-validator.ak:65-82
#   row 91: payment-multi-validator.ak:65-82
#   row 92: payment-multi-validator.ak:65-82
#   row 93: payment-multi-validator.ak:65-82
#   row 94: payment-multi-validator.ak:65-82
#   row 95: payment-multi-validator.ak:65-82
#   row 96: payment-multi-validator.ak:65-82
#   row 97: payment-multi-validator.ak:65-82
#   row 98: payment-multi-validator.ak:65-82
#   row 99: payment-multi-validator.ak:65-82
#   row 100: payment-multi-validator.ak:65-82
#   row 101: payment-multi-validator.ak:65-82
#   row 102: payment-multi-validator.ak:65-82
#   row 103: payment-multi-validator.ak:65-82
#   row 104: payment-multi-validator.ak:65-82
#   row 105: payment-multi-validator.ak:65-82
#   row 106: payment-multi-validator.ak:65-82
#   row 107: payment-multi-validator.ak:65-82
#   row 108: payment-multi-validator.ak:65-82
#   row 109: payment-multi-validator.ak:65-82
#   row 110: payment-multi-validator.ak:65-82
#   row 111: payment-multi-validator.ak:65-82
#   row 112: payment-multi-validator.ak:65-82
#   row 113: payment-multi-validator.ak:65-82
#   row 114: payment-multi-validator.ak:65-82
#   row 115: payment-multi-validator.ak:65-82
#   row 116: payment-multi-validator.ak:65-82
#   row 117: payment-multi-validator.ak:65-82
#   row 118: payment-multi-validator.ak:65-82
#   row 119: payment-multi-validator.ak:54
#   row 120: payment-multi-validator.ak:48-144
#   row 121: payment-multi-validator.ak:48-144
#   row 122: payment-multi-validator.ak:48-144
#   row 123: payment-multi-validator.ak:48-144
#   row 124: payment-multi-validator.ak:65-82
#   row 125: payment-multi-validator.ak:146-148
#   row 126: payment-multi-validator.ak:14-46
#   row 127: payment-multi-validator.ak:48-144
#   row 128: payment-multi-validator.ak:83-104
#   row 129: payment-multi-validator.ak:83-104
#   row 130: payment-multi-validator.ak:83-104
#   row 131: payment-multi-validator.ak:83-104
#   row 132: payment-multi-validator.ak:83-104
#   row 133: payment-multi-validator.ak:83-104
#   row 134: payment-multi-validator.ak:83-104
#   row 135: payment-multi-validator.ak:83-104
#   row 136: payment-multi-validator.ak:83-104
#   row 137: payment-multi-validator.ak:83-104
#   row 138: payment-multi-validator.ak:83-104
#   row 139: payment-multi-validator.ak:83-104
#   row 140: payment-multi-validator.ak:83-104
#   row 141: payment-multi-validator.ak:83-104
#   row 142: payment-multi-validator.ak:83-104
#   row 143: payment-multi-validator.ak:83-104
#   row 144: payment-multi-validator.ak:83-104
#   row 145: payment-multi-validator.ak:83-104
#   row 146: payment-multi-validator.ak:83-104
#   row 147: payment-multi-validator.ak:83-104
#   row 148: payment-multi-validator.ak:83-104
#   row 149: payment-multi-validator.ak:83-104
#   row 150: payment-multi-validator.ak:83-104
#   row 151: payment-multi-validator.ak:83-104
#   row 152: payment-multi-validator.ak:83-104
#   row 153: payment-multi-validator.ak:83-104
#   row 154: payment-multi-validator.ak:83-104
#   row 155: payment-multi-validator.ak:83-104
#   row 156: payment-multi-validator.ak:83-104
#   row 157: payment-multi-validator.ak:83-104
#   row 158: payment-multi-validator.ak:83-104
#   row 159: payment-multi-validator.ak:83-104
#   row 160: payment-multi-validator.ak:83-104
#   row 161: payment-multi-validator.ak:83-104
#   row 162: payment-multi-validator.ak:83-104
#   row 163: payment-multi-validator.ak:83-104
#   row 164: payment-multi-validator.ak:83-104
#   row 165: payment-multi-validator.ak:83-104
#   row 166: payment-multi-validator.ak:83-104
#   row 167: payment-multi-validator.ak:83-104
#   row 168: payment-multi-validator.ak:83-104
#   row 169: payment-multi-validator.ak:83-104
#   row 170: payment-multi-validator.ak:83-104
#   row 171: payment-multi-validator.ak:83-104
#   row 172: payment-multi-validator.ak:83-104
#   row 173: payment-multi-validator.ak:83-104
#   row 174: payment-multi-validator.ak:83-104
#   row 175: payment-multi-validator.ak:54
#   row 176: payment-multi-validator.ak:48-144
#   row 177: payment-multi-validator.ak:48-144
#   row 178: payment-multi-validator.ak:83-104
#   row 179: payment-multi-validator.ak:83-104
#   row 180: payment-multi-validator.ak:83-104
#   row 181: payment-multi-validator.ak:83-104
#   row 182: payment-multi-validator.ak:83-104
#   row 183: payment-multi-validator.ak:83-104
#   row 184: payment-multi-validator.ak:83-104
#   row 185: payment-multi-validator.ak:83-104
#   row 186: payment-multi-validator.ak:83-104
#   row 187: payment-multi-validator.ak:83-104
#   row 188: payment-multi-validator.ak:48-144
#   row 189: payment-multi-validator.ak:105-125
#   row 190: payment-multi-validator.ak:105-125
#   row 191: payment-multi-validator.ak:105-125
#   row 192: payment-multi-validator.ak:105-125
#   row 193: payment-multi-validator.ak:105-125
#   row 194: payment-multi-validator.ak:105-125
#   row 195: payment-multi-validator.ak:105-125
#   row 196: payment-multi-validator.ak:105-125
#   row 197: payment-multi-validator.ak:105-125
#   row 198: payment-multi-validator.ak:105-125
#   row 199: payment-multi-validator.ak:105-125
#   row 200: payment-multi-validator.ak:105-125
#   row 201: payment-multi-validator.ak:105-125
#   row 202: payment-multi-validator.ak:105-125
#   row 203: payment-multi-validator.ak:105-125
#   row 204: payment-multi-validator.ak:105-125
#   row 205: payment-multi-validator.ak:105-125
#   row 206: payment-multi-validator.ak:105-125
#   row 207: payment-multi-validator.ak:105-125
#   row 208: payment-multi-validator.ak:105-125
#   row 209: payment-multi-validator.ak:105-125
#   row 210: payment-multi-validator.ak:105-125
#   row 211: payment-multi-validator.ak:105-125
#   row 212: payment-multi-validator.ak:105-125
#   row 213: payment-multi-validator.ak:105-125
#   row 214: payment-multi-validator.ak:105-125
#   row 215: payment-multi-validator.ak:105-125
#   row 216: payment-multi-validator.ak:105-125
#   row 217: payment-multi-validator.ak:105-125
#   row 218: payment-multi-validator.ak:105-125
#   row 219: payment-multi-validator.ak:105-125
#   row 220: payment-multi-validator.ak:105-125
#   row 221: payment-multi-validator.ak:105-125
#   row 222: payment-multi-validator.ak:105-125
#   row 223: payment-multi-validator.ak:105-125
#   row 224: payment-multi-validator.ak:105-125
#   row 225: payment-multi-validator.ak:105-125
#   row 226: payment-multi-validator.ak:105-125
#   row 227: payment-multi-validator.ak:105-125
#   row 228: payment-multi-validator.ak:105-125
#   row 229: payment-multi-validator.ak:105-125
#   row 230: payment-multi-validator.ak:48-144
#   row 231: payment-multi-validator.ak:105-125
#   row 232: payment-multi-validator.ak:54
#   row 233: payment-multi-validator.ak:48-144
#   row 234: payment-multi-validator.ak:48-144
#   row 235: payment-multi-validator.ak:126-142
#   row 236: payment-multi-validator.ak:126-142
#   row 237: payment-multi-validator.ak:126-142
#   row 238: payment-multi-validator.ak:126-142
#   row 239: payment-multi-validator.ak:126-142
#   row 240: payment-multi-validator.ak:126-142
#   row 241: payment-multi-validator.ak:126-142
#   row 242: payment-multi-validator.ak:126-142
#   row 243: payment-multi-validator.ak:126-142
#   row 244: payment-multi-validator.ak:126-142
#   row 245: payment-multi-validator.ak:126-142
#   row 246: payment-multi-validator.ak:126-142
#   row 247: payment-multi-validator.ak:126-142
#   row 248: payment-multi-validator.ak:126-142
#   row 249: payment-multi-validator.ak:126-142
#   row 250: payment-multi-validator.ak:126-142
#   row 251: payment-multi-validator.ak:126-142
#   row 252: payment-multi-validator.ak:126-142
#   row 253: payment-multi-validator.ak:126-142
#   row 254: payment-multi-validator.ak:54
#   row 255: payment-multi-validator.ak:126-142
#   row 256: payment-multi-validator.ak:146-148
#   row 257: payment-multi-validator.ak:146-148
#   row 258: payment-multi-validator.ak:146-148
#   row 259: payment-multi-validator.ak:48-144
"""Battery CU-062-payment-subscription (Wave 3d-3, FAITHFUL: 0 disclosed rows).

Oracle: the pinned validators/payment-multi-validator.ak @ b3bbba98 read with
its library (validation.ak, utils.ak, common/types.ak, common/utils.ak). One
Aiken multi-validator: a mint handler (InitSubscripton, TerminateSubscription,
:14-46) and a spend handler (Extend, MerchantWithdraw, Unsubscribe,
SubscriberWithdraw, :48-144); every other purpose fails (:146-148). Every row
verdict is read from those lines, never from the artifact.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from the
cited source lines) and the ARTIFACT's documented verdict; the harness asserts
the artifact behaves as documented at default and -O1.
"""
import json as _json
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-062-payment-subscription"
TAG = "cu062"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
SIDECAR = os.path.join(ART, "cu062.params.json")
with open(SIDECAR, "w") as _f:
    _json.dump({"ServicePolicyId": "71" * 28, "AccountPolicyId": "72" * 28}, _f)

# Keys, policies and ids. The validator parameters are the sidecar's
# service_policy_id (SP) and account_policy_id (AP); OWNP is the script's own
# hash, which is also its payment-token policy.
OWNP = bytes([0x55]) * 28
OWNP2 = bytes([0x56]) * 28
STAKE = bytes([0x66]) * 28
SP = bytes([0x71]) * 28
AP = bytes([0x72]) * 28
FP = bytes([0x73]) * 28          # fee policy of the token-fee service
PP = bytes([0x74]) * 28          # penalty policy of the token-fee service
XP = bytes([0x77]) * 28          # a foreign policy
MERCH = bytes([0x11]) * 28
SUBR = bytes([0x22]) * 28
PAYTN = b"subscription"
PFX_REF = bytes.fromhex("000643b0")
PFX_USER = bytes.fromhex("000de140")
SVC_REF = PFX_REF + b"svc"
SVC_USER = PFX_USER + b"svc"
SUB_REF = PFX_REF + b"sub"
SUB_USER = PFX_USER + b"sub"
SVC2_REF = PFX_REF + b"other"
SUB2_REF = PFX_REF + b"zzz"
USD = b"USD"
PEN = b"PEN"
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
TXID3 = bytes.fromhex("cc" * 32)
IL = 100_000
S = 1_000_000
E = S + 3 * IL
FEE = {"tok": 20, "ada": 2_000_000}
NO_DATUM = C.Constr(0, ())
HASH_DATUM = C.Constr(1, (C.b(bytes(32)),))


def inline(d):
    return C.Constr(2, (d,))


def key_addr(pkh, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), st))


def script_addr(h=OWNP, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def value(lovelace, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    pols = {}
    for pol, name, q in assets:
        pols.setdefault(pol, []).append((C.b(name), C.i(q)))
    for pol, toks in pols.items():
        pairs.append((C.b(pol), C.Map(tuple(toks))))
    return C.Map(tuple(pairs))


def txout(addr, val, datum=NO_DATUM):
    return C.Constr(0, (addr, val, datum, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def iv(lo, hi, hi_closed=False):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), hi_closed)))


def iv_from(lo):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.pos_inf(), True)))


def iv_to(hi):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(0, ()), True), C.bound(C.finite(hi), False)))


# ---- datums (types.ak:32-90, 94-104) --------------------------------------

def inst(at, amt):
    return C.Constr(0, (C.i(at), C.i(amt)))


def sched(start, il, n, fee):
    return [inst(start + k * il, fee) for k in range(1, n + 1)]


def PD(svc=SVC_REF, sub=SUB_REF, start=S, end=None, orig=None, insts=None, n=3, fee=20, il=IL):
    end = start + n * il if end is None else end
    orig = end if orig is None else orig
    insts = sched(start, il, n, fee) if insts is None else insts
    return C.Constr(0, (C.b(svc), C.b(sub), C.i(start), C.i(end), C.i(orig), C.List(tuple(insts))))


def PAY(pd):
    return C.Constr(0, (pd,))


def PENALTY(svc=SVC_REF, sub=SUB_REF):
    return C.Constr(1, (C.Constr(0, (C.b(svc), C.b(sub))),))


def SD(kind="tok", active=True, il=IL, n=3, pen_fee=None, fee=None):
    if kind == "tok":
        fp, fa, f, pp, pa, pf = FP, USD, FEE["tok"], PP, PEN, 5
    else:
        fp, fa, f, pp, pa, pf = b"", b"", FEE["ada"], b"", b"", 1_000_000
    f = f if fee is None else fee
    pf = pf if pen_fee is None else pen_fee
    return C.Constr(0, (C.b(fp), C.b(fa), C.i(f), C.b(pp), C.b(pa), C.i(pf), C.i(il), C.i(n), C.boolean(active)))


# ---- redeemers (types.ak:56-90) --------------------------------------------

def INITR(svc=0, sub=0, out=0):
    return C.Constr(0, (C.i(svc), C.i(sub), C.i(out)))


TERMR = C.Constr(1, ())


def EXTR(svc=0, pin=0, pout=0, add=2):
    return C.Constr(0, (C.i(svc), C.i(pin), C.i(pout), C.i(add)))


def MWR(svc=0, mer=1, pin=0, pout=0, n=1):
    return C.Constr(1, (C.i(svc), C.i(mer), C.i(pin), C.i(pout), C.i(n)))


def UNSR(svc=0, sub=1, pin=0, pen=0):
    return C.Constr(2, (C.i(svc), C.i(sub), C.i(pin), C.i(pen)))


def SWR(svc=0, sub=1, pin=0):
    return C.Constr(3, (C.i(svc), C.i(sub), C.i(pin)))


# ---- values and UTxOs ---------------------------------------------------------

def pval(kind, fee_amt, own=1, extra=(), lovelace=None):
    """A payment UTxO value: ada, the fee asset, the payment token."""
    assets = list(extra)
    if kind == "tok":
        assets = [(FP, USD, fee_amt)] + assets
        ll = 2_000_000 if lovelace is None else lovelace
    else:
        ll = fee_amt if lovelace is None else lovelace
    if own:
        assets.append((OWNP, PAYTN, own))
    return value(ll, assets)


def pay_in(pd, kind="tok", fee_amt=60, own=1, addr=None, datum="auto", val=None, txid=TXID, idx=0):
    if datum == "auto":
        datum = inline(PAY(pd))
    return txin(txid, idx, txout(script_addr() if addr is None else addr,
                                 pval(kind, fee_amt, own) if val is None else val, datum))


def svc_in(sd, tn=SVC_REF, pol=SP, q=1, datum="auto", txid=TXID3, idx=0, addr=None):
    if datum == "auto":
        datum = inline(sd)
    assets = [(pol, tn, q)] if q else []
    return txin(txid, idx, txout(script_addr(OWNP2) if addr is None else addr, value(2_000_000, assets), datum))


def holder_in(pkh, assets, txid=TXID2, idx=0):
    return txin(txid, idx, txout(key_addr(pkh), value(5_000_000, assets)))


def foreign_script_in(txid=TXID2, idx=9):
    return txin(txid, idx, txout(script_addr(OWNP2), value(3_000_000), inline(C.i(0))))


def foreign_out(lovelace=1_000_000):
    return txout(key_addr(MERCH), value(lovelace))


def mint_ctx(red, inputs, refs, outputs, mint, validity, purpose=None):
    info = C.tx_info(inputs=inputs, reference_inputs=refs, outputs=outputs, mint=mint, validity=validity)
    return C.script_context(info, red, purpose if purpose is not None else C.minting_script_info(OWNP))


def spend_ctx(red, inputs, refs, outputs, datum, mint=None, validity=None, purpose=None, ref=(TXID, 0)):
    info = C.tx_info(inputs=inputs, reference_inputs=refs, outputs=outputs, mint=mint,
                     validity=iv(1_000_000, 1_001_000) if validity is None else validity)
    si = purpose if purpose is not None else C.spending_script_info(ref[0], ref[1], datum)
    return C.script_context(info, red, si)


def pick(ov, key, default):
    return ov[key] if key in ov else default


# ---- scenarios ------------------------------------------------------------------

def INIT(kind="tok", **ov):
    """Mint InitSubscripton (validation.ak:96-211). Returns (ctx, datum, redeemer)."""
    f = FEE[kind]
    n = pick(ov, "n", 3)
    pd = pick(ov, "pd", PD(n=n, fee=f))
    sd = pick(ov, "sd", SD(kind, n=n))
    sub_assets = pick(ov, "sub_assets", [(AP, SUB_USER, 1)])
    sub_in = holder_in(SUBR, sub_assets, idx=1)
    svc = pick(ov, "svc_in", svc_in(sd))
    paid = pick(ov, "paid", n * f)
    own = pick(ov, "own", 1)
    extra = pick(ov, "extra", ())
    pay_val = pick(ov, "pay_val", pval(kind, paid, own=own, extra=extra))
    pay_out = txout(pick(ov, "addr", script_addr()), pay_val, pick(ov, "pdatum", inline(PAY(pd))))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [sub_in])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    outputs = pick(ov, "outputs", pick(ov, "pre_out", []) + [pay_out])
    mint = pick(ov, "mint", C.mint_value(OWNP, PAYTN, 1))
    validity = pick(ov, "validity", iv(S - 100_000, S))
    red = pick(ov, "red", INITR(pick(ov, "svc_idx", 0), pick(ov, "sub_idx", 0), pick(ov, "out_idx", 0)))
    return mint_ctx(red, inputs, refs, outputs, mint, validity, ov.get("purpose")), None, red


def TERM(**ov):
    """Mint TerminateSubscription (validation.ak:214-220)."""
    red = pick(ov, "red", TERMR)
    mint = pick(ov, "mint", C.mint_value(OWNP, PAYTN, -1))
    return mint_ctx(red, [foreign_script_in()], [], [foreign_out()], mint, iv(S, S + 1000), ov.get("purpose")), None, red


def EXT(kind="tok", **ov):
    """Spend Extend (validation.ak:223-312): three installments extended by two."""
    f = FEE[kind]
    add = pick(ov, "add", 2)
    old_pd = pick(ov, "old_pd", PD(fee=f))
    new_end = pick(ov, "new_end", E + 2 * IL)
    new_insts = pick(ov, "new_insts", sched(S, IL, 3, f) + [inst(E + IL, f), inst(E + 2 * IL, f)])
    new_pd = pick(ov, "new_pd", PD(start=S, end=new_end, orig=E, insts=new_insts))
    sd = pick(ov, "sd", SD(kind))
    old_amt = pick(ov, "old_amt", 3 * f)
    new_amt = pick(ov, "new_amt", 5 * f)
    own_in = pick(ov, "own_in", 1)
    pin = pay_in(old_pd, kind, old_amt, own=own_in, addr=ov.get("in_addr"), datum=pick(ov, "in_datum", "auto"))
    svc = pick(ov, "svc_in", svc_in(sd, tn=pick(ov, "svc_tn", SVC_REF)))
    out_val = pick(ov, "out_val", pval(kind, new_amt, own=pick(ov, "own_out", 1), extra=pick(ov, "extra", ())))
    out = txout(pick(ov, "addr", script_addr()), out_val, pick(ov, "pdatum", inline(PAY(new_pd))))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    outputs = pick(ov, "outputs", pick(ov, "pre_out", []) + [out])
    red = pick(ov, "red", EXTR(pick(ov, "svc_idx", 0), pick(ov, "pin", 0), pick(ov, "pout", 0), add))
    datum = pick(ov, "datum", PAY(old_pd))
    return spend_ctx(red, inputs, refs, outputs, datum, ov.get("mint"), ov.get("validity"), ov.get("purpose"),
                     pick(ov, "ref", (TXID, 0))), datum, red


def MW(kind="tok", **ov):
    """Spend MerchantWithdraw (validation.ak:315-480), Payment datum: one installment withdrawn."""
    f = FEE[kind]
    n = pick(ov, "n", 1)
    old_pd = pick(ov, "old_pd", PD(fee=f))
    new_insts = pick(ov, "new_insts", old_pd.fields[5].items[n:] if n > 0 else old_pd.fields[5].items)
    new_pd = pick(ov, "new_pd", PD(start=S, end=E, orig=E, insts=list(new_insts)))
    sd = pick(ov, "sd", SD(kind))
    old_amt = pick(ov, "old_amt", 3 * f)
    new_amt = pick(ov, "new_amt", old_amt - n * f)
    pin = pay_in(old_pd, kind, old_amt, own=pick(ov, "own_in", 1), addr=ov.get("in_addr"))
    mer = holder_in(MERCH, pick(ov, "mer_assets", [(SP, SVC_USER, 1)]), idx=1)
    svc = pick(ov, "svc_in", svc_in(sd, tn=pick(ov, "svc_tn", SVC_REF)))
    out_val = pick(ov, "out_val", pval(kind, new_amt, own=pick(ov, "own_out", 1), extra=pick(ov, "extra", ())))
    out = txout(pick(ov, "addr", script_addr()), out_val, pick(ov, "pdatum", inline(PAY(new_pd))))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin, mer])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    outputs = pick(ov, "outputs", pick(ov, "pre_out", []) + [out])
    red = pick(ov, "red", MWR(pick(ov, "svc_idx", 0), pick(ov, "mer", 1), pick(ov, "pin", 0), pick(ov, "pout", 0), n))
    datum = pick(ov, "datum", PAY(old_pd))
    low = pick(ov, "low", 1_150_000)
    validity = pick(ov, "validity", iv(low, low + 10_000))
    return spend_ctx(red, inputs, refs, outputs, datum, ov.get("mint"), validity, ov.get("purpose"),
                     pick(ov, "ref", (TXID, 0))), datum, red


def MWP(kind="tok", **ov):
    """Spend MerchantWithdraw with a Penalty datum: the payment token is burnt."""
    datum = pick(ov, "datum", PENALTY())
    sd = pick(ov, "sd", SD(kind))
    pin = pay_in(None, kind, 60, own=pick(ov, "own_in", 1), datum=inline(datum), addr=ov.get("in_addr"))
    mer = holder_in(MERCH, pick(ov, "mer_assets", [(SP, SVC_USER, 1)]), idx=1)
    svc = pick(ov, "svc_in", svc_in(sd))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin, mer])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    red = pick(ov, "red", MWR(pick(ov, "svc_idx", 0), 1, pick(ov, "pin", 0), 0, 1))
    mint = pick(ov, "mint", C.mint_value(OWNP, PAYTN, -1))
    return spend_ctx(red, inputs, refs, pick(ov, "outputs", []), datum, mint, ov.get("validity", iv(1_150_000, 1_160_000)),
                     ov.get("purpose"), pick(ov, "ref", (TXID, 0))), datum, red


def UNS(kind="tok", **ov):
    """Spend Unsubscribe (validation.ak:483-604). Default: the penalty exit before the original end."""
    f = FEE[kind]
    pd = pick(ov, "pd", PD(fee=f))
    sd = pick(ov, "sd", SD(kind))
    pen_asset = (PP, PEN, pick(ov, "pen_amt", 5)) if kind == "tok" else None
    out_ll = pick(ov, "out_ll", 2_000_000 if kind == "tok" else 1_000_000)
    pen_val = pick(ov, "pen_val", value(out_ll, [pen_asset] if (kind == "tok" and pick(ov, "pen_amt", 5)) else []))
    pen_out = txout(pick(ov, "addr", script_addr()), pen_val, pick(ov, "pdatum", inline(PENALTY(*ov.get("pen_names", (SVC_REF, SUB_REF))))))
    pin = pay_in(pd, kind, 60, own=pick(ov, "own_in", 1), addr=ov.get("in_addr"))
    sub = holder_in(SUBR, pick(ov, "sub_assets", [(AP, SUB_USER, 1)]), idx=1)
    svc = pick(ov, "svc_in", svc_in(sd, tn=pick(ov, "svc_tn", SVC_REF)))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin, sub])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    outputs = pick(ov, "outputs", pick(ov, "pre_out", []) + [pen_out])
    red = pick(ov, "red", UNSR(pick(ov, "svc_idx", 0), pick(ov, "sub", 1), pick(ov, "pin", 0), pick(ov, "pen", 0)))
    datum = pick(ov, "datum", PAY(pd))
    low = pick(ov, "low", 1_100_000)
    validity = pick(ov, "validity", iv(low, low + 10_000))
    return spend_ctx(red, inputs, refs, outputs, datum, ov.get("mint"), validity, ov.get("purpose"),
                     pick(ov, "ref", (TXID, 0))), datum, red


def SW(kind="tok", **ov):
    """Spend SubscriberWithdraw (validation.ak:607-686): service inactive, payment token burnt."""
    pd = pick(ov, "pd", PD(fee=FEE[kind]))
    sd = pick(ov, "sd", SD(kind, active=False))
    datum = pick(ov, "datum", PAY(pd))
    pin = pay_in(pd, kind, 60, own=pick(ov, "own_in", 1), addr=ov.get("in_addr"), datum=inline(PAY(pd) if datum is None else datum))
    sub = holder_in(SUBR, pick(ov, "sub_assets", [(AP, SUB_USER, 1)]), idx=1)
    svc = pick(ov, "svc_in", svc_in(sd, tn=pick(ov, "svc_tn", SVC_REF)))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin, sub])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    red = pick(ov, "red", SWR(pick(ov, "svc_idx", 0), pick(ov, "sub", 1), pick(ov, "pin", 0)))
    mint = pick(ov, "mint", C.mint_value(OWNP, PAYTN, -1))
    return spend_ctx(red, inputs, refs, pick(ov, "outputs", []), datum, mint, ov.get("validity"),
                     ov.get("purpose"), pick(ov, "ref", (TXID, 0))), datum, red


def mint_of(*entries):
    """A mint Value of (policy, name, qty) entries."""
    pols = {}
    for pol, name, q in entries:
        pols.setdefault(pol, []).append((C.b(name), C.i(q)))
    return C.Map(tuple((C.b(p), C.Map(tuple(t))) for p, t in pols.items()))


def value_raw(entries):
    """A Value from (policy, [(name, qty), ...]) entries, verbatim."""
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))) for p, toks in entries))




cases = [
    ("init subscription with a token fee and three installments", INIT()[0], INIT()[1], INIT()[2], "accept", "accept"),  # validation.ak:96-211; payment-multi-validator.ak:14-46
    ("init subscription with an ada fee", INIT("ada")[0], INIT("ada")[1], INIT("ada")[2], "accept", "accept"),  # validation.ak:96-211; payment-multi-validator.ak:14-46
    ("init validity upper bound closed, closure unread", INIT(validity=iv(S - 100_000, S, True))[0], INIT(validity=iv(S - 100_000, S, True))[1], INIT(validity=iv(S - 100_000, S, True))[2], "accept", "accept"),  # payment-multi-validator.ak:24-45; validation.ak:24-27; validation.ak:150
    ("init start after the validity upper bound", INIT(validity=iv(S - 200_000, S - 1))[0], INIT(validity=iv(S - 200_000, S - 1))[1], INIT(validity=iv(S - 200_000, S - 1))[2], "accept", "accept"),  # payment-multi-validator.ak:24-45; utils.ak:17
    ("init start before the validity upper bound", INIT(validity=iv(S, S + 1))[0], INIT(validity=iv(S, S + 1))[1], INIT(validity=iv(S, S + 1))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:17
    ("init validity upper bound infinite", INIT(validity=iv_from(S - 100_000))[0], INIT(validity=iv_from(S - 100_000))[1], INIT(validity=iv_from(S - 100_000))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:24-27; validation.ak:150
    ("init subscription length differs from the service interval product", INIT(pd=PD(n=4, fee=20))[0], INIT(pd=PD(n=4, fee=20))[1], INIT(pd=PD(n=4, fee=20))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:18-19
    ("init original end differs from the end", INIT(pd=PD(orig=E + 1))[0], INIT(pd=PD(orig=E + 1))[1], INIT(pd=PD(orig=E + 1))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:20
    ("init middle installment amount wrong", INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL, 21), inst(S + 3 * IL, 20)]))[0], INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL, 21), inst(S + 3 * IL, 20)]))[1], INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL, 21), inst(S + 3 * IL, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:21-35
    ("init middle installment time wrong", INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL + 1, 20), inst(S + 3 * IL, 20)]))[0], INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL + 1, 20), inst(S + 3 * IL, 20)]))[1], INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL + 1, 20), inst(S + 3 * IL, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:21-35
    ("init last installment before the end", INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL, 20), inst(S + 3 * IL - 1, 20)]))[0], INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL, 20), inst(S + 3 * IL - 1, 20)]))[1], INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL, 20), inst(S + 3 * IL - 1, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:21-35
    ("init one installment missing", INIT(pd=PD(insts=sched(S, IL, 2, 20)))[0], INIT(pd=PD(insts=sched(S, IL, 2, 20)))[1], INIT(pd=PD(insts=sched(S, IL, 2, 20)))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:21-35
    ("init one installment extra", INIT(pd=PD(insts=[inst(S, 20)] + sched(S, IL, 3, 20)))[0], INIT(pd=PD(insts=[inst(S, 20)] + sched(S, IL, 3, 20)))[1], INIT(pd=PD(insts=[inst(S, 20)] + sched(S, IL, 3, 20)))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:21-35
    ("init no installments", INIT(pd=PD(insts=[]))[0], INIT(pd=PD(insts=[]))[1], INIT(pd=PD(insts=[]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:21-35
    ("init installments out of order", INIT(pd=PD(insts=[inst(S + 2 * IL, 20), inst(S + IL, 20), inst(S + 3 * IL, 20)]))[0], INIT(pd=PD(insts=[inst(S + 2 * IL, 20), inst(S + IL, 20), inst(S + 3 * IL, 20)]))[1], INIT(pd=PD(insts=[inst(S + 2 * IL, 20), inst(S + IL, 20), inst(S + 3 * IL, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:21-35
    ("init inactive service", INIT(sd=SD("tok", active=False))[0], INIT(sd=SD("tok", active=False))[1], INIT(sd=SD("tok", active=False))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:158-165; validation.ak:203-210
    ("init subscriber input holds no user token", INIT(sub_assets=[])[0], INIT(sub_assets=[])[1], INIT(sub_assets=[])[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:130-139
    ("init subscriber holds the reference prefixed name", INIT(sub_assets=[(AP, SUB_REF, 1)])[0], INIT(sub_assets=[(AP, SUB_REF, 1)])[1], INIT(sub_assets=[(AP, SUB_REF, 1)])[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:130-139
    ("init subscriber token under the service policy", INIT(sub_assets=[(SP, SUB_USER, 1)])[0], INIT(sub_assets=[(SP, SUB_USER, 1)])[1], INIT(sub_assets=[(SP, SUB_USER, 1)])[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:134-139
    ("init subscriber holds two user tokens", INIT(sub_assets=[(AP, SUB_USER, 2)])[0], INIT(sub_assets=[(AP, SUB_USER, 2)])[1], INIT(sub_assets=[(AP, SUB_USER, 2)])[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:134-139
    ("init service token absent", INIT(svc_in=svc_in(SD(), q=0))[0], INIT(svc_in=svc_in(SD(), q=0))[1], INIT(svc_in=svc_in(SD(), q=0))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:141-146
    ("init service token under the account policy", INIT(svc_in=svc_in(SD(), pol=AP))[0], INIT(svc_in=svc_in(SD(), pol=AP))[1], INIT(svc_in=svc_in(SD(), pol=AP))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:141-146
    ("init service token quantity two", INIT(svc_in=svc_in(SD(), q=2))[0], INIT(svc_in=svc_in(SD(), q=2))[1], INIT(svc_in=svc_in(SD(), q=2))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:141-146
    ("init service token name differs from the datum", INIT(svc_in=svc_in(SD(), tn=SVC2_REF))[0], INIT(svc_in=svc_in(SD(), tn=SVC2_REF))[1], INIT(svc_in=svc_in(SD(), tn=SVC2_REF))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:141-146
    ("init payment output at a key address", INIT(addr=key_addr(SUBR))[0], INIT(addr=key_addr(SUBR))[1], INIT(addr=key_addr(SUBR))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:148-149
    ("init payment output at another script", INIT(addr=script_addr(OWNP2))[0], INIT(addr=script_addr(OWNP2))[1], INIT(addr=script_addr(OWNP2))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:148-149
    ("init payment output with a stake credential", INIT(addr=script_addr(stake=STAKE))[0], INIT(addr=script_addr(stake=STAKE))[1], INIT(addr=script_addr(stake=STAKE))[2], "accept", "accept"),  # payment-multi-validator.ak:24-45; validation.ak:148-149
    ("init payment output with a datum hash", INIT(pdatum=HASH_DATUM)[0], INIT(pdatum=HASH_DATUM)[1], INIT(pdatum=HASH_DATUM)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:112-117
    ("init payment output without a datum", INIT(pdatum=NO_DATUM)[0], INIT(pdatum=NO_DATUM)[1], INIT(pdatum=NO_DATUM)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:112-117
    ("init payment output datum is Penalty", INIT(pdatum=inline(PENALTY()))[0], INIT(pdatum=inline(PENALTY()))[1], INIT(pdatum=inline(PENALTY()))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:118
    ("init payment output datum is an integer", INIT(pdatum=inline(C.i(7)))[0], INIT(pdatum=inline(C.i(7)))[1], INIT(pdatum=inline(C.i(7)))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:118
    ("init output value with a foreign policy", INIT(extra=((XP, b'x', 1),))[0], INIT(extra=((XP, b'x', 1),))[1], INIT(extra=((XP, b'x', 1),))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:167-189
    ("init token fee one short", INIT(paid=59)[0], INIT(paid=59)[1], INIT(paid=59)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:173-176
    ("init token fee one over", INIT(paid=61)[0], INIT(paid=61)[1], INIT(paid=61)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:173-176
    ("init ada fee one lovelace short", INIT("ada", paid=5_999_999)[0], INIT("ada", paid=5_999_999)[1], INIT("ada", paid=5_999_999)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:173-176
    ("init ada fee one lovelace over", INIT("ada", paid=6_000_001)[0], INIT("ada", paid=6_000_001)[1], INIT("ada", paid=6_000_001)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:173-176
    ("init output lacks the payment token", INIT(own=0)[0], INIT(own=0)[1], INIT(own=0)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:177-179; validation.ak:191-197
    ("init output holds two payment tokens", INIT(own=2)[0], INIT(own=2)[1], INIT(own=2)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:177-179
    ("init output payment token under another name", INIT(pay_val=value(2_000_000, [(FP, USD, 60), (OWNP, b'other', 1)]))[0], INIT(pay_val=value(2_000_000, [(FP, USD, 60), (OWNP, b'other', 1)]))[1], INIT(pay_val=value(2_000_000, [(FP, USD, 60), (OWNP, b'other', 1)]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:177-179
    ("init fee entry holds two token names", INIT(pay_val=value(2_000_000, [(FP, USD, 60), (FP, b'EUR', 1), (OWNP, PAYTN, 1)]))[0], INIT(pay_val=value(2_000_000, [(FP, USD, 60), (FP, b'EUR', 1), (OWNP, PAYTN, 1)]))[1], INIT(pay_val=value(2_000_000, [(FP, USD, 60), (FP, b'EUR', 1), (OWNP, PAYTN, 1)]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:173-176
    ("init ada entry carries an extra token name", INIT(pay_val=value_raw([(b'', [(b'', 2_000_000), (b'x', 1)]), (FP, [(USD, 60)]), (OWNP, [(PAYTN, 1)])]))[0], INIT(pay_val=value_raw([(b'', [(b'', 2_000_000), (b'x', 1)]), (FP, [(USD, 60)]), (OWNP, [(PAYTN, 1)])]))[1], INIT(pay_val=value_raw([(b'', [(b'', 2_000_000), (b'x', 1)]), (FP, [(USD, 60)]), (OWNP, [(PAYTN, 1)])]))[2], "accept", "accept"),  # payment-multi-validator.ak:24-45; validation.ak:180-181
    ("init output value without an ada entry", INIT(pay_val=value_raw([(FP, [(USD, 60)]), (OWNP, [(PAYTN, 1)])]))[0], INIT(pay_val=value_raw([(FP, [(USD, 60)]), (OWNP, [(PAYTN, 1)])]))[1], INIT(pay_val=value_raw([(FP, [(USD, 60)]), (OWNP, [(PAYTN, 1)])]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:191-197
    ("init mint quantity two", INIT(mint=C.mint_value(OWNP, PAYTN, 2))[0], INIT(mint=C.mint_value(OWNP, PAYTN, 2))[1], INIT(mint=C.mint_value(OWNP, PAYTN, 2))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:199-200
    ("init mint another token name", INIT(mint=mint_of((OWNP, b'other', 1)))[0], INIT(mint=mint_of((OWNP, b'other', 1)))[1], INIT(mint=mint_of((OWNP, b'other', 1)))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:199-200
    ("init two token names minted under the policy", INIT(mint=mint_of((OWNP, PAYTN, 1), (OWNP, b'other', 1)))[0], INIT(mint=mint_of((OWNP, PAYTN, 1), (OWNP, b'other', 1)))[1], INIT(mint=mint_of((OWNP, PAYTN, 1), (OWNP, b'other', 1)))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:199
    ("init nothing minted", INIT(mint=C.Map(()))[0], INIT(mint=C.Map(()))[1], INIT(mint=C.Map(()))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:199
    ("init token minted under a foreign policy only", INIT(mint=mint_of((XP, PAYTN, 1)))[0], INIT(mint=mint_of((XP, PAYTN, 1)))[1], INIT(mint=mint_of((XP, PAYTN, 1)))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:199
    ("init foreign policy minted alongside", INIT(mint=mint_of((OWNP, PAYTN, 1), (XP, b'x', 5)))[0], INIT(mint=mint_of((OWNP, PAYTN, 1), (XP, b'x', 5)))[1], INIT(mint=mint_of((OWNP, PAYTN, 1), (XP, b'x', 5)))[2], "accept", "accept"),  # payment-multi-validator.ak:24-45; validation.ak:199-200
    ("init entries at index one behind foreign entries", INIT(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], sub_idx=1, svc_idx=1, out_idx=1)[0], INIT(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], sub_idx=1, svc_idx=1, out_idx=1)[1], INIT(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], sub_idx=1, svc_idx=1, out_idx=1)[2], "accept", "accept"),  # payment-multi-validator.ak:24-45; validation.ak:109; validation.ak:112-117; validation.ak:120-127
    ("init subscriber index points at a foreign input", INIT(pre_in=[foreign_script_in()], sub_idx=0)[0], INIT(pre_in=[foreign_script_in()], sub_idx=0)[1], INIT(pre_in=[foreign_script_in()], sub_idx=0)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:109-110
    ("init service index out of range", INIT(svc_idx=5)[0], INIT(svc_idx=5)[1], INIT(svc_idx=5)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:120-127
    ("init service index negative", INIT(svc_idx=-1)[0], INIT(svc_idx=-1)[1], INIT(svc_idx=-1)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:120-127
    ("init subscriber index out of range", INIT(sub_idx=5)[0], INIT(sub_idx=5)[1], INIT(sub_idx=5)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:109
    ("init payment output index out of range", INIT(out_idx=5)[0], INIT(out_idx=5)[1], INIT(out_idx=5)[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:112-117
    ("init service datum not inline", INIT(svc_in=svc_in(SD(), datum=NO_DATUM))[0], INIT(svc_in=svc_in(SD(), datum=NO_DATUM))[1], INIT(svc_in=svc_in(SD(), datum=NO_DATUM))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:120-127
    ("init service datum with eight fields", INIT(svc_in=svc_in(C.Constr(0, SD().fields[:8])))[0], INIT(svc_in=svc_in(C.Constr(0, SD().fields[:8])))[1], INIT(svc_in=svc_in(C.Constr(0, SD().fields[:8])))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:128
    ("init payment datum with five fields", INIT(pdatum=inline(PAY(C.Constr(0, PD().fields[:5]))))[0], INIT(pdatum=inline(PAY(C.Constr(0, PD().fields[:5]))))[1], INIT(pdatum=inline(PAY(C.Constr(0, PD().fields[:5]))))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; validation.ak:118
    ("init payment datum installment is an integer", INIT(pd=PD(insts=[inst(S + IL, 20), C.i(5), inst(S + 3 * IL, 20)]))[0], INIT(pd=PD(insts=[inst(S + IL, 20), C.i(5), inst(S + 3 * IL, 20)]))[1], INIT(pd=PD(insts=[inst(S + IL, 20), C.i(5), inst(S + 3 * IL, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:24-45; utils.ak:21-35
    ("init with the terminate redeemer and a positive mint", INIT(red=TERMR)[0], INIT(red=TERMR)[1], INIT(red=TERMR)[2], "reject", "reject"),  # validation.ak:214-220; payment-multi-validator.ak:14-46
    ("init with an integer redeemer", INIT(red=C.i(0))[0], INIT(red=C.i(0))[1], INIT(red=C.i(0))[2], "reject", "reject"),  # payment-multi-validator.ak:14-46
    ("init redeemer with two fields", INIT(red=C.Constr(0, (C.i(0), C.i(0))))[0], INIT(red=C.Constr(0, (C.i(0), C.i(0))))[1], INIT(red=C.Constr(0, (C.i(0), C.i(0))))[2], "reject", "reject"),  # payment-multi-validator.ak:14-46
    ("init redeemer with tag two", INIT(red=C.Constr(2, ()))[0], INIT(red=C.Constr(2, ()))[1], INIT(red=C.Constr(2, ()))[2], "reject", "reject"),  # payment-multi-validator.ak:14-46
    ("init in a rewarding context", INIT(purpose=C.rewarding_script_info())[0], INIT(purpose=C.rewarding_script_info())[1], INIT(purpose=C.rewarding_script_info())[2], "reject", "reject"),  # payment-multi-validator.ak:146-148
    ("init in a certifying context", INIT(purpose=C.certifying_script_info())[0], INIT(purpose=C.certifying_script_info())[1], INIT(purpose=C.certifying_script_info())[2], "reject", "reject"),  # payment-multi-validator.ak:146-148
    ("init subscriber reference name shorter than the prefix", INIT(pd=PD(sub=b'ab'), sub_assets=[(AP, PFX_USER, 1)])[0], INIT(pd=PD(sub=b'ab'), sub_assets=[(AP, PFX_USER, 1)])[1], INIT(pd=PD(sub=b'ab'), sub_assets=[(AP, PFX_USER, 1)])[2], "accept", "accept"),  # payment-multi-validator.ak:24-45; validation.ak:130-139; common/utils.ak:4-18
    ("init one interval service", INIT(n=1)[0], INIT(n=1)[1], INIT(n=1)[2], "accept", "accept"),  # payment-multi-validator.ak:24-45; validation.ak:96-211; utils.ak:17-35
    ("terminate burns one payment token", TERM()[0], TERM()[1], TERM()[2], "accept", "accept"),  # validation.ak:214-220; payment-multi-validator.ak:14-46
    ("terminate mints one payment token", TERM(mint=C.mint_value(OWNP, PAYTN, 1))[0], TERM(mint=C.mint_value(OWNP, PAYTN, 1))[1], TERM(mint=C.mint_value(OWNP, PAYTN, 1))[2], "reject", "reject"),  # payment-multi-validator.ak:44; validation.ak:218
    ("terminate burns two payment tokens", TERM(mint=C.mint_value(OWNP, PAYTN, -2))[0], TERM(mint=C.mint_value(OWNP, PAYTN, -2))[1], TERM(mint=C.mint_value(OWNP, PAYTN, -2))[2], "reject", "reject"),  # payment-multi-validator.ak:44; validation.ak:218
    ("terminate burns another token name", TERM(mint=mint_of((OWNP, b'other', -1)))[0], TERM(mint=mint_of((OWNP, b'other', -1)))[1], TERM(mint=mint_of((OWNP, b'other', -1)))[2], "reject", "reject"),  # payment-multi-validator.ak:44; validation.ak:218-219
    ("terminate burns two token names", TERM(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', -1)))[0], TERM(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', -1)))[1], TERM(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', -1)))[2], "reject", "reject"),  # payment-multi-validator.ak:44; validation.ak:218
    ("terminate nothing minted", TERM(mint=C.Map(()))[0], TERM(mint=C.Map(()))[1], TERM(mint=C.Map(()))[2], "reject", "reject"),  # payment-multi-validator.ak:44; validation.ak:218
    ("terminate burn under a foreign policy only", TERM(mint=mint_of((XP, PAYTN, -1)))[0], TERM(mint=mint_of((XP, PAYTN, -1)))[1], TERM(mint=mint_of((XP, PAYTN, -1)))[2], "reject", "reject"),  # payment-multi-validator.ak:44; validation.ak:218
    ("terminate foreign mint alongside the burn", TERM(mint=mint_of((OWNP, PAYTN, -1), (XP, b'x', 3)))[0], TERM(mint=mint_of((OWNP, PAYTN, -1), (XP, b'x', 3)))[1], TERM(mint=mint_of((OWNP, PAYTN, -1), (XP, b'x', 3)))[2], "accept", "accept"),  # payment-multi-validator.ak:44; validation.ak:218-219
    ("terminate with an integer redeemer", TERM(red=C.i(1))[0], TERM(red=C.i(1))[1], TERM(red=C.i(1))[2], "reject", "reject"),  # payment-multi-validator.ak:14-46
    ("extend by two intervals with a token fee", EXT()[0], EXT()[1], EXT()[2], "accept", "accept"),  # validation.ak:223-312; payment-multi-validator.ak:48-144
    ("extend by two intervals with an ada fee", EXT("ada")[0], EXT("ada")[1], EXT("ada")[2], "accept", "accept"),  # validation.ak:223-312; payment-multi-validator.ak:48-144
    ("extend paying more than required", EXT(new_amt=140)[0], EXT(new_amt=140)[1], EXT(new_amt=140)[2], "accept", "accept"),  # payment-multi-validator.ak:65-82; utils.ak:76-77
    ("extend output with a stake credential", EXT(addr=script_addr(stake=STAKE))[0], EXT(addr=script_addr(stake=STAKE))[1], EXT(addr=script_addr(stake=STAKE))[2], "accept", "accept"),  # payment-multi-validator.ak:65-82; validation.ak:270-271
    ("extend rewriting the old installments in the new datum", EXT(new_insts=[inst(1, 1)] + sched(S, IL, 3, 20)[1:] + [inst(E + IL, 20), inst(E + 2 * IL, 20)])[0], EXT(new_insts=[inst(1, 1)] + sched(S, IL, 3, 20)[1:] + [inst(E + IL, 20), inst(E + 2 * IL, 20)])[1], EXT(new_insts=[inst(1, 1)] + sched(S, IL, 3, 20)[1:] + [inst(E + IL, 20), inst(E + 2 * IL, 20)])[2], "accept", "accept"),  # payment-multi-validator.ak:65-82; utils.ak:66-74; utils.ak:79-80
    ("extend input without the payment token", EXT(own_in=0)[0], EXT(own_in=0)[1], EXT(own_in=0)[2], "accept", "accept"),  # payment-multi-validator.ak:65-82; validation.ak:237-241
    ("extend by one interval", EXT(add=1, new_end=E + IL, new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20)], new_amt=80)[0], EXT(add=1, new_end=E + IL, new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20)], new_amt=80)[1], EXT(add=1, new_end=E + IL, new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20)], new_amt=80)[2], "accept", "accept"),  # payment-multi-validator.ak:65-82; utils.ak:64-65; utils.ak:81-95
    ("extend entries at index one behind foreign entries", EXT(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, pin=1, pout=1)[0], EXT(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, pin=1, pout=1)[1], EXT(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, pin=1, pout=1)[2], "accept", "accept"),  # payment-multi-validator.ak:65-82; validation.ak:237-240; validation.ak:245-252; validation.ak:261-266
    ("extend gain one short", EXT(new_amt=99)[0], EXT(new_amt=99)[1], EXT(new_amt=99)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:76-77
    ("extend gain zero", EXT(new_amt=60)[0], EXT(new_amt=60)[1], EXT(new_amt=60)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:51
    ("extend value decreases", EXT(new_amt=50)[0], EXT(new_amt=50)[1], EXT(new_amt=50)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:51
    ("extend zero intervals", EXT(add=0, new_end=E, new_insts=sched(S, IL, 3, 20), new_amt=100)[0], EXT(add=0, new_end=E, new_insts=sched(S, IL, 3, 20), new_amt=100)[1], EXT(add=0, new_end=E, new_insts=sched(S, IL, 3, 20), new_amt=100)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:51
    ("extend negative intervals", EXT(add=-1, new_end=E - IL, new_insts=sched(S, IL, 2, 20), new_amt=100)[0], EXT(add=-1, new_end=E - IL, new_insts=sched(S, IL, 2, 20), new_amt=100)[1], EXT(add=-1, new_end=E - IL, new_insts=sched(S, IL, 2, 20), new_amt=100)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:51
    ("extend new end off by one", EXT(new_end=E + 2 * IL + 1)[0], EXT(new_end=E + 2 * IL + 1)[1], EXT(new_end=E + 2 * IL + 1)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:64-74
    ("extend new datum start changed", EXT(new_pd=PD(start=S + 1, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[0], EXT(new_pd=PD(start=S + 1, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[1], EXT(new_pd=PD(start=S + 1, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:66-74
    ("extend new datum original end changed", EXT(new_pd=PD(start=S, end=E + 2 * IL, orig=E + 1, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[0], EXT(new_pd=PD(start=S, end=E + 2 * IL, orig=E + 1, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[1], EXT(new_pd=PD(start=S, end=E + 2 * IL, orig=E + 1, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:66-74
    ("extend new datum service token name changed", EXT(new_pd=PD(svc=SVC2_REF, start=S, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[0], EXT(new_pd=PD(svc=SVC2_REF, start=S, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[1], EXT(new_pd=PD(svc=SVC2_REF, start=S, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:66-74
    ("extend new datum subscriber token name changed", EXT(new_pd=PD(sub=SUB2_REF, start=S, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[0], EXT(new_pd=PD(sub=SUB2_REF, start=S, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[1], EXT(new_pd=PD(sub=SUB2_REF, start=S, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)]))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:66-74
    ("extend new installment amount wrong", EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 21)])[0], EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 21)])[1], EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 21)])[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:81-95
    ("extend new installment time wrong", EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL + 1, 20)])[0], EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL + 1, 20)])[1], EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL + 1, 20)])[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:81-95
    ("extend one new installment missing", EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + 2 * IL, 20)])[0], EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + 2 * IL, 20)])[1], EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + 2 * IL, 20)])[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:79-95
    ("extend one new installment extra", EXT(new_insts=sched(S, IL, 3, 20) + [inst(E, 20), inst(E + IL, 20), inst(E + 2 * IL, 20)])[0], EXT(new_insts=sched(S, IL, 3, 20) + [inst(E, 20), inst(E + IL, 20), inst(E + 2 * IL, 20)])[1], EXT(new_insts=sched(S, IL, 3, 20) + [inst(E, 20), inst(E + IL, 20), inst(E + 2 * IL, 20)])[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:79-95
    ("extend new list shorter than the old list", EXT(new_insts=sched(S, IL, 2, 20))[0], EXT(new_insts=sched(S, IL, 2, 20))[1], EXT(new_insts=sched(S, IL, 2, 20))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:79-95
    ("extend inactive service", EXT(sd=SD("tok", active=False))[0], EXT(sd=SD("tok", active=False))[1], EXT(sd=SD("tok", active=False))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:273-278; validation.ak:302-307
    ("extend service token absent", EXT(svc_in=svc_in(SD(), q=0))[0], EXT(svc_in=svc_in(SD(), q=0))[1], EXT(svc_in=svc_in(SD(), q=0))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:253-258
    ("extend service token for another name", EXT(svc_tn=SVC2_REF)[0], EXT(svc_tn=SVC2_REF)[1], EXT(svc_tn=SVC2_REF)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:253-258
    ("extend service index out of range", EXT(svc_idx=4)[0], EXT(svc_idx=4)[1], EXT(svc_idx=4)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:245-252
    ("extend input index points at a foreign input", EXT(pre_in=[foreign_script_in()], pin=0)[0], EXT(pre_in=[foreign_script_in()], pin=0)[1], EXT(pre_in=[foreign_script_in()], pin=0)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:237-241
    ("extend payment input index out of range", EXT(pin=7)[0], EXT(pin=7)[1], EXT(pin=7)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:237-240
    ("extend output index out of range", EXT(pout=5)[0], EXT(pout=5)[1], EXT(pout=5)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:261-266
    ("extend payment input at a key address", EXT(in_addr=key_addr(SUBR))[0], EXT(in_addr=key_addr(SUBR))[1], EXT(in_addr=key_addr(SUBR))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:242-243
    ("extend output at a key address", EXT(addr=key_addr(SUBR))[0], EXT(addr=key_addr(SUBR))[1], EXT(addr=key_addr(SUBR))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:270-271
    ("extend output at another script", EXT(addr=script_addr(OWNP2))[0], EXT(addr=script_addr(OWNP2))[1], EXT(addr=script_addr(OWNP2))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:270-271
    ("extend output with a datum hash", EXT(pdatum=HASH_DATUM)[0], EXT(pdatum=HASH_DATUM)[1], EXT(pdatum=HASH_DATUM)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:261-266
    ("extend output without a datum", EXT(pdatum=NO_DATUM)[0], EXT(pdatum=NO_DATUM)[1], EXT(pdatum=NO_DATUM)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:261-266
    ("extend output datum is Penalty", EXT(pdatum=inline(PENALTY()))[0], EXT(pdatum=inline(PENALTY()))[1], EXT(pdatum=inline(PENALTY()))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:267-268
    ("extend output datum is an integer", EXT(pdatum=inline(C.i(7)))[0], EXT(pdatum=inline(C.i(7)))[1], EXT(pdatum=inline(C.i(7)))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:267-268
    ("extend output value with a foreign policy", EXT(extra=((XP, b'x', 1),))[0], EXT(extra=((XP, b'x', 1),))[1], EXT(extra=((XP, b'x', 1),))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:50-93; validation.ak:280-286
    ("extend output fee entry holds two token names", EXT(out_val=value(2_000_000, [(FP, USD, 100), (FP, b'EUR', 1), (OWNP, PAYTN, 1)]))[0], EXT(out_val=value(2_000_000, [(FP, USD, 100), (FP, b'EUR', 1), (OWNP, PAYTN, 1)]))[1], EXT(out_val=value(2_000_000, [(FP, USD, 100), (FP, b'EUR', 1), (OWNP, PAYTN, 1)]))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:62-65
    ("extend output lacks the payment token", EXT(own_out=0)[0], EXT(own_out=0)[1], EXT(own_out=0)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:84-92
    ("extend output holds two payment tokens", EXT(own_out=2)[0], EXT(own_out=2)[1], EXT(own_out=2)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:66-72
    ("extend ada fee gain one short", EXT("ada", new_amt=9_999_999)[0], EXT("ada", new_amt=9_999_999)[1], EXT("ada", new_amt=9_999_999)[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; utils.ak:76-77
    ("extend spent datum is Penalty", EXT(datum=PENALTY())[0], EXT(datum=PENALTY())[1], EXT(datum=PENALTY())[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:310
    ("extend spending datum absent", EXT(datum=None)[0], EXT(datum=None)[1], EXT(datum=None)[2], "reject", "reject"),  # payment-multi-validator.ak:54
    ("extend spending datum is an integer", EXT(datum=C.i(0))[0], EXT(datum=C.i(0))[1], EXT(datum=C.i(0))[2], "reject", "reject"),  # payment-multi-validator.ak:48-144; payment-multi-validator.ak:54
    ("extend with a mint redeemer shape", EXT(red=INITR())[0], EXT(red=INITR())[1], EXT(red=INITR())[2], "reject", "reject"),  # payment-multi-validator.ak:48-144
    ("extend with an unknown redeemer tag", EXT(red=C.Constr(4, (C.i(0), C.i(0), C.i(0), C.i(2))))[0], EXT(red=C.Constr(4, (C.i(0), C.i(0), C.i(0), C.i(2))))[1], EXT(red=C.Constr(4, (C.i(0), C.i(0), C.i(0), C.i(2))))[2], "reject", "reject"),  # payment-multi-validator.ak:48-144
    ("extend redeemer with three fields", EXT(red=C.Constr(0, (C.i(0), C.i(0), C.i(0))))[0], EXT(red=C.Constr(0, (C.i(0), C.i(0), C.i(0))))[1], EXT(red=C.Constr(0, (C.i(0), C.i(0), C.i(0))))[2], "reject", "reject"),  # payment-multi-validator.ak:48-144
    ("extend own reference names another input", EXT(ref=(TXID, 7))[0], EXT(ref=(TXID, 7))[1], EXT(ref=(TXID, 7))[2], "reject", "reject"),  # payment-multi-validator.ak:65-82; validation.ak:241
    ("extend in a rewarding context", EXT(purpose=C.rewarding_script_info())[0], EXT(purpose=C.rewarding_script_info())[1], EXT(purpose=C.rewarding_script_info())[2], "reject", "reject"),  # payment-multi-validator.ak:146-148
    ("extend redeemer in a minting context", EXT(purpose=C.minting_script_info(OWNP))[0], EXT(purpose=C.minting_script_info(OWNP))[1], EXT(purpose=C.minting_script_info(OWNP))[2], "reject", "reject"),  # payment-multi-validator.ak:14-46
    ("merchant withdraws one installment", MW()[0], MW()[1], MW()[2], "accept", "accept"),  # validation.ak:315-480; payment-multi-validator.ak:48-144
    ("merchant withdraws two installments", MW(n=2, low=1_250_000)[0], MW(n=2, low=1_250_000)[1], MW(n=2, low=1_250_000)[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:425-434
    ("merchant withdraws all installments keeping some value", MW(n=3, low=1_350_000, new_amt=20)[0], MW(n=3, low=1_350_000, new_amt=20)[1], MW(n=3, low=1_350_000, new_amt=20)[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant withdraw count above the list length", MW(n=5, low=1_350_000, new_amt=20)[0], MW(n=5, low=1_350_000, new_amt=20)[1], MW(n=5, low=1_350_000, new_amt=20)[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:422; validation.ak:425-434
    ("merchant removes less value than allowed", MW(new_amt=50)[0], MW(new_amt=50)[1], MW(new_amt=50)[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:435-436
    ("merchant output value increases", MW(new_amt=70)[0], MW(new_amt=70)[1], MW(new_amt=70)[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:435-436
    ("merchant withdraws with an ada fee", MW("ada")[0], MW("ada")[1], MW("ada")[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:399-411
    ("merchant entries at index one behind foreign entries", MW(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, mer=2, pin=1, pout=1)[0], MW(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, mer=2, pin=1, pout=1)[1], MW(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, mer=2, pin=1, pout=1)[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:330-336; validation.ak:344-351; validation.ak:387-392
    ("merchant output with a stake credential", MW(addr=script_addr(stake=STAKE))[0], MW(addr=script_addr(stake=STAKE))[1], MW(addr=script_addr(stake=STAKE))[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:396-397
    ("merchant withdraws zero installments", MW(n=0)[0], MW(n=0)[1], MW(n=0)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:413
    ("merchant withdraws a negative count", MW(n=-1)[0], MW(n=-1)[1], MW(n=-1)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:413
    ("merchant installment claimable exactly at the lower bound", MW(low=1_100_000)[0], MW(low=1_100_000)[1], MW(low=1_100_000)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:429-433
    ("merchant second installment still in the future", MW(n=2, low=1_150_000)[0], MW(n=2, low=1_150_000)[1], MW(n=2, low=1_150_000)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:425-434
    ("merchant value decrease exceeds the withdrawn amounts", MW(new_amt=39)[0], MW(new_amt=39)[1], MW(new_amt=39)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:435-436
    ("merchant new datum keeps every installment", MW(new_insts=list(PD(fee=20).fields[5].items))[0], MW(new_insts=list(PD(fee=20).fields[5].items))[1], MW(new_insts=list(PD(fee=20).fields[5].items))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant new datum drops too many installments", MW(new_insts=list(PD(fee=20).fields[5].items[2:]))[0], MW(new_insts=list(PD(fee=20).fields[5].items[2:]))[1], MW(new_insts=list(PD(fee=20).fields[5].items[2:]))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant new datum drops the last installment", MW(new_insts=list(PD(fee=20).fields[5].items[:2]))[0], MW(new_insts=list(PD(fee=20).fields[5].items[:2]))[1], MW(new_insts=list(PD(fee=20).fields[5].items[:2]))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant new datum start changed", MW(new_pd=PD(start=S + 1, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[0], MW(new_pd=PD(start=S + 1, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[1], MW(new_pd=PD(start=S + 1, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant new datum end changed", MW(new_pd=PD(start=S, end=E + 1, orig=E, insts=sched(S, IL, 3, 20)[1:]))[0], MW(new_pd=PD(start=S, end=E + 1, orig=E, insts=sched(S, IL, 3, 20)[1:]))[1], MW(new_pd=PD(start=S, end=E + 1, orig=E, insts=sched(S, IL, 3, 20)[1:]))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant new datum original end changed", MW(new_pd=PD(start=S, end=E, orig=E + 1, insts=sched(S, IL, 3, 20)[1:]))[0], MW(new_pd=PD(start=S, end=E, orig=E + 1, insts=sched(S, IL, 3, 20)[1:]))[1], MW(new_pd=PD(start=S, end=E, orig=E + 1, insts=sched(S, IL, 3, 20)[1:]))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant new datum service token name changed", MW(new_pd=PD(svc=SVC2_REF, start=S, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[0], MW(new_pd=PD(svc=SVC2_REF, start=S, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[1], MW(new_pd=PD(svc=SVC2_REF, start=S, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant new datum subscriber token name changed", MW(new_pd=PD(sub=SUB2_REF, start=S, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[0], MW(new_pd=PD(sub=SUB2_REF, start=S, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[1], MW(new_pd=PD(sub=SUB2_REF, start=S, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:]))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:415-423
    ("merchant input lacks the owner token", MW(mer_assets=[])[0], MW(mer_assets=[])[1], MW(mer_assets=[])[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:378-385
    ("merchant owner token has another name", MW(mer_assets=[(SP, PFX_USER + b'other', 1)])[0], MW(mer_assets=[(SP, PFX_USER + b'other', 1)])[1], MW(mer_assets=[(SP, PFX_USER + b'other', 1)])[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:378-385
    ("merchant owner token under the account policy", MW(mer_assets=[(AP, SVC_USER, 1)])[0], MW(mer_assets=[(AP, SVC_USER, 1)])[1], MW(mer_assets=[(AP, SVC_USER, 1)])[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:380-385
    ("merchant holds the reference prefixed name", MW(mer_assets=[(SP, SVC_REF, 1)])[0], MW(mer_assets=[(SP, SVC_REF, 1)])[1], MW(mer_assets=[(SP, SVC_REF, 1)])[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:378-385
    ("merchant owner token quantity two", MW(mer_assets=[(SP, SVC_USER, 2)])[0], MW(mer_assets=[(SP, SVC_USER, 2)])[1], MW(mer_assets=[(SP, SVC_USER, 2)])[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:380-385
    ("merchant payment input lacks the payment token", MW(own_in=0)[0], MW(own_in=0)[1], MW(own_in=0)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:341-342
    ("merchant own reference names another input", MW(ref=(TXID, 7))[0], MW(ref=(TXID, 7))[1], MW(ref=(TXID, 7))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:337
    ("merchant inactive service", MW(sd=SD("tok", active=False))[0], MW(sd=SD("tok", active=False))[1], MW(sd=SD("tok", active=False))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:353-358; validation.ak:438-448
    ("merchant service token absent", MW(svc_in=svc_in(SD(), q=0))[0], MW(svc_in=svc_in(SD(), q=0))[1], MW(svc_in=svc_in(SD(), q=0))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:371-376
    ("merchant payment input at a key address", MW(in_addr=key_addr(MERCH))[0], MW(in_addr=key_addr(MERCH))[1], MW(in_addr=key_addr(MERCH))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:338-339
    ("merchant output at another script", MW(addr=script_addr(OWNP2))[0], MW(addr=script_addr(OWNP2))[1], MW(addr=script_addr(OWNP2))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:396-397
    ("merchant output at a key address", MW(addr=key_addr(MERCH))[0], MW(addr=key_addr(MERCH))[1], MW(addr=key_addr(MERCH))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:396-397
    ("merchant output without a datum", MW(pdatum=NO_DATUM)[0], MW(pdatum=NO_DATUM)[1], MW(pdatum=NO_DATUM)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:387-392
    ("merchant output with a datum hash", MW(pdatum=HASH_DATUM)[0], MW(pdatum=HASH_DATUM)[1], MW(pdatum=HASH_DATUM)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:387-392
    ("merchant output datum is Penalty", MW(pdatum=inline(PENALTY()))[0], MW(pdatum=inline(PENALTY()))[1], MW(pdatum=inline(PENALTY()))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:393-394
    ("merchant output datum is an integer", MW(pdatum=inline(C.i(7)))[0], MW(pdatum=inline(C.i(7)))[1], MW(pdatum=inline(C.i(7)))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:393-394
    ("merchant output value with a foreign policy", MW(extra=((XP, b'x', 1),))[0], MW(extra=((XP, b'x', 1),))[1], MW(extra=((XP, b'x', 1),))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:405-411; validation.ak:50-93
    ("merchant output lacks the payment token", MW(own_out=0)[0], MW(own_out=0)[1], MW(own_out=0)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:405-411; validation.ak:84-92
    ("merchant validity lower bound infinite", MW(validity=iv_to(1_160_000))[0], MW(validity=iv_to(1_160_000))[1], MW(validity=iv_to(1_160_000))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:29-32; validation.ak:424
    ("merchant service index out of range", MW(svc_idx=4)[0], MW(svc_idx=4)[1], MW(svc_idx=4)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:344-351
    ("merchant index out of range", MW(mer=5)[0], MW(mer=5)[1], MW(mer=5)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:330-331
    ("merchant index negative", MW(mer=-1)[0], MW(mer=-1)[1], MW(mer=-1)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:330-331
    ("merchant payment index out of range", MW(pin=6)[0], MW(pin=6)[1], MW(pin=6)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:333-336
    ("merchant output index out of range", MW(pout=5)[0], MW(pout=5)[1], MW(pout=5)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:387-392
    ("merchant service datum not inline", MW(svc_in=svc_in(SD(), datum=NO_DATUM))[0], MW(svc_in=svc_in(SD(), datum=NO_DATUM))[1], MW(svc_in=svc_in(SD(), datum=NO_DATUM))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:344-351
    ("merchant service datum with seven fields", MW(svc_in=svc_in(C.Constr(0, SD().fields[:7])))[0], MW(svc_in=svc_in(C.Constr(0, SD().fields[:7])))[1], MW(svc_in=svc_in(C.Constr(0, SD().fields[:7])))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:352
    ("merchant spending datum absent", MW(datum=None)[0], MW(datum=None)[1], MW(datum=None)[2], "reject", "reject"),  # payment-multi-validator.ak:54
    ("merchant redeemer with four fields", MW(red=C.Constr(1, (C.i(0), C.i(1), C.i(0), C.i(0))))[0], MW(red=C.Constr(1, (C.i(0), C.i(1), C.i(0), C.i(0))))[1], MW(red=C.Constr(1, (C.i(0), C.i(1), C.i(0), C.i(0))))[2], "reject", "reject"),  # payment-multi-validator.ak:48-144
    ("merchant closes a penalty with the payment token burnt", MWP()[0], MWP()[1], MWP()[2], "accept", "accept"),  # validation.ak:451-478; payment-multi-validator.ak:48-144
    ("merchant penalty close without a burn", MWP(mint=C.Map(()))[0], MWP(mint=C.Map(()))[1], MWP(mint=C.Map(()))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:467-468
    ("merchant penalty close minting a payment token", MWP(mint=C.mint_value(OWNP, PAYTN, 1))[0], MWP(mint=C.mint_value(OWNP, PAYTN, 1))[1], MWP(mint=C.mint_value(OWNP, PAYTN, 1))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:467-468
    ("merchant penalty close burning two payment tokens", MWP(mint=C.mint_value(OWNP, PAYTN, -2))[0], MWP(mint=C.mint_value(OWNP, PAYTN, -2))[1], MWP(mint=C.mint_value(OWNP, PAYTN, -2))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:467-468
    ("merchant penalty close without the owner token", MWP(mer_assets=[])[0], MWP(mer_assets=[])[1], MWP(mer_assets=[])[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:459-466
    ("merchant penalty close with an inactive service", MWP(sd=SD("tok", active=False))[0], MWP(sd=SD("tok", active=False))[1], MWP(sd=SD("tok", active=False))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:470-477
    ("merchant penalty close service token absent", MWP(svc_in=svc_in(SD(), q=0))[0], MWP(svc_in=svc_in(SD(), q=0))[1], MWP(svc_in=svc_in(SD(), q=0))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:453-458
    ("merchant penalty close payment input lacks the token", MWP(own_in=0)[0], MWP(own_in=0)[1], MWP(own_in=0)[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:341-342
    ("merchant penalty close with other own tokens minted", MWP(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 4)))[0], MWP(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 4)))[1], MWP(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 4)))[2], "accept", "accept"),  # payment-multi-validator.ak:83-104; validation.ak:467-468
    ("merchant penalty close own reference names another input", MWP(ref=(TXID, 7))[0], MWP(ref=(TXID, 7))[1], MWP(ref=(TXID, 7))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:337
    ("merchant penalty close payment input at a key address", MWP(in_addr=key_addr(MERCH))[0], MWP(in_addr=key_addr(MERCH))[1], MWP(in_addr=key_addr(MERCH))[2], "reject", "reject"),  # payment-multi-validator.ak:83-104; validation.ak:338-339
    ("unsubscribe penalty exit before the original end", UNS()[0], UNS()[1], UNS()[2], "accept", "accept"),  # validation.ak:483-604; payment-multi-validator.ak:48-144
    ("unsubscribe penalty above the fee", UNS(pen_amt=9)[0], UNS(pen_amt=9)[1], UNS(pen_amt=9)[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:585-590
    ("unsubscribe ada penalty", UNS("ada")[0], UNS("ada")[1], UNS("ada")[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:585-590
    ("unsubscribe zero penalty fee with the asset absent", UNS(sd=SD("tok", pen_fee=0), pen_amt=0)[0], UNS(sd=SD("tok", pen_fee=0), pen_amt=0)[1], UNS(sd=SD("tok", pen_fee=0), pen_amt=0)[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:585-590
    ("unsubscribe penalty output with a stake credential", UNS(addr=script_addr(stake=STAKE))[0], UNS(addr=script_addr(stake=STAKE))[1], UNS(addr=script_addr(stake=STAKE))[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:578-579
    ("unsubscribe penalty output with extra assets", UNS(pen_val=value(2_000_000, [(PP, PEN, 5), (XP, b'x', 1)]))[0], UNS(pen_val=value(2_000_000, [(PP, PEN, 5), (XP, b'x', 1)]))[1], UNS(pen_val=value(2_000_000, [(PP, PEN, 5), (XP, b'x', 1)]))[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:585-590
    ("unsubscribe entries at index one behind foreign entries", UNS(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, sub=2, pin=1, pen=1)[0], UNS(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, sub=2, pin=1, pen=1)[1], UNS(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, sub=2, pin=1, pen=1)[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:507-510; validation.ak:516-519; validation.ak:527-534; validation.ak:569-574
    ("unsubscribe free exit at the original end", UNS(low=E, outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[0], UNS(low=E, outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[1], UNS(low=E, outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:552-553; validation.ak:555-567
    ("unsubscribe free exit after the original end", UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[0], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[1], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:552-553
    ("unsubscribe free exit with an inactive service", UNS(sd=SD("tok", active=False), outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[0], UNS(sd=SD("tok", active=False), outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[1], UNS(sd=SD("tok", active=False), outputs=[], mint=mint_of((OWNP, PAYTN, -1)))[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:555
    ("unsubscribe free exit without a burn", UNS(low=1_400_000, outputs=[])[0], UNS(low=1_400_000, outputs=[])[1], UNS(low=1_400_000, outputs=[])[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:556-559
    ("unsubscribe free exit burning another name", UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, b'other', -1)))[0], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, b'other', -1)))[1], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, b'other', -1)))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:556-559
    ("unsubscribe free exit burning two payment tokens", UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -2)))[0], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -2)))[1], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -2)))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:556-559
    ("unsubscribe free exit with another own token minted", UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 1)))[0], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 1)))[1], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 1)))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:556-559
    ("unsubscribe free exit minting a payment token", UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, 1)))[0], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, 1)))[1], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, 1)))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:556-559
    ("unsubscribe free exit with a foreign policy alongside", UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1), (XP, b'x', 1)))[0], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1), (XP, b'x', 1)))[1], UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1), (XP, b'x', 1)))[2], "accept", "accept"),  # payment-multi-validator.ak:105-125; validation.ak:556-559
    ("unsubscribe one tick before the original end without a penalty", UNS(low=E - 1, outputs=[])[0], UNS(low=E - 1, outputs=[])[1], UNS(low=E - 1, outputs=[])[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:552-553; validation.ak:569-574
    ("unsubscribe penalty one short", UNS(pen_amt=4)[0], UNS(pen_amt=4)[1], UNS(pen_amt=4)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:585-590
    ("unsubscribe penalty asset absent", UNS(pen_amt=0)[0], UNS(pen_amt=0)[1], UNS(pen_amt=0)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:585-590
    ("unsubscribe penalty datum is Payment shaped", UNS(pdatum=inline(PAY(PD())))[0], UNS(pdatum=inline(PAY(PD())))[1], UNS(pdatum=inline(PAY(PD())))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:575-576
    ("unsubscribe penalty datum names swapped", UNS(pen_names=(SUB_REF, SVC_REF))[0], UNS(pen_names=(SUB_REF, SVC_REF))[1], UNS(pen_names=(SUB_REF, SVC_REF))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:580-584
    ("unsubscribe penalty datum service name wrong", UNS(pen_names=(SVC2_REF, SUB_REF))[0], UNS(pen_names=(SVC2_REF, SUB_REF))[1], UNS(pen_names=(SVC2_REF, SUB_REF))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:580-584
    ("unsubscribe penalty datum subscriber name wrong", UNS(pen_names=(SVC_REF, SUB2_REF))[0], UNS(pen_names=(SVC_REF, SUB2_REF))[1], UNS(pen_names=(SVC_REF, SUB2_REF))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:580-584
    ("unsubscribe penalty output at a key address", UNS(addr=key_addr(SUBR))[0], UNS(addr=key_addr(SUBR))[1], UNS(addr=key_addr(SUBR))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:578-579
    ("unsubscribe penalty output at another script", UNS(addr=script_addr(OWNP2))[0], UNS(addr=script_addr(OWNP2))[1], UNS(addr=script_addr(OWNP2))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:578-579
    ("unsubscribe penalty output without a datum", UNS(pdatum=NO_DATUM)[0], UNS(pdatum=NO_DATUM)[1], UNS(pdatum=NO_DATUM)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:569-574
    ("unsubscribe penalty output with a datum hash", UNS(pdatum=HASH_DATUM)[0], UNS(pdatum=HASH_DATUM)[1], UNS(pdatum=HASH_DATUM)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:569-574
    ("unsubscribe penalty datum is an integer", UNS(pdatum=inline(C.i(7)))[0], UNS(pdatum=inline(C.i(7)))[1], UNS(pdatum=inline(C.i(7)))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:575-576
    ("unsubscribe penalty index out of range", UNS(pen=5)[0], UNS(pen=5)[1], UNS(pen=5)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:569-574
    ("unsubscribe penalty index negative", UNS(pen=-1)[0], UNS(pen=-1)[1], UNS(pen=-1)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:569-574
    ("unsubscribe subscriber input lacks the user token", UNS(sub_assets=[])[0], UNS(sub_assets=[])[1], UNS(sub_assets=[])[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:511-514
    ("unsubscribe subscriber token under the service policy", UNS(sub_assets=[(SP, SUB_USER, 1)])[0], UNS(sub_assets=[(SP, SUB_USER, 1)])[1], UNS(sub_assets=[(SP, SUB_USER, 1)])[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:513-514
    ("unsubscribe subscriber holds the reference prefixed name", UNS(sub_assets=[(AP, SUB_REF, 1)])[0], UNS(sub_assets=[(AP, SUB_REF, 1)])[1], UNS(sub_assets=[(AP, SUB_REF, 1)])[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:511-514
    ("unsubscribe payment input lacks the payment token", UNS(own_in=0)[0], UNS(own_in=0)[1], UNS(own_in=0)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:524-525
    ("unsubscribe own reference names another input", UNS(ref=(TXID, 7))[0], UNS(ref=(TXID, 7))[1], UNS(ref=(TXID, 7))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:520
    ("unsubscribe service token absent", UNS(svc_in=svc_in(SD(), q=0))[0], UNS(svc_in=svc_in(SD(), q=0))[1], UNS(svc_in=svc_in(SD(), q=0))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:535-540
    ("unsubscribe service index out of range", UNS(svc_idx=4)[0], UNS(svc_idx=4)[1], UNS(svc_idx=4)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:527-534
    ("unsubscribe subscriber index out of range", UNS(sub=5)[0], UNS(sub=5)[1], UNS(sub=5)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:507-510
    ("unsubscribe payment index out of range", UNS(pin=6)[0], UNS(pin=6)[1], UNS(pin=6)[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:516-519
    ("unsubscribe payment input at a key address", UNS(in_addr=key_addr(SUBR))[0], UNS(in_addr=key_addr(SUBR))[1], UNS(in_addr=key_addr(SUBR))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:521-522
    ("unsubscribe spent datum is Penalty", UNS(datum=PENALTY())[0], UNS(datum=PENALTY())[1], UNS(datum=PENALTY())[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:602
    ("unsubscribe validity lower bound infinite", UNS(validity=iv_to(1_100_000))[0], UNS(validity=iv_to(1_100_000))[1], UNS(validity=iv_to(1_100_000))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:29-32; validation.ak:551
    ("unsubscribe redeemer with three fields", UNS(red=C.Constr(2, (C.i(0), C.i(1), C.i(0))))[0], UNS(red=C.Constr(2, (C.i(0), C.i(1), C.i(0))))[1], UNS(red=C.Constr(2, (C.i(0), C.i(1), C.i(0))))[2], "reject", "reject"),  # payment-multi-validator.ak:48-144
    ("unsubscribe service datum with eight fields", UNS(svc_in=svc_in(C.Constr(0, SD().fields[:8])))[0], UNS(svc_in=svc_in(C.Constr(0, SD().fields[:8])))[1], UNS(svc_in=svc_in(C.Constr(0, SD().fields[:8])))[2], "reject", "reject"),  # payment-multi-validator.ak:105-125; validation.ak:541
    ("unsubscribe spending datum absent", UNS(datum=None)[0], UNS(datum=None)[1], UNS(datum=None)[2], "reject", "reject"),  # payment-multi-validator.ak:54
    ("subscriber withdraw with a Payment datum", SW()[0], SW()[1], SW()[2], "accept", "accept"),  # validation.ak:607-686; payment-multi-validator.ak:48-144
    ("subscriber withdraw with a Penalty datum", SW(datum=PENALTY())[0], SW(datum=PENALTY())[1], SW(datum=PENALTY())[2], "accept", "accept"),  # validation.ak:619-638; payment-multi-validator.ak:48-144
    ("subscriber withdraw with other own tokens minted", SW(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 2)))[0], SW(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 2)))[1], SW(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 2)))[2], "accept", "accept"),  # payment-multi-validator.ak:126-142; validation.ak:675-676
    ("subscriber withdraw entries at index one behind foreign entries", SW(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(active=False), q=0, idx=5)], svc_idx=1, sub=2, pin=1)[0], SW(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(active=False), q=0, idx=5)], svc_idx=1, sub=2, pin=1)[1], SW(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(active=False), q=0, idx=5)], svc_idx=1, sub=2, pin=1)[2], "accept", "accept"),  # payment-multi-validator.ak:126-142; validation.ak:640-641; validation.ak:647-650; validation.ak:658-665
    ("subscriber withdraw with an ada fee service", SW("ada")[0], SW("ada")[1], SW("ada")[2], "accept", "accept"),  # payment-multi-validator.ak:126-142; validation.ak:607-686
    ("subscriber withdraw with an active service", SW(sd=SD("tok", active=True))[0], SW(sd=SD("tok", active=True))[1], SW(sd=SD("tok", active=True))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:672-673
    ("subscriber withdraw without a burn", SW(mint=C.Map(()))[0], SW(mint=C.Map(()))[1], SW(mint=C.Map(()))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:675-676
    ("subscriber withdraw minting a payment token", SW(mint=mint_of((OWNP, PAYTN, 1)))[0], SW(mint=mint_of((OWNP, PAYTN, 1)))[1], SW(mint=mint_of((OWNP, PAYTN, 1)))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:675-676
    ("subscriber withdraw burning two payment tokens", SW(mint=mint_of((OWNP, PAYTN, -2)))[0], SW(mint=mint_of((OWNP, PAYTN, -2)))[1], SW(mint=mint_of((OWNP, PAYTN, -2)))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:675-676
    ("subscriber withdraw subscriber input lacks the user token", SW(sub_assets=[])[0], SW(sub_assets=[])[1], SW(sub_assets=[])[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:642-645
    ("subscriber withdraw subscriber token under the service policy", SW(sub_assets=[(SP, SUB_USER, 1)])[0], SW(sub_assets=[(SP, SUB_USER, 1)])[1], SW(sub_assets=[(SP, SUB_USER, 1)])[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:644-645
    ("subscriber withdraw payment input lacks the payment token", SW(own_in=0)[0], SW(own_in=0)[1], SW(own_in=0)[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:655-656
    ("subscriber withdraw own reference names another input", SW(ref=(TXID, 7))[0], SW(ref=(TXID, 7))[1], SW(ref=(TXID, 7))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:651
    ("subscriber withdraw service token absent", SW(svc_in=svc_in(SD(active=False), q=0))[0], SW(svc_in=svc_in(SD(active=False), q=0))[1], SW(svc_in=svc_in(SD(active=False), q=0))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:666-671
    ("subscriber withdraw service token for another name", SW(svc_tn=SVC2_REF)[0], SW(svc_tn=SVC2_REF)[1], SW(svc_tn=SVC2_REF)[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:666-671
    ("subscriber withdraw payment input at a key address", SW(in_addr=key_addr(SUBR))[0], SW(in_addr=key_addr(SUBR))[1], SW(in_addr=key_addr(SUBR))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:652-653
    ("subscriber withdraw service index out of range", SW(svc_idx=4)[0], SW(svc_idx=4)[1], SW(svc_idx=4)[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:658-665
    ("subscriber withdraw subscriber index out of range", SW(sub=5)[0], SW(sub=5)[1], SW(sub=5)[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:640-641
    ("subscriber withdraw payment index out of range", SW(pin=6)[0], SW(pin=6)[1], SW(pin=6)[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:647-650
    ("subscriber withdraw service datum not inline", SW(svc_in=svc_in(SD(active=False), datum=NO_DATUM))[0], SW(svc_in=svc_in(SD(active=False), datum=NO_DATUM))[1], SW(svc_in=svc_in(SD(active=False), datum=NO_DATUM))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:658-665
    ("subscriber withdraw service datum with eight fields", SW(svc_in=svc_in(C.Constr(0, SD(active=False).fields[:8])))[0], SW(svc_in=svc_in(C.Constr(0, SD(active=False).fields[:8])))[1], SW(svc_in=svc_in(C.Constr(0, SD(active=False).fields[:8])))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:672
    ("subscriber withdraw spending datum absent", SW(datum=None)[0], SW(datum=None)[1], SW(datum=None)[2], "reject", "reject"),  # payment-multi-validator.ak:54
    ("subscriber withdraw Penalty datum naming another subscriber", SW(datum=PENALTY(sub=SUB2_REF))[0], SW(datum=PENALTY(sub=SUB2_REF))[1], SW(datum=PENALTY(sub=SUB2_REF))[2], "reject", "reject"),  # payment-multi-validator.ak:126-142; validation.ak:630-645
    ("spend redeemer in a voting context", EXT(purpose=C.voting_script_info())[0], EXT(purpose=C.voting_script_info())[1], EXT(purpose=C.voting_script_info())[2], "reject", "reject"),  # payment-multi-validator.ak:146-148
    ("spend redeemer in a proposing context", EXT(purpose=C.proposing_script_info())[0], EXT(purpose=C.proposing_script_info())[1], EXT(purpose=C.proposing_script_info())[2], "reject", "reject"),  # payment-multi-validator.ak:146-148
    ("spend redeemer in a certifying context", UNS(purpose=C.certifying_script_info())[0], UNS(purpose=C.certifying_script_info())[1], UNS(purpose=C.certifying_script_info())[2], "reject", "reject"),  # payment-multi-validator.ak:146-148
    ("terminate redeemer in a spending context", EXT(red=TERMR)[0], EXT(red=TERMR)[1], EXT(red=TERMR)[2], "reject", "reject"),  # payment-multi-validator.ak:48-144
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
