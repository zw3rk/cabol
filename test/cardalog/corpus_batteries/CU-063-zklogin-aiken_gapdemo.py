# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-063-zklogin-aiken
#   original: eryxcoop/zklogin-aiken @ 315893c64eb782634906992d47191489eb0f01c8 : backend/validators/zk_login.ak
#   fetched blob sha: ff0969befbac4b0ab8aa6f06622b370b4cf7edff (origin: github; bytes fetched at the pinned commit)
#   source sha256: 78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source is parameterised over zk_login_id: Int
# (zk_login.ak:27). It is consumed only by the gapped Groth16 leg, so no
# :- param is declared (nothing instantiable consumes it). Battery SRC =
# batch copy (rewrite-CU-063-...clog, reported): leg 2 (validity) real,
# legs 1/3 fail-closed (signer existence; groth16 gapped).
# WIRE SHAPE (verified row-by-row against the fetched original zk_login.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, ignored (_datum, zk_login.ak:28-34)
#   redeemer: ZK{redeemer: ZkLoginRedeemer{max_epoch: Int, ephemeral_public_key: ByteArray}, proofs: List<Proof>}
#     = Constr 0 [Constr 0 [int, bytes], List] (zk_login.ak:14-17; ZkLoginRedeemer fields per test block)
#   accept rule: ephemeral-signature ok && validity == entirely_before(max_epoch) && groth16 verifies (zk_login.ak:28-34)
# WIRE-DATUM: none (ignored) @ zk_login.ak:28-34
# WIRE-REDEEMER: Constr 0 [Constr 0 [int, bytes], list] @ zk_login.ak:14-17
#   row 1: zk_login.ak:28-34 (valid proof + fenced validity + signer: source ACCEPT; artifact REJECT: disclosed groth16)
#   row 2: zk_login.ak leg 2 (upper past max_epoch: both REJECT)
#   row 3: zk_login.ak leg 1 (nobody signs: both REJECT)
#   row 4: zk_login.ak else (minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-063-zklogin-aiken (RECORDED GAP).

Oracle: pinned backend/validators/zk_login.ak @ 315893c (fetched
78bc5fb1... bytes). A spend is valid iff the ephemeral signature verifies
(blake2b_224 key hash + signatory, leg 1), the validity range equals
entirely_before(max_epoch) (leg 2), and groth16_verify accepts the proof
over [eph_hi, eph_lo, zk_login_id, max_epoch] (leg 3, zk_login.ak:28-34).

The batch rewrite spells leg 2 for real (tx_validity_end + positional
redeemer read; the -inf lower half disclosed weaker) and keeps legs 1/3
fail-closed (blake2b_224 and groth16 have no locked relation:
probe-cap-blake2b224, probe-cap-groth16). The source-accept row is
DISCLOSED.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-063-zklogin-aiken"
TAG = "cu063"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

SIGNER = bytes.fromhex("11" * 28)
TXID = bytes.fromhex("aa" * 32)
MAX_EPOCH = 1773682160000
EPH = bytes.fromhex("ef" * 32)  # test-block key shape stands in (exact test bytes carry a non-hex char; proof stipulated)
PROOF = C.Constr(0, (C.b(bytes.fromhex("96" * 32)), C.b(bytes.fromhex("80" * 64)), C.b(bytes.fromhex("8e" * 48))))
INNER = C.Constr(0, (C.i(MAX_EPOCH), C.b(EPH)))
REDEEMER = C.Constr(0, (INNER, C.List((PROOF,))))


def ctx(signers, upper, datum=None, redeemer=REDEEMER):
    neginf = C.Constr(0, ())
    validity = C.Constr(C.INTERVAL_TAG, (C.bound(neginf, True), C.bound(C.finite(upper), True)))
    info = C.tx_info(signatories=list(signers), tx_id=TXID, validity=validity)
    si = C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("valid proof fenced validity signer present (source ACCEPT; artifact REJECT: disclosed groth16)", ctx([SIGNER], MAX_EPOCH), None, REDEEMER, "accept", "reject"),  # zk_login.ak:28-34
    ("upper past max_epoch (both REJECT)", ctx([SIGNER], MAX_EPOCH + 1), None, REDEEMER, "reject", "reject"),  # zk_login.ak leg 2
    ("nobody signs (both REJECT)", ctx([], MAX_EPOCH), None, REDEEMER, "reject", "reject"),  # zk_login.ak leg 1
    ("minting purpose (both REJECT)", C.script_context(C.tx_info(tx_id=TXID), REDEEMER, MINT), None, REDEEMER, "reject", "reject"),  # zk_login.ak else
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
