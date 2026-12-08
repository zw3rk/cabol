# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-092-mesh-gift-card):
#   unit: CU-092-mesh-gift-card
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak
#   fetched blob sha: 4089af17ce2a06450cbfe40ad0fe66e7c88f51dd (origin: github)
#   source sha256: 59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9
#     (== SOURCE.md cardalog pin and fetch.jsonl pin)
# DEPLOYMENT: gift policy id + gift token name + pinned utxo_ref
# (txid + index) bound from the sidecar CU-092-mesh-gift-card.params.json
# (deployment placeholders).
# SOURCE COPY: repo artifact (open-world re-expression: one entry predicate
# with a spending clause for the `redeem` validator (:10-23) and a minting
# clause for the `gift_card` validator (:30-50), over
# `:- param(gift_policy, policy_id)` / `:- param(gift_token_name, asset_name)`
# plus the pinned utxo_ref params, count_all/3 over tx_mint/5 for the
# one-pair rule, strict gift_action cast (Mint Constr 0 / Burn Constr 1),
# pinned-input location via tx_input/3 + in_out_ref_txid/2 + in_out_ref_idx/2).
# Class: FAITHFUL.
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
#   row 10: oneshot.ak:35-38 (minting purpose under a foreign policy: both REJECT, expect [Pair] on empty)
#   row 11: oneshot.ak:25-28,46 (gift_card Burn arm: both ACCEPT)
#   row 12: oneshot.ak:25-28,40-44 (gift_card Mint arm, pinned utxo spent: both ACCEPT)
#   row 13: oneshot.ak:40-41 (Mint, pinned utxo not spent: both REJECT)
#   row 14: oneshot.ak:43 (Mint, amount -1: both REJECT)
#   row 15: oneshot.ak:43 (Mint, wrong name: both REJECT)
#   row 16: oneshot.ak:35-38 (Mint, two pairs under the own policy: both REJECT)
#   row 17: oneshot.ak:46 (Burn, amount +1: both REJECT)
#   row 18: oneshot.ak:46 (Burn, wrong name: both REJECT)
#   row 19: oneshot.ak:40-41 (Mint, pinned txid spent at the wrong index: both REJECT)
"""Battery CU-092-mesh-gift-card (FAITHFUL: 19/19 match).

Oracle: pinned original oneshot.ak @ bb18f61. `redeem` spend leg: exactly
one (policy, gift-name, -1) mint entry, datum/redeemer ignored, anything
else rejects (rows 1-10 match the original). `gift_card` mint leg: exactly
one pair under the own policy with the deployed name; Mint (Constr 0)
additionally requires amount == 1 and the pinned utxo_ref spent, Burn
(Constr 1) requires amount == -1 (rows 11-19 match the original).
dflt/-O1 agree. Zero over-accepts.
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


def c(mint, purpose=None, datum="Constr 0 []", red="Constr 0 []", inputs=None):
    return (ctx(inputs if inputs is not None else IN, OUT, mint=mint, redeemer=red, purpose=purpose or spend(datum=datum)), datum, red)


MINT_P = "Constr 0 [B #%s]" % P
MINT = "Constr 0 []"
BURN = "Constr 1 []"
NOPIN = [txin(OTHER, 9, txout(SCRIPT, 5_000_000, script=True, datum="Constr 0 []"))]
WRONGIDX = [txin(OWN, 1, txout(SCRIPT, 5_000_000, script=True, datum="Constr 0 []"))]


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
  ("minting purpose under foreign policy with correct burn", "Reject", "Reject", c({(P, TNM): -1}, purpose="Constr 0 [B #%s]" % SCRIPT), ORIG + ":35-38 expect [Pair] on empty"),
  ("gift_card Burn (P,gift,-1)", "Accept", "Accept", c({(P, TNM): -1}, purpose=MINT_P, red=BURN), ORIG + ":25-28,46 Burn -> amount == -1 && asset_name == token_name"),
  ("gift_card Mint, pinned utxo spent, (P,gift,+1)", "Accept", "Accept", c({(P, TNM): 1}, purpose=MINT_P, red=MINT), ORIG + ":25-28,40-44"),
  ("gift_card Mint, pinned utxo not spent", "Reject", "Reject", c({(P, TNM): 1}, purpose=MINT_P, red=MINT, inputs=NOPIN), ORIG + ":40-41 expect Some on None"),
  ("gift_card Mint, amount -1", "Reject", "Reject", c({(P, TNM): -1}, purpose=MINT_P, red=MINT), ORIG + ":43 amount == 1"),
  ("gift_card Mint, wrong name", "Reject", "Reject", c({(P, "6f74686572"): 1}, purpose=MINT_P, red=MINT), ORIG + ":43 asset_name == token_name"),
  ("gift_card Mint, two pairs under own policy", "Reject", "Reject", c({(P, TNM): 1, (P, "78"): 1}, purpose=MINT_P, red=MINT), ORIG + ":35-38 exactly one pair"),
  ("gift_card Burn, amount +1", "Reject", "Reject", c({(P, TNM): 1}, purpose=MINT_P, red=BURN), ORIG + ":46 amount == -1"),
  ("gift_card Burn, wrong name", "Reject", "Reject", c({(P, "6f74686572"): -1}, purpose=MINT_P, red=BURN), ORIG + ":46 asset_name == token_name"),
  ("gift_card Mint, pinned txid at wrong index", "Reject", "Reject", c({(P, TNM): 1}, purpose=MINT_P, red=MINT, inputs=WRONGIDX), ORIG + ":40-41 output_reference =="),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
