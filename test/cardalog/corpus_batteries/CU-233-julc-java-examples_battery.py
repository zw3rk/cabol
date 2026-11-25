# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-233-julc-java-examples
#   original: bloxbean/julc @ 4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6 : julc-playground/src/main/resources/examples/VestingValidator.java
#   fetched blob sha: 15016ca7ec3a7db95c94478e01a8609336004860 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: no parameters; no sidecar.
# WIRE SHAPE (verified row-by-row against the fetched original VestingValidator.java):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: record VestingDatum(PlutusData beneficiary, PlutusData deadline) (VestingValidator.java:5),
#     typed non-null first entrypoint parameter (VestingValidator.java:12);
#     schema vesting_datum_v1 types beneficiary as payment_key_hash and deadline as
#     integer (CU-041 schema-typing move, artifact header): Constr 0 [bytes; int]
#     (src/cardalog/lib/vesting_datum_v1.clog: `:- constructor(vesting_datum, 0, ...)`).
#   redeemer: PlutusData redeemer (VestingValidator.java:12), received and never read (:12-15).
#   validator core: ContextsLib.signedBy(txInfo, datum.beneficiary()) (VestingValidator.java:13-15).
#   accept rule: beneficiary membership in the transaction signatories (VestingValidator.java:15).
# WIRE-DATUM: Constr(tags=0;arity=2) @ VestingValidator.java:5
# WIRE-REDEEMER: unit Data (ignored) @ VestingValidator.java:12
#   row 1: VestingValidator.java:15 (beneficiary signs: present -> True)
#   row 2: VestingValidator.java:15 (beneficiary plus outsider sign: present -> True)
#   row 3: VestingValidator.java:15 (only outsider signs: absent -> False)
#   row 4: VestingValidator.java:15 (nobody signs: absent -> False)
#   row 5: VestingValidator.java:12 (wrong-shape datum: typed entrypoint decode fails -> False;
#     artifact head just(vesting_datum(Beneficiary, _Deadline)) fails -> reject)
#   row 6: VestingValidator.java:3 (minting purpose: not a Spending validator -> False;
#     artifact spending_script head fails -> reject)
#!/usr/bin/env python3
"""Battery CU-233-julc-java-examples (FAITHFUL: exact signer policy, no drops).

Oracle: pinned original
julc-playground/src/main/resources/examples/VestingValidator.java @ 4401b1a8
(fetched 8e95f696... bytes, blob 15016ca7...). The whole on-chain policy is
one signer leg: validate reads the tx info (ContextsLib.getTxInfo, :13),
takes the datum's beneficiary (:14), and admits iff
ContextsLib.signedBy(txInfo, pkh) (:15) -- membership of the beneficiary in
the transaction's signatories. The redeemer is received (:12) and never read.
The deadline field and the isPastDeadline helper (:7-9, dead code) have no
on-chain effect; no row wires a deadline fence in.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/6"
UNIT = "CU-233-julc-java-examples"
TAG = "cu233"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

BEN = bytes.fromhex("aa" * 28)
OUT = bytes.fromhex("bb" * 28)
TXID = bytes.fromhex("cc" * 32)
GOOD_DATUM = C.vesting_datum(BEN, 1_700_000_000)
BAD_DATUM = C.Constr(1, (C.b(BEN), C.i(1_700_000_000)))
UNIT_DATA = C.Constr(0, ())


def ctx(signers, datum=GOOD_DATUM, redeemer=UNIT_DATA, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("beneficiary signs (source ACCEPT True)", ctx([BEN]), GOOD_DATUM, UNIT_DATA, "accept", "accept"),  # VestingValidator.java:15
    ("beneficiary plus outsider sign (source ACCEPT True)", ctx([BEN, OUT]), GOOD_DATUM, UNIT_DATA, "accept", "accept"),  # VestingValidator.java:15
    ("only outsider signs (source REJECT False)", ctx([OUT]), GOOD_DATUM, UNIT_DATA, "reject", "reject"),  # VestingValidator.java:15
    ("nobody signs (source REJECT False)", ctx([]), GOOD_DATUM, UNIT_DATA, "reject", "reject"),  # VestingValidator.java:15
    ("wrong-shape datum (source REJECT decode; artifact REJECT head)", ctx([BEN], datum=BAD_DATUM), BAD_DATUM, UNIT_DATA, "reject", "reject"),  # VestingValidator.java:12
    ("minting purpose (source REJECT not-spending; artifact REJECT)", ctx([BEN], purpose=MINT), GOOD_DATUM, UNIT_DATA, "reject", "reject"),  # VestingValidator.java:3
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
