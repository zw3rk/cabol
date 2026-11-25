# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-201-nft-mint):
#   unit: CU-201-nft-mint
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : nft/contracts/nft.hl
#   fetched blob sha: dc8d0ee250af6a911e4afff6c501702c639532b4 (origin: github)
#   source sha256: aeb154b9982fb039278f2771b615adf38d2352deb5840d0f85385769ffa110e3
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised. TX_ID/TX_IDX/TN are compile-time source
# constants (nft.hl:7-11); the authority leg is dropped (below), so the
# artifact carries no sidecar.
# SOURCE COPY: repo artifact (r29 batch-8 rewrite + r31 total-count census:
# minting head, mints_exactly_one + empty-name qty-1 pin, count(tx_mint/3)
# <= 1; authority-input leg dropped as unspellable 3-byte txid).
# WIRE SHAPE (verified row-by-row against the fetched original nft.hl):
# ENCODER (original type definitions fixing tag/arity/field order): consts TX_ID/TX_IDX/TN (nft.hl:7-11); main(_, ctx) (nft.hl:13-28)
#   datum: none; a minting policy takes no datum
#   redeemer: single-constructor enum Init, IGNORED (main(_, ctx), :13)
#   mint rule: value_minted == Value::new(AssetClass(mph, ""), 1), i.e. the
#     whole mint Value must equal exactly {(ownPolicy, ""): 1} (:15-23)
#   authority rule: some input spends TxOutputId(TxId(#abc123), 0) (:24-27);
#     #abc123 is 3 bytes — no reachable transaction carries such an input,
#     and a 3-byte txid literal is unspellable on the locked surface, so
#     the leg is dropped and disclosed (rows 2-3)
# WIRE-DATUM: none @ nft.hl:13
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ nft.hl:15-28 | bytes @ nft.hl:13
#   (the source ignores the redeemer (single-constructor enum Init, :13);
#   rows 1-12 feed unit (Constr 0/0) and row 13 feeds bytes (B #ff))
#   row 1: nft.hl:15-28 (mint {(P,""):1} + authority abc123#0: ACCEPT)
#   row 2: nft.hl:24-27 (correct mint, no authority: original REJECT;
#     artifact ACCEPT — disclosed, authority leg dropped)
#   row 3: nft.hl:10,24-27 (authority-like abc123#1 wrong idx: original
#     REJECT; artifact ACCEPT — disclosed, authority leg dropped)
#   row 4: nft.hl:22-23 (qty 2: REJECT)
#   row 5: nft.hl:22-23 (burn -1: REJECT)
#   row 6: nft.hl:11,17-23 (name 'A': REJECT)
#   row 7: nft.hl:22-23 (two names under P: REJECT)
#   row 8: nft.hl:22-23 (foreign extra entry: REJECT, whole-Value ==)
#   row 9: nft.hl:15,22-23 (own policy absent: REJECT)
#   row 10: nft.hl:22-23 (empty mint: REJECT)
#   row 11: nft.hl:1,15 (spending purpose: REJECT, minting-only)
#   row 12: nft.hl:1,15 (rewarding purpose: REJECT)
#   row 13: nft.hl:13 (garbage redeemer unread: ACCEPT)
"""Battery CU-201-nft-mint (PARTIAL: 11/13 match; rows 2-3 disclosed
authority-leg accept-more).

Oracle: pinned original nft.hl @ 186166e1 (reviewer-verified 13-row table,
review-r30 q3/B/cu201/probe.log: reviewer rewrite closes row 8, rows 2-3
stay disclosed). 13 rows, dflt/-O1 agree.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-201-nft-mint"
TAG = "cu201"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "nft.hl"

P = CS
F = "ee" * 28
MINTP = "Constr 0 [B #%s]" % P
AUTH = txin("abc123", 0, txout(BEN, 5_000_000))
AUTH1 = txin("abc123", 1, txout(BEN, 5_000_000))
NORM = txin(OTHER, 0, txout(BEN, 5_000_000))


def c(mint, ins, purpose=MINTP, red="Constr 0 []"):
    return (ctxv(inputs=ins, mint=mint, purpose=purpose, redeemer=red), None, red)


rows = [
  ("mint {(P,''):1} + authority input abc123#0", "Accept", "Accept", c({(P, ""): 1}, [NORM, AUTH]), ORIG + ":15-28"),
  ("mint {(P,''):1}, no authority input", "Reject", "Accept", c({(P, ""): 1}, [NORM]), ORIG + ":24-27"),
  ("authority-like input abc123#1 (wrong idx)", "Reject", "Accept", c({(P, ""): 1}, [AUTH1]), ORIG + ":10,24-27"),
  ("qty 2", "Reject", "Reject", c({(P, ""): 2}, [AUTH]), ORIG + ":22-23"),
  ("burn qty -1", "Reject", "Reject", c({(P, ""): -1}, [AUTH]), ORIG + ":22-23"),
  ("token name 'A'", "Reject", "Reject", c({(P, "41"): 1}, [AUTH]), ORIG + ":11,17-23"),
  ("two names under P {'':1,'A':1}", "Reject", "Reject", c({(P, ""): 1, (P, "41"): 1}, [AUTH]), ORIG + ":22-23"),
  ("foreign policy extra entry", "Reject", "Reject", c({(P, ""): 1, (F, ""): 1}, [AUTH]), ORIG + ":22-23 whole-Value =="),
  ("own policy absent, foreign {'':1}", "Reject", "Reject", c({(F, ""): 1}, [AUTH]), ORIG + ":15,22-23"),
  ("empty mint", "Reject", "Reject", c({}, [AUTH]), ORIG + ":22-23"),
  ("spending purpose", "Reject", "Reject", c({(P, ""): 1}, [AUTH], purpose=spend()), ORIG + ":1,15 minting-only"),
  ("rewarding purpose", "Reject", "Reject", c({(P, ""): 1}, [AUTH], purpose="Constr 2 [Constr 1 [B #%s]]" % P), ORIG + ":1,15"),
  ("garbage redeemer (unread _)", "Accept", "Accept", c({(P, ""): 1}, [AUTH], red="B #ff"), ORIG + ":13"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
