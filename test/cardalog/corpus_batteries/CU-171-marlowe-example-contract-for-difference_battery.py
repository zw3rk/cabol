# PROVENANCE (lane w3f, mechanically checked against the sha-verified orig-cache ground truth r29 sha-verified orig-cache entry CU-171-marlowe-example-contract-for-difference):
#   unit: CU-171-marlowe-example-contract-for-difference
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml
#   fetched blob sha: eb4ea8948d9c3c725c3a75ea350443e451df67a5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the pinned original is a marlowe-cli test driver. Its on-chain content is the embedded Marlowe
# contract of the Initialize op (contract-for-differences.yaml:40-182); the Marlowe interpreter validator that runs it is not in the file, so the oracle is a reading of that
# contract under the Marlowe reference semantics (unpinned; disclosed in the ledger row), not an execution of the validator. The role currency
# (runtime-minted, :25-32) and the role payout script are deployment parameters bound from the sidecar (SUB-PARAM-1):
# # (CU-171-marlowe-example-contract-for-difference.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (spending validator over the real MarloweData datum: strict decode of the Marlowe input list, the bounded
# multi-input fold with per-input When reduction through the zero-case waits, margin deposits, the two oracle price choice windows (first price
# read from the state choices), capped settlement payouts, stage continuation by When timeout, account refunds, minLovelace refund).
# WIRE SHAPE (verified against the pinned original; the original has no datum type, see ENCODER):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum MarloweData = Constr 0 [Params Constr 0 [rolesCurrency], State Constr 0 [accounts, choices, boundValues, minTime], Contract When Constr 3 [cases, timeout, continuation] at the six stage timeouts 1929587625000/1961123625000/1645590825000/2024195625000/1645590885000/2087267625000] (the Marlowe types fixing the datum the file's Initialize op deploys @ contract-for-differences.yaml:40-41) @ contract-for-differences.yaml:41-182
#   redeemer (Marlowe apply inputs; the driver's Prepare ops fix the deposit shapes input_from_party / that_deposits / into_account and the choice shapes for_choice_id / input_that_chooses_num naming the price windows): list of NormalInput (Constr 0) [IDeposit (Constr 0) [account, party, token, amount] | IChoice (Constr 1) [ChoiceId (Constr 0) [name, owner], number]] @ contract-for-differences.yaml:210-298
# WIRE-DATUM: Constr(tags=0;arity=3) @ contract-for-differences.yaml:41-182 | none @ contract-for-differences.yaml:41-182
# WIRE-REDEEMER: list | int @ contract-for-differences.yaml:210-298
#   row 1: contract-for-differences.yaml:42-52 (stage 0 party deposits the 20 ADA margin before T0, stage 1 continues: both ACCEPT)
#   row 2: contract-for-differences.yaml:181-182 (stage 0 deposit with closed upper bound at T0: both REJECT)
#   row 3: contract-for-differences.yaml:181-182 (stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT)
#   row 4: contract-for-differences.yaml:181-182 (stage 0 deposit, unbounded upper validity: both REJECT)
#   row 5: contract-for-differences.yaml:43-44 (stage 0 deposit with no role token spent: both REJECT)
#   row 6: contract-for-differences.yaml:43-44 (stage 0 deposit with only the counterparty token spent: both REJECT)
#   row 7: contract-for-differences.yaml:45 (stage 0 deposit of 19999999 (not the margin): both REJECT)
#   row 8: contract-for-differences.yaml:49-50 (stage 0 deposit into the counterparty account (case wants the party account): both REJECT)
#   row 9: contract-for-differences.yaml:43-44 (stage 0 deposit from the counterparty party: both REJECT)
#   row 10: contract-for-differences.yaml:46-48 (stage 0 deposit of a non-ADA token: both REJECT)
#   row 11: contract-for-differences.yaml:51-52 (stage 0 deposit with no continuation output: both REJECT)
#   row 12: contract-for-differences.yaml:51-52 (stage 0 deposit, continuation keeps the stage-0 datum: both REJECT)
#   row 13: contract-for-differences.yaml:51-52 (stage 0 deposit, continuation does not hold the margin (21999999 lovelace): both REJECT)
#   row 14: contract-for-differences.yaml:42-61 (stage 0 batched party+counterparty deposits in one apply (Marlowe applies both): both ACCEPT)
#   row 15: contract-for-differences.yaml:181-182 (stage 0 timeout close, lower bound at T0, refund paid: both ACCEPT)
#   row 16: contract-for-differences.yaml:181-182 (stage 0 timeout close before T0 (empty apply): both REJECT)
#   row 17: contract-for-differences.yaml:181-182 (stage 0 timeout close without the minLovelace refund to the submitter: both REJECT)
#   row 18: contract-for-differences.yaml:53-64 (stage 1 counterparty deposits the 30 ADA margin before T1, stage 2 continues: both ACCEPT)
#   row 19: contract-for-differences.yaml:179-180 (stage 1 deposit with closed upper bound at T1: both REJECT)
#   row 20: contract-for-differences.yaml:54-55 (stage 1 deposit with only the party token spent: both REJECT)
#   row 21: contract-for-differences.yaml:56 (stage 1 deposit of 29999999 (not the margin): both REJECT)
#   row 22: contract-for-differences.yaml:60-61 (stage 1 deposit into the party account (case wants the counterparty account): both REJECT)
#   row 23: contract-for-differences.yaml:42-50 (stage 1 apply of the stage-0 party deposit (case already consumed): both REJECT)
#   row 24: contract-for-differences.yaml:62-64 (stage 1 deposit, continuation does not hold both margins (51999999 lovelace): both REJECT)
#   row 25: contract-for-differences.yaml:179-180 (stage 1 timeout close, lower bound at T1, refund paid: both ACCEPT)
#   row 26: contract-for-differences.yaml:179-180 (stage 1 timeout close before T1 (empty apply): both REJECT)
#   row 27: contract-for-differences.yaml:66-78 (stage 2 oracle chooses the first price 10 ADA inside the window, the zero-case wait continues carrying it: both ACCEPT)
#   row 28: contract-for-differences.yaml:63-64 (stage 2 first price before the window opens: both REJECT)
#   row 29: contract-for-differences.yaml:66-78 (stage 2 first price with closed upper bound at 1645590885000, inside the first window: both ACCEPT)
#   row 30: contract-for-differences.yaml:68-69 (stage 2 first price with only the party token spent: both REJECT)
#   row 31: contract-for-differences.yaml:72 (stage 2 choice of the second-window name (case not open): both REJECT)
#   row 32: contract-for-differences.yaml:73-74 (stage 2 first price owned by the party role (case wants the oracle): both REJECT)
#   row 33: contract-for-differences.yaml:69-70 (stage 2 first price of -1 (below the choice range): both REJECT)
#   row 34: contract-for-differences.yaml:69-70 (stage 2 first price of 1000000001 (above the choice range): both REJECT)
#   row 35: contract-for-differences.yaml:78 (stage 2 first price, continuation carries another price: both REJECT)
#   row 36: contract-for-differences.yaml:177-178 (stage 2 timeout close, no choice made, both margins refunded: both ACCEPT)
#   row 37: contract-for-differences.yaml:77-78 (stage 2 empty apply inside the window before its end: both REJECT)
#   row 38: contract-for-differences.yaml:95-130 (stage 3 price decrease 25 to 10: party paid 35 ADA (margin plus 15 decrease), counterparty 15 ADA, closed: both ACCEPT)
#   row 39: contract-for-differences.yaml:114-130 (stage 3 decrease, party payout short by one lovelace: both REJECT)
#   row 40: contract-for-differences.yaml:114-130 (stage 3 decrease, counterparty payout short by one lovelace: both REJECT)
#   row 41: contract-for-differences.yaml:114-121 (stage 3 decrease capped: 100 to 10 pays the party the full 50 ADA, closed: both ACCEPT)
#   row 42: contract-for-differences.yaml:114-121 (stage 3 decrease capped, party payout short by one lovelace: both REJECT)
#   row 43: contract-for-differences.yaml:157-173 (stage 3 price increase 10 to 25: counterparty paid 45 ADA (margin plus 15 increase), party 5 ADA, closed: both ACCEPT)
#   row 44: contract-for-differences.yaml:157-164 (stage 3 increase capped: 0 to 100 pays the counterparty the full 50 ADA, closed: both ACCEPT)
#   row 45: contract-for-differences.yaml:157-164 (stage 3 increase capped, counterparty payout short by one lovelace: both REJECT)
#   row 46: contract-for-differences.yaml:174 (stage 3 equal prices 7 and 7: both margins refunded, closed: both ACCEPT)
#   row 47: contract-for-differences.yaml:174 (stage 3 equal prices, party refund short by one lovelace: both REJECT)
#   row 48: contract-for-differences.yaml:85-86 (stage 3 second price with only the party token spent: both REJECT)
#   row 49: contract-for-differences.yaml:90 (stage 3 choice of the first-window name (already consumed): both REJECT)
#   row 50: contract-for-differences.yaml:85-87 (stage 3 second price of 1000000001 (above the choice range): both REJECT)
#   row 51: contract-for-differences.yaml:175 (stage 3 second price with closed upper bound at T3: both REJECT)
#   row 52: contract-for-differences.yaml:89-174 (stage 3 settlement without the minLovelace refund on close: both REJECT)
#   row 53: contract-for-differences.yaml:175-176 (stage 3 timeout close, both margins refunded to their roles, refund paid: both ACCEPT)
#   row 54: contract-for-differences.yaml:175-176 (stage 3 timeout close, counterparty margin not refunded: both REJECT)
#   row 55: contract-for-differences.yaml:42-50 (stage 0 apply carrying a deposit into the counterparty account is the stage-1 shape replayed: both REJECT)
#   row 56: contract-for-differences.yaml:42-50 (stage 0 apply with a non-list redeemer: both REJECT)
#   row 57: contract-for-differences.yaml:41-182 (spending with no datum: both REJECT)
#   row 58: contract-for-differences.yaml:41-182 (minting purpose has no spending clause: both REJECT)
#   row 59: contract-for-differences.yaml:63-65 (zero-case wait timeout, no input, the first-price When continues: both ACCEPT)
#   row 60: contract-for-differences.yaml:66-130 (batched first and second prices in one apply at the first-price When (Marlowe applies both and settles, party paid 35 ADA, counterparty 15 ADA): both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-171-marlowe-example-contract-for-difference (FAITHFUL).

Oracle: the Marlowe contract embedded in the pinned marlowe-cli test
contract-for-differences.yaml @ 99f432d8 (Initialize source, :40-182), read
under the Marlowe reference semantics (fixInterval with the datum minTime;
before each input the open When is reduced - kept while the effective upper
validity bound is below its timeout, reduced to its continuation (through
the zero-case waits) once the effective start is at or after it, an
ambiguity error when the interval straddles a timeout; the input must
match a case of the reduced When; inputs fold in list order, and any input
after Close fails; with no input the apply is accepted only when a timeout
reduction happens; the first price is read from the state choices (unset
reads 0); role-keyed inputs are authorised by spending the role token;
settlement pays the capped price difference between the margin accounts
and every Close refunds the account balances). The pinned
file holds no validator; the verdicts are a reading of the embedded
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
UNIT = "CU-171-marlowe-example-contract-for-difference"
TAG = "cu171"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

PARTY = b"PartyRoleToken"
CP = b"CounterpartyRoleToken"
ORACLE = b"OracleRoleToken"
FIRST = b"Price in first window"
SECOND = b"Price in second window"
T0, T1 = 1929587625000, 1961123625000
W0, W1 = 1645590825000, 1645590885000
T3 = 2087267625000
ONE = M.inputs
MINT = C.minting_script_info(bytes([5]) * 28)
EMPTY = ONE()
TF = 2024195625000
_SUB = [(M.account_addr(), 2_000_000)]
_ACCT1 = list(_SUB) + [(M.account_role(PARTY), 20_000_000)]
_ACCT2 = list(_ACCT1) + [(M.account_role(CP), 30_000_000)]


def _md(tmo, accts, choices=()):
    return M.marlowe_data(accts, M.when_contract(tmo), choices=choices)


S0 = _md(T0, list(_SUB))
S1 = _md(T1, list(_ACCT1))
S2 = _md(W0, list(_ACCT2))
SF = _md(TF, list(_ACCT2))


def S3E(p1):
    return _md(W1, list(_ACCT2), choices=[(M.choice_key(FIRST, ORACLE), p1)])


def S4(p1):
    return _md(T3, list(_ACCT2), choices=[(M.choice_key(FIRST, ORACLE), p1)])

rows = []

def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))

def party_dep(amount=20_000_000, acct=PARTY, party=PARTY, token=M.ADA):
    return ONE(M.deposit(M.role(acct), M.role(party), amount, token))

def cp_dep(amount=30_000_000, acct=CP, party=CP):
    return ONE(M.deposit(M.role(acct), M.role(party), amount))

def choice(name, owner, num):
    return ONE(M.choice(owner, name, num))

def cn(datum, lovelace):
    return M.continuation(datum, lovelace)

def settle_outs(party_amt, cp_amt):
    outs = []
    if party_amt:
        outs.append(M.payout(PARTY, party_amt))
    if cp_amt:
        outs.append(M.payout(CP, cp_amt))
    outs.append(M.refund())
    return outs

V0 = M.rng(T0 - 5000, T0 - 1)
V1 = M.rng(T1 - 5000, T1 - 1)
VW = M.rng(W0, W1 - 1)
V3 = M.rng(T3 - 5000, T3 - 1)
Y = "contract-for-differences.yaml"

# ---- stage 0: party margin deposit -----------------------------------------
rd = party_dep()
R(Y + ":42-52", "stage 0 party deposits the 20 ADA margin before T0, stage 1 continues: both ACCEPT",
  "s0 deposit", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "accept")
R(Y + ":181-182", "stage 0 deposit with closed upper bound at T0: both REJECT",
  "s0 deposit at T0", M.ctx(S0, rd, M.rng(T0 - 5000, T0), [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
R(Y + ":181-182", "stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT",
  "s0 deposit open upper at T0", M.ctx(S0, rd, M.rng(T0 - 5000, T0, True, False), [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "accept")
R(Y + ":181-182", "stage 0 deposit, unbounded upper validity: both REJECT",
  "s0 deposit unbounded upper", M.ctx(S0, rd, M.rng(T0 - 5000, None), [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
R(Y + ":43-44", "stage 0 deposit with no role token spent: both REJECT",
  "s0 deposit no token", M.ctx(S0, rd, V0, [M.wallet_input(())], [cn(S1, 22_000_000)]), S0, rd, "reject")
R(Y + ":43-44", "stage 0 deposit with only the counterparty token spent: both REJECT",
  "s0 deposit wrong token", M.ctx(S0, rd, V0, [M.wallet_input((CP,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep(19_999_999)
R(Y + ":45", "stage 0 deposit of 19999999 (not the margin): both REJECT",
  "s0 deposit short", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep(acct=CP)
R(Y + ":49-50", "stage 0 deposit into the counterparty account (case wants the party account): both REJECT",
  "s0 deposit wrong account", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep(party=CP)
R(Y + ":43-44", "stage 0 deposit from the counterparty party: both REJECT",
  "s0 deposit wrong party", M.ctx(S0, rd, V0, [M.wallet_input((CP,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep(token=C.Constr(0, (C.b(bytes([0xEE]) * 28), C.b(b"TKN"))))
R(Y + ":46-48", "stage 0 deposit of a non-ADA token: both REJECT",
  "s0 deposit non-ADA token", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep()
R(Y + ":51-52", "stage 0 deposit with no continuation output: both REJECT",
  "s0 no continuation", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], []), S0, rd, "reject")
R(Y + ":51-52", "stage 0 deposit, continuation keeps the stage-0 datum: both REJECT",
  "s0 continuation wrong stage", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S0, 22_000_000)]), S0, rd, "reject")
R(Y + ":51-52", "stage 0 deposit, continuation does not hold the margin (21999999 lovelace): both REJECT",
  "s0 continuation thin", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 21_999_999)]), S0, rd, "reject")
rd_batch = ONE(M.deposit(M.role(PARTY), M.role(PARTY), 20_000_000),
               M.deposit(M.role(CP), M.role(CP), 30_000_000))
R(Y + ":42-61", "stage 0 batched party+counterparty deposits in one apply (Marlowe applies both): both ACCEPT",
  "s0 batched deposits", M.ctx(S0, rd_batch, V0, [M.wallet_input((PARTY, CP))], [cn(S2, 52_000_000)]), S0, rd_batch, "accept")
R(Y + ":181-182", "stage 0 timeout close, lower bound at T0, refund paid: both ACCEPT",
  "s0 timeout", M.ctx(S0, EMPTY, M.rng(T0, T0 + 1000), [], [M.refund()]), S0, EMPTY, "accept")
R(Y + ":181-182", "stage 0 timeout close before T0 (empty apply): both REJECT",
  "s0 timeout early", M.ctx(S0, EMPTY, M.rng(T0 - 2000, T0 - 1), [], [M.refund()]), S0, EMPTY, "reject")
R(Y + ":181-182", "stage 0 timeout close without the minLovelace refund to the submitter: both REJECT",
  "s0 timeout no refund", M.ctx(S0, EMPTY, M.rng(T0, T0 + 1000), [], []), S0, EMPTY, "reject")

# ---- stage 1: counterparty margin deposit ----------------------------------
rd = cp_dep()
R(Y + ":53-64", "stage 1 counterparty deposits the 30 ADA margin before T1, stage 2 continues: both ACCEPT",
  "s1 deposit", M.ctx(S1, rd, V1, [M.wallet_input((CP,))], [cn(S2, 52_000_000)]), S1, rd, "accept")
R(Y + ":179-180", "stage 1 deposit with closed upper bound at T1: both REJECT",
  "s1 deposit at T1", M.ctx(S1, rd, M.rng(T1 - 5000, T1), [M.wallet_input((CP,))], [cn(S2, 52_000_000)]), S1, rd, "reject")
R(Y + ":54-55", "stage 1 deposit with only the party token spent: both REJECT",
  "s1 deposit wrong token", M.ctx(S1, rd, V1, [M.wallet_input((PARTY,))], [cn(S2, 52_000_000)]), S1, rd, "reject")
rd = cp_dep(29_999_999)
R(Y + ":56", "stage 1 deposit of 29999999 (not the margin): both REJECT",
  "s1 deposit short", M.ctx(S1, rd, V1, [M.wallet_input((CP,))], [cn(S2, 52_000_000)]), S1, rd, "reject")
rd = cp_dep(acct=PARTY)
R(Y + ":60-61", "stage 1 deposit into the party account (case wants the counterparty account): both REJECT",
  "s1 deposit wrong account", M.ctx(S1, rd, V1, [M.wallet_input((CP,))], [cn(S2, 52_000_000)]), S1, rd, "reject")
rd = party_dep()
R(Y + ":42-50", "stage 1 apply of the stage-0 party deposit (case already consumed): both REJECT",
  "s1 stage-0 deposit replayed", M.ctx(S1, rd, V1, [M.wallet_input((PARTY,))], [cn(S2, 52_000_000)]), S1, rd, "reject")
rd = cp_dep()
R(Y + ":62-64", "stage 1 deposit, continuation does not hold both margins (51999999 lovelace): both REJECT",
  "s1 continuation thin", M.ctx(S1, rd, V1, [M.wallet_input((CP,))], [cn(S2, 51_999_999)]), S1, rd, "reject")
R(Y + ":179-180", "stage 1 timeout close, lower bound at T1, refund paid: both ACCEPT",
  "s1 timeout", M.ctx(S1, EMPTY, M.rng(T1, T1 + 1000), [], [M.refund()]), S1, EMPTY, "accept")
R(Y + ":179-180", "stage 1 timeout close before T1 (empty apply): both REJECT",
  "s1 timeout early", M.ctx(S1, EMPTY, M.rng(T1 - 2000, T1 - 1), [], [M.refund()]), S1, EMPTY, "reject")

# ---- stage 2: first price window -------------------------------------------
P1 = 10_000_000
rd = choice(FIRST, ORACLE, P1)
R(Y + ":66-78", "stage 2 oracle chooses the first price 10 ADA inside the window, stage 3 continues carrying it: both ACCEPT",
  "s2 first price", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3E(P1), 52_000_000)]), SF, rd, "accept")
R(Y + ":63-64", "stage 2 first price before the window opens (datum at the zero-case wait): both REJECT",
  "s2 price early", M.ctx(S2, rd, M.rng(W0 - 5000, W0 - 1), [M.wallet_input((ORACLE,))], [cn(S3E(P1), 52_000_000)]), S2, rd, "reject")
R(Y + ":66-78", "stage 2 first price with closed upper bound at 1645590885000, inside the first window: both ACCEPT",
  "s2 price at window end", M.ctx(SF, rd, M.rng(W0, W1), [M.wallet_input((ORACLE,))], [cn(S3E(P1), 52_000_000)]), SF, rd, "accept")
R(Y + ":68-69", "stage 2 first price with only the party token spent: both REJECT",
  "s2 price wrong token", M.ctx(SF, rd, VW, [M.wallet_input((PARTY,))], [cn(S3E(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(SECOND, ORACLE, P1)
R(Y + ":72", "stage 2 choice of the second-window name (case not open): both REJECT",
  "s2 wrong choice name", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3E(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(FIRST, PARTY, P1)
R(Y + ":73-74", "stage 2 first price owned by the party role (case wants the oracle): both REJECT",
  "s2 price wrong owner", M.ctx(SF, rd, VW, [M.wallet_input((PARTY,))], [cn(S3E(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(FIRST, ORACLE, -1)
R(Y + ":69-70", "stage 2 first price of -1 (below the choice range): both REJECT",
  "s2 price negative", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3E(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(FIRST, ORACLE, 1_000_000_001)
R(Y + ":69-70", "stage 2 first price of 1000000001 (above the choice range): both REJECT",
  "s2 price too large", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3E(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(FIRST, ORACLE, P1)
R(Y + ":78", "stage 2 first price, continuation carries another price: both REJECT",
  "s2 continuation wrong price", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3E(P1 + 1), 52_000_000)]), SF, rd, "reject")
R(Y + ":177-178", "stage 2 timeout close, no choice made, both margins refunded: both ACCEPT",
  "s2 timeout", M.ctx(SF, EMPTY, M.rng(TF, TF + 1000), [], settle_outs(20_000_000, 30_000_000)), SF, EMPTY, "accept")
R(Y + ":77-78", "stage 2 empty apply inside the window before its end: both REJECT",
  "s2 empty in window", M.ctx(S2, EMPTY, VW, [], [cn(S3E(0), 52_000_000)]), S2, EMPTY, "reject")

# ---- stage 3: second price and settlement ----------------------------------
def s3(p1, p2, party_amt, cp_amt, validity=V3, wallet=(ORACLE,), owner=ORACLE, name=SECOND, refund=True):
    outs = settle_outs(party_amt, cp_amt)
    if not refund:
        outs = outs[:-1]
    return M.ctx(S4(p1), choice(name, owner, p2), validity, [M.wallet_input(wallet)], outs)

R(Y + ":95-130", "stage 3 price decrease 25 to 10: party paid 35 ADA (margin plus 15 decrease), counterparty 15 ADA, closed: both ACCEPT",
  "s3 decrease", s3(25_000_000, 10_000_000, 35_000_000, 15_000_000), S4(25_000_000), choice(SECOND, ORACLE, 10_000_000), "accept")
R(Y + ":114-130", "stage 3 decrease, party payout short by one lovelace: both REJECT",
  "s3 decrease party short", s3(25_000_000, 10_000_000, 34_999_999, 15_000_000), S4(25_000_000), choice(SECOND, ORACLE, 10_000_000), "reject")
R(Y + ":114-130", "stage 3 decrease, counterparty payout short by one lovelace: both REJECT",
  "s3 decrease cp short", s3(25_000_000, 10_000_000, 35_000_000, 14_999_999), S4(25_000_000), choice(SECOND, ORACLE, 10_000_000), "reject")
R(Y + ":114-121", "stage 3 decrease capped: 100 to 10 pays the party the full 50 ADA, closed: both ACCEPT",
  "s3 decrease capped", s3(100_000_000, 10_000_000, 50_000_000, 0), S4(100_000_000), choice(SECOND, ORACLE, 10_000_000), "accept")
R(Y + ":114-121", "stage 3 decrease capped, party payout short by one lovelace: both REJECT",
  "s3 decrease capped short", s3(100_000_000, 10_000_000, 49_999_999, 0), S4(100_000_000), choice(SECOND, ORACLE, 10_000_000), "reject")
R(Y + ":157-173", "stage 3 price increase 10 to 25: counterparty paid 45 ADA (margin plus 15 increase), party 5 ADA, closed: both ACCEPT",
  "s3 increase", s3(10_000_000, 25_000_000, 5_000_000, 45_000_000), S4(10_000_000), choice(SECOND, ORACLE, 25_000_000), "accept")
R(Y + ":157-164", "stage 3 increase capped: 0 to 100 pays the counterparty the full 50 ADA, closed: both ACCEPT",
  "s3 increase capped", s3(0, 100_000_000, 0, 50_000_000), S4(0), choice(SECOND, ORACLE, 100_000_000), "accept")
R(Y + ":157-164", "stage 3 increase capped, counterparty payout short by one lovelace: both REJECT",
  "s3 increase capped short", s3(0, 100_000_000, 0, 49_999_999), S4(0), choice(SECOND, ORACLE, 100_000_000), "reject")
R(Y + ":174", "stage 3 equal prices 7 and 7: both margins refunded, closed: both ACCEPT",
  "s3 equal", s3(7_000_000, 7_000_000, 20_000_000, 30_000_000), S4(7_000_000), choice(SECOND, ORACLE, 7_000_000), "accept")
R(Y + ":174", "stage 3 equal prices, party refund short by one lovelace: both REJECT",
  "s3 equal party short", s3(7_000_000, 7_000_000, 19_999_999, 30_000_000), S4(7_000_000), choice(SECOND, ORACLE, 7_000_000), "reject")
R(Y + ":85-86", "stage 3 second price with only the party token spent: both REJECT",
  "s3 wrong token", s3(10_000_000, 25_000_000, 5_000_000, 45_000_000, wallet=(PARTY,)), S4(10_000_000), choice(SECOND, ORACLE, 25_000_000), "reject")
R(Y + ":90", "stage 3 choice of the first-window name (already consumed): both REJECT",
  "s3 wrong choice name", s3(10_000_000, 25_000_000, 5_000_000, 45_000_000, name=FIRST), S4(10_000_000), choice(FIRST, ORACLE, 25_000_000), "reject")
R(Y + ":85-87", "stage 3 second price of 1000000001 (above the choice range): both REJECT",
  "s3 price too large", s3(10_000_000, 1_000_000_001, 0, 50_000_000), S4(10_000_000), choice(SECOND, ORACLE, 1_000_000_001), "reject")
R(Y + ":175", "stage 3 second price with closed upper bound at T3: both REJECT",
  "s3 price at T3", s3(10_000_000, 25_000_000, 5_000_000, 45_000_000, validity=M.rng(T3 - 5000, T3)), S4(10_000_000), choice(SECOND, ORACLE, 25_000_000), "reject")
R(Y + ":89-174", "stage 3 settlement without the minLovelace refund on close: both REJECT",
  "s3 no refund", s3(10_000_000, 25_000_000, 5_000_000, 45_000_000, refund=False), S4(10_000_000), choice(SECOND, ORACLE, 25_000_000), "reject")
R(Y + ":175-176", "stage 3 timeout close, both margins refunded to their roles, refund paid: both ACCEPT",
  "s3 timeout", M.ctx(S4(10_000_000), EMPTY, M.rng(T3, T3 + 1000), [], settle_outs(20_000_000, 30_000_000)), S4(10_000_000), EMPTY, "accept")
R(Y + ":175-176", "stage 3 timeout close, counterparty margin not refunded: both REJECT",
  "s3 timeout cp missing", M.ctx(S4(10_000_000), EMPTY, M.rng(T3, T3 + 1000), [], settle_outs(20_000_000, 0)), S4(10_000_000), EMPTY, "reject")

# ---- shape and purpose -------------------------------------------------------
rd = party_dep()
R(Y + ":42-50", "stage 0 apply carrying a deposit into the counterparty account is the stage-1 shape replayed: both REJECT",
  "s0 cp deposit early", M.ctx(S0, cp_dep(), V0, [M.wallet_input((CP,))], [cn(S2, 52_000_000)]), S0, cp_dep(), "reject")
R(Y + ":42-50", "stage 0 apply with a non-list redeemer: both REJECT",
  "s0 integer redeemer", M.ctx(S0, C.i(5), V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, C.i(5), "reject")
R(Y + ":41-182", "spending with no datum: both REJECT",
  "no datum", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)], datum_present=False), None, rd, "reject")
R(Y + ":41-182", "minting purpose has no spending clause: both REJECT",
  "minting purpose", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)], purpose=MINT), S0, rd, "reject")

R(Y + ":63-65", "zero-case wait timeout, no input, the first-price When continues: both ACCEPT",
  "s2 empty wait timeout", M.ctx(S2, EMPTY, M.rng(W0, W0 + 1000), [], [cn(SF, 52_000_000)]), S2, EMPTY, "accept")
rd = ONE(M.choice(ORACLE, FIRST, 25_000_000), M.choice(ORACLE, SECOND, 10_000_000))
R(Y + ":66-130", "batched first and second prices in one apply at the first-price When (Marlowe applies both and settles, party paid 35 ADA, counterparty 15 ADA): both ACCEPT",
  "s2 batched prices", M.ctx(SF, rd, M.rng(W1, W1 + 5000), [M.wallet_input((ORACLE,))], settle_outs(35_000_000, 15_000_000)), SF, rd, "accept")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
