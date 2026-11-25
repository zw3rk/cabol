# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-150-plutus-apps-use-case-stablecoin
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs
#   fetched blob sha: a60f231d2de4d796b12d4a5120f58147703a4e05 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3569f4eb7b4d023dba310f7cf44bd61fca82522f274b9d87ce0d89f89481273c (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none carried (Stablecoin parameters ride the PAB client; no locked
# construct; recorded, not relocated).
# SOURCE COPY: batch copy rewrite-CU-150-plutus-apps-use-case-stablecoin.clog
# (repo artifact with the four gapped-leg carriers given unsatisfiable stubs -
# the CU-169 shard-2 fail-closed-stub precedent - curing the repo form's
# CLOG-E3013 refusal; tag facts, heads and goals byte-identical) plus authored
# stablecoin_state_v1.clog carrying bank_state/4 in source field order
# (BankState, Stablecoin.hs:144-150). The repo copy refuses check (CLOG-E3013);
# the batch copy checks and compiles default and -O1 with identical (reject-all)
# verdicts.
# WIRE SHAPE (verified row-by-row against the fetched original Stablecoin.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: BankState = Constr 0 [BC, SC, RC, MintingPolicyHash] (Stablecoin.hs:144-150, unstableMakeIsData 441)
#   redeemer: Input = Constr 0 [SCAction, SignedMessage] (Stablecoin.hs:263-269, unstableMakeIsData 444);
#     SCAction = MintStablecoin (SC Integer) = Constr 0 [int] | MintReserveCoin (RC Integer) = Constr 1 [int] (:246-250, unstableMakeIsData 443)
#   validator core: MintStablecoin mints +amount of the stablecoin token with the oracle-signed
#   rate, fee and reserve updates (:293-298); MintReserveCoin the reservecoin leg (:299-304);
#   both gated on the oracle signature (:290), the validity fence (:305) and post-state
#   invariants (:313, :329-349)
# WIRE-DATUM: Constr(tags=0;arity=4) @ Stablecoin.hs:144-150
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ Stablecoin.hs:263-269
#   row 1: Stablecoin.hs:293-298 (valid MintStablecoin: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: Stablecoin.hs:299-304 (valid MintReserveCoin: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 3: Stablecoin.hs:329-349 (post-state invariant violation: both REJECT)
#   row 4: Stablecoin.hs:51-53,161 (minting purpose: forwarding policy over this validator: both REJECT on this spending entry)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-150-plutus-apps-use-case-stablecoin (RECORDED GAP).

Oracle: pinned original plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs
@ dbafa0ff (fetched 3569f4eb... bytes, blob a60f231d...). Rows 1-2 are valid
state-machine transitions the source accepts: MintStablecoin with the
oracle-signed rate, fee/reserve updates and mint (:293-298), and the
MintReserveCoin leg (:299-304). The artifact rejects both (stubbed
carriers). Rows 3-4 are matched rejects.

The oracle signature needs an ed25519 message check (CAP-ED25519
refuses), the pricing/fee layer needs rational arithmetic (CAP-INT-MUL
refuses), and the mint settlement plus continuation relock need
input-value marriage, own-output relocks and partial-pay math
(CAP-FOLD refuses). No rewrite with existing features exists.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-150-plutus-apps-use-case-stablecoin"
TAG = "cu150"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
POLICY = bytes.fromhex("51" * 28)
MINT = C.minting_script_info(bytes([5]) * 28)


def datum():
    return C.Constr(0, (C.i(1000), C.i(50), C.i(10), C.b(POLICY)))


def redeemer(tag, amount):
    # SCAction MintStablecoin/MintReserveCoin carries the integer amount
    # (Stablecoin.hs:246-250); the SignedMessage observation rides opaque -
    # its exact on-chain encoding is oracle-message bytes the source verifies
    # with ed25519 (Stablecoin.hs:290), unbuildable here (CAP-ED25519).
    return C.Constr(0, (C.Constr(tag, (C.i(amount),)), C.b(b"obs")))


def ctx(red, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, POLICY, 5_000_000)])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum())
    return C.script_context(info, red, si)


cases = [
    ("valid mint-stablecoin (source ACCEPT; artifact REJECT: the recorded gap)", ctx(redeemer(0, 5)), datum(), redeemer(0, 5), "accept", "reject"),  # Stablecoin.hs:293-298
    ("valid mint-reservecoin (source ACCEPT; artifact REJECT: the recorded gap)", ctx(redeemer(1, 7)), datum(), redeemer(1, 7), "accept", "reject"),  # Stablecoin.hs:299-304
    ("post-state invariant violation (source REJECT; artifact REJECT)", ctx(redeemer(0, -5000)), datum(), redeemer(0, -5000), "reject", "reject"),  # Stablecoin.hs:329-349
    ("minting purpose (source REJECT not-spending; artifact REJECT)", ctx(redeemer(0, 5), purpose=MINT), datum(), redeemer(0, 5), "reject", "reject"),  # Stablecoin.hs:51-53
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
