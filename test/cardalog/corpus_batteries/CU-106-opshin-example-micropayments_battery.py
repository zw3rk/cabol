# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-106-opshin-example-micropayments
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/micropayments.py
#   fetched blob sha: 6129882ec5e15810ca2c10dfd35ac1d93610aa5f (origin: github; bytes fetched at the pinned commit)
#   source sha256: 907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; parties ride the spent datum).
# SOURCE COPY: batch copy rewrite-CU-106-opshin-example-micropayments/CU-106-....clog
# (byte-identical to the repo artifact) plus authored payment_channel_datum_v1.clog
# carrying payment_channel/5 (integer, payment_key_hash, integer,
# payment_key_hash, integer) per PaymentChannel (micropayments.py:14-21,
# CONSTR_ID 0, field order). The repo copy refuses compile (CLOG-E3102);
# the batch copy compiles default and -O1. No policy line altered.
# WIRE SHAPE (verified row-by-row against the fetched original micropayments.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PaymentChannel(balance_alice, pubkeyhash_alice, balance_bob, pubkeyhash_bob, nonce) (micropayments.py:14-21, CONSTR_ID 0)
#   redeemer: ChannelAction = Micropayments{payments} = Constr 0 [list] (micropayments.py:50-53) | TearDown = Constr 1 [] (micropayments.py:58-61)
#   validator core: TearDown -> either party signs AND each party's outputs cover its datum balance (micropayments.py:85-107); Micropayments -> per-payment fold with nonce/signature/balance checks (micropayments.py:110-173)
# WIRE-DATUM: Constr(tags=0;arity=5) @ micropayments.py:14-21
# WIRE-REDEEMER: Constr(tags=0;arity=1) | Constr(tags=1;arity=0) @ micropayments.py:50-61
#   row 1: micropayments.py:85-107 (TearDown, alice signs, floor outputs present: both ACCEPT; spent input carries the channel inline, outputs cover balances)
#   row 2: micropayments.py:85-107 (TearDown, bob signs, floor outputs present: both ACCEPT)
#   row 3: micropayments.py:87-90 (TearDown, nobody signs: both REJECT)
#   row 4: micropayments.py:91-106 (TearDown, floor outputs missing: source REJECTS, artifact REJECTS single-output-cover guard)
#   row 5: micropayments.py:110-173 (Micropayments leg fail-closed, degenerate batch: both REJECT; valid-signature batches unbuildable without ed25519: disclosed in docstring)
#   row 6: micropayments.py:73 (non-spending purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-106-opshin-example-micropayments (PARTIAL).

Oracle: pinned original examples/smart_contracts/micropayments.py @ 8708177
(fetched 907fc4ea... bytes). TearDown accepts iff either party signed and
every party's outputs cover its datum balance (:85-107). The Micropayments
fold (nonce replay, ed25519 over amount+nonce, balances, continuation
outputs, :110-173) is fail-closed.

Rows 1-2 are honored accepts (the spent input carries the channel inline,
as the source's own_utxo read demands; single outputs cover each balance).
Row 4 (missing floors) rejects on both sides via the single-output-cover
guard. The guard is strictly stronger than the source sum (split payouts
are the disclosed under-accept direction). The Micropayments acceptance
gap is documented, not row-proven: no ed25519 signer exists in the harness.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-106-opshin-example-micropayments"
TAG = "cu106"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

ALICE = bytes.fromhex("2a" * 28)
BOB = bytes.fromhex("2b" * 28)
TXID = bytes.fromhex("aa" * 32)
BAL_A = 3_000_000
BAL_B = 2_000_000
NONCE = 7


def channel(bal_a=BAL_A, a=ALICE, bal_b=BAL_B, b=BOB, nonce=NONCE):
    return C.Constr(0, (C.i(bal_a), C.b(a), C.i(bal_b), C.b(b), C.i(nonce)))


TEARDOWN = C.Constr(1, ())
MICRO = C.Constr(0, (C.List((C.Constr(0, (C.i(100), C.i(NONCE + 1), C.b(b"s"))),)),))
DAT = channel()
MINT = C.minting_script_info(bytes([5]) * 28)


def inline_input(pkh, datum_obj):
    addr = C.ledger_address(pkh)
    out = C.Constr(0, (addr, C.ada_value(BAL_A + BAL_B), C.Constr(2, (datum_obj,)), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, 0), out))


def ctx(signers, inputs, outputs, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=inputs, outputs=outputs,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


FULL_INPUTS = [inline_input(ALICE, DAT)]
FULL_OUTPUTS = [C.tx_out(ALICE, BAL_A), C.tx_out(BOB, BAL_B)]

cases = [
    ("teardown alice floors met (source ACCEPT)", ctx([ALICE], FULL_INPUTS, FULL_OUTPUTS, TEARDOWN), DAT, TEARDOWN, "accept", "accept"),  # micropayments.py:85-107
    ("teardown bob floors met (source ACCEPT)", ctx([BOB], FULL_INPUTS, FULL_OUTPUTS, TEARDOWN), DAT, TEARDOWN, "accept", "accept"),  # micropayments.py:85-107
    ("teardown nobody signs (source REJECT)", ctx([], FULL_INPUTS, FULL_OUTPUTS, TEARDOWN), DAT, TEARDOWN, "reject", "reject"),  # micropayments.py:87-90
    ("teardown floors missing (source REJECT; artifact REJECT)", ctx([ALICE], FULL_INPUTS, [], TEARDOWN), DAT, TEARDOWN, "reject", "reject"),  # micropayments.py:91-106
    ("micropayments degenerate (source REJECT; artifact REJECT)", ctx([ALICE], FULL_INPUTS, FULL_OUTPUTS, MICRO), DAT, MICRO, "reject", "reject"),  # micropayments.py:110-173
    ("non-spending purpose (source REJECT)", ctx([ALICE], FULL_INPUTS, FULL_OUTPUTS, TEARDOWN, purpose=MINT), DAT, TEARDOWN, "reject", "reject"),  # micropayments.py:73
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
