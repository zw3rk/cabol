# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-129-muesliswap-myield-contracts
#   original: MuesliSwapTeam/muesliswap-myield-contracts @ ece98ab609a9c11f5329f5532038fb33504aaa73 : src/MuesliSwapMYield/Minting.hs
#   fetched blob sha: 999fcc0df621db66a1b625f9941c2028963d4013 (origin: swh; bytes fetched at the pinned commit)
#   source sha256: 0a376b4734648c28fef54aa2e7fe9eda7c03786ed4506735570801974f3cf616 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the original Minting.hs;
# one cite per battery row, file order; the oracle verdicts are the
# reviewer-verified 16-row table of the sibling CardaLog battery, review-r30
# q3/B/cu129 probe.log, re-derived here from the cited lines):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy takes no datum: validateMint :: MintingParams -> BuiltinData -> BuiltinData -> () reads the redeemer and the context only, Minting.hs:84-85)
#   redeemer: none (the redeemer is a bare BuiltinData ignored by validateMint's _ at Minting.hs:85; no record type is declared)
# WIRE-DATUM: none @ Minting.hs:84-85
# WIRE-REDEEMER: int @ Minting.hs:85
#   row 1: Minting.hs:87-90
#   row 2: Minting.hs:88
#   row 3: Minting.hs:88
#   row 4: Minting.hs:88
#   row 5: Minting.hs:88
#   row 6: Minting.hs:88,104-105
#   row 7: Minting.hs:104-105
#   row 8: Minting.hs:86
#   row 9: Minting.hs:86
#   row 10: Minting.hs:86
#   row 11: Minting.hs:97-100
#   row 12: Minting.hs:99-102
#   row 13: Minting.hs:99-100
#   row 14: Minting.hs:99
#   row 15: Minting.hs:94
#   row 16: Minting.hs:97-100
#!/usr/bin/env python3
"""Battery CU-129 MuesliSwap MYIELD minting policy (Wave 3c-3 open-world re-expression, FAITHFUL).

Oracle: pinned original Minting.hs @ ece98ab6, validateMint (Minting.hs:83-105).
The policy fixes the token name "MYIELD" (:57-59), the owner key hash
(:79) and the deadline 1661612400000 (:80) as compile-time constants; the
artifact carries them as literals. The mint entries under the own policy
must be exactly the singleton {MYIELD: n} (nOfMYield :97-102); a burn
(n < 0) needs the owner signature only (:86); a mint (n >= 0) needs the
owner signature and `after mpDeadline` the range (:88), the range upper
bound before the deadline. The redeemer is ignored (:85) and the minting
purpose is required (:94). The zero-quantity corner (n = 0) and duplicate
own-policy keys are ledger-unreachable and outside the battery.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=5/5 rej=11/11 disclosed=0 rows=16.
"""
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-129-muesliswap-myield-contracts"
TAG = "cu129"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

P = bytes.fromhex("ab" * 28)
FOREIGN = bytes.fromhex("ee" * 28)
MY = bytes.fromhex("4d5949454c44")
X = b"X"
OW = bytes.fromhex("a3f48e41257bd2dcd704ae173e1d25066d23d291d0b8a69c13522274")
WRONG = bytes.fromhex("99" * 28)
DL = 1661612400000
TXID = bytes.fromhex("20" * 32)
R0 = C.i(0)


def mint_of(*entries):
    by = {}
    for pol, name, q in entries:
        by.setdefault(pol, []).append((name, q))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for pol, toks in sorted(by.items())))


def rng(lo, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True),
                                     C.bound(C.finite(hi), hi_closed)))


IN_WINDOW = rng(DL - 100000, DL - 1, True)
ALWAYS = C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL - 100000), True),
                                   C.bound(C.pos_inf(), True)))


def c(mint, sigs=(OW,), validity=IN_WINDOW, purpose=None):
    info = C.tx_info(mint=mint, signatories=list(sigs), validity=validity,
                     tx_id=TXID)
    si = purpose if purpose is not None else C.minting_script_info(P)
    return C.script_context(info, R0, si)


cases = [
    ("mint MYIELD 1, owner, closed upper D-1", c(mint_of((P, MY, 1))), None, R0, "accept", "accept"),  # Minting.hs:87-90 owner signs and the range ends before the deadline
    ("mint, owner, closed upper D", c(mint_of((P, MY, 1)), validity=rng(DL - 10, DL, True)), None, R0, "reject", "reject"),  # Minting.hs:88 after mpDeadline is strict, a closed upper D fails
    ("mint, owner, open upper D (== closed D-1)", c(mint_of((P, MY, 1)), validity=rng(DL - 10, DL, False)), None, R0, "accept", "accept"),  # Minting.hs:88 an open upper D is the effective D-1, which passes
    ("mint, owner, open upper D+1", c(mint_of((P, MY, 1)), validity=rng(DL - 10, DL + 1, False)), None, R0, "reject", "reject"),  # Minting.hs:88 an open upper D+1 is the effective D, which fails
    ("mint, owner, +inf upper", c(mint_of((P, MY, 1)), validity=ALWAYS), None, R0, "reject", "reject"),  # Minting.hs:88 an unbounded upper end is never before the deadline
    ("mint, no owner, in window", c(mint_of((P, MY, 1)), sigs=()), None, R0, "reject", "reject"),  # Minting.hs:88,104-105 a mint needs the owner signature
    ("mint, wrong signer, in window", c(mint_of((P, MY, 1)), sigs=(WRONG,)), None, R0, "reject", "reject"),  # Minting.hs:104-105 only the owner key counts
    ("burn -5, owner, +inf upper", c(mint_of((P, MY, -5)), validity=ALWAYS), None, R0, "accept", "accept"),  # Minting.hs:86 a burn needs the owner signature only
    ("burn -5, no owner", c(mint_of((P, MY, -5)), sigs=(), validity=ALWAYS), None, R0, "reject", "reject"),  # Minting.hs:86 a burn still needs the owner signature
    ("burn, owner among 2 signers", c(mint_of((P, MY, -1)), sigs=(WRONG, OW), validity=ALWAYS), None, R0, "accept", "accept"),  # Minting.hs:86 signedByOwner holds when the owner is one of several signers
    ("mint MYIELD+X under P, owner, in window", c(mint_of((P, MY, 1), (P, X, 1))), None, R0, "reject", "reject"),  # Minting.hs:97-100 the own-policy entry must be the singleton MYIELD
    ("mint X only under P, owner, in window", c(mint_of((P, X, 1))), None, R0, "reject", "reject"),  # Minting.hs:99-102 a singleton that is not MYIELD fails the shape check
    ("own policy absent (foreign only)", c(mint_of((FOREIGN, MY, 1))), None, R0, "reject", "reject"),  # Minting.hs:99-100 no entry under the own symbol errors
    ("own MYIELD 1 + foreign entry, owner, window", c(mint_of((P, MY, 1), (FOREIGN, X, 9))), None, R0, "accept", "accept"),  # Minting.hs:99 only the own-symbol entry is inspected
    ("spending purpose, owner, mint ok", c(mint_of((P, MY, 1)), purpose=C.spending_script_info(TXID, 0, None)), None, R0, "reject", "reject"),  # Minting.hs:94 the policy handles the minting purpose only
    ("burn MYIELD + extra name under P", c(mint_of((P, MY, -2), (P, X, -1)), validity=ALWAYS), None, R0, "reject", "reject"),  # Minting.hs:97-100 a burn is also shape-checked, an extra name fails
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
