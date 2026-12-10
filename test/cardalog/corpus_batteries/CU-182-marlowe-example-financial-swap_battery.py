# PROVENANCE (lane w3f, mechanically checked against the sha-verified orig-cache ground truth r29 sha-verified orig-cache entry CU-182-marlowe-example-financial-swap):
#   unit: CU-182-marlowe-example-financial-swap
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml
#   fetched blob sha: 369cd9f80530fc5e9a4da169f975fd7414052253 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the pinned original is a marlowe-cli test driver. Its on-chain content is the embedded Marlowe
# contract of the Initialize op (swap-of-ada-for-ada.yaml:31-89); the Marlowe interpreter validator that runs it is not in the file, so the oracle
# is a reading of that contract under the Marlowe reference semantics (unpinned; disclosed in the ledger row), not an execution of the validator.
# The role currency (runtime-minted, :33) and the role payout script are deployment parameters bound from the sidecar (SUB-PARAM-1):
# # (CU-182-marlowe-example-financial-swap.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (real MarloweData spending validator: strict decode of MarloweData and the Marlowe input list, a
# bounded fold over the inputs with reduce-before-apply semantics, validity/minTime fences, role-token spend, stage continuation holding
# the deposit, role payout outputs, deposit refund on the stage-1 timeout, minLovelace refund).
# WIRE SHAPE (verified against the pinned original; the original has no datum type, see ENCODER):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum (real MarloweData; the file has no datum type, the tags are the Marlowe types'): Constr 0 [params Constr 0 [rolesCurrency], state Constr 0 [accounts, choices, bound, minTime], contract When Constr 3 [cases, timeout, continuation] | Close Constr 0] @ swap-of-ada-for-ada.yaml:36-89
#   redeemer (Marlowe apply inputs; the driver's Prepare ops fix the input shape input_from_party / that_deposits / of_token / into_account): list of NormalInput (Constr 0) [IDeposit (Constr 0) [account, party, token, amount]] @ swap-of-ada-for-ada.yaml:111-118
# WIRE-DATUM: Constr(tags=0|3;arity=3) @ swap-of-ada-for-ada.yaml:36-89 | none @ swap-of-ada-for-ada.yaml:36-89
# WIRE-REDEEMER: list | int @ swap-of-ada-for-ada.yaml:111-118
#   row 1: swap-of-ada-for-ada.yaml:37-49 (stage 0 Ada provider deposit 30 ADA before T0, stage 1 continues with the deposit: both ACCEPT)
#   row 2: swap-of-ada-for-ada.yaml:88-89 (stage 0 deposit with closed upper bound at T0: both REJECT)
#   row 3: swap-of-ada-for-ada.yaml:88-89 (stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT)
#   row 4: swap-of-ada-for-ada.yaml:88-89 (stage 0 deposit with open upper bound at T0+1 (effective T0): both REJECT)
#   row 5: swap-of-ada-for-ada.yaml:88-89 (stage 0 deposit, unbounded upper validity: both REJECT)
#   row 6: swap-of-ada-for-ada.yaml:88-89 (stage 0 deposit, unbounded lower validity: both REJECT)
#   row 7: swap-of-ada-for-ada.yaml:38-39 (stage 0 deposit with no role token spent: both REJECT)
#   row 8: swap-of-ada-for-ada.yaml:38-39 (stage 0 deposit with only the Other provider token spent: both REJECT)
#   row 9: swap-of-ada-for-ada.yaml:38-39 (stage 0 deposit with the role token under another currency: both REJECT)
#   row 10: swap-of-ada-for-ada.yaml:40-42 (stage 0 deposit of 29999999 (not the contract amount): both REJECT)
#   row 11: swap-of-ada-for-ada.yaml:40-42 (stage 0 deposit of 30000001 (not the contract amount): both REJECT)
#   row 12: swap-of-ada-for-ada.yaml:46-47 (stage 0 deposit into the Other provider account (case wants the Ada provider account): both REJECT)
#   row 13: swap-of-ada-for-ada.yaml:38-39 (stage 0 deposit from the Other provider party: both REJECT)
#   row 14: swap-of-ada-for-ada.yaml:43-45 (stage 0 deposit of a non-ADA token: both REJECT)
#   row 15: swap-of-ada-for-ada.yaml:48-49 (stage 0 deposit with no continuation output: both REJECT)
#   row 16: swap-of-ada-for-ada.yaml:48-49 (stage 0 deposit, continuation keeps the stage-0 datum: both REJECT)
#   row 17: swap-of-ada-for-ada.yaml:32-47 (stage 0 deposit, continuation does not hold the deposit (31999999 lovelace): both REJECT)
#   row 18: swap-of-ada-for-ada.yaml:48-49 (stage 0 deposit, continuation at a script other than the contract: both REJECT)
#   row 19: swap-of-ada-for-ada.yaml:37-85 (stage 0 batched Ada provider+Other provider deposits in one apply (Marlowe applies both and swaps): both ACCEPT)
#   row 20: swap-of-ada-for-ada.yaml:88-89 (stage 0 timeout close, lower bound at T0, refund paid: both ACCEPT)
#   row 21: swap-of-ada-for-ada.yaml:88-89 (stage 0 timeout close, open lower bound at T0-1 (effective T0): both ACCEPT)
#   row 22: swap-of-ada-for-ada.yaml:88-89 (stage 0 timeout close, lower bound at T0-1 (ambiguous interval): both REJECT)
#   row 23: swap-of-ada-for-ada.yaml:88-89 (stage 0 empty apply before the timeout (useless transaction): both REJECT)
#   row 24: swap-of-ada-for-ada.yaml:88-89 (stage 0 timeout close carrying a deposit input (case gone after the timeout): both REJECT)
#   row 25: swap-of-ada-for-ada.yaml:32-34 (stage 0 timeout close without the minLovelace refund to the submitter: both REJECT)
#   row 26: swap-of-ada-for-ada.yaml:32-34 (stage 0 timeout close, refund 1999999 to the submitter: both REJECT)
#   row 27: swap-of-ada-for-ada.yaml:32-34 (stage 0 timeout close, refund paid to another pubkey: both REJECT)
#   row 28: swap-of-ada-for-ada.yaml:50-85 (stage 1 Other provider deposit 25 ADA before T1, both swap payments, closed: both ACCEPT)
#   row 29: swap-of-ada-for-ada.yaml:86-87 (stage 1 deposit with closed upper bound at T1: both REJECT)
#   row 30: swap-of-ada-for-ada.yaml:86-87 (stage 1 deposit after the stage-0 timeout, before T1: both ACCEPT)
#   row 31: swap-of-ada-for-ada.yaml:51-52 (stage 1 deposit with only the Ada provider token spent: both REJECT)
#   row 32: swap-of-ada-for-ada.yaml:53-55 (stage 1 deposit of 24999999: both REJECT)
#   row 33: swap-of-ada-for-ada.yaml:53-55 (stage 1 deposit of 25000001: both REJECT)
#   row 34: swap-of-ada-for-ada.yaml:59-60 (stage 1 deposit into the Ada provider account (case wants the Other provider account): both REJECT)
#   row 35: swap-of-ada-for-ada.yaml:37-47 (stage 1 apply of the stage-0 Ada provider deposit (case already consumed): both REJECT)
#   row 36: swap-of-ada-for-ada.yaml:62-72 (stage 1 deposit, Other provider payout short by one lovelace: both REJECT)
#   row 37: swap-of-ada-for-ada.yaml:74-84 (stage 1 deposit, Ada provider payout short by one lovelace: both REJECT)
#   row 38: swap-of-ada-for-ada.yaml:62-84 (stage 1 deposit, the Other provider payout is missing: both REJECT)
#   row 39: swap-of-ada-for-ada.yaml:62-84 (stage 1 deposit, both payments addressed to the Ada provider: both REJECT)
#   row 40: swap-of-ada-for-ada.yaml:85 (stage 1 deposit without the minLovelace refund on close: both REJECT)
#   row 41: swap-of-ada-for-ada.yaml:86-87 (stage 1 timeout close, lower bound at T1, Ada provider deposit refunded and minLovelace refunded: both ACCEPT)
#   row 42: swap-of-ada-for-ada.yaml:86-87 (stage 1 timeout close without refunding the Ada provider deposit: both REJECT)
#   row 43: swap-of-ada-for-ada.yaml:86-87 (stage 1 timeout close, Ada provider refund short by one lovelace: both REJECT)
#   row 44: swap-of-ada-for-ada.yaml:86-87 (stage 1 timeout close refunding the Other provider role instead: both REJECT)
#   row 45: swap-of-ada-for-ada.yaml:32-34 (stage 1 timeout close without the minLovelace refund: both REJECT)
#   row 46: swap-of-ada-for-ada.yaml:86-87 (stage 1 empty apply before T1 (useless transaction): both REJECT)
#   row 47: swap-of-ada-for-ada.yaml:37-47 (stage 0 apply carrying an IChoice input (the contract has no choice case): both REJECT)
#   row 48: swap-of-ada-for-ada.yaml:37-47 (stage 0 apply with a non-list redeemer: both REJECT)
#   row 49: swap-of-ada-for-ada.yaml:36-89 (spending with no datum: both REJECT)
#   row 50: swap-of-ada-for-ada.yaml:36-89 (minting purpose has no spending clause: both REJECT)
#   row 51: swap-of-ada-for-ada.yaml:37-85 (stage 0 batched deposits in reverse order (Other case first: no match): both REJECT)
#   row 52: swap-of-ada-for-ada.yaml:37-85 (stage 0 batched deposits with only the Ada provider token spent: both REJECT)
#   row 53: swap-of-ada-for-ada.yaml:62-72 (stage 0 batched deposits, Other provider payout missing: both REJECT)
#   row 54: swap-of-ada-for-ada.yaml:85 (stage 0 batched deposits without the minLovelace refund on close: both REJECT)
#   row 55: swap-of-ada-for-ada.yaml:37-85 (stage 0 batched deposits plus a third input (meets Close): both REJECT)
#   row 56: swap-of-ada-for-ada.yaml:37-47 (stage 0 apply carrying a MerkleizedInput: both REJECT)
#   row 57: swap-of-ada-for-ada.yaml:36-89 (Close contract datum: both REJECT)
#   row 58: swap-of-ada-for-ada.yaml:36-89 (When datum with an unknown timeout: both REJECT)
#   row 59: swap-of-ada-for-ada.yaml:88-89 (stage 0 deposit with datum minTime past the interval end: both REJECT)
#   row 60: swap-of-ada-for-ada.yaml:88-89 (stage 0 empty apply whose minTime pushes the effective start to the timeout (timeout close, refund paid): both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-182-marlowe-example-financial-swap .

Oracle: the Marlowe contract embedded in the pinned marlowe-cli test
swap-of-ada-for-ada.yaml @ 99f432d8 (Initialize source, :31-89), read under
the Marlowe reference semantics (apply a deposit input only while the
effective upper validity bound is below the stage timeout; a timeout close
carries no input and needs the effective lower bound at or after the
timeout; role-keyed inputs are authorised by spending the role token; every
Pay and the Close refund become output obligations; a deposit that is not
paid onward stays in its account and is refunded on a timeout close). The
pinned file holds no validator; the verdicts are a reading of the embedded
contract, not an execution of the Marlowe validator (see the disclosure in
the ledger row).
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
UNIT = "CU-182-marlowe-example-financial-swap"
TAG = "cu182"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

ADA_P = b"Ada provider"
OTHER_P = b"Other provider"
T0 = 1929587625000
T1 = 1961123625000
ONE = M.inputs
MINT = C.minting_script_info(bytes([5]) * 28)

rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


def ada_dep(amount=30_000_000, acct=ADA_P, party=ADA_P, token=M.ADA):
    return ONE(M.deposit(M.role(acct), M.role(party), amount, token))


def other_dep(amount=25_000_000, acct=OTHER_P, party=OTHER_P):
    return ONE(M.deposit(M.role(acct), M.role(party), amount))


V0 = M.rng(T0 - 5000, T0 - 1)
V1 = M.rng(T1 - 5000, T1 - 1)
S0, S1 = M.marlowe_datum(T0), M.marlowe_datum(T1)
CONT = M.continuation(S1, 32_000_000)


def s0_ok(rd=None, validity=V0, wallet=(ADA_P,), outs=None):
    outs = [CONT] if outs is None else outs
    return M.ctx(S0, ada_dep() if rd is None else rd, validity,
                 [M.wallet_input(wallet)], outs)


def s1_ok(rd=None, validity=V1, wallet=(OTHER_P,), outs=None):
    outs = ([M.payout(OTHER_P, 30_000_000), M.payout(ADA_P, 25_000_000), M.refund()]
            if outs is None else outs)
    return M.ctx(S1, other_dep() if rd is None else rd, validity,
                 [M.wallet_input(wallet)], outs)


Y = "swap-of-ada-for-ada.yaml"
EMPTY = ONE()

# ---- stage 0: Ada provider deposit ---------------------------------------
rd = ada_dep()
R(Y + ":37-49", "stage 0 Ada provider deposit 30 ADA before T0, stage 1 continues with the deposit: both ACCEPT",
  "s0 deposit", s0_ok(), S0, rd, "accept")
R(Y + ":88-89", "stage 0 deposit with closed upper bound at T0: both REJECT",
  "s0 deposit closed upper at T0", s0_ok(validity=M.rng(T0 - 5000, T0)), S0, rd, "reject")
R(Y + ":88-89", "stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT",
  "s0 deposit open upper at T0", s0_ok(validity=M.rng(T0 - 5000, T0, True, False)), S0, rd, "accept")
R(Y + ":88-89", "stage 0 deposit with open upper bound at T0+1 (effective T0): both REJECT",
  "s0 deposit open upper past T0", s0_ok(validity=M.rng(T0 - 5000, T0 + 1, True, False)), S0, rd, "reject")
R(Y + ":88-89", "stage 0 deposit, unbounded upper validity: both REJECT",
  "s0 deposit unbounded upper", s0_ok(validity=M.rng(T0 - 5000, None)), S0, rd, "reject")
R(Y + ":88-89", "stage 0 deposit, unbounded lower validity: both REJECT",
  "s0 deposit unbounded lower", s0_ok(validity=M.rng(None, T0 - 1)), S0, rd, "reject")
R(Y + ":38-39", "stage 0 deposit with no role token spent: both REJECT",
  "s0 deposit no token", s0_ok(wallet=()), S0, rd, "reject")
R(Y + ":38-39", "stage 0 deposit with only the Other provider token spent: both REJECT",
  "s0 deposit wrong token", s0_ok(wallet=(OTHER_P,)), S0, rd, "reject")
R(Y + ":38-39", "stage 0 deposit with the role token under another currency: both REJECT",
  "s0 deposit wrong currency",
  M.ctx(S0, rd, V0, [M.wallet_input((ADA_P,), cur=bytes([0xEE]) * 28)], [CONT]), S0, rd, "reject")
rd = ada_dep(29_999_999)
R(Y + ":40-42", "stage 0 deposit of 29999999 (not the contract amount): both REJECT",
  "s0 deposit short", s0_ok(rd), S0, rd, "reject")
rd = ada_dep(30_000_001)
R(Y + ":40-42", "stage 0 deposit of 30000001 (not the contract amount): both REJECT",
  "s0 deposit long", s0_ok(rd), S0, rd, "reject")
rd = ada_dep(acct=OTHER_P)
R(Y + ":46-47", "stage 0 deposit into the Other provider account (case wants the Ada provider account): both REJECT",
  "s0 deposit wrong account", s0_ok(rd), S0, rd, "reject")
rd = ada_dep(party=OTHER_P)
R(Y + ":38-39", "stage 0 deposit from the Other provider party: both REJECT",
  "s0 deposit wrong party", s0_ok(rd, wallet=(OTHER_P,)), S0, rd, "reject")
rd = ada_dep(token=C.Constr(0, (C.b(bytes([0xEE]) * 28), C.b(b"TKN"))))
R(Y + ":43-45", "stage 0 deposit of a non-ADA token: both REJECT",
  "s0 deposit non-ADA token", s0_ok(rd), S0, rd, "reject")
rd = ada_dep()
R(Y + ":48-49", "stage 0 deposit with no continuation output: both REJECT",
  "s0 no continuation", s0_ok(outs=[]), S0, rd, "reject")
R(Y + ":48-49", "stage 0 deposit, continuation keeps the stage-0 datum: both REJECT",
  "s0 continuation wrong stage", s0_ok(outs=[M.continuation(S0, 32_000_000)]), S0, rd, "reject")
R(Y + ":32-47", "stage 0 deposit, continuation does not hold the deposit (31999999 lovelace): both REJECT",
  "s0 continuation thin", s0_ok(outs=[M.continuation(S1, 31_999_999)]), S0, rd, "reject")
R(Y + ":48-49", "stage 0 deposit, continuation at a script other than the contract: both REJECT",
  "s0 continuation wrong script", s0_ok(outs=[M.continuation(S1, 32_000_000, h=bytes([0xDD]) * 28)]),
  S0, rd, "reject")
rd_batch = ONE(M.deposit(M.role(ADA_P), M.role(ADA_P), 30_000_000),
               M.deposit(M.role(OTHER_P), M.role(OTHER_P), 25_000_000))
R(Y + ":37-85", "stage 0 batched Ada provider+Other provider deposits in one apply (Marlowe applies both and swaps): both ACCEPT",
  "s0 batched deposits",
  M.ctx(S0, rd_batch, V0, [M.wallet_input((ADA_P, OTHER_P))],
        [M.payout(OTHER_P, 30_000_000), M.payout(ADA_P, 25_000_000), M.refund()]),
  S0, rd_batch, "accept")

# ---- stage 0 timeout close ------------------------------------------------
R(Y + ":88-89", "stage 0 timeout close, lower bound at T0, refund paid: both ACCEPT",
  "s0 timeout", M.ctx(S0, EMPTY, M.rng(T0, T0 + 1000), [], [M.refund()]), S0, EMPTY, "accept")
R(Y + ":88-89", "stage 0 timeout close, open lower bound at T0-1 (effective T0): both ACCEPT",
  "s0 timeout open lower", M.ctx(S0, EMPTY, M.rng(T0 - 1, T0 + 1000, False, True), [], [M.refund()]),
  S0, EMPTY, "accept")
R(Y + ":88-89", "stage 0 timeout close, lower bound at T0-1 (ambiguous interval): both REJECT",
  "s0 timeout early", M.ctx(S0, EMPTY, M.rng(T0 - 1, T0 + 1000), [], [M.refund()]), S0, EMPTY, "reject")
R(Y + ":88-89", "stage 0 empty apply before the timeout (useless transaction): both REJECT",
  "s0 empty before timeout", M.ctx(S0, EMPTY, V0, [], [M.refund()]), S0, EMPTY, "reject")
R(Y + ":88-89", "stage 0 timeout close carrying a deposit input (case gone after the timeout): both REJECT",
  "s0 timeout with deposit",
  M.ctx(S0, ada_dep(), M.rng(T0, T0 + 1000), [M.wallet_input((ADA_P,))], [CONT]),
  S0, ada_dep(), "reject")
R(Y + ":32-34", "stage 0 timeout close without the minLovelace refund to the submitter: both REJECT",
  "s0 timeout no refund", M.ctx(S0, EMPTY, M.rng(T0, T0 + 1000), [], []), S0, EMPTY, "reject")
R(Y + ":32-34", "stage 0 timeout close, refund 1999999 to the submitter: both REJECT",
  "s0 timeout thin refund", M.ctx(S0, EMPTY, M.rng(T0, T0 + 1000), [], [M.refund(1_999_999)]), S0, EMPTY, "reject")
R(Y + ":32-34", "stage 0 timeout close, refund paid to another pubkey: both REJECT",
  "s0 timeout wrong refund", M.ctx(S0, EMPTY, M.rng(T0, T0 + 1000), [], [M.refund(2_000_000, M.OTHER)]), S0, EMPTY, "reject")

# ---- stage 1: Other provider deposit, both payments, close ---------------
rd = other_dep()
R(Y + ":50-85", "stage 1 Other provider deposit 25 ADA before T1, both swap payments, closed: both ACCEPT",
  "s1 deposit", s1_ok(), S1, rd, "accept")
R(Y + ":86-87", "stage 1 deposit with closed upper bound at T1: both REJECT",
  "s1 deposit at T1", s1_ok(validity=M.rng(T1 - 5000, T1)), S1, rd, "reject")
R(Y + ":86-87", "stage 1 deposit after the stage-0 timeout, before T1: both ACCEPT",
  "s1 deposit after T0", s1_ok(validity=M.rng(T0 + 10, T1 - 1)), S1, rd, "accept")
R(Y + ":51-52", "stage 1 deposit with only the Ada provider token spent: both REJECT",
  "s1 deposit wrong token", s1_ok(wallet=(ADA_P,)), S1, rd, "reject")
rd = other_dep(24_999_999)
R(Y + ":53-55", "stage 1 deposit of 24999999: both REJECT",
  "s1 deposit short", s1_ok(rd), S1, rd, "reject")
rd = other_dep(25_000_001)
R(Y + ":53-55", "stage 1 deposit of 25000001: both REJECT",
  "s1 deposit long", s1_ok(rd), S1, rd, "reject")
rd = other_dep(acct=ADA_P)
R(Y + ":59-60", "stage 1 deposit into the Ada provider account (case wants the Other provider account): both REJECT",
  "s1 deposit wrong account", s1_ok(rd), S1, rd, "reject")
rd = ada_dep()
R(Y + ":37-47", "stage 1 apply of the stage-0 Ada provider deposit (case already consumed): both REJECT",
  "s1 stage-0 deposit replayed", s1_ok(rd, wallet=(ADA_P,)), S1, rd, "reject")
rd = other_dep()
R(Y + ":62-72", "stage 1 deposit, Other provider payout short by one lovelace: both REJECT",
  "s1 payout other short",
  s1_ok(outs=[M.payout(OTHER_P, 29_999_999), M.payout(ADA_P, 25_000_000), M.refund()]), S1, rd, "reject")
R(Y + ":74-84", "stage 1 deposit, Ada provider payout short by one lovelace: both REJECT",
  "s1 payout ada short",
  s1_ok(outs=[M.payout(OTHER_P, 30_000_000), M.payout(ADA_P, 24_999_999), M.refund()]), S1, rd, "reject")
R(Y + ":62-84", "stage 1 deposit, the Other provider payout is missing: both REJECT",
  "s1 payout other missing",
  s1_ok(outs=[M.payout(ADA_P, 25_000_000), M.refund()]), S1, rd, "reject")
R(Y + ":62-84", "stage 1 deposit, both payments addressed to the Ada provider: both REJECT",
  "s1 payouts one role",
  s1_ok(outs=[M.payout(ADA_P, 55_000_000), M.refund()]), S1, rd, "reject")
R(Y + ":85", "stage 1 deposit without the minLovelace refund on close: both REJECT",
  "s1 deposit no refund", s1_ok(outs=[M.payout(OTHER_P, 30_000_000), M.payout(ADA_P, 25_000_000)]),
  S1, rd, "reject")

# ---- stage 1 timeout close ------------------------------------------------
R(Y + ":86-87", "stage 1 timeout close, lower bound at T1, Ada provider deposit refunded and minLovelace refunded: both ACCEPT",
  "s1 timeout", M.ctx(S1, EMPTY, M.rng(T1, T1 + 1000), [], [M.payout(ADA_P, 30_000_000), M.refund()]),
  S1, EMPTY, "accept")
R(Y + ":86-87", "stage 1 timeout close without refunding the Ada provider deposit: both REJECT",
  "s1 timeout deposit unrefunded", M.ctx(S1, EMPTY, M.rng(T1, T1 + 1000), [], [M.refund()]),
  S1, EMPTY, "reject")
R(Y + ":86-87", "stage 1 timeout close, Ada provider refund short by one lovelace: both REJECT",
  "s1 timeout refund short",
  M.ctx(S1, EMPTY, M.rng(T1, T1 + 1000), [], [M.payout(ADA_P, 29_999_999), M.refund()]),
  S1, EMPTY, "reject")
R(Y + ":86-87", "stage 1 timeout close refunding the Other provider role instead: both REJECT",
  "s1 timeout wrong role",
  M.ctx(S1, EMPTY, M.rng(T1, T1 + 1000), [], [M.payout(OTHER_P, 30_000_000), M.refund()]),
  S1, EMPTY, "reject")
R(Y + ":32-34", "stage 1 timeout close without the minLovelace refund: both REJECT",
  "s1 timeout no minlovelace refund",
  M.ctx(S1, EMPTY, M.rng(T1, T1 + 1000), [], [M.payout(ADA_P, 30_000_000)]), S1, EMPTY, "reject")
R(Y + ":86-87", "stage 1 empty apply before T1 (useless transaction): both REJECT",
  "s1 timeout early",
  M.ctx(S1, EMPTY, M.rng(T1 - 2000, T1 - 1), [], [M.payout(ADA_P, 30_000_000), M.refund()]),
  S1, EMPTY, "reject")

# ---- shape and purpose ----------------------------------------------------
R(Y + ":37-47", "stage 0 apply carrying an IChoice input (the contract has no choice case): both REJECT",
  "s0 choice input", s0_ok(ONE(M.choice(ADA_P, b"x", 0))), S0,
  ONE(M.choice(ADA_P, b"x", 0)), "reject")
R(Y + ":37-47", "stage 0 apply with a non-list redeemer: both REJECT",
  "s0 integer redeemer", s0_ok(C.i(5)), S0, C.i(5), "reject")
rd = ada_dep()
R(Y + ":36-89", "spending with no datum: both REJECT",
  "no datum", M.ctx(S0, rd, V0, [M.wallet_input((ADA_P,))], [CONT], datum_present=False),
  None, rd, "reject")
mint_ctx = M.ctx(S0, rd, V0, [M.wallet_input((ADA_P,))], [CONT], purpose=MINT)
R(Y + ":36-89", "minting purpose has no spending clause: both REJECT",
  "minting purpose", mint_ctx, S0, rd, "reject")

# ---- batched fold, real-datum and minTime rows ----------------------------
rd_rev = ONE(M.deposit(M.role(OTHER_P), M.role(OTHER_P), 25_000_000),
             M.deposit(M.role(ADA_P), M.role(ADA_P), 30_000_000))
R(Y + ":37-85", "stage 0 batched deposits in reverse order (Other case first: no match): both REJECT",
  "s0 batched reversed",
  M.ctx(S0, rd_rev, V0, [M.wallet_input((ADA_P, OTHER_P))],
        [M.payout(OTHER_P, 30_000_000), M.payout(ADA_P, 25_000_000), M.refund()]),
  S0, rd_rev, "reject")
R(Y + ":37-85", "stage 0 batched deposits with only the Ada provider token spent: both REJECT",
  "s0 batched missing other token",
  M.ctx(S0, rd_batch, V0, [M.wallet_input((ADA_P,))],
        [M.payout(OTHER_P, 30_000_000), M.payout(ADA_P, 25_000_000), M.refund()]),
  S0, rd_batch, "reject")
R(Y + ":62-72", "stage 0 batched deposits, Other provider payout missing: both REJECT",
  "s0 batched missing other payout",
  M.ctx(S0, rd_batch, V0, [M.wallet_input((ADA_P, OTHER_P))],
        [M.payout(ADA_P, 25_000_000), M.refund()]),
  S0, rd_batch, "reject")
R(Y + ":85", "stage 0 batched deposits without the minLovelace refund on close: both REJECT",
  "s0 batched missing refund",
  M.ctx(S0, rd_batch, V0, [M.wallet_input((ADA_P, OTHER_P))],
        [M.payout(OTHER_P, 30_000_000), M.payout(ADA_P, 25_000_000)]),
  S0, rd_batch, "reject")
rd3 = ONE(M.deposit(M.role(ADA_P), M.role(ADA_P), 30_000_000),
          M.deposit(M.role(OTHER_P), M.role(OTHER_P), 25_000_000),
          M.deposit(M.role(ADA_P), M.role(ADA_P), 30_000_000))
R(Y + ":37-85", "stage 0 batched deposits plus a third input (meets Close): both REJECT",
  "s0 three inputs",
  M.ctx(S0, rd3, V0, [M.wallet_input((ADA_P, OTHER_P))],
        [M.payout(OTHER_P, 30_000_000), M.payout(ADA_P, 25_000_000), M.refund()]),
  S0, rd3, "reject")
rd_merk = ONE(M.merkleized(C.Constr(0, (M.role(ADA_P), M.role(ADA_P), M.ADA, C.i(30_000_000)))))
R(Y + ":37-47", "stage 0 apply carrying a MerkleizedInput: both REJECT",
  "s0 merkleized input",
  M.ctx(S0, rd_merk, V0, [M.wallet_input((ADA_P,))], [CONT]),
  S0, rd_merk, "reject")
SC = M.marlowe_datum(T0, contract_close=True)
rd = ada_dep()
R(Y + ":36-89", "Close contract datum: both REJECT",
  "close datum",
  M.ctx(SC, rd, V0, [M.wallet_input((ADA_P,))], [CONT]),
  SC, rd, "reject")
SU = M.marlowe_datum(T0 + 7)
R(Y + ":36-89", "When datum with an unknown timeout: both REJECT",
  "unknown timeout datum",
  M.ctx(SU, rd, V0, [M.wallet_input((ADA_P,))], [CONT]),
  SU, rd, "reject")
SMT = M.marlowe_datum(T0, min_time=T0)
R(Y + ":88-89", "stage 0 deposit with datum minTime past the interval end: both REJECT",
  "s0 minTime past end",
  M.ctx(SMT, rd, V0, [M.wallet_input((ADA_P,))], [CONT]),
  SMT, rd, "reject")
R(Y + ":88-89", "stage 0 empty apply whose minTime pushes the effective start to the timeout (timeout close, refund paid): both ACCEPT",
  "s0 minTime timeout close",
  M.ctx(SMT, EMPTY, M.rng(T0 - 5000, T0 + 1000), [], [M.refund()]),
  SMT, EMPTY, "accept")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
