# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-170-marlowe-example-escrow
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/escrow.yaml
#   fetched blob sha: fac1da32612f91a944361db10db86bef27ad1627 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# escrow.yaml; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: escrow.yaml:40-135 KIND stage mirror Constr 0 [await deposit] | Constr 1 [await buyer choice] | Constr 2 [await seller response] | Constr 3 [await mediator decision]
#   redeemer: escrow.yaml:40-135 KIND input mirror Constr 0 [deposit] | Constr 1 [alright] | Constr 2 [report] | Constr 3 [confirm] | Constr 4 [dispute] | Constr 5 [dismiss] | Constr 6 [confirm mediator] | Constr 7 [close]
# WIRE-DATUM: Constr(tags=0|1|2|3;arity=1)|none @ escrow.yaml:40-135
# WIRE-REDEEMER: Constr(tags=0|1|2|3|4|5|6|7;arity=0|2)|int|Constr(tags=8;arity=0) @ escrow.yaml:40-135
#   row 1: escrow.yaml:167-177
#   row 2: escrow.yaml:191-201
#   row 3: escrow.yaml:62-69
#   row 4: escrow.yaml:82-89
#   row 5: escrow.yaml:91-98
#   row 6: escrow.yaml:101-108
#   row 7: escrow.yaml:120-127
#   row 8: escrow.yaml:135
#   row 9: escrow.yaml:133
#   row 10: escrow.yaml:131
#   row 11: escrow.yaml:129
#   row 12: escrow.yaml:135
#   row 13: escrow.yaml:45
#   row 14: escrow.yaml:25-29
#   row 15: escrow.yaml:45
#   row 16: escrow.yaml:53-60
#   row 17: escrow.yaml:53-56
#   row 18: escrow.yaml:57-60
#   row 19: escrow.yaml:133
#   row 20: escrow.yaml:82-89
#   row 21: escrow.yaml:129
#   row 22: escrow.yaml:133
#   row 23: escrow.yaml:133
#   row 24: escrow.yaml:40-135
#   row 25: escrow.yaml:40
#   row 26: escrow.yaml:36-40
#   row 27: escrow.yaml:36-40
#!/usr/bin/env python3
"""Battery CU-170-marlowe-example-escrow (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original escrow.yaml @ 99f432d8ef9d. The Initialize
source (yaml:40-135) is the on-chain Marlowe escrow: the buyer
deposits 50000000 (yaml:42-50), then chooses Everything is alright
(yaml:53-60) or Report problem (yaml:62-69); the seller answers
Confirm problem (yaml:82-89) or Dispute problem (yaml:91-98); the
mediator decides Dismiss claim (yaml:101-108) or Confirm problem
(yaml:120-127); each When closes on its timeout (yaml:129-135).
Role tokens are minted one per wallet (yaml:25-29) and the scenario
plays the deposit (yaml:167-177) and the alright choice
(yaml:191-201). The artifact mirrors the sibling .cabol verdict
structure: stage datum x input dispatch with party, quantity,
bounds, role-token custody, funding and timing-fence checks.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's verdict; the harness asserts the artifact behaves as
documented at default and -O1. Orig verdicts are the source
contract's input-application decision (the Initialize-embedded
Marlowe contract applied to the fed input in the fed state and
validity, per the cited lines); full-transaction output custody
(continuation value, role-payout delivery) is the recorded model
boundary and is not fed. denominators count honored rows only:
acc=11/11 rej=16/16 disclosed=0 rows=27.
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
UNIT = "CU-170-marlowe-example-escrow"
TAG = "cu170"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([208]) * 28
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu170.params.json")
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
BUYER = b"BuyerRoleToken"
SELLER = b"SellerRoleToken"
MED = b"MediatorRoleToken"
BUY_VAL = value(52_000_000, (ROLE, ((BUYER, 1),)))
SEL_VAL = value(12_000_000, (ROLE, ((SELLER, 1),)))
MED_VAL = value(16_000_000, (ROLE, ((MED, 1),)))
BUY_VAL_NOTOK = value(52_000_000)
BUY_VAL_SHORT = value(40_000_000, (ROLE, ((BUYER, 1),)))
S0 = C.Constr(0, (C.i(0),))
S1 = C.Constr(1, (C.i(0),))
S2 = C.Constr(2, (C.i(0),))
S3 = C.Constr(3, (C.i(0),))
S3_MARK = C.Constr(3, (C.i(T4),))
DEP = C.Constr(0, (C.b(BUYER), C.i(50000000)))
ALR = C.Constr(1, (C.b(BUYER), C.i(0)))
REP = C.Constr(2, (C.b(BUYER), C.i(1)))
CON = C.Constr(3, (C.b(SELLER), C.i(1)))
DIS = C.Constr(4, (C.b(SELLER), C.i(0)))
DSM = C.Constr(5, (C.b(MED), C.i(0)))
CFM = C.Constr(6, (C.b(MED), C.i(1)))
DEP_SHORT = C.Constr(0, (C.b(BUYER), C.i(49000000)))
ALR_WRONG = C.Constr(1, (C.b(BUYER), C.i(1)))
ALR_SELLER = C.Constr(1, (C.b(SELLER), C.i(0)))
CLS = C.Constr(7, ())
cases = [
    ("deposit funded in fence", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S0, DEP, iv(0, True, T1 - 1, True)), S0, DEP, "accept", "accept"),  # escrow.yaml:167-177 Prepare buyer deposit succeeds
    ("alright choice in fence", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S1, ALR, iv(0, True, T2 - 1, True)), S1, ALR, "accept", "accept"),  # escrow.yaml:191-201 scenario plays Everything is alright
    ("report choice in fence", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S1, REP, iv(0, True, T2 - 1, True)), S1, REP, "accept", "accept"),  # escrow.yaml:62-69 Report problem arm matches a 1 choice
    ("confirm choice in fence", ctx(OWN + [wallet_in(SEL_VAL, 1, SEED_B)], S2, CON, iv(0, True, T3 - 1, True)), S2, CON, "accept", "accept"),  # escrow.yaml:82-89 seller Confirm problem arm matches
    ("dispute choice in fence", ctx(OWN + [wallet_in(SEL_VAL, 1, SEED_B)], S2, DIS, iv(0, True, T3 - 1, True)), S2, DIS, "accept", "accept"),  # escrow.yaml:91-98 seller Dispute problem arm matches
    ("dismiss choice in fence", ctx(OWN + [wallet_in(MED_VAL, 2, SEED_C)], S3, DSM, iv(0, True, T4 - 1, True)), S3, DSM, "accept", "accept"),  # escrow.yaml:101-108 mediator Dismiss claim arm matches
    ("mediator confirm in fence", ctx(OWN + [wallet_in(MED_VAL, 2, SEED_C)], S3, CFM, iv(0, True, T4 - 1, True)), S3, CFM, "accept", "accept"),  # escrow.yaml:120-127 mediator Confirm problem arm matches
    ("close from deposit stage past T1", ctx(OWN, S0, CLS, iv(T1, True, T1 + 1000, True)), S0, CLS, "accept", "accept"),  # escrow.yaml:135 deposit timeout continuation close
    ("close from buyer stage past T2", ctx(OWN, S1, CLS, iv(T2, True, T2 + 1000, True)), S1, CLS, "accept", "accept"),  # escrow.yaml:133 buyer-choice timeout continuation close
    ("close from seller stage past T3", ctx(OWN, S2, CLS, iv(T3, True, T3 + 1000, True)), S2, CLS, "accept", "accept"),  # escrow.yaml:131 seller-response timeout continuation close
    ("close from mediator stage via datum minTime", ctx(OWN, S3_MARK, CLS, iv(0, True, T4 + 500, True)), S3_MARK, CLS, "accept", "accept"),  # escrow.yaml:129 mediator timeout reads the datum mark
    ("deposit past timeout", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S0, DEP, iv(T1, True, T1 + 1000, True)), S0, DEP, "reject", "reject"),  # escrow.yaml:135 deposit When no longer open
    ("deposit short amount field", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S0, DEP_SHORT, iv(0, True, T1 - 1, True)), S0, DEP_SHORT, "reject", "reject"),  # escrow.yaml:45 quantity must equal 50000000
    ("deposit no role token", ctx(OWN + [wallet_in(BUY_VAL_NOTOK, 0, SEED_A)], S0, DEP, iv(0, True, T1 - 1, True)), S0, DEP, "reject", "reject"),  # escrow.yaml:25-29 custody is the spent role token
    ("deposit underfunded wallet", ctx(OWN + [wallet_in(BUY_VAL_SHORT, 0, SEED_A)], S0, DEP, iv(0, True, T1 - 1, True)), S0, DEP, "reject", "reject"),  # escrow.yaml:45 wallet must cover 50000000
    ("deposit at buyer stage", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S1, DEP, iv(0, True, T2 - 1, True)), S1, DEP, "reject", "reject"),  # escrow.yaml:53-60 buyer When matches only choices
    ("alright wrong value", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S1, ALR_WRONG, iv(0, True, T2 - 1, True)), S1, ALR_WRONG, "reject", "reject"),  # escrow.yaml:53-56 singleton 0..0
    ("alright wrong owner", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S1, ALR_SELLER, iv(0, True, T2 - 1, True)), S1, ALR_SELLER, "reject", "reject"),  # escrow.yaml:57-60 buyer owns the choice
    ("report past timeout", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], S1, REP, iv(T2, True, T2 + 1000, True)), S1, REP, "reject", "reject"),  # escrow.yaml:133 buyer-choice When no longer open
    ("confirm at buyer stage", ctx(OWN + [wallet_in(SEL_VAL, 1, SEED_B)], S1, CON, iv(0, True, T2 - 1, True)), S1, CON, "reject", "reject"),  # escrow.yaml:82-89 seller response belongs to its own When
    ("dismiss past timeout", ctx(OWN + [wallet_in(MED_VAL, 2, SEED_C)], S3, DSM, iv(T4, True, T4 + 1000, True)), S3, DSM, "reject", "reject"),  # escrow.yaml:129 mediator When no longer open
    ("close before timeout", ctx(OWN, S1, CLS, iv(0, True, 1000, True)), S1, CLS, "reject", "reject"),  # escrow.yaml:133 close only via the timeout continuation
    ("close straddling timeout", ctx(OWN, S1, CLS, iv(T2 - 100, True, T2 + 100, True)), S1, CLS, "reject", "reject"),  # escrow.yaml:133 ambiguous span closes nothing
    ("unknown input tag", ctx(OWN, S0, UNKNOWN8, iv(0, True, T1 - 1, True)), S0, UNKNOWN8, "reject", "reject"),  # escrow.yaml:40-135 only the listed cases exist
    ("integer redeemer", ctx(OWN, S0, INT_R, iv(0, True, T1 - 1, True)), S0, INT_R, "reject", "reject"),  # escrow.yaml:40 the When dispatches on cases, not integers
    ("minting purpose", ctx(OWN, None, CLS, iv(0, True, T1 - 1, True), purpose=MINT), None, CLS, "reject", "reject"),  # escrow.yaml:36-40 Initialize creates a spending script
    ("datum-less spend on deposit leg", ctx(OWN + [wallet_in(BUY_VAL, 0, SEED_A)], None, DEP, iv(0, True, T1 - 1, True)), None, DEP, "reject", "reject"),  # escrow.yaml:36-40 the script input carries the contract state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
