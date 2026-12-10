# PROVENANCE (lane w3f, mechanically checked against the sha-verified orig-cache ground truth r29 sha-verified orig-cache entry CU-183-marlowe-example-zero-coupon-bond-variant):
#   unit: CU-183-marlowe-example-zero-coupon-bond-variant
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml
#   fetched blob sha: 39ef502950f8e610de90a25213a4990c88c2c93c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the pinned original is a marlowe-cli test driver. Its on-chain content is the embedded Marlowe
# contract of the Initialize op (zero-coupon-bond-delayed-timeout.yaml:31-87); the Marlowe interpreter validator that runs it is not in the file,
# so the oracle is a reading of that contract under the Marlowe reference semantics (unpinned; disclosed in the ledger row), not an execution of
# the validator. The role currency (runtime-minted, :33) and the role payout script are deployment parameters bound from the sidecar (SUB-PARAM-1):
# # (CU-183-marlowe-example-zero-coupon-bond-variant.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (real MarloweData spending validator: strict decode of MarloweData and the Marlowe input list, a
# bounded fold over the inputs with reduce-before-apply semantics, validity/minTime fences against the datum timeout, role-token spend,
# role payout outputs, stage continuation, minLovelace refund).
# WIRE SHAPE (verified against the pinned original; the original has no datum type, see ENCODER):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum (real MarloweData; the file has no datum type, the tags are the Marlowe types': both timeouts are relative: 240 so one resolved POSIX timeout rides both When terms, the stage is the continuation head Pay vs Close): Constr 0 [params Constr 0 [rolesCurrency], state Constr 0 [accounts, choices, bound, minTime], contract When Constr 3 [cases, timeout, continuation] | Close Constr 0] @ zero-coupon-bond-delayed-timeout.yaml:36-87
#   redeemer (Marlowe apply inputs; the driver's Prepare ops fix the input shape input_from_party / that_deposits / of_token / into_account): list of NormalInput (Constr 0) [IDeposit (Constr 0) [account, party, token, amount]] @ zero-coupon-bond-delayed-timeout.yaml:109-118
# WIRE-DATUM: Constr(tags=0|3;arity=3) @ zero-coupon-bond-delayed-timeout.yaml:36-87 | none @ zero-coupon-bond-delayed-timeout.yaml:36-87
# WIRE-REDEEMER: list | int @ zero-coupon-bond-delayed-timeout.yaml:109-118
#   row 1: zero-coupon-bond-delayed-timeout.yaml:37-57 (stage 0 lender deposit 50 ADA before the timeout, borrower paid, stage 1 continues: both ACCEPT)
#   row 2: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 deposit with closed upper bound at the timeout: both REJECT)
#   row 3: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 deposit with open upper bound at the timeout (effective T-1): both ACCEPT)
#   row 4: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 deposit with open upper bound at T+1 (effective T): both REJECT)
#   row 5: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 deposit, unbounded upper validity: both REJECT)
#   row 6: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 deposit, unbounded lower validity: both REJECT)
#   row 7: zero-coupon-bond-delayed-timeout.yaml:38-39 (stage 0 deposit with no role token spent: both REJECT)
#   row 8: zero-coupon-bond-delayed-timeout.yaml:38-39 (stage 0 deposit with only the borrower token spent: both REJECT)
#   row 9: zero-coupon-bond-delayed-timeout.yaml:38-39 (stage 0 deposit with the role token under another currency: both REJECT)
#   row 10: zero-coupon-bond-delayed-timeout.yaml:40 (stage 0 deposit of 49999999 (not the contract amount): both REJECT)
#   row 11: zero-coupon-bond-delayed-timeout.yaml:40 (stage 0 deposit of 50000001 (not the contract amount): both REJECT)
#   row 12: zero-coupon-bond-delayed-timeout.yaml:44-45 (stage 0 deposit into the borrower account (case wants the lender account): both REJECT)
#   row 13: zero-coupon-bond-delayed-timeout.yaml:38-39 (stage 0 deposit from the borrower party: both REJECT)
#   row 14: zero-coupon-bond-delayed-timeout.yaml:41-43 (stage 0 deposit of a non-ADA token: both REJECT)
#   row 15: zero-coupon-bond-delayed-timeout.yaml:47-55 (stage 0 deposit, borrower payout short by one lovelace: both REJECT)
#   row 16: zero-coupon-bond-delayed-timeout.yaml:47-55 (stage 0 deposit, payout addressed to the lender role: both REJECT)
#   row 17: zero-coupon-bond-delayed-timeout.yaml:47-55 (stage 0 deposit, payout at a script other than the role payout script: both REJECT)
#   row 18: zero-coupon-bond-delayed-timeout.yaml:47-55 (stage 0 deposit, payout datum names another currency: both REJECT)
#   row 19: zero-coupon-bond-delayed-timeout.yaml:56-57 (stage 0 deposit with no continuation output: both REJECT)
#   row 20: zero-coupon-bond-delayed-timeout.yaml:56-57 (stage 0 deposit, continuation keeps the stage-0 datum: both REJECT)
#   row 21: zero-coupon-bond-delayed-timeout.yaml:82-87 (stage 0 deposit, continuation carries a different timeout: both REJECT)
#   row 22: zero-coupon-bond-delayed-timeout.yaml:32 (stage 0 deposit, continuation below the 2000000 minLovelace account: both REJECT)
#   row 23: zero-coupon-bond-delayed-timeout.yaml:37-81 (stage 0 batched lender+borrower deposits in one apply (Marlowe applies both): both ACCEPT)
#   row 24: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 timeout close, lower bound at the timeout, refund paid: both ACCEPT)
#   row 25: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 timeout close, open lower bound at T-1 (effective T): both ACCEPT)
#   row 26: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 timeout close, lower bound at T-1 (ambiguous interval): both REJECT)
#   row 27: zero-coupon-bond-delayed-timeout.yaml:162-171 (stage 0 empty apply before the timeout (the driver's ShouldFail close): both REJECT)
#   row 28: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 timeout close carrying a deposit input (case gone after the timeout): both REJECT)
#   row 29: zero-coupon-bond-delayed-timeout.yaml:32-34 (stage 0 timeout close without the minLovelace refund to the submitter: both REJECT)
#   row 30: zero-coupon-bond-delayed-timeout.yaml:32-34 (stage 0 timeout close, refund 1999999 to the submitter: both REJECT)
#   row 31: zero-coupon-bond-delayed-timeout.yaml:32-34 (stage 0 timeout close, refund paid to another pubkey: both REJECT)
#   row 32: zero-coupon-bond-delayed-timeout.yaml:58-81 (stage 1 borrower deposit 53 ADA before the timeout, lender paid, closed: both ACCEPT)
#   row 33: zero-coupon-bond-delayed-timeout.yaml:82-84 (stage 1 deposit with closed upper bound at the timeout: both REJECT)
#   row 34: zero-coupon-bond-delayed-timeout.yaml:58-60 (stage 1 deposit with only the lender token spent: both REJECT)
#   row 35: zero-coupon-bond-delayed-timeout.yaml:61-63 (stage 1 deposit of the principal 50000000 only (interest missing): both REJECT)
#   row 36: zero-coupon-bond-delayed-timeout.yaml:61-63 (stage 1 deposit of 53000001: both REJECT)
#   row 37: zero-coupon-bond-delayed-timeout.yaml:67-68 (stage 1 deposit into the lender account (case wants the borrower account): both REJECT)
#   row 38: zero-coupon-bond-delayed-timeout.yaml:37-45 (stage 1 apply of the stage-0 lender deposit (case already consumed): both REJECT)
#   row 39: zero-coupon-bond-delayed-timeout.yaml:70-80 (stage 1 deposit, lender payout short by one lovelace: both REJECT)
#   row 40: zero-coupon-bond-delayed-timeout.yaml:70-80 (stage 1 deposit, payout addressed to the borrower role: both REJECT)
#   row 41: zero-coupon-bond-delayed-timeout.yaml:81 (stage 1 deposit without the minLovelace refund on close: both REJECT)
#   row 42: zero-coupon-bond-delayed-timeout.yaml:175-186 (stage 1 timeout close after the repayment window, refund paid: both ACCEPT)
#   row 43: zero-coupon-bond-delayed-timeout.yaml:162-171 (stage 1 empty apply before the timeout (the driver's ShouldFail close): both REJECT)
#   row 44: zero-coupon-bond-delayed-timeout.yaml:175-186 (stage 1 timeout close without the minLovelace refund: both REJECT)
#   row 45: zero-coupon-bond-delayed-timeout.yaml:37-45 (stage 0 apply carrying an IChoice input (the contract has no choice case): both REJECT)
#   row 46: zero-coupon-bond-delayed-timeout.yaml:37-45 (stage 0 apply with a non-list redeemer: both REJECT)
#   row 47: zero-coupon-bond-delayed-timeout.yaml:36-87 (spending with no datum: both REJECT)
#   row 48: zero-coupon-bond-delayed-timeout.yaml:36-87 (minting purpose has no spending clause: both REJECT)
#   row 49: zero-coupon-bond-delayed-timeout.yaml:37-81 (stage 0 batched deposits in reverse order (borrower case first: no match): both REJECT)
#   row 50: zero-coupon-bond-delayed-timeout.yaml:37-81 (stage 0 batched deposits with only the lender token spent: both REJECT)
#   row 51: zero-coupon-bond-delayed-timeout.yaml:47-55 (stage 0 batched deposits, borrower payout missing: both REJECT)
#   row 52: zero-coupon-bond-delayed-timeout.yaml:81 (stage 0 batched deposits without the minLovelace refund on close: both REJECT)
#   row 53: zero-coupon-bond-delayed-timeout.yaml:37-81 (stage 0 batched deposits plus a third input (meets Close): both REJECT)
#   row 54: zero-coupon-bond-delayed-timeout.yaml:37-45 (stage 0 apply carrying a MerkleizedInput: both REJECT)
#   row 55: zero-coupon-bond-delayed-timeout.yaml:36-87 (Close contract datum: both REJECT)
#   row 56: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 deposit with datum minTime past the interval end: both REJECT)
#   row 57: zero-coupon-bond-delayed-timeout.yaml:85-87 (stage 0 empty apply whose minTime pushes the effective start to the timeout (timeout close, refund paid): both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-183-marlowe-example-zero-coupon-bond-variant.

Oracle: the Marlowe contract embedded in the pinned marlowe-cli test
zero-coupon-bond-delayed-timeout.yaml @ 99f432d8 (Initialize source,
:31-87), read under the Marlowe reference semantics (fold the input list in order,
reducing the open When against the effective interval before each input;
a deposit applies only while the effective upper validity bound is below
the stage timeout; a timeout close needs the effective start (max of
lower bound and datum minTime) at or after the timeout; role-keyed inputs
are authorised by spending the role token; every Pay and the Close refund
become output obligations). Both timeouts are `relative: 240` (:82-87):
one POSIX time resolved when the contract is initialised, carried by both
When terms of the real datum. The driver's own
ShouldFail empty apply before the timeout (:162-171) and its timeout close
(:175-186) fix two rows. The pinned file holds no validator; the verdicts
are a reading of the embedded contract, not an execution of the Marlowe
validator (see the disclosure in the ledger row).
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
UNIT = "CU-183-marlowe-example-zero-coupon-bond-variant"
TAG = "cu183"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

LENDER = b"LenderRoleToken"
BORROWER = b"BorrowerRoleToken"
T = 1_800_000_240_000          # the resolved relative-240 timeout (both stages)
ONE = M.inputs
MINT = C.minting_script_info(bytes([5]) * 28)

rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


def lender_dep(amount=50_000_000, acct=LENDER, party=LENDER, token=M.ADA):
    return ONE(M.deposit(M.role(acct), M.role(party), amount, token))


def borrower_dep(amount=53_000_000, acct=BORROWER, party=BORROWER):
    return ONE(M.deposit(M.role(acct), M.role(party), amount))


VB = M.rng(T - 255_000, T - 135_000)   # entirely before the timeout (-15s .. +120s)
PAY_CONT = C.Constr(1, (M.ADA, M.role(BORROWER), C.Constr(0, ()), C.Constr(0, ())))


def dep_case(role_name, amount):
    cid = C.Constr(0, (C.b(b""), M.role(role_name)))
    return C.Constr(0, (cid, M.role(role_name), M.ADA, C.i(amount)))


S0 = M.marlowe_datum(T, continuation=PAY_CONT, cases=[dep_case(LENDER, 50_000_000)])
S1 = M.marlowe_datum(T, cases=[dep_case(BORROWER, 53_000_000)])
S1_OTHER_T = M.marlowe_datum(T + 1, cases=[dep_case(BORROWER, 53_000_000)])


def s0_ok(rd=None, validity=VB, wallet=(LENDER,), outs=None):
    outs = [M.payout(BORROWER, 50_000_000), M.continuation(S1)] if outs is None else outs
    return M.ctx(S0, lender_dep() if rd is None else rd, validity,
                 [M.wallet_input(wallet)], outs)


def s1_ok(rd=None, validity=VB, wallet=(BORROWER,), outs=None):
    outs = [M.payout(LENDER, 53_000_000), M.refund()] if outs is None else outs
    return M.ctx(S1, borrower_dep() if rd is None else rd, validity,
                 [M.wallet_input(wallet)], outs)


Y = "zero-coupon-bond-delayed-timeout.yaml"
EMPTY = ONE()

# ---- stage 0: lender deposit, pay onward to the borrower role ------------
rd = lender_dep()
R(Y + ":37-57", "stage 0 lender deposit 50 ADA before the timeout, borrower paid, stage 1 continues: both ACCEPT",
  "s0 deposit", s0_ok(), S0, rd, "accept")
R(Y + ":85-87", "stage 0 deposit with closed upper bound at the timeout: both REJECT",
  "s0 deposit closed upper at T", s0_ok(validity=M.rng(T - 5000, T)), S0, rd, "reject")
R(Y + ":85-87", "stage 0 deposit with open upper bound at the timeout (effective T-1): both ACCEPT",
  "s0 deposit open upper at T", s0_ok(validity=M.rng(T - 5000, T, True, False)), S0, rd, "accept")
R(Y + ":85-87", "stage 0 deposit with open upper bound at T+1 (effective T): both REJECT",
  "s0 deposit open upper past T", s0_ok(validity=M.rng(T - 5000, T + 1, True, False)), S0, rd, "reject")
R(Y + ":85-87", "stage 0 deposit, unbounded upper validity: both REJECT",
  "s0 deposit unbounded upper", s0_ok(validity=M.rng(T - 5000, None)), S0, rd, "reject")
R(Y + ":85-87", "stage 0 deposit, unbounded lower validity: both REJECT",
  "s0 deposit unbounded lower", s0_ok(validity=M.rng(None, T - 1)), S0, rd, "reject")
R(Y + ":38-39", "stage 0 deposit with no role token spent: both REJECT",
  "s0 deposit no token", s0_ok(wallet=()), S0, rd, "reject")
R(Y + ":38-39", "stage 0 deposit with only the borrower token spent: both REJECT",
  "s0 deposit wrong token", s0_ok(wallet=(BORROWER,)), S0, rd, "reject")
R(Y + ":38-39", "stage 0 deposit with the role token under another currency: both REJECT",
  "s0 deposit wrong currency",
  M.ctx(S0, rd, VB, [M.wallet_input((LENDER,), cur=bytes([0xEE]) * 28)],
        [M.payout(BORROWER, 50_000_000), M.continuation(S1)]), S0, rd, "reject")
rd = lender_dep(49_999_999)
R(Y + ":40", "stage 0 deposit of 49999999 (not the contract amount): both REJECT",
  "s0 deposit short", s0_ok(rd), S0, rd, "reject")
rd = lender_dep(50_000_001)
R(Y + ":40", "stage 0 deposit of 50000001 (not the contract amount): both REJECT",
  "s0 deposit long", s0_ok(rd), S0, rd, "reject")
rd = lender_dep(acct=BORROWER)
R(Y + ":44-45", "stage 0 deposit into the borrower account (case wants the lender account): both REJECT",
  "s0 deposit wrong account", s0_ok(rd), S0, rd, "reject")
rd = lender_dep(party=BORROWER)
R(Y + ":38-39", "stage 0 deposit from the borrower party: both REJECT",
  "s0 deposit wrong party", s0_ok(rd, wallet=(BORROWER,)), S0, rd, "reject")
rd = lender_dep(token=C.Constr(0, (C.b(bytes([0xEE]) * 28), C.b(b"TKN"))))
R(Y + ":41-43", "stage 0 deposit of a non-ADA token: both REJECT",
  "s0 deposit non-ADA token", s0_ok(rd), S0, rd, "reject")
rd = lender_dep()
R(Y + ":47-55", "stage 0 deposit, borrower payout short by one lovelace: both REJECT",
  "s0 payout short",
  s0_ok(outs=[M.payout(BORROWER, 49_999_999), M.continuation(S1)]), S0, rd, "reject")
R(Y + ":47-55", "stage 0 deposit, payout addressed to the lender role: both REJECT",
  "s0 payout wrong role",
  s0_ok(outs=[M.payout(LENDER, 50_000_000), M.continuation(S1)]), S0, rd, "reject")
R(Y + ":47-55", "stage 0 deposit, payout at a script other than the role payout script: both REJECT",
  "s0 payout wrong script",
  s0_ok(outs=[M.payout(BORROWER, 50_000_000, h=bytes([0xDD]) * 28), M.continuation(S1)]),
  S0, rd, "reject")
R(Y + ":47-55", "stage 0 deposit, payout datum names another currency: both REJECT",
  "s0 payout wrong currency",
  s0_ok(outs=[M.payout(BORROWER, 50_000_000, cur=bytes([0xEE]) * 28), M.continuation(S1)]),
  S0, rd, "reject")
R(Y + ":56-57", "stage 0 deposit with no continuation output: both REJECT",
  "s0 no continuation", s0_ok(outs=[M.payout(BORROWER, 50_000_000)]), S0, rd, "reject")
R(Y + ":56-57", "stage 0 deposit, continuation keeps the stage-0 datum: both REJECT",
  "s0 continuation wrong stage",
  s0_ok(outs=[M.payout(BORROWER, 50_000_000), M.continuation(S0)]), S0, rd, "reject")
R(Y + ":82-87", "stage 0 deposit, continuation carries a different timeout: both REJECT",
  "s0 continuation other timeout",
  s0_ok(outs=[M.payout(BORROWER, 50_000_000), M.continuation(S1_OTHER_T)]), S0, rd, "reject")
R(Y + ":32", "stage 0 deposit, continuation below the 2000000 minLovelace account: both REJECT",
  "s0 continuation thin",
  s0_ok(outs=[M.payout(BORROWER, 50_000_000), M.continuation(S1, 1_999_999)]), S0, rd, "reject")
rd_batch = ONE(M.deposit(M.role(LENDER), M.role(LENDER), 50_000_000),
               M.deposit(M.role(BORROWER), M.role(BORROWER), 53_000_000))
R(Y + ":37-81", "stage 0 batched lender+borrower deposits in one apply (Marlowe applies both): both ACCEPT",
  "s0 batched deposits",
  M.ctx(S0, rd_batch, VB, [M.wallet_input((LENDER, BORROWER))],
        [M.payout(BORROWER, 50_000_000), M.payout(LENDER, 53_000_000), M.refund()]),
  S0, rd_batch, "accept")

# ---- stage 0 timeout close ------------------------------------------------
R(Y + ":85-87", "stage 0 timeout close, lower bound at the timeout, refund paid: both ACCEPT",
  "s0 timeout", M.ctx(S0, EMPTY, M.rng(T, T + 1000), [], [M.refund()]), S0, EMPTY, "accept")
R(Y + ":85-87", "stage 0 timeout close, open lower bound at T-1 (effective T): both ACCEPT",
  "s0 timeout open lower", M.ctx(S0, EMPTY, M.rng(T - 1, T + 1000, False, True), [], [M.refund()]),
  S0, EMPTY, "accept")
R(Y + ":85-87", "stage 0 timeout close, lower bound at T-1 (ambiguous interval): both REJECT",
  "s0 timeout early", M.ctx(S0, EMPTY, M.rng(T - 1, T + 1000), [], [M.refund()]), S0, EMPTY, "reject")
R(Y + ":162-171", "stage 0 empty apply before the timeout (the driver's ShouldFail close): both REJECT",
  "s0 empty before timeout", M.ctx(S0, EMPTY, VB, [], [M.refund()]), S0, EMPTY, "reject")
R(Y + ":85-87", "stage 0 timeout close carrying a deposit input (case gone after the timeout): both REJECT",
  "s0 timeout with deposit",
  M.ctx(S0, lender_dep(), M.rng(T, T + 1000), [M.wallet_input((LENDER,))],
        [M.payout(BORROWER, 50_000_000), M.continuation(S1)]), S0, lender_dep(), "reject")
R(Y + ":32-34", "stage 0 timeout close without the minLovelace refund to the submitter: both REJECT",
  "s0 timeout no refund", M.ctx(S0, EMPTY, M.rng(T, T + 1000), [], []), S0, EMPTY, "reject")
R(Y + ":32-34", "stage 0 timeout close, refund 1999999 to the submitter: both REJECT",
  "s0 timeout thin refund", M.ctx(S0, EMPTY, M.rng(T, T + 1000), [], [M.refund(1_999_999)]), S0, EMPTY, "reject")
R(Y + ":32-34", "stage 0 timeout close, refund paid to another pubkey: both REJECT",
  "s0 timeout wrong refund", M.ctx(S0, EMPTY, M.rng(T, T + 1000), [], [M.refund(2_000_000, M.OTHER)]), S0, EMPTY, "reject")

# ---- stage 1: borrower deposit, pay the lender role, close ----------------
rd = borrower_dep()
R(Y + ":58-81", "stage 1 borrower deposit 53 ADA before the timeout, lender paid, closed: both ACCEPT",
  "s1 deposit", s1_ok(), S1, rd, "accept")
R(Y + ":82-84", "stage 1 deposit with closed upper bound at the timeout: both REJECT",
  "s1 deposit at T", s1_ok(validity=M.rng(T - 5000, T)), S1, rd, "reject")
R(Y + ":58-60", "stage 1 deposit with only the lender token spent: both REJECT",
  "s1 deposit wrong token", s1_ok(wallet=(LENDER,)), S1, rd, "reject")
rd = borrower_dep(50_000_000)
R(Y + ":61-63", "stage 1 deposit of the principal 50000000 only (interest missing): both REJECT",
  "s1 deposit principal only", s1_ok(rd), S1, rd, "reject")
rd = borrower_dep(53_000_001)
R(Y + ":61-63", "stage 1 deposit of 53000001: both REJECT",
  "s1 deposit long", s1_ok(rd), S1, rd, "reject")
rd = borrower_dep(acct=LENDER)
R(Y + ":67-68", "stage 1 deposit into the lender account (case wants the borrower account): both REJECT",
  "s1 deposit wrong account", s1_ok(rd), S1, rd, "reject")
rd = lender_dep()
R(Y + ":37-45", "stage 1 apply of the stage-0 lender deposit (case already consumed): both REJECT",
  "s1 stage-0 deposit replayed", s1_ok(rd, wallet=(LENDER,)), S1, rd, "reject")
rd = borrower_dep()
R(Y + ":70-80", "stage 1 deposit, lender payout short by one lovelace: both REJECT",
  "s1 payout short", s1_ok(outs=[M.payout(LENDER, 52_999_999), M.refund()]), S1, rd, "reject")
R(Y + ":70-80", "stage 1 deposit, payout addressed to the borrower role: both REJECT",
  "s1 payout wrong role", s1_ok(outs=[M.payout(BORROWER, 53_000_000), M.refund()]), S1, rd, "reject")
R(Y + ":81", "stage 1 deposit without the minLovelace refund on close: both REJECT",
  "s1 deposit no refund", s1_ok(outs=[M.payout(LENDER, 53_000_000)]), S1, rd, "reject")

# ---- stage 1 timeout close (the driver's delayed-timeout close) ----------
R(Y + ":175-186", "stage 1 timeout close after the repayment window, refund paid: both ACCEPT",
  "s1 timeout", M.ctx(S1, EMPTY, M.rng(T, T + 120_000), [], [M.refund()]), S1, EMPTY, "accept")
R(Y + ":162-171", "stage 1 empty apply before the timeout (the driver's ShouldFail close): both REJECT",
  "s1 empty before timeout", M.ctx(S1, EMPTY, VB, [], [M.refund()]), S1, EMPTY, "reject")
R(Y + ":175-186", "stage 1 timeout close without the minLovelace refund: both REJECT",
  "s1 timeout no refund", M.ctx(S1, EMPTY, M.rng(T, T + 120_000), [], []), S1, EMPTY, "reject")

# ---- shape and purpose ----------------------------------------------------
R(Y + ":37-45", "stage 0 apply carrying an IChoice input (the contract has no choice case): both REJECT",
  "s0 choice input", s0_ok(ONE(M.choice(b"LenderRoleToken", b"x", 0))), S0,
  ONE(M.choice(b"LenderRoleToken", b"x", 0)), "reject")
R(Y + ":37-45", "stage 0 apply with a non-list redeemer: both REJECT",
  "s0 integer redeemer", s0_ok(C.i(5)), S0, C.i(5), "reject")
rd = lender_dep()
R(Y + ":36-87", "spending with no datum: both REJECT",
  "no datum", M.ctx(S0, rd, VB, [M.wallet_input((LENDER,))],
                    [M.payout(BORROWER, 50_000_000), M.continuation(S1)], datum_present=False),
  None, rd, "reject")
mint_ctx = M.ctx(S0, rd, VB, [M.wallet_input((LENDER,))],
                 [M.payout(BORROWER, 50_000_000), M.continuation(S1)], purpose=MINT)
R(Y + ":36-87", "minting purpose has no spending clause: both REJECT",
  "minting purpose", mint_ctx, S0, rd, "reject")

# ---- batched fold, real-datum and minTime rows ----------------------------
rd_rev = ONE(M.deposit(M.role(BORROWER), M.role(BORROWER), 53_000_000),
             M.deposit(M.role(LENDER), M.role(LENDER), 50_000_000))
R(Y + ":37-81", "stage 0 batched deposits in reverse order (borrower case first: no match): both REJECT",
  "s0 batched reversed",
  M.ctx(S0, rd_rev, VB, [M.wallet_input((LENDER, BORROWER))],
        [M.payout(BORROWER, 50_000_000), M.payout(LENDER, 53_000_000), M.refund()]),
  S0, rd_rev, "reject")
R(Y + ":37-81", "stage 0 batched deposits with only the lender token spent: both REJECT",
  "s0 batched missing borrower token",
  M.ctx(S0, rd_batch, VB, [M.wallet_input((LENDER,))],
        [M.payout(BORROWER, 50_000_000), M.payout(LENDER, 53_000_000), M.refund()]),
  S0, rd_batch, "reject")
R(Y + ":47-55", "stage 0 batched deposits, borrower payout missing: both REJECT",
  "s0 batched missing borrower payout",
  M.ctx(S0, rd_batch, VB, [M.wallet_input((LENDER, BORROWER))],
        [M.payout(LENDER, 53_000_000), M.refund()]),
  S0, rd_batch, "reject")
R(Y + ":81", "stage 0 batched deposits without the minLovelace refund on close: both REJECT",
  "s0 batched missing refund",
  M.ctx(S0, rd_batch, VB, [M.wallet_input((LENDER, BORROWER))],
        [M.payout(BORROWER, 50_000_000), M.payout(LENDER, 53_000_000)]),
  S0, rd_batch, "reject")
rd3 = ONE(M.deposit(M.role(LENDER), M.role(LENDER), 50_000_000),
          M.deposit(M.role(BORROWER), M.role(BORROWER), 53_000_000),
          M.deposit(M.role(LENDER), M.role(LENDER), 50_000_000))
R(Y + ":37-81", "stage 0 batched deposits plus a third input (meets Close): both REJECT",
  "s0 three inputs",
  M.ctx(S0, rd3, VB, [M.wallet_input((LENDER, BORROWER))],
        [M.payout(BORROWER, 50_000_000), M.payout(LENDER, 53_000_000), M.refund()]),
  S0, rd3, "reject")
rd_merk = ONE(M.merkleized(C.Constr(0, (M.role(LENDER), M.role(LENDER), M.ADA, C.i(50_000_000)))))
R(Y + ":37-45", "stage 0 apply carrying a MerkleizedInput: both REJECT",
  "s0 merkleized input",
  M.ctx(S0, rd_merk, VB, [M.wallet_input((LENDER,))],
        [M.payout(BORROWER, 50_000_000), M.continuation(S1)]),
  S0, rd_merk, "reject")
SC = M.marlowe_datum(T, contract_close=True)
rd = lender_dep()
R(Y + ":36-87", "Close contract datum: both REJECT",
  "close datum",
  M.ctx(SC, rd, VB, [M.wallet_input((LENDER,))],
        [M.payout(BORROWER, 50_000_000), M.continuation(S1)]),
  SC, rd, "reject")
SMT = M.marlowe_datum(T, min_time=T, continuation=PAY_CONT, cases=[dep_case(LENDER, 50_000_000)])
R(Y + ":85-87", "stage 0 deposit with datum minTime past the interval end: both REJECT",
  "s0 minTime past end",
  M.ctx(SMT, rd, VB, [M.wallet_input((LENDER,))],
        [M.payout(BORROWER, 50_000_000), M.continuation(S1)]),
  SMT, rd, "reject")
R(Y + ":85-87", "stage 0 empty apply whose minTime pushes the effective start to the timeout (timeout close, refund paid): both ACCEPT",
  "s0 minTime timeout close",
  M.ctx(SMT, EMPTY, M.rng(T - 255000, T + 1000), [], [M.refund()]),
  SMT, EMPTY, "accept")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
