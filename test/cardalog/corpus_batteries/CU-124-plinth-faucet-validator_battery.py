# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-124-plinth-faucet-validator):
#   unit: CU-124-plinth-faucet-validator
#   original: lley154/cardano-plinth-examples @ 3ee4607dc51bd63524238d81b42c38cb1d513dbe : src/FaucetValidator.hs
#   fetched blob sha: 9d069a119bfafbcc3220e3dac7cb269e83872afa (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over FaucetParams(accessTokenSymbol, faucetTokenSymbol)
# (FaucetValidator.hs:82-85, applied by unsafeApplyCode at :194-197). The
# battery instantiates two arbitrary distinct 28-byte currency symbols
# (ACCESS_SYM = a1*28, FAUCET_SYM = f1*28). `:- param(access_symbol, bytes)`
# and `:- param(faucet_symbol, bytes)` are bound from this sidecar in
# declaration order (SUB-PARAM-1; deployment configuration, never source
# literals).
# (CU-124-plinth-faucet-validator.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: all five conjuncts of
# faucetTypedValidator, own-input binding with own_out_ref/3 + tx_input/3,
# sum_all payee totals, count_all continuing-output census, inline-datum
# field-wise equality).
# WIRE SHAPE (verified row-by-row against the fetched original FaucetValidator.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: FaucetDatum(withdrawalAmount, faucetTokenName) = Constr 0 [int, bytes] (FaucetValidator.hs:92-95,112)
#   redeemer: FaucetRedeemer(senderPkh, accessTokenName) = Constr 0 [bytes, bytes] (FaucetValidator.hs:105-108,110)
# WIRE-DATUM: Constr(tags=0;arity=2) @ FaucetValidator.hs:92-95 | none @ FaucetValidator.hs:182-186
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ FaucetValidator.hs:105-108 | int @ FaucetValidator.hs:188-190
#   row 1: FaucetValidator.hs:117-175 (faucet drip: access token held and returned, 100 faucet tokens paid, 900 returned with the same datum: both ACCEPT)
#   row 2: FaucetValidator.hs:122-126 (no spent input carries the access token: both REJECT)
#   row 3: FaucetValidator.hs:122-126 (the access token rides the faucet input itself, valueSpent sums every input: both ACCEPT)
#   row 4: FaucetValidator.hs:131-132 (the sender receives no access token: both REJECT)
#   row 5: FaucetValidator.hs:131-132 (the redeemer names an access token the sender does not receive: both REJECT)
#   row 6: FaucetValidator.hs:128-132 (valuePaidTo sums outputs: access token split 1+1 over two sender outputs: both ACCEPT)
#   row 7: FaucetValidator.hs:134-135 (sender receives 99 < 100 faucet tokens: both REJECT)
#   row 8: FaucetValidator.hs:134-135 (faucet payout split 60+40 over two sender outputs meets the withdrawal: both ACCEPT)
#   row 9: FaucetValidator.hs:134-135 (sender receives 101 >= 100 and 900 return: both ACCEPT)
#   row 10: FaucetValidator.hs:129 (the redeemer senderPkh differs from the payee key: both REJECT)
#   row 11: FaucetValidator.hs:129 (valuePaidTo ignores the payee's staking part: both ACCEPT)
#   row 12: FaucetValidator.hs:143-146 (no continuing output: both REJECT)
#   row 13: FaucetValidator.hs:143-146 (two continuing outputs 450+450: both REJECT)
#   row 14: FaucetValidator.hs:143-146 (two byte-identical continuing outputs are two outputs: both REJECT)
#   row 15: FaucetValidator.hs:154-157 (the continuing output keeps 899, one token short: both REJECT)
#   row 16: FaucetValidator.hs:154-157 (the continuing output keeps 901, equality fails: both REJECT)
#   row 17: FaucetValidator.hs:159-169 (continuing datum withdrawalAmount changed: both REJECT)
#   row 18: FaucetValidator.hs:159-169 (continuing datum faucetTokenName changed: both REJECT)
#   row 19: FaucetValidator.hs:155-163 (continuing output carries a datum hash, not an inline datum: both REJECT)
#   row 20: FaucetValidator.hs:155-163 (continuing output carries no datum: both REJECT)
#   row 21: FaucetValidator.hs:159-169 (continuing inline datum does not decode as FaucetDatum: both REJECT)
#   row 22: FaucetValidator.hs:143-146 (the output sits at another script address, so no continuing output: both REJECT)
#   row 23: FaucetValidator.hs:143-146 (same payment credential but another staking part is not the own address: both REJECT)
#   row 24: FaucetValidator.hs:182-186 (the spending datum is absent: both REJECT)
#   row 25: FaucetValidator.hs:188-190 (the redeemer is not a FaucetRedeemer: both REJECT)
#   row 26: FaucetValidator.hs:134-135,148-157 (a zero withdrawal meets leg 3 trivially and returns the whole stock: both ACCEPT)
#   row 27: FaucetValidator.hs:134-135,148-157 (a negative withdrawal -50 is met by any payee total and the stock grows to 1050: both ACCEPT)
#   row 28: FaucetValidator.hs:137-140,143 (a second input of the faucet address does not disturb the own-input balance: both ACCEPT)
#   row 29: FaucetValidator.hs:137-140 (the spent reference names no input: both REJECT)
#   row 30: FaucetValidator.hs:182-186 (a minting purpose is not SpendingScript: both REJECT)
#!/usr/bin/env python3
"""Battery CU-124 plinth faucet validator (FAITHFUL: five conjuncts exact).

Oracle: pinned src/FaucetValidator.hs @ 3ee4607dc. faucetTypedValidator
accepts iff (1) valueSpent holds the access-token symbol, (2) the redeemer
sender is paid at least 1 access token and (3) at least withdrawalAmount
faucet tokens (valuePaidTo sums every output at the sender's payment key),
(4) exactly one output sits at the own input's address holding the own
input's faucet balance minus the withdrawal, and (5) that output's inline
datum decodes to a FaucetDatum equal to the spent datum.

Verdicts are derived from the source text at the cited lines.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-124-plinth-faucet-validator"
TAG = "cu124"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-124-plinth-faucet-validator.params.json")

ACCESS_SYM = bytes.fromhex("a1" * 28)
FAUCET_SYM = bytes.fromhex("f1" * 28)
ACCESS_NAME = b"PPBL2024"
OTHER_ACCESS_NAME = b"PPBL2023"
FAUCET_NAME = b"tFAUCET"
OTHER_FAUCET_NAME = b"tOTHER"
SENDER = bytes.fromhex("22" * 28)
OTHER_KEY = bytes.fromhex("23" * 28)
STAKE = bytes.fromhex("44" * 28)
SCRIPT_H = bytes.fromhex("33" * 28)
OTHER_SCRIPT_H = bytes.fromhex("34" * 28)
TXID = bytes.fromhex("ab" * 32)
USER_TX = bytes.fromhex("cd" * 32)


def script_addr(h=SCRIPT_H, stake=None):
    st = C.nothing() if stake is None else C.just(
        C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def key_addr(pkh, stake=None):
    st = C.nothing() if stake is None else C.just(
        C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), st))


def value(lovelace, assets=()):
    # Canonical TxOut value encoding: sorted keys, no zero quantities,
    # no empty policy maps. Ada is the (b"", b"") entry.
    inner = {}
    if lovelace:
        inner[b""] = [(b"", lovelace)]
    for pol, tok, qty in assets:
        if qty:
            inner.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple(
        (C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in sorted(inner[pol]))))
        for pol in sorted(inner)))


def inline(d):
    return C.Constr(2, (d,))


def txout(addr, assets=(), datum=None, lovelace=2_000_000):
    return C.Constr(0, (addr, value(lovelace, assets),
                        C.Constr(0, ()) if datum is None else datum, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def fdatum(amount=100, name=FAUCET_NAME):
    return C.Constr(0, (C.i(amount), C.b(name)))


def redeemer(sender=SENDER, access=ACCESS_NAME):
    return C.Constr(0, (C.b(sender), C.b(access)))


def ctx(inputs, outputs, red, datum, ref_idx=0):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs), tx_id=b"\x77" * 32)
    si = C.spending_script_info(TXID, ref_idx, datum)
    return C.script_context(info, red, si)


D = fdatum()
STOCK = 1000
FAUCET_IN = txin(TXID, 0, txout(script_addr(), [(FAUCET_SYM, FAUCET_NAME, STOCK)], inline(D)))
FAUCET_IN_TOKEN = txin(TXID, 0, txout(script_addr(), [(FAUCET_SYM, FAUCET_NAME, STOCK), (ACCESS_SYM, ACCESS_NAME, 1)], inline(D)))
USER_IN = txin(USER_TX, 0, txout(key_addr(SENDER), [(ACCESS_SYM, ACCESS_NAME, 1)]))
USER_IN_NOTOKEN = txin(USER_TX, 0, txout(key_addr(SENDER), []))


def cont(qty=900, datum=None, addr=None):
    return txout(script_addr() if addr is None else addr,
                 [(FAUCET_SYM, FAUCET_NAME, qty)], inline(D if datum is None else datum))


def pay(access=1, faucet=100, addr=None, access_name=ACCESS_NAME):
    assets = []
    if access:
        assets.append((ACCESS_SYM, access_name, access))
    if faucet:
        assets.append((FAUCET_SYM, FAUCET_NAME, faucet))
    return txout(key_addr(SENDER) if addr is None else addr, assets)


BASE_OUT = [cont(), pay()]
BASE = ctx([FAUCET_IN, USER_IN], BASE_OUT, redeemer(), D)
RED = redeemer()

cases = [
    ("faucet drip", BASE, D, RED, "accept", "accept"),  # FaucetValidator.hs:117-175
    ("no input carries the access token", ctx([FAUCET_IN, USER_IN_NOTOKEN], BASE_OUT, RED, D), D, RED, "reject", "reject"),  # :122-126
    ("access token rides the faucet input", ctx([FAUCET_IN_TOKEN, USER_IN_NOTOKEN], BASE_OUT, RED, D), D, RED, "accept", "accept"),  # :122-126
    ("sender receives no access token", ctx([FAUCET_IN, USER_IN], [cont(), pay(access=0)], RED, D), D, RED, "reject", "reject"),  # :131-132
    ("redeemer names an unreceived access token", ctx([FAUCET_IN, USER_IN], BASE_OUT, redeemer(access=OTHER_ACCESS_NAME), D), D, redeemer(access=OTHER_ACCESS_NAME), "reject", "reject"),  # :131-132
    ("access token split over two sender outputs", ctx([FAUCET_IN, USER_IN], [cont(), pay(access=1, faucet=100), pay(access=1, faucet=0)], RED, D), D, RED, "accept", "accept"),  # :128-132
    ("sender receives 99 faucet tokens", ctx([FAUCET_IN, USER_IN], [cont(), pay(faucet=99)], RED, D), D, RED, "reject", "reject"),  # :134-135
    ("faucet payout split 60+40", ctx([FAUCET_IN, USER_IN], [cont(), pay(faucet=60), pay(access=0, faucet=40)], RED, D), D, RED, "accept", "accept"),  # :134-135
    ("sender receives 101 faucet tokens", ctx([FAUCET_IN, USER_IN], [cont(), pay(faucet=101)], RED, D), D, RED, "accept", "accept"),  # :134-135
    ("redeemer sender differs from the payee", ctx([FAUCET_IN, USER_IN], BASE_OUT, redeemer(sender=OTHER_KEY), D), D, redeemer(sender=OTHER_KEY), "reject", "reject"),  # :129
    ("payee carries a staking part", ctx([FAUCET_IN, USER_IN], [cont(), pay(addr=key_addr(SENDER, STAKE))], RED, D), D, RED, "accept", "accept"),  # :129
    ("no continuing output", ctx([FAUCET_IN, USER_IN], [pay()], RED, D), D, RED, "reject", "reject"),  # :143-146
    ("two continuing outputs 450+450", ctx([FAUCET_IN, USER_IN], [cont(450), cont(450), pay()], RED, D), D, RED, "reject", "reject"),  # :143-146
    ("two identical continuing outputs", ctx([FAUCET_IN, USER_IN], [cont(900), cont(900), pay()], RED, D), D, RED, "reject", "reject"),  # :143-146
    ("continuing output keeps 899", ctx([FAUCET_IN, USER_IN], [cont(899), pay()], RED, D), D, RED, "reject", "reject"),  # :154-157
    ("continuing output keeps 901", ctx([FAUCET_IN, USER_IN], [cont(901), pay()], RED, D), D, RED, "reject", "reject"),  # :154-157
    ("continuing datum amount changed", ctx([FAUCET_IN, USER_IN], [cont(datum=fdatum(99)), pay()], RED, D), D, RED, "reject", "reject"),  # :159-169
    ("continuing datum token name changed", ctx([FAUCET_IN, USER_IN], [cont(datum=fdatum(100, OTHER_FAUCET_NAME)), pay()], RED, D), D, RED, "reject", "reject"),  # :159-169
    ("continuing output carries a datum hash", ctx([FAUCET_IN, USER_IN], [txout(script_addr(), [(FAUCET_SYM, FAUCET_NAME, 900)], C.Constr(1, (C.b(bytes(32)),))), pay()], RED, D), D, RED, "reject", "reject"),  # :155-163
    ("continuing output carries no datum", ctx([FAUCET_IN, USER_IN], [txout(script_addr(), [(FAUCET_SYM, FAUCET_NAME, 900)]), pay()], RED, D), D, RED, "reject", "reject"),  # :155-163
    ("continuing inline datum malformed", ctx([FAUCET_IN, USER_IN], [cont(datum=C.Constr(0, (C.i(100),))), pay()], RED, D), D, RED, "reject", "reject"),  # :159-169
    ("output at another script address", ctx([FAUCET_IN, USER_IN], [cont(addr=script_addr(OTHER_SCRIPT_H)), pay()], RED, D), D, RED, "reject", "reject"),  # :143-146
    ("same credential, another staking part", ctx([FAUCET_IN, USER_IN], [cont(addr=script_addr(SCRIPT_H, STAKE)), pay()], RED, D), D, RED, "reject", "reject"),  # :143-146
    ("spending datum absent", ctx([FAUCET_IN, USER_IN], BASE_OUT, RED, None), None, RED, "reject", "reject"),  # :182-186
    ("redeemer is not a FaucetRedeemer", ctx([FAUCET_IN, USER_IN], BASE_OUT, C.i(7), D), D, C.i(7), "reject", "reject"),  # :188-190
    ("zero withdrawal", ctx([FAUCET_IN, USER_IN], [cont(1000, datum=fdatum(0)), pay(faucet=0)], RED, fdatum(0)), fdatum(0), RED, "accept", "accept"),  # :134-135,148-157
    ("negative withdrawal", ctx([FAUCET_IN, USER_IN], [cont(1050, datum=fdatum(-50)), pay(faucet=0)], RED, fdatum(-50)), fdatum(-50), RED, "accept", "accept"),  # :134-135,148-157
    ("second faucet-address input", ctx([FAUCET_IN, txin(TXID, 5, txout(script_addr(), [(FAUCET_SYM, FAUCET_NAME, 500)], inline(D))), USER_IN], BASE_OUT, RED, D), D, RED, "accept", "accept"),  # :137-140,143
    ("spent reference names no input", ctx([FAUCET_IN, USER_IN], BASE_OUT, RED, D, ref_idx=9), D, RED, "reject", "reject"),  # :137-140
    ("minting purpose", C.script_context(C.tx_info(inputs=[FAUCET_IN, USER_IN], outputs=BASE_OUT, tx_id=b"\x77" * 32), RED, C.minting_script_info(SCRIPT_H)), None, RED, "reject", "reject"),  # :182-186
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
