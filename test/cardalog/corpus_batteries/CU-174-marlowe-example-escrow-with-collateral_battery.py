# PROVENANCE (lane w3f, mechanically checked against the sha-verified orig-cache ground truth r29 sha-verified orig-cache entry CU-174-marlowe-example-escrow-with-collateral):
#   unit: CU-174-marlowe-example-escrow-with-collateral
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml
#   fetched blob sha: 2eb84d75f2ecb70940555ae05915d37e69b0b070 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the pinned original is a marlowe-cli test driver. Its on-chain content is the embedded Marlowe
# contract of the Initialize op (escrow-with-collateral.yaml:34-149); the Marlowe interpreter validator that runs it is not in the file, so the
# oracle is a reading of that contract under the Marlowe reference semantics (unpinned; disclosed in the ledger row), not an execution of the
# validator. The role currency (runtime-minted, :36) and the role payout script are deployment parameters bound from the sidecar (SUB-PARAM-1):
# # (CU-174-marlowe-example-escrow-with-collateral.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (spending validator over the real MarloweData datum: strict decode of the Marlowe input list, the bounded multi-input fold with per-input When reduction, deposit and choice cases,
# validity fences, role-token spend, role payout outputs, stage continuation, minLovelace refund).
# WIRE SHAPE (verified against the pinned original; the original has no datum type, see ENCODER):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum MarloweData = Constr 0 [Params Constr 0 [rolesCurrency], State Constr 0 [accounts, choices, boundValues, minTime], Contract When Constr 3 [cases, timeout, continuation] at the five stage timeouts] (the Marlowe types fixing the datum the file's Initialize op deploys @ escrow-with-collateral.yaml:34-39) @ escrow-with-collateral.yaml:39-149
#   redeemer (Marlowe apply inputs; the driver's Prepare ops fix the input shapes input_from_party / that_deposits / into_account and for_choice_id / input_that_chooses_num): list of NormalInput (Constr 0) [IDeposit (Constr 0) [account, party, token, amount] | IChoice (Constr 1) [ChoiceId (Constr 0) [name, owner], number]] @ escrow-with-collateral.yaml:177-290
# WIRE-DATUM: Constr(tags=0;arity=3) @ escrow-with-collateral.yaml:39-149 | none @ escrow-with-collateral.yaml:39-149
# WIRE-REDEEMER: list | int @ escrow-with-collateral.yaml:177-290
#   row 1: escrow-with-collateral.yaml:40-50 (stage 0 seller deposits the 10 ADA collateral before T0, stage 1 continues: both ACCEPT)
#   row 2: escrow-with-collateral.yaml:148-149 (stage 0 deposit with closed upper bound at T0: both REJECT)
#   row 3: escrow-with-collateral.yaml:148-149 (stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT)
#   row 4: escrow-with-collateral.yaml:41-42 (stage 0 deposit with no role token spent: both REJECT)
#   row 5: escrow-with-collateral.yaml:41-42 (stage 0 deposit with only the buyer token spent: both REJECT)
#   row 6: escrow-with-collateral.yaml:43 (stage 0 deposit of 9999999 (not the collateral): both REJECT)
#   row 7: escrow-with-collateral.yaml:47-48 (stage 0 deposit into the buyer account (case wants the seller account): both REJECT)
#   row 8: escrow-with-collateral.yaml:41-42 (stage 0 deposit from the buyer party: both REJECT)
#   row 9: escrow-with-collateral.yaml:49-50 (stage 0 deposit with no continuation output: both REJECT)
#   row 10: escrow-with-collateral.yaml:49-50 (stage 0 deposit, continuation keeps the stage-0 datum: both REJECT)
#   row 11: escrow-with-collateral.yaml:37-48 (stage 0 deposit, continuation does not hold the collateral (11999999 lovelace): both REJECT)
#   row 12: escrow-with-collateral.yaml:148-149 (stage 0 timeout close, lower bound at T0, minLovelace refunded: both ACCEPT)
#   row 13: escrow-with-collateral.yaml:148-149 (stage 0 timeout close, lower bound at T0-1 (ambiguous interval): both REJECT)
#   row 14: escrow-with-collateral.yaml:148-149 (stage 0 empty apply before the timeout (useless transaction): both REJECT)
#   row 15: escrow-with-collateral.yaml:35-37 (stage 0 timeout close without the minLovelace refund to the submitter: both REJECT)
#   row 16: escrow-with-collateral.yaml:51-61 (stage 1 buyer deposits its 10 ADA collateral before T1, stage 2 continues: both ACCEPT)
#   row 17: escrow-with-collateral.yaml:146-147 (stage 1 deposit with closed upper bound at T1: both REJECT)
#   row 18: escrow-with-collateral.yaml:52-53 (stage 1 deposit with only the seller token spent: both REJECT)
#   row 19: escrow-with-collateral.yaml:58-59 (stage 1 deposit into the seller account (case wants the buyer account): both REJECT)
#   row 20: escrow-with-collateral.yaml:54 (stage 1 deposit of 9999999: both REJECT)
#   row 21: escrow-with-collateral.yaml:60-61 (stage 1 deposit with no continuation output: both REJECT)
#   row 22: escrow-with-collateral.yaml:37-59 (stage 1 deposit, continuation does not hold both collaterals (21999999 lovelace): both REJECT)
#   row 23: escrow-with-collateral.yaml:146-147 (stage 1 timeout close, seller collateral refunded and minLovelace refunded: both ACCEPT)
#   row 24: escrow-with-collateral.yaml:146-147 (stage 1 timeout close without refunding the seller collateral: both REJECT)
#   row 25: escrow-with-collateral.yaml:146-147 (stage 1 timeout close, seller refund short by one lovelace: both REJECT)
#   row 26: escrow-with-collateral.yaml:62-72 (stage 2 buyer deposits the 50 ADA price into the seller account before T2, stage 3 continues: both ACCEPT)
#   row 27: escrow-with-collateral.yaml:144-145 (stage 2 deposit with closed upper bound at T2: both REJECT)
#   row 28: escrow-with-collateral.yaml:66-67 (stage 2 deposit into the buyer account (case wants the seller account): both REJECT)
#   row 29: escrow-with-collateral.yaml:65 (stage 2 deposit of 49999999: both REJECT)
#   row 30: escrow-with-collateral.yaml:71-72 (stage 2 deposit, continuation does not hold the deposits (71999999 lovelace): both REJECT)
#   row 31: escrow-with-collateral.yaml:144-145 (stage 2 timeout close, both collaterals refunded and minLovelace refunded: both ACCEPT)
#   row 32: escrow-with-collateral.yaml:144-145 (stage 2 timeout close without refunding the buyer collateral: both REJECT)
#   row 33: escrow-with-collateral.yaml:144-145 (stage 2 timeout close paying 20 ADA to the seller and nothing to the buyer: both REJECT)
#   row 34: escrow-with-collateral.yaml:73-81 (stage 3 buyer chooses Everything is alright (0): seller 60 ADA and buyer 10 ADA paid, closed: both ACCEPT)
#   row 35: escrow-with-collateral.yaml:142-143 (stage 3 alright with closed upper bound at T3: both REJECT)
#   row 36: escrow-with-collateral.yaml:79-80 (stage 3 alright chosen by the seller (the owner is the buyer): both REJECT)
#   row 37: escrow-with-collateral.yaml:73-81 (stage 3 alright, seller payout short by one lovelace: both REJECT)
#   row 38: escrow-with-collateral.yaml:73-81 (stage 3 alright, the buyer collateral is not refunded: both REJECT)
#   row 39: escrow-with-collateral.yaml:82-99 (stage 3 buyer chooses Report problem (1): stage 4 continues: both ACCEPT)
#   row 40: escrow-with-collateral.yaml:100 (stage 3 report, continuation keeps the stage-3 datum: both REJECT)
#   row 41: escrow-with-collateral.yaml:90-99 (stage 3 report, continuation below the held balances (71999999 lovelace): both REJECT)
#   row 42: escrow-with-collateral.yaml:142-143 (stage 3 timeout close, seller 60 ADA and buyer 10 ADA refunded: both ACCEPT)
#   row 43: escrow-with-collateral.yaml:142-143 (stage 3 timeout close refunding only the seller: both REJECT)
#   row 44: escrow-with-collateral.yaml:102-110 (stage 4 seller chooses Confirm problem (1): seller 10 ADA and buyer 60 ADA paid, closed: both ACCEPT)
#   row 45: escrow-with-collateral.yaml:102-110 (stage 4 confirm with the two payouts swapped between the roles: both REJECT)
#   row 46: escrow-with-collateral.yaml:102-110 (stage 4 confirm, buyer payout short by one lovelace: both REJECT)
#   row 47: escrow-with-collateral.yaml:111-139 (stage 4 seller chooses Dispute problem (0): mediator 20 ADA and buyer 50 ADA paid, closed: both ACCEPT)
#   row 48: escrow-with-collateral.yaml:111-139 (stage 4 dispute with the mediator paid in two outputs of 10 ADA: both ACCEPT)
#   row 49: escrow-with-collateral.yaml:119-128 (stage 4 dispute, mediator payout short by one lovelace: both REJECT)
#   row 50: escrow-with-collateral.yaml:119-139 (stage 4 dispute with the collateral not taken (buyer paid 60 ADA, no mediator payout): both REJECT)
#   row 51: escrow-with-collateral.yaml:129-139 (stage 4 dispute, buyer payout short by one lovelace: both REJECT)
#   row 52: escrow-with-collateral.yaml:116-118 (stage 4 Dispute problem chosen by the buyer (the owner is the seller): both REJECT)
#   row 53: escrow-with-collateral.yaml:140-141 (stage 4 dispute with open upper bound at T4 (effective T4-1): both ACCEPT)
#   row 54: escrow-with-collateral.yaml:140-141 (stage 4 dispute with closed upper bound at T4: both REJECT)
#   row 55: escrow-with-collateral.yaml:140-141 (stage 4 timeout close, seller 10 ADA and buyer 60 ADA refunded: both ACCEPT)
#   row 56: escrow-with-collateral.yaml:140-141 (stage 4 timeout close refunding only the seller: both REJECT)
#   row 57: escrow-with-collateral.yaml:40-48 (stage 1 apply of the stage-0 seller collateral (case already consumed): both REJECT)
#   row 58: escrow-with-collateral.yaml:40-61 (stage 0 batched seller+buyer collaterals in one apply (Marlowe applies both): both ACCEPT)
#   row 59: escrow-with-collateral.yaml:34-149 (stage 0 apply with a non-list redeemer: both REJECT)
#   row 60: escrow-with-collateral.yaml:34-149 (spending with no datum: both REJECT)
#   row 61: escrow-with-collateral.yaml:34-149 (minting purpose has no spending clause: both REJECT)
#   row 62: escrow-with-collateral.yaml:40-139 (stage 0 batched seller collateral + buyer collateral + price + Report problem + Dispute problem in one apply, closes paying the mediator and the buyer: both ACCEPT)
#   row 63: escrow-with-collateral.yaml:40-81 (stage 0 batched seller collateral + buyer collateral + price + Everything is alright + a further input after Close: both REJECT)
#   row 64: escrow-with-collateral.yaml:146-147 (stage 1 timeout close lifted by the datum minTime at the timeout (fixInterval): both ACCEPT)
#   row 65: escrow-with-collateral.yaml:148-149 (stage 0 seller collateral deposit whose interval ends before the datum minTime: both REJECT)

#!/usr/bin/env python3
"""Battery CU-174-marlowe-example-escrow-with-collateral (FAITHFUL).

Oracle: the Marlowe contract embedded in the pinned marlowe-cli test
escrow-with-collateral.yaml @ 99f432d8 (Initialize source, :34-149), read
under the Marlowe reference semantics (fixInterval with the datum minTime;
before each input the open When is reduced - kept while the effective
upper validity bound is below its timeout, reduced to Close once the
effective start is at or after it, an ambiguity error when the interval
straddles it; the input must match a case of the reduced When; inputs
fold in list order, and any input after Close fails; with no input the
apply is accepted only when the timeout reduction happens; role-keyed
inputs are authorised by spending the role token; every Pay and the
Close refund of the account balances become output obligations). The
pinned file holds no validator; the verdicts are a reading of the
embedded contract, not an execution of the Marlowe validator (see the
disclosure in the ledger row).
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
UNIT = "CU-174-marlowe-example-escrow-with-collateral"
TAG = "cu174"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

SELLER, BUYER, MEDIATOR = b"SellerRoleToken", b"BuyerRoleToken", b"MediatorRoleToken"
ALRIGHT, REPORT = b"Everything is alright", b"Report problem"
CONFIRM, DISPUTE = b"Confirm problem", b"Dispute problem"
T0, T1, T2, T3, T4 = (1929587625000, 1961123625000, 1992659625000,
                      2024195625000, 2055731625000)
ONE = M.inputs
MINT = C.minting_script_info(bytes([5]) * 28)
EMPTY = ONE()
_SUB = [(M.account_addr(), 2_000_000)]
S = [
    M.marlowe_data(list(_SUB), M.when_contract(T0)),
    M.marlowe_data(list(_SUB) + [(M.account_role(SELLER), 10_000_000)], M.when_contract(T1)),
    M.marlowe_data(list(_SUB) + [(M.account_role(SELLER), 10_000_000), (M.account_role(BUYER), 10_000_000)], M.when_contract(T2)),
    M.marlowe_data(list(_SUB) + [(M.account_role(SELLER), 60_000_000), (M.account_role(BUYER), 10_000_000)], M.when_contract(T3)),
    M.marlowe_data(list(_SUB) + [(M.account_role(SELLER), 10_000_000), (M.account_role(BUYER), 60_000_000)], M.when_contract(T4)),
]
COLL, PRICE = 10_000_000, 50_000_000

rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


def before(t):
    return M.rng(t - 5000, t - 1)


def after(t):
    return M.rng(t, t + 1000)


def choose(owner, name, num):
    return ONE(M.choice(owner, name, num))


def deposit(amount, acct, party):
    return ONE(M.deposit(M.role(acct), M.role(party), amount))


def tx(stage, rd, validity, wallet=(), outs=()):
    ins = [M.wallet_input(wallet)] if wallet else []
    return M.ctx(S[stage], rd, validity, ins, list(outs))


def pay(role, amount):
    return M.payout(role, amount)


C1 = M.continuation(S[1], 12_000_000)
C2 = M.continuation(S[2], 22_000_000)
C3 = M.continuation(S[3], 72_000_000)
C4 = M.continuation(S[4], 72_000_000)
RF = M.refund()
Y = "escrow-with-collateral.yaml"

# ---- stage 0: seller collateral ------------------------------------------
rd = deposit(COLL, SELLER, SELLER)
R(Y + ":40-50", "stage 0 seller deposits the 10 ADA collateral before T0, stage 1 continues: both ACCEPT",
  "s0 deposit", tx(0, rd, before(T0), (SELLER,), [C1]), S[0], rd, "accept")
R(Y + ":148-149", "stage 0 deposit with closed upper bound at T0: both REJECT",
  "s0 deposit at T0", tx(0, rd, M.rng(T0 - 5000, T0), (SELLER,), [C1]), S[0], rd, "reject")
R(Y + ":148-149", "stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT",
  "s0 deposit open upper at T0", tx(0, rd, M.rng(T0 - 5000, T0, True, False), (SELLER,), [C1]), S[0], rd, "accept")
R(Y + ":41-42", "stage 0 deposit with no role token spent: both REJECT",
  "s0 deposit no token", tx(0, rd, before(T0), (), [C1]), S[0], rd, "reject")
R(Y + ":41-42", "stage 0 deposit with only the buyer token spent: both REJECT",
  "s0 deposit wrong token", tx(0, rd, before(T0), (BUYER,), [C1]), S[0], rd, "reject")
rd2 = deposit(COLL - 1, SELLER, SELLER)
R(Y + ":43", "stage 0 deposit of 9999999 (not the collateral): both REJECT",
  "s0 deposit short", tx(0, rd2, before(T0), (SELLER,), [C1]), S[0], rd2, "reject")
rd2 = deposit(COLL, BUYER, SELLER)
R(Y + ":47-48", "stage 0 deposit into the buyer account (case wants the seller account): both REJECT",
  "s0 deposit wrong account", tx(0, rd2, before(T0), (SELLER,), [C1]), S[0], rd2, "reject")
rd2 = deposit(COLL, SELLER, BUYER)
R(Y + ":41-42", "stage 0 deposit from the buyer party: both REJECT",
  "s0 deposit wrong party", tx(0, rd2, before(T0), (BUYER,), [C1]), S[0], rd2, "reject")
R(Y + ":49-50", "stage 0 deposit with no continuation output: both REJECT",
  "s0 no continuation", tx(0, rd, before(T0), (SELLER,), []), S[0], rd, "reject")
R(Y + ":49-50", "stage 0 deposit, continuation keeps the stage-0 datum: both REJECT",
  "s0 continuation wrong stage", tx(0, rd, before(T0), (SELLER,), [M.continuation(S[0], 12_000_000)]),
  S[0], rd, "reject")
R(Y + ":37-48", "stage 0 deposit, continuation does not hold the collateral (11999999 lovelace): both REJECT",
  "s0 continuation thin", tx(0, rd, before(T0), (SELLER,), [M.continuation(S[1], 11_999_999)]), S[0], rd, "reject")
R(Y + ":148-149", "stage 0 timeout close, lower bound at T0, minLovelace refunded: both ACCEPT",
  "s0 timeout", tx(0, EMPTY, after(T0), (), [RF]), S[0], EMPTY, "accept")
R(Y + ":148-149", "stage 0 timeout close, lower bound at T0-1 (ambiguous interval): both REJECT",
  "s0 timeout early", tx(0, EMPTY, M.rng(T0 - 1, T0 + 1000), (), [RF]), S[0], EMPTY, "reject")
R(Y + ":148-149", "stage 0 empty apply before the timeout (useless transaction): both REJECT",
  "s0 empty before timeout", tx(0, EMPTY, before(T0), (), [RF]), S[0], EMPTY, "reject")
R(Y + ":35-37", "stage 0 timeout close without the minLovelace refund to the submitter: both REJECT",
  "s0 timeout no refund", tx(0, EMPTY, after(T0), (), []), S[0], EMPTY, "reject")

# ---- stage 1: buyer collateral -------------------------------------------
rd = deposit(COLL, BUYER, BUYER)
R(Y + ":51-61", "stage 1 buyer deposits its 10 ADA collateral before T1, stage 2 continues: both ACCEPT",
  "s1 deposit", tx(1, rd, before(T1), (BUYER,), [C2]), S[1], rd, "accept")
R(Y + ":146-147", "stage 1 deposit with closed upper bound at T1: both REJECT",
  "s1 deposit at T1", tx(1, rd, M.rng(T1 - 5000, T1), (BUYER,), [C2]), S[1], rd, "reject")
R(Y + ":52-53", "stage 1 deposit with only the seller token spent: both REJECT",
  "s1 deposit wrong token", tx(1, rd, before(T1), (SELLER,), [C2]), S[1], rd, "reject")
rd2 = deposit(COLL, SELLER, BUYER)
R(Y + ":58-59", "stage 1 deposit into the seller account (case wants the buyer account): both REJECT",
  "s1 deposit wrong account", tx(1, rd2, before(T1), (BUYER,), [C2]), S[1], rd2, "reject")
rd2 = deposit(COLL - 1, BUYER, BUYER)
R(Y + ":54", "stage 1 deposit of 9999999: both REJECT",
  "s1 deposit short", tx(1, rd2, before(T1), (BUYER,), [C2]), S[1], rd2, "reject")
R(Y + ":60-61", "stage 1 deposit with no continuation output: both REJECT",
  "s1 no continuation", tx(1, rd, before(T1), (BUYER,), []), S[1], rd, "reject")
R(Y + ":37-59", "stage 1 deposit, continuation does not hold both collaterals (21999999 lovelace): both REJECT",
  "s1 continuation thin", tx(1, rd, before(T1), (BUYER,), [M.continuation(S[2], 21_999_999)]), S[1], rd, "reject")
R(Y + ":146-147", "stage 1 timeout close, seller collateral refunded and minLovelace refunded: both ACCEPT",
  "s1 timeout", tx(1, EMPTY, after(T1), (), [pay(SELLER, COLL), RF]), S[1], EMPTY, "accept")
R(Y + ":146-147", "stage 1 timeout close without refunding the seller collateral: both REJECT",
  "s1 timeout unrefunded", tx(1, EMPTY, after(T1), (), [RF]), S[1], EMPTY, "reject")
R(Y + ":146-147", "stage 1 timeout close, seller refund short by one lovelace: both REJECT",
  "s1 timeout refund short", tx(1, EMPTY, after(T1), (), [pay(SELLER, COLL - 1), RF]), S[1], EMPTY, "reject")

# ---- stage 2: buyer pays the price ---------------------------------------
rd = deposit(PRICE, SELLER, BUYER)
R(Y + ":62-72", "stage 2 buyer deposits the 50 ADA price into the seller account before T2, stage 3 continues: both ACCEPT",
  "s2 deposit", tx(2, rd, before(T2), (BUYER,), [C3]), S[2], rd, "accept")
R(Y + ":144-145", "stage 2 deposit with closed upper bound at T2: both REJECT",
  "s2 deposit at T2", tx(2, rd, M.rng(T2 - 5000, T2), (BUYER,), [C3]), S[2], rd, "reject")
rd2 = deposit(PRICE, BUYER, BUYER)
R(Y + ":66-67", "stage 2 deposit into the buyer account (case wants the seller account): both REJECT",
  "s2 deposit wrong account", tx(2, rd2, before(T2), (BUYER,), [C3]), S[2], rd2, "reject")
rd2 = deposit(PRICE - 1, SELLER, BUYER)
R(Y + ":65", "stage 2 deposit of 49999999: both REJECT",
  "s2 deposit short", tx(2, rd2, before(T2), (BUYER,), [C3]), S[2], rd2, "reject")
R(Y + ":71-72", "stage 2 deposit, continuation does not hold the deposits (71999999 lovelace): both REJECT",
  "s2 continuation thin", tx(2, rd, before(T2), (BUYER,), [M.continuation(S[3], 71_999_999)]), S[2], rd, "reject")
R(Y + ":144-145", "stage 2 timeout close, both collaterals refunded and minLovelace refunded: both ACCEPT",
  "s2 timeout", tx(2, EMPTY, after(T2), (), [pay(SELLER, COLL), pay(BUYER, COLL), RF]), S[2], EMPTY, "accept")
R(Y + ":144-145", "stage 2 timeout close without refunding the buyer collateral: both REJECT",
  "s2 timeout buyer unrefunded", tx(2, EMPTY, after(T2), (), [pay(SELLER, COLL), RF]), S[2], EMPTY, "reject")
R(Y + ":144-145", "stage 2 timeout close paying 20 ADA to the seller and nothing to the buyer: both REJECT",
  "s2 timeout wrong split", tx(2, EMPTY, after(T2), (), [pay(SELLER, 2 * COLL), RF]), S[2], EMPTY, "reject")

# ---- stage 3: the buyer reports or confirms ------------------------------
rd = choose(BUYER, ALRIGHT, 0)
OK3 = [pay(SELLER, 60_000_000), pay(BUYER, COLL), RF]
R(Y + ":73-81", "stage 3 buyer chooses Everything is alright (0): seller 60 ADA and buyer 10 ADA paid, closed: both ACCEPT",
  "s3 alright", tx(3, rd, before(T3), (BUYER,), OK3), S[3], rd, "accept")
R(Y + ":142-143", "stage 3 alright with closed upper bound at T3: both REJECT",
  "s3 alright at T3", tx(3, rd, M.rng(T3 - 5000, T3), (BUYER,), OK3), S[3], rd, "reject")
rd2 = choose(SELLER, ALRIGHT, 0)
R(Y + ":79-80", "stage 3 alright chosen by the seller (the owner is the buyer): both REJECT",
  "s3 alright wrong owner", tx(3, rd2, before(T3), (SELLER,), OK3), S[3], rd2, "reject")
R(Y + ":73-81", "stage 3 alright, seller payout short by one lovelace: both REJECT",
  "s3 alright seller short", tx(3, rd, before(T3), (BUYER,), [pay(SELLER, 59_999_999), pay(BUYER, COLL), RF]),
  S[3], rd, "reject")
R(Y + ":73-81", "stage 3 alright, the buyer collateral is not refunded: both REJECT",
  "s3 alright buyer unrefunded", tx(3, rd, before(T3), (BUYER,), [pay(SELLER, 60_000_000), RF]),
  S[3], rd, "reject")
rd = choose(BUYER, REPORT, 1)
R(Y + ":82-99", "stage 3 buyer chooses Report problem (1): stage 4 continues: both ACCEPT",
  "s3 report", tx(3, rd, before(T3), (BUYER,), [C4]), S[3], rd, "accept")
R(Y + ":100", "stage 3 report, continuation keeps the stage-3 datum: both REJECT",
  "s3 report wrong stage", tx(3, rd, before(T3), (BUYER,), [M.continuation(S[3], 72_000_000)]), S[3], rd, "reject")
R(Y + ":90-99", "stage 3 report, continuation below the held balances (71999999 lovelace): both REJECT",
  "s3 report continuation thin", tx(3, rd, before(T3), (BUYER,), [M.continuation(S[4], 71_999_999)]), S[3], rd, "reject")
R(Y + ":142-143", "stage 3 timeout close, seller 60 ADA and buyer 10 ADA refunded: both ACCEPT",
  "s3 timeout", tx(3, EMPTY, after(T3), (), OK3), S[3], EMPTY, "accept")
R(Y + ":142-143", "stage 3 timeout close refunding only the seller: both REJECT",
  "s3 timeout buyer unrefunded", tx(3, EMPTY, after(T3), (), [pay(SELLER, 60_000_000), RF]), S[3], EMPTY, "reject")

# ---- stage 4: the seller confirms or disputes ----------------------------
rd = choose(SELLER, CONFIRM, 1)
OK4 = [pay(SELLER, COLL), pay(BUYER, 60_000_000), RF]
R(Y + ":102-110", "stage 4 seller chooses Confirm problem (1): seller 10 ADA and buyer 60 ADA paid, closed: both ACCEPT",
  "s4 confirm", tx(4, rd, before(T4), (SELLER,), OK4), S[4], rd, "accept")
R(Y + ":102-110", "stage 4 confirm with the two payouts swapped between the roles: both REJECT",
  "s4 confirm swapped", tx(4, rd, before(T4), (SELLER,), [pay(SELLER, 60_000_000), pay(BUYER, COLL), RF]),
  S[4], rd, "reject")
R(Y + ":102-110", "stage 4 confirm, buyer payout short by one lovelace: both REJECT",
  "s4 confirm buyer short", tx(4, rd, before(T4), (SELLER,), [pay(SELLER, COLL), pay(BUYER, 59_999_999), RF]),
  S[4], rd, "reject")
rd = choose(SELLER, DISPUTE, 0)
OKD = [pay(MEDIATOR, 2 * COLL), pay(BUYER, PRICE), RF]
R(Y + ":111-139", "stage 4 seller chooses Dispute problem (0): mediator 20 ADA and buyer 50 ADA paid, closed: both ACCEPT",
  "s4 dispute", tx(4, rd, before(T4), (SELLER,), OKD), S[4], rd, "accept")
R(Y + ":111-139", "stage 4 dispute with the mediator paid in two outputs of 10 ADA: both ACCEPT",
  "s4 dispute split mediator",
  tx(4, rd, before(T4), (SELLER,), [pay(MEDIATOR, COLL), pay(MEDIATOR, COLL), pay(BUYER, PRICE), RF]),
  S[4], rd, "accept")
R(Y + ":119-128", "stage 4 dispute, mediator payout short by one lovelace: both REJECT",
  "s4 dispute mediator short", tx(4, rd, before(T4), (SELLER,), [pay(MEDIATOR, 19_999_999), pay(BUYER, PRICE), RF]),
  S[4], rd, "reject")
R(Y + ":119-139", "stage 4 dispute with the collateral not taken (buyer paid 60 ADA, no mediator payout): both REJECT",
  "s4 dispute no mediator", tx(4, rd, before(T4), (SELLER,), [pay(BUYER, 60_000_000), RF]), S[4], rd, "reject")
R(Y + ":129-139", "stage 4 dispute, buyer payout short by one lovelace: both REJECT",
  "s4 dispute buyer short", tx(4, rd, before(T4), (SELLER,), [pay(MEDIATOR, 2 * COLL), pay(BUYER, PRICE - 1), RF]),
  S[4], rd, "reject")
rd2 = choose(BUYER, DISPUTE, 0)
R(Y + ":116-118", "stage 4 Dispute problem chosen by the buyer (the owner is the seller): both REJECT",
  "s4 dispute wrong owner", tx(4, rd2, before(T4), (BUYER,), OKD), S[4], rd2, "reject")
R(Y + ":140-141", "stage 4 dispute with open upper bound at T4 (effective T4-1): both ACCEPT",
  "s4 dispute open upper", tx(4, rd, M.rng(T4 - 5000, T4, True, False), (SELLER,), OKD), S[4], rd, "accept")
R(Y + ":140-141", "stage 4 dispute with closed upper bound at T4: both REJECT",
  "s4 dispute at T4", tx(4, rd, M.rng(T4 - 5000, T4), (SELLER,), OKD), S[4], rd, "reject")
R(Y + ":140-141", "stage 4 timeout close, seller 10 ADA and buyer 60 ADA refunded: both ACCEPT",
  "s4 timeout", tx(4, EMPTY, after(T4), (), OK4), S[4], EMPTY, "accept")
R(Y + ":140-141", "stage 4 timeout close refunding only the seller: both REJECT",
  "s4 timeout buyer unrefunded", tx(4, EMPTY, after(T4), (), [pay(SELLER, COLL), RF]), S[4], EMPTY, "reject")

# ---- shape and purpose ----------------------------------------------------
rd = deposit(COLL, SELLER, SELLER)
R(Y + ":40-48", "stage 1 apply of the stage-0 seller collateral (case already consumed): both REJECT",
  "s1 deposit replayed", tx(1, rd, before(T1), (SELLER,), [C2]), S[1], rd, "reject")
rd_batch = ONE(M.deposit(M.role(SELLER), M.role(SELLER), COLL),
               M.deposit(M.role(BUYER), M.role(BUYER), COLL))
R(Y + ":40-61", "stage 0 batched seller+buyer collaterals in one apply (Marlowe applies both): source ACCEPTS, artifact rejects, disclosed",
  "s0 batched collaterals", M.ctx(S[0], rd_batch, before(T0), [M.wallet_input((SELLER, BUYER))], [C2]),
  S[0], rd_batch, "accept")
R(Y + ":34-149", "stage 0 apply with a non-list redeemer: both REJECT",
  "s0 integer redeemer", tx(0, C.i(5), before(T0), (SELLER,), [C1]), S[0], C.i(5), "reject")
R(Y + ":34-149", "spending with no datum: both REJECT",
  "no datum", M.ctx(S[0], rd, before(T0), [M.wallet_input((SELLER,))], [C1], datum_present=False),
  None, rd, "reject")
R(Y + ":34-149", "minting purpose has no spending clause: both REJECT",
  "minting purpose", M.ctx(S[0], rd, before(T0), [M.wallet_input((SELLER,))], [C1], purpose=MINT),
  S[0], rd, "reject")

rd = M.inputs(M.deposit(M.role(SELLER), M.role(SELLER), COLL),
             M.deposit(M.role(BUYER), M.role(BUYER), COLL),
             M.deposit(M.role(SELLER), M.role(BUYER), PRICE),
             M.choice(BUYER, REPORT, 1), M.choice(SELLER, DISPUTE, 0))
R(Y + ":40-139", "stage 0 batched seller collateral + buyer collateral + price + Report problem + Dispute problem in one apply, closes paying the mediator and the buyer: both ACCEPT",
  "s0 batched full path", tx(0, rd, before(T0), (SELLER, BUYER), [pay(MEDIATOR, 20_000_000), pay(BUYER, PRICE), M.refund()]),
  S[0], rd, "accept")
rd = M.inputs(M.deposit(M.role(SELLER), M.role(SELLER), COLL),
             M.deposit(M.role(BUYER), M.role(BUYER), COLL),
             M.deposit(M.role(SELLER), M.role(BUYER), PRICE),
             M.choice(BUYER, ALRIGHT, 0), M.choice(SELLER, CONFIRM, 1))
R(Y + ":40-81", "stage 0 batched seller collateral + buyer collateral + price + Everything is alright + a further input after Close: both REJECT",
  "s0 batched input after close", tx(0, rd, before(T0), (SELLER, BUYER), [pay(SELLER, 60_000_000), pay(BUYER, COLL), M.refund()]),
  S[0], rd, "reject")
SMT = M.marlowe_data(list(_SUB) + [(M.account_role(SELLER), COLL)], M.when_contract(T1), min_time=T1)
R(Y + ":146-147", "stage 1 timeout close lifted by the datum minTime at the timeout (fixInterval): both ACCEPT",
  "s1 timeout by minTime", M.ctx(SMT, EMPTY, M.rng(T1 - 5000, T1 + 1000), [], [pay(SELLER, COLL), M.refund()]),
  SMT, EMPTY, "accept")
SMT0 = M.marlowe_data(list(_SUB), M.when_contract(T0), min_time=T0 + 1000)
rd = deposit(COLL, SELLER, SELLER)
R(Y + ":148-149", "stage 0 seller collateral deposit whose interval ends before the datum minTime: both REJECT",
  "s0 deposit ends before minTime", M.ctx(SMT0, rd, before(T0), [M.wallet_input((SELLER,))], [C1]),
  SMT0, rd, "reject")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
