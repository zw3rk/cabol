# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-051-encoins-core-aiken):
#   unit: CU-051-encoins-core-aiken
#   original: encryptedcoins/encoins-core-aiken @ 76f05275cf4bf9aae78916ce74a4f9826acabe0a : validators/encoins.ak
#   fetched blob sha: 505556774d150b4ef9f25af43f3caab99654a744 (origin: github; bytes fetched at the pinned commit)
#   source sha256: a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 pass 3): the minting policy is parameterised with
# par = (beacon Value, verifierPKH ByteArray) (encoins.ak:21-22) and the Ledger
# validator with EncoinsLedgerValidatorParams { policyId } (:168-170). The
# script's `:- param`s encoins_beacon, encoins_verifier and encoins_ledger_params
# are bound from this sidecar in declaration order (SUB-PARAM-1)
# (CU-051-encoins-core-aiken.params.json, sha256 bound by the checker): beacon =
# one token (dd*28, "BEAC") quantity 1, verifier = the ed25519 key of the seed
# 0x07*32 (the battery signs with it), policyId = cc*28 (the policy's own symbol).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: un_list_data/list_elem tuple
# reads, serialise_data/sha2_256/verify_ed25519, out_value_data/map_entry value
# totals, tx_mint_data, tx_redeemer_lookup/constr_data).
# WIRE SHAPE (verified row-by-row against the fetched original encoins.ak):
# ENCODER (original type definitions fixing tag/arity/field order): EncoinsPolicyParams, TxParams, EncoinsInputOnChain, EncoinsRedeemerOnChain and EncoinsLedgerValidatorParams (encoins.ak:21-38, encoins.ak:168-170)
#   minting redeemer: the Aiken 4-tuple (TxParams, EncoinsInputOnChain, ProofHash,
#     ProofSignature) = Data List [List [ledgerAddr, changeAddr, fees], List [v, Map
#     inputs], B proofHash, B sig]; Aiken tuples are lists and List<(ByteArray,Int)>
#     is a Data Map (the original's blueprint plutus.json says so)
#   minting purpose: Mint(encoinsSymb) = Constr 0 [B policy] (encoins.ak:73); no datum
#   ledger spend: Void datum and Void redeemer = Constr 0 [] (encoins.ak:172-177);
#     the transaction redeemers map is keyed by Mint(policyId) = Constr 0 [B policyId]
# WIRE-DATUM: none | Constr(tags=0;arity=0) | int @ encoins.ak:172-177
# WIRE-REDEEMER: list | Constr(tags=0;arity=0) | int | bytes @ encoins.ak:37-38
#   row 1: encoins.ak:65-164 (M01 ledger mode: signed, 2 deposits, balanced, first 1014 ADA, second 4 ADA: both ACCEPT)
#   row 2: encoins.ak:127 (M02 wallet mode: signed, balanced by v = 5 ADA, first output 1005 ADA: both ACCEPT)
#   row 3: encoins.ak:91-100 (M03 ledger mode, no reference input: both REJECT)
#   row 4: encoins.ak:96 (M04 ledger mode, beacon at a key address: both REJECT)
#   row 5: encoins.ak:96-97 (M05 ledger mode, ledger-address reference input without the beacon: both REJECT)
#   row 6: encoins.ak:92-100 (M06 ledger mode, beacon on a different reference input: both REJECT)
#   row 7: encoins.ak:97-98 (M07 ledger mode, beacon quantity 2 plus a foreign token (>= beacon): both ACCEPT)
#   row 8: encoins.ak:93-99 (M08 ledger mode, first reference input wrong, second valid: both ACCEPT)
#   row 9: encoins.ak:97-98 (M09 ledger mode, the reference input holds the beacon token name under another policy: both REJECT)
#   row 10: encoins.ak:85 (M10 wallet mode, redeemer deposits differ in quantity from the mint: both REJECT)
#   row 11: encoins.ak:85 (M11 wallet mode, redeemer names another token: both REJECT)
#   row 12: encoins.ak:85 (M12 two units minted, redeemer deposit list in the reverse order: both REJECT)
#   row 13: encoins.ak:85 (M13 two units minted, redeemer deposit list in mint order (wallet mode): both ACCEPT)
#   row 14: encoins.ak:85 (M14 wallet mode, a second policy also mints: both REJECT)
#   row 15: encoins.ak:84-85 (M15 wallet mode, only a foreign policy mints: both REJECT)
#   row 16: encoins.ak:88 (M16 wallet mode, signature by another key: both REJECT)
#   row 17: encoins.ak:42 (M17 wallet mode, signature signed over another proof hash: both REJECT)
#   row 18: encoins.ak:41-42 (M18 wallet mode, signature signed over other fees: both REJECT)
#   row 19: encoins.ak:130 (M19 ledger mode, produced ADA short by 1 lovelace: both REJECT)
#   row 20: encoins.ak:130 (M20 ledger mode, produced ADA over by 1 lovelace: both REJECT)
#   row 21: encoins.ak:127 (M21 wallet mode, produced ADA short by 1 lovelace: both REJECT)
#   row 22: encoins.ak:127 (M22 wallet mode, produced ADA over by 1 lovelace: both REJECT)
#   row 23: encoins.ak:120 (M23 wallet mode, ledger output with another inline datum is not produced: both REJECT)
#   row 24: encoins.ak:120 (M24 wallet mode, ledger output without a datum is not produced: both REJECT)
#   row 25: encoins.ak:120 (M25 wallet mode, ledger output with a datum hash is not produced: both REJECT)
#   row 26: encoins.ak:120 (M26 wallet mode, an extra hash-datum ledger output is ignored: both ACCEPT)
#   row 27: encoins.ak:120 (M27 wallet mode, an extra key-address output is ignored: both ACCEPT)
#   row 28: encoins.ak:108-109 (M28 wallet mode, a ledger input with 3999999 lovelace is not spent from the ledger: both ACCEPT)
#   row 29: encoins.ak:109 (M29 wallet mode, a ledger input of exactly 4000000 lovelace is spent from the ledger: both ACCEPT)
#   row 30: encoins.ak:108-109 (M30 wallet mode, balance that would need the 3999999-lovelace input counted: both REJECT)
#   row 31: encoins.ak:49 (M31 first produced output of 15 ADA (< 1000 ADA): both REJECT)
#   row 32: encoins.ak:49 (M32 first produced output of exactly 1000 ADA: both ACCEPT)
#   row 33: encoins.ak:49 (M33 first produced output of 999999999 lovelace: both REJECT)
#   row 34: encoins.ak:49 (M34 first produced output with three assets: both REJECT)
#   row 35: encoins.ak:49 (M35 first produced output with two assets: both ACCEPT)
#   row 36: encoins.ak:59 (M36 second produced output of 4 ADA plus one token: both ACCEPT)
#   row 37: encoins.ak:59 (M37 second produced output of 5 ADA plus one token: both REJECT)
#   row 38: encoins.ak:59 (M38 second produced output of 4 ADA only: both REJECT)
#   row 39: encoins.ak:59 (M39 second produced output of 4 ADA plus two tokens: both REJECT)
#   row 40: encoins.ak:49 (M40 small produced output first, large one second: both REJECT)
#   row 41: encoins.ak:55-62 (M41 third produced output of 4 ADA plus one token: both ACCEPT)
#   row 42: encoins.ak:55-62 (M42 third produced output of 5 ADA plus one token: both REJECT)
#   row 43: encoins.ak:143-151 (M43 v = -3, fees 2: change output of exactly 1 ADA covers the skim: both ACCEPT)
#   row 44: encoins.ak:147-148 (M44 v = -3, fees 2: change output of 999999 lovelace: both REJECT)
#   row 45: encoins.ak:143-151 (M45 v = -3, fees 2: no change output: both REJECT)
#   row 46: encoins.ak:147 (M46 v = -3, fees 2: the 1 ADA output goes to another address: both REJECT)
#   row 47: encoins.ak:76 (M47 v = -3, fees -2: abs(fees) makes the skim 1 ADA: both ACCEPT)
#   row 48: encoins.ak:76 (M48 v = -3, fees -2: change output of 999999 lovelace: both REJECT)
#   row 49: encoins.ak:135-151 (M49 ledger mode v = -100: deposits cut the skim to 90 ADA, change of 90 ADA: both ACCEPT)
#   row 50: encoins.ak:135-151 (M50 ledger mode v = -100: change of 89999999 lovelace: both REJECT)
#   row 51: encoins.ak:135-142 (M51 wallet mode v = -100 with 2 deposits declared: change of 95 ADA: both REJECT)
#   row 52: encoins.ak:135-142 (M52 wallet mode v = -100 with 2 deposits declared: change of 98 ADA: both ACCEPT)
#   row 53: encoins.ak:159 (M53 wallet mode, mint of 2 units of one token: both REJECT)
#   row 54: encoins.ak:159 (M54 ledger mode burn of one unit (abs 1): both ACCEPT)
#   row 55: encoins.ak:159 (M55 ledger mode burn of two units: both REJECT)
#   row 56: encoins.ak:114-127 (M56 wallet mode, two ledger inputs are summed: both ACCEPT)
#   row 57: encoins.ak:117-124 (M57 wallet mode, two identical 4 ADA produced outputs both count: both ACCEPT)
#   row 58: encoins.ak:115-127 (M58 wallet mode, a token of the spent ledger input is dropped from the produced output: both REJECT)
#   row 59: encoins.ak:124-127 (M59 wallet mode, a token appears in the produced output that was not spent: both REJECT)
#   row 60: encoins.ak:88 (M60 wallet mode, signature of 63 bytes: both REJECT)
#   row 61: encoins.ak:37-75 (M61 wallet mode, redeemer is an integer, not the 4-tuple: both REJECT)
#   row 62: encoins.ak:180-182 (L01 Ledger spend, Mint(policy) redeemer present: both ACCEPT)
#   row 63: encoins.ak:182 (L02 Ledger spend, no redeemers: both REJECT)
#   row 64: encoins.ak:181-182 (L03 Ledger spend, Mint(other policy) only: both REJECT)
#   row 65: encoins.ak:182 (L04 Ledger spend, a Spending redeemer only: both REJECT)
#   row 66: encoins.ak:182 (L05 Ledger spend, Spending redeemer then Mint(policy): both ACCEPT)
#   row 67: encoins.ak:174-175 (L06 Ledger spend, Mint(policy) present, datum and redeemer are ignored (not Void): both ACCEPT)
#   row 68: encoins.ak:182 (L07 Ledger spend, Mint(policy) present, redeemer value is ignored: both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-051-encoins-core-aiken (ENCOINS core: minting policy + Ledger spend).

Oracle: pinned validators/encoins.ak @ 76f05275 read line by line (cites per
row; the module encoins_core_aiken/value_extra it imports only tests that every
quantity of a Value is non-negative). Dual-verdict rows: (name, data, datum,
redeemer, orig, art); every row is a V3 ScriptContext in the original's own wire
shape. Each verdict was also run against the COMPILED original (plutus.json of
the pinned commit, a Plutus V2 script, on the same row re-rendered as a V2
context) as a cross-check of the source reading: all rows agree.
Signatures are real ed25519 over sha2_256 of the Plutus CBOR of the redeemer
tuple (params, input, proofHash), computed by cbor() below.
Class FAITHFUL: every accept and reject row agrees with the original.
"""
import hashlib
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import txin, txout, value, rngv, spend, run_rows, OWN, OTHER, BEN
import battery_lib_cardalog as B
from nacl.signing import SigningKey
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-051-encoins-core-aiken"
TAG = "cu051"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(HERE, UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "encoins.ak"

# ---------------------------------------------------------------- Data model
def I(n):
    return ("I", n)


def Bs(h):
    return ("B", h)


def L(xs):
    return ("L", list(xs))


def M(ps):
    return ("M", list(ps))


def C(t, xs):
    return ("C", t, list(xs))


def shell(d):
    k = d[0]
    if k == "I":
        return "I %d" % d[1]
    if k == "B":
        return "B #%s" % d[1]
    if k == "L":
        return "List [%s]" % ", ".join(shell(x) for x in d[1])
    if k == "M":
        return "Map [%s]" % ", ".join("(%s, %s)" % (shell(a), shell(b)) for a, b in d[1])
    return "Constr %d [%s]" % (d[1], ", ".join(shell(x) for x in d[2]))


def _head(major, n):
    if n < 24:
        return bytes([(major << 5) | n])
    if n < 256:
        return bytes([(major << 5) | 24, n])
    if n < 65536:
        return bytes([(major << 5) | 25]) + n.to_bytes(2, "big")
    if n < 2 ** 32:
        return bytes([(major << 5) | 26]) + n.to_bytes(4, "big")
    return bytes([(major << 5) | 27]) + n.to_bytes(8, "big")


def cbor(d):
    """Plutus serialiseData encoding of a Data value (CIP-0042 constr tags,
    indefinite non-empty lists, definite maps, 64-byte bytestring chunks)."""
    k = d[0]
    if k == "I":
        n = d[1]
        if 0 <= n < 2 ** 64:
            return _head(0, n)
        if -2 ** 64 <= n < 0:
            return _head(1, -1 - n)
        raise ValueError("bignum not needed")
    if k == "B":
        b = bytes.fromhex(d[1])
        if len(b) <= 64:
            return _head(2, len(b)) + b
        out = b"\x5f"
        for i in range(0, len(b), 64):
            c = b[i:i + 64]
            out += _head(2, len(c)) + c
        return out + b"\xff"
    if k == "L":
        if not d[1]:
            return b"\x80"
        return b"\x9f" + b"".join(cbor(x) for x in d[1]) + b"\xff"
    if k == "M":
        return _head(5, len(d[1])) + b"".join(cbor(a) + cbor(b) for a, b in d[1])
    tag, fields = d[1], d[2]
    lst = b"\x80" if not fields else b"\x9f" + b"".join(cbor(x) for x in fields) + b"\xff"
    if 0 <= tag <= 6:
        return _head(6, 121 + tag) + lst
    if 7 <= tag <= 127:
        return _head(6, 1280 + tag - 7) + lst
    return _head(6, 102) + b"\x82" + _head(0, tag) + lst


# -------------------------------------------------------------- Deployment
SK = SigningKey(bytes([7]) * 32)          # verifierPKH param (sidecar)
OTHER_SK = SigningKey(bytes([9]) * 32)
SYM = "cc" * 28                           # the policy's own symbol (Mint(encoinsSymb), :73)
ZP = "ee" * 28                            # a foreign policy
BP, BN = "dd" * 28, "42454143"            # beacon token (sidecar encoins_beacon)
LH = "aa" * 28                            # the Ledger script hash (ledgerAddr script credential)
CH = "bc" * 28                            # change address key hash
TA, TB, TC = "01", "02", "03"
VOID_IN = "Constr 2 [Constr 0 []]"        # InlineDatum(Void) (:120)
PH = "99" * 32                            # proofHash (opaque, hashed only)
ADA = 1000000

LA = C(0, [C(1, [Bs(LH)]), C(1, [])])     # Address(script credential, no stake)
CA = C(0, [C(0, [Bs(CH)]), C(1, [])])
OTHER_LA = C(0, [C(1, [Bs("a1" * 28)]), C(1, [])])


def redeemer(la=LA, ca=CA, fees=2, v=1000, deps=((TA, 1), (TB, 1)), proof=PH,
             signer=SK, sign_fees=None, sign_proof=None, sig=None, deps_pol=None):
    params = L([la, ca, I(fees)])
    inp = L([I(v), M([(Bs(t), I(q)) for t, q in deps])])
    spar = params if sign_fees is None else L([la, ca, I(sign_fees)])
    spr = Bs(proof if sign_proof is None else sign_proof)
    digest = hashlib.sha256(cbor(L([spar, inp, spr]))).digest()
    s = signer.sign(digest).signature if sig is None else sig
    return L([params, inp, Bs(proof), Bs(s.hex())])


# ----------------------------------------------------------- Tx rendering
def lout(ada, extra=None, datum=VOID_IN):
    return txout(LH, ada, extra, script=True, datum=datum)


def lin(idx, ada, extra=None, datum=VOID_IN):
    return txin(OWN, idx, lout(ada, extra, datum))


FEEIN = txin(OTHER, 1, txout(BEN, 9 * ADA))


def refin(ada=5 * ADA, extra=None, h=LH, script=True, idx=0):
    return txin("55" * 32, idx, txout(h, ada, {(BP, BN): 1} if extra is None else extra, script=script, datum=VOID_IN))


def ctx(inputs, outputs, mint, red, refs=None, purpose=None, redeemers="Map []"):
    refs = [refin()] if refs is None else refs
    purpose = "Constr 0 [B #%s]" % SYM if purpose is None else purpose
    return ("(con data (Constr 0 [Constr 0 [List [%s], List [%s], List [%s], I 0, %s, List [], Map [], %s, "
            "List [], %s, Map [], B #%s, Map [], List [], Constr 1 [], Constr 1 []], %s, %s]))"
            % (", ".join(inputs), ", ".join(refs), ", ".join(outputs), value(mint), rngv(),
               redeemers, "77" * 32, shell(red), purpose))


def row(inputs, outputs, mint, red, **kw):
    return (ctx(inputs, outputs, mint, red, **kw), None, shell(red))


MINT2 = {(SYM, TA): 1, (SYM, TB): 1}
MINT1 = {(SYM, TA): 1}
WOUT = txout(BEN, 2 * ADA, {(SYM, TA): 1})          # minted unit parked with a wallet


def ledger_mode(**over):
    """Ledger mode accept base (:130): spend a 10 ADA ledger UTxO, deposit 2
    units (8 ADA), fund v = 1000 ADA; first output 1014 ADA + A, second 4 ADA + B."""
    p = dict(ada_in=10 * ADA, v=1000, fees=2, o1=1014 * ADA, o2=4 * ADA)
    p.update(over)
    ins = [lin(0, p["ada_in"]), FEEIN]
    outs = [lout(p["o1"], {(SYM, TA): 1}), lout(p["o2"], {(SYM, TB): 1})]
    return ins, outs, MINT2, redeemer(v=p["v"], fees=p["fees"])


def wallet_mode(ada_in=1000 * ADA, v=5, fees=2, o1=None, extra_outs=(), mint=None, deps=None, **rk):
    """Wallet mode accept base (:127): spend a ledger UTxO, add v ADA; the
    minted unit goes to a wallet output."""
    o1 = ada_in + v * ADA if o1 is None else o1
    mint = MINT1 if mint is None else mint
    deps = ((TA, 1),) if deps is None else deps
    return ([lin(0, ada_in), FEEIN], [lout(o1)] + list(extra_outs) + [WOUT], mint,
            redeemer(v=v, fees=fees, deps=deps, **rk))


def spendrow(redeemers, datum="Constr 0 []", red="Constr 0 []", ins=None):
    """Ledger spend (:172-183): Void datum and Void redeemer ride the
    Spending ScriptInfo; the transaction redeemers map is the witness."""
    inputs = ins if ins is not None else [txin(OWN, 0, lout(10 * ADA, datum="Constr 0 []")), FEEIN]
    c = ("(con data (Constr 0 [Constr 0 [List [%s], List [], List [], I 0, %s, List [], Map [], %s, "
         "List [], %s, Map [], B #%s, Map [], List [], Constr 1 [], Constr 1 []], %s, %s]))"
         % (", ".join(inputs), value({}), rngv(), redeemers, "77" * 32, red, spend(OWN, 0, datum)))
    return (c, datum, red)


MINT_KEY = "Constr 0 [B #%s]" % SYM
OTHER_MINT_KEY = "Constr 0 [B #%s]" % ZP
SPEND_KEY = "Constr 1 [Constr 0 [B #%s, I 0]]" % OWN
RED_V = "Constr 0 [I 3]"


def ok_wallet(**kw):
    i, o, m, r = wallet_mode(**kw)
    return row(i, o, m, r)


def lm_row(**over):
    i, o, m, r = ledger_mode(**over)
    return row(i, o, m, r)


def T(name, orig, fed, cite):
    return (name, orig, orig, fed, cite)


# change-address pay: protocol skim cover (:143-151)
def change(ada, h=CH):
    return txout(h, ada)


rows = []


def add(name, verdict, fed, cite):
    rows.append(T(name, "Accept" if verdict else "Reject", fed, cite))


# ------------------------------------------------------------ minting leg
add("M01 ledger mode: signed, 2 deposits, balanced, first 1014 ADA, second 4 ADA", True, lm_row(), ORIG + ":65-164")
add("M02 wallet mode: signed, balanced by v = 5 ADA, first output 1005 ADA", True, ok_wallet(), ORIG + ":127")
i, o, m, r = ledger_mode()
add("M03 ledger mode, no reference input", False, row(i, o, m, r, refs=[]), ORIG + ":91-100")
add("M04 ledger mode, beacon at a key address", False, row(i, o, m, r, refs=[refin(h=BEN, script=False)]), ORIG + ":96")
add("M05 ledger mode, ledger-address reference input without the beacon", False, row(i, o, m, r, refs=[refin(extra={})]), ORIG + ":96-97")
add("M06 ledger mode, beacon on a different reference input", False,
    row(i, o, m, r, refs=[refin(extra={}), refin(h=BEN, script=False, idx=1)]), ORIG + ":92-100")
add("M07 ledger mode, beacon quantity 2 plus a foreign token (>= beacon)", True,
    row(i, o, m, r, refs=[refin(extra={(BP, BN): 2, (ZP, TC): 9})]), ORIG + ":97-98")
add("M08 ledger mode, first reference input wrong, second valid", True,
    row(i, o, m, r, refs=[refin(extra={}), refin(idx=1)]), ORIG + ":93-99")
add("M09 ledger mode, the reference input holds the beacon token name under another policy", False,
    row(i, o, m, r, refs=[refin(extra={(ZP, BN): 1})]), ORIG + ":97-98")

# cond0 (:84-85) and cond1 (:88)
i, o, m, r = wallet_mode()
add("M10 wallet mode, redeemer deposits differ in quantity from the mint", False,
    row(i, o, m, redeemer(v=5, deps=((TA, 2),))), ORIG + ":85")
add("M11 wallet mode, redeemer names another token", False,
    row(i, o, m, redeemer(v=5, deps=((TB, 1),))), ORIG + ":85")
i2, o2, m2, r2 = wallet_mode(mint=MINT2, deps=((TB, 1), (TA, 1)))
add("M12 two units minted, redeemer deposit list in the reverse order", False, row(i2, o2, m2, r2), ORIG + ":85")
i2, o2, m2, r2 = wallet_mode(mint=MINT2, deps=((TA, 1), (TB, 1)))
add("M13 two units minted, redeemer deposit list in mint order (wallet mode)", True, row(i2, o2, m2, r2), ORIG + ":85")
add("M14 wallet mode, a second policy also mints", False,
    row(i, o, {(SYM, TA): 1, (ZP, TA): 1}, r), ORIG + ":85")
add("M15 wallet mode, only a foreign policy mints", False, row(i, o, {(ZP, TA): 1}, redeemer(v=5, deps=())), ORIG + ":84-85")
add("M16 wallet mode, signature by another key", False,
    row(i, o, m, redeemer(v=5, deps=((TA, 1),), signer=OTHER_SK)), ORIG + ":88")
add("M17 wallet mode, signature signed over another proof hash", False,
    row(i, o, m, redeemer(v=5, deps=((TA, 1),), sign_proof="98" * 32)), ORIG + ":42")
add("M18 wallet mode, signature signed over other fees", False,
    row(i, o, m, redeemer(v=5, deps=((TA, 1),), sign_fees=3)), ORIG + ":41-42")

# cond3 / cond4 balance (:103-130)
add("M19 ledger mode, produced ADA short by 1 lovelace", False,
    lm_row(o1=1014 * ADA - 1), ORIG + ":130")
add("M20 ledger mode, produced ADA over by 1 lovelace", False,
    lm_row(o1=1014 * ADA + 1), ORIG + ":130")
add("M21 wallet mode, produced ADA short by 1 lovelace", False, ok_wallet(o1=1005 * ADA - 1), ORIG + ":127")
add("M22 wallet mode, produced ADA over by 1 lovelace", False, ok_wallet(o1=1005 * ADA + 1), ORIG + ":127")
i, o, m, r = wallet_mode()
add("M23 wallet mode, ledger output with another inline datum is not produced", False,
    row(i, [lout(1005 * ADA, datum="Constr 2 [I 0]"), WOUT], m, r), ORIG + ":120")
add("M24 wallet mode, ledger output without a datum is not produced", False,
    row(i, [lout(1005 * ADA, datum="Constr 0 []"), WOUT], m, r), ORIG + ":120")
add("M25 wallet mode, ledger output with a datum hash is not produced", False,
    row(i, [lout(1005 * ADA, datum="Constr 1 [B #%s]" % ("dd" * 32)), WOUT], m, r), ORIG + ":120")
add("M26 wallet mode, an extra hash-datum ledger output is ignored", True,
    row(i, [lout(1005 * ADA), lout(77 * ADA, datum="Constr 1 [B #%s]" % ("dd" * 32)), WOUT], m, r), ORIG + ":120")
add("M27 wallet mode, an extra key-address output is ignored", True,
    row(i, [lout(1005 * ADA), txout(BEN, 50 * ADA), WOUT], m, r), ORIG + ":120")
add("M28 wallet mode, a ledger input with 3999999 lovelace is not spent from the ledger", True,
    row([lin(0, 3999999), FEEIN], [lout(1000 * ADA), WOUT], m, redeemer(v=1000, deps=((TA, 1),))), ORIG + ":108-109")
add("M29 wallet mode, a ledger input of exactly 4000000 lovelace is spent from the ledger", True,
    row([lin(0, 4 * ADA), FEEIN], [lout(1000 * ADA), WOUT], m, redeemer(v=996, deps=((TA, 1),))), ORIG + ":109")
add("M30 wallet mode, balance that would need the 3999999-lovelace input counted", False,
    row([lin(0, 3999999), FEEIN], [lout(1000 * ADA + 3999999), WOUT], m, redeemer(v=1000, deps=((TA, 1),))), ORIG + ":108-109")

# cond5 (:45-63, :132)
TWO_TOK = {(ZP, TC): 1, (ZP, "04"): 1}
ONE_TOK = {(ZP, TC): 1}


def w(ada_in, v, outs, extra=None, fees=2):
    """Wallet-mode shape with explicit produced outputs (ledger input may hold tokens)."""
    return row([lin(0, ada_in, extra), FEEIN], list(outs) + [WOUT], MINT1,
               redeemer(v=v, fees=fees, deps=((TA, 1),)))


add("M31 first produced output of 15 ADA (< 1000 ADA)", False, w(10 * ADA, 5, [lout(15 * ADA)]), ORIG + ":49")
add("M32 first produced output of exactly 1000 ADA", True, w(995 * ADA, 5, [lout(1000 * ADA)]), ORIG + ":49")
add("M33 first produced output of 999999999 lovelace", False,
    w(994 * ADA + 999999, 5, [lout(999999999)]), ORIG + ":49")
add("M34 first produced output with three assets", False,
    w(1000 * ADA, 5, [lout(1005 * ADA, TWO_TOK)], TWO_TOK), ORIG + ":49")
add("M35 first produced output with two assets", True,
    w(1000 * ADA, 5, [lout(1005 * ADA, ONE_TOK)], ONE_TOK), ORIG + ":49")
add("M36 second produced output of 4 ADA plus one token", True,
    w(1100 * ADA, 6, [lout(1102 * ADA), lout(4 * ADA, ONE_TOK)], ONE_TOK), ORIG + ":59")
add("M37 second produced output of 5 ADA plus one token", False,
    w(1100 * ADA, 6, [lout(1101 * ADA), lout(5 * ADA, ONE_TOK)], ONE_TOK), ORIG + ":59")
add("M38 second produced output of 4 ADA only", False,
    w(1100 * ADA, 6, [lout(1102 * ADA, ONE_TOK), lout(4 * ADA)], ONE_TOK), ORIG + ":59")
add("M39 second produced output of 4 ADA plus two tokens", False,
    w(1100 * ADA, 6, [lout(1102 * ADA), lout(4 * ADA, TWO_TOK)], TWO_TOK), ORIG + ":59")
add("M40 small produced output first, large one second", False,
    w(1100 * ADA, 6, [lout(4 * ADA, ONE_TOK), lout(1102 * ADA)], ONE_TOK), ORIG + ":49")
add("M41 third produced output of 4 ADA plus one token", True,
    w(1100 * ADA, 6, [lout(1098 * ADA), lout(4 * ADA, ONE_TOK), lout(4 * ADA, {(ZP, "04"): 1})], TWO_TOK), ORIG + ":55-62")
add("M42 third produced output of 5 ADA plus one token", False,
    w(1100 * ADA, 6, [lout(1097 * ADA), lout(4 * ADA, ONE_TOK), lout(5 * ADA, {(ZP, "04"): 1})], TWO_TOK), ORIG + ":55-62")


# cond6 (:134-151)
def CHG(a, h=CH):
    return txout(h, a)


add("M43 v = -3, fees 2: change output of exactly 1 ADA covers the skim", True,
    row(*wallet_mode(ada_in=1010 * ADA, v=-3, extra_outs=[CHG(1 * ADA)])), ORIG + ":143-151")
add("M44 v = -3, fees 2: change output of 999999 lovelace", False,
    row(*wallet_mode(ada_in=1010 * ADA, v=-3, extra_outs=[CHG(1 * ADA - 1)])), ORIG + ":147-148")
add("M45 v = -3, fees 2: no change output", False,
    row(*wallet_mode(ada_in=1010 * ADA, v=-3)), ORIG + ":143-151")
add("M46 v = -3, fees 2: the 1 ADA output goes to another address", False,
    row(*wallet_mode(ada_in=1010 * ADA, v=-3, extra_outs=[CHG(1 * ADA, h="cd" * 28)])), ORIG + ":147")
add("M47 v = -3, fees -2: abs(fees) makes the skim 1 ADA", True,
    row(*wallet_mode(ada_in=1010 * ADA, v=-3, fees=-2, extra_outs=[CHG(1 * ADA)])), ORIG + ":76")
add("M48 v = -3, fees -2: change output of 999999 lovelace", False,
    row(*wallet_mode(ada_in=1010 * ADA, v=-3, fees=-2, extra_outs=[CHG(1 * ADA - 1)])), ORIG + ":76")


def lm_deposits(change_ada, v=-100):
    i, o, m, r = ledger_mode(ada_in=1200 * ADA, v=v, o1=1104 * ADA)
    return row(i, o + [CHG(change_ada)], m, r)


add("M49 ledger mode v = -100: deposits cut the skim to 90 ADA, change of 90 ADA", True,
    lm_deposits(90 * ADA), ORIG + ":135-151")
add("M50 ledger mode v = -100: change of 89999999 lovelace", False,
    lm_deposits(90 * ADA - 1), ORIG + ":135-151")
add("M51 wallet mode v = -100 with 2 deposits declared: change of 95 ADA", False,
    row(*wallet_mode(ada_in=1200 * ADA, v=-100, mint=MINT2, deps=((TA, 1), (TB, 1)), extra_outs=[CHG(95 * ADA)])),
    ORIG + ":135-142")
add("M52 wallet mode v = -100 with 2 deposits declared: change of 98 ADA", True,
    row(*wallet_mode(ada_in=1200 * ADA, v=-100, mint=MINT2, deps=((TA, 1), (TB, 1)), extra_outs=[CHG(98 * ADA)])),
    ORIG + ":135-142")

# cond7 (:154-161)
add("M53 wallet mode, mint of 2 units of one token", False,
    row(*wallet_mode(mint={(SYM, TA): 2}, deps=((TA, 2),))), ORIG + ":159")
add("M54 ledger mode burn of one unit (abs 1)", True,
    row([lin(0, 1010 * ADA, {(SYM, TA): 1}), FEEIN], [lout(2006 * ADA)], {(SYM, TA): -1},
        redeemer(v=1000, deps=((TA, -1),))), ORIG + ":159")
add("M55 ledger mode burn of two units", False,
    row([lin(0, 1010 * ADA, {(SYM, TA): 2}), FEEIN], [lout(2002 * ADA)], {(SYM, TA): -2},
        redeemer(v=1000, deps=((TA, -2),))), ORIG + ":159")

# value algebra over several UTxOs (:103-124)
add("M56 wallet mode, two ledger inputs are summed", True,
    row([lin(0, 600 * ADA), lin(1, 400 * ADA), FEEIN], [lout(1005 * ADA), WOUT], MINT1, redeemer(v=5, deps=((TA, 1),))),
    ORIG + ":114-127")
add("M57 wallet mode, two identical 4 ADA produced outputs both count", True,
    w(1100 * ADA, 6, [lout(1098 * ADA), lout(4 * ADA, ONE_TOK), lout(4 * ADA, ONE_TOK)], {(ZP, TC): 2}),
    ORIG + ":117-124")
add("M58 wallet mode, a token of the spent ledger input is dropped from the produced output", False,
    w(1000 * ADA, 5, [lout(1005 * ADA)], ONE_TOK), ORIG + ":115-127")
add("M59 wallet mode, a token appears in the produced output that was not spent", False,
    w(1000 * ADA, 5, [lout(1005 * ADA, ONE_TOK)]), ORIG + ":124-127")
i, o, m, r = wallet_mode()
add("M60 wallet mode, signature of 63 bytes", False,
    row(i, o, m, redeemer(v=5, deps=((TA, 1),), sig=b"\x01" * 63)), ORIG + ":88")
add("M61 wallet mode, redeemer is an integer, not the 4-tuple", False, row(i, o, m, I(5)), ORIG + ":37-75")

# Ledger spending validator (:172-183)
add("L01 Ledger spend, Mint(policy) redeemer present", True,
    spendrow("Map [(%s, Constr 0 [])]" % MINT_KEY), ORIG + ":180-182")
add("L02 Ledger spend, no redeemers", False, spendrow("Map []"), ORIG + ":182")
add("L03 Ledger spend, Mint(other policy) only", False,
    spendrow("Map [(%s, Constr 0 [])]" % OTHER_MINT_KEY), ORIG + ":181-182")
add("L04 Ledger spend, a Spending redeemer only", False,
    spendrow("Map [(%s, Constr 0 [])]" % SPEND_KEY), ORIG + ":182")
add("L05 Ledger spend, Spending redeemer then Mint(policy)", True,
    spendrow("Map [(%s, Constr 0 []), (%s, I 5)]" % (SPEND_KEY, MINT_KEY)), ORIG + ":182")
add("L06 Ledger spend, Mint(policy) present, datum and redeemer are ignored (not Void)", True,
    spendrow("Map [(%s, Constr 0 [])]" % MINT_KEY, datum="I 7", red="B #00"), ORIG + ":174-175")
add("L07 Ledger spend, Mint(policy) present, redeemer value is ignored", True,
    spendrow("Map [(%s, I 99)]" % MINT_KEY), ORIG + ":182")


if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
