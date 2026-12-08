# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-040-cardano-foundation-template-vault-scalus):
#   unit: CU-040-cardano-foundation-template-vault-scalus
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vault/fullstack/VaultValidator.scala
#   fetched blob sha: 9cd229d29f142c362dcc7449667fc844b5851896 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator parameters, no sidecar).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: own_out_ref/3 input binding, in_output/out_lovelace
# own-input value, count_all single vault output, inline-datum State decodes, raw validity interval).
# WIRE SHAPE (verified row-by-row against the fetched original VaultValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: case class State(owner, recoveryKey, status, amount, waitTime, finalizationDeadline) = Constr 0 [bytes, bytes, Constr 0/1 [], int, int, int] (VaultValidator.scala:14-22)
#   status: enum Status Idle = Constr 0 [] | Pending = Constr 1 [] (VaultValidator.scala:31-33)
#   redeemer: enum Action Deposit 0 | InitiateWithdrawal 1 | FinalizeWithdrawal 2 | Cancel 3, all Constr tag [] (VaultValidator.scala:25-29)
# WIRE-DATUM: Constr(tags=0;arity=6) | Constr(tags=0;arity=5) | none @ VaultValidator.scala:14-22
# WIRE-REDEEMER: Constr(tags=0..3;arity=0) | Constr(tags=4;arity=0) @ VaultValidator.scala:25-29
#   row 1: VaultValidator.scala:88-102 (deposit raising the vault 10M->15M, datum amount follows: both ACCEPT)
#   row 2: VaultValidator.scala:89 (deposit output holds a native token: both REJECT)
#   row 3: VaultValidator.scala:91 (output lovelace equals input lovelace, not strictly above: both REJECT)
#   row 4: VaultValidator.scala:91 (output lovelace below input: both REJECT)
#   row 5: VaultValidator.scala:94 (new datum amount one below the output lovelace: both REJECT)
#   row 6: VaultValidator.scala:92,188-191 (own input lovelace 12M against datum amount 10M: both REJECT)
#   row 7: VaultValidator.scala:95 (waitTime changed: both REJECT)
#   row 8: VaultValidator.scala:96-99 (finalizationDeadline changed: both REJECT)
#   row 9: VaultValidator.scala:102 (status flipped Idle to Pending: both REJECT)
#   row 10: VaultValidator.scala:102 (a Pending vault stays Pending on deposit: both ACCEPT)
#   row 11: VaultValidator.scala:213 (owner changed in the new datum: both REJECT)
#   row 12: VaultValidator.scala:214 (recovery key changed: both REJECT)
#   row 13: VaultValidator.scala:200 (two outputs at the vault credential: both REJECT)
#   row 14: VaultValidator.scala:200 (no output at the vault credential: both REJECT)
#   row 15: VaultValidator.scala:204-206 (datum hash instead of inline datum: both REJECT)
#   row 16: VaultValidator.scala:105-143 (owner signs, request time = upper bound 5000, deadline 6000: both ACCEPT)
#   row 17: VaultValidator.scala:137-143 (finalizationDeadline one above requestTime + waitTime: both REJECT)
#   row 18: VaultValidator.scala:112-115 (no owner signature: both REJECT)
#   row 19: VaultValidator.scala:112-115 (recovery key signs, owner does not: both REJECT)
#   row 20: VaultValidator.scala:106-109 (status already Pending: both REJECT)
#   row 21: VaultValidator.scala:127-130 (output lovelace below input lovelace: both REJECT)
#   row 22: VaultValidator.scala:127-130 (output lovelace above input lovelace: both ACCEPT)
#   row 23: VaultValidator.scala:139 (new datum not Pending: both REJECT)
#   row 24: VaultValidator.scala:136 (no finite upper bound: both REJECT)
#   row 25: VaultValidator.scala:136 (closure of the upper bound unread: both ACCEPT)
#   row 26: VaultValidator.scala:200 (two outputs at the vault credential: both REJECT)
#   row 27: VaultValidator.scala:213 (owner changed in the new datum: both REJECT)
#   row 28: VaultValidator.scala:146-160 (Pending, closed lower 5001 after deadline 5000, owner paid in full: both ACCEPT)
#   row 29: VaultValidator.scala:148 (closed lower bound equal to the deadline is not entirely after: both REJECT)
#   row 30: VaultValidator.scala:148 (open lower bound equal to the deadline is entirely after: both ACCEPT)
#   row 31: VaultValidator.scala:148 (open lower bound below the deadline: both REJECT)
#   row 32: VaultValidator.scala:148 (no finite lower bound is not entirely after: both REJECT)
#   row 33: VaultValidator.scala:147 (status Idle: both REJECT)
#   row 34: VaultValidator.scala:150,188-191 (own input lovelace 11M against datum amount 10M: both REJECT)
#   row 35: VaultValidator.scala:152-153 (an output at the vault credential: both REJECT)
#   row 36: VaultValidator.scala:157 (no output to the owner: both REJECT)
#   row 37: VaultValidator.scala:158-160 (owner outputs total one below the datum amount: both REJECT)
#   row 38: VaultValidator.scala:158-160 (two owner outputs summing to the amount: both ACCEPT)
#   row 39: VaultValidator.scala:158-160 (two byte-identical owner outputs both count: both ACCEPT)
#   row 40: VaultValidator.scala:155-157 (outputs to a non-owner credential: both REJECT)
#   row 41: VaultValidator.scala:152-160 (an unrelated extra output is allowed: both ACCEPT)
#   row 42: VaultValidator.scala:163-183 (recovery key cancels a Pending vault, back to Idle: both ACCEPT)
#   row 43: VaultValidator.scala:167-170 (owner, not the recovery key, signs: both REJECT)
#   row 44: VaultValidator.scala:172 (nothing pending to cancel: both REJECT)
#   row 45: VaultValidator.scala:178-181 (output lovelace 11M against datum amount 10M: both REJECT)
#   row 46: VaultValidator.scala:177 (new datum amount changed: both REJECT)
#   row 47: VaultValidator.scala:182 (new datum not Idle: both REJECT)
#   row 48: VaultValidator.scala:183 (waitTime changed: both REJECT)
#   row 49: VaultValidator.scala:176-183 (the cancel leg never reads the deadline: both ACCEPT)
#   row 50: VaultValidator.scala:163-184 (the cancel leg never reads the input lovelace: both ACCEPT)
#   row 51: VaultValidator.scala:213 (owner changed in the new datum: both REJECT)
#   row 52: VaultValidator.scala:72 (no datum: both REJECT)
#   row 53: VaultValidator.scala:72 (State needs six fields: both REJECT)
#   row 54: VaultValidator.scala:73-78 (no such Action: both REJECT)
#   row 55: VaultValidator.scala:66-71 (a spending validator handles no minting purpose: both REJECT)
"""Battery CU-040 vault (FAITHFUL: deposit, initiate, finalize and cancel legs exact).

Oracle: pinned VaultValidator.scala @ cbc86fc5d. A Scalus vault with four
actions: Deposit (ada only, datum follows), InitiateWithdrawal (owner signs,
deadline = upper bound + waitTime), FinalizeWithdrawal (after the deadline,
owner paid the whole amount, nothing returns to the vault) and Cancel (the
recovery key restores Idle). Rows 11-14, 29-33 pin the own-input lovelace reads
(:91, :128, :150), the exactly-one-vault-output rule (:200) and the
isEntirelyAfter lower-bound closure rule (:148).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-040-cardano-foundation-template-vault-scalus"
TAG = "cu040"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("0a" * 28)
REC = bytes.fromhex("0b" * 28)
OTHER = bytes.fromhex("0c" * 28)
STRANGER = bytes.fromhex("0d" * 28)
SCRIPT_H = bytes.fromhex("ee" * 28)
POLICY = bytes.fromhex("11" * 28)
TXID = bytes.fromhex("77" * 32)
OWN_TX = bytes.fromhex("11" * 32)
AMT = 10_000_000
WAIT = 1000
TOK = [(POLICY, b"tok", 3)]


def script_addr():
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT_H),)), C.nothing()))


def value(lovelace, assets=()):
    by = {}
    for pol, tok, q in assets:
        by.setdefault(pol, []).append((tok, q))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in by.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def inline(d):
    return C.Constr(2, (d,))


def txout(addr, lovelace, assets=(), datum=C.Constr(0, ())):
    return C.Constr(0, (addr, value(lovelace, assets), datum, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def state(owner=OWNER, rec=REC, status=0, amount=AMT, wait=WAIT, dead=0):
    return C.Constr(0, (C.b(owner), C.b(rec), C.Constr(status, ()), C.i(amount), C.i(wait), C.i(dead)))


BAD5 = C.Constr(0, (C.b(OWNER), C.b(REC), C.Constr(0, ()), C.i(AMT), C.i(WAIT)))


def ACT(tag):
    return C.Constr(tag, ())


def interval(lower, lower_closed, upper, upper_closed):
    lo = C.Constr(0, ()) if lower is None else C.finite(lower)
    hi = C.pos_inf() if upper is None else C.finite(upper)
    return C.Constr(0, (C.bound(lo, lower_closed), C.bound(hi, upper_closed)))


def finish(tag, datum, inputs, outputs, signers, lower=0, lower_closed=True, upper=None, upper_closed=True, purpose_datum="default"):
    info = C.tx_info(inputs=inputs, outputs=outputs, signatories=list(signers),
                     validity=interval(lower, lower_closed, upper, upper_closed), tx_id=TXID)
    pd = datum if purpose_datum == "default" else purpose_datum
    ctx = C.script_context(info, ACT(tag), C.spending_script_info(OWN_TX, 0, pd))
    return ctx, pd, ACT(tag)


def own_input(datum, in_lov):
    return txin(OWN_TX, 0, txout(script_addr(), in_lov, (), inline(datum)))


def vault_out(lov, new, assets=(), hash_datum=False):
    return txout(script_addr(), lov, assets, C.Constr(1, (C.b(bytes(32)),)) if hash_datum else inline(new))


def dep(status=0, in_lov=AMT, out_lov=15_000_000, new_amount=None, new_wait=WAIT, new_dead=0,
        new_status=None, new_owner=OWNER, new_rec=REC, out_assets=(), extra_vault_out=False,
        no_vault_out=False, hash_datum=False, purpose_datum="default", tag=0):
    d = state(status=status)
    new = state(new_owner, new_rec, status if new_status is None else new_status,
                out_lov if new_amount is None else new_amount, new_wait, new_dead)
    outs = [] if no_vault_out else [vault_out(out_lov, new, out_assets, hash_datum)]
    if extra_vault_out:
        outs.append(vault_out(2_000_000, new))
    return finish(tag, d, [own_input(d, in_lov)], outs, (), purpose_datum=purpose_datum)


def ini(status=0, in_lov=AMT, out_lov=AMT, new_dead=5000 + WAIT, new_status=1, new_owner=OWNER,
        signers=(OWNER,), upper=5000, upper_closed=True, extra_vault_out=False):
    d = state(status=status)
    new = state(new_owner, REC, new_status, AMT, WAIT, new_dead)
    outs = [vault_out(out_lov, new)]
    if extra_vault_out:
        outs.append(vault_out(2_000_000, new))
    return finish(1, d, [own_input(d, in_lov)], outs, signers, lower=0, upper=upper, upper_closed=upper_closed)


def fin(status=1, in_lov=AMT, owner_lov=AMT, lower=5001, lower_closed=True, vault_back=False,
        no_owner=False, split=None, pay_stranger=False, extra_other=False):
    d = state(status=status, dead=5000)
    outs = []
    if not no_owner:
        for part in (split or (owner_lov,)):
            outs.append(txout(C.ledger_address(STRANGER if pay_stranger else OWNER), part))
    if vault_back:
        outs.append(vault_out(1_000_000, d))
    if extra_other:
        outs.append(txout(C.ledger_address(OTHER), 3_000_000))
    return finish(2, d, [own_input(d, in_lov)], outs, (), lower=lower, lower_closed=lower_closed)


def can(status=1, in_lov=AMT, out_lov=AMT, new_amount=AMT, new_status=0, new_wait=WAIT, new_dead=0,
        new_owner=OWNER, signers=(REC,)):
    d = state(status=status)
    new = state(new_owner, REC, new_status, new_amount, new_wait, new_dead)
    return finish(3, d, [own_input(d, in_lov)], [vault_out(out_lov, new)], signers)


def row(name, ctx, datum, redeemer, verdict):
    v = "accept" if verdict == "A" else "reject"
    return (name, ctx, datum, redeemer, v, v)


MINT_DATA = C.script_context(C.tx_info(tx_id=TXID), ACT(0), C.minting_script_info(SCRIPT_H))

cases = [
    row('deposit adds ada, datum amount follows', *dep(), "A"),
    row('deposit output carries a token', *dep(out_assets=TOK), "R"),
    row('deposit output lovelace not above input', *dep(out_lov=10_000_000, new_amount=10_000_000), "R"),
    row('deposit output lovelace below input', *dep(out_lov=9_000_000, new_amount=9_000_000), "R"),
    row('deposit datum amount not the output lovelace', *dep(new_amount=14_999_999), "R"),
    row('deposit input lovelace differs from datum amount', *dep(in_lov=12_000_000, out_lov=15_000_000, new_amount=15_000_000), "R"),
    row('deposit changes waitTime', *dep(new_wait=999), "R"),
    row('deposit changes finalizationDeadline', *dep(new_dead=1), "R"),
    row('deposit flips status idle to pending', *dep(new_status=1), "R"),
    row('deposit keeps a pending status', *dep(status=1, new_status=1), "A"),
    row('deposit changes owner', *dep(new_owner=OTHER), "R"),
    row('deposit changes recovery key', *dep(new_rec=OTHER), "R"),
    row('deposit with two vault outputs', *dep(extra_vault_out=True), "R"),
    row('deposit with no vault output', *dep(no_vault_out=True), "R"),
    row('deposit output carries a datum hash', *dep(hash_datum=True), "R"),
    row('initiate withdrawal', *ini(), "A"),
    row('initiate deadline one off', *ini(new_dead=6001), "R"),
    row('initiate owner does not sign', *ini(signers=()), "R"),
    row('initiate signed only by the recovery key', *ini(signers=(REC,)), "R"),
    row('initiate while pending', *ini(status=1), "R"),
    row('initiate output below input', *ini(out_lov=9_999_999), "R"),
    row('initiate output above input', *ini(out_lov=11_000_000), "A"),
    row('initiate new status idle', *ini(new_status=0), "R"),
    row('initiate unbounded upper bound', *ini(upper=None), "R"),
    row('initiate open upper bound read bare', *ini(upper_closed=False), "A"),
    row('initiate with two vault outputs', *ini(extra_vault_out=True), "R"),
    row('initiate changes owner', *ini(new_owner=OTHER), "R"),
    row('finalize after the deadline', *fin(), "A"),
    row('finalize closed lower bound at the deadline', *fin(lower=5000), "R"),
    row('finalize open lower bound at the deadline', *fin(lower=5000, lower_closed=False), "A"),
    row('finalize open lower bound below the deadline', *fin(lower=4999, lower_closed=False), "R"),
    row('finalize unbounded lower bound', *fin(lower=None), "R"),
    row('finalize while idle', *fin(status=0), "R"),
    row('finalize input lovelace differs from datum amount', *fin(in_lov=11_000_000, owner_lov=11_000_000), "R"),
    row('finalize sends back to the vault', *fin(vault_back=True), "R"),
    row('finalize with no owner output', *fin(no_owner=True), "R"),
    row('finalize owner paid one short', *fin(owner_lov=9_999_999), "R"),
    row('finalize owner paid by two outputs', *fin(split=(4_000_000, 6_000_000)), "A"),
    row('finalize owner paid by two identical outputs', *fin(split=(5_000_000, 5_000_000)), "A"),
    row('finalize pays a stranger only', *fin(pay_stranger=True), "R"),
    row('finalize with an extra unrelated output', *fin(extra_other=True), "A"),
    row('cancel by the recovery key', *can(), "A"),
    row('cancel signed by the owner only', *can(signers=(OWNER,)), "R"),
    row('cancel while idle', *can(status=0), "R"),
    row('cancel output lovelace differs from amount', *can(out_lov=11_000_000), "R"),
    row('cancel new datum amount differs', *can(new_amount=9_000_000), "R"),
    row('cancel new status pending', *can(new_status=1), "R"),
    row('cancel waitTime changed', *can(new_wait=1), "R"),
    row('cancel finalizationDeadline changed', *can(new_dead=7), "A"),
    row('cancel input lovelace not read', *can(in_lov=11_000_000), "A"),
    row('cancel owner changed', *can(new_owner=OTHER), "R"),
    row('datum absent', *dep(purpose_datum=None), "R"),
    row('datum with five fields', *dep(purpose_datum=BAD5), "R"),
    row('redeemer tag 4', *dep(tag=4), "R"),
    ('minting purpose', MINT_DATA, None, ACT(0), "reject", "reject"),

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
