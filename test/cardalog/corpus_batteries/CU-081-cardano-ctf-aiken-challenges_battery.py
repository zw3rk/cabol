# PROVENANCE (lane w3d3 pass 3, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-081-cardano-ctf-aiken-challenges):
#   unit: CU-081-cardano-ctf-aiken-challenges
#   original: Invariant-0/cardano-ctf @ 43de1e4186674f10563f30b29cc2bc1f743cf30d : bank_10_transfer/validators/bank.ak
#   fetched blob sha: 7bb3dfc0b52437db5cd082b53c464b0969edc91c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 682a8305b27be887940bf44fc5f36f1623ffb4f92858f0d4af433ac0938dea76 (== SOURCE.md cardalog pin and fetch manifest row)
# LIBRARY FILES: bank.ak imports lib/types.ak and lib/utils.ak (ConfigDatum,
# AccountDatum, account_token_name = "A", config_token_name = "CONFIG",
# get_config_datum, get_account_datum). They are not part of the pinned blob;
# they were read at the same commit 43de1e41 (bank_10_transfer/lib/) and are
# cited here as utils.ak:LINES / types.ak:LINES. stdlib find_script_outputs and
# tokens were read from aiken-lang/stdlib v2.
# DEPLOYMENT: the source validator is parameterised over config_policy_id:
# PolicyId (bank.ak:14). `:- param(config_policy, bytes)` is bound from the
# sidecar CU-081-cardano-ctf-aiken-challenges.params.json (SUB-PARAM-1;
# deployment configuration, never a source literal); the battery instantiates
# config_policy = c0*28 (sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 pass 3): tx_ref_input/3
# config scan with a first-holder index gate, own_script_hash/3 + own_out_ref/3
# own-input binding, count_all over script inputs/outputs by credential,
# out_inline_datum/2 + strict decode_data/2 casts, tx_mint_data/2 + map_entry
# folds for the mint under the account policy, and one flow/8 clause per
# account-input count (2 transfer, 1 deposit/withdraw, 0 open).
# WIRE SHAPE (verified row-by-row against the fetched original bank.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   spend(_datum: Option<Data>, _redeemer: Void, own_ref: OutputReference, tx) (bank.ak:15-20):
#   the datum is never read, the redeemer is Void (Constr 0 []); ConfigDatum
#   and AccountDatum are Constr 0 inline datums at the reference/account
#   UTxOs (types.ak:3-14, bank.ak:23, :59)
# WIRE-DATUM: none | Constr(tags=9;arity=1) @ bank.ak:16
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ bank.ak:17
#   row 1: bank.ak:111-133 (one account input: 4000000 + 3000000 = 7000000: both ACCEPT)
#   row 2: bank.ak:131 (fund_difference -2000000 lowers the balance to 2000000: both ACCEPT)
#   row 3: bank.ak:157-161 (withdraw the whole balance, 0 >= 0: both ACCEPT)
#   row 4: bank.ak:131 (fund_difference 0, balance unchanged: both ACCEPT)
#   row 5: bank.ak:29-35 (find_script_outputs matches the payment credential only: both ACCEPT)
#   row 6: bank.ak:49-59 (account output selected by script credential only: both ACCEPT)
#   row 7: bank.ak:15-20 (bank datum is _datum and never read: both ACCEPT)
#   row 8: utils.ak:12-26 (config holder found anywhere in the reference inputs: both ACCEPT)
#   row 9: utils.ak:19-21 (quantity 2 fails == 1 and is skipped; the next exact holder is used: both ACCEPT)
#   row 10: bank.ak:131 (funds +3000000 but balance unchanged: both REJECT)
#   row 11: bank.ak:131 (balance rises by 3000001 for a 3000000 deposit: both REJECT)
#   row 12: bank.ak:160 (balance equation holds at -1000000, balance >= 0 fails: both REJECT)
#   row 13: bank.ak:124-129 (account output holds no account token: both REJECT)
#   row 14: bank.ak:118-123 (spent account UTxO holds no account token: both REJECT)
#   row 15: bank.ak:114-115 (list.is_empty(more_account_outputs) fails: both REJECT)
#   row 16: bank.ak:116-117 (account token minted in a deposit: both REJECT)
#   row 17: bank.ak:49-58 (no output at the account credential: both REJECT)
#   row 18: bank.ak:59 (account output without a datum: both REJECT)
#   row 19: bank.ak:59 (account output with a datum hash: both REJECT)
#   row 20: bank.ak:59 (account output inline datum is the integer 5: both REJECT)
#   row 21: bank.ak:112 (spent account UTxO has a malformed datum: both REJECT)
#   row 22: bank.ak:134-153 (one token A minted, balance 3000000 = fund_difference: both ACCEPT)
#   row 23: bank.ak:150-151 (open with no deposit: 0 >= 0 and balance 0 == 0: both ACCEPT)
#   row 24: bank.ak:135-136 (nothing minted: expect [Pair(..)] fails: both REJECT)
#   row 25: bank.ak:65-66 (only an unrelated policy minted: both REJECT)
#   row 26: bank.ak:142 (two account tokens minted: both REJECT)
#   row 27: bank.ak:141 (minted token named B, not A: both REJECT)
#   row 28: bank.ak:135-136 (two token names minted under the account policy: both REJECT)
#   row 29: bank.ak:144-148 (minted token does not reach the account output: both REJECT)
#   row 30: bank.ak:149-150 (opening while the bank pays out: fund_difference >= 0 fails: both REJECT)
#   row 31: bank.ak:151 (balance 2999999 differs from the deposit 3000000: both REJECT)
#   row 32: bank.ak:138-139 (second account output while opening: both REJECT)
#   row 33: bank.ak:73-110 (4000000 + 6000000 == 1000000 + 9000000, fund_difference 0: both ACCEPT)
#   row 34: bank.ak:106 (balances unchanged: both ACCEPT)
#   row 35: bank.ak:160 (only the first account output is checked >= 0; sums conserved: both ACCEPT)
#   row 36: bank.ak:160 (first account output -1000000 with conserved sums: both REJECT)
#   row 37: bank.ak:106 (outputs 10000001 vs inputs 10000000: both REJECT)
#   row 38: bank.ak:107-108 (bank gains 1000 lovelace in a transfer: both REJECT)
#   row 39: bank.ak:81-82 (account token minted in a transfer: both REJECT)
#   row 40: bank.ak:84-88 (first account input without token: both REJECT)
#   row 41: bank.ak:89-93 (second account input without token: both REJECT)
#   row 42: bank.ak:95-99 (first account output without token: both REJECT)
#   row 43: bank.ak:100-104 (second account output without token: both REJECT)
#   row 44: bank.ak:74 (two account inputs, one account output: both REJECT)
#   row 45: bank.ak:74 (three account outputs with two account inputs: both REJECT)
#   row 46: bank.ak:154 (more than two account inputs not supported: both REJECT)
#   row 47: bank.ak:30-34 (second input at the bank credential: both REJECT)
#   row 48: bank.ak:35 (no output at the bank credential: both REJECT)
#   row 49: bank.ak:35 (two outputs at the bank credential: both REJECT)
#   row 50: bank.ak:27 (the spent UTxO sits at a pubkey address: both REJECT)
#   row 51: bank.ak:25-26 (no input has the spent out-ref: both REJECT)
#   row 52: utils.ak:12-26 (no reference input holds the config token: both REJECT)
#   row 53: utils.ak:19-21 (CONFIG token of another policy: both REJECT)
#   row 54: utils.ak:19-21 (the only config holder has quantity 2: both REJECT)
#   row 55: bank.ak:23-24 (config token in a regular input, not a reference input: both REJECT)
#   row 56: utils.ak:16-23 (first holder carries a datum hash; list.find stops there: both REJECT)
#   row 57: utils.ak:23-24 (config datum is the integer 5: both REJECT)
#   row 58: bank.ak:49-58 (config names another account credential: both REJECT)
#   row 59: bank.ak:164-166 (Minting purpose runs else(_) { fail }: both REJECT)
#   row 60: bank.ak:164-166 (Rewarding purpose runs else(_) { fail }: both REJECT)
#   row 61: bank.ak:40-48 (inputs filtered by credential, position irrelevant: both ACCEPT)
#   row 62: bank.ak:73-110 (transfer with an unrelated input: both ACCEPT)
#   row 63: bank.ak:49-59 (output order is free; the account outputs are filtered by credential: both ACCEPT)
#   row 64: bank.ak:134-153 (unrelated outputs do not matter: both ACCEPT)
#   row 65: utils.ak:23-24 (first holder decides, malformed datum rejects: both REJECT)
#   row 66: bank.ak:59-60 (the FIRST account output carries the balance >= 0 check: both REJECT)
#   row 67: bank.ak:65-66 (unrelated mint under another policy is not an account token: both ACCEPT)
#   row 68: bank.ak:65-66 (mint under another policy is no account token: both ACCEPT)
"""Battery CU-081 Cardano CTF bank (bank_10_transfer), CardaLog open-world.

Oracle: pinned original bank.ak @ 43de1e41 with its library files lib/types.ak
and lib/utils.ak read at the same commit. Each row's `orig` verdict is derived
from the cited original lines, never from the artifact.

bank(config_policy_id) spend(_datum: Option<Data>, _redeemer: Void, own_ref,
tx) (bank.ak:14-20) is dispatched by the NUMBER OF ACCOUNT INPUTS (:71-155):
two = transfer (:73-110), one = deposit/withdraw (:111-133), none = open an
account (:134-153), more = fail (:154). The else(_) arm (:164-166) rejects
every other purpose.

Ledger layout used by every row: the bank UTxO (script credential BANKH,
10 ADA) is the spent input; account UTxOs sit at ACCH and carry the account
token (ACCH, "A"); the config UTxO is a reference input holding the config
token (CFGPOL, "CONFIG") with the inline ConfigDatum (utils.ak:12-26).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-081-cardano-ctf-aiken-challenges"
TAG = "cu081"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

CFGPOL = bytes([0xC0]) * 28      # config_policy_id (sidecar value)
BANKH = bytes([0x5C]) * 28       # bank script credential
ACCH = bytes([0xAC]) * 28        # account script credential (also the account policy)
OTHERH = bytes([0x0E]) * 28
KEYH = bytes([0x99]) * 28
OTHERPOL = bytes([0xD0]) * 28
OWNTX = bytes([0xAA]) * 32
ACCTX = bytes([0xA1]) * 32
CFGTX = bytes([0xCF]) * 32
FEETX = bytes([0xFE]) * 32
CONFIG = b"CONFIG"
TOKA = b"A"

VOID = C.Constr(0, ())
NODATUM = C.Constr(0, ())


def inline(d):
    return C.Constr(2, (d,))


def hashed():
    return C.Constr(1, (C.b(bytes([0x77]) * 32),))


def val(lovelace, assets=()):
    pols = {}
    for pol, name, qty in assets:
        pols.setdefault(pol, []).append((name, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in pols.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def mintv(*entries):
    pols = {}
    for pol, name, qty in entries:
        pols.setdefault(pol, []).append((name, qty))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for pol, toks in pols.items()))


def script_addr(h, stake=False):
    st = (C.just(C.Constr(0, (C.Constr(0, (C.b(bytes([0x42]) * 28),)),))) if stake
          else C.nothing())
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def key_addr(h):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


def txout(addr, value, datum=NODATUM):
    return C.Constr(0, (addr, value, datum, C.nothing()))


def tin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def acct_datum(balance, owner=b"owner"):
    return C.Constr(0, (C.i(balance), C.b(owner)))


def cfg_datum(acc=ACCH):
    return C.Constr(0, (C.b(BANKH), C.b(acc)))


def acct_val(lovelace=2_000_000, tok=1, pol=ACCH, name=TOKA):
    return val(lovelace, [(pol, name, tok)] if tok else [])


BANK_LOV = 10_000_000


def bank_in(lov=BANK_LOV, idx=0, addr=None, txid=OWNTX):
    return tin(txid, idx, txout(addr or script_addr(BANKH), val(lov), inline(C.Constr(0, ()))))


def bank_out(lov, stake=False):
    return txout(script_addr(BANKH, stake), val(lov), inline(C.Constr(0, ())))


def acc_in(n, bal, tok=1, datum=None):
    d = inline(acct_datum(bal)) if datum is None else datum
    return tin(ACCTX, n, txout(script_addr(ACCH), acct_val(tok=tok), d))


def acc_out(bal, tok=1, datum=None, stake=False, addr_h=ACCH):
    d = inline(acct_datum(bal)) if datum is None else datum
    return txout(script_addr(addr_h, stake), acct_val(tok=tok), d)


def cfg_ref(pol=CFGPOL, qty=1, datum=None, idx=0, acc=ACCH, txid=CFGTX):
    d = inline(cfg_datum(acc)) if datum is None else datum
    return tin(txid, idx, txout(script_addr(OTHERH), val(2_000_000, [(pol, CONFIG, qty)]), d))


FEE_IN = tin(FEETX, 0, txout(key_addr(KEYH), val(3_000_000)))
OWN_REF = (OWNTX, 0)


def ctx(ins, outs, refs=None, mint=None, purpose=None, datum=None, redeemer=VOID):
    info = C.tx_info(inputs=list(ins), outputs=list(outs),
                     reference_inputs=[cfg_ref()] if refs is None else list(refs),
                     mint=mint)
    sp = purpose if purpose is not None else C.spending_script_info(OWN_REF[0], OWN_REF[1], datum)
    return C.script_context(info, redeemer, sp)


def single(dep=3_000_000, in_bal=4_000_000, out_bal=None, in_tok=1, out_tok=1,
           mint=None, extra_outs=(), refs=None, in_datum=None, out_datum=None,
           bank_stake=False, acc_stake=False, pre=(), datum=None, purpose=None):
    """One account input: deposit (dep > 0) or withdraw (dep < 0)."""
    ob = in_bal + dep if out_bal is None else out_bal
    return ctx(list(pre) + [bank_in(), acc_in(0, in_bal, in_tok, in_datum)],
               [bank_out(BANK_LOV + dep, bank_stake),
                acc_out(ob, out_tok, out_datum, acc_stake)] + list(extra_outs),
               refs=refs, mint=mint, datum=datum, purpose=purpose)


def opening(dep=3_000_000, bal=None, tok=1, mint="ok", extra_outs=(), refs=None):
    m = {"ok": mintv((ACCH, TOKA, 1)), "none": None,
         "other": mintv((OTHERPOL, TOKA, 1)),
         "two": mintv((ACCH, TOKA, 2)),
         "wrong": mintv((ACCH, b"B", 1)),
         "twonames": mintv((ACCH, TOKA, 1), (ACCH, b"B", 1))}[mint]
    return ctx([bank_in()],
               [bank_out(BANK_LOV + dep), acc_out(dep if bal is None else bal, tok)] + list(extra_outs),
               refs=refs, mint=m)


def transfer(ib=(4_000_000, 6_000_000), ob=(1_000_000, 9_000_000), fund=0,
             toks=(1, 1, 1, 1), mint=None, extra_outs=(), second_out=True):
    outs = [bank_out(BANK_LOV + fund), acc_out(ob[0], toks[2])]
    if second_out:
        outs.append(acc_out(ob[1], toks[3]))
    return ctx([bank_in(), acc_in(0, ib[0], toks[0]), acc_in(1, ib[1], toks[1])],
               outs + list(extra_outs), mint=mint)


MINT_OTHER = mintv((OTHERPOL, TOKA, 1))

# (name, cite-lines, ctx, orig verdict, datum obj, redeemer obj, note)
BK = "bank.ak"
UT = "utils.ak"
ROWS = [
    ("acc-deposit-existing-account", "bank.ak:111-133", single(), "accept", "one account input: 4000000 + 3000000 = 7000000"),
    ("acc-withdraw-partial", "bank.ak:131", single(dep=-2_000_000), "accept", "fund_difference -2000000 lowers the balance to 2000000"),
    ("acc-withdraw-to-zero", "bank.ak:157-161", single(dep=-4_000_000), "accept", "withdraw the whole balance, 0 >= 0"),
    ("acc-no-funds-moved", "bank.ak:131", single(dep=0), "accept", "fund_difference 0, balance unchanged"),
    ("acc-bank-output-with-stake-part", "bank.ak:29-35", single(bank_stake=True), "accept", "find_script_outputs matches the payment credential only"),
    ("acc-account-output-with-stake-part", "bank.ak:49-59", single(acc_stake=True), "accept", "account output selected by script credential only"),
    ("acc-spent-datum-ignored", "bank.ak:15-20", single(datum=C.Constr(9, (C.i(1),))), "accept", "bank datum is _datum and never read"),
    ("acc-config-not-first-reference-input", "utils.ak:12-26", single(refs=[cfg_ref(pol=OTHERPOL, idx=5, txid=FEETX), cfg_ref()]), "accept", "config holder found anywhere in the reference inputs"),
    ("acc-config-quantity-two-skipped", "utils.ak:19-21", single(refs=[cfg_ref(qty=2, idx=5, txid=FEETX), cfg_ref()]), "accept", "quantity 2 fails == 1 and is skipped; the next exact holder is used"),
    ("rej-deposit-balance-not-updated", "bank.ak:131", single(out_bal=4_000_000), "reject", "funds +3000000 but balance unchanged"),
    ("rej-deposit-balance-too-high", "bank.ak:131", single(out_bal=7_000_001), "reject", "balance rises by 3000001 for a 3000000 deposit"),
    ("rej-withdraw-below-zero", "bank.ak:160", single(dep=-5_000_000), "reject", "balance equation holds at -1000000, balance >= 0 fails"),
    ("rej-oneinput-account-output-lacks-token", "bank.ak:124-129", single(out_tok=0), "reject", "account output holds no account token"),
    ("rej-oneinput-account-input-lacks-token", "bank.ak:118-123", single(in_tok=0), "reject", "spent account UTxO holds no account token"),
    ("rej-oneinput-second-account-output", "bank.ak:114-115", single(extra_outs=[acc_out(0)]), "reject", "list.is_empty(more_account_outputs) fails"),
    ("rej-oneinput-mints-account-token", "bank.ak:116-117", single(mint=mintv((ACCH, TOKA, 1))), "reject", "account token minted in a deposit"),
    ("rej-no-account-output", "bank.ak:49-58", ctx([bank_in(), acc_in(0, 4_000_000)], [bank_out(BANK_LOV)]), "reject", "no output at the account credential"),
    ("rej-account-output-no-datum", "bank.ak:59", single(out_datum=NODATUM), "reject", "account output without a datum"),
    ("rej-account-output-datum-hash", "bank.ak:59", single(out_datum=hashed()), "reject", "account output with a datum hash"),
    ("rej-account-output-datum-malformed", "bank.ak:59", single(out_datum=inline(C.i(5))), "reject", "account output inline datum is the integer 5"),
    ("rej-account-input-datum-malformed", "bank.ak:112", single(in_datum=inline(C.i(5))), "reject", "spent account UTxO has a malformed datum"),
    ("acc-open-account-deposit", "bank.ak:134-153", opening(), "accept", "one token A minted, balance 3000000 = fund_difference"),
    ("acc-open-account-empty", "bank.ak:150-151", opening(dep=0), "accept", "open with no deposit: 0 >= 0 and balance 0 == 0"),
    ("rej-open-no-mint", "bank.ak:135-136", opening(mint="none"), "reject", "nothing minted: expect [Pair(..)] fails"),
    ("rej-open-mint-other-policy-only", "bank.ak:65-66", opening(mint="other"), "reject", "only an unrelated policy minted"),
    ("rej-open-mint-quantity-two", "bank.ak:142", opening(mint="two"), "reject", "two account tokens minted"),
    ("rej-open-mint-wrong-name", "bank.ak:141", opening(mint="wrong"), "reject", "minted token named B, not A"),
    ("rej-open-mint-two-names", "bank.ak:135-136", opening(mint="twonames"), "reject", "two token names minted under the account policy"),
    ("rej-open-output-lacks-token", "bank.ak:144-148", opening(tok=0), "reject", "minted token does not reach the account output"),
    ("rej-open-with-withdrawal", "bank.ak:149-150", opening(dep=-1_000_000, bal=0), "reject", "opening while the bank pays out: fund_difference >= 0 fails"),
    ("rej-open-balance-not-deposit", "bank.ak:151", opening(bal=2_999_999), "reject", "balance 2999999 differs from the deposit 3000000"),
    ("rej-open-second-account-output", "bank.ak:138-139", opening(extra_outs=[acc_out(0)]), "reject", "second account output while opening"),
    ("acc-transfer-two-accounts", "bank.ak:73-110", transfer(), "accept", "4000000 + 6000000 == 1000000 + 9000000, fund_difference 0"),
    ("acc-transfer-no-change", "bank.ak:106", transfer(ob=(4_000_000, 6_000_000)), "accept", "balances unchanged"),
    ("acc-transfer-second-output-negative", "bank.ak:160", transfer(ob=(11_000_000, -1_000_000)), "accept", "only the first account output is checked >= 0; sums conserved"),
    ("rej-transfer-first-output-negative", "bank.ak:160", transfer(ob=(-1_000_000, 11_000_000)), "reject", "first account output -1000000 with conserved sums"),
    ("rej-transfer-balance-not-conserved", "bank.ak:106", transfer(ob=(1_000_000, 9_000_001)), "reject", "outputs 10000001 vs inputs 10000000"),
    ("rej-transfer-funds-moved", "bank.ak:107-108", transfer(fund=1000), "reject", "bank gains 1000 lovelace in a transfer"),
    ("rej-transfer-mints-token", "bank.ak:81-82", transfer(mint=mintv((ACCH, TOKA, 1))), "reject", "account token minted in a transfer"),
    ("rej-transfer-first-input-lacks-token", "bank.ak:84-88", transfer(toks=(0, 1, 1, 1)), "reject", "first account input without token"),
    ("rej-transfer-second-input-lacks-token", "bank.ak:89-93", transfer(toks=(1, 0, 1, 1)), "reject", "second account input without token"),
    ("rej-transfer-first-output-lacks-token", "bank.ak:95-99", transfer(toks=(1, 1, 0, 1)), "reject", "first account output without token"),
    ("rej-transfer-second-output-lacks-token", "bank.ak:100-104", transfer(toks=(1, 1, 1, 0)), "reject", "second account output without token"),
    ("rej-transfer-only-one-account-output", "bank.ak:74", transfer(second_out=False, ob=(10_000_000, 0)), "reject", "two account inputs, one account output"),
    ("rej-transfer-three-account-outputs", "bank.ak:74", transfer(extra_outs=[acc_out(0)]), "reject", "three account outputs with two account inputs"),
    ("rej-three-account-inputs", "bank.ak:154", ctx([bank_in(), acc_in(0, 1_000_000), acc_in(1, 2_000_000), acc_in(2, 3_000_000)],
                                                    [bank_out(BANK_LOV), acc_out(1_000_000), acc_out(2_000_000), acc_out(3_000_000)]), "reject", "more than two account inputs not supported"),
    ("rej-two-bank-inputs", "bank.ak:30-34", single(pre=[tin(FEETX, 7, txout(script_addr(BANKH), val(1_000_000), NODATUM))]), "reject", "second input at the bank credential"),
    ("rej-no-bank-output", "bank.ak:35", ctx([bank_in(), acc_in(0, 4_000_000)], [acc_out(4_000_000)]), "reject", "no output at the bank credential"),
    ("rej-two-bank-outputs", "bank.ak:35", single(extra_outs=[bank_out(1_000_000)]), "reject", "two outputs at the bank credential"),
    ("rej-spent-input-not-a-script", "bank.ak:27", ctx([bank_in(addr=key_addr(KEYH)), acc_in(0, 4_000_000)], [bank_out(BANK_LOV + 3_000_000), acc_out(7_000_000)]), "reject", "the spent UTxO sits at a pubkey address"),
    ("rej-own-input-missing", "bank.ak:25-26", ctx([bank_in(idx=9), acc_in(0, 4_000_000)], [bank_out(BANK_LOV + 3_000_000), acc_out(7_000_000)]), "reject", "no input has the spent out-ref"),
    ("rej-config-missing", "utils.ak:12-26", single(refs=[]), "reject", "no reference input holds the config token"),
    ("rej-config-wrong-policy", "utils.ak:19-21", single(refs=[cfg_ref(pol=OTHERPOL)]), "reject", "CONFIG token of another policy"),
    ("rej-config-quantity-two-only", "utils.ak:19-21", single(refs=[cfg_ref(qty=2)]), "reject", "the only config holder has quantity 2"),
    ("rej-config-in-regular-input-only", "bank.ak:23-24", single(refs=[], pre=[cfg_ref()]), "reject", "config token in a regular input, not a reference input"),
    ("rej-config-first-holder-without-inline-datum", "utils.ak:16-23", single(refs=[cfg_ref(datum=hashed(), idx=5, txid=FEETX), cfg_ref()]), "reject", "first holder carries a datum hash; list.find stops there"),
    ("rej-config-datum-malformed", "utils.ak:23-24", single(refs=[cfg_ref(datum=inline(C.i(5)))]), "reject", "config datum is the integer 5"),
    ("rej-config-names-other-account-credential", "bank.ak:49-58", single(refs=[cfg_ref(acc=OTHERH)]), "reject", "config names another account credential"),
    ("rej-purpose-minting", "bank.ak:164-166", single(purpose=C.minting_script_info(ACCH)), "reject", "Minting purpose runs else(_) { fail }"),
    ("rej-purpose-rewarding", "bank.ak:164-166", single(purpose=C.rewarding_script_info()), "reject", "Rewarding purpose runs else(_) { fail }"),
    # --- extra rows probing the artifact's own seams -------------------
    ("acc-account-input-not-first-input", "bank.ak:40-48", single(pre=[FEE_IN]), "accept", "inputs filtered by credential, position irrelevant"),
    ("acc-transfer-fee-input-between", "bank.ak:73-110", ctx([bank_in(), FEE_IN, acc_in(0, 4_000_000), acc_in(1, 6_000_000)], [bank_out(BANK_LOV), acc_out(1_000_000), acc_out(9_000_000)]), "accept", "transfer with an unrelated input"),
    ("acc-transfer-bank-output-between", "bank.ak:49-59", ctx([bank_in(), acc_in(0, 4_000_000), acc_in(1, 6_000_000)], [acc_out(1_000_000), bank_out(BANK_LOV), acc_out(9_000_000)]), "accept", "output order is free; the account outputs are filtered by credential"),
    ("acc-open-extra-output-elsewhere", "bank.ak:134-153", opening(extra_outs=[txout(key_addr(KEYH), val(1_000_000))]), "accept", "unrelated outputs do not matter"),
    ("rej-config-first-holder-malformed-second-valid", "utils.ak:23-24", single(refs=[cfg_ref(datum=inline(C.i(5)), idx=5, txid=FEETX), cfg_ref()]), "reject", "first holder decides, malformed datum rejects"),
    ("rej-transfer-first-output-negative-via-order", "bank.ak:59-60", transfer(ib=(6_000_000, 4_000_000), ob=(-1_000_000, 11_000_000)), "reject", "the FIRST account output carries the balance >= 0 check"),
    ("acc-open-mint-other-policy-too", "bank.ak:65-66", ctx([bank_in()], [bank_out(BANK_LOV + 3_000_000), acc_out(3_000_000)], mint=mintv((OTHERPOL, b"X", 5), (ACCH, TOKA, 1))), "accept", "unrelated mint under another policy is not an account token"),
    ("acc-deposit-other-policy-mint-ignored", "bank.ak:65-66", single(mint=MINT_OTHER), "accept", "mint under another policy is no account token"),
]


def build_cases():
    out = []
    for name, cite, data, orig, note in ROWS:
        sp = data.fields[2]
        has_datum = sp.tag == 1 and sp.fields[1].tag == 0
        datum = sp.fields[1].fields[0] if has_datum else None
        out.append((name, data, datum, data.fields[1], orig, orig))
    return out


cases = build_cases()


if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
