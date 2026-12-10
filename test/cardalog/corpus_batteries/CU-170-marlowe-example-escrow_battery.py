# PROVENANCE (lane w3f, mechanically checked against the sha-verified orig-cache ground truth r29 sha-verified orig-cache entry CU-170-marlowe-example-escrow):
#   unit: CU-170-marlowe-example-escrow
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/escrow.yaml
#   fetched blob sha: fac1da32612f91a944361db10db86bef27ad1627 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the pinned original is a marlowe-cli test driver. Its on-chain content is the embedded Marlowe
# contract of the Initialize op (escrow.yaml:36-136); the Marlowe interpreter validator that runs it is not in the file, so the oracle is a
# reading of that contract under the Marlowe reference semantics (unpinned; disclosed in the ledger row), not an execution of the validator.
# The role currency (runtime-minted, :38) and the role payout script are deployment parameters bound from the sidecar (SUB-PARAM-1):
# # (CU-170-marlowe-example-escrow.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (spending validator over the real MarloweData datum: strict decode of the Marlowe input list,
# the bounded multi-input fold with per-input When reduction, deposit and choice cases, validity fences with datum minTime, role-token spend,
# role payout outputs, stage continuation by When timeout, minLovelace refund from the state accounts).
# WIRE SHAPE (verified against the pinned original; the original has no datum type, see ENCODER):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum MarloweData = Constr 0 [Params Constr 0 [rolesCurrency], State Constr 0 [accounts, choices, boundValues, minTime], Contract When Constr 3 [cases, timeout, continuation] at the four stage timeouts] (the Marlowe types fixing the datum the file's Initialize op deploys @ escrow.yaml:36-40) @ escrow.yaml:41-136
#   redeemer (Marlowe apply inputs; the driver's Prepare ops fix the input shapes input_from_party / that_deposits / into_account and for_choice_id / input_that_chooses_num): list of NormalInput (Constr 0) [IDeposit (Constr 0) [account, party, token, amount] | IChoice (Constr 1) [ChoiceId (Constr 0) [name, owner], number] | INotify (Constr 2)] @ escrow.yaml:164-200
# WIRE-DATUM: Constr(tags=0;arity=3) @ escrow.yaml:41-136 | none @ escrow.yaml:41-136
# WIRE-REDEEMER: list | int @ escrow.yaml:164-200
#   row 1: escrow.yaml:42-52 (stage 0 buyer deposit 50 ADA into the seller account before T0, stage 1 continues: both ACCEPT)
#   row 2: escrow.yaml:135-136 (stage 0 deposit with closed upper bound at T0: both REJECT)
#   row 3: escrow.yaml:135-136 (stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT)
#   row 4: escrow.yaml:135-136 (stage 0 deposit, unbounded upper validity: both REJECT)
#   row 5: escrow.yaml:43-44 (stage 0 deposit with no role token spent: both REJECT)
#   row 6: escrow.yaml:43-44 (stage 0 deposit with only the seller token spent: both REJECT)
#   row 7: escrow.yaml:45 (stage 0 deposit of 49999999 (not the price): both REJECT)
#   row 8: escrow.yaml:49-50 (stage 0 deposit into the buyer account (case wants the seller account): both REJECT)
#   row 9: escrow.yaml:43-44 (stage 0 deposit from the seller party (case wants the buyer): both REJECT)
#   row 10: escrow.yaml:51-52 (stage 0 deposit with no continuation output: both REJECT)
#   row 11: escrow.yaml:51-52 (stage 0 deposit, continuation keeps the stage-0 datum: both REJECT)
#   row 12: escrow.yaml:39-50 (stage 0 deposit, continuation does not hold the price (51999999 lovelace): both REJECT)
#   row 13: escrow.yaml:135-136 (stage 0 timeout close, lower bound at T0, minLovelace refunded: both ACCEPT)
#   row 14: escrow.yaml:135-136 (stage 0 timeout close, lower bound at T0-1 (ambiguous interval): both REJECT)
#   row 15: escrow.yaml:135-136 (stage 0 empty apply before the timeout (useless transaction): both REJECT)
#   row 16: escrow.yaml:37-39 (stage 0 timeout close without the minLovelace refund to the submitter: both REJECT)
#   row 17: escrow.yaml:53-61 (stage 1 buyer chooses Everything is alright (0): seller paid 50 ADA, closed: both ACCEPT)
#   row 18: escrow.yaml:133-134 (stage 1 alright with closed upper bound at T1: both REJECT)
#   row 19: escrow.yaml:59-60 (stage 1 alright with only the seller token spent: both REJECT)
#   row 20: escrow.yaml:59-60 (stage 1 alright chosen by the seller (the choice owner is the buyer): both REJECT)
#   row 21: escrow.yaml:54-56 (stage 1 Everything is alright with number 1 (the case range is 0..0): both REJECT)
#   row 22: escrow.yaml:53-61 (stage 1 alright, seller payout short by one lovelace: both REJECT)
#   row 23: escrow.yaml:53-61 (stage 1 alright, payout addressed to the buyer role: both REJECT)
#   row 24: escrow.yaml:53-61 (stage 1 alright without the minLovelace refund on close: both REJECT)
#   row 25: escrow.yaml:62-80 (stage 1 buyer chooses Report problem (1): funds move to the buyer account, stage 2 continues: both ACCEPT)
#   row 26: escrow.yaml:80 (stage 1 report, continuation keeps the stage-1 datum: both REJECT)
#   row 27: escrow.yaml:80 (stage 1 report with no continuation output: both REJECT)
#   row 28: escrow.yaml:70-80 (stage 1 report paying the seller out instead of continuing: both REJECT)
#   row 29: escrow.yaml:70-80 (stage 1 report, continuation does not hold the price: both REJECT)
#   row 30: escrow.yaml:133-134 (stage 1 timeout close, lower bound at T1, seller account refunded and minLovelace refunded: both ACCEPT)
#   row 31: escrow.yaml:133-134 (stage 1 timeout close without refunding the seller account: both REJECT)
#   row 32: escrow.yaml:133-134 (stage 1 timeout close refunding the buyer role instead of the seller: both REJECT)
#   row 33: escrow.yaml:133-134 (stage 1 empty apply before the timeout: both REJECT)
#   row 34: escrow.yaml:42-50 (stage 1 apply of the stage-0 deposit (case already consumed): both REJECT)
#   row 35: escrow.yaml:82-90 (stage 2 seller chooses Confirm problem (1): buyer account refunded, closed: both ACCEPT)
#   row 36: escrow.yaml:131-132 (stage 2 confirm with closed upper bound at T2: both REJECT)
#   row 37: escrow.yaml:88-89 (stage 2 Confirm problem chosen by the buyer (the owner is the seller): both REJECT)
#   row 38: escrow.yaml:82-90 (stage 2 confirm, payout addressed to the seller role: both REJECT)
#   row 39: escrow.yaml:91-99 (stage 2 seller chooses Dispute problem (0): stage 3 continues: both ACCEPT)
#   row 40: escrow.yaml:99 (stage 2 dispute, continuation keeps the stage-2 datum: both REJECT)
#   row 41: escrow.yaml:131-132 (stage 2 timeout close, buyer account refunded and minLovelace refunded: both ACCEPT)
#   row 42: escrow.yaml:131-132 (stage 2 timeout close refunding the seller role instead of the buyer: both REJECT)
#   row 43: escrow.yaml:62-69 (stage 2 apply of the stage-1 Report problem choice (case already consumed): both REJECT)
#   row 44: escrow.yaml:101-119 (stage 3 mediator chooses Dismiss claim (0): seller paid 50 ADA from the buyer account, closed: both ACCEPT)
#   row 45: escrow.yaml:129-130 (stage 3 dismiss with open upper bound at T3 (effective T3-1): both ACCEPT)
#   row 46: escrow.yaml:129-130 (stage 3 dismiss with closed upper bound at T3: both REJECT)
#   row 47: escrow.yaml:107-108 (stage 3 dismiss with only the seller token spent: both REJECT)
#   row 48: escrow.yaml:109-119 (stage 3 dismiss, payout addressed to the buyer role: both REJECT)
#   row 49: escrow.yaml:109-119 (stage 3 dismiss, seller payout short by one lovelace: both REJECT)
#   row 50: escrow.yaml:120-128 (stage 3 mediator chooses Confirm problem (1): buyer account refunded, closed: both ACCEPT)
#   row 51: escrow.yaml:120-128 (stage 3 mediator confirm, payout addressed to the seller role: both REJECT)
#   row 52: escrow.yaml:120-128 (stage 3 mediator confirm without the minLovelace refund: both REJECT)
#   row 53: escrow.yaml:129-130 (stage 3 timeout close, buyer account refunded and minLovelace refunded: both ACCEPT)
#   row 54: escrow.yaml:129-130 (stage 3 timeout close refunding the seller role instead of the buyer: both REJECT)
#   row 55: escrow.yaml:91-98 (stage 3 apply of the stage-2 Dispute problem choice (case already consumed): both REJECT)
#   row 56: escrow.yaml:53-69 (stage 1 apply carrying an INotify input (the contract has no notify case): both REJECT)
#   row 57: escrow.yaml:42-61 (stage 0 batched deposit + Everything is alright in one apply (Marlowe applies both and closes): both ACCEPT)
#   row 58: escrow.yaml:36-136 (stage 0 apply with a non-list redeemer: both REJECT)
#   row 59: escrow.yaml:36-136 (spending with no datum: both REJECT)
#   row 60: escrow.yaml:36-136 (minting purpose has no spending clause: both REJECT)
#   row 61: escrow.yaml:42-119 (stage 0 batched deposit + Report problem + Dispute problem + Dismiss claim in one apply, closes paying the seller: both ACCEPT)
#   row 62: escrow.yaml:42-61 (stage 0 batched deposit + Everything is alright + a further input after Close: both REJECT)
#   row 63: escrow.yaml:133-134 (stage 1 timeout close lifted by the datum minTime at the timeout (fixInterval): both ACCEPT)
#   row 64: escrow.yaml:135-136 (stage 0 deposit whose interval ends before the datum minTime: both REJECT)
#   row 65: escrow.yaml:36-40 (datum contract is Close, not an instance When: both REJECT)
#!/usr/bin/env python3
"""Battery CU-170-marlowe-example-escrow (FAITHFUL).

Oracle: the Marlowe contract embedded in the pinned marlowe-cli test
escrow.yaml @ 99f432d8 (Initialize source, :36-136), read under the Marlowe
reference semantics (fixInterval with the datum minTime; before each input
the open When is reduced - kept while the effective upper validity bound
is below its timeout, reduced to Close once the effective start is at or
after it, an ambiguity error when the interval straddles it; the input
must match a case of the reduced When; inputs fold in list order, and any
input after Close fails; with no input the apply is accepted only when a
timeout reduction happens; role-keyed inputs are authorised by spending
the role token; every Pay and the Close refund of the account balances
become output obligations). The pinned file holds no validator; the
verdicts are a reading of the embedded contract, not an execution of the
Marlowe validator (see the disclosure in the ledger row).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import marlowe_battery_lib as M
import contexts as C
import battery_lib_cardalog as B
W = M.REPO
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-170-marlowe-example-escrow"
TAG = "cu170"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

SELLER, BUYER, MEDIATOR = b"SellerRoleToken", b"BuyerRoleToken", b"MediatorRoleToken"
ALRIGHT, REPORT = b"Everything is alright", b"Report problem"
CONFIRM, DISPUTE, DISMISS = b"Confirm problem", b"Dispute problem", b"Dismiss claim"
T0, T1, T2, T3 = 1929587625000, 1961123625000, 1992659625000, 2024195625000
ONE = M.inputs
MINT = C.minting_script_info(bytes([5]) * 28)
EMPTY = ONE()
def _md(timeout, accounts, min_time=0):
    return M.marlowe_data(accounts, M.when_contract(timeout), min_time=min_time)


_SUB = [(M.account_addr(), 2_000_000)]
S = [
    _md(T0, list(_SUB)),
    _md(T1, list(_SUB) + [(M.account_role(SELLER), 50_000_000)]),
    _md(T2, list(_SUB) + [(M.account_role(BUYER), 50_000_000)]),
    _md(T3, list(_SUB) + [(M.account_role(BUYER), 50_000_000)]),
]
PRICE = 50_000_000
HELD = 52_000_000

rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


def before(t):
    return M.rng(t - 5000, t - 1)


def after(t):
    return M.rng(t, t + 1000)


def choose(owner, name, num):
    return ONE(M.choice(owner, name, num))


def deposit(amount=PRICE, acct=SELLER, party=BUYER):
    return ONE(M.deposit(M.role(acct), M.role(party), amount))


def tx(stage, rd, validity, wallet=(), outs=()):
    ins = [M.wallet_input(wallet)] if wallet else []
    return M.ctx(S[stage], rd, validity, ins, list(outs))


def pay(role, amount=PRICE):
    return M.payout(role, amount)


Y = "escrow.yaml"

# ---- stage 0: buyer deposits the price into the seller account -----------
rd = deposit()
CONT1 = M.continuation(S[1], HELD)
R(Y + ":42-52", "stage 0 buyer deposit 50 ADA into the seller account before T0, stage 1 continues: both ACCEPT",
  "s0 deposit", tx(0, rd, before(T0), (BUYER,), [CONT1]), S[0], rd, "accept")
R(Y + ":135-136", "stage 0 deposit with closed upper bound at T0: both REJECT",
  "s0 deposit at T0", tx(0, rd, M.rng(T0 - 5000, T0), (BUYER,), [CONT1]), S[0], rd, "reject")
R(Y + ":135-136", "stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT",
  "s0 deposit open upper at T0", tx(0, rd, M.rng(T0 - 5000, T0, True, False), (BUYER,), [CONT1]), S[0], rd, "accept")
R(Y + ":135-136", "stage 0 deposit, unbounded upper validity: both REJECT",
  "s0 deposit unbounded upper", tx(0, rd, M.rng(T0 - 5000, None), (BUYER,), [CONT1]), S[0], rd, "reject")
R(Y + ":43-44", "stage 0 deposit with no role token spent: both REJECT",
  "s0 deposit no token", tx(0, rd, before(T0), (), [CONT1]), S[0], rd, "reject")
R(Y + ":43-44", "stage 0 deposit with only the seller token spent: both REJECT",
  "s0 deposit wrong token", tx(0, rd, before(T0), (SELLER,), [CONT1]), S[0], rd, "reject")
rd = deposit(PRICE - 1)
R(Y + ":45", "stage 0 deposit of 49999999 (not the price): both REJECT",
  "s0 deposit short", tx(0, rd, before(T0), (BUYER,), [CONT1]), S[0], rd, "reject")
rd = deposit(acct=BUYER)
R(Y + ":49-50", "stage 0 deposit into the buyer account (case wants the seller account): both REJECT",
  "s0 deposit wrong account", tx(0, rd, before(T0), (BUYER,), [CONT1]), S[0], rd, "reject")
rd = deposit(party=SELLER)
R(Y + ":43-44", "stage 0 deposit from the seller party (case wants the buyer): both REJECT",
  "s0 deposit wrong party", tx(0, rd, before(T0), (SELLER,), [CONT1]), S[0], rd, "reject")
rd = deposit()
R(Y + ":51-52", "stage 0 deposit with no continuation output: both REJECT",
  "s0 no continuation", tx(0, rd, before(T0), (BUYER,), []), S[0], rd, "reject")
R(Y + ":51-52", "stage 0 deposit, continuation keeps the stage-0 datum: both REJECT",
  "s0 continuation wrong stage",
  tx(0, rd, before(T0), (BUYER,), [M.continuation(S[0], HELD)]), S[0], rd, "reject")
R(Y + ":39-50", "stage 0 deposit, continuation does not hold the price (51999999 lovelace): both REJECT",
  "s0 continuation thin",
  tx(0, rd, before(T0), (BUYER,), [M.continuation(S[1], HELD - 1)]), S[0], rd, "reject")
R(Y + ":135-136", "stage 0 timeout close, lower bound at T0, minLovelace refunded: both ACCEPT",
  "s0 timeout", tx(0, EMPTY, after(T0), (), [M.refund()]), S[0], EMPTY, "accept")
R(Y + ":135-136", "stage 0 timeout close, lower bound at T0-1 (ambiguous interval): both REJECT",
  "s0 timeout early", tx(0, EMPTY, M.rng(T0 - 1, T0 + 1000), (), [M.refund()]), S[0], EMPTY, "reject")
R(Y + ":135-136", "stage 0 empty apply before the timeout (useless transaction): both REJECT",
  "s0 empty before timeout", tx(0, EMPTY, before(T0), (), [M.refund()]), S[0], EMPTY, "reject")
R(Y + ":37-39", "stage 0 timeout close without the minLovelace refund to the submitter: both REJECT",
  "s0 timeout no refund", tx(0, EMPTY, after(T0), (), []), S[0], EMPTY, "reject")

# ---- stage 1: the buyer reports or confirms ------------------------------
rd = choose(BUYER, ALRIGHT, 0)
OK1 = [pay(SELLER), M.refund()]
R(Y + ":53-61", "stage 1 buyer chooses Everything is alright (0): seller paid 50 ADA, closed: both ACCEPT",
  "s1 alright", tx(1, rd, before(T1), (BUYER,), OK1), S[1], rd, "accept")
R(Y + ":133-134", "stage 1 alright with closed upper bound at T1: both REJECT",
  "s1 alright at T1", tx(1, rd, M.rng(T1 - 5000, T1), (BUYER,), OK1), S[1], rd, "reject")
R(Y + ":59-60", "stage 1 alright with only the seller token spent: both REJECT",
  "s1 alright wrong token", tx(1, rd, before(T1), (SELLER,), OK1), S[1], rd, "reject")
rd2 = choose(SELLER, ALRIGHT, 0)
R(Y + ":59-60", "stage 1 alright chosen by the seller (the choice owner is the buyer): both REJECT",
  "s1 alright wrong owner", tx(1, rd2, before(T1), (SELLER,), OK1), S[1], rd2, "reject")
rd2 = choose(BUYER, ALRIGHT, 1)
R(Y + ":54-56", "stage 1 Everything is alright with number 1 (the case range is 0..0): both REJECT",
  "s1 alright out of range", tx(1, rd2, before(T1), (BUYER,), OK1), S[1], rd2, "reject")
R(Y + ":53-61", "stage 1 alright, seller payout short by one lovelace: both REJECT",
  "s1 alright payout short", tx(1, rd, before(T1), (BUYER,), [pay(SELLER, PRICE - 1), M.refund()]), S[1], rd, "reject")
R(Y + ":53-61", "stage 1 alright, payout addressed to the buyer role: both REJECT",
  "s1 alright payout wrong role", tx(1, rd, before(T1), (BUYER,), [pay(BUYER), M.refund()]), S[1], rd, "reject")
R(Y + ":53-61", "stage 1 alright without the minLovelace refund on close: both REJECT",
  "s1 alright no refund", tx(1, rd, before(T1), (BUYER,), [pay(SELLER)]), S[1], rd, "reject")
rd = choose(BUYER, REPORT, 1)
CONT2 = M.continuation(S[2], HELD)
R(Y + ":62-80", "stage 1 buyer chooses Report problem (1): funds move to the buyer account, stage 2 continues: both ACCEPT",
  "s1 report", tx(1, rd, before(T1), (BUYER,), [CONT2]), S[1], rd, "accept")
R(Y + ":80", "stage 1 report, continuation keeps the stage-1 datum: both REJECT",
  "s1 report wrong stage", tx(1, rd, before(T1), (BUYER,), [M.continuation(S[1], HELD)]), S[1], rd, "reject")
R(Y + ":80", "stage 1 report with no continuation output: both REJECT",
  "s1 report no continuation", tx(1, rd, before(T1), (BUYER,), []), S[1], rd, "reject")
R(Y + ":70-80", "stage 1 report paying the seller out instead of continuing: both REJECT",
  "s1 report payout instead", tx(1, rd, before(T1), (BUYER,), [pay(SELLER), M.refund()]), S[1], rd, "reject")
R(Y + ":70-80", "stage 1 report, continuation does not hold the price: both REJECT",
  "s1 report continuation thin", tx(1, rd, before(T1), (BUYER,), [M.continuation(S[2], HELD - 1)]), S[1], rd, "reject")
R(Y + ":133-134", "stage 1 timeout close, lower bound at T1, seller account refunded and minLovelace refunded: both ACCEPT",
  "s1 timeout", tx(1, EMPTY, after(T1), (), [pay(SELLER), M.refund()]), S[1], EMPTY, "accept")
R(Y + ":133-134", "stage 1 timeout close without refunding the seller account: both REJECT",
  "s1 timeout unrefunded", tx(1, EMPTY, after(T1), (), [M.refund()]), S[1], EMPTY, "reject")
R(Y + ":133-134", "stage 1 timeout close refunding the buyer role instead of the seller: both REJECT",
  "s1 timeout wrong role", tx(1, EMPTY, after(T1), (), [pay(BUYER), M.refund()]), S[1], EMPTY, "reject")
R(Y + ":133-134", "stage 1 empty apply before the timeout: both REJECT",
  "s1 empty before timeout", tx(1, EMPTY, before(T1), (), [pay(SELLER), M.refund()]), S[1], EMPTY, "reject")
rd = deposit()
R(Y + ":42-50", "stage 1 apply of the stage-0 deposit (case already consumed): both REJECT",
  "s1 deposit replayed", tx(1, rd, before(T1), (BUYER,), [CONT2]), S[1], rd, "reject")

# ---- stage 2: the seller confirms or disputes ----------------------------
rd = choose(SELLER, CONFIRM, 1)
OK2 = [pay(BUYER), M.refund()]
R(Y + ":82-90", "stage 2 seller chooses Confirm problem (1): buyer account refunded, closed: both ACCEPT",
  "s2 confirm", tx(2, rd, before(T2), (SELLER,), OK2), S[2], rd, "accept")
R(Y + ":131-132", "stage 2 confirm with closed upper bound at T2: both REJECT",
  "s2 confirm at T2", tx(2, rd, M.rng(T2 - 5000, T2), (SELLER,), OK2), S[2], rd, "reject")
rd2 = choose(BUYER, CONFIRM, 1)
R(Y + ":88-89", "stage 2 Confirm problem chosen by the buyer (the owner is the seller): both REJECT",
  "s2 confirm wrong owner", tx(2, rd2, before(T2), (BUYER,), OK2), S[2], rd2, "reject")
R(Y + ":82-90", "stage 2 confirm, payout addressed to the seller role: both REJECT",
  "s2 confirm payout wrong role", tx(2, rd, before(T2), (SELLER,), [pay(SELLER), M.refund()]), S[2], rd, "reject")
rd = choose(SELLER, DISPUTE, 0)
CONT3 = M.continuation(S[3], HELD)
R(Y + ":91-99", "stage 2 seller chooses Dispute problem (0): stage 3 continues: both ACCEPT",
  "s2 dispute", tx(2, rd, before(T2), (SELLER,), [CONT3]), S[2], rd, "accept")
R(Y + ":99", "stage 2 dispute, continuation keeps the stage-2 datum: both REJECT",
  "s2 dispute wrong stage", tx(2, rd, before(T2), (SELLER,), [M.continuation(S[2], HELD)]), S[2], rd, "reject")
R(Y + ":131-132", "stage 2 timeout close, buyer account refunded and minLovelace refunded: both ACCEPT",
  "s2 timeout", tx(2, EMPTY, after(T2), (), [pay(BUYER), M.refund()]), S[2], EMPTY, "accept")
R(Y + ":131-132", "stage 2 timeout close refunding the seller role instead of the buyer: both REJECT",
  "s2 timeout wrong role", tx(2, EMPTY, after(T2), (), [pay(SELLER), M.refund()]), S[2], EMPTY, "reject")
rd = choose(BUYER, REPORT, 1)
R(Y + ":62-69", "stage 2 apply of the stage-1 Report problem choice (case already consumed): both REJECT",
  "s2 report replayed", tx(2, rd, before(T2), (BUYER,), [CONT3]), S[2], rd, "reject")

# ---- stage 3: the mediator decides ---------------------------------------
rd = choose(MEDIATOR, DISMISS, 0)
R(Y + ":101-119", "stage 3 mediator chooses Dismiss claim (0): seller paid 50 ADA from the buyer account, closed: both ACCEPT",
  "s3 dismiss", tx(3, rd, before(T3), (MEDIATOR,), [pay(SELLER), M.refund()]), S[3], rd, "accept")
R(Y + ":129-130", "stage 3 dismiss with open upper bound at T3 (effective T3-1): both ACCEPT",
  "s3 dismiss open upper", tx(3, rd, M.rng(T3 - 5000, T3, True, False), (MEDIATOR,), [pay(SELLER), M.refund()]),
  S[3], rd, "accept")
R(Y + ":129-130", "stage 3 dismiss with closed upper bound at T3: both REJECT",
  "s3 dismiss at T3", tx(3, rd, M.rng(T3 - 5000, T3), (MEDIATOR,), [pay(SELLER), M.refund()]), S[3], rd, "reject")
R(Y + ":107-108", "stage 3 dismiss with only the seller token spent: both REJECT",
  "s3 dismiss wrong token", tx(3, rd, before(T3), (SELLER,), [pay(SELLER), M.refund()]), S[3], rd, "reject")
R(Y + ":109-119", "stage 3 dismiss, payout addressed to the buyer role: both REJECT",
  "s3 dismiss payout wrong role", tx(3, rd, before(T3), (MEDIATOR,), [pay(BUYER), M.refund()]), S[3], rd, "reject")
R(Y + ":109-119", "stage 3 dismiss, seller payout short by one lovelace: both REJECT",
  "s3 dismiss payout short", tx(3, rd, before(T3), (MEDIATOR,), [pay(SELLER, PRICE - 1), M.refund()]), S[3], rd, "reject")
rd = choose(MEDIATOR, CONFIRM, 1)
R(Y + ":120-128", "stage 3 mediator chooses Confirm problem (1): buyer account refunded, closed: both ACCEPT",
  "s3 confirm", tx(3, rd, before(T3), (MEDIATOR,), [pay(BUYER), M.refund()]), S[3], rd, "accept")
R(Y + ":120-128", "stage 3 mediator confirm, payout addressed to the seller role: both REJECT",
  "s3 confirm payout wrong role", tx(3, rd, before(T3), (MEDIATOR,), [pay(SELLER), M.refund()]), S[3], rd, "reject")
R(Y + ":120-128", "stage 3 mediator confirm without the minLovelace refund: both REJECT",
  "s3 confirm no refund", tx(3, rd, before(T3), (MEDIATOR,), [pay(BUYER)]), S[3], rd, "reject")
R(Y + ":129-130", "stage 3 timeout close, buyer account refunded and minLovelace refunded: both ACCEPT",
  "s3 timeout", tx(3, EMPTY, after(T3), (), [pay(BUYER), M.refund()]), S[3], EMPTY, "accept")
R(Y + ":129-130", "stage 3 timeout close refunding the seller role instead of the buyer: both REJECT",
  "s3 timeout wrong role", tx(3, EMPTY, after(T3), (), [pay(SELLER), M.refund()]), S[3], EMPTY, "reject")
rd = choose(SELLER, DISPUTE, 0)
R(Y + ":91-98", "stage 3 apply of the stage-2 Dispute problem choice (case already consumed): both REJECT",
  "s3 dispute replayed", tx(3, rd, before(T3), (SELLER,), [CONT3]), S[3], rd, "reject")

# ---- shape and purpose ----------------------------------------------------
rd = ONE(M.notify())
R(Y + ":53-69", "stage 1 apply carrying an INotify input (the contract has no notify case): both REJECT",
  "s1 notify input", tx(1, rd, before(T1), (BUYER,), [CONT2]), S[1], rd, "reject")
rd_batch = ONE(M.deposit(M.role(SELLER), M.role(BUYER), PRICE), M.choice(BUYER, ALRIGHT, 0))
R(Y + ":42-61", "stage 0 batched deposit + Everything is alright in one apply (Marlowe applies both and closes): both ACCEPT",
  "s0 batched deposit and alright", tx(0, rd_batch, before(T0), (BUYER,), [pay(SELLER), M.refund()]),
  S[0], rd_batch, "accept")
R(Y + ":36-136", "stage 0 apply with a non-list redeemer: both REJECT",
  "s0 integer redeemer", tx(0, C.i(5), before(T0), (BUYER,), [CONT1]), S[0], C.i(5), "reject")
rd = deposit()
R(Y + ":36-136", "spending with no datum: both REJECT",
  "no datum", M.ctx(S[0], rd, before(T0), [M.wallet_input((BUYER,))], [CONT1], datum_present=False),
  None, rd, "reject")
R(Y + ":36-136", "minting purpose has no spending clause: both REJECT",
  "minting purpose", M.ctx(S[0], rd, before(T0), [M.wallet_input((BUYER,))], [CONT1], purpose=MINT),
  S[0], rd, "reject")

rd = ONE(M.deposit(M.role(SELLER), M.role(BUYER), PRICE), M.choice(BUYER, REPORT, 1),
         M.choice(SELLER, DISPUTE, 0), M.choice(MEDIATOR, DISMISS, 0))
R(Y + ":42-119", "stage 0 batched deposit + Report problem + Dispute problem + Dismiss claim in one apply, closes paying the seller: both ACCEPT",
  "s0 batched full path", tx(0, rd, before(T0), (BUYER, SELLER, MEDIATOR), [pay(SELLER), M.refund()]),
  S[0], rd, "accept")
rd = ONE(M.deposit(M.role(SELLER), M.role(BUYER), PRICE), M.choice(BUYER, ALRIGHT, 0),
         M.choice(MEDIATOR, DISMISS, 0))
R(Y + ":42-61", "stage 0 batched deposit + Everything is alright + a further input after Close: both REJECT",
  "s0 batched input after close", tx(0, rd, before(T0), (BUYER, MEDIATOR), [pay(SELLER), M.refund()]),
  S[0], rd, "reject")
S1MT = _md(T1, list(_SUB) + [(M.account_role(SELLER), 50_000_000)], min_time=T1)
R(Y + ":133-134", "stage 1 timeout close lifted by the datum minTime at the timeout (fixInterval): both ACCEPT",
  "s1 timeout by minTime", M.ctx(S1MT, EMPTY, M.rng(T1 - 5000, T1 + 1000), [], [pay(SELLER), M.refund()]),
  S1MT, EMPTY, "accept")
S0MT = _md(T0, list(_SUB), min_time=T0 + 1000)
rd = deposit()
R(Y + ":135-136", "stage 0 deposit whose interval ends before the datum minTime: both REJECT",
  "s0 deposit ends before minTime", M.ctx(S0MT, rd, before(T0), [M.wallet_input((BUYER,))], [CONT1]),
  S0MT, rd, "reject")
SCLOSE = M.marlowe_data(list(_SUB), M.close_contract())
R(Y + ":36-40", "datum contract is Close, not an instance When: both REJECT",
  "close contract datum", M.ctx(SCLOSE, EMPTY, after(T0), [], [M.refund()]),
  SCLOSE, EMPTY, "reject")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
