# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-060-pyth-crosschain-cardano-components
#   original: pyth-network/pyth-crosschain @ 465e8dcb5592c57b4909a6cb933d58d6d6b50a43 : lazer/contracts/cardano/validators/pyth_price.ak
#   fetched blob sha: d91b7c5ea3e0b2f5a1dd80115b9fe8bbfd51dabe (origin: github; bytes fetched at the pinned commit)
#   source sha256: e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9 (== SOURCE.md cardalog pin and fetch manifest row)
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: unit stand-in (the Aiken handlers take no validator datum of their own;
#     publish takes _: Never (pyth_price.ak:17), withdraw takes updates: List<ByteArray>
#     (pyth_price.ak:22) as its first handler argument; the V3 datum slot is fed unit,
#     disclosed)
#   publish redeemer: Never is uninhabited (pyth_price.ak:17); the V3 redeemer slot is fed
#     unit (disclosed stand-in)
#   withdraw redeemer: List<ByteArray> Wormhole-framed price messages (pyth_price.ak:22)
#   publish accept rule: invoking certificate is RegisterCredential (pyth_price.ak:18)
#   withdraw accept rule: state-NFT reference input found (:23-24), withdrawn credential is the
#     active or validity-covered deprecated withdraw script (:25-26,47-58), every message passes
#     parse/verify/trusted-signer checks (:27-40, message.ak:43-57).
# WIRE-DATUM: Constr:0:0 (unit stand-in; disclosed) @ pyth_price.ak:17
# WIRE-REDEEMER: Constr:0:0 (publish rows) | list:N (withdraw rows) @ pyth_price.ak:17-22
#   row 1: pyth_price.ak:17-20 (RegisterCredential publish: ACCEPT)
#   row 2: pyth_price.ak:23-24 (withdraw with no state-NFT reference input: REJECT)
#   row 3: pyth_price.ak:25-26 (withdraw with non-script credential: REJECT)
#   row 4: pyth_price.ak:42-44 (spending purpose: else branch fails -> REJECT)
#   row 5: pyth_price.ak:42-44 (minting purpose: else branch fails -> REJECT)
#!/usr/bin/env python3
"""Battery CU-060-pyth-crosschain-cardano-components (RECORDED-GAP: reject-all artifact).

Oracle: pinned original lazer/contracts/cardano/validators/pyth_price.ak @ 465e8dcb
(fetched e5f18e6d... bytes). The validator runs only certifying (publish, :17-20) and rewarding
(withdraw, :22-40) handlers; anything else fails (:42-44). The artifact (CLG-17 rung b) has no
entry clauses: every row artifacts REJECT, so the row-1 source ACCEPT is a DISCLOSED gap and
rows 2-5 are matched rejects. Variable-position certifying/rewarding heads compile, but the
state-NFT reference-input lookup has no accessor (CAP-REFERENCE-INPUTS, E3008), the
deprecated-script validity-window walk needs iteration, and the per-message Wormhole
framing/ed25519/trusted-signer checks have no spelling (see header). Dual-verdict rows.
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
UNIT_NAME = "CU-060-pyth-crosschain-cardano-components"
TAG = "cu060"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
VOID = C.Constr(0, ())
UPDATES = C.List((C.b(b"m" * 64),))
def ctx(redeemer, purpose):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], signatories=[H])
    return C.script_context(info, redeemer, purpose)


CERT = C.certifying_script_info(0, C.tx_cert_reg_staking(H))
REWARD = C.rewarding_script_info(H)
SPEND = C.spending_script_info(TXID, 0, VOID)
MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("publish with RegisterCredential (source ACCEPT; artifact REJECT: disclosed gap)", ctx(VOID, CERT), VOID, VOID, "accept", "reject"),  # pyth_price.ak:17-20
    ("withdraw no state input (source REJECT; artifact REJECT)", ctx(UPDATES, REWARD), VOID, UPDATES, "reject", "reject"),  # pyth_price.ak:23-24
    ("withdraw bad framing (source REJECT; artifact REJECT)", ctx(C.List((C.b(b"zz"),)), REWARD), VOID, C.List((C.b(b"zz"),)), "reject", "reject"),  # pyth_price.ak:27-40
    ("spending purpose (source REJECT else-fail; artifact REJECT)", ctx(VOID, SPEND), VOID, VOID, "reject", "reject"),  # pyth_price.ak:42-44
    ("minting purpose (source REJECT else-fail; artifact REJECT)", ctx(VOID, MINT), VOID, VOID, "reject", "reject"),  # pyth_price.ak:42-44

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
