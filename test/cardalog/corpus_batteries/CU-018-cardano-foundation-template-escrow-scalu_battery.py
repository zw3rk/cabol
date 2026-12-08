# PROVENANCE (lane 94 r34, mechanically checked):
#   unit: CU-018-cardano-foundation-template-escrow-scalu
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : escrow/fullstack/scalus/EscrowValidator.scala
#   fetched blob sha: 36f669c97c4c5874f12a1bd4f38af21a3b7b0ff1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 0f01f2ac3e639e613358d014a935a594b116d748376edb8d837932c27f66ca1a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator parameters; seller/buyer/amounts ride the datum).
# SOURCE COPY: repo artifact (open-world re-expression: strict Config and
# Action casts; contractBalance as a lovelace sum over every input at the own
# payment credential; Deposit/Pay/Refund as written).
# WIRE SHAPE (verified row-by-row against the fetched original EscrowValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Config(seller: PubKeyHash, buyer: PubKeyHash, escrowAmount: Lovelace, initializationAmount: Lovelace) = Constr 0 [seller, buyer, escrowAmount, initializationAmount] @ EscrowValidator.scala:14-20
#   redeemer: Action = Deposit = Constr 0 [] | Pay = Constr 1 [] | Refund = Constr 2 [] @ EscrowValidator.scala:28-31
#   validator core: spend @ EscrowValidator.scala:45-67; Deposit @ EscrowValidator.scala:69-110; Pay @ EscrowValidator.scala:112-148; Refund @ EscrowValidator.scala:150-185
# WIRE-DATUM: Constr(tags=0;arity=4) | Constr(tags=0;arity=3) | none @ EscrowValidator.scala:14-20
# WIRE-REDEEMER: Constr(tags=0..3;arity=0) @ EscrowValidator.scala:28-31
#   row 1: EscrowValidator.scala:76-109 (Deposit honest: both ACCEPT)
#   row 2: EscrowValidator.scala:76-79 (Deposit, buyer did not sign: both REJECT)
#   row 3: EscrowValidator.scala:83-85 (Deposit, two contract outputs: both REJECT)
#   row 4: EscrowValidator.scala:81-88 (Deposit, no buyer output: both REJECT)
#   row 5: EscrowValidator.scala:81-88 (Deposit, two buyer outputs: both REJECT)
#   row 6: EscrowValidator.scala:90-93 (Deposit, contract balance != init: both REJECT)
#   row 7: EscrowValidator.scala:95-100 (Deposit, contract output holds escrow only: both REJECT)
#   row 8: EscrowValidator.scala:102-107 (Deposit, continuing datum changed: both REJECT)
#   row 9: EscrowValidator.scala:102-108 (Deposit, continuing output without inline datum: both REJECT)
#   row 10: EscrowValidator.scala:56-57, EscrowValidator.scala:90-93 (Deposit, init split over two script inputs: both ACCEPT, balance sums the credential)
#   row 11: EscrowValidator.scala:117-147 (Pay honest: both ACCEPT)
#   row 12: EscrowValidator.scala:142-147 (Pay, seller underpaid: both REJECT)
#   row 13: EscrowValidator.scala:142-147 (Pay, seller paid over two outputs summing to total: both ACCEPT)
#   row 14: EscrowValidator.scala:132-135 (Pay, no buyer output: both REJECT)
#   row 15: EscrowValidator.scala:137-140 (Pay, seller signs instead of buyer: both REJECT)
#   row 16: EscrowValidator.scala:117-120 (Pay, contract not fully funded: both REJECT)
#   row 17: EscrowValidator.scala:127-130 (Pay, no seller output: both REJECT)
#   row 18: EscrowValidator.scala:155-183 (Refund honest: both ACCEPT)
#   row 19: EscrowValidator.scala:175-178 (Refund, buyer signs instead of seller: both REJECT)
#   row 20: EscrowValidator.scala:180-183 (Refund, buyer overpaid: both REJECT)
#   row 21: EscrowValidator.scala:180-183 (Refund, buyer underpaid: both REJECT)
#   row 22: EscrowValidator.scala:165-168 (Refund, no seller output: both REJECT)
#   row 23: EscrowValidator.scala:59-66 (unknown redeemer tag: both REJECT)
#   row 24: EscrowValidator.scala:51 (datum absent: both REJECT)
#   row 25: EscrowValidator.scala:52 (malformed three-field datum: both REJECT)
#   row 26: EscrowValidator.scala:45-50 (minting purpose: both REJECT)
#   row 27: EscrowValidator.scala:117-120 (Pay, own credential funded by two script inputs: both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-018-cardano-foundation-template-escrow-scalu (FAITHFUL).

Oracle: pinned original escrow/fullstack/scalus/EscrowValidator.scala @ cbc86fc5
(blob 36f669c9). contractBalance is the lovelace summed over every input at the
own credential (:56-57); Deposit (:69-110), Pay (:112-148) and Refund (:150-185)
are read from the source, and every row's `orig` verdict is derived from the
cited lines. The artifact expresses all three legs exactly: Config/Action are
strict casts, the balance is a sum_all over tx_input/3 + in_output/2 +
out_script_hash/2, party outputs are matched by key credential, Deposit's datum
preservation is a strict re-cast of the continuing inline datum against the
spent fields. Dual-verdict rows (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-018-cardano-foundation-template-escrow-scalu"
TAG = "cu018"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

SELLER = bytes.fromhex("5a" * 28)
BUYER = bytes.fromhex("5b" * 28)
OTHER = bytes.fromhex("5c" * 28)
SH = bytes.fromhex("dd" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
ESC = 10_000_000
INIT = 2_000_000
TOTAL = ESC + INIT

DEPOSIT = C.Constr(0, ())
PAY = C.Constr(1, ())
REFUND = C.Constr(2, ())
BAD = C.Constr(3, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def config(seller=SELLER, buyer=BUYER, esc=ESC, init=INIT):
    return C.Constr(0, (C.b(seller), C.b(buyer), C.i(esc), C.i(init)))


DAT = config()
SADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))


def script_out(lovelace, datum=None):
    od = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (SADDR, C.ada_value(lovelace), od, C.nothing()))


def script_in(txid, idx, lovelace):
    return C.Constr(0, (C.tx_out_ref(txid, idx), script_out(lovelace)))


def ctx(sigs, inputs, outputs, redeemer, datum=DAT, purpose=None):
    info = C.tx_info(inputs=inputs, outputs=outputs, signatories=list(sigs))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


IN_INIT = [script_in(TXID, 0, INIT)]
IN_FULL = [script_in(TXID, 0, TOTAL)]
DEP_OUT = [script_out(TOTAL, DAT), C.tx_out(BUYER, 3_000_000)]

cases = [
    ("deposit honest (source ACCEPT; artifact ACCEPT)", ctx([BUYER], IN_INIT, DEP_OUT, DEPOSIT), DAT, DEPOSIT, "accept", "accept"),  # EscrowValidator.scala:76-109
    ("deposit buyer did not sign (source REJECT; artifact REJECT)", ctx([OTHER], IN_INIT, DEP_OUT, DEPOSIT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:76-79
    ("deposit two contract outputs (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, [script_out(TOTAL // 2, DAT), script_out(TOTAL // 2, DAT), C.tx_out(BUYER, 3_000_000)], DEPOSIT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:83-85
    ("deposit no buyer output (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, [script_out(TOTAL, DAT)], DEPOSIT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:81-88
    ("deposit two buyer outputs (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, [script_out(TOTAL, DAT), C.tx_out(BUYER, 1_000_000), C.tx_out(BUYER, 2_000_000)], DEPOSIT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:81-88
    ("deposit contract balance not init (source REJECT; artifact REJECT)", ctx([BUYER], [script_in(TXID, 0, INIT + 1)], DEP_OUT, DEPOSIT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:90-93
    ("deposit contract output holds escrow only (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, [script_out(ESC, DAT), C.tx_out(BUYER, 3_000_000)], DEPOSIT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:95-100
    ("deposit continuing datum changed (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, [script_out(TOTAL, config(esc=ESC + 1)), C.tx_out(BUYER, 3_000_000)], DEPOSIT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:102-107
    ("deposit continuing output without inline datum (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, [script_out(TOTAL), C.tx_out(BUYER, 3_000_000)], DEPOSIT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:102-108
    ("deposit init split over two script inputs (source ACCEPT; artifact ACCEPT)", ctx([BUYER], [script_in(TXID, 0, INIT // 2), script_in(TXID2, 1, INIT // 2)], DEP_OUT, DEPOSIT), DAT, DEPOSIT, "accept", "accept"),  # EscrowValidator.scala:56-57, EscrowValidator.scala:90-93
    ("pay honest (source ACCEPT; artifact ACCEPT)", ctx([BUYER], IN_FULL, [C.tx_out(SELLER, TOTAL), C.tx_out(BUYER, 1_000_000)], PAY), DAT, PAY, "accept", "accept"),  # EscrowValidator.scala:117-147
    ("pay seller underpaid (source REJECT; artifact REJECT)", ctx([BUYER], IN_FULL, [C.tx_out(SELLER, TOTAL - 1), C.tx_out(BUYER, 1_000_000)], PAY), DAT, PAY, "reject", "reject"),  # EscrowValidator.scala:142-147
    ("pay seller paid over two outputs (source ACCEPT; artifact ACCEPT)", ctx([BUYER], IN_FULL, [C.tx_out(SELLER, 7_000_000), C.tx_out(SELLER, 5_000_000), C.tx_out(BUYER, 1_000_000)], PAY), DAT, PAY, "accept", "accept"),  # EscrowValidator.scala:142-147
    ("pay no buyer output (source REJECT; artifact REJECT)", ctx([BUYER], IN_FULL, [C.tx_out(SELLER, TOTAL)], PAY), DAT, PAY, "reject", "reject"),  # EscrowValidator.scala:132-135
    ("pay seller signs instead of buyer (source REJECT; artifact REJECT)", ctx([SELLER], IN_FULL, [C.tx_out(SELLER, TOTAL), C.tx_out(BUYER, 1_000_000)], PAY), DAT, PAY, "reject", "reject"),  # EscrowValidator.scala:137-140
    ("pay contract not fully funded (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, [C.tx_out(SELLER, TOTAL), C.tx_out(BUYER, 1_000_000)], PAY), DAT, PAY, "reject", "reject"),  # EscrowValidator.scala:117-120
    ("pay no seller output (source REJECT; artifact REJECT)", ctx([BUYER], IN_FULL, [C.tx_out(BUYER, TOTAL)], PAY), DAT, PAY, "reject", "reject"),  # EscrowValidator.scala:127-130
    ("refund honest (source ACCEPT; artifact ACCEPT)", ctx([SELLER], IN_FULL, [C.tx_out(BUYER, ESC), C.tx_out(SELLER, INIT)], REFUND), DAT, REFUND, "accept", "accept"),  # EscrowValidator.scala:155-183
    ("refund buyer signs instead of seller (source REJECT; artifact REJECT)", ctx([BUYER], IN_FULL, [C.tx_out(BUYER, ESC), C.tx_out(SELLER, INIT)], REFUND), DAT, REFUND, "reject", "reject"),  # EscrowValidator.scala:175-178
    ("refund buyer overpaid (source REJECT; artifact REJECT)", ctx([SELLER], IN_FULL, [C.tx_out(BUYER, ESC + 1), C.tx_out(SELLER, INIT - 1)], REFUND), DAT, REFUND, "reject", "reject"),  # EscrowValidator.scala:180-183
    ("refund buyer underpaid (source REJECT; artifact REJECT)", ctx([SELLER], IN_FULL, [C.tx_out(BUYER, ESC - 1), C.tx_out(SELLER, INIT + 1)], REFUND), DAT, REFUND, "reject", "reject"),  # EscrowValidator.scala:180-183
    ("refund no seller output (source REJECT; artifact REJECT)", ctx([SELLER], IN_FULL, [C.tx_out(BUYER, ESC)], REFUND), DAT, REFUND, "reject", "reject"),  # EscrowValidator.scala:165-168
    ("unknown redeemer tag (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, DEP_OUT, BAD), DAT, BAD, "reject", "reject"),  # EscrowValidator.scala:59-66
    ("datum absent (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, DEP_OUT, DEPOSIT, datum=None), None, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:51
    ("malformed three-field datum (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, DEP_OUT, DEPOSIT, datum=C.Constr(0, (C.b(SELLER), C.b(BUYER), C.i(ESC)))), C.Constr(0, (C.b(SELLER), C.b(BUYER), C.i(ESC))), DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:52
    ("minting purpose (source REJECT; artifact REJECT)", ctx([BUYER], IN_INIT, DEP_OUT, DEPOSIT, purpose=MINT), DAT, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:45-50
    ("pay own credential funded by two script inputs (source ACCEPT; artifact ACCEPT)", ctx([BUYER], [script_in(TXID, 0, 7_000_000), script_in(TXID2, 1, 5_000_000)], [C.tx_out(SELLER, TOTAL), C.tx_out(BUYER, 1_000_000)], PAY), DAT, PAY, "accept", "accept"),  # EscrowValidator.scala:117-120
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
