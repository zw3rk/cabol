# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-029-cardano-foundation-template-simple-trans
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-transfer/onchain/aiken/validators/simple-transfer.ak
#   fetched blob sha: 21ea15e41a87c669e4e394c5c705d474f81578e2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is parameterised over receiver:
# VerificationKeyHash (simple-transfer.ak:9, baked into the script hash). The
# artifact carries it as a `:- param` deployment relation bound from the
# sidecar CU-029-cardano-foundation-template-simple-trans.params.json
# (SUB-PARAM-1; receiver = 28 zero bytes, a deployment value, not a source
# literal). The battery enrolls that same receiver as the signer.
# WIRE SHAPE (verified row-by-row against the fetched original simple-transfer.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, ignored (simple-transfer.ak:11 `spend(_datum_opt: Option<Data>, ...)`)
#   redeemer: Data, ignored (simple-transfer.ak:11 `_redeemer: Data`)
#   validator core: key_signed(self.extra_signatories, receiver) (simple-transfer.ak:12)
#   accept rule: receiver is among the transaction's extra signatories (simple-transfer.ak:12)
# WIRE-DATUM: none | bytes | Constr(tags=0;arity=0) @ simple-transfer.ak:11
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ simple-transfer.ak:11
#   row 1: simple-transfer.ak:12 (receiver signs: present=1)
#   row 2: simple-transfer.ak:12 (receiver plus another signer: present=1)
#   row 3: simple-transfer.ak:12 (nobody signs: present=0)
#   row 4: simple-transfer.ak:12 (only a non-receiver signs: present=0)
#   row 5: simple-transfer.ak:11 (receiver signs with opaque bytes datum: ignored -> accept)
#   row 6: simple-transfer.ak:11 (receiver signs with Constr datum: ignored -> accept)
#   row 7: simple-transfer.ak:5-13 (no time-lock: shifted validity window still accepts)
#   row 8: simple-transfer.ak:9-13 (spend-only validator: minting purpose rejects)
#!/usr/bin/env python3
"""Battery CU-029-cardano-foundation-template-simple-trans (FAITHFUL).

Oracle: pinned original simple-transfer/onchain/aiken/validators/simple-transfer.ak
@ cbc86fc5 (fetched 63a45637... bytes). The on-chain validator is
`key_signed(self.extra_signatories, receiver)` (simple-transfer.ak:12):
datum (Option<Data>) and redeemer (Data) are both ignored; the check is
receiver membership in extra_signatories. No time-lock exists (:5-8).

The artifact carries the receiver parameter as a `:- param` deployment value
bound from the sidecar (28 zero bytes, see header). Every row matches the original
exactly on original-shaped data; no disclosed rows.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-029-cardano-foundation-template-simple-trans"
TAG = "cu029"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

RECEIVER = bytes(28)
OTHER = bytes.fromhex("22" * 28)
TXID = bytes.fromhex("aa" * 32)
UNIT_DATA = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, datum=None, redeemer=UNIT_DATA, validity=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, RECEIVER, 5_000_000)],
                     signatories=list(signers),
                     validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("receiver signs no datum (source ACCEPT)", ctx([RECEIVER]), None, UNIT_DATA, "accept", "accept"),  # simple-transfer.ak:12
    ("receiver plus other sign (source ACCEPT)", ctx([RECEIVER, OTHER]), None, UNIT_DATA, "accept", "accept"),  # simple-transfer.ak:12
    ("nobody signs (source REJECT)", ctx([]), None, UNIT_DATA, "reject", "reject"),  # simple-transfer.ak:12
    ("non-receiver signs (source REJECT)", ctx([OTHER]), None, UNIT_DATA, "reject", "reject"),  # simple-transfer.ak:12
    ("bytes datum ignored (source ACCEPT)", ctx([RECEIVER], datum=C.b(b"x" * 28)), C.b(b"x" * 28), UNIT_DATA, "accept", "accept"),  # simple-transfer.ak:11
    ("constr datum ignored (source ACCEPT)", ctx([RECEIVER], datum=UNIT_DATA), UNIT_DATA, UNIT_DATA, "accept", "accept"),  # simple-transfer.ak:11
    ("shifted window no timelock (source ACCEPT)", ctx([RECEIVER], validity=C.interval_half_open(9000, 9005)), None, UNIT_DATA, "accept", "accept"),  # simple-transfer.ak:5-13
    ("minting purpose (source REJECT non-spend)", ctx([RECEIVER], purpose=MINT), None, UNIT_DATA, "reject", "reject"),  # simple-transfer.ak:9-13
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
