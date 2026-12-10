# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-174-marlowe-example-escrow-with-collateral
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml
#   fetched blob sha: 2eb84d75f2ecb70940555ae05915d37e69b0b070 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# escrow-with-collateral.yaml; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: escrow-with-collateral.yaml:38-148 KIND stage mirror Constr 0 [await seller collateral] | Constr 1 [await buyer collateral] | Constr 2 [await price] | Constr 3 [await notice] | Constr 4 [await response]
#   redeemer: escrow-with-collateral.yaml:38-148 KIND input mirror Constr 0 [seller collateral] | Constr 1 [buyer collateral] | Constr 2 [price] | Constr 3 [alright] | Constr 4 [report] | Constr 5 [confirm] | Constr 6 [dispute] | Constr 7 [close]
# WIRE-DATUM: Constr(tags=0|1|2|3|4;arity=1)|none @ escrow-with-collateral.yaml:38-148
# WIRE-REDEEMER: Constr(tags=0|1|2|3|4|5|6|7;arity=0|2)|int|Constr(tags=8;arity=0) @ escrow-with-collateral.yaml:38-148
#   row 1: escrow-with-collateral.yaml:177-190
#   row 2: escrow-with-collateral.yaml:204-217
#   row 3: escrow-with-collateral.yaml:231-244
#   row 4: escrow-with-collateral.yaml:73-80
#   row 5: escrow-with-collateral.yaml:82-89
#   row 6: escrow-with-collateral.yaml:102-109
#   row 7: escrow-with-collateral.yaml:111-118
#   row 8: escrow-with-collateral.yaml:148
#   row 9: escrow-with-collateral.yaml:146
#   row 10: escrow-with-collateral.yaml:144
#   row 11: escrow-with-collateral.yaml:142
#   row 12: escrow-with-collateral.yaml:140
#   row 13: escrow-with-collateral.yaml:148
#   row 14: escrow-with-collateral.yaml:65
#   row 15: escrow-with-collateral.yaml:25-29
#   row 16: escrow-with-collateral.yaml:43
#   row 17: escrow-with-collateral.yaml:62-65
#   row 18: escrow-with-collateral.yaml:83-85
#   row 19: escrow-with-collateral.yaml:86-89
#   row 20: escrow-with-collateral.yaml:140
#   row 21: escrow-with-collateral.yaml:102-109
#   row 22: escrow-with-collateral.yaml:142
#   row 23: escrow-with-collateral.yaml:140
#   row 24: escrow-with-collateral.yaml:38-148
#   row 25: escrow-with-collateral.yaml:38
#   row 26: escrow-with-collateral.yaml:35-38
#   row 27: escrow-with-collateral.yaml:35-38
#!/usr/bin/env python3
"""Battery CU-174-marlowe-example-escrow-with-collateral (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original escrow-with-collateral.yaml @
99f432d8ef9d. The Initialize source (yaml:38-148) is the on-chain
Marlowe escrow with collateral: the seller posts 10000000
(yaml:40-43), the buyer posts 10000000 (yaml:51-54), then the buyer
pays the 50000000 price (yaml:62-65); the buyer notice is
Everything is alright (yaml:73-80) or Report problem (yaml:82-89);
the seller answers Confirm problem (yaml:102-109) or Dispute
problem (yaml:111-118, both collaterals to the mediator); each When
closes on its timeout (yaml:140-148). Role tokens are minted one
per wallet (yaml:25-29) and the scenario plays all three deposits
(yaml:177-190, yaml:204-217, yaml:231-244). The artifact mirrors
the sibling .cabol verdict structure: stage datum x input dispatch
with party, quantity, bounds, role-token custody, funding and
timing-fence checks.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's verdict; the harness asserts the artifact behaves as
documented at default and -O1. Orig verdicts are the source
contract's input-application decision (the Initialize-embedded
Marlowe contract applied to the fed input in the fed state and
validity, per the cited lines); full-transaction output custody
(continuation value, role-payout delivery) is the recorded model
boundary and is not fed. denominators count honored rows only:
acc=12/12 rej=15/15 disclosed=0 rows=27.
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
UNIT = "CU-174-marlowe-example-escrow-with-collateral"
TAG = "cu174"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([212]) * 28
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu174.params.json")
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
T3 = 1992659625000
T4 = 2024195625000
T5 = 2055731625000
SELLER = b"SellerRoleToken"
BUYER = b"BuyerRoleToken"
MED = b"MediatorRoleToken"
SEL_VAL = value(12_000_000, (ROLE, ((SELLER, 1),)))
BUY_VAL = value(52_000_000, (ROLE, ((BUYER, 1),)))
MED_VAL = value(22_000_000, (ROLE, ((MED, 1),)))
SEL_VAL_NOTOK = value(12_000_000)
SEL_VAL_SHORT = value(5_000_000, (ROLE, ((SELLER, 1),)))
S0 = C.Constr(0, (C.i(0),))
S1 = C.Constr(1, (C.i(0),))
S2 = C.Constr(2, (C.i(0),))
S3 = C.Constr(3, (C.i(0),))
S4 = C.Constr(4, (C.i(0),))
S4_MARK = C.Constr(4, (C.i(T5),))
DEPS = C.Constr(0, (C.b(SELLER), C.i(10000000)))
DEPB = C.Constr(1, (C.b(BUYER), C.i(10000000)))
DEPP = C.Constr(2, (C.b(BUYER), C.i(50000000)))
ALR = C.Constr(3, (C.b(BUYER), C.i(0)))
REP = C.Constr(4, (C.b(BUYER), C.i(1)))
CON = C.Constr(5, (C.b(SELLER), C.i(1)))
DIS = C.Constr(6, (C.b(SELLER), C.i(0)))
DEPP_SHORT = C.Constr(2, (C.b(BUYER), C.i(49000000)))
REP_WRONG = C.Constr(4, (C.b(BUYER), C.i(0)))
REP_SELLER = C.Constr(4, (C.b(SELLER), C.i(1)))
CLS = C.Constr(7, ())
cases = [
    ("seller collateral funded in fence", ctx(OWN + [wallet_in(SEL_VAL, 0, SEED_A)], S0, DEPS, iv(0, True, T1 - 1, True)), S0, DEPS, "accept", "accept"),  # escrow-with-collateral.yaml:177-190 Prepare seller collateral succeeds
    ("buyer collateral funded in fence", ctx(OWN + [wallet_in(BUY_VAL, 1, SEED_B)], S1, DEPB, iv(0, True, T2 - 1, True)), S1, DEPB, "accept", "accept"),  # escrow-with-collateral.yaml:204-217 Prepare buyer collateral succeeds
    ("price funded in fence", ctx(OWN + [wallet_in(BUY_VAL, 1, SEED_B)], S2, DEPP, iv(0, True, T3 - 1, True)), S2, DEPP, "accept", "accept"),  # escrow-with-collateral.yaml:231-244 Prepare price payment succeeds
    ("alright choice in fence", ctx(OWN + [wallet_in(BUY_VAL, 1, SEED_B)], S3, ALR, iv(0, True, T4 - 1, True)), S3, ALR, "accept", "accept"),  # escrow-with-collateral.yaml:73-80 Everything is alright arm matches a 0 choice
    ("report choice in fence", ctx(OWN + [wallet_in(BUY_VAL, 1, SEED_B)], S3, REP, iv(0, True, T4 - 1, True)), S3, REP, "accept", "accept"),  # escrow-with-collateral.yaml:82-89 Report problem arm matches a 1 choice
    ("confirm choice in fence", ctx(OWN + [wallet_in(SEL_VAL, 0, SEED_A)], S4, CON, iv(0, True, T5 - 1, True)), S4, CON, "accept", "accept"),  # escrow-with-collateral.yaml:102-109 seller Confirm problem arm matches
    ("dispute choice in fence", ctx(OWN + [wallet_in(SEL_VAL, 0, SEED_A)], S4, DIS, iv(0, True, T5 - 1, True)), S4, DIS, "accept", "accept"),  # escrow-with-collateral.yaml:111-118 seller Dispute problem arm matches
    ("close from seller-collateral stage past T1", ctx(OWN, S0, CLS, iv(T1, True, T1 + 1000, True)), S0, CLS, "accept", "accept"),  # escrow-with-collateral.yaml:148 first timeout continuation close
    ("close from buyer-collateral stage past T2", ctx(OWN, S1, CLS, iv(T2, True, T2 + 1000, True)), S1, CLS, "accept", "accept"),  # escrow-with-collateral.yaml:146 second timeout continuation close
    ("close from price stage past T3", ctx(OWN, S2, CLS, iv(T3, True, T3 + 1000, True)), S2, CLS, "accept", "accept"),  # escrow-with-collateral.yaml:144 price timeout continuation close
    ("close from notice stage past T4", ctx(OWN, S3, CLS, iv(T4, True, T4 + 1000, True)), S3, CLS, "accept", "accept"),  # escrow-with-collateral.yaml:142 notice timeout continuation close
    ("close from response stage via datum minTime", ctx(OWN, S4_MARK, CLS, iv(0, True, T5 + 500, True)), S4_MARK, CLS, "accept", "accept"),  # escrow-with-collateral.yaml:140 response timeout reads the datum mark
    ("seller collateral past timeout", ctx(OWN + [wallet_in(SEL_VAL, 0, SEED_A)], S0, DEPS, iv(T1, True, T1 + 1000, True)), S0, DEPS, "reject", "reject"),  # escrow-with-collateral.yaml:148 seller-collateral When no longer open
    ("price short amount field", ctx(OWN + [wallet_in(BUY_VAL, 1, SEED_B)], S2, DEPP_SHORT, iv(0, True, T3 - 1, True)), S2, DEPP_SHORT, "reject", "reject"),  # escrow-with-collateral.yaml:65 quantity must equal 50000000
    ("seller collateral no role token", ctx(OWN + [wallet_in(SEL_VAL_NOTOK, 0, SEED_A)], S0, DEPS, iv(0, True, T1 - 1, True)), S0, DEPS, "reject", "reject"),  # escrow-with-collateral.yaml:25-29 custody is the spent role token
    ("seller collateral underfunded", ctx(OWN + [wallet_in(SEL_VAL_SHORT, 0, SEED_A)], S0, DEPS, iv(0, True, T1 - 1, True)), S0, DEPS, "reject", "reject"),  # escrow-with-collateral.yaml:43 wallet must cover 10000000
    ("price at collateral stage", ctx(OWN + [wallet_in(BUY_VAL, 1, SEED_B)], S1, DEPP, iv(0, True, T2 - 1, True)), S1, DEPP, "reject", "reject"),  # escrow-with-collateral.yaml:62-65 price belongs to its own When
    ("report wrong value", ctx(OWN + [wallet_in(BUY_VAL, 1, SEED_B)], S3, REP_WRONG, iv(0, True, T4 - 1, True)), S3, REP_WRONG, "reject", "reject"),  # escrow-with-collateral.yaml:83-85 singleton 1..1
    ("report wrong owner", ctx(OWN + [wallet_in(BUY_VAL, 1, SEED_B)], S3, REP_SELLER, iv(0, True, T4 - 1, True)), S3, REP_SELLER, "reject", "reject"),  # escrow-with-collateral.yaml:86-89 buyer owns the notice
    ("dispute past timeout", ctx(OWN + [wallet_in(SEL_VAL, 0, SEED_A)], S4, DIS, iv(T5, True, T5 + 1000, True)), S4, DIS, "reject", "reject"),  # escrow-with-collateral.yaml:140 response When no longer open
    ("confirm at notice stage", ctx(OWN + [wallet_in(SEL_VAL, 0, SEED_A)], S3, CON, iv(0, True, T4 - 1, True)), S3, CON, "reject", "reject"),  # escrow-with-collateral.yaml:102-109 seller response belongs to its own When
    ("close before timeout", ctx(OWN, S3, CLS, iv(0, True, 1000, True)), S3, CLS, "reject", "reject"),  # escrow-with-collateral.yaml:142 close only via the timeout continuation
    ("close straddling timeout", ctx(OWN, S4, CLS, iv(T5 - 100, True, T5 + 100, True)), S4, CLS, "reject", "reject"),  # escrow-with-collateral.yaml:140 ambiguous span closes nothing
    ("unknown input tag", ctx(OWN, S0, UNKNOWN8, iv(0, True, T1 - 1, True)), S0, UNKNOWN8, "reject", "reject"),  # escrow-with-collateral.yaml:38-148 only the listed inputs exist
    ("integer redeemer", ctx(OWN, S0, INT_R, iv(0, True, T1 - 1, True)), S0, INT_R, "reject", "reject"),  # escrow-with-collateral.yaml:38 the When dispatches on cases, not integers
    ("minting purpose", ctx(OWN, None, CLS, iv(0, True, T1 - 1, True), purpose=MINT), None, CLS, "reject", "reject"),  # escrow-with-collateral.yaml:35-38 Initialize creates a spending script
    ("datum-less spend on collateral leg", ctx(OWN + [wallet_in(SEL_VAL, 0, SEED_A)], None, DEPS, iv(0, True, T1 - 1, True)), None, DEPS, "reject", "reject"),  # escrow-with-collateral.yaml:35-38 the script input carries the contract state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
