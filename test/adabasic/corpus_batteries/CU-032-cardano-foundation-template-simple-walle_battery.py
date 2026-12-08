# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-032-cardano-foundation-template-simple-walle
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-wallet/fullstack/scalus/SimpleWalletTransactions.scala
#   fetched blob sha: 3a83e6ce5df2dff0f1f98340266cf6162fdb6744 (origin: github; == ledger original.blob_sha)
#   source sha256: 689b3c2f93c969dc9a0f3bcb22247c55b529adfa6fb2a1a5482a708837f5e359 (== SOURCE.md / .abas header)
# DEPLOYMENT (disclosed instantiation): the source ships no literal owners/required
# (MultiSigWallet constructor parameters, SimpleWalletTransactions.scala:55); the artifact
# applies Required=2 and three pairwise-distinct owner key hashes from the --params sidecar
# generated at runtime (2-of-3).
# WIRE SHAPE (verified row-by-row against the fetched original
# SimpleWalletTransactions.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the source defines no datum type: "No Plutus contract is required", SimpleWalletTransactions.scala:11-13; the native MOf witness at :82 carries none)
#   redeemer: none (the native-script witness at SimpleWalletTransactions.scala:82 carries no redeemer; rows feed an arbitrary one that the artifact never reads)
# WIRE-DATUM: Constr(tags=0;arity=0)|int|none @ SimpleWalletTransactions.scala:11-13
# WIRE-REDEEMER: Constr(tags=0|1;arity=0)|int @ SimpleWalletTransactions.scala:82
#   row 1: SimpleWalletTransactions.scala:55-59
#   row 2: SimpleWalletTransactions.scala:55-59
#   row 3: SimpleWalletTransactions.scala:55-59
#   row 4: SimpleWalletTransactions.scala:55-59
#   row 5: SimpleWalletTransactions.scala:55-59
#   row 6: SimpleWalletTransactions.scala:55-59
#   row 7: SimpleWalletTransactions.scala:55-59
#   row 8: SimpleWalletTransactions.scala:55-59
#   row 9: SimpleWalletTransactions.scala:55-59
#   row 10: SimpleWalletTransactions.scala:79-86
#   row 11: SimpleWalletTransactions.scala:11-13
#   row 12: SimpleWalletTransactions.scala:11-13
#   row 13: SimpleWalletTransactions.scala:82
#   row 14: SimpleWalletTransactions.scala:82
#   row 15: SimpleWalletTransactions.scala:68-86
#   row 16: SimpleWalletTransactions.scala:68-86
#!/usr/bin/env python3
"""Battery CU-032 simple wallet, MultiSigWallet native script (Wave 3c-3).

Oracle: SimpleWalletTransactions.scala @ cbc86fc5d (sha256 689b3c2f...). The
source ships no Plutus validator ("No Plutus contract is required", :11-13);
the on-chain policy is the native script Timelock.MOf(required,
owners.map(Timelock.Signature)) (:55-59): "just signature checking" (:53),
satisfied when any `required` of the `owners` sign (:51-52, :68-70).
The original is a Scala off-chain library and was NOT executed on this
wire: every <orig> verdict is a source-derived oracle from the MOf
semantics at the cited lines, so the unit's honest class is PARTIAL.

The artifact is open-world Structured BASIC: `PARAMETER Required AS
Integer` and three PaymentKeyHash owners are applied from the --params
sidecar; it counts enrolled owners found in the signatory list
(`Ctx.Signers`, the required-signers field) and requires the count to reach
Required. It never reads datum or redeemer. Disclosed row 10: a native script
is satisfied by vkey witnesses, which source-built spends
(`.sign(signer)`, :86) provide even with an empty required-signers set; the
artifact reads only required signers, so it rejects such a spend
(fail-closed, stricter). Dual-verdict rows:
(name, data, datum, redeemer, orig, art).
"""
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as BLIB
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-032-cardano-foundation-template-simple-walle"
TAG = "cu032"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
import json as _json
O1 = bytes.fromhex("00" * 27 + "01")
O2 = bytes.fromhex("00" * 27 + "02")
O3 = bytes.fromhex("00" * 27 + "03")
SX = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu032.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Required": 2, "O1": O1.hex(), "O2": O2.hex(), "O3": O3.hex()}, _f)
MINT = C.minting_script_info(bytes([5]) * 28)
CERT = C.certifying_script_info()
D0 = C.Constr(0, ())


def ctx(signers, datum=None, redeemer=None, purpose=None, lovelace=5_000_000):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, O1, lovelace)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, C.i(0) if redeemer is None else redeemer, si)


cases = [
    ("owners 1 and 2 sign (source ACCEPT 2>=2)", ctx([O1, O2]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55-59
    ("owners 2 and 3 sign (source ACCEPT 2>=2)", ctx([O2, O3]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55-59
    ("owners 1 and 3 sign (source ACCEPT 2>=2)", ctx([O1, O3]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55-59
    ("all three owners sign (source ACCEPT 3>=2)", ctx([O1, O2, O3]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55-59
    ("two owners plus a non-owner (source ACCEPT 2>=2)", ctx([SX, O3, O1]), None, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:55-59
    ("one owner signs (source REJECT 1<2)", ctx([O1]), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:55-59
    ("nobody signs (source REJECT 0<2)", ctx([]), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:55-59
    ("only a non-owner signs (source REJECT 0<2)", ctx([SX]), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:55-59
    ("one owner plus a non-owner (source REJECT 1<2)", ctx([O2, SX]), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:55-59
    ("witness-signed spend with empty required signers (source ACCEPT via vkey witnesses; artifact reads required signers only)", ctx([], lovelace=7_000_000), None, C.i(0), "accept", "reject"),  # SimpleWalletTransactions.scala:79-86 signers sign, requiredSigners may be empty
    ("unit datum present, two owners sign (native MOf never reads a datum)", ctx([O1, O2], datum=D0), D0, C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:11-13
    ("integer datum present, two owners sign", ctx([O2, O3], datum=C.i(7)), C.i(7), C.i(0), "accept", "accept"),  # SimpleWalletTransactions.scala:11-13
    ("redeemer C1[] supplied, two owners sign (native witness carries no redeemer)", ctx([O1, O3], redeemer=C.Constr(1, ())), None, C.Constr(1, ()), "accept", "accept"),  # SimpleWalletTransactions.scala:82
    ("redeemer C0[] supplied, one owner signs", ctx([O3], redeemer=D0), None, D0, "reject", "reject"),  # SimpleWalletTransactions.scala:82 signatures still counted
    ("minting purpose, two owners sign (source defines only the spend path)", ctx([O1, O2], purpose=MINT), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:68-86 transfer spends the wallet UTxO
    ("certifying purpose, two owners sign (source defines only the spend path)", ctx([O1, O2], purpose=CERT), None, C.i(0), "reject", "reject"),  # SimpleWalletTransactions.scala:68-86 transfer spends the wallet UTxO
]

if __name__ == "__main__":
    arts = BLIB.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                               extra=["--params", _sidecar])
    raise SystemExit(BLIB.run_cases(TAG, UNIT, cases, arts, prefix=None))
