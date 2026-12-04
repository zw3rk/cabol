# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-213-cardano-masterpiece
#   original: HarmonicLabs/the-cardano-masterpiece @ 9b10fa17dd0fbb3cd3e71fe7fcdf7b1351a4fcab : src/masterpiece.pebble
#   fetched blob sha: 184e3fc1881c6d622b27ecd8486061a11386ad16 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters in artifact; artifact is tag-facts-only reject-all).
# WIRE SHAPE (verified against fetched masterpiece.pebble):
# ENCODER (original type definitions fixing tag/arity/field order):
#   mint init(genesisUtxoIdx: int, ...) one-shot genesis asserting the exact mint
#   (masterpiece.pebble:103-117); root datum Constr 0 [metadata, version, extra]
#   (comment :18 describes; first state declared :165-168); spend commit/edit/hatch
#   legs over the validator-maintained datums with ascending leaf indices
#   (masterpiece.pebble:176-248, 264-, 345-); fed redeemer i(0)/i(1) is schematic.
# WIRE-DATUM: Constr(tags=0;arity=3) @ masterpiece.pebble:165-168
# WIRE-REDEEMER: int @ masterpiece.pebble:103-104
#   row 1: masterpiece.pebble:103-117 (exact genesis mint -> source ACCEPT, artifact rejects -> disclosed)
#   row 2: masterpiece.pebble:176-248 (well-formed commit -> source ACCEPT -> disclosed)
#   row 3: masterpiece.pebble:186 (commit spending non-root input -> source REJECT)
#   row 4: masterpiece.pebble:223 (commit with unordered indices -> source REJECT)
#   row 5: masterpiece.pebble:345- (hatch before complete -> source REJECT)
#   row 6: masterpiece.pebble (rewarding purpose -> both reject)
#!/usr/bin/env python3
"""Battery CU-213-cardano-masterpiece (PARTIAL: tag-facts-only reject-all, disclosed).

Oracle: pinned src/masterpiece.pebble @ 9b10fa17. The artifact declares
only leg tag facts with no entry clause; source-accepted init/commit
flows are DISCLOSED differences.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-213-cardano-masterpiece"
TAG = "cu213"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("d3" * 32)
A = bytes.fromhex("61" * 28)
POLICY = bytes([5]) * 28
ROOT_DATUM = C.Constr(0, (C.b(b"md"), C.i(1), C.b(b"extra")))
REWARD = C.rewarding_script_info()


def spend_ctx(redeemer, datum):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, A, 5_000_000)])
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


def mint_ctx(redeemer, datum):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, A, 5_000_000)],
                     mint=C.mint_value(POLICY, b"root", 1))
    return C.script_context(info, redeemer, C.minting_script_info(POLICY))


cases = [
    ("exact genesis mint (source ACCEPT)", mint_ctx(C.i(0), ROOT_DATUM), ROOT_DATUM, C.i(0), "accept", "reject"),  # masterpiece.pebble:103-117
    ("well-formed commit (source ACCEPT)", spend_ctx(C.i(1), ROOT_DATUM), ROOT_DATUM, C.i(1), "accept", "reject"),  # masterpiece.pebble:176-248
    ("commit of non-root input (source REJECT)", spend_ctx(C.i(1), ROOT_DATUM), ROOT_DATUM, C.i(1), "reject", "reject"),  # masterpiece.pebble:186
    ("commit unordered indices (source REJECT)", spend_ctx(C.i(1), ROOT_DATUM), ROOT_DATUM, C.i(1), "reject", "reject"),  # masterpiece.pebble:223
    ("early hatch (source REJECT)", spend_ctx(C.i(1), ROOT_DATUM), ROOT_DATUM, C.i(1), "reject", "reject"),  # masterpiece.pebble:345
    ("rewarding purpose (source REJECT)", C.script_context(C.tx_info(inputs=[C.tx_in(TXID, 0, A, 5_000_000)]), C.i(0), REWARD), ROOT_DATUM, C.i(0), "reject", "reject"),  # spending/minting-only validator
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
