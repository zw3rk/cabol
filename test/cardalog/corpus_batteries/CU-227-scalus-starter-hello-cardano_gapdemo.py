# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-227-scalus-starter-hello-cardano
#   original: scalus3/scalus-starter @ 8b2a87ea971a12155c55b54ef99d6a785b64e420 : src/main/scala/starter/MintingPolicy.scala
#   fetched blob sha: 98121e9eda07160f4f89f0386b573c76e0343376 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no sidecar; artifact is a fail-closed shell with no entry clauses).
# WIRE SHAPE (verified row-by-row against the fetched original MintingPolicy.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting policy entry mint(param, redeemer, policyId, tx); redeemer unused Data)
#   redeemer: Data, unused (MintingPolicy.scala: entry mint)
#   validator core: mintingPolicy(adminPubKeyHash, tokenName, ownPolicyId, tx)
#   accept rule: exactly one token type with the configured name (mint case),
#     minting only before mintDeadline 1893456000000 proven by a finite upper bound,
#     admin signature always (MintingPolicy.scala: mintingPolicy body)
# WIRE-DATUM: none (minting) @ MintingPolicy.scala: mint entry
# WIRE-REDEEMER: Constr(tags=0;arity=0) (unit Data) @ MintingPolicy.scala: mint entry
#   row 1: mintingPolicy (unsigned mint: source REJECT not signed by admin)
#   row 2: mintingPolicy (wrong token name: source REJECT)
#   row 3: mintingPolicy (two token types: source REJECT multiple tokens)
#   row 4: mintingPolicy (mint after deadline: source REJECT deadline)
#   row 5: mintingPolicy (spending purpose: source REJECT, mint entry only)
#   row 6: mintingPolicy (burn of 0 net / empty mint with admin: source REJECT no token type)
#!/usr/bin/env python3
"""Battery CU-227-scalus-starter-hello-cardano (RECORDED-GAP: fail-closed shell).

Oracle: pinned original src/main/scala/starter/MintingPolicy.scala
@ 8b2a87e (fetched 5207 bytes, blob 98121e9e...). The minting policy
accepts iff exactly one token type with the configured name is minted,
minting (positive amount) happens at or before mintDeadline
(1893456000000, proven by a finite validity upper bound), and the admin
key signed; burning is allowed at any time with the admin signature.

The artifact has no entry clauses (CLG-17(b)): it rejects every
transaction. All rows below are original-shaped inputs the source rejects
for the cited reason and the artifact rejects -- matched rejects (d).
The source's accept shape (admin-signed single-name mint before the
deadline) is NOT honored by the artifact: no accept row can pass, hence
RECORDED-GAP (rejects every original-shaped input), not PARTIAL.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-227-scalus-starter-hello-cardano"
TAG = "cu227"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

POLICY = bytes([5]) * 28
TN = b"HELLO"
TXID = bytes.fromhex("aa" * 32)
ADMIN = bytes.fromhex("11" * 28)
SX = bytes.fromhex("99" * 28)
U = C.Constr(0, ())
DEADLINE = 1893456000000


def closed_interval(lo, hi):
    return C.Constr(0, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), True)))


def mint_ctx(mint, signers=(), validity=None):
    info = C.tx_info(mint=mint, signatories=list(signers),
                     validity=validity if validity is not None else closed_interval(0, DEADLINE - 1))
    return C.script_context(info, U, C.minting_script_info(POLICY))


MINT1 = C.mint_value(POLICY, TN, 1)

cases = [
    ("unsigned mint (source REJECT admin)", mint_ctx(MINT1, [SX]), None, U, "reject", "reject"),  # MintingPolicy.scala: mintingPolicy require isSignedBy
    ("wrong token name (source REJECT name)", mint_ctx(C.mint_value(POLICY, b"WRONG", 1), [ADMIN]), None, U, "reject", "reject"),  # MintingPolicy.scala: require tokName == tokenName
    ("two token types (source REJECT multiple)", mint_ctx(C.Map([(C.b(POLICY), C.Map([(C.b(TN), C.i(1)), (C.b(b"X"), C.i(1))]))]), [ADMIN]), None, U, "reject", "reject"),  # MintingPolicy.scala: Multiple tokens found
    ("mint after deadline (source REJECT deadline)", mint_ctx(MINT1, [ADMIN], closed_interval(DEADLINE + 1, DEADLINE + 100)), None, U, "reject", "reject"),  # MintingPolicy.scala: require to <= mintDeadline
    ("spending purpose (source REJECT entry)", C.script_context(C.tx_info(signatories=[ADMIN]), U, C.spending_script_info(TXID, 0, None)), None, U, "reject", "reject"),  # MintingPolicy.scala: mint entry only
    ("empty mint with admin (source REJECT no token)", mint_ctx(C.empty_map(), [ADMIN]), None, U, "reject", "reject"),  # MintingPolicy.scala: match on token list
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
