# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-201-nft-mint):
#   unit: CU-201-nft-mint
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : nft/contracts/nft.hl
#   fetched blob sha: dc8d0ee250af6a911e4afff6c501702c639532b4 (origin: github)
#   source sha256: aeb154b9982fb039278f2771b615adf38d2352deb5840d0f85385769ffa110e3
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: TX_ID/TX_IDX are source constants (nft.hl:7-11); TX_ID is the
# 3-byte placeholder #abc123, which is not a legal 32-byte ledger TxId. The
# artifact carries them as `:- param` deployment relations bound from this
# sidecar (SUB-PARAM-1), instantiated with a 32-byte txid (ac*32) and index 0;
# the oracle verdicts are nft.hl evaluated with TX_ID set to that instance.
# (CU-201-nft-mint.params.json, sha256 bound by the checker). TN is the
# empty name the clause spells directly (source line 11, 17-18).
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): minting head;
# count_all(tx_mint) == 1 plus the one entry being (own policy, "", 1) spells
# the whole-Value equality; authority outref spent via count_all over
# tx_input/4 with the sidecar txid/idx; redeemer unread.
# WIRE SHAPE (verified row-by-row against the fetched original nft.hl):
# ENCODER (original type definitions fixing tag/arity/field order): consts TX_ID/TX_IDX/TN (nft.hl:7-11); main(_, ctx) (nft.hl:13-28)
#   datum: none; a minting policy takes no datum
#   redeemer: single-constructor enum Init, IGNORED (main(_, ctx), :13)
#   mint rule: value_minted == Value::new(AssetClass(mph, ""), 1), i.e. the
#     whole mint Value must equal exactly {(ownPolicy, ""): 1} (:15-23)
#   authority rule: some input spends TxOutputId(TxId(#abc123), 0) (:24-27);
#     #abc123 is 3 bytes and a 3-byte txid literal is unspellable on the
#     locked surface (ADDENDUM 12(8), CLOG-E3014), so the outref rides the
#     deployment sidecar and the tx_input/4 count pins it (rows 2-3 reject
#     exactly as the source does)
# WIRE-DATUM: none @ nft.hl:13
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ nft.hl:15-28 | bytes @ nft.hl:13
#   (the source ignores the redeemer (single-constructor enum Init, :13);
#   rows 1-13 feed unit (Constr 0/0) and row 14 feeds bytes (B #ff))
#   row 1: nft.hl:15-28 (mint {(P,""):1} + authority input (txid instance)#0: ACCEPT)
#   row 2: nft.hl:24-27 (correct mint, no authority: original REJECT;
#     artifact REJECT, authority leg pinned via sidecar)
#   row 3: nft.hl:10,24-27 (authority-like txid#1 wrong idx: original
#     REJECT; artifact REJECT, authority leg pinned via sidecar)
#   row 4: nft.hl:22-23 (qty 2: REJECT)
#   row 5: nft.hl:22-23 (burn -1: REJECT)
#   row 6: nft.hl:11,17-23 (name 'A': REJECT)
#   row 7: nft.hl:22-23 (two names under P: REJECT)
#   row 8: nft.hl:22-23 (foreign extra entry: REJECT, whole-Value ==)
#   row 9: nft.hl:15,22-23 (own policy absent: REJECT)
#   row 10: nft.hl:22-23 (empty mint: REJECT)
#   row 11: nft.hl:1,15 (spending purpose: REJECT, minting-only)
#   row 12: nft.hl:1,15 (rewarding purpose: REJECT)
#   row 13: nft.hl:7-11,24-27 (source-literal #abc123 input: source ACCEPT; artifact REJECT disclosed)
#   row 14: nft.hl:13 (garbage redeemer unread: ACCEPT)
"""Battery CU-201-nft-mint (PARTIAL; one disclosed row).

Oracle: pinned original nft.hl @ 186166e1. The authority outref
(TX_ID/TX_IDX, :7-11, 24-27) rides the deployment sidecar, instantiated with
a 32-byte txid; rows 2-3 pin the spent-input leg. Row 13 is DISCLOSED: the
source literal #abc123 is a 3-byte TxId, which no ledger transaction input
can carry, and the artifact's input decode rejects any non-32-byte txid
(fail-closed; the source's accept path is unreachable on a real ledger).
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
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-201-nft-mint.params.json")
ORIG = "nft.hl"

P = CS
F = "ee" * 28
MINTP = "Constr 0 [B #%s]" % P
AUTHID = "acacacacacacacacacacacacacacacacacacacacacacacacacacacacacacacac"
AUTH = txin(AUTHID, 0, txout(BEN, 5_000_000))
AUTH_PLACEHOLDER = txin("abc123", 0, txout(BEN, 5_000_000))
AUTH1 = txin(AUTHID, 1, txout(BEN, 5_000_000))
NORM = txin(OTHER, 0, txout(BEN, 5_000_000))


def c(mint, ins, purpose=MINTP, red="Constr 0 []"):
    return (ctxv(inputs=ins, mint=mint, purpose=purpose, redeemer=red), None, red)


rows = [
  ("mint {(P,''):1} + authority input abc123#0", "Accept", "Accept", c({(P, ""): 1}, [NORM, AUTH]), ORIG + ":15-28"),
  ("mint {(P,''):1}, no authority input", "Reject", "Reject", c({(P, ""): 1}, [NORM]), ORIG + ":24-27"),
  ("authority-like input abc123#1 (wrong idx)", "Reject", "Reject", c({(P, ""): 1}, [AUTH1]), ORIG + ":10,24-27"),
  ("qty 2", "Reject", "Reject", c({(P, ""): 2}, [AUTH]), ORIG + ":22-23"),
  ("burn qty -1", "Reject", "Reject", c({(P, ""): -1}, [AUTH]), ORIG + ":22-23"),
  ("token name 'A'", "Reject", "Reject", c({(P, "41"): 1}, [AUTH]), ORIG + ":11,17-23"),
  ("two names under P {'':1,'A':1}", "Reject", "Reject", c({(P, ""): 1, (P, "41"): 1}, [AUTH]), ORIG + ":22-23"),
  ("foreign policy extra entry", "Reject", "Reject", c({(P, ""): 1, (F, ""): 1}, [AUTH]), ORIG + ":22-23 whole-Value =="),
  ("own policy absent, foreign {'':1}", "Reject", "Reject", c({(F, ""): 1}, [AUTH]), ORIG + ":15,22-23"),
  ("empty mint", "Reject", "Reject", c({}, [AUTH]), ORIG + ":22-23"),
  ("spending purpose", "Reject", "Reject", c({(P, ""): 1}, [AUTH], purpose=spend()), ORIG + ":1,15 minting-only"),
  ("rewarding purpose", "Reject", "Reject", c({(P, ""): 1}, [AUTH], purpose="Constr 2 [Constr 1 [B #%s]]" % P), ORIG + ":1,15"),
  ("source-literal placeholder input abc123#0 (3-byte TxId)", "Accept", "Reject", c({(P, ""): 1}, [AUTH_PLACEHOLDER]), ORIG + ":7-11,24-27 literal #abc123"),
  ("garbage redeemer (unread _)", "Accept", "Accept", c({(P, ""): 1}, [AUTH], red="B #ff"), ORIG + ":13"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
