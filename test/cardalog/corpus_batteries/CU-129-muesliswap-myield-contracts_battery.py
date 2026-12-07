# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-129-muesliswap-myield-contracts):
#   unit: CU-129-muesliswap-myield-contracts
#   original: MuesliSwapTeam/muesliswap-myield-contracts @ ece98ab609a9c11f5329f5532038fb33504aaa73 : src/MuesliSwapMYield/Minting.hs
#   fetched blob sha: 999fcc0df621db66a1b625f9941c2028963d4013 (origin: software-heritage)
#   source sha256: 0a376b4734648c28fef54aa2e7fe9eda7c03786ed4506735570801974f3cf616
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised. MintingParams are compile-time source
# constants applied at Minting.hs:77-80 (mpTokenName "MYIELD" :59,
# mpOwnerPkh a3f48e41... :79, mpDeadline 1661612400000 :80). The artifact
# carries all three as literals (pkh, asset_name, validity_ends_before D);
# no sidecar.
# SOURCE COPY: repo artifact (w3a open-world port: tx_mint own-policy
# singleton entry, burn/mint sign split, `after mpDeadline` fence as
# validity_ends_before(D)).
# WIRE SHAPE (verified row-by-row against the fetched original Minting.hs):
# ENCODER (original type definitions fixing tag/arity/field order): validateMint params -> redeemer -> ctx (Minting.hs:84-85); MintingParams (Minting.hs:49-55)
#   validateMint :: MintingParams -> BuiltinData -> BuiltinData -> ()
#   datum: none; a minting policy takes no datum (only redeemer + context)
#   redeemer: BuiltinData, IGNORED (validateMint ... _ rawContext, :85);
#     the battery feeds int (I 0), the neutral Data value
#   policy branch: nOfMYield = minted qty of (ownSymbol, mpTokenName);
#     the policy map under the own symbol must equal exactly [(name, n)],
#     lookup miss or wrong shape -> error () (:97-102)
#   burn rule (n < 0): accept iff signedByOwner, no range check (:86, :104-105)
#   mint rule (n >= 0): accept iff signedByOwner AND after mpDeadline
#     (txInfoValidRange info) (:88); empirically after D r holds iff the
#     range closes at or before D-1 (closed upper D rejects, open upper D
#     accepts as == closed D-1; +inf upper rejects)
# WIRE-DATUM: none @ Minting.hs:84-85
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Minting.hs:85 | int @ Minting.hs:88
#   (the source ignores the redeemer; the battery feeds int (I 0) on every
#   row, which never flips a verdict on either side)
#   row 1: Minting.hs:87-90 (mint 1, owner, closed upper D-1: ACCEPT)
#   row 2: Minting.hs:88 (mint, owner, closed upper D: REJECT, D > D false)
#   row 3: Minting.hs:88 (mint, owner, open upper D == closed D-1: ACCEPT)
#   row 4: Minting.hs:88 (mint, owner, open upper D+1: REJECT)
#   row 5: Minting.hs:88 (mint, owner, +inf upper: REJECT, PosInf)
#   row 6: Minting.hs:88,104-105 (mint, no owner: REJECT)
#   row 7: Minting.hs:104-105 (mint, wrong signer: REJECT)
#   row 8: Minting.hs:86 (burn -5, owner, +inf upper: ACCEPT, deadline-free)
#   row 9: Minting.hs:86 (burn -5, no owner: REJECT)
#   row 10: Minting.hs:86 (burn, owner among 2 signers: ACCEPT)
#   row 11: Minting.hs:97-100 (mint MYIELD+X under P: REJECT, not singleton)
#   row 12: Minting.hs:99-102 (mint X only: REJECT, Just{X:1}/=Just{MYIELD:_})
#   row 13: Minting.hs:99-100 (own policy absent: REJECT, Nothing)
#   row 14: Minting.hs:99 (own MYIELD 1 + foreign entry: ACCEPT, own symbol only)
#   row 15: Minting.hs:94 (spending purpose: REJECT, minting only)
#   row 16: Minting.hs:97-100 (burn MYIELD + extra name: REJECT)
"""Battery CU-129-muesliswap-myield-contracts (FAITHFUL: all 16 rows match).

Oracle: pinned original Minting.hs @ ece98ab6 (reviewer-verified 16-row
table, review-r30 q3/B/cu129/probe.log: reviewer rewrite all-match).
16 rows, dflt/-O1 agree.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-129-muesliswap-myield-contracts"
TAG = "cu129"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

P = CS
F = "ee" * 28
MY = "4d5949454c44"
OW = "a3f48e41257bd2dcd704ae173e1d25066d23d291d0b8a69c13522274"
DL = 1661612400000
MINTP = "Constr 0 [B #%s]" % P
ORIG = "Minting.hs"


def c(mint, sigs=(OW,), validity=None, purpose=MINTP):
    return (ctxv(mint=mint, sigs=sigs, purpose=purpose,
                 validity=validity if validity is not None else rngv(fin(DL - 100000), True, fin(DL - 1), True),
                 redeemer="I 0"), None, "I 0")


rows = [
  ("mint MYIELD 1, owner, closed upper D-1", "Accept", "Accept", c({(P, MY): 1}), ORIG + ":87-90 Interval after"),
  ("mint, owner, closed upper D", "Reject", "Reject", c({(P, MY): 1}, validity=rngv(fin(DL - 10), True, fin(DL), True)), ORIG + ":88 after (D > D false)"),
  ("mint, owner, open upper D (== closed D-1)", "Accept", "Accept", c({(P, MY): 1}, validity=rngv(fin(DL - 10), True, fin(DL), False)), ORIG + ":88"),
  ("mint, owner, open upper D+1", "Reject", "Reject", c({(P, MY): 1}, validity=rngv(fin(DL - 10), True, fin(DL + 1), False)), ORIG + ":88"),
  ("mint, owner, +inf upper", "Reject", "Reject", c({(P, MY): 1}, validity=ALWAYS), ORIG + ":88 PosInf"),
  ("mint, no owner, in window", "Reject", "Reject", c({(P, MY): 1}, sigs=()), ORIG + ":88,104-105"),
  ("mint, wrong signer, in window", "Reject", "Reject", c({(P, MY): 1}, sigs=("99" * 28,)), ORIG + ":104-105"),
  ("burn -5, owner, +inf upper", "Accept", "Accept", c({(P, MY): -5}, validity=ALWAYS), ORIG + ":86"),
  ("burn -5, no owner", "Reject", "Reject", c({(P, MY): -5}, sigs=(), validity=ALWAYS), ORIG + ":86"),
  ("burn, owner among 2 signers", "Accept", "Accept", c({(P, MY): -1}, sigs=("99" * 28, OW), validity=ALWAYS), ORIG + ":86"),
  ("mint MYIELD+X under P, owner, in window", "Reject", "Reject", c({(P, MY): 1, (P, "58"): 1}), ORIG + ":97-100"),
  ("mint X only under P, owner, in window", "Reject", "Reject", c({(P, "58"): 1}), ORIG + ":99-102"),
  ("own policy absent (foreign only)", "Reject", "Reject", c({(F, MY): 1}), ORIG + ":99-100 Nothing"),
  ("own MYIELD 1 + foreign entry, owner, window", "Accept", "Accept", c({(P, MY): 1, (F, "58"): 9}), ORIG + ":99 own symbol only"),
  ("spending purpose, owner, mint ok", "Reject", "Reject", c({(P, MY): 1}, purpose=spend()), ORIG + ":94 minting only"),
  ("burn MYIELD + extra name under P", "Reject", "Reject", c({(P, MY): -2, (P, "58"): -1}, validity=ALWAYS), ORIG + ":97-100"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
