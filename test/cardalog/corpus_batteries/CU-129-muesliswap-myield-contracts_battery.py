# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-129-muesliswap-myield-contracts
#   original: MuesliSwapTeam/muesliswap-myield-contracts @ ece98ab609a9c11f5329f5532038fb33504aaa73 : src/MuesliSwapMYield/Minting.hs
#   fetched blob sha: 999fcc0df621db66a1b625f9941c2028963d4013 (origin: software-heritage; recovered copy verified sha256-equal)
#   source sha256: 0a376b4734648c28fef54aa2e7fe9eda7c03786ed4506735570801974f3cf616 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised. MintingParams are compile-time source
# constants applied at Minting.hs:77-80 (mpTokenName "MYIELD" :59,
# mpOwnerPkh a3f48e41... :79, mpDeadline 1661612400000 :80). The artifact
# enrolls mpOwnerPkh as LD-D4 fact owner/1 (real 56-hex literal); token
# name and deadline have no call site (gapped legs, recorded in header).
# WIRE SHAPE (verified row-by-row against the fetched original Minting.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none; a minting policy takes no datum (validateMint takes only
#     redeemer + context, Minting.hs:84-85; CU-104/CU-108/CU-203 precedent)
#   redeemer: BuiltinData, ignored (validateMint ... _ rawContext, :85);
#     battery feeds unit () (Constr 0/0), the neutral Data value
#   policy branch: nOfMYield = minted qty of (ownSymbol, mpTokenName)
#     (:99-102; lookup miss or wrong shape -> error ())
#   burn rule (n < 0): accept iff signedByOwner (:86, :104-105)
#   mint rule (n >= 0): accept iff signedByOwner AND after mpDeadline
#     (txInfoValidRange info) (:88)
# WIRE-DATUM: none @ Minting.hs:84-85
# WIRE-REDEEMER: Constr(tag=0;arity=0) @ Minting.hs:85
#   row 1: Minting.hs:86 (burn n=-1, owner signs, pre-deadline range: burns deadline-free -> ACCEPT)
#   row 2: Minting.hs:86 (burn n=-1, non-owner signs -> REJECT)
#   row 3: Minting.hs:88 (mint n=5, owner signs, range strictly after deadline -> ACCEPT)
#   row 4: Minting.hs:88 (mint n=5, owner signs, range before deadline -> source REJECT; artifact ACCEPT: disclosed)
#   row 5: Minting.hs:88 (mint n=5, non-owner signs, range after deadline -> REJECT)
#   row 6: Minting.hs:99 (mint of wrong token name, owner signs -> source errors -> REJECT; artifact ACCEPT: disclosed)
#   row 7: Minting.hs:84 (spending purpose: not this minting policy -> source REJECT; artifact head ignores purpose -> ACCEPT: disclosed)
#   row 8: Minting.hs:88 (mint n=0 boundary, owner signs, range after deadline -> ACCEPT)
#!/usr/bin/env python3
"""Battery CU-129-muesliswap-myield-contracts (PARTIAL: token-guard/deadline/purpose looseness disclosed).

Oracle: pinned original src/MuesliSwapMYield/Minting.hs @ ece98ab
(recovered bytes 0a376b47..., blob 999fcc0d...). validateMint branches on
the minted quantity of (ownSymbol, "MYIELD"): burns (n<0) need only the
owner signature (:86); mints (n>=0) need owner signature AND a validity
range strictly after mpDeadline 1661612400000 (:88). Anything else errors.

The artifact keeps only the expressible leg (owner signature via enrolled
fact owner/1). Rows 1-3, 5, 8 match the original exactly. Rows 4, 6, 7 are
DISCLOSED differences: the artifact drops the deadline fence, the
only-token guard, and the minting-purpose narrowing (all recorded in the
artifact header as gapped legs).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = "/Users/angerman/Projects/zw3rk/cabol-clog-count/_build/install/default/bin/cardalog"
UNIT = "CU-129-muesliswap-myield-contracts"
TAG = "cu129"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("a3f48e41257bd2dcd704ae173e1d25066d23d291d0b8a69c13522274")
STRANGER = bytes.fromhex("99" * 28)
OWN_SYM = bytes([7]) * 28
TN = b"MYIELD"
WRONG_TN = b"OTHER"
TXID = bytes.fromhex("bb" * 32)
DEADLINE = 1661612400000
UNIT_DATA = C.Constr(0, ())
AFTER = C.interval_closed_from(DEADLINE + 1)
BEFORE = C.interval_half_open(1000, 2000)


def ctx(signers, mint, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     mint=mint, validity=validity,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.minting_script_info(OWN_SYM)
    return C.script_context(info, UNIT_DATA, si)


SPEND = C.spending_script_info(TXID, 0, None)

cases = [
    ("burn owner-signed pre-deadline (source ACCEPT :86)", ctx([OWNER], C.mint_value(OWN_SYM, TN, -1), BEFORE), None, UNIT_DATA, "accept", "accept"),  # Minting.hs:86
    ("burn stranger-signed (source REJECT :86)", ctx([STRANGER], C.mint_value(OWN_SYM, TN, -1), BEFORE), None, UNIT_DATA, "reject", "reject"),  # Minting.hs:86
    ("mint owner-signed after deadline (source ACCEPT :88)", ctx([OWNER], C.mint_value(OWN_SYM, TN, 5), AFTER), None, UNIT_DATA, "accept", "accept"),  # Minting.hs:88
    ("mint owner-signed before deadline (source REJECT :88; artifact ACCEPT: disclosed)", ctx([OWNER], C.mint_value(OWN_SYM, TN, 5), BEFORE), None, UNIT_DATA, "reject", "accept"),  # Minting.hs:88
    ("mint stranger-signed after deadline (source REJECT :88)", ctx([STRANGER], C.mint_value(OWN_SYM, TN, 5), AFTER), None, UNIT_DATA, "reject", "reject"),  # Minting.hs:88
    ("wrong token owner-signed (source REJECT :99; artifact ACCEPT: disclosed)", ctx([OWNER], C.mint_value(OWN_SYM, WRONG_TN, 5), AFTER), None, UNIT_DATA, "reject", "accept"),  # Minting.hs:99
    ("spending purpose owner-signed (source REJECT :84; artifact ACCEPT: disclosed)", ctx([OWNER], C.mint_value(OWN_SYM, TN, 5), AFTER, purpose=SPEND), None, UNIT_DATA, "reject", "accept"),  # Minting.hs:84
    ("mint zero owner-signed after deadline (source ACCEPT :88)", ctx([OWNER], C.mint_value(OWN_SYM, TN, 0), AFTER), None, UNIT_DATA, "accept", "accept"),  # Minting.hs:88
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
