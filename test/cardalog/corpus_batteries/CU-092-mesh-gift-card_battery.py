# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-092-mesh-gift-card):
#   unit: CU-092-mesh-gift-card
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak
#   fetched blob sha: 4089af17ce2a06450cbfe40ad0fe66e7c88f51dd (origin: github)
#   source sha256: 59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9
#     (== SOURCE.md cardalog pin and fetch.jsonl pin)
# DEPLOYMENT: gift policy id + gift token name bound from the sidecar
# CU-092-mesh-gift-card.params.json (deployment placeholders).
# SOURCE COPY: repo artifact (w3a open-world re-expression: Prolog clause over
# `:- param(gift_policy, policy_id)` / `:- param(gift_token_name, asset_name)`,
# count_all/3 over tx_mint/5 for the one-pair rule). Covers the `redeem` spend
# validator (:10-23) only; the `gift_card` mint validator (:30-50, Mint needs
# the pinned utxo + amount == 1, Burn needs amount == -1) is a second script of
# the source file and is NOT part of this artifact (one purpose per CardaLog
# entry); row 11 discloses it. Class: PARTIAL.
# WIRE SHAPE (verified row-by-row against the fetched original oneshot.ak):
# ENCODER (original type definitions fixing tag/arity/field order): spend(_d: Option<Data>, _r: Data) (oneshot.ak:11); else fail (oneshot.ak:20-22)
#   spend(_d: Option<Data>, _r: Data, _input: OutputReference, tx)
#   datum: Option<Data> (None = Constr 1 [], Some(x) = Constr 0 [x]), IGNORED
#   redeemer: raw Data, IGNORED
#   any other purpose: else(_) fail (oneshot.ak:20-22)
# WIRE-DATUM: Constr(tags=1;arity=0) @ oneshot.ak:11 | Constr(tags=0;arity=1) @ oneshot.ak:11 | Constr(tags=0;arity=0) @ oneshot.ak:13-17 | none @ oneshot.ak:11
#   (the source ignores the datum; the battery feeds unit (Constr 0/0) on
#   every row but row 3, which feeds an absent datum (None); every fed shape
#   decodes as Option<Data> so the datum never flips a verdict on either side)
# WIRE-REDEEMER: Constr(tags=0..1;arity=0) @ oneshot.ak:25-28 | int @ oneshot.ak:11
#   (one_shot ignores the raw Data redeemer: the battery feeds unit plus an int
#   row proving any Data value is ignored; row 11 feeds gift_card's Action Burn
#   = Constr 1 [], the second constructor of oneshot.ak:25-28)
#   row 1: oneshot.ak:13-17 (burn exactly (P, gift, -1): both ACCEPT;
#     also the original's own success_redeem test, :121-134)
#   row 2: oneshot.ak:15 (plus unrelated policy Q mint: both ACCEPT;
#     assets.tokens(policy_id) sees only P's pairs)
#   row 3: oneshot.ak:11 (exact burn, datum None, int redeemer: both ACCEPT)
#   row 4: oneshot.ak:13 (no mint: both REJECT, expect [Pair] on [])
#   row 5: oneshot.ak:17 (amount -2: both REJECT; original's own
#     fail_redeem_without_correct_mint_info, :151-163)
#   row 6: oneshot.ak:17 (amount +1: both REJECT)
#   row 7: oneshot.ak:17 (other name: both REJECT; original's own
#     fail_redeem_without_correct_name, :136-149)
#   row 8: oneshot.ak:13 (two P pairs: both REJECT, exactly one pair)
#   row 9: oneshot.ak:15 (only Q burns: both REJECT, tokens(P) is empty)
#   row 10: oneshot.ak:20-22 (minting purpose: both REJECT, else fail)
#   row 11: oneshot.ak:46 (gift_card Burn arm: source ACCEPT, redeem artifact rejects the minting purpose)
"""Battery CU-092-mesh-gift-card (PARTIAL: redeem spend leg exact; gift_card mint validator not expressed).

Oracle: pinned original oneshot.ak @ bb18f61. `redeem` spend leg: exactly
one (policy, gift-name, -1) mint entry, datum/redeemer ignored, anything
else rejects (rows 1-10 match the original). The source file holds a second
validator, `gift_card` (mint purpose, :30-50); a CardaLog module has one
entry with one purpose, so the artifact is the `redeem` script only.
Row 11 (gift_card Burn, orig accept, art reject) is the DISCLOSED difference:
the source accepts a burn under the gift_card mint validator, the artifact
(a spending script) rejects every minting-purpose context. That row is
fail-closed. dflt/-O1 agree.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
EXE = os.path.join(W := os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), "_build/install/default/bin/cardalog")
UNIT = "CU-092-mesh-gift-card"
TAG = "cu092"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(HERE, UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "orig-cache/CU-092-mesh-gift-card"

P = "cd" * 28
TNM = "67696674"
Q = "0f" * 28
SCRIPT = "ee" * 28
IN = [txin(OWN, 0, txout(SCRIPT, 5_000_000, script=True, datum="Constr 0 []"))]
OUT = [txout("52" * 28, 4_000_000)]


def c(mint, purpose=None, datum="Constr 0 []", red="Constr 0 []"):
    return (ctx(IN, OUT, mint=mint, redeemer=red, purpose=purpose or spend(datum=datum)), datum, red)


rows = [
  ("burn exactly (P, gift, -1)", "Accept", "Accept", c({(P, TNM): -1}), ORIG + ":13-17"),
  ("burn (P,gift,-1) + unrelated policy Q mint", "Accept", "Accept", c({(P, TNM): -1, (Q, "7a"): 5}), ORIG + ":15 tokens(policy_id) only"),
  ("burn exact, no datum, int redeemer", "Accept", "Accept", c({(P, TNM): -1}, datum=None, red="I 9"), ORIG + ":11 _d/_r ignored"),
  ("no mint at all", "Reject", "Reject", c({}), ORIG + ":13 expect [Pair] on []"),
  ("(P, gift, -2)", "Reject", "Reject", c({(P, TNM): -2}), ORIG + ":17 amount==-1"),
  ("(P, gift, +1)", "Reject", "Reject", c({(P, TNM): 1}), ORIG + ":17"),
  ("(P, other, -1)", "Reject", "Reject", c({(P, "6f74686572"): -1}), ORIG + ":17 name"),
  ("(P, gift, -1) + (P, x, -1)", "Reject", "Reject", c({(P, TNM): -1, (P, "78"): -1}), ORIG + ":13 exactly one pair"),
  ("only Q burns (Q, gift, -1)", "Reject", "Reject", c({(Q, TNM): -1}), ORIG + ":15 wrong policy"),
  ("minting purpose with correct burn", "Reject", "Reject", c({(P, TNM): -1}, purpose="Constr 0 [B #%s]" % SCRIPT), ORIG + ":20-22 else fail"),
  ("gift_card Burn redeemer, minting purpose, burn (P,gift,-1)", "Accept", "Reject", c({(P, TNM): -1}, purpose="Constr 0 [B #%s]" % P, red="Constr 1 []"), ORIG + ":46 Burn -> amount == -1 && asset_name == token_name"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
