# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-042-cardano-foundation-template-vesting-scal
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vesting/fullstack/scalus/VestingValidator.scala
#   fetched blob sha: da42c5cddfd9c61a9e983bba2c6367eaecb21b87 (origin: github; == ledger original.blob_sha)
#   source sha256: 3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367 (== SOURCE.md / .abas header)
# DEPLOYMENT: none (the validator has no parameters, no sidecar).
# WIRE SHAPE (verified row-by-row against the fetched original
# VestingValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: VestingValidator.scala:14-20 KIND Constr 0 [beneficiary: bytes, startTimestamp: int, duration: int, initialAmount: int] (case class Config)
#   redeemer: VestingValidator.scala:23-23 KIND Constr 0 [amount: int] (case class Action)
# WIRE-DATUM: Constr(tags=0;arity=3|4)|none @ VestingValidator.scala:14-20
# WIRE-REDEEMER: Constr(tags=0;arity=0|1) @ VestingValidator.scala:23
#   row 1: VestingValidator.scala:70-81,99-121
#   row 2: VestingValidator.scala:78-81
#   row 3: VestingValidator.scala:78-81,127-130
#   row 4: VestingValidator.scala:78-81,127-130
#   row 5: VestingValidator.scala:128-130
#   row 6: VestingValidator.scala:127
#   row 7: VestingValidator.scala:51
#   row 8: VestingValidator.scala:74-77
#   row 9: VestingValidator.scala:74-77
#   row 10: VestingValidator.scala:94-97
#   row 11: VestingValidator.scala:94-97
#   row 12: VestingValidator.scala:88-97
#   row 13: VestingValidator.scala:59-62
#   row 14: VestingValidator.scala:99
#   row 15: VestingValidator.scala:99
#   row 16: VestingValidator.scala:101
#   row 17: VestingValidator.scala:101
#   row 18: VestingValidator.scala:105-108
#   row 19: VestingValidator.scala:113-116
#   row 20: VestingValidator.scala:113-116
#   row 21: VestingValidator.scala:110-116
#   row 22: VestingValidator.scala:110-116
#   row 23: VestingValidator.scala:113-116
#   row 24: VestingValidator.scala:118-121
#   row 25: VestingValidator.scala:118-121
#   row 26: VestingValidator.scala:47
#   row 27: VestingValidator.scala:14-20
#   row 28: VestingValidator.scala:23
#   row 29: VestingValidator.scala:70-72,78-81
#   row 30: VestingValidator.scala:126-128
#   row 31: VestingValidator.scala:68
#   row 32: VestingValidator.scala:83-97
#   row 33: VestingValidator.scala:41-46
#!/usr/bin/env python3
"""Battery CU-042 vesting (Wave 3d-3 open-world re-expression).

Oracle: pinned VestingValidator.scala @ cbc86fc5d. Linear vesting with a
beneficiary signature, a cap on the withdrawn amount, a single-vesting-input
guard, exact beneficiary lovelace accounting and, for partial withdrawals,
one continuing output with the identical address, remaining value and datum.
The Scalus original is an off-chain-compiled validator that was NOT executed
on this wire: every <orig> verdict is derived from the cited source lines
(the row inventory follows the CardaLog sibling battery, each verdict
re-derived from the source).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-042-cardano-foundation-template-vesting-scal"
TAG = "cu042"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

BEN = bytes.fromhex("bb" * 28)
STRANGER = bytes.fromhex("99" * 28)
SCRIPT_H = bytes.fromhex("ee" * 28)
STAKE_H = bytes.fromhex("55" * 28)
POLICY = bytes.fromhex("11" * 28)
TOKEN = b"tok"
TXID = bytes.fromhex("77" * 32)
OWN_TX = bytes.fromhex("11" * 32)
BEN_TX = bytes.fromhex("22" * 32)
START, DURATION, INITIAL = 1000, 1000, 10_000_000
FEE = 200_000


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


NO_DATUM = C.Constr(0, ())


def inline(d):
    return C.Constr(2, (d,))


def txout(addr, lovelace, assets=(), datum=NO_DATUM):
    return C.Constr(0, (addr, value(lovelace, assets), datum, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def config(ben=BEN, start=START, duration=DURATION, initial=INITIAL):
    return C.Constr(0, (C.b(ben), C.i(start), C.i(duration), C.i(initial)))


def action(amount):
    return C.Constr(0, (C.i(amount),))


def interval(t, closed=True):
    return C.Constr(0, (C.bound(C.finite(t), closed), C.bound(C.pos_inf(), True)))


def ben_out(lovelace):
    return txout(C.ledger_address(BEN), lovelace)


DATUM = config()


def ctx(requested, t=1500, contract=INITIAL, assets=(), datum=DATUM, redeemer=None,
        signers=(BEN,), fee=FEE, extra_inputs=(), outputs=None, ben_in=5_000_000,
        cont_lovelace=None, cont_assets=None, cont_addr=None, cont_datum=None,
        ben_out_lovelace=None, closed=True, purpose_datum="default", own_datum=None):
    own = txin(OWN_TX, 0, txout(script_addr(), contract, assets, inline(datum if own_datum is None else own_datum)))
    ins = [own, txin(BEN_TX, 0, txout(C.ledger_address(BEN), ben_in))] + list(extra_inputs)
    if outputs is None:
        cl = contract - requested if cont_lovelace is None else cont_lovelace
        ca = assets if cont_assets is None else cont_assets
        cd = datum if cont_datum is None else cont_datum
        cont = txout(script_addr() if cont_addr is None else cont_addr, cl, ca, inline(cd))
        bo = requested + ben_in - fee if ben_out_lovelace is None else ben_out_lovelace
        outputs = [ben_out(bo)]
        if requested != contract:
            outputs.append(cont)
    info = C.tx_info(inputs=ins, outputs=list(outputs), fee=fee, signatories=list(signers),
                     validity=interval(t, closed), tx_id=TXID)
    pd = datum if purpose_datum == "default" else purpose_datum
    si = C.spending_script_info(OWN_TX, 0, pd)
    return C.script_context(info, action(requested) if redeemer is None else redeemer, si)


TOK = [(POLICY, TOKEN, 7)]
c = ctx
cases = [
    ("mid-vesting partial withdrawal", c(5_000_000), DATUM, action(5_000_000), "accept", "accept"),  # VestingValidator.scala:70-81,99-121 mid-vesting partial withdrawal, balanced, identical continuation
    ("one over cap", c(5_000_001), DATUM, action(5_000_001), "reject", "reject"),  # VestingValidator.scala:78-81 requested one over the vested cap
    ("exact cap one ms before full vest", c(9_990_000, t=1999), DATUM, action(9_990_000), "accept", "accept"),  # VestingValidator.scala:78-81,127-130 requested exactly the cap one ms before full vest
    ("one over cap one ms before full vest", c(9_990_001, t=1999), DATUM, action(9_990_001), "reject", "reject"),  # VestingValidator.scala:78-81,127-130 requested one over the cap one ms before full vest
    ("time at start vests nothing", c(1, t=1000), DATUM, action(1), "reject", "reject"),  # VestingValidator.scala:128-130 time at start gives vested 0: positive request
    ("time before start", c(1, t=999), DATUM, action(1), "reject", "reject"),  # VestingValidator.scala:127 time before start gives vested 0
    ("zero requested amount", c(0), DATUM, action(0), "reject", "reject"),  # VestingValidator.scala:51 zero requested amount
    ("beneficiary does not sign", c(5_000_000, signers=()), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:74-77 beneficiary does not sign
    ("stranger signs", c(5_000_000, signers=(STRANGER,)), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:74-77 a stranger signs instead
    ("beneficiary output one short", c(5_000_000, ben_out_lovelace=9_799_999), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:94-97 beneficiary output one lovelace short
    ("beneficiary output one over", c(5_000_000, ben_out_lovelace=9_800_001), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:94-97 beneficiary output one lovelace over
    ("different fee", c(5_000_000, fee=300_000), DATUM, action(5_000_000), "accept", "accept"),  # VestingValidator.scala:88-97 a different fee changes the expected output
    ("two vesting inputs", c(5_000_000, extra_inputs=[txin(OWN_TX, 1, txout(script_addr(True), 1_000_000, (), inline(DATUM)))]), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:59-62 two vesting inputs
    ("whole amount at full vest", c(10_000_000, t=2000), DATUM, action(10_000_000), "accept", "accept"),  # VestingValidator.scala:99 fully vested, withdraw the whole contract amount: no continuation needed
    ("whole amount with unrelated contract output", c(10_000_000, t=2000, outputs=[ben_out(10_000_000 + 5_000_000 - FEE), txout(script_addr(), 3_000_000, (), inline(config(initial=1)))]), DATUM, action(10_000_000), "accept", "accept"),  # VestingValidator.scala:99 whole-amount withdrawal may still carry an unrelated contract output
    ("partial withdrawal, no continuation", c(5_000_000, outputs=[ben_out(9_800_000)]), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:101 partial withdrawal, no continuing output
    ("partial withdrawal, two continuations", c(5_000_000, outputs=[ben_out(9_800_000), txout(script_addr(), 2_500_000, (), inline(DATUM)), txout(script_addr(), 2_500_000, (), inline(DATUM))]), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:101 partial withdrawal, two continuing outputs
    ("continuation staking part changed", c(5_000_000, cont_addr=script_addr(True)), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:105-108 continuation keeps the credential but changes the staking part
    ("continuation lovelace one short", c(5_000_000, cont_lovelace=4_999_999), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:113-116 continuation lovelace one short
    ("continuation lovelace one over", c(5_000_000, cont_lovelace=5_000_001), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:113-116 continuation lovelace one over
    ("native token preserved", c(5_000_000, assets=TOK), DATUM, action(5_000_000), "accept", "accept"),  # VestingValidator.scala:110-116 native token preserved in the continuation
    ("native token stripped", c(5_000_000, assets=TOK, cont_assets=[]), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:110-116 native token stripped from the continuation
    ("native token added", c(5_000_000, cont_assets=TOK), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:113-116 extra native token added to the continuation
    ("continuation datum differs", c(5_000_000, cont_datum=config(duration=999)), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:118-121 continuation datum differs
    ("continuation carries a datum hash", c(5_000_000, outputs=[ben_out(9_800_000), txout(script_addr(), 5_000_000, (), C.Constr(1, (C.b(bytes(32)),)))]), DATUM, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:118-121 continuation carries a datum hash, not the inline datum
    ("datum absent", c(5_000_000, purpose_datum=None), None, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:47 datum absent
    ("datum with three fields", c(5_000_000, purpose_datum=C.Constr(0, (C.b(BEN), C.i(START), C.i(DURATION)))), C.Constr(0, (C.b(BEN), C.i(START), C.i(DURATION))), action(5_000_000), "reject", "reject"),  # VestingValidator.scala:14-20 Config is the four-field case class (:14-20); the three-field datum fails the strict decode (:48)
    ("redeemer without amount", c(5_000_000, redeemer=C.Constr(0, ())), DATUM, C.Constr(0, ()), "reject", "reject"),  # VestingValidator.scala:23 Action carries the amount (:23); a redeemer without it fails the strict decode (:49)
    ("surplus before start", c(2_000_000, t=999, contract=12_000_000), DATUM, action(2_000_000), "accept", "accept"),  # VestingValidator.scala:70-72,78-81 surplus UTxO, released negative: pre-start request up to the surplus
    ("duration zero at start", c(10_000_000, t=1000, datum=config(duration=0), own_datum=config(duration=0)), config(duration=0), action(10_000_000), "accept", "accept"),  # VestingValidator.scala:126-128 duration 0: at start the second arm vests everything
    ("open lower bound", c(5_000_000, closed=False), DATUM, action(5_000_000), "accept", "accept"),  # VestingValidator.scala:68 open lower bound read as its bare value
    ("beneficiary paid by two identical outputs", c(5_000_000, outputs=[ben_out(4_900_000), ben_out(4_900_000), txout(script_addr(), 5_000_000, (), inline(DATUM))]), DATUM, action(5_000_000), "accept", "accept"),  # VestingValidator.scala:83-97 beneficiary paid by two identical outputs: sums both
    ("minting purpose", C.script_context(C.tx_info(tx_id=TXID), action(5_000_000), C.minting_script_info(SCRIPT_H)), None, action(5_000_000), "reject", "reject"),  # VestingValidator.scala:41-46 a spending validator handles no minting purpose
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
