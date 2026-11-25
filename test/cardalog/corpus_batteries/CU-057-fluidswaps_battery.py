# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-057-fluidswaps
#   original: FluidTokens/ft-cardano-fluidswaps-sc @ cf50edf86ffce037a2337ea834bc7d11a7079b56 : validators/swap.ak
#   fetched blob sha: 9b32675a8d7d28670e8eb281f3474a906f121b38 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source validator is parameterised over hashed_password,
# owner_ada_pubkey_hash, _owner_external_chain_pubkey, deadline,
# external_user_chain_pubkey (swap.ak:11-17, baked into the script hash). The
# artifact relocates them into the spent datum swap_datum/5 in parameter
# order. The battery enrolls owner/ob as a 28-byte key, deadline 100,
# hashed_password = sha256(b"swap-secret").
# SOURCE COPY: batch copy rewrite-CU-057-fluidswaps/CU-057-....clog
# (byte-identical to the repo artifact) plus authored swap_datum_v1.clog
# carrying swap_datum/5 (bytes, payment_key_hash, bytes, integer, bytes).
# The repo copy refuses compile (CLOG-E3102: schema module not a resolvable
# product); the batch copy compiles default and -O1. No policy line altered.
# WIRE SHAPE (verified row-by-row against the fetched original swap.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, IGNORED by the source (swap.ak:20 `_datum: Option<Data>`)
#   redeemer: SwapRedeemer = Claim{preimage, signature} = Constr 0 [bytes, bytes] | Cancel = Constr 1 [] (lib/jpg... lib/redeemer.ak:14-17, same pinned commit)
#   validator core: Claim -> sha2_256(preimage) == hashed_password AND valid external signature (swap.ak:26-43); Cancel -> swap expired (begin > deadline) AND owner signs (swap.ak:45-48)
# WIRE-DATUM: Constr(tags=0;arity=5) @ artifact relocation (source defines no datum schema; see DEPLOYMENT)
# WIRE-REDEEMER: Constr(tags=1;arity=0) | Constr(tags=0;arity=2) @ lib/redeemer.ak:14-17
#   row 1: swap.ak:45-48 (Cancel, owner signs, From=101>100: both ACCEPT)
#   row 2: swap.ak:45-48 (Cancel, stranger signs: both REJECT)
#   row 3: swap.ak:45-48 + validate_swap_expired (Cancel, From=100==deadline, strict: both REJECT)
#   row 4: swap.ak:20 (datum-less Cancel the source accepts: artifact datum-required REJECTS: disclosed)
#   row 5: swap.ak:26-29 (Claim, wrong preimage: both REJECT)
#   row 6: swap.ak:31-42 (Claim, right preimage but garbage signature: both REJECT; valid-signature Claim acceptance unbuildable without ed25519: disclosed in docstring)
#   row 7: swap.ak:52-54 (else fail: minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-057-fluidswaps (PARTIAL).

Oracle: pinned original validators/swap.ak @ cf50edf (fetched 3cb668dd...
bytes) with lib/redeemer.ak from the same commit. Claim demands the
sha2_256 preimage plus a valid BTC-or-ETH external signature (:26-43);
Cancel demands expiry (strict begin > deadline) plus the owner's signature
(:45-48). The source ignores Option<Data> (:20).

The artifact carries only the Cancel leg (Claim fail-closed) and requires
the relocated datum. Row 4 is the DISCLOSED narrowing (datum-less Cancel).
The Claim acceptance gap (valid-signature contexts) is documented, not
row-proven: no ed25519 signer exists in the harness.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-057-fluidswaps"
TAG = "cu057"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/7/rewrite-" + UNIT
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("0d" * 28)
STRANGER = bytes.fromhex("0e" * 28)
TXID = bytes.fromhex("aa" * 32)
HASHED = hashlib.sha256(b"swap-secret").digest()
DEADLINE = 100
EXT1 = bytes.fromhex("e1" * 33)
EXT2 = bytes.fromhex("e2" * 33)

CANCEL = C.Constr(1, ())
CLAIM_BAD = C.Constr(0, (C.b(b"nope"), C.b(b"sig")))
CLAIM_NOSIG = C.Constr(0, (C.b(b"swap-secret"), C.b(b"sig")))
DAT = C.Constr(0, (C.b(HASHED), C.b(OWNER), C.b(EXT1), C.i(DEADLINE), C.b(EXT2)))
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, validity, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


WIN_OK = C.interval_half_open(101, 200)
WIN_AT = C.interval_half_open(100, 200)

cases = [
    ("cancel owner after deadline (source ACCEPT)", ctx([OWNER], WIN_OK, CANCEL), DAT, CANCEL, "accept", "accept"),  # swap.ak:45-48
    ("cancel stranger signs (source REJECT)", ctx([STRANGER], WIN_OK, CANCEL), DAT, CANCEL, "reject", "reject"),  # swap.ak:45-48
    ("cancel at deadline (source REJECT strict)", ctx([OWNER], WIN_AT, CANCEL), DAT, CANCEL, "reject", "reject"),  # swap.ak:45-48
    ("datum-less cancel (source ACCEPT no-datum; artifact REJECT: disclosed)", ctx([OWNER], WIN_OK, CANCEL, datum_obj=None), None, CANCEL, "accept", "reject"),  # swap.ak:20
    ("claim wrong preimage (source REJECT)", ctx([], WIN_OK, CLAIM_BAD), DAT, CLAIM_BAD, "reject", "reject"),  # swap.ak:26-29
    ("claim right preimage garbage sig (source REJECT)", ctx([], WIN_OK, CLAIM_NOSIG), DAT, CLAIM_NOSIG, "reject", "reject"),  # swap.ak:31-42
    ("minting purpose (source REJECT else-fail)", ctx([OWNER], WIN_OK, CANCEL, purpose=MINT), DAT, CANCEL, "reject", "reject"),  # swap.ak:52-54
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
