# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-171-marlowe-example-contract-for-difference
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml
#   fetched blob sha: eb4ea8948d9c3c725c3a75ea350443e451df67a5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# contract-for-differences.yaml; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: contract-for-differences.yaml:40-181 KIND stage mirror Constr 0 [await party] | Constr 1 [await counterparty] | Constr 2 [await first price] | Constr 3 [await second price]
#   redeemer: contract-for-differences.yaml:40-181 KIND input mirror Constr 0 [party margin] | Constr 1 [counterparty margin] | Constr 2 [first price] | Constr 3 [second price] | Constr 4 [close]
# WIRE-DATUM: Constr(tags=0|1|2|3;arity=1)|none @ contract-for-differences.yaml:40-181
# WIRE-REDEEMER: Constr(tags=0|1|2|3|4;arity=0|2)|int|Constr(tags=8;arity=0) @ contract-for-differences.yaml:40-181
#   row 1: contract-for-differences.yaml:213-223
#   row 2: contract-for-differences.yaml:240-250
#   row 3: contract-for-differences.yaml:267-274
#   row 4: contract-for-differences.yaml:291-298
#   row 5: contract-for-differences.yaml:181
#   row 6: contract-for-differences.yaml:179
#   row 7: contract-for-differences.yaml:177
#   row 8: contract-for-differences.yaml:175
#   row 9: contract-for-differences.yaml:181
#   row 10: contract-for-differences.yaml:45
#   row 11: contract-for-differences.yaml:25-29
#   row 12: contract-for-differences.yaml:45
#   row 13: contract-for-differences.yaml:62-64
#   row 14: contract-for-differences.yaml:67-74
#   row 15: contract-for-differences.yaml:71-74
#   row 16: contract-for-differences.yaml:175
#   row 17: contract-for-differences.yaml:67-74
#   row 18: contract-for-differences.yaml:177
#   row 19: contract-for-differences.yaml:181
#   row 20: contract-for-differences.yaml:40-181
#   row 21: contract-for-differences.yaml:40
#   row 22: contract-for-differences.yaml:37-40
#   row 23: contract-for-differences.yaml:37-40
#!/usr/bin/env python3
"""Battery CU-171-marlowe-example-contract-for-difference (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original contract-for-differences.yaml @
99f432d8ef9d. The Initialize source (yaml:40-181) is the on-chain
Marlowe CFD: the party deposits 20000000 (yaml:42-50) and the
counterparty 30000000 (yaml:53-61); after the empty wait
(yaml:62-64) the oracle reports Price in first window 0..1000000000
(yaml:67-74, window 1645590825000..2024195625000) and Price in
second window (yaml:80-87, window 1645590885000..2087267625000)
before the capped-difference settlement (yaml:88-173). Role tokens
are minted one per wallet (yaml:25-29) and the scenario plays both
deposits (yaml:213-223, yaml:240-250) and both price reports
(yaml:267-274, yaml:291-298). The artifact mirrors the sibling
.cabol verdict structure: stage datum x input dispatch with party,
quantity, owner, bounds, role-token custody, funding and window
fences.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's verdict; the harness asserts the artifact behaves as
documented at default and -O1. Orig verdicts are the source
contract's input-application decision (the Initialize-embedded
Marlowe contract applied to the fed input in the fed state and
validity, per the cited lines); full-transaction output custody
(continuation value, role-payout delivery) is the recorded model
boundary and is not fed. denominators count honored rows only:
acc=8/8 rej=15/15 disclosed=0 rows=23.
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
UNIT = "CU-171-marlowe-example-contract-for-difference"
TAG = "cu171"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([209]) * 28
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu171.params.json")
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
PRICE1 = C.Constr(2, (C.b(ORACLE), C.i(500000000)))
PRICE2 = C.Constr(3, (C.b(ORACLE), C.i(700000000)))
DEPP_SHORT = C.Constr(0, (C.b(PARTY), C.i(19000000)))
PRICE1_HIGH = C.Constr(2, (C.b(ORACLE), C.i(1000000001)))
PRICE1_SELLER = C.Constr(2, (C.b(COUNTER), C.i(500000000)))
CLS = C.Constr(4, ())
cases = [
    ("party margin funded in fence", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], S0, DEPP, iv(0, True, T1 - 1, True)), S0, DEPP, "accept", "accept"),  # contract-for-differences.yaml:213-223 Prepare party deposit succeeds
    ("counterparty margin funded in fence", ctx(OWN + [wallet_in(COUNT_VAL, 1, SEED_B)], S1, DEPC, iv(0, True, T2 - 1, True)), S1, DEPC, "accept", "accept"),  # contract-for-differences.yaml:240-250 Prepare counterparty deposit succeeds
    ("first price inside window", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, PRICE1, iv(W1 + 100, True, T3 - 1, True)), S2, PRICE1, "accept", "accept"),  # contract-for-differences.yaml:267-274 scenario reports the first price
    ("second price inside window", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S3, PRICE2, iv(W2 + 100, True, T4 - 1, True)), S3, PRICE2, "accept", "accept"),  # contract-for-differences.yaml:291-298 scenario reports the second price
    ("close from party stage past T1", ctx(OWN, S0, CLS, iv(T1, True, T1 + 1000, True)), S0, CLS, "accept", "accept"),  # contract-for-differences.yaml:181 deposit timeout continuation close
    ("close from counterparty stage past T2", ctx(OWN, S1, CLS, iv(T2, True, T2 + 1000, True)), S1, CLS, "accept", "accept"),  # contract-for-differences.yaml:179 deposit timeout continuation close
    ("close from first-price stage past T3", ctx(OWN, S2, CLS, iv(T3, True, T3 + 1000, True)), S2, CLS, "accept", "accept"),  # contract-for-differences.yaml:177 first-window timeout continuation close
    ("close from second-price stage via datum minTime", ctx(OWN, S3_MARK, CLS, iv(0, True, T4 + 500, True)), S3_MARK, CLS, "accept", "accept"),  # contract-for-differences.yaml:175 second-window timeout reads the datum mark
    ("party margin past timeout", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], S0, DEPP, iv(T1, True, T1 + 1000, True)), S0, DEPP, "reject", "reject"),  # contract-for-differences.yaml:181 party When no longer open
    ("party margin short amount", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], S0, DEPP_SHORT, iv(0, True, T1 - 1, True)), S0, DEPP_SHORT, "reject", "reject"),  # contract-for-differences.yaml:45 quantity must equal 20000000
    ("party margin no role token", ctx(OWN + [wallet_in(PARTY_VAL_NOTOK, 0, SEED_A)], S0, DEPP, iv(0, True, T1 - 1, True)), S0, DEPP, "reject", "reject"),  # contract-for-differences.yaml:25-29 custody is the spent role token
    ("party margin underfunded", ctx(OWN + [wallet_in(PARTY_VAL_SHORT, 0, SEED_A)], S0, DEPP, iv(0, True, T1 - 1, True)), S0, DEPP, "reject", "reject"),  # contract-for-differences.yaml:45 wallet must cover 20000000
    ("first price before window opens", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, PRICE1, iv(W1 - 1000, True, W1 - 100, True)), S2, PRICE1, "reject", "reject"),  # contract-for-differences.yaml:62-64 the empty wait stands until 1645590825000
    ("first price above bounds", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, PRICE1_HIGH, iv(W1 + 100, True, T3 - 1, True)), S2, PRICE1_HIGH, "reject", "reject"),  # contract-for-differences.yaml:67-74 choice bounded by 0..1000000000
    ("first price wrong owner", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S2, PRICE1_SELLER, iv(W1 + 100, True, T3 - 1, True)), S2, PRICE1_SELLER, "reject", "reject"),  # contract-for-differences.yaml:71-74 oracle owns the price choice
    ("second price past timeout", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S3, PRICE2, iv(T4, True, T4 + 1000, True)), S3, PRICE2, "reject", "reject"),  # contract-for-differences.yaml:175 second window no longer open
    ("first price at second stage", ctx(OWN + [wallet_in(ORAC_VAL, 2, SEED_C)], S3, PRICE1, iv(W2 + 100, True, T4 - 1, True)), S3, PRICE1, "reject", "reject"),  # contract-for-differences.yaml:67-74 each price belongs to its own window
    ("close before timeout", ctx(OWN, S2, CLS, iv(0, True, 1000, True)), S2, CLS, "reject", "reject"),  # contract-for-differences.yaml:177 close only via the timeout continuation
    ("party leg straddling timeout", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], S0, DEPP, iv(T1 - 100, True, T1 + 100, True)), S0, DEPP, "reject", "reject"),  # contract-for-differences.yaml:181 ambiguous span applies no input
    ("unknown input tag", ctx(OWN, S0, UNKNOWN8, iv(0, True, T1 - 1, True)), S0, UNKNOWN8, "reject", "reject"),  # contract-for-differences.yaml:40-181 only the listed inputs exist
    ("integer redeemer", ctx(OWN, S0, INT_R, iv(0, True, T1 - 1, True)), S0, INT_R, "reject", "reject"),  # contract-for-differences.yaml:40 the When dispatches on cases, not integers
    ("minting purpose", ctx(OWN, None, CLS, iv(0, True, T1 - 1, True), purpose=MINT), None, CLS, "reject", "reject"),  # contract-for-differences.yaml:37-40 Initialize creates a spending script
    ("datum-less spend on margin leg", ctx(OWN + [wallet_in(PARTY_VAL, 0, SEED_A)], None, DEPP, iv(0, True, T1 - 1, True)), None, DEPP, "reject", "reject"),  # contract-for-differences.yaml:37-40 the script input carries the contract state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
