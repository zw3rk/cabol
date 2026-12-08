# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-081-cardano-ctf-aiken-challenges
#   original: Invariant-0/cardano-ctf @ 43de1e4186674f10563f30b29cc2bc1f743cf30d : bank_10_transfer/validators/bank.ak
#   fetched blob sha: 7bb3dfc0b52437db5cd082b53c464b0969edc91c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 682a8305b27be887940bf44fc5f36f1623ffb4f92858f0d4af433ac0938dea76 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the spend handler takes _datum: Option<Data> and never reads it, bank.ak:16)
#   redeemer: none (the spend handler takes _redeemer: Void and never reads it, bank.ak:17; rows feed Void = Constr 0 [])
# WIRE-DATUM: Constr(tags=0;arity=1)|int|none @ bank.ak:15-20
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ bank.ak:15-20
#   row 1: bank.ak:111-133
#   row 2: bank.ak:111-133
#   row 3: bank.ak:157-161
#   row 4: bank.ak:111-133
#   row 5: bank.ak:29-35
#   row 6: bank.ak:25-27
#   row 7: bank.ak:49-59
#   row 8: bank.ak:40-48
#   row 9: bank.ak:15-20
#   row 10: bank.ak:15-20
#   row 11: bank.ak:23-24
#   row 12: bank.ak:23-24
#   row 13: bank.ak:23-24
#   row 14: bank.ak:119-129
#   row 15: bank.ak:37-38
#   row 16: bank.ak:37-38
#   row 17: bank.ak:30-35
#   row 18: bank.ak:134-153
#   row 19: bank.ak:150-151
#   row 20: bank.ak:65-66
#   row 21: bank.ak:73-110
#   row 22: bank.ak:73-110
#   row 23: bank.ak:160
#   row 24: bank.ak:131
#   row 25: bank.ak:131
#   row 26: bank.ak:160
#   row 27: bank.ak:125-129
#   row 28: bank.ak:119-123
#   row 29: bank.ak:115
#   row 30: bank.ak:117
#   row 31: bank.ak:50-58
#   row 32: bank.ak:59
#   row 33: bank.ak:59
#   row 34: bank.ak:59
#   row 35: bank.ak:112
#   row 36: bank.ak:135-136
#   row 37: bank.ak:65-66
#   row 38: bank.ak:142
#   row 39: bank.ak:141
#   row 40: bank.ak:135-136
#   row 41: bank.ak:144-148
#   row 42: bank.ak:150
#   row 43: bank.ak:151
#   row 44: bank.ak:139
#   row 45: bank.ak:160
#   row 46: bank.ak:106
#   row 47: bank.ak:108
#   row 48: bank.ak:82
#   row 49: bank.ak:84-88
#   row 50: bank.ak:89-93
#   row 51: bank.ak:95-99
#   row 52: bank.ak:100-104
#   row 53: bank.ak:74
#   row 54: bank.ak:74
#   row 55: bank.ak:154
#   row 56: bank.ak:30-34
#   row 57: bank.ak:35
#   row 58: bank.ak:35
#   row 59: bank.ak:27
#   row 60: bank.ak:25-26
#   row 61: bank.ak:23-24
#   row 62: bank.ak:23-24
#   row 63: bank.ak:23-24
#   row 64: bank.ak:23-24
#   row 65: bank.ak:23-24
#   row 66: bank.ak:23-24
#   row 67: bank.ak:23-24
#   row 68: bank.ak:23-24
#   row 69: bank.ak:23-24
#   row 70: bank.ak:49-58
#   row 71: bank.ak:119-123
#   row 72: bank.ak:125-129
#   row 73: bank.ak:164-166
#   row 74: bank.ak:164-166
#!/usr/bin/env python3
"""Value battery CU-081 Cardano CTF bank_10_transfer (bank.ak) (adabasic).

Oracle: pinned original bank.ak @ 43de1e41 (lib/types.ak and lib/utils.ak
of the same commit, stdlib find_script_outputs/tokens/quantity_of from
aiken-lang/stdlib v2). validator bank(config_policy_id) spend: the datum
(Option<Data>) and the redeemer (Void) are ignored (:15-20). The config
UTxO is the first reference input holding exactly one (config_policy_id,
"CONFIG") token with an inline ConfigDatum Constr 0 [bank, account
credential]; the bank is the single script input and output at the spent
input's script credential (:25-35), fund_difference is the change in the
bank's lovelace only (:37-38,63); the account UTxOs are those at the
account credential (:40-58), dispatched by their number: 0 opens an
account (exactly one "A" token minted, :134-153), 1 deposits or withdraws
(:111-133), 2 transfers (:73-110), 3 or more fail (:154); the first account
output's balance must be >= 0 (:157-161); any other purpose runs
else(_) { fail } (:164-166).

Instance: ConfigPolicyId = 0xc0*28 travels in the --params sidecar
(generated here at runtime). Bank credential 0x5c*28, account credential
0xac*28.

Dual-verdict rows: each row carries the ORIGINAL's verdict (bank.ak and
its two lib files, one cite per row) and the ARTIFACT's documented
verdict; the harness asserts the artifact behaves as documented at default
and -O1. Every row agrees (no disclosed difference).

NOT BATTERY-WITNESSED (not claimed): ConfigDatum/AccountDatum with extra
trailing fields or a non-byte owner (the artifact decodes exact two-field
records; the source reads only the fields it touches); a duplicated own
out-ref (ledger-unreachable; first match like list.find); the redeemer is
never varied (Void is the only wire shape).
"""
import json as _json
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-081-cardano-ctf-aiken-challenges"
TAG = "cu081"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

BANK_H = bytes.fromhex("5c" * 28)      # bank script credential
ACC_H = bytes.fromhex("ac" * 28)       # account script credential (ConfigDatum)
OTHER_ACC_H = bytes.fromhex("ad" * 28)
CFG_POL = bytes.fromhex("c0" * 28)     # config_policy_id parameter
OTHER_POL = bytes.fromhex("e0" * 28)
LATE_POL = bytes.fromhex("f0" * 28)
EARLY_POL = bytes.fromhex("0a" * 28)
K_USER = bytes.fromhex("b0" * 28)
TX_OWN = bytes.fromhex("01" * 32)
TX_X = bytes.fromhex("02" * 32)
TX_CFG = bytes.fromhex("03" * 32)
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu081.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"ConfigPolicyId": CFG_POL.hex()}, f)

M = 1_000_000
RD = C.Constr(0, ())                   # Void redeemer (bank.ak:17)
DAT = C.Constr(0, (C.i(1),))           # arbitrary own datum (ignored, bank.ak:16)
I7 = C.i(7)
BAD = C.i(5)                           # a malformed ConfigDatum/AccountDatum

def _addr(kind, h, stake=False):
    cred = C.Constr(kind, (C.b(h),))
    st = (C.just(C.Constr(0, (C.Constr(0, (C.b(bytes.fromhex("99" * 28)),)),)))
          if stake else C.nothing())
    return C.Constr(0, (cred, st))

def _val(lov, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))

def _datum(d):
    if d is None:
        return C.Constr(0, ())
    if d == "hash":
        return C.Constr(1, (C.b(bytes([0xEE]) * 32),))
    return C.Constr(2, (d,))

def _out(addr, value, datum=None):
    return C.Constr(0, (addr, value, _datum(datum), C.nothing()))

def _in(tx, ix, out):
    return C.Constr(0, (C.tx_out_ref(tx, ix), out))

def acct(bal, owner=K_USER):
    return C.Constr(0, (C.i(bal), C.b(owner)))

def cfgd(bank=BANK_H, acc=ACC_H):
    return C.Constr(0, (C.b(bank), C.b(acc)))

def tok(q, extra=(), pol=ACC_H, name=b"A"):
    """Account-policy token list: `q` units of name (0 = absent) + extras."""
    toks = ([(name, q)] if q else []) + list(extra)
    return [(pol, toks)] if toks else []

def bank_in(lov=10 * M, ix=0, stake=False, assets=()):
    return _in(TX_OWN, ix, _out(_addr(1, BANK_H, stake), _val(lov, assets), DAT))

def bank_out(lov, stake=False, assets=()):
    return _out(_addr(1, BANK_H, stake), _val(lov, assets), DAT)

def acc_in(ix, bal, token=1, datum="ok", stake=False, assets=None, lov=2 * M):
    d = acct(bal) if datum == "ok" else datum
    a = tok(token) if assets is None else assets
    return _in(TX_X, ix, _out(_addr(1, ACC_H, stake), _val(lov, a), d))

def acc_out(bal, token=1, datum="ok", stake=False, assets=None, lov=2 * M):
    d = acct(bal) if datum == "ok" else datum
    a = tok(token) if assets is None else assets
    return _out(_addr(1, ACC_H, stake), _val(lov, a), d)

def cfg_in(ix=0, pol=CFG_POL, qty=1, datum="ok", name=b"CONFIG", lov=2 * M):
    d = cfgd() if datum == "ok" else datum
    return _in(TX_CFG, ix, _out(_addr(0, K_USER), _val(lov, [(pol, [(name, qty)])]), d))

def plain_ref(ix=9):
    return _in(TX_CFG, ix, _out(_addr(0, K_USER), _val(2 * M), None))

def user_in(ix, lov=5 * M, assets=()):
    return _in(TX_X, ix, _out(_addr(0, K_USER), _val(lov, assets), None))

def mint(*entries):
    """mint value: (policy, [(name, qty)]) entries, no ADA (V3 mint field)."""
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for p, toks in entries))

def S(ins=None, refs=None, outs=None, mnt=None, datum=DAT, purpose=None):
    """One bank spend: defaults are a deposit of 3000000 on an account of
    balance 4000000 (one bank input at the own ref, one account input)."""
    ins = [bank_in(), acc_in(1, 4 * M)] if ins is None else ins
    refs = [cfg_in()] if refs is None else refs
    outs = [bank_out(13 * M), acc_out(7 * M)] if outs is None else outs
    info = C.tx_info(inputs=ins, reference_inputs=refs, outputs=outs, mint=mnt)
    si = (C.spending_script_info(TX_OWN, 0, datum) if purpose is None
          else purpose)
    return C.script_context(info, RD, si)

A1 = mint((ACC_H, [(b"A", 1)]))
MINT_P = C.minting_script_info(bytes([5]) * 28)
REWARD_P = C.rewarding_script_info()
# a transfer of 4000000 + 6000000 between two accounts
TR_INS = [bank_in(), acc_in(1, 4 * M), acc_in(2, 6 * M)]
# opening a new account with a 3000000 deposit
OP_INS = [bank_in()]

MT_ASSETS = [(EARLY_POL, [(b"X", 3)]), (ACC_H, [(b"B", 5), (b"A", 1), (b"C", 9)]),
             (LATE_POL, [(b"Y", 1)])]
EXTRA = [(OTHER_POL, [(b"X", 5)])]
USER_OUT = _out(_addr(0, K_USER), _val(1 * M), None)
CFG_OTHER = cfgd(acc=OTHER_ACC_H)
OWN_AT_KEY = _in(TX_OWN, 0, _out(_addr(0, K_USER), _val(10 * M), DAT))

cases = [
    ("acc-deposit-existing-account", S(), DAT, RD, "accept", "accept"),  # bank.ak:111-133 balance 4000000 + fund 3000000 = 7000000, tokens present, nothing minted
    ("acc-withdraw-partial", S(outs=[bank_out(8 * M), acc_out(2 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:111-133 fund_difference -2000000 so balance 2000000
    ("acc-withdraw-to-zero", S(outs=[bank_out(6 * M), acc_out(0)]), DAT, RD, "accept", "accept"),  # bank.ak:157-161 the whole balance withdrawn, 0 >= 0
    ("acc-no-funds-moved", S(outs=[bank_out(10 * M), acc_out(4 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:111-133 fund_difference 0 and the balance unchanged
    ("acc-bank-output-with-stake-part", S(outs=[bank_out(13 * M, stake=True), acc_out(7 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:29-35 find_script_outputs matches the script credential only
    ("acc-bank-input-with-stake-part", S(ins=[bank_in(stake=True), acc_in(1, 4 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:25-27 the own credential is the payment part only
    ("acc-account-output-with-stake-part", S(outs=[bank_out(13 * M), acc_out(7 * M, stake=True)]), DAT, RD, "accept", "accept"),  # bank.ak:49-59 account output selected by script credential only
    ("acc-account-input-with-stake-part", S(ins=[bank_in(), acc_in(1, 4 * M, stake=True)]), DAT, RD, "accept", "accept"),  # bank.ak:40-48 account input selected by script credential only
    ("acc-spent-datum-ignored", S(datum=I7), I7, RD, "accept", "accept"),  # bank.ak:15-20 the bank datum is _datum: Option<Data> and never read
    ("acc-spent-datum-absent", S(datum=None), None, RD, "accept", "accept"),  # bank.ak:15-20 a datum-less spend is fine, the datum is Option<Data> and ignored
    ("acc-config-not-first-reference-input", S(refs=[plain_ref(8), cfg_in(7)]), DAT, RD, "accept", "accept"),  # bank.ak:23-24 get_config_datum scans the reference inputs
    ("acc-config-quantity-two-skipped", S(refs=[cfg_in(7, qty=2, datum=CFG_OTHER), cfg_in(8)]), DAT, RD, "accept", "accept"),  # bank.ak:23-24 a holder with quantity 2 fails == 1 and is skipped, the next one is used
    ("acc-config-first-holder-wins", S(refs=[cfg_in(7), cfg_in(8, datum=CFG_OTHER)]), DAT, RD, "accept", "accept"),  # bank.ak:23-24 list.find takes the first holder, the later one is never read
    ("acc-account-value-multi-token-policy", S(ins=[bank_in(), acc_in(1, 4 * M, assets=MT_ASSETS)], outs=[bank_out(13 * M), acc_out(7 * M, assets=MT_ASSETS)]), DAT, RD, "accept", "accept"),  # bank.ak:119-129 quantity_of finds "A" among other policies and other names of the account policy
    ("acc-bank-input-extra-tokens-ignored", S(ins=[bank_in(assets=EXTRA), acc_in(1, 4 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:37-38 only lovelace_of the bank UTxO is read, native tokens that vanish are not
    ("acc-bank-output-extra-tokens-ignored", S(outs=[bank_out(13 * M, assets=EXTRA), acc_out(7 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:37-38 only lovelace_of the bank output is read
    ("acc-unrelated-user-input-and-output", S(ins=[bank_in(), user_in(3), acc_in(1, 4 * M)], outs=[USER_OUT, bank_out(13 * M), acc_out(7 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:30-35 other inputs and outputs, even before the account output, are ignored
    ("acc-open-account-deposit", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M)], mnt=A1), DAT, RD, "accept", "accept"),  # bank.ak:134-153 one account token minted, balance 3000000 == fund_difference
    ("acc-open-account-empty", S(ins=OP_INS, outs=[bank_out(10 * M), acc_out(0)], mnt=A1), DAT, RD, "accept", "accept"),  # bank.ak:150-151 opening with no deposit, fund 0 >= 0 and balance 0
    ("acc-open-account-other-policy-also-minted", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M)], mnt=mint((ACC_H, [(b"A", 1)]), (OTHER_POL, [(b"X", 5)]))), DAT, RD, "accept", "accept"),  # bank.ak:65-66 tokens() reads only the account policy, another minted policy is ignored
    ("acc-transfer-two-accounts", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(1 * M), acc_out(9 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:73-110 4000000 + 6000000 == 1000000 + 9000000, fund 0
    ("acc-transfer-no-change", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(4 * M), acc_out(6 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:73-110 both balances unchanged
    ("acc-transfer-second-output-negative", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(11 * M), acc_out(-1 * M)]), DAT, RD, "accept", "accept"),  # bank.ak:160 only the FIRST account output is checked >= 0 and the sums are conserved
    ("rej-deposit-balance-not-updated", S(outs=[bank_out(13 * M), acc_out(4 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:131 funds moved +3000000 but the balance stays 4000000
    ("rej-deposit-balance-too-high", S(outs=[bank_out(13 * M), acc_out(7 * M + 1)]), DAT, RD, "reject", "reject"),  # bank.ak:131 balance rises by 3000001 for a 3000000 deposit
    ("rej-withdraw-below-zero", S(outs=[bank_out(5 * M), acc_out(-1 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:160 the balance equation holds at -1000000 but balance >= 0 fails
    ("rej-oneinput-account-output-lacks-token", S(outs=[bank_out(13 * M), acc_out(7 * M, token=0)]), DAT, RD, "reject", "reject"),  # bank.ak:125-129 the account output has no account token
    ("rej-oneinput-account-input-lacks-token", S(ins=[bank_in(), acc_in(1, 4 * M, token=0)]), DAT, RD, "reject", "reject"),  # bank.ak:119-123 the spent account UTxO has no account token
    ("rej-oneinput-second-account-output", S(outs=[bank_out(13 * M), acc_out(7 * M), acc_out(0)]), DAT, RD, "reject", "reject"),  # bank.ak:115 list.is_empty(more_account_outputs) fails
    ("rej-oneinput-mints-account-token", S(mnt=A1), DAT, RD, "reject", "reject"),  # bank.ak:117 an account token is minted in a deposit
    ("rej-no-account-output", S(outs=[bank_out(13 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:50-58 expect [account_output, ..more] fails
    ("rej-account-output-no-datum", S(outs=[bank_out(13 * M), acc_out(7 * M, datum=None)]), DAT, RD, "reject", "reject"),  # bank.ak:59 get_account_datum needs an inline datum
    ("rej-account-output-datum-hash", S(outs=[bank_out(13 * M), acc_out(7 * M, datum="hash")]), DAT, RD, "reject", "reject"),  # bank.ak:59 a datum hash is not an inline datum
    ("rej-account-output-datum-malformed", S(outs=[bank_out(13 * M), acc_out(7 * M, datum=BAD)]), DAT, RD, "reject", "reject"),  # bank.ak:59 the inline datum is the integer 5, not an AccountDatum
    ("rej-account-input-datum-malformed", S(ins=[bank_in(), acc_in(1, 4 * M, datum=BAD)]), DAT, RD, "reject", "reject"),  # bank.ak:112 the spent account UTxO carries a malformed datum
    ("rej-open-no-mint", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:135-136 expect [Pair(..)] = minted_account_tokens fails on nothing minted
    ("rej-open-mint-other-policy-only", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M)], mnt=mint((OTHER_POL, [(b"A", 1)]))), DAT, RD, "reject", "reject"),  # bank.ak:65-66 the account policy has no minted tokens
    ("rej-open-mint-quantity-two", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M, token=2)], mnt=mint((ACC_H, [(b"A", 2)]))), DAT, RD, "reject", "reject"),  # bank.ak:142 minted_quantity == 1 fails
    ("rej-open-mint-wrong-name", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M)], mnt=mint((ACC_H, [(b"B", 1)]))), DAT, RD, "reject", "reject"),  # bank.ak:141 the minted token is "B", not account_token_name "A"
    ("rej-open-mint-two-names", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M)], mnt=mint((ACC_H, [(b"A", 1), (b"B", 1)]))), DAT, RD, "reject", "reject"),  # bank.ak:135-136 two names under the account policy, expect a single Pair fails
    ("rej-open-output-lacks-token", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M, token=0)], mnt=A1), DAT, RD, "reject", "reject"),  # bank.ak:144-148 the minted token does not reach the account output
    ("rej-open-with-withdrawal", S(ins=OP_INS, outs=[bank_out(9 * M), acc_out(0)], mnt=A1), DAT, RD, "reject", "reject"),  # bank.ak:150 opening while the bank pays out 1000000, fund_difference >= 0 fails
    ("rej-open-balance-not-deposit", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M - 1)], mnt=A1), DAT, RD, "reject", "reject"),  # bank.ak:151 balance 2999999 differs from the deposit 3000000
    ("rej-open-second-account-output", S(ins=OP_INS, outs=[bank_out(13 * M), acc_out(3 * M), acc_out(0)], mnt=A1), DAT, RD, "reject", "reject"),  # bank.ak:139 list.is_empty(more_account_outputs) fails
    ("rej-transfer-first-output-negative", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(-1 * M), acc_out(11 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:160 the first account output has balance -1000000 with conserved sums
    ("rej-transfer-balance-not-conserved", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(1 * M), acc_out(9 * M + 1)]), DAT, RD, "reject", "reject"),  # bank.ak:106 outputs sum to 10000001 against inputs 10000000
    ("rej-transfer-funds-moved", S(ins=TR_INS, outs=[bank_out(10 * M + 1000), acc_out(1 * M), acc_out(9 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:108 fund_difference == 0 fails with the bank up 1000 lovelace
    ("rej-transfer-mints-token", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(1 * M), acc_out(9 * M)], mnt=A1), DAT, RD, "reject", "reject"),  # bank.ak:82 an account token is minted in a transfer
    ("rej-transfer-first-input-lacks-token", S(ins=[bank_in(), acc_in(1, 4 * M, token=0), acc_in(2, 6 * M)], outs=[bank_out(10 * M), acc_out(1 * M), acc_out(9 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:84-88 the first spent account UTxO has no token
    ("rej-transfer-second-input-lacks-token", S(ins=[bank_in(), acc_in(1, 4 * M), acc_in(2, 6 * M, token=0)], outs=[bank_out(10 * M), acc_out(1 * M), acc_out(9 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:89-93 the second spent account UTxO has no token
    ("rej-transfer-first-output-lacks-token", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(1 * M, token=0), acc_out(9 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:95-99 the first account output has no token
    ("rej-transfer-second-output-lacks-token", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(1 * M), acc_out(9 * M, token=0)]), DAT, RD, "reject", "reject"),  # bank.ak:100-104 the second account output has no token
    ("rej-transfer-only-one-account-output", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(10 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:74 expect [account_output2] = more_account_outputs fails
    ("rej-transfer-three-account-outputs", S(ins=TR_INS, outs=[bank_out(10 * M), acc_out(1 * M), acc_out(9 * M), acc_out(0)]), DAT, RD, "reject", "reject"),  # bank.ak:74 a third account output fails the single-element pattern
    ("rej-three-account-inputs", S(ins=TR_INS + [acc_in(3, 1 * M)], outs=[bank_out(10 * M), acc_out(1 * M), acc_out(10 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:154 more than two account inputs not supported
    ("rej-two-bank-inputs", S(ins=[bank_in(), bank_in(ix=5), acc_in(1, 4 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:30-34 expect [_bank_input] fails with a second input at the bank credential
    ("rej-no-bank-output", S(outs=[acc_out(7 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:35 expect [bank_output] fails with no output at the bank credential
    ("rej-two-bank-outputs", S(outs=[bank_out(13 * M), bank_out(0), acc_out(7 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:35 expect [bank_output] fails with two outputs at the bank credential
    ("rej-spent-input-not-a-script", S(ins=[OWN_AT_KEY, acc_in(1, 4 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:27 expect Script(own_credential) fails for a pubkey address
    ("rej-own-input-missing", S(ins=[bank_in(ix=5), acc_in(1, 4 * M)]), DAT, RD, "reject", "reject"),  # bank.ak:25-26 expect Some(own_input) fails, no input has the spent out-ref
    ("rej-config-missing", S(refs=[]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 expect Some(config_input) fails with no reference input
    ("rej-config-wrong-policy", S(refs=[cfg_in(pol=OTHER_POL)]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 a CONFIG token of another policy is not the config
    ("rej-config-wrong-token-name", S(refs=[cfg_in(name=b"CONFIG2")]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 the config policy holds another token name
    ("rej-config-quantity-two-only", S(refs=[cfg_in(qty=2)]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 the only holder has quantity 2, the == 1 test fails
    ("rej-config-in-regular-input-only", S(refs=[], ins=[bank_in(), acc_in(1, 4 * M), cfg_in(9)]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 get_config_datum reads reference_inputs only
    ("rej-config-first-holder-without-inline-datum", S(refs=[cfg_in(7, datum="hash"), cfg_in(8)]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 list.find stops at the first holder, a datum hash fails expect InlineDatum
    ("rej-config-first-holder-no-datum", S(refs=[cfg_in(7, datum=None), cfg_in(8)]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 the first holder has no datum at all
    ("rej-config-first-holder-wrong-credential", S(refs=[cfg_in(7, datum=CFG_OTHER), cfg_in(8)]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 the first holder is final, its account credential matches no account output
    ("rej-config-datum-malformed", S(refs=[cfg_in(datum=BAD)]), DAT, RD, "reject", "reject"),  # bank.ak:23-24 the config datum is the integer 5, not a ConfigDatum
    ("rej-config-names-other-account-credential", S(refs=[cfg_in(datum=CFG_OTHER)]), DAT, RD, "reject", "reject"),  # bank.ak:49-58 the real account UTxOs are no longer account outputs, expect [account_output, ..] fails
    ("rej-account-token-other-policy", S(ins=[bank_in(), acc_in(1, 4 * M, assets=[(OTHER_POL, [(b"A", 1)])])]), DAT, RD, "reject", "reject"),  # bank.ak:119-123 an "A" token of another policy is not the account token
    ("rej-account-output-token-other-name", S(outs=[bank_out(13 * M), acc_out(7 * M, assets=[(ACC_H, [(b"B", 1)])])]), DAT, RD, "reject", "reject"),  # bank.ak:125-129 the account policy holds only "B"
    ("rej-purpose-minting", S(purpose=MINT_P), None, RD, "reject", "reject"),  # bank.ak:164-166 else(_) { fail } for a Minting purpose
    ("rej-purpose-rewarding", S(purpose=REWARD_P), None, RD, "reject", "reject"),  # bank.ak:164-166 else(_) { fail } for a Rewarding purpose
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
