# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-226-bifrost-bridge
#   original: FluidTokens/ft-bifrost-bridge @ 3a6f29eb7c3458a73b67df632d263d2be902760e : onchain/validators/bitcoin/peg-in.ak
#   fetched blob sha: 0e7950d18027932dd78c8c2fe603bc2fec702b3e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 68a46ce29155f1074b12a138c65ece05b50e79533fa0c57264c82c273ee974c6 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; Config/bridge-state singletons gated by reference inputs).
# NO SOURCE COPY: the repo artifact already checks and compiles (default and
# -O1) to a reject-all validator (no entry clauses; tag-fact ladder only).
# Every policy leg rides reference-input singleton reads (oracle, bridge
# state, config, CPI trie), mint-field token reads, and MPF merkle proofs
# with double-SHA256/BIP-322 cryptography: no reference-input, merkle-path,
# or message-signature relation is attested (sha256_eq/2 is preimage-locked
# single-hash only). No rewrite with existing features can accept an
# original-shaped peg-in.
# WIRE SHAPE (verified row-by-row against the fetched original peg-in.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: action-carried state (peg-in.ak:46-68, ClosePegInProof/CompletePegInAction variants)
#   redeemer: handler tags Close = Constr 0 | Complete = Constr 1 (peg-in.ak per clog header)
#   validator core: MPF proof verification, oracle/bridge/config reference reads, mint accounting, withdrawals coupling (peg-in.ak:101-160, :219-297, :313-329, :510-518)
# WIRE-DATUM: Constr(tags=1;arity=1) @ peg-in.ak:46-68
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) @ peg-in.ak handler tags
#   row 1: peg-in.ak:118-125 (close handler, no oracle reference: both REJECT; source-accepting peg-ins need the oracle + MPF proofs: disclosed in docstring)
#   row 2: peg-in.ak:269-274 (complete handler, no bridge singleton: both REJECT)
#   row 3: peg-in.ak:505-509 (minting purpose, empty mint: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-226-bifrost-bridge (RECORDED GAP).

Oracle: pinned original onchain/validators/bitcoin/peg-in.ak @ 3a6f29e
(fetched 68a46ce2... bytes). The artifact has no entry clauses and rejects
every context. Source-accepting peg-ins need oracle/bridge reference reads,
MPF merkle-path proofs, and BIP-322 message signatures - none attested
(CAP-REFERENCE-INPUT, CAP-MERKLE-PROOF, CAP-ED25519 probes refuse). No
rewrite with existing features exists.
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
UNIT = "CU-226-bifrost-bridge"
TAG = "cu226"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
DAT = C.Constr(1, (C.Constr(0, ()),))
CLOSE = C.Constr(0, ())
COMPLETE = C.Constr(1, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 5_000_000)])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


cases = [
    ("close no oracle ref (source REJECT)", ctx(CLOSE), DAT, CLOSE, "reject", "reject"),  # peg-in.ak:118-125
    ("complete no singleton (source REJECT)", ctx(COMPLETE), DAT, COMPLETE, "reject", "reject"),  # peg-in.ak:269-274
    ("minting empty mint (source REJECT)", ctx(CLOSE, purpose=MINT), DAT, CLOSE, "reject", "reject"),  # peg-in.ak:505-509
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
