# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-026-cardano-foundation-template-payment-spli):
#   unit: CU-026-cardano-foundation-template-payment-spli
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala
#   fetched blob sha: 3aee74295ca8e59ebb0db301decec7965372d13f (origin: github; bytes fetched at the pinned commit)
#   source sha256: 78df1e82aebe708d62f5f7d629bf76c8576ee3d4debc34e94e5e99856b0bbe5f (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is a DataParameterizedValidator whose payeesData
# is a Data-encoded List[ByteString] of payee key hashes (PaymentSplitterValidator.scala:39-49).
# The battery instantiates three payees P1, P2, P3. `:- param(payees, data)` is bound from
# this sidecar (SUB-PARAM-1; deployment configuration, never source literals).
# (CU-026-cardano-foundation-template-payment-spli.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: data parameter list read with
# un_list_data/list_elem, own_out_ref/3 input binding, count_all/sum_all folds over
# inputs and outputs, first-occurrence distinct-credential count).
# WIRE SHAPE (verified row-by-row against the fetched original PaymentSplitterValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   spend(payeesData: Data, datum: Option[Data], redeemer: Data, tx, ownRef): datum and redeemer are never read (PaymentSplitterValidator.scala:39-45)
#   payeesData: List[ByteString] of payee key hashes (PaymentSplitterValidator.scala:47-49)
# WIRE-DATUM: none | Constr(tags=0;arity=0) @ PaymentSplitterValidator.scala:39-45
# WIRE-REDEEMER: Constr(tags=0;arity=0) | int @ PaymentSplitterValidator.scala:39-45
#   row 1: PaymentSplitterValidator.scala:56-119 (fee payer P1, contract 9M, split 3M each, reminder 0: both ACCEPT)
#   row 2: PaymentSplitterValidator.scala:114-118 (reminder 3 is not below nPayed 3: both REJECT)
#   row 3: PaymentSplitterValidator.scala:114-118 (reminder -3 is negative: both REJECT)
#   row 4: PaymentSplitterValidator.scala:116-117 (reminder 2 < nPayed 3: both ACCEPT)
#   row 5: PaymentSplitterValidator.scala:116-117 (reminder 3 is not below nPayed 3: both REJECT)
#   row 6: PaymentSplitterValidator.scala:116-117 (reminder -1: both REJECT)
#   row 7: PaymentSplitterValidator.scala:104-105 (non-payer sums differ: both REJECT)
#   row 8: PaymentSplitterValidator.scala:109 (nPayed 2 differs from 3 payees: both REJECT)
#   row 9: PaymentSplitterValidator.scala:98 (output credential not in payees: both REJECT)
#   row 10: PaymentSplitterValidator.scala:85-87 (output to a script credential: both REJECT)
#   row 11: PaymentSplitterValidator.scala:88-91 (identical outputs to one payee both count: both ACCEPT)
#   row 12: PaymentSplitterValidator.scala:88-91 (outputs to one payee sum: both ACCEPT)
#   row 13: PaymentSplitterValidator.scala:104-105 (summed payee total differs from the other: both REJECT)
#   row 14: PaymentSplitterValidator.scala:99-100 (payer total is summed over outputs: both ACCEPT)
#   row 15: PaymentSplitterValidator.scala:59-62 (second fee payer: both REJECT)
#   row 16: PaymentSplitterValidator.scala:75-77 (fee payer not found: both REJECT)
#   row 17: PaymentSplitterValidator.scala:72 (input from neither contract nor payer: both REJECT)
#   row 18: PaymentSplitterValidator.scala:67-70 (contract input must be ada only: both REJECT)
#   row 19: PaymentSplitterValidator.scala:63-71 (sumContractInputs over two contract inputs: both ACCEPT)
#   row 20: PaymentSplitterValidator.scala:56-61,99-100 (any payee may pay the fee: both ACCEPT)
#   row 21: PaymentSplitterValidator.scala:39-45 (datum never read: both ACCEPT)
#   row 22: PaymentSplitterValidator.scala:39-45 (redeemer never read: both ACCEPT)
#   row 23: PaymentSplitterValidator.scala:85-91 (matching is by credential only: both ACCEPT)
#   row 24: PaymentSplitterValidator.scala:63 (own credential match ignores staking: both ACCEPT)
#   row 25: PaymentSplitterValidator.scala:84 (only lovelace of outputs is read: both ACCEPT)
#   row 26: PaymentSplitterValidator.scala:114 (the payer's own total cancels: both ACCEPT)
#   row 27: PaymentSplitterValidator.scala:94-107 (output order does not matter: both ACCEPT)
#   row 28: PaymentSplitterValidator.scala:39-45 (a spending validator handles no minting purpose: both REJECT)
"""Battery CU-026 naive payment splitter (FAITHFUL: input/output folds, equal split, remainder).

Oracle: pinned PaymentSplitterValidator.scala @ cbc86fc5d. One payee input
pays the fee, the other inputs are contract ada UTxOs; outputs go to the
payees only, every non-payer payee receives the same total and the remainder
sumContractInputs - (sumOutput - payerSum + split) lies in [0, nPayed).
The sidecar fixes three payees, so the one-payee no-split arm (:111) is not
reachable here (it needs nPayed == 1).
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
UNIT = "CU-026-cardano-foundation-template-payment-spli"
TAG = "cu026"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-026-cardano-foundation-template-payment-spli.params.json")

P1, P2, P3 = (bytes.fromhex(x * 28) for x in ("21", "22", "23"))
STRANGER = bytes.fromhex("99" * 28)
SCRIPT_H = bytes.fromhex("ee" * 28)
STAKE_H = bytes.fromhex("55" * 28)
POLICY = bytes.fromhex("11" * 28)
TXID = bytes.fromhex("77" * 32)
OWN_TX = bytes.fromhex("11" * 32)
PAY_TX = bytes.fromhex("22" * 32)
TOK = [(POLICY, b"tok", 3)]
UNIT_D = C.Constr(0, ())
INT = C.i(5)


def key_addr(key, stake=False):
    st = C.just(C.Constr(0, (C.Constr(0, (C.b(STAKE_H),)),))) if stake else C.nothing()
    return C.Constr(0, (C.Constr(0, (C.b(key),)), st))


def script_addr(stake=False):
    st = C.just(C.Constr(0, (C.Constr(0, (C.b(STAKE_H),)),))) if stake else C.nothing()
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT_H),)), st))


def value(lovelace, assets=()):
    by = {}
    for pol, tok, q in assets:
        by.setdefault(pol, []).append((tok, q))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in by.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def txout(addr, lovelace, assets=()):
    return C.Constr(0, (addr, value(lovelace, assets), C.Constr(0, ()), C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def pk_in(key, idx, lov, stake=False):
    return txin(PAY_TX, idx, txout(key_addr(key, stake), lov))


def pk_out(key, lov, assets=(), stake=False):
    return txout(key_addr(key, stake), lov, assets)


def sc_out(lov):
    return txout(script_addr(), lov)


def d(contract=9_000_000, split=3_000_000, p3=None, p2_parts=None, payer_parts=None, drop=None,
      extra=None, extra_in=None, no_payer=False, contract_assets=(), contract_split=False,
      payer=P1, datum=None, redeemer=UNIT_D, p2_stake=False, contract_stake=False, p2_assets=(),
      payer_change=7_800_000, order=(0, 1, 2)):  # noqa
    cins = [txin(OWN_TX, 0, txout(script_addr(contract_stake), contract, contract_assets))]
    if contract_split:
        cins = [txin(OWN_TX, 0, txout(script_addr(), contract // 2)),
                txin(OWN_TX, 1, txout(script_addr(True), contract - contract // 2))]
    inputs = cins + ([] if no_payer else [pk_in(payer, 0, 5_000_000)])
    if extra_in is not None:
        inputs.append(extra_in)
    payees = [P1, P2, P3]
    third = [k for k in payees if k != payer]
    others = {"p2": third[0], "p3": third[1]}
    out_map = {}
    out_map["payer"] = [pk_out(payer, a) for a in (payer_parts or (payer_change,))]
    parts = p2_parts or (split,)
    out_map["p2"] = [pk_out(others["p2"], a, p2_assets if i == 0 else (), p2_stake) for i, a in enumerate(parts)]
    out_map["p3"] = [pk_out(others["p3"], split if p3 is None else p3)]
    groups = [out_map["payer"], out_map["p2"], out_map["p3"]]
    outs = []
    for idx in order:
        if idx == drop:
            continue
        outs.extend(groups[idx])
    if extra is not None:
        outs.append(extra)
    info = C.tx_info(inputs=inputs, outputs=outs, tx_id=TXID)
    ctx = C.script_context(info, redeemer, C.spending_script_info(OWN_TX, 0, datum))
    return ctx, datum, redeemer


def row(name, ctx, datum, redeemer, verdict):
    v = "accept" if verdict == "A" else "reject"
    return (name, ctx, datum, redeemer, v, v)


MINT_DATA = C.script_context(C.tx_info(tx_id=TXID), UNIT_D, C.minting_script_info(SCRIPT_H))
UNIT_R = UNIT_D

cases = [
    row('well-formed equal split, payer change plus share', *d(), 'A'),
    row('split one below, remainder 3', *d(split=2_999_999), 'R'),
    row('split one above, remainder -3', *d(split=3_000_001), 'R'),
    row('remainder 2 below nPayed', *d(contract=9_000_002), 'A'),
    row('remainder 3 not below nPayed', *d(contract=9_000_003), 'R'),
    row('contract one lovelace short', *d(contract=8_999_999), 'R'),
    row('unequal split between non-payers', *d(p3=3_000_001), 'R'),
    row('one payee not paid', *d(drop=2), 'R'),
    row('output to a non-payee', *d(extra=pk_out(STRANGER, 1_000_000)), 'R'),
    row('output to a script address', *d(extra=sc_out(1_000_000)), 'R'),
    row('payee paid by two identical outputs', *d(p2_parts=(1_500_000, 1_500_000)), 'A'),
    row('payee paid by two different outputs', *d(p2_parts=(1_000_000, 2_000_000)), 'A'),
    row('payee paid by split parts one over', *d(p2_parts=(1_500_000, 1_500_001)), 'R'),
    row('payer paid by two outputs', *d(payer_parts=(4_000_000, 3_800_000)), 'A'),
    row('two payee inputs', *d(extra_in=pk_in(P2, 1, 1_000_000)), 'R'),
    row('no payee input', *d(no_payer=True), 'R'),
    row('stranger input', *d(extra_in=pk_in(STRANGER, 1, 1_000_000)), 'R'),
    row('contract input holds a token', *d(contract_assets=TOK), 'R'),
    row('two contract inputs summed', *d(contract_split=True), 'A'),
    row('second payee is the fee payer', *d(payer=P2), 'A'),
    row('datum present is ignored', *d(datum=UNIT_D), 'A'),
    row('integer redeemer is ignored', *d(redeemer=INT), 'A'),
    row('payee output with staking part', *d(p2_stake=True), 'A'),
    row('contract input with staking part', *d(contract_stake=True), 'A'),
    row('payee output carries a token', *d(p2_assets=TOK), 'A'),
    row('large payer change', *d(payer_change=100_000_000), 'A'),
    row('outputs in another order', *d(order=(2, 1, 0)), 'A'),
    ('minting purpose', MINT_DATA, None, UNIT_R, "reject", "reject"),

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
