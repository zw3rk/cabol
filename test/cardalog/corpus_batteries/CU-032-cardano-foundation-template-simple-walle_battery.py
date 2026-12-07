# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-032-cardano-foundation-template-simple-walle
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-wallet/fullstack/scalus/SimpleWalletTransactions.scala
#   fetched blob sha: 3a83e6ce5df2dff0f1f98340266cf6162fdb6744 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 689b3c2f93c969dc9a0f3bcb22247c55b529adfa6fb2a1a5482a708837f5e359 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed instantiation): the source ships no literal owners/required
# (MultiSigWallet constructor parameters, SimpleWalletTransactions.scala:49-57); the artifact
# carries required=2 and three pairwise-distinct owners as `:- param` deployment values bound from
# the sidecar (CU-032-cardano-foundation-template-simple-walle.params.json).
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the source defines no datum: "No Plutus contract is required",
#     SimpleWalletTransactions.scala:11-15; the native MOf witness carries no datum)
#   redeemer: none (native-script witness carries no redeemer; the battery feeds the
#     conventional empty integer redeemer, which the artifact head ignores)
#   accept rule: Timelock.MOf(required, owners): any `required` of `owners` must sign
#     (SimpleWalletTransactions.scala:55, 82); instantiated here as 2-of-3.
# WIRE-DATUM: none | Constr(tags=0;arity=0) @ SimpleWalletTransactions.scala:11-15
#   (the artifact ignores the datum: a native-script witness never reads it;
#   row 7 feeds a datum-carrying spend)
# WIRE-REDEEMER: int @ SimpleWalletTransactions.scala:55
#   row 1: SimpleWalletTransactions.scala:55 (two owners sign: 2>=2)
#   row 2: SimpleWalletTransactions.scala:55 (three owners sign: 3>=2)
#   row 3: SimpleWalletTransactions.scala:55 (one owner signs: 1<2)
#   row 4: SimpleWalletTransactions.scala:55 (nobody signs: 0<2)
#   row 5: SimpleWalletTransactions.scala:55 (only a non-owner signs: 0<2)
#   row 6: SimpleWalletTransactions.scala:55 (one owner plus a non-owner: 1<2)
#   row 7: SimpleWalletTransactions.scala:11-15 (datum-carrying spend: native MOf is signature checking only, both ACCEPT)
#   row 8: SimpleWalletTransactions.scala:49-88 (minting purpose: not a spend -> both reject)
#   row 9: SimpleWalletTransactions.scala:55 (owners 2 and 3 sign: 2>=2)
#   row 10: SimpleWalletTransactions.scala:55 (owners 1 and 3 sign: 2>=2)
#!/usr/bin/env python3
"""Battery CU-032-cardano-foundation-template-simple-walle (FAITHFUL: 10/10 match).

Oracle: pinned original SimpleWalletTransactions.scala @ cbc86fc5d (fetched 689b3c2f... bytes).
The plain wallet ships no validator (:11-15); the one on-chain artifact is the MultiSigWallet
native script Timelock.MOf(required, owners.map(Timelock.Signature)) (:55-59), "just signature
checking" (:53), instantiated here as 2-of-3 via the sidecar `:- param` values. The artifact
counts enrolled signatories against `required` and ignores the redeemer and datum.
ORACLE CORRECTION (row 7): the v0.1.0 battery recorded a datum-carrying spend as a source REJECT
("no datum slot"). The source states no such rule: a native MOf script only checks signatures
(:53, :59, :82), so it never reads a datum and a datum-carrying spend with two owner signatures is
accepted. Row 7 is therefore orig=accept, art=accept (the open-world surface cannot require an
absent datum, and the original does not either). Dual-verdict rows:
(name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT_NAME = "CU-032-cardano-foundation-template-simple-walle"
TAG = "cu032"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT_NAME + ".params.json")

O1 = bytes.fromhex("00" * 27 + "01")
O2 = bytes.fromhex("00" * 27 + "02")
O3 = bytes.fromhex("00" * 27 + "03")
SX = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
def ctx(signers, datum=None, redeemer=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, O1, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, C.i(0) if redeemer is None else redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("two enrolled sign (source ACCEPT 2>=2)", ctx([O1, O2]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55
    ("three enrolled sign (source ACCEPT 3>=2)", ctx([O1, O2, O3]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55
    ("one enrolled signs (source REJECT 1<2)", ctx([O1]), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:55
    ("nobody signs (source REJECT 0<2)", ctx([]), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:55
    ("non-owner signs (source REJECT 0<2)", ctx([SX]), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:55
    ("owner plus non-owner (source REJECT 1<2)", ctx([O1, SX]), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:55
    ("datum present (native MOf never reads a datum: source ACCEPT; artifact ignores it)", ctx([O1, O2], datum=C.Constr(0, ())), C.Constr(0, ()), C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:11-15
    ("minting purpose (source REJECT not-spend; artifact REJECT)", ctx([O1, O2], purpose=MINT), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:49-88
    ("owners 2 and 3 sign (source ACCEPT 2>=2)", ctx([O2, O3]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55
    ("owners 1 and 3 sign (source ACCEPT 2>=2)", ctx([O1, O3]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
