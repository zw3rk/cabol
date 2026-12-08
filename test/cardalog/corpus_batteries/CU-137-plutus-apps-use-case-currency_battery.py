# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified orig-cache entry CU-137-plutus-apps-use-case-currency):
#   unit: CU-137-plutus-apps-use-case-currency
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Currency.hs
#   fetched blob sha: ae909b0d70599994b98d80930695499a381e43af (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8583f2176221615bb54b33b6a437fd87150385b6fa8d0db8da41c893e11c3d28 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: curRefTransactionOutput = (txid 0x11*32, index 0) and ONE token
# (curAmounts = {"TOK" -> 100}, the SimpleMPS shape of mintCurrency) bound from
# the sidecar CU-137-plutus-apps-use-case-currency.params.json (deployment
# placeholders; the original lifts any Map TokenName Integer).
# SOURCE COPY: repo artifact (open-world re-expression: minting_script entry;
# C0 = exactly one tx_mint/5 entry, own policy + deployed token + amount;
# C1 = tx_input/4 at the pinned output reference; redeemer not read).
# WIRE SHAPE (verified row-by-row against the fetched original Currency.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   checkPolicy :: OneShotCurrency -> () -> V2.ScriptContext -> Bool @ Currency.hs:86
#   redeemer: () = Constr 0 [] (ignored, the second checkPolicy argument is `_`) @ Currency.hs:86-87
#   datum: none (a minting policy receives no datum) @ Currency.hs:86
#   OneShotCurrency{curRefTransactionOutput :: (TxId, Integer), curAmounts :: Map TokenName Integer} @ Currency.hs:60-67
#   validator core (Currency.hs:86-107): mintOK @ Currency.hs:97-99, txOutputSpent @ Currency.hs:103-105, both @ Currency.hs:107
# WIRE-DATUM: none @ Currency.hs:86
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Currency.hs:86-87
#   row 1: Currency.hs:92-107 (mint exactly (P, TOK, 100), designated input spent: both ACCEPT)
#   row 2: Currency.hs:92-99 (amount 99: both REJECT, C0 expected == minted)
#   row 3: Currency.hs:92-99 (amount 101: both REJECT)
#   row 4: Currency.hs:92-99 (wrong token name: both REJECT)
#   row 5: Currency.hs:92-99 (extra token of the own policy: both REJECT, exact value equality)
#   row 6: Currency.hs:92-99 (extra foreign-policy token: both REJECT, exact value equality)
#   row 7: Currency.hs:92-99 (token minted under a foreign policy only: both REJECT)
#   row 8: Currency.hs:92-99 (empty mint: both REJECT)
#   row 9: Currency.hs:103-105 (designated output not spent: both REJECT, C1)
#   row 10: Currency.hs:103-105 (right txid at the wrong index: both REJECT, C1)
#   row 11: Currency.hs:103-105 (designated outref only as a reference input: both REJECT, spendsOutput reads inputs only)
#   row 12: Currency.hs:103-107 (designated input among other inputs: both ACCEPT)
#   row 13: Currency.hs:109-113 (spending purpose, not a minting policy: both REJECT)
#!/usr/bin/env python3
"""Battery CU-137-plutus-apps-use-case-currency (FAITHFUL).

Oracle: pinned original plutus-use-cases/src/Plutus/Contracts/Currency.hs @
dbafa0ff (fetched 8583f217... bytes, blob ae909b0d...). checkPolicy accepts iff
the minted value EQUALS the singleton currency value at the own symbol
(:92-99, expected :73-77) AND the transaction spends the designated
(txid, index) output (:103-105). The artifact is instantiated at one token.
Dual-verdict rows (name, orig, art, fed, cite).
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
EXE = os.path.join(W := os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), "_build/install/default/bin/cardalog")
UNIT = "CU-137-plutus-apps-use-case-currency"
TAG = "cu137"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(HERE, UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "Currency.hs"

PIN = "11" * 32
P = "cd" * 28
Q = "0f" * 28
TOK = "544f4b"
OTHER_TOK = "4f544852"
WALLET = "52" * 28
UNIT_RED = "Constr 0 []"
MINT_P = "Constr 0 [B #%s]" % P

PIN_IN = txin(PIN, 0, txout(WALLET, 5_000_000))
OTHER_IN = txin(OTHER, 3, txout(WALLET, 2_000_000))
WRONG_IDX_IN = txin(PIN, 1, txout(WALLET, 5_000_000))
OUT = [txout(WALLET, 4_000_000, {(P, TOK): 100})]


def c(mint, inputs=None, purpose=MINT_P, red=UNIT_RED, ref_inputs=()):
    ins = inputs if inputs is not None else [PIN_IN]
    return (ctxv(inputs=ins, outputs=OUT, mint=mint, redeemer=red, purpose=purpose, ref_inputs=ref_inputs), None, red)


rows = [
  ("mint exactly (P, TOK, 100), designated input spent", "accept", "accept", c({(P, TOK): 100}), ORIG + ":92-107"),
  ("amount 99", "reject", "reject", c({(P, TOK): 99}), ORIG + ":92-99"),
  ("amount 101", "reject", "reject", c({(P, TOK): 101}), ORIG + ":92-99"),
  ("wrong token name", "reject", "reject", c({(P, OTHER_TOK): 100}), ORIG + ":92-99"),
  ("extra own-policy token", "reject", "reject", c({(P, TOK): 100, (P, OTHER_TOK): 1}), ORIG + ":92-99"),
  ("extra foreign-policy token", "reject", "reject", c({(P, TOK): 100, (Q, TOK): 1}), ORIG + ":92-99"),
  ("token minted under a foreign policy only", "reject", "reject", c({(Q, TOK): 100}), ORIG + ":92-99"),
  ("empty mint", "reject", "reject", c({}), ORIG + ":92-99"),
  ("designated output not spent", "reject", "reject", c({(P, TOK): 100}, inputs=[OTHER_IN]), ORIG + ":103-105"),
  ("right txid at wrong index", "reject", "reject", c({(P, TOK): 100}, inputs=[WRONG_IDX_IN]), ORIG + ":103-105"),
  ("designated outref only as reference input", "reject", "reject", c({(P, TOK): 100}, inputs=[OTHER_IN], ref_inputs=[PIN_IN]), ORIG + ":103-105"),
  ("designated input among other inputs", "accept", "accept", c({(P, TOK): 100}, inputs=[OTHER_IN, PIN_IN]), ORIG + ":103-107"),
  ("spending purpose", "reject", "reject", c({(P, TOK): 100}, purpose=spend()), ORIG + ":109-113"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, rows, arts))
