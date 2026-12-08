# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-030-cardano-foundation-template-simple-trans):
#   unit: CU-030-cardano-foundation-template-simple-trans
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-transfer/fullstack/scalus/SimpleTransferValidator.scala
#   fetched blob sha: bb52ca7682920c23e70b0c31764e24d8787c86b0 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params; owner/recipient ride the spent datum, amounts ride the redeemer).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: single-input gate, out_value_data/2 + map_entry/4 ADA-only checks, lovelace arithmetic, datum-equality).
# WIRE SHAPE (verified row-by-row against the fetched original SimpleTransferValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: case class Parties(owner, recipient) = Constr 0 [bytes28, bytes28] (SimpleTransferValidator.scala:14-18)
#   redeemer: enum Action = Deposit(Value) Constr 0 [value-map] | Withdraw(Value) Constr 1 [value-map] (SimpleTransferValidator.scala:21-23)
# WIRE-DATUM: Constr(tags=0;arity=2) | none @ SimpleTransferValidator.scala:14-18
# WIRE-REDEEMER: Constr(tags=0;arity=1) | Constr(tags=1;arity=1) @ SimpleTransferValidator.scala:21-23
#   row 1: SimpleTransferValidator.scala Deposit (owner deposits, output balance + amount, datum unchanged: both ACCEPT)
#   row 2: SimpleTransferValidator.scala Deposit (deposit must be signed by owner: both REJECT)
#   row 3: SimpleTransferValidator.scala Deposit (incorrect output amount: both REJECT)
#   row 4: SimpleTransferValidator.scala Deposit (output datum changed: both REJECT)
#   row 5: SimpleTransferValidator.scala Deposit (non-positive amount: both REJECT)
#   row 6: SimpleTransferValidator.scala Withdraw (recipient withdraws part, output balance - amount: both ACCEPT)
#   row 7: SimpleTransferValidator.scala Withdraw (withdraw everything, no own output: both ACCEPT)
#   row 8: SimpleTransferValidator.scala Withdraw (withdraw must be signed by recipient: both REJECT)
#   row 9: SimpleTransferValidator.scala Withdraw (withdraw exceeds balance: both REJECT)
#   row 10: SimpleTransferValidator.scala datum.getOrFail (absent datum: both REJECT)
#   row 11: SimpleTransferValidator.scala spend (a spending validator handles no minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-030 simple-transfer (FAITHFUL: Deposit and Withdraw exact, ADA-only).

Oracle: pinned SimpleTransferValidator.scala @ cbc86fc5d. The owner
deposits (Deposit) and the recipient withdraws fractions (Withdraw);
exactly one own input and at most one own output are enforced. The
artifact reads the single spent input under a single-input gate and
decides lovelace sums on ADA-only values (multi-asset values fail
closed).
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
UNIT = "CU-030-cardano-foundation-template-simple-trans"
TAG = "cu030"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("21" * 28)
RECIPIENT = bytes.fromhex("22" * 28)
SCRIPT_H = bytes.fromhex("33" * 28)
TXID = bytes.fromhex("ab" * 32)
DATUM = C.Constr(0, (C.b(OWNER), C.b(RECIPIENT)))


def script_addr():
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT_H),)), C.nothing()))


def ada_value(lovelace):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))),))


def txout(addr, lovelace, datum=None):
    return C.Constr(0, (addr, ada_value(lovelace),
                        C.Constr(0, ()) if datum is None else C.Constr(2, (datum,)),
                        C.nothing()))


def txin(addr, lovelace, datum):
    return C.Constr(0, (C.tx_out_ref(TXID, 0), txout(addr, lovelace, datum)))


def deposit(amt):
    return C.Constr(0, (ada_value(amt),))


def withdraw(amt):
    return C.Constr(1, (ada_value(amt),))


def ctx(inputs, outputs, signers, redeemer, datum=DATUM):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs),
                     signatories=list(signers), tx_id=TXID)
    si = C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


IN5 = txin(script_addr(), 5_000_000, DATUM)
OUT6 = txout(script_addr(), 6_000_000, DATUM)
OUT3 = txout(script_addr(), 3_000_000, DATUM)
OUT_BAD_DATUM = txout(script_addr(), 6_000_000, C.Constr(0, (C.b(OWNER), C.b(bytes(28)))))


cases = [
    ("owner deposits", ctx([IN5], [OUT6], [OWNER], deposit(1_000_000)), DATUM, deposit(1_000_000), "accept", "accept"),  # Deposit
    ("deposit not owner-signed", ctx([IN5], [OUT6], [RECIPIENT], deposit(1_000_000)), DATUM, deposit(1_000_000), "reject", "reject"),  # Deposit owner
    ("deposit wrong amount", ctx([IN5], [txout(script_addr(), 5_500_000, DATUM)], [OWNER], deposit(1_000_000)), DATUM, deposit(1_000_000), "reject", "reject"),  # Deposit sum
    ("deposit datum changed", ctx([IN5], [OUT_BAD_DATUM], [OWNER], deposit(1_000_000)), DATUM, deposit(1_000_000), "reject", "reject"),  # Deposit datum
    ("deposit zero amount", ctx([IN5], [OUT6], [OWNER], deposit(0)), DATUM, deposit(0), "reject", "reject"),  # Deposit positive
    ("recipient withdraws part", ctx([IN5], [OUT3], [RECIPIENT], withdraw(2_000_000)), DATUM, withdraw(2_000_000), "accept", "accept"),  # Withdraw
    ("recipient withdraws all", ctx([IN5], [], [RECIPIENT], withdraw(5_000_000)), DATUM, withdraw(5_000_000), "accept", "accept"),  # Withdraw all
    ("withdraw not recipient-signed", ctx([IN5], [OUT3], [OWNER], withdraw(2_000_000)), DATUM, withdraw(2_000_000), "reject", "reject"),  # Withdraw recipient
    ("withdraw exceeds balance", ctx([IN5], [], [RECIPIENT], withdraw(6_000_000)), DATUM, withdraw(6_000_000), "reject", "reject"),  # Withdraw overdraft
    ("absent datum", ctx([IN5], [OUT6], [OWNER], deposit(1_000_000), datum=None), None, deposit(1_000_000), "reject", "reject"),  # datum.getOrFail
    ("minting purpose", C.script_context(C.tx_info(tx_id=TXID), deposit(1_000_000), C.minting_script_info(bytes(28))), DATUM, deposit(1_000_000), "reject", "reject"),  # spend only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
