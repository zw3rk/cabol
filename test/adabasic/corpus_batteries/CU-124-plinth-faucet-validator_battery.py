# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-124-plinth-faucet-validator
#   original: lley154/cardano-plinth-examples @ 3ee4607dc51bd63524238d81b42c38cb1d513dbe : src/FaucetValidator.hs
#   fetched blob sha: 9d069a119bfafbcc3220e3dac7cb269e83872afa (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# FaucetValidator.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: FaucetValidator.hs:92-103 KIND FaucetDatum Constr 0 [withdrawalAmount, faucetTokenName]
#   redeemer: FaucetValidator.hs:105-112 KIND FaucetRedeemer Constr 0 [senderPkh, accessTokenName]
# WIRE-DATUM: Constr(tags=0;arity=2)|int|none @ FaucetValidator.hs:92-103
# WIRE-REDEEMER: Constr(tags=0;arity=1|2)|int @ FaucetValidator.hs:105-112
#   row 1: FaucetValidator.hs:171-175
#   row 2: FaucetValidator.hs:122-126
#   row 3: FaucetValidator.hs:128-135
#   row 4: FaucetValidator.hs:129
#   row 5: FaucetValidator.hs:132
#   row 6: FaucetValidator.hs:135
#   row 7: FaucetValidator.hs:135
#   row 8: FaucetValidator.hs:156-157
#   row 9: FaucetValidator.hs:143-146
#   row 10: FaucetValidator.hs:156-157
#   row 11: FaucetValidator.hs:126
#   row 12: FaucetValidator.hs:122-126
#   row 13: FaucetValidator.hs:132
#   row 14: FaucetValidator.hs:132
#   row 15: FaucetValidator.hs:129-132
#   row 16: FaucetValidator.hs:129
#   row 17: FaucetValidator.hs:135
#   row 18: FaucetValidator.hs:135
#   row 19: FaucetValidator.hs:135
#   row 20: FaucetValidator.hs:138-139
#   row 21: FaucetValidator.hs:144-146
#   row 22: FaucetValidator.hs:144-146
#   row 23: FaucetValidator.hs:144
#   row 24: FaucetValidator.hs:156-157
#   row 25: FaucetValidator.hs:156-157
#   row 26: FaucetValidator.hs:101
#   row 27: FaucetValidator.hs:101
#   row 28: FaucetValidator.hs:160-164
#   row 29: FaucetValidator.hs:164
#   row 30: FaucetValidator.hs:92-95
#   row 31: FaucetValidator.hs:184-186
#   row 32: FaucetValidator.hs:92-95
#   row 33: FaucetValidator.hs:105-108
#   row 34: FaucetValidator.hs:105-108
#   row 35: FaucetValidator.hs:184-186
#   row 36: FaucetValidator.hs:184-186
#!/usr/bin/env python3
"""Value battery CU-124 Plinth PPBL faucet validator (adabasic).

Oracle: pinned original lley154/cardano-plinth-examples @ 3ee4607d
(src/FaucetValidator.hs, sha256 match per SOURCE.md); verdicts hand-derived
from the source lines cited on each row (the module is {-# LANGUAGE Strict #-}).
Parameters FaucetParams (:82-90): accessTokenSymbol, faucetTokenSymbol, passed
as the --params sidecar written below. Wire shapes: datum FaucetDatum =
Constr 0 [withdrawalAmount, faucetTokenName] (:92-103); redeemer
FaucetRedeemer = Constr 0 [senderPkh, accessTokenName] (:105-112).
Dual-verdict rows: (name, ctx, datum, redeemer, orig, art).
"""
import os
import os as _os
import json as _json
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-124-plinth-faucet-validator"
TAG = "cu124"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

ACCESS = bytes.fromhex("11" * 28)
FAUCET = bytes.fromhex("22" * 28)
OTHER_POL = bytes.fromhex("33" * 28)
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu124.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"AccessTokenSymbol": ACCESS.hex(), "FaucetTokenSymbol": FAUCET.hex()}, f)

SENDER = bytes.fromhex("5e" * 28)
STRANGER = bytes.fromhex("3c" * 28)
SH = bytes.fromhex("dd" * 28)
STAKE = bytes.fromhex("ab" * 28)
STAKE2 = bytes.fromhex("ac" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
TXID3 = bytes.fromhex("cc" * 32)
FNAME = b"FAUCET"
ANAME = b"ACCESS"
AMOUNT = 1000


def val(lovelace=2_000_000, **toks):
    """toks: access=(name, qty) faucet=(name, qty) other=(pol, name, qty)"""
    ents = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, name, q in toks.get("list", ()):
        ents.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(ents))


def v(lovelace=2_000_000, *tokens):
    return val(lovelace, list=tokens)


def script_addr(stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(SH),)), st))


def key_addr(pkh, stake=None, script=False):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    cred = C.Constr(1, (C.b(pkh),)) if script else C.pubkey_credential(pkh)
    return C.Constr(0, (cred, st))


def datum_of(amount=AMOUNT, name=FNAME):
    return C.Constr(0, (C.i(amount), C.b(name)))


def red_of(sender=SENDER, name=ANAME):
    return C.Constr(0, (C.b(sender), C.b(name)))


NO_DATUM = C.Constr(0, ())


def inline(d):
    return C.Constr(2, (d,))


def out(addr, value, datum=NO_DATUM):
    return C.Constr(0, (addr, value, datum, C.nothing()))


DAT = datum_of()
RED = red_of()
OWN_REF = C.tx_out_ref(TXID, 0)
FAUCET_IN_VALUE = v(5_000_000, (FAUCET, FNAME, 5000))
SENDER_IN = C.Constr(0, (C.tx_out_ref(TXID2, 1), out(key_addr(SENDER), v(3_000_000, (ACCESS, ANAME, 1)))))
OWN_IN = C.Constr(0, (OWN_REF, out(script_addr(), FAUCET_IN_VALUE, inline(DAT))))
CONT = out(script_addr(), v(4_000_000, (FAUCET, FNAME, 4000)), inline(DAT))
PAY = out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 1), (FAUCET, FNAME, 1000)))


def fctx(outs, datum=DAT, redeemer=RED, inputs=None, refs=(), own_ref=(TXID, 0), purpose=None, datum_none=False):
    info = C.tx_info(inputs=inputs if inputs is not None else [OWN_IN, SENDER_IN],
                     reference_inputs=list(refs), outputs=list(outs))
    sd = None if datum_none else datum
    si = purpose if purpose is not None else C.spending_script_info(own_ref[0], own_ref[1], sd)
    return C.script_context(info, redeemer, si)


def row_ok(outs, **kw):
    return fctx(outs, **kw)


cases = [
    ("acc-withdraw-honest", fctx([CONT, PAY]), DAT, RED, "accept", "accept"),  # FaucetValidator.hs:171-175 all five conjuncts hold
    ("acc-withdraw-access-token-in-faucet-input", fctx([CONT, PAY], inputs=[C.Constr(0, (OWN_REF, out(script_addr(), v(5_000_000, (ACCESS, ANAME, 1), (FAUCET, FNAME, 5000)), inline(DAT))))]), DAT, RED, "accept", "accept"),  # FaucetValidator.hs:122-126 valueSpent includes the faucet input
    ("acc-withdraw-sender-paid-in-two-outputs", fctx([CONT, out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 1))), out(key_addr(SENDER), v(2_000_000, (FAUCET, FNAME, 1000)))]), DAT, RED, "accept", "accept"),  # FaucetValidator.hs:128-135 valuePaidTo sums every output at the key
    ("acc-withdraw-sender-address-staked", fctx([CONT, out(key_addr(SENDER, stake=STAKE), v(2_000_000, (ACCESS, ANAME, 1), (FAUCET, FNAME, 1000)))]), DAT, RED, "accept", "accept"),  # FaucetValidator.hs:129 toPubKeyHash ignores the staking part
    ("acc-withdraw-sender-gets-more", fctx([CONT, out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 3), (FAUCET, FNAME, 1500)))]), DAT, RED, "accept", "accept"),  # FaucetValidator.hs:132,135 >= 1 and >= withdrawalAmount
    ("acc-withdraw-zero-amount", fctx([out(script_addr(), v(5_000_000, (FAUCET, FNAME, 5000)), inline(datum_of(0))), out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 1)))], datum=datum_of(0)), datum_of(0), RED, "accept", "accept"),  # FaucetValidator.hs:135,156-157 nothing withdrawn, remaining unchanged
    ("acc-withdraw-negative-amount", fctx([out(script_addr(), v(5_000_000, (FAUCET, FNAME, 5005)), inline(datum_of(-5))), out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 1)))], datum=datum_of(-5)), datum_of(-5), RED, "accept", "accept"),  # FaucetValidator.hs:135,156-157 a negative amount: input - (-5) == output
    ("acc-withdraw-everything", fctx([out(script_addr(), v(4_000_000), inline(DAT)), out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 1), (FAUCET, FNAME, 1000)))], inputs=[C.Constr(0, (OWN_REF, out(script_addr(), v(5_000_000, (FAUCET, FNAME, 1000)), inline(DAT)))), SENDER_IN]), DAT, RED, "accept", "accept"),  # FaucetValidator.hs:156-157 valueOf of an absent policy is 0
    ("acc-withdraw-extra-foreign-output", fctx([CONT, PAY, out(key_addr(STRANGER), v(1_000_000, (OTHER_POL, b"x", 7)))]), DAT, RED, "accept", "accept"),  # FaucetValidator.hs:143-146 outputs elsewhere are ignored
    ("acc-withdraw-other-assets-ignored", fctx([out(script_addr(), v(4_000_000, (FAUCET, FNAME, 4000), (OTHER_POL, b"y", 9)), inline(DAT)), PAY]), DAT, RED, "accept", "accept"),  # FaucetValidator.hs:156-157 only the faucet token is measured
    ("rej-no-access-token-in-inputs", fctx([CONT, PAY], inputs=[OWN_IN, C.Constr(0, (C.tx_out_ref(TXID2, 1), out(key_addr(SENDER), v(3_000_000))))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:126,171 Input must include PPBL 2024 token
    ("rej-access-token-only-in-reference-input", fctx([CONT, PAY], inputs=[OWN_IN, C.Constr(0, (C.tx_out_ref(TXID2, 1), out(key_addr(SENDER), v(3_000_000))))], refs=[C.Constr(0, (C.tx_out_ref(TXID3, 0), out(key_addr(SENDER), v(1_000_000, (ACCESS, ANAME, 1)))))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:122-126 valueSpent excludes reference inputs
    ("rej-access-token-not-returned", fctx([CONT, out(key_addr(SENDER), v(2_000_000, (FAUCET, FNAME, 1000)))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:132,172 Must send PPBL 2024 token back to sender
    ("rej-access-token-wrong-name", fctx([CONT, out(key_addr(SENDER), v(2_000_000, (ACCESS, b"OTHER", 1), (FAUCET, FNAME, 1000)))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:132 accessTokenName must match
    ("rej-access-token-to-other-address", fctx([CONT, out(key_addr(SENDER), v(2_000_000, (FAUCET, FNAME, 1000))), out(key_addr(STRANGER), v(2_000_000, (ACCESS, ANAME, 1)))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:129-132 only outputs at the sender key count
    ("rej-sender-as-script-credential-does-not-count", fctx([CONT, out(key_addr(SENDER, script=True), v(2_000_000, (ACCESS, ANAME, 1), (FAUCET, FNAME, 1000)))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:129 toPubKeyHash is Nothing for a script credential
    ("rej-faucet-tokens-short-by-one", fctx([CONT, out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 1), (FAUCET, FNAME, 999)))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:135,173 Sender must receive faucet tokens
    ("rej-faucet-tokens-wrong-policy", fctx([CONT, out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 1), (OTHER_POL, FNAME, 1000)))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:135 the faucet policy must match
    ("rej-faucet-tokens-wrong-name", fctx([CONT, out(key_addr(SENDER), v(2_000_000, (ACCESS, ANAME, 1), (FAUCET, b"OTHER", 1000)))]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:135 the datum's token name must match
    ("rej-own-input-missing", fctx([CONT, PAY], own_ref=(TXID3, 9)), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:138-139 faucet input missing
    ("rej-no-continuing-output", fctx([PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:144-146 expected exactly one faucet output
    ("rej-two-continuing-outputs", fctx([CONT, CONT, PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:144-146 expected exactly one faucet output
    ("rej-continuing-different-stake-part", fctx([out(script_addr(STAKE), v(4_000_000, (FAUCET, FNAME, 4000)), inline(DAT)), PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:144 the whole Address must match
    ("rej-remaining-short", fctx([out(script_addr(), v(4_000_000, (FAUCET, FNAME, 3999)), inline(DAT)), PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:156-157,174 Must return remaining faucet tokens
    ("rej-remaining-excess", fctx([out(script_addr(), v(4_000_000, (FAUCET, FNAME, 4001)), inline(DAT)), PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:156-157 equality is exact
    ("rej-datum-amount-changed", fctx([out(script_addr(), v(4_000_000, (FAUCET, FNAME, 4000)), inline(datum_of(999))), PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:101,169,175 Cannot change datum
    ("rej-datum-token-name-changed", fctx([out(script_addr(), v(4_000_000, (FAUCET, FNAME, 4000)), inline(datum_of(AMOUNT, b"OTHER"))), PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:101,169,175 Cannot change datum
    ("rej-continuing-datum-missing", fctx([out(script_addr(), v(4_000_000, (FAUCET, FNAME, 4000)), NO_DATUM), PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:160-164 not an inline datum
    ("rej-continuing-datum-hash-only", fctx([out(script_addr(), v(4_000_000, (FAUCET, FNAME, 4000)), C.Constr(1, (C.b(bytes.fromhex("11" * 32)),))), PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:164 a datum hash is not OutputDatum
    ("rej-continuing-datum-malformed", fctx([out(script_addr(), v(4_000_000, (FAUCET, FNAME, 4000)), inline(C.i(5))), PAY]), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:92-95,163 unsafeFromBuiltinData on a non-FaucetDatum
    ("rej-no-spent-datum", fctx([CONT, PAY], datum_none=True), None, RED, "reject", "reject"),  # FaucetValidator.hs:184-186 No datum found
    ("rej-spent-datum-malformed", fctx([CONT, PAY], datum=C.i(5)), C.i(5), RED, "reject", "reject"),  # FaucetValidator.hs:92-95,185 unsafeFromBuiltinData on a non-FaucetDatum
    ("rej-redeemer-malformed-int", fctx([CONT, PAY], redeemer=C.i(5)), DAT, C.i(5), "reject", "reject"),  # FaucetValidator.hs:105-108,190 unsafeFromBuiltinData on a non-FaucetRedeemer
    ("rej-redeemer-one-field", fctx([CONT, PAY], redeemer=C.Constr(0, (C.b(SENDER),))), DAT, C.Constr(0, (C.b(SENDER),)), "reject", "reject"),  # FaucetValidator.hs:105-108,190 a FaucetRedeemer needs two fields
    ("rej-purpose-minting", fctx([CONT, PAY], purpose=C.minting_script_info(bytes([5]) * 28)), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:184-186 only a spend with a datum
    ("rej-purpose-rewarding", fctx([CONT, PAY], purpose=C.rewarding_script_info()), DAT, RED, "reject", "reject"),  # FaucetValidator.hs:184-186 only a spend with a datum
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
