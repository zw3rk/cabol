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
#   row 1: funds.ak:75
#   row 2: funds.ak:22
#   row 3: funds.ak:22
#   row 4: funds.ak:22
#   row 5: funds.ak:75
#   row 6: funds.ak:75
#   row 7: funds.ak:75
#   row 8: funds.ak:34-70
#   row 9: funds.ak:22
#   row 10: funds.ak:67-70
#   row 11: funds.ak:67-70
#   row 12: funds.ak:35-36
#   row 13: funds.ak:35-36
#   row 14: funds.ak:62-63
#   row 15: funds.ak:62-63
#   row 16: funds.ak:62-63
#   row 17: funds.ak:62-63
#   row 18: funds.ak:62-63
#   row 19: funds.ak:65-67
#   row 20: funds.ak:65-67
#   row 21: funds.ak:54
#   row 22: funds.ak:49-60
#   row 23: funds.ak:54-58
#   row 24: funds.ak:54
#   row 25: funds.ak:54
#   row 26: funds.ak:54
#   row 27: funds.ak:67
#   row 28: funds.ak:37
#   row 29: funds.ak:37
#   row 30: funds.ak:38
#   row 31: funds.ak:38
#   row 32: funds.ak:36
#   row 33: funds.ak:36
#   row 34: funds.ak:41-48
#   row 35: funds.ak:41-48
#   row 36: funds.ak:15-18
#   row 37: funds.ak:15-18
#   row 38: funds.ak:15-18
#   row 39: funds.ak:15-18
#   row 40: funds.ak:79-81
#   row 41: funds.ak:79-81
#!/usr/bin/env python3
"""Battery CU-031 wallet (Wave 3a open-world re-expression).

Oracle: funds.ak @ cbc86fc spend: the validator is parameterized by
the owner key and the wallet script hash (funds.ak:20), ignores the
datum (_datum_opt, funds.ak:22), and dispatches the Action redeemer
(ExecuteTx Constr 0, Withdraw Constr 1, funds.ak:15-18). Withdraw accepts
iff the owner signed (funds.ak:75); ExecuteTx accepts iff exactly one
input holds the wallet's INTENT_MARKER (funds.ak:35-36) with an inline
PaymentIntent datum (:37-38, intent.ak:11-15 Constr 0 [recipient Address,
lovelace_amt Int, data ByteArray]), the first INTENT_MARKER asset of that
input is under the wallet policy (:41-48), the outputs at the recipient
address pay exactly lovelace_amt (:49-60, :67), the marker is burned
(mint quantity -1, :62-63) and the owner signed (:67-70).

The artifact is open-world Structured BASIC: Owner and WalletScriptHash
are PARAMETERs applied from the --params sidecar generated here at
runtime, the validator never reads Ctx.Datum, and ExecuteTx is modeled:
exactly one input carries the wallet marker with quantity one, that
input's inline datum decodes as PaymentIntent, the first INTENT_MARKER
entry of its flattened value in fold order must be the wallet's (map
folds preserve the fed pair order, exactly the source list.find,
:41-48), the recipient outputs sum exactly to lovelace_amt, the
(wallet, marker, -1) burn entry is required, and the owner must sign.
The foreign-marker-first row rejects on both sides; a marker name under
two policies with an adversarial flatten order outside the battery is
the stated boundary.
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
import json as _json
TXID = bytes.fromhex("cc" * 32)
K_A = bytes([0x0A]) * 28
K_B = bytes([0x0B]) * 28
K_C = bytes([0x0C]) * 28
INTENT_TXID = bytes.fromhex("99" * 32)
WALLET = bytes([0x66]) * 28
FOREIGN = bytes([0x55]) * 28
LATE = bytes([0x88]) * 28
MARK = b"INTENT_MARKER"
AMT = 3_000_000
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu031.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Owner": K_A.hex(), "WalletScriptHash": WALLET.hex()}, _f)
EXEC = C.Constr(0, ())
WDR = C.Constr(1, ())
D0 = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)
CERT = C.certifying_script_info()
REC_ADDR = C.ledger_address(K_C)
INTENT_DATUM = C.Constr(0, (REC_ADDR, C.i(AMT), C.b(b"memo")))


def script_addr(sh):
    return C.Constr(0, (C.Constr(1, (C.b(sh),)), C.nothing()))


def marker_value(lovelace, policies=(WALLET,)):
    """ADA plus one INTENT_MARKER under each listed policy (fed order)."""
    entries = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol in policies:
        entries.append((C.b(pol), C.Map(((C.b(MARK), C.i(1)),))))
    return C.Map(tuple(entries))


def utxo_in(tx_id, idx, addr, value, od):
    return C.Constr(0, (C.tx_out_ref(tx_id, idx),
                        C.Constr(0, (addr, value, od, C.nothing()))))


def intent_input(datum=INTENT_DATUM, policies=(WALLET,), idx=0, addr=None,
                 od=None):
    if od is None:
        od = C.Constr(2, (datum,))
    return utxo_in(INTENT_TXID, idx, script_addr(WALLET) if addr is None else addr,
                   marker_value(2_000_000, policies), od)


def exec_data(signers, datum=D0, redeemer=EXEC, intents=None, outs=None,
              mint="burn"):
    ins = [C.tx_in(TXID, 0, K_A, 5_000_000)]
    ins.extend([intent_input()] if intents is None else intents)
    if outs is None:
        outs = [C.tx_out(K_C, AMT), C.tx_out(K_A, 1_000_000)]
    if mint == "burn":
        mint = C.mint_value(WALLET, MARK, -1)
    info = C.tx_info(inputs=ins, outputs=outs, mint=mint,
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


def wdr_data(signers, datum=D0, redeemer=WDR, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


def mint2(entries):
    return C.Map(tuple((C.b(pol), C.Map(((C.b(tok), C.i(q)),))) for pol, tok, q in entries))


def intent_with(recipient, amt):
    return C.Constr(0, (recipient, C.i(amt), C.b(b"memo")))


STAKE_ADDR = C.Constr(0, (C.pubkey_credential(K_C), C.just(C.Constr(0, (C.pubkey_credential(K_B),)))))
SCRIPT_REC = script_addr(LATE)


def out_at(addr, lovelace):
    return C.Constr(0, (addr, C.ada_value(lovelace), C.Constr(0, ()), C.nothing()))


cases = [
    ("withdraw owner signs unit datum", wdr_data([K_A]), D0, WDR, "accept", "accept"),  # funds.ak:75 owner sweep
    ("withdraw owner signs datum-less", wdr_data([K_A], datum=None), None, WDR, "accept", "accept"),  # funds.ak:22 datum ignored
    ("withdraw owner signs datum int", wdr_data([K_A], datum=C.i(7)), C.i(7), WDR, "accept", "accept"),  # funds.ak:22 datum ignored
    ("withdraw owner signs datum C0[B]", wdr_data([K_A], datum=C.Constr(0, (C.b(K_B),))), C.Constr(0, (C.b(K_B),)), WDR, "accept", "accept"),  # funds.ak:22 datum ignored
    ("withdraw signers B,A unit datum", wdr_data([K_B, K_A]), D0, WDR, "accept", "accept"),  # funds.ak:75 membership
    ("withdraw other signs unit datum", wdr_data([K_B]), D0, WDR, "reject", "reject"),  # funds.ak:75 owner mismatch
    ("withdraw unsigned unit datum", wdr_data([]), D0, WDR, "reject", "reject"),  # funds.ak:75 no signature
    ("executeTx valid intent owner signs (source ACCEPT)", exec_data([K_A]), D0, EXEC, "accept", "accept"),  # funds.ak:34-70 valid intent; artifact models the arm
    ("executeTx valid intent datum-less owner signs (source ACCEPT)", exec_data([K_A], datum=None), None, EXEC, "accept", "accept"),  # funds.ak:22 datum ignored; artifact never reads Ctx.Datum
    ("executeTx valid intent other signs", exec_data([K_B]), D0, EXEC, "reject", "reject"),  # funds.ak:67-70 owner must sign
    ("executeTx valid intent unsigned", exec_data([]), D0, EXEC, "reject", "reject"),  # funds.ak:67-70 owner must sign
    ("executeTx no intent input", exec_data([K_A], intents=[]), D0, EXEC, "reject", "reject"),  # funds.ak:35-36 exactly-one intent input
    ("executeTx two intent inputs", exec_data([K_A], intents=[intent_input(), intent_input(idx=1)]), D0, EXEC, "reject", "reject"),  # funds.ak:35-36 expect [intent_refin]
    ("executeTx no burn", exec_data([K_A], mint=None), D0, EXEC, "reject", "reject"),  # funds.ak:62-63 marker burn
    ("executeTx mint +1 not burn", exec_data([K_A], mint=C.mint_value(WALLET, MARK, 1)), D0, EXEC, "reject", "reject"),  # funds.ak:62-63 quantity must be -1
    ("executeTx burn -2", exec_data([K_A], mint=C.mint_value(WALLET, MARK, -2)), D0, EXEC, "reject", "reject"),  # funds.ak:62-63 quantity must be exactly -1
    ("executeTx burn under foreign policy", exec_data([K_A], mint=C.mint_value(FOREIGN, MARK, -1)), D0, EXEC, "reject", "reject"),  # funds.ak:62-63 wallet policy burn
    ("executeTx burn plus unrelated mint (source ACCEPT)", exec_data([K_A], mint=mint2([(WALLET, MARK, -1), (LATE, b"zz", 5)])), D0, EXEC, "accept", "accept"),  # funds.ak:62-63 quantity_of only; other entries allowed
    ("executeTx overpays recipient", exec_data([K_A], outs=[C.tx_out(K_C, AMT + 1)]), D0, EXEC, "reject", "reject"),  # funds.ak:65-67 exact equality
    ("executeTx underpays recipient", exec_data([K_A], outs=[C.tx_out(K_C, AMT - 1)]), D0, EXEC, "reject", "reject"),  # funds.ak:65-67 exact equality
    ("executeTx pays other address", exec_data([K_A], outs=[C.tx_out(K_B, AMT)]), D0, EXEC, "reject", "reject"),  # funds.ak:54 recipient address
    ("executeTx pays recipient split over two outputs (source ACCEPT)", exec_data([K_A], outs=[C.tx_out(K_C, AMT - 1000), C.tx_out(K_C, 1000)]), D0, EXEC, "accept", "accept"),  # funds.ak:49-60 foldl sums outputs; artifact sums too
    ("executeTx pays recipient plus other output (source ACCEPT)", exec_data([K_A], outs=[C.tx_out(K_B, 9_000_000), C.tx_out(K_C, AMT)]), D0, EXEC, "accept", "accept"),  # funds.ak:54-58 other addresses ignored by the recipient sum
    ("executeTx recipient with stake part paid exactly (source ACCEPT)", exec_data([K_A], intents=[intent_input(datum=intent_with(STAKE_ADDR, AMT))], outs=[out_at(STAKE_ADDR, AMT)]), D0, EXEC, "accept", "accept"),  # funds.ak:54 full Address equality on the datum address
    ("executeTx recipient with stake part paid to bare key", exec_data([K_A], intents=[intent_input(datum=intent_with(STAKE_ADDR, AMT))], outs=[C.tx_out(K_C, AMT)]), D0, EXEC, "reject", "reject"),  # funds.ak:54 stake part differs
    ("executeTx script recipient paid exactly (source ACCEPT)", exec_data([K_A], intents=[intent_input(datum=intent_with(SCRIPT_REC, AMT))], outs=[out_at(SCRIPT_REC, AMT)]), D0, EXEC, "accept", "accept"),  # funds.ak:54 script-address recipient compares as Data
    ("executeTx zero-amount intent no payment (source ACCEPT)", exec_data([K_A], intents=[intent_input(datum=intent_with(REC_ADDR, 0))], outs=[C.tx_out(K_A, 1_000_000)]), D0, EXEC, "accept", "accept"),  # funds.ak:67 0 == 0 exact sum holds vacuously
    ("executeTx intent datum not inline (no datum)", exec_data([K_A], intents=[intent_input(od=C.Constr(0, ()))]), D0, EXEC, "reject", "reject"),  # funds.ak:37 expect InlineDatum
    ("executeTx intent datum hash only", exec_data([K_A], intents=[intent_input(od=C.Constr(1, (C.b(bytes([1]) * 32),)))]), D0, EXEC, "reject", "reject"),  # funds.ak:37 expect InlineDatum
    ("executeTx intent datum is integer", exec_data([K_A], intents=[intent_input(datum=C.i(7))]), D0, EXEC, "reject", "reject"),  # funds.ak:38 expect PaymentIntent
    ("executeTx intent datum missing fields", exec_data([K_A], intents=[intent_input(datum=C.Constr(0, (REC_ADDR,)))]), D0, EXEC, "reject", "reject"),  # funds.ak:38 expect PaymentIntent
    ("executeTx marker under foreign policy only", exec_data([K_A], intents=[intent_input(policies=(FOREIGN,))]), D0, EXEC, "reject", "reject"),  # funds.ak:36 inputs_with(wallet_script_hash)
    ("executeTx marker input at a pubkey address (source ACCEPT)", exec_data([K_A], intents=[intent_input(addr=C.ledger_address(K_B))]), D0, EXEC, "accept", "accept"),  # funds.ak:36 inputs_with ignores the address; artifact ignores it too
    ("executeTx wallet marker listed first then foreign (source ACCEPT)", exec_data([K_A], intents=[intent_input(policies=(WALLET, LATE))]), D0, EXEC, "accept", "accept"),  # funds.ak:41-48 first INTENT_MARKER asset is the wallet's; artifact first-marker find matches
    ("executeTx foreign marker listed before wallet marker (source REJECT)", exec_data([K_A], intents=[intent_input(policies=(FOREIGN, WALLET))]), D0, EXEC, "reject", "reject"),  # funds.ak:41-48 list.find hits the foreign marker first; expect Some((wallet_script_hash,..)) fails
    ("redeemer tag 2 owner signs", wdr_data([K_A], redeemer=C.Constr(2, ())), D0, C.Constr(2, ()), "reject", "reject"),  # funds.ak:15-18 Action decode rejects tag 2
    ("redeemer int owner signs", wdr_data([K_A], redeemer=C.i(1)), D0, C.i(1), "reject", "reject"),  # funds.ak:15-18 Action decode rejects non-Constr
    ("withdraw-with-field C1[I] owner signs", wdr_data([K_A], redeemer=C.Constr(1, (C.i(0),))), D0, C.Constr(1, (C.i(0),)), "reject", "reject"),  # funds.ak:15-18 Aiken arity check rejects fields
    ("executeTx-with-field C0[I] valid intent owner signs", exec_data([K_A], redeemer=C.Constr(0, (C.i(0),))), D0, C.Constr(0, (C.i(0),)), "reject", "reject"),  # funds.ak:15-18 Aiken arity check rejects fields
    ("withdraw owner signs minting purpose", wdr_data([K_A], purpose=MINT), D0, WDR, "reject", "reject"),  # funds.ak:79-81 spend only
    ("withdraw owner signs certifying purpose", wdr_data([K_A], purpose=CERT), D0, WDR, "reject", "reject"),  # funds.ak:79-81 spend only
]

if __name__ == "__main__":
    arts = BLIB.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                               extra=["--params", _sidecar])
    raise SystemExit(BLIB.run_cases(TAG, UNIT, cases, arts, prefix=None))
