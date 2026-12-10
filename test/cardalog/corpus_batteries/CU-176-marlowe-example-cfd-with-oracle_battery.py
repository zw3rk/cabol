# PROVENANCE (lane w3f, mechanically checked against the sha-verified orig-cache ground truth r29 sha-verified orig-cache entry CU-176-marlowe-example-cfd-with-oracle):
#   unit: CU-176-marlowe-example-cfd-with-oracle
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml
#   fetched blob sha: d73f3a5c79a4105c65c687468beb803e4eebfbd1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the pinned original is a marlowe-cli test driver. Its on-chain content is the embedded Marlowe
# contract of the Initialize op (contract-for-differences-with-oracle.yaml:37-189); the Marlowe interpreter validator that runs it is not in the file, so the oracle is a reading of that
# contract under the Marlowe reference semantics (unpinned; disclosed in the ledger row), not an execution of the validator. The role currency
# (runtime-minted) and the role payout script are deployment parameters bound from the sidecar (SUB-PARAM-1):
# # (CU-176-marlowe-example-cfd-with-oracle.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (spending validator over the real MarloweData datum: strict decode of the Marlowe input list, the bounded
# multi-input fold with per-input When reduction through the zero-case waits, margin deposits, the two oracle price choice windows (first price
# read from the state choices; the three creation Lets reduced), computed capped settlement payouts, stage continuation by When timeout, account
# refunds, minLovelace refund).
# WIRE SHAPE (verified against the pinned original; the original has no datum type, see ENCODER):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum MarloweData = Constr 0 [Params Constr 0 [rolesCurrency], State Constr 0 [accounts, choices, boundValues, minTime], Contract Let Constr 4 [id, value, continuation] x3 then When Constr 3 [cases, timeout, continuation] at the six stage timeouts 1929587625000/1961123625000/1645590825000/2024195625000/1645590885000/2087267625000] (the Marlowe types fixing the datum the file's Initialize op deploys @ contract-for-differences-with-oracle.yaml:37-41) @ contract-for-differences-with-oracle.yaml:41-186
#   redeemer (Marlowe apply inputs; the driver's Prepare ops fix the deposit shapes input_from_party / that_deposits / into_account and the choice shapes for_choice_id / input_that_chooses_num naming the ADA/USD and USD/ADA price windows): list of NormalInput (Constr 0) [IDeposit (Constr 0) [account, party, token, amount] | IChoice (Constr 1) [ChoiceId (Constr 0) [name, owner], number]] @ contract-for-differences-with-oracle.yaml:210-298
# WIRE-DATUM: Constr(tags=0;arity=3) @ contract-for-differences-with-oracle.yaml:41-186 | none @ contract-for-differences-with-oracle.yaml:41-186
# WIRE-REDEEMER: list | int @ contract-for-differences-with-oracle.yaml:210-298
#   row 1: contract-for-differences-with-oracle.yaml:59-73 (stage 0 party deposits the 20 ADA margin before T0, stage 1 continues: both ACCEPT)
#   row 2: contract-for-differences-with-oracle.yaml:190-191 (stage 0 deposit with closed upper bound at T0: both REJECT)
#   row 3: contract-for-differences-with-oracle.yaml:190-191 (stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT)
#   row 4: contract-for-differences-with-oracle.yaml:190-191 (stage 0 deposit, unbounded upper validity: both REJECT)
#   row 5: contract-for-differences-with-oracle.yaml:84-85 (stage 0 deposit with no role token spent: both REJECT)
#   row 6: contract-for-differences-with-oracle.yaml:84-85 (stage 0 deposit with only the counterparty token spent: both REJECT)
#   row 7: contract-for-differences-with-oracle.yaml:66 (stage 0 deposit of 19999999 (not the margin): both REJECT)
#   row 8: contract-for-differences-with-oracle.yaml:71-73 (stage 0 deposit into the counterparty account (case wants the party account): both REJECT)
#   row 9: contract-for-differences-with-oracle.yaml:84-85 (stage 0 deposit from the counterparty party: both REJECT)
#   row 10: contract-for-differences-with-oracle.yaml:67-69 (stage 0 deposit of a non-ADA token: both REJECT)
#   row 11: contract-for-differences-with-oracle.yaml:73 (stage 0 deposit with no continuation output: both REJECT)
#   row 12: contract-for-differences-with-oracle.yaml:73 (stage 0 deposit, continuation keeps the stage-0 datum: both REJECT)
#   row 13: contract-for-differences-with-oracle.yaml:73 (stage 0 deposit, continuation does not hold the margin (21999999 lovelace): both REJECT)
#   row 14: contract-for-differences-with-oracle.yaml:59-90 (stage 0 batched party+counterparty deposits in one apply (Marlowe applies both): both ACCEPT)
#   row 15: contract-for-differences-with-oracle.yaml:190-191 (stage 0 timeout close, lower bound at T0, refund paid: both ACCEPT)
#   row 16: contract-for-differences-with-oracle.yaml:190-191 (stage 0 timeout close before T0 (empty apply): both REJECT)
#   row 17: contract-for-differences-with-oracle.yaml:190-191 (stage 0 timeout close without the minLovelace refund to the submitter: both REJECT)
#   row 18: contract-for-differences-with-oracle.yaml:74-92 (stage 1 counterparty deposits the 30 ADA margin before T1, stage 2 continues: both ACCEPT)
#   row 19: contract-for-differences-with-oracle.yaml:188-189 (stage 1 deposit with closed upper bound at T1: both REJECT)
#   row 20: contract-for-differences-with-oracle.yaml:75-76 (stage 1 deposit with only the party token spent: both REJECT)
#   row 21: contract-for-differences-with-oracle.yaml:79 (stage 1 deposit of 29999999 (not the margin): both REJECT)
#   row 22: contract-for-differences-with-oracle.yaml:84-85 (stage 1 deposit into the party account (case wants the counterparty account): both REJECT)
#   row 23: contract-for-differences-with-oracle.yaml:59-73 (stage 1 apply of the stage-0 party deposit (case already consumed): both REJECT)
#   row 24: contract-for-differences-with-oracle.yaml:89-92 (stage 1 deposit, continuation does not hold both margins (51999999 lovelace): both REJECT)
#   row 25: contract-for-differences-with-oracle.yaml:188-189 (stage 1 timeout close, lower bound at T1, refund paid: both ACCEPT)
#   row 26: contract-for-differences-with-oracle.yaml:188-189 (stage 1 timeout close before T1 (empty apply): both REJECT)
#   row 27: contract-for-differences-with-oracle.yaml:97-110 (stage 2 oracle chooses ADA/USD 1000000 inside the window, stage 3 continues carrying it: both ACCEPT)
#   row 28: contract-for-differences-with-oracle.yaml:91-92 (stage 2 first price before the window opens: both REJECT)
#   row 29: contract-for-differences-with-oracle.yaml:186 (stage 2 first price with closed upper bound at the window end: both REJECT)
#   row 30: contract-for-differences-with-oracle.yaml:98-99 (stage 2 first price with only the party token spent: both REJECT)
#   row 31: contract-for-differences-with-oracle.yaml:103 (stage 2 choice of the USD/ADA name (case not open): both REJECT)
#   row 32: contract-for-differences-with-oracle.yaml:104-106 (stage 2 first price owned by the party role (case wants the oracle): both REJECT)
#   row 33: contract-for-differences-with-oracle.yaml:99-100 (stage 2 first price of -1 (below the choice range): both REJECT)
#   row 34: contract-for-differences-with-oracle.yaml:99-100 (stage 2 first price of 100000000001 (above the choice range): both REJECT)
#   row 35: contract-for-differences-with-oracle.yaml:108-110 (stage 2 first price, continuation carries another price: both REJECT)
#   row 36: contract-for-differences-with-oracle.yaml:186-187 (stage 2 timeout close, both margins refunded to their roles, refund paid: both ACCEPT)
#   row 37: contract-for-differences-with-oracle.yaml:186-187 (stage 2 empty apply inside the window before its end: both REJECT)
#   row 38: contract-for-differences-with-oracle.yaml:109-111 (stage 3 wait ends at the second-window opening, stage 4 continues carrying the price: both ACCEPT)
#   row 39: contract-for-differences-with-oracle.yaml:109-111 (stage 3 wait ending before the second-window opening: both REJECT)
#   row 40: contract-for-differences-with-oracle.yaml:112-124 (stage 3 second price chosen during the wait (case not open): both REJECT)
#   row 41: contract-for-differences-with-oracle.yaml:147-163 (stage 4 decrease: ADA/USD 1000000 and USD/ADA 800000 give value 80000000, party paid 40 ADA, counterparty 10 ADA, closed: both ACCEPT)
#   row 42: contract-for-differences-with-oracle.yaml:147-163 (stage 4 decrease, party payout short by one lovelace: both REJECT)
#   row 43: contract-for-differences-with-oracle.yaml:125-146 (stage 4 decrease exact division: 999999 and 1000000 give value 99999900, decrease 100 paid: both ACCEPT)
#   row 44: contract-for-differences-with-oracle.yaml:148-163 (stage 4 decrease capped: USD/ADA 500000 gives value 50000000, party paid the full 50 ADA, closed: both ACCEPT)
#   row 45: contract-for-differences-with-oracle.yaml:148-163 (stage 4 decrease capped, party payout short by one lovelace: both REJECT)
#   row 46: contract-for-differences-with-oracle.yaml:164-180 (stage 4 increase: USD/ADA 1100000 gives value 110000000, counterparty paid 40 ADA, party 10 ADA, closed: both ACCEPT)
#   row 47: contract-for-differences-with-oracle.yaml:165-180 (stage 4 increase capped: USD/ADA 2000000 gives value 200000000, counterparty paid the full 50 ADA, closed: both ACCEPT)
#   row 48: contract-for-differences-with-oracle.yaml:165-180 (stage 4 increase capped, counterparty payout short by one lovelace: both REJECT)
#   row 49: contract-for-differences-with-oracle.yaml:125-182 (stage 4 value equal to the ADA asset: both 1000000 give value 100000000, both margins refunded, closed: both ACCEPT)
#   row 50: contract-for-differences-with-oracle.yaml:125-182 (stage 4 value equal, party refund short by one lovelace: both REJECT)
#   row 51: contract-for-differences-with-oracle.yaml:114-115 (stage 4 second price with only the party token spent: both REJECT)
#   row 52: contract-for-differences-with-oracle.yaml:118 (stage 4 choice of the ADA/USD name (already consumed): both REJECT)
#   row 53: contract-for-differences-with-oracle.yaml:115-117 (stage 4 second price of 100000000001 (above the choice range): both REJECT)
#   row 54: contract-for-differences-with-oracle.yaml:184 (stage 4 second price with closed upper bound at T3: both REJECT)
#   row 55: contract-for-differences-with-oracle.yaml:125-182 (stage 4 settlement without the minLovelace refund on close: both REJECT)
#   row 56: contract-for-differences-with-oracle.yaml:184-185 (stage 4 timeout close, both margins refunded to their roles, refund paid: both ACCEPT)
#   row 57: contract-for-differences-with-oracle.yaml:184-185 (stage 4 timeout close, counterparty margin not refunded: both REJECT)
#   row 58: contract-for-differences-with-oracle.yaml:59-73 (stage 0 apply carrying a deposit into the counterparty account is the stage-1 shape replayed: both REJECT)
#   row 59: contract-for-differences-with-oracle.yaml:59-73 (stage 0 apply with a non-list redeemer: both REJECT)
#   row 60: contract-for-differences-with-oracle.yaml:37-189 (spending with no datum: both REJECT)
#   row 61: contract-for-differences-with-oracle.yaml:37-189 (minting purpose has no spending clause: both REJECT)
#   row 62: contract-for-differences-with-oracle.yaml:74-76 (zero-case wait timeout, no input, the first-price When continues: both ACCEPT)
#   row 63: contract-for-differences-with-oracle.yaml:77-149 (batched ADA/USD and USD/ADA choices in one apply at the first-price When (Marlowe applies both and settles, party paid 40 ADA, counterparty 10 ADA): both ACCEPT)
#   row 64: contract-for-differences-with-oracle.yaml:41-61 (creation datum still carrying the three Lets, party margin deposit, stage 1 continues: both ACCEPT)
#   row 65: contract-for-differences-with-oracle.yaml:41-50 (creation datum still carrying the three Lets, empty apply reduces the Lets, stage 0 continues: both ACCEPT)

#!/usr/bin/env python3
"""Battery CU-176-marlowe-example-cfd-with-oracle (FAITHFUL).

Oracle: the Marlowe contract embedded in the pinned marlowe-cli test
contract-for-differences-with-oracle.yaml @ 99f432d8 (Initialize source, :36-191), read under the Marlowe
reference semantics (fixInterval with the datum minTime; before each input
the open When is reduced - kept while the effective upper validity bound
is below its timeout, reduced to its continuation (through the zero-case
waits) once the effective start is at or after it, an ambiguity error when
the interval straddles a timeout; the input must match a case of the
reduced When; inputs fold in list order, and any input after Close fails;
with no input the apply is accepted only when a timeout reduction
happens; the first price is read from the state choices (unset reads 0);
role-keyed inputs are authorised by spending the role token; settlement
pays the computed capped difference between the margin accounts and every
Close refunds the account balances). The pinned file holds no validator;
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
UNIT = "CU-176-marlowe-example-cfd-with-oracle"
TAG = "cu176"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

PARTY = b"PartyRoleToken"
CP = b"CounterpartyRoleToken"
ORACLE = b"OracleRoleToken"
FIRST = b"ADA/USD"
SECOND = b"USD/ADA"
T0, T1 = 1929587625000, 1961123625000
W0, W1 = 1645590825000, 2024195625000
WOPEN2 = 1645590885000
T3 = 2087267625000
ONE = M.inputs
MINT = C.minting_script_info(bytes([5]) * 28)
EMPTY = ONE()
_SUB = [(M.account_addr(), 2_000_000)]
_ACCT1 = list(_SUB) + [(M.account_role(PARTY), 20_000_000)]
_ACCT2 = list(_ACCT1) + [(M.account_role(CP), 30_000_000)]


def _md(tmo, accts, choices=(), contract=None):
    return M.marlowe_data(accts, M.when_contract(tmo) if contract is None else contract, choices=choices)


S0 = _md(T0, list(_SUB))
S1 = _md(T1, list(_ACCT1))
SE1 = _md(W0, list(_ACCT2))
SF = _md(W1, list(_ACCT2))
SLET = _md(T0, list(_SUB), contract=M.let_contract(
    b"ADA asset", C.i(100_000_000),
    M.let_contract(b"Party margin", C.i(20_000_000),
                   M.let_contract(b"Counterparty margin", C.i(30_000_000), M.when_contract(T0)))))


def S3(p1):
    return _md(WOPEN2, list(_ACCT2), choices=[(M.choice_key(FIRST, ORACLE), p1)])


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
Y = "contract-for-differences-with-oracle.yaml"

# ---- stage 0: party margin deposit -----------------------------------------
rd = party_dep()
R(Y + ":59-73", "stage 0 party deposits the 20 ADA margin before T0, stage 1 continues: both ACCEPT",
  "s0 deposit", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "accept")
R(Y + ":190-191", "stage 0 deposit with closed upper bound at T0: both REJECT",
  "s0 deposit at T0", M.ctx(S0, rd, M.rng(T0 - 5000, T0), [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
R(Y + ":190-191", "stage 0 deposit with open upper bound at T0 (effective T0-1): both ACCEPT",
  "s0 deposit open upper at T0", M.ctx(S0, rd, M.rng(T0 - 5000, T0, True, False), [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "accept")
R(Y + ":190-191", "stage 0 deposit, unbounded upper validity: both REJECT",
  "s0 deposit unbounded upper", M.ctx(S0, rd, M.rng(T0 - 5000, None), [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
R(Y + ":84-85", "stage 0 deposit with no role token spent: both REJECT",
  "s0 deposit no token", M.ctx(S0, rd, V0, [M.wallet_input(())], [cn(S1, 22_000_000)]), S0, rd, "reject")
R(Y + ":84-85", "stage 0 deposit with only the counterparty token spent: both REJECT",
  "s0 deposit wrong token", M.ctx(S0, rd, V0, [M.wallet_input((CP,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep(19_999_999)
R(Y + ":66", "stage 0 deposit of 19999999 (not the margin): both REJECT",
  "s0 deposit short", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep(acct=CP)
R(Y + ":71-73", "stage 0 deposit into the counterparty account (case wants the party account): both REJECT",
  "s0 deposit wrong account", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep(party=CP)
R(Y + ":84-85", "stage 0 deposit from the counterparty party: both REJECT",
  "s0 deposit wrong party", M.ctx(S0, rd, V0, [M.wallet_input((CP,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep(token=C.Constr(0, (C.b(bytes([0xEE]) * 28), C.b(b"TKN"))))
R(Y + ":67-69", "stage 0 deposit of a non-ADA token: both REJECT",
  "s0 deposit non-ADA token", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, rd, "reject")
rd = party_dep()
R(Y + ":73", "stage 0 deposit with no continuation output: both REJECT",
  "s0 no continuation", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], []), S0, rd, "reject")
R(Y + ":73", "stage 0 deposit, continuation keeps the stage-0 datum: both REJECT",
  "s0 continuation wrong stage", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S0, 22_000_000)]), S0, rd, "reject")
R(Y + ":73", "stage 0 deposit, continuation does not hold the margin (21999999 lovelace): both REJECT",
  "s0 continuation thin", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 21_999_999)]), S0, rd, "reject")
rd_batch = ONE(M.deposit(M.role(PARTY), M.role(PARTY), 20_000_000),
               M.deposit(M.role(CP), M.role(CP), 30_000_000))
R(Y + ":59-90", "stage 0 batched party+counterparty deposits in one apply (Marlowe applies both): both ACCEPT",
  "s0 batched deposits", M.ctx(S0, rd_batch, V0, [M.wallet_input((PARTY, CP))], [cn(SE1, 52_000_000)]), S0, rd_batch, "accept")
R(Y + ":190-191", "stage 0 timeout close, lower bound at T0, refund paid: both ACCEPT",
  "s0 timeout", M.ctx(S0, EMPTY, M.rng(T0, T0 + 1000), [], [M.refund()]), S0, EMPTY, "accept")
R(Y + ":190-191", "stage 0 timeout close before T0 (empty apply): both REJECT",
  "s0 timeout early", M.ctx(S0, EMPTY, M.rng(T0 - 2000, T0 - 1), [], [M.refund()]), S0, EMPTY, "reject")
R(Y + ":190-191", "stage 0 timeout close without the minLovelace refund to the submitter: both REJECT",
  "s0 timeout no refund", M.ctx(S0, EMPTY, M.rng(T0, T0 + 1000), [], []), S0, EMPTY, "reject")

# ---- stage 1: counterparty margin deposit ----------------------------------
rd = cp_dep()
R(Y + ":74-92", "stage 1 counterparty deposits the 30 ADA margin before T1, stage 2 continues: both ACCEPT",
  "s1 deposit", M.ctx(S1, rd, V1, [M.wallet_input((CP,))], [cn(SE1, 52_000_000)]), S1, rd, "accept")
R(Y + ":188-189", "stage 1 deposit with closed upper bound at T1: both REJECT",
  "s1 deposit at T1", M.ctx(S1, rd, M.rng(T1 - 5000, T1), [M.wallet_input((CP,))], [cn(SE1, 52_000_000)]), S1, rd, "reject")
R(Y + ":75-76", "stage 1 deposit with only the party token spent: both REJECT",
  "s1 deposit wrong token", M.ctx(S1, rd, V1, [M.wallet_input((PARTY,))], [cn(SE1, 52_000_000)]), S1, rd, "reject")
rd = cp_dep(29_999_999)
R(Y + ":79", "stage 1 deposit of 29999999 (not the margin): both REJECT",
  "s1 deposit short", M.ctx(S1, rd, V1, [M.wallet_input((CP,))], [cn(SE1, 52_000_000)]), S1, rd, "reject")
rd = cp_dep(acct=PARTY)
R(Y + ":84-85", "stage 1 deposit into the party account (case wants the counterparty account): both REJECT",
  "s1 deposit wrong account", M.ctx(S1, rd, V1, [M.wallet_input((CP,))], [cn(SE1, 52_000_000)]), S1, rd, "reject")
rd = party_dep()
R(Y + ":59-73", "stage 1 apply of the stage-0 party deposit (case already consumed): both REJECT",
  "s1 stage-0 deposit replayed", M.ctx(S1, rd, V1, [M.wallet_input((PARTY,))], [cn(SE1, 52_000_000)]), S1, rd, "reject")
rd = cp_dep()
R(Y + ":89-92", "stage 1 deposit, continuation does not hold both margins (51999999 lovelace): both REJECT",
  "s1 continuation thin", M.ctx(S1, rd, V1, [M.wallet_input((CP,))], [cn(SE1, 51_999_999)]), S1, rd, "reject")
R(Y + ":188-189", "stage 1 timeout close, lower bound at T1, refund paid: both ACCEPT",
  "s1 timeout", M.ctx(S1, EMPTY, M.rng(T1, T1 + 1000), [], [M.refund()]), S1, EMPTY, "accept")
R(Y + ":188-189", "stage 1 timeout close before T1 (empty apply): both REJECT",
  "s1 timeout early", M.ctx(S1, EMPTY, M.rng(T1 - 2000, T1 - 1), [], [M.refund()]), S1, EMPTY, "reject")

# ---- stage 2: first price window -------------------------------------------
P1 = 1_000_000
rd = choice(FIRST, ORACLE, P1)
R(Y + ":97-110", "stage 2 oracle chooses ADA/USD 1000000 inside the window, stage 3 continues carrying it: both ACCEPT",
  "s2 first price", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3(P1), 52_000_000)]), SF, rd, "accept")
R(Y + ":91-92", "stage 2 first price before the window opens: both REJECT",
  "s2 price early", M.ctx(SE1, rd, M.rng(W0 - 5000, W0 - 1), [M.wallet_input((ORACLE,))], [cn(S3(P1), 52_000_000)]), SE1, rd, "reject")
R(Y + ":186", "stage 2 first price with closed upper bound at the window end: both REJECT",
  "s2 price at window end", M.ctx(SF, rd, M.rng(W0, W1), [M.wallet_input((ORACLE,))], [cn(S3(P1), 52_000_000)]), SF, rd, "reject")
R(Y + ":98-99", "stage 2 first price with only the party token spent: both REJECT",
  "s2 price wrong token", M.ctx(SF, rd, VW, [M.wallet_input((PARTY,))], [cn(S3(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(SECOND, ORACLE, P1)
R(Y + ":103", "stage 2 choice of the USD/ADA name (case not open): both REJECT",
  "s2 wrong choice name", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(FIRST, PARTY, P1)
R(Y + ":104-106", "stage 2 first price owned by the party role (case wants the oracle): both REJECT",
  "s2 price wrong owner", M.ctx(SF, rd, VW, [M.wallet_input((PARTY,))], [cn(S3(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(FIRST, ORACLE, -1)
R(Y + ":99-100", "stage 2 first price of -1 (below the choice range): both REJECT",
  "s2 price negative", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(FIRST, ORACLE, 100_000_000_001)
R(Y + ":99-100", "stage 2 first price of 100000000001 (above the choice range): both REJECT",
  "s2 price too large", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3(P1), 52_000_000)]), SF, rd, "reject")
rd = choice(FIRST, ORACLE, P1)
R(Y + ":108-110", "stage 2 first price, continuation carries another price: both REJECT",
  "s2 continuation wrong price", M.ctx(SF, rd, VW, [M.wallet_input((ORACLE,))], [cn(S3(P1 + 1), 52_000_000)]), SF, rd, "reject")
R(Y + ":186-187", "stage 2 timeout close, both margins refunded to their roles, refund paid: both ACCEPT",
  "s2 timeout", M.ctx(SF, EMPTY, M.rng(W1, W1 + 1000), [], settle_outs(20_000_000, 30_000_000)), SF, EMPTY, "accept")
R(Y + ":186-187", "stage 2 empty apply inside the window before its end: both REJECT",
  "s2 empty in window", M.ctx(SF, EMPTY, VW, [], settle_outs(20_000_000, 30_000_000)), SF, EMPTY, "reject")

# ---- stage 3: second-window wait ---------------------------------------------
R(Y + ":109-111", "stage 3 wait ends at the second-window opening, stage 4 continues carrying the price: both ACCEPT",
  "s3 window opens", M.ctx(S3(P1), EMPTY, M.rng(WOPEN2, WOPEN2 + 1000), [], [cn(S4(P1), 52_000_000)]), S3(P1), EMPTY, "accept")
R(Y + ":109-111", "stage 3 wait ending before the second-window opening: both REJECT",
  "s3 window early", M.ctx(S3(P1), EMPTY, M.rng(WOPEN2 - 2000, WOPEN2 - 1), [], [cn(S4(P1), 52_000_000)]), S3(P1), EMPTY, "reject")
rd = choice(SECOND, ORACLE, P1)
R(Y + ":112-124", "stage 3 second price chosen during the wait (case not open): both REJECT",
  "s3 price during wait", M.ctx(S3(P1), rd, M.rng(WOPEN2 - 2000, WOPEN2 - 1), [M.wallet_input((ORACLE,))], [cn(S4(P1), 52_000_000)]), S3(P1), rd, "reject")

# ---- stage 4: second price and settlement ------------------------------------
def s4(p1, p2, party_amt, cp_amt, validity=V3, wallet=(ORACLE,), owner=ORACLE, name=SECOND, refund=True):
    outs = settle_outs(party_amt, cp_amt)
    if not refund:
        outs = outs[:-1]
    return M.ctx(S4(p1), choice(name, owner, p2), validity, [M.wallet_input(wallet)], outs)

R(Y + ":147-163", "stage 4 decrease: ADA/USD 1000000 and USD/ADA 800000 give value 80000000, party paid 40 ADA, counterparty 10 ADA, closed: both ACCEPT",
  "s4 decrease", s4(1_000_000, 800_000, 40_000_000, 10_000_000), S4(1_000_000), choice(SECOND, ORACLE, 800_000), "accept")
R(Y + ":147-163", "stage 4 decrease, party payout short by one lovelace: both REJECT",
  "s4 decrease party short", s4(1_000_000, 800_000, 39_999_999, 10_000_000), S4(1_000_000), choice(SECOND, ORACLE, 800_000), "reject")
R(Y + ":125-146", "stage 4 decrease exact division: 999999 and 1000000 give value 99999900, decrease 100 paid: both ACCEPT",
  "s4 decrease exact", s4(999_999, 1_000_000, 20_000_100, 29_999_900), S4(999_999), choice(SECOND, ORACLE, 1_000_000), "accept")
R(Y + ":148-163", "stage 4 decrease capped: USD/ADA 500000 gives value 50000000, party paid the full 50 ADA, closed: both ACCEPT",
  "s4 decrease capped", s4(1_000_000, 500_000, 50_000_000, 0), S4(1_000_000), choice(SECOND, ORACLE, 500_000), "accept")
R(Y + ":148-163", "stage 4 decrease capped, party payout short by one lovelace: both REJECT",
  "s4 decrease capped short", s4(1_000_000, 500_000, 49_999_999, 0), S4(1_000_000), choice(SECOND, ORACLE, 500_000), "reject")
R(Y + ":164-180", "stage 4 increase: USD/ADA 1100000 gives value 110000000, counterparty paid 40 ADA, party 10 ADA, closed: both ACCEPT",
  "s4 increase", s4(1_000_000, 1_100_000, 10_000_000, 40_000_000), S4(1_000_000), choice(SECOND, ORACLE, 1_100_000), "accept")
R(Y + ":165-180", "stage 4 increase capped: USD/ADA 2000000 gives value 200000000, counterparty paid the full 50 ADA, closed: both ACCEPT",
  "s4 increase capped", s4(1_000_000, 2_000_000, 0, 50_000_000), S4(1_000_000), choice(SECOND, ORACLE, 2_000_000), "accept")
R(Y + ":165-180", "stage 4 increase capped, counterparty payout short by one lovelace: both REJECT",
  "s4 increase capped short", s4(1_000_000, 2_000_000, 0, 49_999_999), S4(1_000_000), choice(SECOND, ORACLE, 2_000_000), "reject")
R(Y + ":125-182", "stage 4 value equal to the ADA asset: both 1000000 give value 100000000, both margins refunded, closed: both ACCEPT",
  "s4 equal", s4(1_000_000, 1_000_000, 20_000_000, 30_000_000), S4(1_000_000), choice(SECOND, ORACLE, 1_000_000), "accept")
R(Y + ":125-182", "stage 4 value equal, party refund short by one lovelace: both REJECT",
  "s4 equal party short", s4(1_000_000, 1_000_000, 19_999_999, 30_000_000), S4(1_000_000), choice(SECOND, ORACLE, 1_000_000), "reject")
R(Y + ":114-115", "stage 4 second price with only the party token spent: both REJECT",
  "s4 wrong token", s4(1_000_000, 1_100_000, 10_000_000, 40_000_000, wallet=(PARTY,)), S4(1_000_000), choice(SECOND, ORACLE, 1_100_000), "reject")
R(Y + ":118", "stage 4 choice of the ADA/USD name (already consumed): both REJECT",
  "s4 wrong choice name", s4(1_000_000, 1_100_000, 10_000_000, 40_000_000, name=FIRST), S4(1_000_000), choice(FIRST, ORACLE, 1_100_000), "reject")
R(Y + ":115-117", "stage 4 second price of 100000000001 (above the choice range): both REJECT",
  "s4 price too large", s4(1_000_000, 100_000_000_001, 0, 50_000_000), S4(1_000_000), choice(SECOND, ORACLE, 100_000_000_001), "reject")
R(Y + ":184", "stage 4 second price with closed upper bound at T3: both REJECT",
  "s4 price at T3", s4(1_000_000, 1_100_000, 10_000_000, 40_000_000, validity=M.rng(T3 - 5000, T3)), S4(1_000_000), choice(SECOND, ORACLE, 1_100_000), "reject")
R(Y + ":125-182", "stage 4 settlement without the minLovelace refund on close: both REJECT",
  "s4 no refund", s4(1_000_000, 1_100_000, 10_000_000, 40_000_000, refund=False), S4(1_000_000), choice(SECOND, ORACLE, 1_100_000), "reject")
R(Y + ":184-185", "stage 4 timeout close, both margins refunded to their roles, refund paid: both ACCEPT",
  "s4 timeout", M.ctx(S4(1_000_000), EMPTY, M.rng(T3, T3 + 1000), [], settle_outs(20_000_000, 30_000_000)), S4(1_000_000), EMPTY, "accept")
R(Y + ":184-185", "stage 4 timeout close, counterparty margin not refunded: both REJECT",
  "s4 timeout cp missing", M.ctx(S4(1_000_000), EMPTY, M.rng(T3, T3 + 1000), [], settle_outs(20_000_000, 0)), S4(1_000_000), EMPTY, "reject")

# ---- shape and purpose -------------------------------------------------------
rd = party_dep()
R(Y + ":59-73", "stage 0 apply carrying a deposit into the counterparty account is the stage-1 shape replayed: both REJECT",
  "s0 cp deposit early", M.ctx(S0, cp_dep(), V0, [M.wallet_input((CP,))], [cn(SE1, 52_000_000)]), S0, cp_dep(), "reject")
R(Y + ":59-73", "stage 0 apply with a non-list redeemer: both REJECT",
  "s0 integer redeemer", M.ctx(S0, C.i(5), V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), S0, C.i(5), "reject")
R(Y + ":37-189", "spending with no datum: both REJECT",
  "no datum", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)], datum_present=False), None, rd, "reject")
R(Y + ":37-189", "minting purpose has no spending clause: both REJECT",
  "minting purpose", M.ctx(S0, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)], purpose=MINT), S0, rd, "reject")

R(Y + ":74-76", "zero-case wait timeout, no input, the first-price When continues: both ACCEPT",
  "s2 empty wait timeout", M.ctx(SE1, EMPTY, M.rng(W0, W0 + 1000), [], [cn(SF, 52_000_000)]), SE1, EMPTY, "accept")
rd = ONE(M.choice(ORACLE, FIRST, 1_000_000), M.choice(ORACLE, SECOND, 800_000))
R(Y + ":77-149", "batched ADA/USD and USD/ADA choices in one apply at the first-price When (Marlowe applies both and settles, party paid 40 ADA, counterparty 10 ADA): both ACCEPT",
  "s2 batched prices", M.ctx(SF, rd, M.rng(WOPEN2, WOPEN2 + 5000), [M.wallet_input((ORACLE,))], settle_outs(40_000_000, 10_000_000)), SF, rd, "accept")
rd = party_dep()
R(Y + ":41-61", "creation datum still carrying the three Lets, party margin deposit, stage 1 continues: both ACCEPT",
  "s0 let datum deposit", M.ctx(SLET, rd, V0, [M.wallet_input((PARTY,))], [cn(S1, 22_000_000)]), SLET, rd, "accept")
R(Y + ":41-50", "creation datum still carrying the three Lets, empty apply reduces the Lets, stage 0 continues: both ACCEPT",
  "s0 let datum empty", M.ctx(SLET, EMPTY, V0, [], [M.continuation(S0, 2_000_000)]), SLET, EMPTY, "accept")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
