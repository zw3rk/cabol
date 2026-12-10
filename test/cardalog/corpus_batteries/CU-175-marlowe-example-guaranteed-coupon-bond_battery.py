# PROVENANCE (lane w3f, mechanically checked against the sha-verified orig-cache ground truth r29 sha-verified orig-cache entry CU-175-marlowe-example-guaranteed-coupon-bond):
#   unit: CU-175-marlowe-example-guaranteed-coupon-bond
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/coupon-bond-guaranteed.yaml
#   fetched blob sha: 84b5df6a13de29f2a04283171acb2a46eee9409b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 4ee19fab42b15681e85e2164d5d3d13c66bb9f9891ec1732403edc86eb3b05d7 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the pinned original is a marlowe-cli test driver. Its on-chain content is the embedded Marlowe
# contract of the Initialize op (coupon-bond-guaranteed.yaml:26-177); the Marlowe interpreter validator that runs it is not in the file, so the
# oracle is a reading of that contract under the Marlowe reference semantics (unpinned; disclosed in the ledger row), not an execution of the
# validator. The role currency (runtime-minted) and the role payout script are deployment parameters bound from the sidecar (SUB-PARAM-1):
# # (CU-175-marlowe-example-guaranteed-coupon-bond.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (spending validator over the real MarloweData datum: strict decode of the Marlowe input list, the bounded multi-input fold with per-input When reduction, deposit cases for the guarantee,
# principal, coupons and maturity, validity fences, role-token spend, role payout outputs, stage continuation, minLovelace refund).
# WIRE SHAPE (verified against the pinned original; the original has no datum type, see ENCODER):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum MarloweData = Constr 0 [Params Constr 0 [rolesCurrency], State Constr 0 [accounts, choices, boundValues, minTime], Contract Let Constr 4 [id, value, continuation] x2 then When Constr 3 [cases, timeout, continuation] at the five stage timeouts] (the Marlowe types fixing the datum the file's Initialize op deploys @ coupon-bond-guaranteed.yaml:26-37) @ coupon-bond-guaranteed.yaml:37-177
#   redeemer (Marlowe apply inputs; a deposit input naming account, party, token and amount authorises the guarantor, lender or borrower deposit of the guarantee, principal, coupon or maturity amount): list of NormalInput (Constr 0) [IDeposit (Constr 0) [account, party, token, amount]] @ coupon-bond-guaranteed.yaml:26-177
# WIRE-DATUM: Constr(tags=0;arity=3) @ coupon-bond-guaranteed.yaml:37-177 | none @ coupon-bond-guaranteed.yaml:37-177
# WIRE-REDEEMER: list | int @ coupon-bond-guaranteed.yaml:26-177
#   row 1: coupon-bond-guaranteed.yaml:38-54 (stage 0 guarantor deposits 62 ADA into the lender account before T0, stage 1 continues: both ACCEPT)
#   row 2: coupon-bond-guaranteed.yaml:176-177 (stage 0 deposit with closed upper bound at T0: both REJECT)
#   row 3: coupon-bond-guaranteed.yaml:176-177 (stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT)
#   row 4: coupon-bond-guaranteed.yaml:176-177 (stage 0 deposit, unbounded upper validity: both REJECT)
#   row 5: coupon-bond-guaranteed.yaml:39-40 (stage 0 deposit with no role token spent: both REJECT)
#   row 6: coupon-bond-guaranteed.yaml:39-40 (stage 0 deposit with only the lender token spent: both REJECT)
#   row 7: coupon-bond-guaranteed.yaml:41-47 (stage 0 deposit of 61999999 (Principal + 3 * Interest is 62000000): both REJECT)
#   row 8: coupon-bond-guaranteed.yaml:51-52 (stage 0 deposit into the guarantor account (case wants the lender account): both REJECT)
#   row 9: coupon-bond-guaranteed.yaml:39-40 (stage 0 deposit from the lender party: both REJECT)
#   row 10: coupon-bond-guaranteed.yaml:53-54 (stage 0 deposit with no continuation output: both REJECT)
#   row 11: coupon-bond-guaranteed.yaml:53-54 (stage 0 deposit, continuation keeps the stage-0 datum: both REJECT)
#   row 12: coupon-bond-guaranteed.yaml:29-52 (stage 0 deposit, continuation does not hold the guarantee (63999999 lovelace): both REJECT)
#   row 13: coupon-bond-guaranteed.yaml:176-177 (stage 0 timeout close, lower bound at T0, minLovelace refunded: both ACCEPT)
#   row 14: coupon-bond-guaranteed.yaml:176-177 (stage 0 timeout close, lower bound at T0-1 (ambiguous interval): both REJECT)
#   row 15: coupon-bond-guaranteed.yaml:176-177 (stage 0 empty apply before the timeout (useless transaction): both REJECT)
#   row 16: coupon-bond-guaranteed.yaml:27-29 (stage 0 timeout close without the minLovelace refund to the submitter: both REJECT)
#   row 17: coupon-bond-guaranteed.yaml:55-77 (stage 1 lender deposits the 50 ADA principal before T1, borrower paid, stage 2 continues: both ACCEPT)
#   row 18: coupon-bond-guaranteed.yaml:158-175 (stage 1 deposit with closed upper bound at T1: both REJECT)
#   row 19: coupon-bond-guaranteed.yaml:56-57 (stage 1 deposit with only the borrower token spent: both REJECT)
#   row 20: coupon-bond-guaranteed.yaml:63-64 (stage 1 deposit into the lender account (case wants the borrower account): both REJECT)
#   row 21: coupon-bond-guaranteed.yaml:58-62 (stage 1 deposit of 49999999: both REJECT)
#   row 22: coupon-bond-guaranteed.yaml:66-75 (stage 1 deposit, borrower payout short by one lovelace: both REJECT)
#   row 23: coupon-bond-guaranteed.yaml:66-75 (stage 1 deposit, payout addressed to the lender role: both REJECT)
#   row 24: coupon-bond-guaranteed.yaml:76-77 (stage 1 deposit with no continuation output: both REJECT)
#   row 25: coupon-bond-guaranteed.yaml:76-77 (stage 1 deposit, continuation keeps the stage-1 datum: both REJECT)
#   row 26: coupon-bond-guaranteed.yaml:158-175 (stage 1 timeout: the contract pays the 62 ADA guarantee to the guarantor, closed: both ACCEPT)
#   row 27: coupon-bond-guaranteed.yaml:158-175 (stage 1 timeout without the guarantor payout: both REJECT)
#   row 28: coupon-bond-guaranteed.yaml:158-175 (stage 1 timeout paying the guarantee to the lender role instead: both REJECT)
#   row 29: coupon-bond-guaranteed.yaml:158-175 (stage 1 timeout, guarantor payout short by one lovelace: both REJECT)
#   row 30: coupon-bond-guaranteed.yaml:158-175 (stage 1 empty apply before the timeout: both REJECT)
#   row 31: coupon-bond-guaranteed.yaml:78-100 (stage 2 borrower deposits the 4 ADA coupon before its timeout, guarantor paid, stage 3 continues: both ACCEPT)
#   row 32: coupon-bond-guaranteed.yaml:156-157 (stage 2 coupon with closed upper bound at its timeout: both REJECT)
#   row 33: coupon-bond-guaranteed.yaml:78-100 (stage 2 coupon with only the lender token spent: both REJECT)
#   row 34: coupon-bond-guaranteed.yaml:78-100 (stage 2 coupon of 3999999: both REJECT)
#   row 35: coupon-bond-guaranteed.yaml:78-100 (stage 2 coupon, guarantor payout short by one lovelace: both REJECT)
#   row 36: coupon-bond-guaranteed.yaml:78-100 (stage 2 coupon paid to the lender role instead of the guarantor: both REJECT)
#   row 37: coupon-bond-guaranteed.yaml:78-100 (stage 2 coupon, continuation keeps the current stage datum: both REJECT)
#   row 38: coupon-bond-guaranteed.yaml:156-157 (stage 2 timeout close, the lender account (62 ADA) refunded to the lender: both ACCEPT)
#   row 39: coupon-bond-guaranteed.yaml:156-157 (stage 2 timeout close refunding the guarantor instead of the lender: both REJECT)
#   row 40: coupon-bond-guaranteed.yaml:101-123 (stage 3 borrower deposits the 4 ADA coupon before its timeout, guarantor paid, stage 4 continues: both ACCEPT)
#   row 41: coupon-bond-guaranteed.yaml:154-155 (stage 3 coupon with closed upper bound at its timeout: both REJECT)
#   row 42: coupon-bond-guaranteed.yaml:101-123 (stage 3 coupon with only the lender token spent: both REJECT)
#   row 43: coupon-bond-guaranteed.yaml:101-123 (stage 3 coupon of 3999999: both REJECT)
#   row 44: coupon-bond-guaranteed.yaml:101-123 (stage 3 coupon, guarantor payout short by one lovelace: both REJECT)
#   row 45: coupon-bond-guaranteed.yaml:101-123 (stage 3 coupon paid to the lender role instead of the guarantor: both REJECT)
#   row 46: coupon-bond-guaranteed.yaml:101-123 (stage 3 coupon, continuation keeps the current stage datum: both REJECT)
#   row 47: coupon-bond-guaranteed.yaml:154-155 (stage 3 timeout close, the lender account (62 ADA) refunded to the lender: both ACCEPT)
#   row 48: coupon-bond-guaranteed.yaml:154-155 (stage 3 timeout close refunding the guarantor instead of the lender: both REJECT)
#   row 49: coupon-bond-guaranteed.yaml:124-151 (stage 4 borrower deposits the 54 ADA maturity amount, guarantor 54 ADA and lender 62 ADA paid, closed: both ACCEPT)
#   row 50: coupon-bond-guaranteed.yaml:152-153 (stage 4 maturity with closed upper bound at T4: both REJECT)
#   row 51: coupon-bond-guaranteed.yaml:127-131 (stage 4 deposit of the principal only (interest missing): both REJECT)
#   row 52: coupon-bond-guaranteed.yaml:138-150 (stage 4 maturity, guarantor payout short by one lovelace: both REJECT)
#   row 53: coupon-bond-guaranteed.yaml:151 (stage 4 maturity, the lender account refund is missing: both REJECT)
#   row 54: coupon-bond-guaranteed.yaml:151 (stage 4 maturity without the minLovelace refund on close: both REJECT)
#   row 55: coupon-bond-guaranteed.yaml:152-153 (stage 4 timeout close, the lender account (62 ADA) refunded to the lender: both ACCEPT)
#   row 56: coupon-bond-guaranteed.yaml:152-153 (stage 4 timeout close refunding the guarantor instead of the lender: both REJECT)
#   row 57: coupon-bond-guaranteed.yaml:55-64 (stage 0 apply of the stage-1 lender deposit (case not yet reachable): both REJECT)
#   row 58: coupon-bond-guaranteed.yaml:38-77 (stage 0 batched guarantee + principal deposits in one apply (Marlowe applies both): both ACCEPT)
#   row 59: coupon-bond-guaranteed.yaml:26-177 (stage 0 apply with a non-list redeemer: both REJECT)
#   row 60: coupon-bond-guaranteed.yaml:26-177 (spending with no datum: both REJECT)
#   row 61: coupon-bond-guaranteed.yaml:26-177 (minting purpose has no spending clause: both REJECT)
#   row 62: coupon-bond-guaranteed.yaml:38-151 (stage 0 batched guarantee + principal + coupon + coupon + maturity deposits in one apply, closes paying the guarantor and refunding the lender account: both ACCEPT)
#   row 63: coupon-bond-guaranteed.yaml:32-52 (creation datum still carrying the two Lets, guarantee deposit, stage 1 continues: both ACCEPT)
#   row 64: coupon-bond-guaranteed.yaml:32-37 (creation datum still carrying the two Lets, empty apply reduces the Lets, stage 0 continues: both ACCEPT)

#!/usr/bin/env python3
"""Battery CU-175-marlowe-example-guaranteed-coupon-bond (FAITHFUL).

Oracle: the Marlowe contract embedded in the pinned marlowe-cli test
coupon-bond-guaranteed.yaml @ 99f432d8 (Initialize source, :26-177), read
under the Marlowe reference semantics (fixInterval with the datum minTime;
before each input the open When is reduced - kept while the effective
upper validity bound is below its timeout, reduced to its continuation
once the effective start is at or after it, an ambiguity error when the
interval straddles it; the input must match the deposit case of the
reduced When; inputs fold in list order, and any input after Close
fails; with no input the apply is accepted only when a timeout (or the
creation Lets) reduction happens; role-keyed inputs are authorised by
spending the role token; every Pay and the Close refund of the account
balances become output obligations). The pinned file holds no validator;
the verdicts are a reading of the embedded contract, not an execution of
the Marlowe validator (see the disclosure in the ledger row).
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
UNIT = "CU-175-marlowe-example-guaranteed-coupon-bond"
TAG = "cu175"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

LENDER, BORROWER, GUARANTOR = b"LenderRoleToken", b"BorrowerRoleToken", b"GuarantorRoleToken"
T0, T1, T2, T3, T4 = (1929587625000, 1961123625000, 1992659625000,
                      2024195625000, 2055731625000)
ONE = M.inputs
MINT = C.minting_script_info(bytes([5]) * 28)
EMPTY = ONE()
_SUB = [(M.account_addr(), 2_000_000)]
S = [M.marlowe_data(list(_SUB), M.when_contract(T0))] + [
    M.marlowe_data(list(_SUB) + [(M.account_role(LENDER), 62_000_000)], M.when_contract(t))
    for t in (T1, T2, T3, T4)]
SLET = M.marlowe_data(list(_SUB), M.let_contract(
    b"Principal", C.i(50_000_000),
    M.let_contract(b"Interest", C.i(4_000_000), M.when_contract(T0))))
GUAR, PRINC, COUPON, MATURITY = 62_000_000, 50_000_000, 4_000_000, 54_000_000

rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


def before(t):
    return M.rng(t - 5000, t - 1)


def after(t):
    return M.rng(t, t + 1000)


def deposit(amount, acct, party):
    return ONE(M.deposit(M.role(acct), M.role(party), amount))


def tx(stage, rd, validity, wallet=(), outs=()):
    ins = [M.wallet_input(wallet)] if wallet else []
    return M.ctx(S[stage], rd, validity, ins, list(outs))


def pay(role, amount):
    return M.payout(role, amount)


CN = [M.continuation(S[i], 64_000_000) for i in range(5)]
RF = M.refund()
Y = "coupon-bond-guaranteed.yaml"

# ---- stage 0: the guarantor deposits the guarantee -----------------------
rd = deposit(GUAR, LENDER, GUARANTOR)
R(Y + ":38-54", "stage 0 guarantor deposits 62 ADA into the lender account before T0, stage 1 continues: both ACCEPT",
  "s0 deposit", tx(0, rd, before(T0), (GUARANTOR,), [CN[1]]), S[0], rd, "accept")
R(Y + ":176-177", "stage 0 deposit with closed upper bound at T0: both REJECT",
  "s0 deposit at T0", tx(0, rd, M.rng(T0 - 5000, T0), (GUARANTOR,), [CN[1]]), S[0], rd, "reject")
R(Y + ":176-177", "stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT",
  "s0 deposit open upper at T0", tx(0, rd, M.rng(T0 - 5000, T0, True, False), (GUARANTOR,), [CN[1]]),
  S[0], rd, "accept")
R(Y + ":176-177", "stage 0 deposit, unbounded upper validity: both REJECT",
  "s0 deposit unbounded upper", tx(0, rd, M.rng(T0 - 5000, None), (GUARANTOR,), [CN[1]]), S[0], rd, "reject")
R(Y + ":39-40", "stage 0 deposit with no role token spent: both REJECT",
  "s0 deposit no token", tx(0, rd, before(T0), (), [CN[1]]), S[0], rd, "reject")
R(Y + ":39-40", "stage 0 deposit with only the lender token spent: both REJECT",
  "s0 deposit wrong token", tx(0, rd, before(T0), (LENDER,), [CN[1]]), S[0], rd, "reject")
rd2 = deposit(GUAR - 1, LENDER, GUARANTOR)
R(Y + ":41-47", "stage 0 deposit of 61999999 (Principal + 3 * Interest is 62000000): both REJECT",
  "s0 deposit short", tx(0, rd2, before(T0), (GUARANTOR,), [CN[1]]), S[0], rd2, "reject")
rd2 = deposit(GUAR, GUARANTOR, GUARANTOR)
R(Y + ":51-52", "stage 0 deposit into the guarantor account (case wants the lender account): both REJECT",
  "s0 deposit wrong account", tx(0, rd2, before(T0), (GUARANTOR,), [CN[1]]), S[0], rd2, "reject")
rd2 = deposit(GUAR, LENDER, LENDER)
R(Y + ":39-40", "stage 0 deposit from the lender party: both REJECT",
  "s0 deposit wrong party", tx(0, rd2, before(T0), (LENDER,), [CN[1]]), S[0], rd2, "reject")
R(Y + ":53-54", "stage 0 deposit with no continuation output: both REJECT",
  "s0 no continuation", tx(0, rd, before(T0), (GUARANTOR,), []), S[0], rd, "reject")
R(Y + ":53-54", "stage 0 deposit, continuation keeps the stage-0 datum: both REJECT",
  "s0 continuation wrong stage", tx(0, rd, before(T0), (GUARANTOR,), [CN[0]]), S[0], rd, "reject")
R(Y + ":29-52", "stage 0 deposit, continuation does not hold the guarantee (63999999 lovelace): both REJECT",
  "s0 continuation thin",
  tx(0, rd, before(T0), (GUARANTOR,), [M.continuation(S[1], 63_999_999)]), S[0], rd, "reject")
R(Y + ":176-177", "stage 0 timeout close, lower bound at T0, minLovelace refunded: both ACCEPT",
  "s0 timeout", tx(0, EMPTY, after(T0), (), [RF]), S[0], EMPTY, "accept")
R(Y + ":176-177", "stage 0 timeout close, lower bound at T0-1 (ambiguous interval): both REJECT",
  "s0 timeout early", tx(0, EMPTY, M.rng(T0 - 1, T0 + 1000), (), [RF]), S[0], EMPTY, "reject")
R(Y + ":176-177", "stage 0 empty apply before the timeout (useless transaction): both REJECT",
  "s0 empty before timeout", tx(0, EMPTY, before(T0), (), [RF]), S[0], EMPTY, "reject")
R(Y + ":27-29", "stage 0 timeout close without the minLovelace refund to the submitter: both REJECT",
  "s0 timeout no refund", tx(0, EMPTY, after(T0), (), []), S[0], EMPTY, "reject")

# ---- stage 1: the lender funds the borrower ------------------------------
rd = deposit(PRINC, BORROWER, LENDER)
OUT1 = [pay(BORROWER, PRINC), CN[2]]
R(Y + ":55-77", "stage 1 lender deposits the 50 ADA principal before T1, borrower paid, stage 2 continues: both ACCEPT",
  "s1 deposit", tx(1, rd, before(T1), (LENDER,), OUT1), S[1], rd, "accept")
R(Y + ":158-175", "stage 1 deposit with closed upper bound at T1: both REJECT",
  "s1 deposit at T1", tx(1, rd, M.rng(T1 - 5000, T1), (LENDER,), OUT1), S[1], rd, "reject")
R(Y + ":56-57", "stage 1 deposit with only the borrower token spent: both REJECT",
  "s1 deposit wrong token", tx(1, rd, before(T1), (BORROWER,), OUT1), S[1], rd, "reject")
rd2 = deposit(PRINC, LENDER, LENDER)
R(Y + ":63-64", "stage 1 deposit into the lender account (case wants the borrower account): both REJECT",
  "s1 deposit wrong account", tx(1, rd2, before(T1), (LENDER,), OUT1), S[1], rd2, "reject")
rd2 = deposit(PRINC - 1, BORROWER, LENDER)
R(Y + ":58-62", "stage 1 deposit of 49999999: both REJECT",
  "s1 deposit short", tx(1, rd2, before(T1), (LENDER,), OUT1), S[1], rd2, "reject")
R(Y + ":66-75", "stage 1 deposit, borrower payout short by one lovelace: both REJECT",
  "s1 payout short", tx(1, rd, before(T1), (LENDER,), [pay(BORROWER, PRINC - 1), CN[2]]), S[1], rd, "reject")
R(Y + ":66-75", "stage 1 deposit, payout addressed to the lender role: both REJECT",
  "s1 payout wrong role", tx(1, rd, before(T1), (LENDER,), [pay(LENDER, PRINC), CN[2]]), S[1], rd, "reject")
R(Y + ":76-77", "stage 1 deposit with no continuation output: both REJECT",
  "s1 no continuation", tx(1, rd, before(T1), (LENDER,), [pay(BORROWER, PRINC)]), S[1], rd, "reject")
R(Y + ":76-77", "stage 1 deposit, continuation keeps the stage-1 datum: both REJECT",
  "s1 continuation wrong stage", tx(1, rd, before(T1), (LENDER,), [pay(BORROWER, PRINC), CN[1]]),
  S[1], rd, "reject")
R(Y + ":158-175", "stage 1 timeout: the contract pays the 62 ADA guarantee to the guarantor, closed: both ACCEPT",
  "s1 timeout", tx(1, EMPTY, after(T1), (), [pay(GUARANTOR, GUAR), RF]), S[1], EMPTY, "accept")
R(Y + ":158-175", "stage 1 timeout without the guarantor payout: both REJECT",
  "s1 timeout unpaid", tx(1, EMPTY, after(T1), (), [RF]), S[1], EMPTY, "reject")
R(Y + ":158-175", "stage 1 timeout paying the guarantee to the lender role instead: both REJECT",
  "s1 timeout wrong role", tx(1, EMPTY, after(T1), (), [pay(LENDER, GUAR), RF]), S[1], EMPTY, "reject")
R(Y + ":158-175", "stage 1 timeout, guarantor payout short by one lovelace: both REJECT",
  "s1 timeout short", tx(1, EMPTY, after(T1), (), [pay(GUARANTOR, GUAR - 1), RF]), S[1], EMPTY, "reject")
R(Y + ":158-175", "stage 1 empty apply before the timeout: both REJECT",
  "s1 empty before timeout", tx(1, EMPTY, before(T1), (), [pay(GUARANTOR, GUAR), RF]), S[1], EMPTY, "reject")

# ---- stages 2 and 3: the coupons -----------------------------------------
for stage, lo_line, tmo_t, tmo_line, nxt in ((2, "78-100", T2, "156-157", 3), (3, "101-123", T3, "154-155", 4)):
    rd = deposit(COUPON, LENDER, BORROWER)
    out = [pay(GUARANTOR, COUPON), CN[nxt]]
    R(Y + ":" + lo_line, "stage %d borrower deposits the 4 ADA coupon before its timeout, guarantor paid, stage %d continues: both ACCEPT" % (stage, nxt),
      "s%d coupon" % stage, tx(stage, rd, before(tmo_t), (BORROWER,), out), S[stage], rd, "accept")
    R(Y + ":" + tmo_line, "stage %d coupon with closed upper bound at its timeout: both REJECT" % stage,
      "s%d coupon at timeout" % stage, tx(stage, rd, M.rng(tmo_t - 5000, tmo_t), (BORROWER,), out),
      S[stage], rd, "reject")
    R(Y + ":" + lo_line, "stage %d coupon with only the lender token spent: both REJECT" % stage,
      "s%d coupon wrong token" % stage, tx(stage, rd, before(tmo_t), (LENDER,), out), S[stage], rd, "reject")
    rd2 = deposit(COUPON - 1, LENDER, BORROWER)
    R(Y + ":" + lo_line, "stage %d coupon of 3999999: both REJECT" % stage,
      "s%d coupon short" % stage, tx(stage, rd2, before(tmo_t), (BORROWER,), out), S[stage], rd2, "reject")
    R(Y + ":" + lo_line, "stage %d coupon, guarantor payout short by one lovelace: both REJECT" % stage,
      "s%d payout short" % stage, tx(stage, rd, before(tmo_t), (BORROWER,), [pay(GUARANTOR, COUPON - 1), CN[nxt]]),
      S[stage], rd, "reject")
    R(Y + ":" + lo_line, "stage %d coupon paid to the lender role instead of the guarantor: both REJECT" % stage,
      "s%d payout wrong role" % stage, tx(stage, rd, before(tmo_t), (BORROWER,), [pay(LENDER, COUPON), CN[nxt]]),
      S[stage], rd, "reject")
    R(Y + ":" + lo_line, "stage %d coupon, continuation keeps the current stage datum: both REJECT" % stage,
      "s%d continuation wrong stage" % stage,
      tx(stage, rd, before(tmo_t), (BORROWER,), [pay(GUARANTOR, COUPON), CN[stage]]), S[stage], rd, "reject")
    R(Y + ":" + tmo_line, "stage %d timeout close, the lender account (62 ADA) refunded to the lender: both ACCEPT" % stage,
      "s%d timeout" % stage, tx(stage, EMPTY, after(tmo_t), (), [pay(LENDER, GUAR), RF]), S[stage], EMPTY, "accept")
    R(Y + ":" + tmo_line, "stage %d timeout close refunding the guarantor instead of the lender: both REJECT" % stage,
      "s%d timeout wrong role" % stage, tx(stage, EMPTY, after(tmo_t), (), [pay(GUARANTOR, GUAR), RF]),
      S[stage], EMPTY, "reject")

# ---- stage 4: maturity ----------------------------------------------------
rd = deposit(MATURITY, LENDER, BORROWER)
OUT4 = [pay(GUARANTOR, MATURITY), pay(LENDER, GUAR), RF]
R(Y + ":124-151", "stage 4 borrower deposits the 54 ADA maturity amount, guarantor 54 ADA and lender 62 ADA paid, closed: both ACCEPT",
  "s4 maturity", tx(4, rd, before(T4), (BORROWER,), OUT4), S[4], rd, "accept")
R(Y + ":152-153", "stage 4 maturity with closed upper bound at T4: both REJECT",
  "s4 maturity at T4", tx(4, rd, M.rng(T4 - 5000, T4), (BORROWER,), OUT4), S[4], rd, "reject")
rd2 = deposit(PRINC, LENDER, BORROWER)
R(Y + ":127-131", "stage 4 deposit of the principal only (interest missing): both REJECT",
  "s4 maturity principal only", tx(4, rd2, before(T4), (BORROWER,), OUT4), S[4], rd2, "reject")
R(Y + ":138-150", "stage 4 maturity, guarantor payout short by one lovelace: both REJECT",
  "s4 maturity guarantor short", tx(4, rd, before(T4), (BORROWER,), [pay(GUARANTOR, MATURITY - 1), pay(LENDER, GUAR), RF]),
  S[4], rd, "reject")
R(Y + ":151", "stage 4 maturity, the lender account refund is missing: both REJECT",
  "s4 maturity lender unrefunded", tx(4, rd, before(T4), (BORROWER,), [pay(GUARANTOR, MATURITY), RF]),
  S[4], rd, "reject")
R(Y + ":151", "stage 4 maturity without the minLovelace refund on close: both REJECT",
  "s4 maturity no refund", tx(4, rd, before(T4), (BORROWER,), [pay(GUARANTOR, MATURITY), pay(LENDER, GUAR)]),
  S[4], rd, "reject")
R(Y + ":152-153", "stage 4 timeout close, the lender account (62 ADA) refunded to the lender: both ACCEPT",
  "s4 timeout", tx(4, EMPTY, after(T4), (), [pay(LENDER, GUAR), RF]), S[4], EMPTY, "accept")
R(Y + ":152-153", "stage 4 timeout close refunding the guarantor instead of the lender: both REJECT",
  "s4 timeout wrong role", tx(4, EMPTY, after(T4), (), [pay(GUARANTOR, GUAR), RF]), S[4], EMPTY, "reject")

# ---- shape and purpose ----------------------------------------------------
rd = deposit(GUAR, LENDER, GUARANTOR)
rd_old = deposit(PRINC, BORROWER, LENDER)
R(Y + ":55-64", "stage 0 apply of the stage-1 lender deposit (case not yet reachable): both REJECT",
  "s0 stage-1 deposit early", tx(0, rd_old, before(T0), (LENDER,), OUT1), S[0], rd_old, "reject")
rd_batch = ONE(M.deposit(M.role(LENDER), M.role(GUARANTOR), GUAR),
               M.deposit(M.role(BORROWER), M.role(LENDER), PRINC))
R(Y + ":38-77", "stage 0 batched guarantee + principal deposits in one apply (Marlowe applies both): source ACCEPTS, artifact rejects, disclosed",
  "s0 batched deposits",
  M.ctx(S[0], rd_batch, before(T0), [M.wallet_input((GUARANTOR, LENDER))], [pay(BORROWER, PRINC), CN[2]]),
  S[0], rd_batch, "accept")
R(Y + ":26-177", "stage 0 apply with a non-list redeemer: both REJECT",
  "s0 integer redeemer", tx(0, C.i(5), before(T0), (GUARANTOR,), [CN[1]]), S[0], C.i(5), "reject")
R(Y + ":26-177", "spending with no datum: both REJECT",
  "no datum", M.ctx(S[0], rd, before(T0), [M.wallet_input((GUARANTOR,))], [CN[1]], datum_present=False),
  None, rd, "reject")
R(Y + ":26-177", "minting purpose has no spending clause: both REJECT",
  "minting purpose", M.ctx(S[0], rd, before(T0), [M.wallet_input((GUARANTOR,))], [CN[1]], purpose=MINT),
  S[0], rd, "reject")

rd = M.inputs(M.deposit(M.role(LENDER), M.role(GUARANTOR), GUAR),
             M.deposit(M.role(BORROWER), M.role(LENDER), PRINC),
             M.deposit(M.role(LENDER), M.role(BORROWER), COUPON),
             M.deposit(M.role(LENDER), M.role(BORROWER), COUPON),
             M.deposit(M.role(LENDER), M.role(BORROWER), MATURITY))
R(Y + ":38-151", "stage 0 batched guarantee + principal + coupon + coupon + maturity deposits in one apply, closes paying the guarantor and refunding the lender account: both ACCEPT",
  "s0 batched full path", tx(0, rd, before(T0), (GUARANTOR, LENDER, BORROWER),
                            [pay(BORROWER, PRINC), pay(GUARANTOR, COUPON), pay(GUARANTOR, COUPON),
                             pay(GUARANTOR, MATURITY), pay(LENDER, GUAR), RF]),
  S[0], rd, "accept")
rd = deposit(GUAR, LENDER, GUARANTOR)
R(Y + ":32-52", "creation datum still carrying the two Lets, guarantee deposit, stage 1 continues: both ACCEPT",
  "s0 let datum deposit", M.ctx(SLET, rd, before(T0), [M.wallet_input((GUARANTOR,))], [CN[1]]),
  SLET, rd, "accept")
R(Y + ":32-37", "creation datum still carrying the two Lets, empty apply reduces the Lets, stage 0 continues: both ACCEPT",
  "s0 let datum empty", M.ctx(SLET, EMPTY, before(T0), [], [M.continuation(S[0], 2_000_000)]),
  SLET, EMPTY, "accept")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
