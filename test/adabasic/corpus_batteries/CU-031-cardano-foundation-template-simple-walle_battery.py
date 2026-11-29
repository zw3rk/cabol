# PROVENANCE (lane 99 r34, mechanically checked):
#   unit: CU-031-cardano-foundation-template-simple-walle
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-wallet/onchain/aiken/validators/funds.ak
#   fetched blob sha: 1d9fa58ef29fd8fce3f27e51bc67ac9cdb7c207e (origin: github; == ledger original.blob_sha)
#   source sha256: 1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# funds.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none (source ignores _datum_opt so no datum type constrains spends, funds.ak:22)
#   redeemer: funds.ak:15-18 KIND Action { ExecuteTx = Constr 0 [], Withdraw = Constr 1 [] }
# WIRE-DATUM: Constr(tags=0;arity=0|1)|int|none @ funds.ak:22
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|1)|int @ funds.ak:15-18
#   row 1: funds.ak:73-75
#   row 2: funds.ak:22-22
#   row 3: funds.ak:22-22
#   row 4: funds.ak:22-22
#   row 5: funds.ak:73-75
#   row 6: funds.ak:73-75
#   row 7: funds.ak:73-75
#   row 8: funds.ak:34-70
#   row 9: funds.ak:67-70
#   row 10: funds.ak:35-35
#   row 11: funds.ak:62-63
#   row 12: funds.ak:15-18
#   row 13: funds.ak:15-18
#   row 14: funds.ak:15-18
#   row 15: funds.ak:15-18
#   row 16: funds.ak:79-81
#   row 17: funds.ak:79-81
#!/usr/bin/env python3
"""Battery CU-031 wallet (r34 N4 CONST-owner PARTIAL rewrite).

Oracle: funds.ak @ cbc86fc spend: the validator is parameterized by
the owner key (funds.ak:20), ignores the datum (_datum_opt,
funds.ak:22), and dispatches the Action redeemer (ExecuteTx Constr 0,
Withdraw Constr 1, funds.ak:15-18). Withdraw accepts iff the owner
signed (funds.ak:73-75); ExecuteTx accepts on the valid intent shape
(exactly-one intent input, inline PaymentIntent, marker re-check,
exact payment, marker burn, funds.ak:34-70).

The artifact renders the applied instance for the battery key as a
CONST (the applied script argument), keeps the strict Action dispatch,
runs the Withdraw owner sweep, and fails the ExecuteTx arm closed
(its intent-input/marker/burn mechanics need input/output/mint
inspection). Intent contexts mirror the reviewed r33 oracle battery
shapes (intent input with inline datum, exact payment outputs, marker
burn); the artifact rejects every ExecuteTx context regardless.
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as BLIB
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-031-cardano-foundation-template-simple-walle"
TAG = "cu031"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
TXID = bytes.fromhex("cc" * 32)
K_A = bytes([0x0A]) * 28
K_B = bytes([0x0B]) * 28
K_C = bytes([0x0C]) * 28
INTENT_TXID = bytes.fromhex("99" * 32)
INTENT_SH = bytes([0x66]) * 28
W_POL = bytes([0x77]) * 28
MARK = b"INTENT_MARKER"
AMT = 3_000_000
EXEC = C.Constr(0, ())
WDR = C.Constr(1, ())
D0 = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)
CERT = C.certifying_script_info()
REC_ADDR = C.ledger_address(K_C)
INTENT_DATUM = C.Constr(0, (REC_ADDR, C.i(AMT), C.b(b"memo")))


def script_addr(sh):
    return C.Constr(0, (C.Constr(1, (C.b(sh),)), C.nothing()))


def datum_in(tx_id, idx, sh, lovelace, datum):
    return C.Constr(0, (C.tx_out_ref(tx_id, idx),
                        C.Constr(0, (script_addr(sh), C.ada_value(lovelace),
                                     C.Constr(2, (datum,)), C.nothing()))))


def intent_input():
    return datum_in(INTENT_TXID, 0, INTENT_SH, 2_000_000, INTENT_DATUM)


def exec_data(signers, datum=D0, redeemer=EXEC, intents=None, pay=AMT, burn=-1):
    ins = [C.tx_in(TXID, 0, K_A, 5_000_000)]
    if intents is None:
        intents = [intent_input()]
    ins.extend(intents)
    outs = [C.tx_out(K_C, pay), C.tx_out(K_A, 1_000_000)]
    info = C.tx_info(inputs=ins, outputs=outs,
                     mint=None if burn is None else C.mint_value(W_POL, MARK, burn),
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


def wdr_data(signers, datum=D0, redeemer=WDR, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("withdraw owner signs unit datum", wdr_data([K_A]), D0, WDR, "accept", "accept"),  # funds.ak:73-75 owner sweep
    ("withdraw owner signs datum-less", wdr_data([K_A], datum=None), None, WDR, "accept", "accept"),  # funds.ak:22-22 datum ignored; no DIM
    ("withdraw owner signs datum int", wdr_data([K_A], datum=C.i(7)), C.i(7), WDR, "accept", "accept"),  # funds.ak:22-22 datum ignored; no DIM
    ("withdraw owner signs datum C0[B]", wdr_data([K_A], datum=C.Constr(0, (C.b(K_B),))), C.Constr(0, (C.b(K_B),)), WDR, "accept", "accept"),  # funds.ak:22-22 datum ignored; no DIM
    ("withdraw signers B,A unit datum", wdr_data([K_B, K_A]), D0, WDR, "accept", "accept"),  # funds.ak:73-75 membership
    ("withdraw other signs unit datum", wdr_data([K_B]), D0, WDR, "reject", "reject"),  # funds.ak:73-75 owner mismatch
    ("withdraw unsigned unit datum", wdr_data([]), D0, WDR, "reject", "reject"),  # funds.ak:73-75 no signature
    ("executeTx valid intent owner signs", exec_data([K_A]), D0, EXEC, "accept", "reject"),  # funds.ak:34-70 valid intent; intent mechanics fail closed (disclosed)
    ("executeTx valid intent other signs", exec_data([K_B]), D0, EXEC, "reject", "reject"),  # funds.ak:67-70 owner must sign
    ("executeTx no intent input", exec_data([K_A], intents=[]), D0, EXEC, "reject", "reject"),  # funds.ak:35-35 exactly-one intent input
    ("executeTx no burn", exec_data([K_A], burn=None), D0, EXEC, "reject", "reject"),  # funds.ak:62-63 marker burn
    ("redeemer tag 2 owner signs", wdr_data([K_A], redeemer=C.Constr(2, ())), D0, C.Constr(2, ()), "reject", "reject"),  # funds.ak:15-18 Action decode rejects tag 2
    ("redeemer int owner signs", wdr_data([K_A], redeemer=C.i(1)), D0, C.i(1), "reject", "reject"),  # funds.ak:15-18 Action decode rejects non-Constr
    ("withdraw-with-field C1[I] owner signs", wdr_data([K_A], redeemer=C.Constr(1, (C.i(0),))), D0, C.Constr(1, (C.i(0),)), "reject", "accept"),  # funds.ak:15-18 Aiken arity check rejects fields; SELECT matches tag 1 (decided allowance)
    ("executeTx-with-field C0[I] owner signs", exec_data([K_A], redeemer=C.Constr(0, (C.i(0),))), D0, C.Constr(0, (C.i(0),)), "reject", "reject"),  # funds.ak:15-18 fields rejected; ExecuteTx arm fails closed either way
    ("withdraw owner signs minting purpose", wdr_data([K_A], purpose=MINT), D0, WDR, "reject", "reject"),  # funds.ak:79-81 spend only
    ("withdraw owner signs certifying purpose", wdr_data([K_A], purpose=CERT), D0, WDR, "reject", "reject"),  # funds.ak:79-81 spend only
]

if __name__ == "__main__":
    arts = BLIB.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(BLIB.run_cases(TAG, UNIT, cases, arts, prefix=None))
