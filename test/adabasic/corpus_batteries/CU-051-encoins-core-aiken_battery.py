# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-051-encoins-core-aiken
#   original: encryptedcoins/encoins-core-aiken @ 76f05275cf4bf9aae78916ce74a4f9826acabe0a : validators/encoins.ak
#   fetched blob sha: 505556774d150b4ef9f25af43f3caab99654a744 (origin: github; bytes fetched at the pinned commit)
#   source sha256: a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb (== SOURCE.md / .abas header)
# DEPLOYMENT: the minting policy is parameterised with par = (beacon Value, verifierPKH ByteArray)
# (encoins.ak:21-22) and the Ledger validator with EncoinsLedgerValidatorParams { policyId } (encoins.ak:168-170).
# The artifact PARAMETERs Verifier, BeaconPolicies / BeaconTokens / BeaconQtys (the flattened beacon Value) and
# LedgerPolicy are applied through the --params sidecar written below: beacon = one token (dd*28, "BEAC")
# quantity 1, verifier = the ed25519 key of the seed 0x07*32 (the battery signs with it), LedgerPolicy = cc*28
# (the policy's own symbol).
# LIBRARY: encoins_core_aiken/value_extra.ak (the same pinned commit) only provides isNonnegativeValue =
# all(flatten(val), quantity >= 0); every other helper is aiken-lang/stdlib.
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: encoins.ak:172-177 KIND ledgerValidatorCheck _datum: Void = Constr 0 [] (the minting leg has no datum)
#   redeemer: encoins.ak:37-38 KIND EncoinsRedeemerOnChain = Aiken 4-tuple (TxParams, EncoinsInputOnChain, ProofHash, ProofSignature) = Data List [List [ledgerAddr, changeAddr, fees], List [v, Map inputs], B proofHash, B sig]; the Ledger validator's Void redeemer is Constr 0 [] (encoins.ak:172-177)
# WIRE-DATUM: none|Constr(tags=0;arity=0)|int @ encoins.ak:172-177
# WIRE-REDEEMER: list|Constr(tags=0;arity=0)|int|bytes @ encoins.ak:37-38
#   row 1: encoins.ak:65-164
#   row 2: encoins.ak:127
#   row 3: encoins.ak:91-100
#   row 4: encoins.ak:96
#   row 5: encoins.ak:96-97
#   row 6: encoins.ak:92-100
#   row 7: encoins.ak:97-98
#   row 8: encoins.ak:93-99
#   row 9: encoins.ak:97-98
#   row 10: encoins.ak:85
#   row 11: encoins.ak:85
#   row 12: encoins.ak:85
#   row 13: encoins.ak:85
#   row 14: encoins.ak:85
#   row 15: encoins.ak:84-85
#   row 16: encoins.ak:88
#   row 17: encoins.ak:42
#   row 18: encoins.ak:41-42
#   row 19: encoins.ak:130
#   row 20: encoins.ak:130
#   row 21: encoins.ak:127
#   row 22: encoins.ak:127
#   row 23: encoins.ak:120
#   row 24: encoins.ak:120
#   row 25: encoins.ak:120
#   row 26: encoins.ak:120
#   row 27: encoins.ak:120
#   row 28: encoins.ak:108-109
#   row 29: encoins.ak:109
#   row 30: encoins.ak:108-109
#   row 31: encoins.ak:49
#   row 32: encoins.ak:49
#   row 33: encoins.ak:49
#   row 34: encoins.ak:49
#   row 35: encoins.ak:49
#   row 36: encoins.ak:59
#   row 37: encoins.ak:59
#   row 38: encoins.ak:59
#   row 39: encoins.ak:59
#   row 40: encoins.ak:49
#   row 41: encoins.ak:55-62
#   row 42: encoins.ak:55-62
#   row 43: encoins.ak:143-151
#   row 44: encoins.ak:147-148
#   row 45: encoins.ak:143-151
#   row 46: encoins.ak:147
#   row 47: encoins.ak:76
#   row 48: encoins.ak:76
#   row 49: encoins.ak:135-151
#   row 50: encoins.ak:135-151
#   row 51: encoins.ak:135-142
#   row 52: encoins.ak:135-142
#   row 53: encoins.ak:159
#   row 54: encoins.ak:159
#   row 55: encoins.ak:159
#   row 56: encoins.ak:114-127
#   row 57: encoins.ak:117-124
#   row 58: encoins.ak:115-127
#   row 59: encoins.ak:124-127
#   row 60: encoins.ak:88
#   row 61: encoins.ak:37-75
#   row 62: encoins.ak:180-182
#   row 63: encoins.ak:182
#   row 64: encoins.ak:181-182
#   row 65: encoins.ak:182
#   row 66: encoins.ak:182
#   row 67: encoins.ak:174-175
#   row 68: encoins.ak:182
#!/usr/bin/env python3
"""Battery CU-051 ENCOINS core (minting policy + Ledger spending validator).

Oracle: pinned original validators/encoins.ak @ 76f05275 read line by line (a
cite per row). The minting leg encoinsPolicyCheck (:65-165) is the conjunction
cond0 && cond1 && cond2 && (cond3 || cond4) && cond5 && cond6 && cond7 (:164);
the Ledger validator ledgerValidatorCheck (:172-183) accepts when the tx
redeemers map has the key Mint(policyId). Signatures are real ed25519 over
sha2_256 of the Plutus CBOR of the redeemer tuple (params, input, proofHash),
computed by cbor() below. Every row is a V3 ScriptContext in the original's own
wire shape (the redeemer tuple is a Data list, the deposits a Data map). The
original is an Aiken script built against a V2 context, so every verdict is a
source-derived oracle fed through V3 contexts, with the stdlib reading of the
value algebra stated in the unit header.
Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=24/24 rej=44/44 disclosed=0 rows=68.
"""
import hashlib
import json
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives import serialization
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-051-encoins-core-aiken"
TAG = "cu051"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)


def _keypair(seed_byte):
    sk = Ed25519PrivateKey.from_private_bytes(bytes([seed_byte]) * 32)
    vk = sk.public_key().public_bytes(serialization.Encoding.Raw, serialization.PublicFormat.Raw)
    return sk, vk


SK, VK = _keypair(7)                      # verifierPKH parameter (sidecar)
OTHER_SK, _ = _keypair(9)
SYM = bytes.fromhex("cc" * 28)            # the policy's own symbol (Mint(encoinsSymb), :73)
ZP = bytes.fromhex("ee" * 28)             # a foreign policy
BP, BN = bytes.fromhex("dd" * 28), bytes.fromhex("42454143")   # beacon token (sidecar)
LH = bytes.fromhex("aa" * 28)             # the Ledger script hash (ledgerAddr script credential)
CH = bytes.fromhex("bc" * 28)             # change address key hash
BEN = bytes.fromhex("99" * 28)            # a wallet key hash
OWN = bytes.fromhex("11" * 32)            # tx id of the ledger inputs
OTHER = bytes.fromhex("22" * 32)
TA, TB, TC, TD = b"\x01", b"\x02", b"\x03", b"\x04"
PH = bytes.fromhex("99" * 32)             # proofHash (opaque, hashed only)
ADA = 1_000_000
VOID = C.Constr(0, ())
VOID_IN = C.Constr(2, (VOID,))            # InlineDatum(Void) (:120)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu051.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Verifier": VK.hex(), "BeaconPolicies": [BP.hex()], "BeaconTokens": [BN.hex()],
               "BeaconQtys": [1], "LedgerPolicy": SYM.hex()}, _f)


# ------------------------------------------------------------ Plutus CBOR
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
    """Plutus serialiseData encoding (indefinite non-empty lists, definite maps,
    64-byte bytestring chunks, CIP-0042 constructor tags)."""
    if isinstance(d, C.Integer):
        n = d.value
        return _head(0, n) if n >= 0 else _head(1, -1 - n)
    if isinstance(d, C.Bytes):
        bs = d.value
        if len(bs) <= 64:
            return _head(2, len(bs)) + bs
        out = b"\x5f"
        for k in range(0, len(bs), 64):
            out += _head(2, len(bs[k:k + 64])) + bs[k:k + 64]
        return out + b"\xff"
    if isinstance(d, C.List):
        return b"\x80" if not d.items else b"\x9f" + b"".join(cbor(x) for x in d.items) + b"\xff"
    if isinstance(d, C.Map):
        return _head(5, len(d.pairs)) + b"".join(cbor(a) + cbor(b) for a, b in d.pairs)
    lst = b"\x80" if not d.fields else b"\x9f" + b"".join(cbor(x) for x in d.fields) + b"\xff"
    return _head(6, 121 + d.tag) + lst


# ----------------------------------------------------------------- Values
def value(ada, extra=None):
    """Canonical Value: ADA first, then policies and token names ascending."""
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(ada)),)))]
    by = {}
    for (pol, tn), q in (extra or {}).items():
        by.setdefault(pol, []).append((tn, q))
    for pol in sorted(by):
        pairs.append((C.b(pol), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by[pol])))))
    return C.Map(tuple(pairs))


def mint_map(mint):
    by = {}
    for (pol, tn), q in (mint or {}).items():
        by.setdefault(pol, []).append((tn, q))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by[pol]))))
                       for pol in sorted(by)))


def addr(h, script):
    return C.Constr(0, (C.Constr(1 if script else 0, (C.b(h),)), C.nothing()))


LA = addr(LH, True)                       # Address(script credential, no stake)
CA = addr(CH, False)


def txout(h, ada, extra=None, script=False, datum=None):
    d = C.Constr(0, ()) if datum is None else datum
    return C.Constr(0, (addr(h, script), value(ada, extra), d, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def lout(ada, extra=None, datum=VOID_IN):
    return txout(LH, ada, extra, script=True, datum=datum)


def lin(idx, ada, extra=None, datum=VOID_IN):
    return txin(OWN, idx, lout(ada, extra, datum))


FEEIN = txin(OTHER, 1, txout(BEN, 9 * ADA))


def refin(ada=5 * ADA, extra=None, h=LH, script=True, idx=0):
    return txin(bytes.fromhex("55" * 32), idx,
                txout(h, ada, {(BP, BN): 1} if extra is None else extra, script=script, datum=VOID_IN))


# --------------------------------------------------------------- Redeemer
def redeemer(la=LA, ca=CA, fees=2, v=1000, deps=((TA, 1), (TB, 1)), proof=PH,
             signer=SK, sign_fees=None, sign_proof=None, sig=None):
    params = C.List((la, ca, C.i(fees)))
    inp = C.List((C.i(v), C.Map(tuple((C.b(t), C.i(q)) for t, q in deps))))
    spar = params if sign_fees is None else C.List((la, ca, C.i(sign_fees)))
    spr = C.b(proof if sign_proof is None else sign_proof)
    digest = hashlib.sha256(cbor(C.List((spar, inp, spr)))).digest()
    s = signer.sign(digest) if sig is None else sig
    return C.List((params, inp, C.b(proof), C.b(s)))


# ----------------------------------------------------------------- Specs
def S(inputs, outputs, mint, red, refs=None, redeemers=None):
    return {"inputs": inputs, "outputs": outputs, "mint": mint, "red": red,
            "refs": [refin()] if refs is None else refs, "redeemers": redeemers}


def MC(s):
    """The minting ScriptContext of a spec (Minting = Constr 0 [policy], :73)."""
    info = C.tx_info(inputs=s["inputs"], reference_inputs=s["refs"], outputs=s["outputs"],
                     mint=mint_map(s["mint"]), redeemers=s["redeemers"], tx_id=bytes.fromhex("77" * 32))
    return C.script_context(info, s["red"], C.minting_script_info(SYM))


def RD(s):
    return s["red"]


MINT2 = {(SYM, TA): 1, (SYM, TB): 1}
MINT1 = {(SYM, TA): 1}
WOUT = txout(BEN, 2 * ADA, {(SYM, TA): 1})      # the minted unit parked with a wallet
ONE_TOK = {(ZP, TC): 1}
TWO_TOK = {(ZP, TC): 1, (ZP, TD): 1}


def lm(**over):
    """Ledger mode accept base (:130): spend a 10 ADA ledger UTxO, deposit 2
    units (8 ADA), fund v = 1000 ADA; first output 1014 ADA + A, second 4 ADA + B."""
    p = dict(ada_in=10 * ADA, v=1000, fees=2, o1=1014 * ADA, o2=4 * ADA, refs=None)
    p.update(over)
    return S([lin(0, p["ada_in"]), FEEIN],
             [lout(p["o1"], {(SYM, TA): 1}), lout(p["o2"], {(SYM, TB): 1})],
             MINT2, redeemer(v=p["v"], fees=p["fees"]), refs=p["refs"])


def wm(ada_in=1000 * ADA, v=5, fees=2, o1=None, outs=None, extra_outs=(), mint=None, deps=None,
       red=None, refs=None, **rk):
    """Wallet mode accept base (:127): spend a ledger UTxO, add v ADA; the
    minted unit goes to a wallet output."""
    o1 = ada_in + v * ADA if o1 is None else o1
    mint = MINT1 if mint is None else mint
    deps = ((TA, 1),) if deps is None else deps
    produced = [lout(o1)] + list(extra_outs) if outs is None else list(outs)
    return S([lin(0, ada_in), FEEIN], produced + [WOUT], mint,
             redeemer(v=v, fees=fees, deps=deps, **rk) if red is None else red, refs=refs)


def wmx(ada_in, v, outs, extra=None, fees=2):
    """Wallet-mode shape with explicit produced outputs (the ledger input may hold tokens)."""
    return S([lin(0, ada_in, extra), FEEIN], list(outs) + [WOUT], MINT1,
             redeemer(v=v, fees=fees, deps=((TA, 1),)))


def CHG(a, h=CH):
    return txout(h, a)


def lm_dep(change_ada, v=-100):
    s = lm(ada_in=1200 * ADA, v=v, o1=1104 * ADA)
    s["outputs"] = s["outputs"] + [CHG(change_ada)]
    return s


# Ledger spending validator (:172-183): Void datum and Void redeemer ride the
# Spending ScriptInfo; the transaction redeemers map is the witness.
MINT_KEY = C.Constr(0, (C.b(SYM),))
OTHER_MINT_KEY = C.Constr(0, (C.b(ZP),))
SPEND_KEY = C.Constr(1, (C.Constr(0, (C.b(OWN), C.i(0))),))


def rmap(*pairs):
    return C.Map(tuple(pairs))


def SC(redeemers, datum=VOID, red=VOID):
    info = C.tx_info(inputs=[txin(OWN, 0, lout(10 * ADA, datum=VOID)), FEEIN], redeemers=redeemers,
                     tx_id=bytes.fromhex("77" * 32))
    return C.script_context(info, red, C.spending_script_info(OWN, 0, datum))


cases = [
    ("M01 ledger mode: signed, 2 deposits, balanced, first 1014 ADA, second 4 ADA", MC(s := lm()), None, RD(s), "accept", "accept"),  # encoins.ak:65-164 all seven conjuncts hold in Ledger mode
    ("M02 wallet mode: signed, balanced by v = 5 ADA, first output 1005 ADA", MC(s := wm()), None, RD(s), "accept", "accept"),  # encoins.ak:127 cond3 vIn == merge(vOut, val)
    ("M03 ledger mode, no reference input", MC(s := lm(refs=[])), None, RD(s), "reject", "reject"),  # encoins.ak:91-100 cond2 any over no reference input fails
    ("M04 ledger mode, beacon at a key address", MC(s := lm(refs=[refin(h=BEN, script=False)])), None, RD(s), "reject", "reject"),  # encoins.ak:96 o.address == ledgerAddr fails
    ("M05 ledger mode, ledger-address reference input without the beacon", MC(s := lm(refs=[refin(extra={})])), None, RD(s), "reject", "reject"),  # encoins.ak:96-97 merge(o.value, negate(beacon)) has a negative entry
    ("M06 ledger mode, beacon on a different reference input", MC(s := lm(refs=[refin(extra={}), refin(h=BEN, script=False, idx=1)])), None, RD(s), "reject", "reject"),  # encoins.ak:92-100 the beacon holder is not at the ledger address
    ("M07 ledger mode, beacon quantity 2 plus a foreign token (>= beacon)", MC(s := lm(refs=[refin(extra={(BP, BN): 2, (ZP, TC): 9})])), None, RD(s), "accept", "accept"),  # encoins.ak:97-98 surplus is non-negative
    ("M08 ledger mode, first reference input wrong, second valid", MC(s := lm(refs=[refin(extra={}), refin(idx=1)])), None, RD(s), "accept", "accept"),  # encoins.ak:93-99 any finds the second
    ("M09 ledger mode, the reference input holds the beacon token name under another policy", MC(s := lm(refs=[refin(extra={(ZP, BN): 1})])), None, RD(s), "reject", "reject"),  # encoins.ak:97-98 the beacon (policy, name) is missing
    ("M10 wallet mode, redeemer deposits differ in quantity from the mint", MC(s := wm(red=redeemer(v=5, deps=((TA, 2),)))), None, RD(s), "reject", "reject"),  # encoins.ak:85 actual == inputs fails
    ("M11 wallet mode, redeemer names another token", MC(s := wm(red=redeemer(v=5, deps=((TB, 1),)))), None, RD(s), "reject", "reject"),  # encoins.ak:85 actual == inputs fails
    ("M12 two units minted, redeemer deposit list in the reverse order", MC(s := wm(mint=MINT2, deps=((TB, 1), (TA, 1)))), None, RD(s), "reject", "reject"),  # encoins.ak:85 list equality is order sensitive
    ("M13 two units minted, redeemer deposit list in mint order (wallet mode)", MC(s := wm(mint=MINT2, deps=((TA, 1), (TB, 1)))), None, RD(s), "accept", "accept"),  # encoins.ak:85 actual == inputs holds
    ("M14 wallet mode, a second policy also mints", MC(s := wm(mint={(SYM, TA): 1, (ZP, TA): 1})), None, RD(s), "reject", "reject"),  # encoins.ak:85 policies(vMint) == [encoinsSymb] fails
    ("M15 wallet mode, only a foreign policy mints", MC(s := wm(mint={(ZP, TA): 1}, deps=(), red=redeemer(v=5, deps=()))), None, RD(s), "reject", "reject"),  # encoins.ak:84-85 policies(vMint) is not [encoinsSymb]
    ("M16 wallet mode, signature by another key", MC(s := wm(red=redeemer(v=5, deps=((TA, 1),), signer=OTHER_SK))), None, RD(s), "reject", "reject"),  # encoins.ak:88 verify_ed25519_signature fails
    ("M17 wallet mode, signature signed over another proof hash", MC(s := wm(red=redeemer(v=5, deps=((TA, 1),), sign_proof=bytes.fromhex("98" * 32)))), None, RD(s), "reject", "reject"),  # encoins.ak:42 hashRedeemer covers the proof hash
    ("M18 wallet mode, signature signed over other fees", MC(s := wm(red=redeemer(v=5, deps=((TA, 1),), sign_fees=3))), None, RD(s), "reject", "reject"),  # encoins.ak:41-42 hashRedeemer covers the params
    ("M19 ledger mode, produced ADA short by 1 lovelace", MC(s := lm(o1=1014 * ADA - 1)), None, RD(s), "reject", "reject"),  # encoins.ak:130 cond4 equality fails (and cond3)
    ("M20 ledger mode, produced ADA over by 1 lovelace", MC(s := lm(o1=1014 * ADA + 1)), None, RD(s), "reject", "reject"),  # encoins.ak:130 cond4 equality fails (and cond3)
    ("M21 wallet mode, produced ADA short by 1 lovelace", MC(s := wm(o1=1005 * ADA - 1)), None, RD(s), "reject", "reject"),  # encoins.ak:127 cond3 equality fails
    ("M22 wallet mode, produced ADA over by 1 lovelace", MC(s := wm(o1=1005 * ADA + 1)), None, RD(s), "reject", "reject"),  # encoins.ak:127 cond3 equality fails
    ("M23 wallet mode, ledger output with another inline datum is not produced", MC(s := wm(outs=[lout(1005 * ADA, datum=C.Constr(2, (C.Constr(2, (C.i(0),)),)))])), None, RD(s), "reject", "reject"),  # encoins.ak:120 x.datum == InlineDatum(Void) filters the output out
    ("M24 wallet mode, ledger output without a datum is not produced", MC(s := wm(outs=[lout(1005 * ADA, datum=C.Constr(0, ()))])), None, RD(s), "reject", "reject"),  # encoins.ak:120 NoOutputDatum is not InlineDatum(Void)
    ("M25 wallet mode, ledger output with a datum hash is not produced", MC(s := wm(outs=[lout(1005 * ADA, datum=C.Constr(1, (C.b(bytes.fromhex("dd" * 32)),)))])), None, RD(s), "reject", "reject"),  # encoins.ak:120 a datum hash is not InlineDatum(Void)
    ("M26 wallet mode, an extra hash-datum ledger output is ignored", MC(s := wm(outs=[lout(1005 * ADA), lout(77 * ADA, datum=C.Constr(1, (C.b(bytes.fromhex("dd" * 32)),)))])), None, RD(s), "accept", "accept"),  # encoins.ak:120 only InlineDatum(Void) outputs are produced
    ("M27 wallet mode, an extra key-address output is ignored", MC(s := wm(outs=[lout(1005 * ADA), txout(BEN, 50 * ADA)])), None, RD(s), "accept", "accept"),  # encoins.ak:120 only outputs at ledgerAddr are produced
    ("M28 wallet mode, a ledger input with 3999999 lovelace is not spent from the ledger", MC(s := S([lin(0, 3999999), FEEIN], [lout(1000 * ADA), WOUT], MINT1, redeemer(v=1000, deps=((TA, 1),)))), None, RD(s), "accept", "accept"),  # encoins.ak:108-109 the input fails the 4000000 retention filter
    ("M29 wallet mode, a ledger input of exactly 4000000 lovelace is spent from the ledger", MC(s := S([lin(0, 4 * ADA), FEEIN], [lout(1000 * ADA), WOUT], MINT1, redeemer(v=996, deps=((TA, 1),)))), None, RD(s), "accept", "accept"),  # encoins.ak:109 4000000 - 4000000 = 0 is non-negative
    ("M30 wallet mode, balance that would need the 3999999-lovelace input counted", MC(s := S([lin(0, 3999999), FEEIN], [lout(1000 * ADA + 3999999), WOUT], MINT1, redeemer(v=1000, deps=((TA, 1),)))), None, RD(s), "reject", "reject"),  # encoins.ak:108-109 the short input is not counted in vOut
    ("M31 first produced output of 15 ADA (< 1000 ADA)", MC(s := wmx(10 * ADA, 5, [lout(15 * ADA)])), None, RD(s), "reject", "reject"),  # encoins.ak:49 lovelace_of(x) >= minMaxAdaTxOutInLedger fails
    ("M32 first produced output of exactly 1000 ADA", MC(s := wmx(995 * ADA, 5, [lout(1000 * ADA)])), None, RD(s), "accept", "accept"),  # encoins.ak:49 1000 ADA meets minMaxAdaTxOutInLedger
    ("M33 first produced output of 999999999 lovelace", MC(s := wmx(994 * ADA + 999999, 5, [lout(999999999)])), None, RD(s), "reject", "reject"),  # encoins.ak:49 one lovelace under the bound
    ("M34 first produced output with three assets", MC(s := wmx(1000 * ADA, 5, [lout(1005 * ADA, TWO_TOK)], TWO_TOK)), None, RD(s), "reject", "reject"),  # encoins.ak:49 length(flatten(x)) <= 2 fails
    ("M35 first produced output with two assets", MC(s := wmx(1000 * ADA, 5, [lout(1005 * ADA, ONE_TOK)], ONE_TOK)), None, RD(s), "accept", "accept"),  # encoins.ak:49 ADA plus one token is two assets
    ("M36 second produced output of 4 ADA plus one token", MC(s := wmx(1100 * ADA, 6, [lout(1102 * ADA), lout(4 * ADA, ONE_TOK)], ONE_TOK)), None, RD(s), "accept", "accept"),  # encoins.ak:59 the rest are 2 assets and exactly 4000000
    ("M37 second produced output of 5 ADA plus one token", MC(s := wmx(1100 * ADA, 6, [lout(1101 * ADA), lout(5 * ADA, ONE_TOK)], ONE_TOK)), None, RD(s), "reject", "reject"),  # encoins.ak:59 lovelace_of(x) == minAdaTxOutInLedger fails
    ("M38 second produced output of 4 ADA only", MC(s := wmx(1100 * ADA, 6, [lout(1102 * ADA, ONE_TOK), lout(4 * ADA)], ONE_TOK)), None, RD(s), "reject", "reject"),  # encoins.ak:59 length(flatten(x)) == 2 fails
    ("M39 second produced output of 4 ADA plus two tokens", MC(s := wmx(1100 * ADA, 6, [lout(1102 * ADA), lout(4 * ADA, TWO_TOK)], TWO_TOK)), None, RD(s), "reject", "reject"),  # encoins.ak:59 length(flatten(x)) == 2 fails
    ("M40 small produced output first, large one second", MC(s := wmx(1100 * ADA, 6, [lout(4 * ADA, ONE_TOK), lout(1102 * ADA)], ONE_TOK)), None, RD(s), "reject", "reject"),  # encoins.ak:49 the FIRST output must be the large one
    ("M41 third produced output of 4 ADA plus one token", MC(s := wmx(1100 * ADA, 6, [lout(1098 * ADA), lout(4 * ADA, ONE_TOK), lout(4 * ADA, {(ZP, TD): 1})], TWO_TOK)), None, RD(s), "accept", "accept"),  # encoins.ak:55-62 checkLedgerOuputValue2 recurses over the tail
    ("M42 third produced output of 5 ADA plus one token", MC(s := wmx(1100 * ADA, 6, [lout(1097 * ADA), lout(4 * ADA, ONE_TOK), lout(5 * ADA, {(ZP, TD): 1})], TWO_TOK)), None, RD(s), "reject", "reject"),  # encoins.ak:55-62 the recursion rejects the third output
    ("M43 v = -3, fees 2: change output of exactly 1 ADA covers the skim", MC(s := wm(ada_in=1010 * ADA, v=-3, extra_outs=[CHG(1 * ADA)])), None, RD(s), "accept", "accept"),  # encoins.ak:143-151 merge(o.value, skim) is non-negative
    ("M44 v = -3, fees 2: change output of 999999 lovelace", MC(s := wm(ada_in=1010 * ADA, v=-3, extra_outs=[CHG(1 * ADA - 1)])), None, RD(s), "reject", "reject"),  # encoins.ak:147-148 the change output is one lovelace short
    ("M45 v = -3, fees 2: no change output", MC(s := wm(ada_in=1010 * ADA, v=-3)), None, RD(s), "reject", "reject"),  # encoins.ak:143-151 lovelace_of(valToProtocol) < 0 and no change output
    ("M46 v = -3, fees 2: the 1 ADA output goes to another address", MC(s := wm(ada_in=1010 * ADA, v=-3, extra_outs=[CHG(1 * ADA, h=bytes.fromhex("cd" * 28))])), None, RD(s), "reject", "reject"),  # encoins.ak:147 o.address == changeAddr fails
    ("M47 v = -3, fees -2: abs(fees) makes the skim 1 ADA", MC(s := wm(ada_in=1010 * ADA, v=-3, fees=-2, extra_outs=[CHG(1 * ADA)])), None, RD(s), "accept", "accept"),  # encoins.ak:76 fees = abs(feesWithSign)
    ("M48 v = -3, fees -2: change output of 999999 lovelace", MC(s := wm(ada_in=1010 * ADA, v=-3, fees=-2, extra_outs=[CHG(1 * ADA - 1)])), None, RD(s), "reject", "reject"),  # encoins.ak:76 abs(fees) leaves a 1 ADA skim
    ("M49 ledger mode v = -100: deposits cut the skim to 90 ADA, change of 90 ADA", MC(s := lm_dep(90 * ADA)), None, RD(s), "accept", "accept"),  # encoins.ak:135-151 depositsOrZero counts in Ledger mode
    ("M50 ledger mode v = -100: change of 89999999 lovelace", MC(s := lm_dep(90 * ADA - 1)), None, RD(s), "reject", "reject"),  # encoins.ak:135-151 the change output is one lovelace short
    ("M51 wallet mode v = -100 with 2 deposits declared: change of 95 ADA", MC(s := wm(ada_in=1200 * ADA, v=-100, mint=MINT2, deps=((TA, 1), (TB, 1)), extra_outs=[CHG(95 * ADA)])), None, RD(s), "reject", "reject"),  # encoins.ak:135-142 cond4 is false so depositsOrZero = 0 and the skim is 98 ADA
    ("M52 wallet mode v = -100 with 2 deposits declared: change of 98 ADA", MC(s := wm(ada_in=1200 * ADA, v=-100, mint=MINT2, deps=((TA, 1), (TB, 1)), extra_outs=[CHG(98 * ADA)])), None, RD(s), "accept", "accept"),  # encoins.ak:135-142 depositsOrZero = 0, skim 98 ADA covered
    ("M53 wallet mode, mint of 2 units of one token", MC(s := wm(mint={(SYM, TA): 2}, deps=((TA, 2),))), None, RD(s), "reject", "reject"),  # encoins.ak:159 abs(quantity) == 1 fails
    ("M54 ledger mode burn of one unit (abs 1)", MC(s := S([lin(0, 1010 * ADA, {(SYM, TA): 1}), FEEIN], [lout(2006 * ADA)], {(SYM, TA): -1}, redeemer(v=1000, deps=((TA, -1),)))), None, RD(s), "accept", "accept"),  # encoins.ak:159 abs(-1) == 1 and the Ledger-mode sum balances
    ("M55 ledger mode burn of two units", MC(s := S([lin(0, 1010 * ADA, {(SYM, TA): 2}), FEEIN], [lout(2002 * ADA)], {(SYM, TA): -2}, redeemer(v=1000, deps=((TA, -2),)))), None, RD(s), "reject", "reject"),  # encoins.ak:159 abs(-2) == 1 fails
    ("M56 wallet mode, two ledger inputs are summed", MC(s := S([lin(0, 600 * ADA), lin(1, 400 * ADA), FEEIN], [lout(1005 * ADA), WOUT], MINT1, redeemer(v=5, deps=((TA, 1),)))), None, RD(s), "accept", "accept"),  # encoins.ak:114-127 vOut folds merge over every spent ledger input
    ("M57 wallet mode, two identical 4 ADA produced outputs both count", MC(s := wmx(1100 * ADA, 6, [lout(1098 * ADA), lout(4 * ADA, ONE_TOK), lout(4 * ADA, ONE_TOK)], {(ZP, TC): 2})), None, RD(s), "accept", "accept"),  # encoins.ak:117-124 vIn folds merge over every produced output, duplicates included
    ("M58 wallet mode, a token of the spent ledger input is dropped from the produced output", MC(s := wmx(1000 * ADA, 5, [lout(1005 * ADA)], ONE_TOK)), None, RD(s), "reject", "reject"),  # encoins.ak:115-127 the token leaves vOut but is not in vIn
    ("M59 wallet mode, a token appears in the produced output that was not spent", MC(s := wmx(1000 * ADA, 5, [lout(1005 * ADA, ONE_TOK)])), None, RD(s), "reject", "reject"),  # encoins.ak:124-127 the token is in vIn only
    ("M60 wallet mode, signature of 63 bytes", MC(s := wm(red=redeemer(v=5, deps=((TA, 1),), sig=b"\x01" * 63))), None, RD(s), "reject", "reject"),  # encoins.ak:88 verify_ed25519_signature fails on a malformed signature
    ("M61 wallet mode, redeemer is an integer, not the 4-tuple", MC(s := wm(red=C.i(5))), None, RD(s), "reject", "reject"),  # encoins.ak:37-75 the redeemer does not decode as the tuple
    ("L01 Ledger spend, Mint(policy) redeemer present", SC(rmap((MINT_KEY, VOID))), VOID, VOID, "accept", "accept"),  # encoins.ak:180-182 has_key(rdmrs, Mint(policyId))
    ("L02 Ledger spend, no redeemers", SC(C.Map(())), VOID, VOID, "reject", "reject"),  # encoins.ak:182 has_key on an empty dictionary
    ("L03 Ledger spend, Mint(other policy) only", SC(rmap((OTHER_MINT_KEY, VOID))), VOID, VOID, "reject", "reject"),  # encoins.ak:181-182 the key is another policy
    ("L04 Ledger spend, a Spending redeemer only", SC(rmap((SPEND_KEY, VOID))), VOID, VOID, "reject", "reject"),  # encoins.ak:182 a Spend purpose is not Mint(policyId)
    ("L05 Ledger spend, Spending redeemer then Mint(policy)", SC(rmap((SPEND_KEY, VOID), (MINT_KEY, C.i(5)))), VOID, VOID, "accept", "accept"),  # encoins.ak:182 has_key scans every entry
    ("L06 Ledger spend, Mint(policy) present, datum and redeemer are ignored (not Void)", SC(rmap((MINT_KEY, VOID)), datum=C.i(7), red=C.b(b"\x00")), C.i(7), C.b(b"\x00"), "accept", "accept"),  # encoins.ak:174-175 _datum and _redeemer are never read
    ("L07 Ledger spend, Mint(policy) present, redeemer value is ignored", SC(rmap((MINT_KEY, C.i(99)))), VOID, VOID, "accept", "accept"),  # encoins.ak:182 has_key does not read the value
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
