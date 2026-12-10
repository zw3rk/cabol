# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-176-marlowe-example-cfd-with-oracle
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml
#   fetched blob sha: d73f3a5c79a4105c65c687468beb803e4eebfbd1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# contract-for-differences-with-oracle.yaml; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: contract-for-differences-with-oracle.yaml:40-190 KIND stage mirror Constr 0 [await party] | Constr 1 [await counterparty] | Constr 2 [await ADA-USD] | Constr 3 [await USD-ADA]
#   redeemer: contract-for-differences-with-oracle.yaml:40-190 KIND input mirror Constr 0 [party margin] | Constr 1 [counterparty margin] | Constr 2 [ADA-USD report] | Constr 3 [USD-ADA report] | Constr 4 [close]
# WIRE-DATUM: Constr(tags=0|1|2|3;arity=1)|none @ contract-for-differences-with-oracle.yaml:40-190
# WIRE-REDEEMER: Constr(tags=0|1|2|3|4;arity=0|2|3)|int|Constr(tags=8;arity=0) @ contract-for-differences-with-oracle.yaml:40-190
#   row 1: contract-for-differences-with-oracle.yaml:224-234
#   row 2: contract-for-differences-with-oracle.yaml:251-261
#   row 3: contract-for-differences-with-oracle.yaml:278-285
#   row 4: contract-for-differences-with-oracle.yaml:302-309
#   row 5: contract-for-differences-with-oracle.yaml:190
#   row 6: contract-for-differences-with-oracle.yaml:188
#   row 7: contract-for-differences-with-oracle.yaml:186
#   row 8: contract-for-differences-with-oracle.yaml:184
#   row 9: contract-for-differences-with-oracle.yaml:190
#   row 10: contract-for-differences-with-oracle.yaml:51-54
#   row 11: contract-for-differences-with-oracle.yaml:25-29
#   row 12: contract-for-differences-with-oracle.yaml:51-54
#   row 13: contract-for-differences-with-oracle.yaml:73-75
#   row 14: contract-for-differences-with-oracle.yaml:78-85
#   row 15: contract-for-differences-with-oracle.yaml:83
#   row 16: contract-for-differences-with-oracle.yaml:84-85
#   row 17: contract-for-differences-with-oracle.yaml:184
#   row 18: contract-for-differences-with-oracle.yaml:186
#   row 19: contract-for-differences-with-oracle.yaml:40-190
#   row 20: contract-for-differences-with-oracle.yaml:40
#   row 21: contract-for-differences-with-oracle.yaml:37-40
#   row 22: contract-for-differences-with-oracle.yaml:37-40
#!/usr/bin/env python3
"""Battery CU-176-marlowe-example-cfd-with-oracle (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original contract-for-differences-with-oracle.yaml
@ 99f432d8ef9d. The Initialize source (yaml:40-190) is the on-chain
Marlowe CFD with oracle: the party deposits 20000000 (yaml:51-60)
and the counterparty 30000000 (yaml:63-72); after the empty wait
(yaml:73-75) the oracle reports ADA/USD 0..100000000000
(yaml:78-85, window 1645590825000..2024195625000) and USD/ADA
(yaml:91-98, window 1645590885000..2087267625000) before the
capped-difference settlement (yaml:99-182). Role tokens are minted
one per wallet (yaml:25-29) and the scenario plays both deposits
(yaml:224-234, yaml:251-261) and both oracle reports (yaml:278-285,
yaml:302-309). The artifact mirrors the sibling .cabol verdict
structure and reads the oracle input honestly: name, owner, value
bounds and window fences.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's verdict; the harness asserts the artifact behaves as
documented at default and -O1. Orig verdicts are the source
contract's input-application decision (the Initialize-embedded
Marlowe contract applied to the fed input in the fed state and
validity, per the cited lines); full-transaction output custody
(continuation value, role-payout delivery) is the recorded model
boundary and is not fed. denominators count honored rows only:
acc=8/8 rej=14/14 disclosed=0 rows=22.
"""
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
UNIT = "CU-176-marlowe-example-cfd-with-oracle"
TAG = "cu176"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([214]) * 28
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu176.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"RoleCurrency": ROLE.hex()}, f)


def script_address():
    return C.Constr(0, (C.Constr(1, (C.b(bytes([0x01]) * 28),)), C.nothing()))


def wallet_address(seed):
    return C.Constr(0, (C.Constr(0, (C.b(seed),)), C.nothing()))


def value(lovelace, *assets):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def out(address, val, datum=None):
    return C.Constr(0, (address, val, datum if datum is not None else C.nothing(), C.nothing()))


OWN_VAL = value(2_000_000)
OWN_IN = C.Constr(0, (C.tx_out_ref(TXID, 0), out(script_address(), OWN_VAL)))
OWN = [OWN_IN]
SEED_A = bytes([0x11]) * 28
SEED_B = bytes([0x22]) * 28
SEED_C = bytes([0x33]) * 28
SEED_D = bytes([0x44]) * 28
STRANGER = bytes([0x99]) * 28


def wallet_in(val, idx, seed):
    return C.Constr(0, (C.tx_out_ref(WTX, idx), out(wallet_address(seed), val)))


def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))


def ctx(inputs, datum, redeemer, validity, signers=(), purpose=None):
    info = C.tx_info(inputs=list(inputs), signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([0x05]) * 28)
UNKNOWN8 = C.Constr(8, ())
UNKNOWN9 = C.Constr(9, ())
INT_R = C.i(0)
T1 = 1929587625000
T2 = 1961123625000
W1 = 1645590825000
T3 = 2024195625000
W2 = 1645590885000
T4 = 2087267625000
PARTY = b"PartyRoleToken"
COUNTER = b"CounterpartyRoleToken"
ORACLE = b"OracleRoleToken"
ADAUSD = b"ADA/USD"
USDAADA = b"USD/ADA"
PARTY_VAL = value(22_000_000, (ROLE, ((PARTY, 1),)))
COUNT_VAL = value(32_000_000, (ROLE, ((COUNTER, 1),)))
ORAC_VAL = value(16_000_000, (ROLE, ((ORACLE, 1),)))
PARTY_VAL_NOTOK = value(22_000_000)
PARTY_VAL_SHORT = value(10_000_000, (ROLE, ((PARTY, 1),)))
S0 = C.Constr(0, (C.i(0),))
S1 = C.Constr(1, (C.i(0),))
S2 = C.Constr(2, (C.i(0),))
S3 = C.Constr(3, (C.i(0),))
S3_MARK = C.Constr(3, (C.i(T4),))
DEPP = C.Constr(0, (C.b(PARTY), C.i(20000000)))
DEPC = C.Constr(1, (C.b(COUNTER), C.i(30000000)))
REPAU = C.Constr(2, (C.b(ADAUSD), C.b(ORACLE), C.i(100000000)))
REPUS = C.Constr(3, (C.b(USDAADA), C.b(ORACLE), C.i(90000000)))
DEPP_SHORT = C.Constr(0, (C.b(PARTY), C.i(19000000)))
REPAU_HIGH = C.Constr(2, (C.b(ADAUSD), C.b(ORACLE), C.i(100000000001)))
REPAU_SWAPNAME = C.Constr(2, (C.b(USDAADA), C.b(ORACLE), C.i(100000000)))
REPAU_SELLER = C.Constr(2, (C.b(ADAUSD), C.b(COUNTER), C.i(100000000)))
CLS = C.Constr(4, ())
cases = [
    ("party margin funded in fence", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], S0, DEPP, iv(0, True, T1 - 1, True)), S0, DEPP, "accept", "accept"),  # contract-for-differences-with-oracle.yaml:224-234 Prepare party deposit succeeds
    ("counterparty margin funded in fence", ctx(OWN + [wallet_in(COUNT_VAL, 1, SEED_B)], S1, DEPC, iv(0, True, T2 - 1, True)), S1, DEPC, "accept", "accept"),  # contract-for-differences-with-oracle.yaml:251-261 Prepare counterparty deposit succeeds
    ("ADA-USD report inside window", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, REPAU, iv(W1 + 100, True, T3 - 1, True)), S2, REPAU, "accept", "accept"),  # contract-for-differences-with-oracle.yaml:278-285 scenario reports ADA-USD
    ("USD-ADA report inside window", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S3, REPUS, iv(W2 + 100, True, T4 - 1, True)), S3, REPUS, "accept", "accept"),  # contract-for-differences-with-oracle.yaml:302-309 scenario reports USD-ADA
    ("close from party stage past T1", ctx(OWN, S0, CLS, iv(T1, True, T1 + 1000, True)), S0, CLS, "accept", "accept"),  # contract-for-differences-with-oracle.yaml:190 deposit timeout continuation close
    ("close from counterparty stage past T2", ctx(OWN, S1, CLS, iv(T2, True, T2 + 1000, True)), S1, CLS, "accept", "accept"),  # contract-for-differences-with-oracle.yaml:188 deposit timeout continuation close
    ("close from ADA-USD stage past T3", ctx(OWN, S2, CLS, iv(T3, True, T3 + 1000, True)), S2, CLS, "accept", "accept"),  # contract-for-differences-with-oracle.yaml:186 report timeout continuation close
    ("close from USD-ADA stage via datum minTime", ctx(OWN, S3_MARK, CLS, iv(0, True, T4 + 500, True)), S3_MARK, CLS, "accept", "accept"),  # contract-for-differences-with-oracle.yaml:184 second report timeout reads the datum mark
    ("party margin past timeout", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], S0, DEPP, iv(T1, True, T1 + 1000, True)), S0, DEPP, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:190 party When no longer open
    ("party margin short amount", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], S0, DEPP_SHORT, iv(0, True, T1 - 1, True)), S0, DEPP_SHORT, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:51-54 quantity must equal 20000000
    ("party margin no role token", ctx(OWN + [wallet_in(PARTY_VAL_NOTOK, 0, SEED_A)], S0, DEPP, iv(0, True, T1 - 1, True)), S0, DEPP, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:25-29 custody is the spent role token
    ("party margin underfunded", ctx(OWN + [wallet_in(PARTY_VAL_SHORT, 0, SEED_A)], S0, DEPP, iv(0, True, T1 - 1, True)), S0, DEPP, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:51-54 wallet must cover 20000000
    ("ADA-USD report before window opens", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, REPAU, iv(W1 - 1000, True, W1 - 100, True)), S2, REPAU, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:73-75 the empty wait stands until 1645590825000
    ("ADA-USD report above bounds", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, REPAU_HIGH, iv(W1 + 100, True, T3 - 1, True)), S2, REPAU_HIGH, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:78-85 choice bounded by 0..100000000000
    ("ADA-USD report wrong name", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, REPAU_SWAPNAME, iv(W1 + 100, True, T3 - 1, True)), S2, REPAU_SWAPNAME, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:83 window one reports ADA-USD only
    ("ADA-USD report wrong owner", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, REPAU_SELLER, iv(W1 + 100, True, T3 - 1, True)), S2, REPAU_SELLER, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:84-85 the oracle owns both price choices
    ("USD-ADA report past timeout", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S3, REPUS, iv(T4, True, T4 + 1000, True)), S3, REPUS, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:184 second window no longer open
    ("close before timeout", ctx(OWN, S2, CLS, iv(0, True, 1000, True)), S2, CLS, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:186 close only via the timeout continuation
    ("unknown input tag", ctx(OWN, S0, UNKNOWN8, iv(0, True, T1 - 1, True)), S0, UNKNOWN8, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:40-190 only the listed inputs exist
    ("integer redeemer", ctx(OWN, S0, INT_R, iv(0, True, T1 - 1, True)), S0, INT_R, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:40 the When dispatches on cases, not integers
    ("minting purpose", ctx(OWN, None, CLS, iv(0, True, T1 - 1, True), purpose=MINT), None, CLS, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:37-40 Initialize creates a spending script
    ("datum-less spend on margin leg", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], None, DEPP, iv(0, True, T1 - 1, True)), None, DEPP, "reject", "reject"),  # contract-for-differences-with-oracle.yaml:37-40 the script input carries the contract state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
