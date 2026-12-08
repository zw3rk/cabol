# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-092-mesh-gift-card
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak
#   fetched blob sha: 4089af17ce2a06450cbfe40ad0fe66e7c88f51dd (origin: github; == ledger original.blob_sha)
#   source sha256: 59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against oneshot.ak; one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the spend handler takes _d: Option<Data> and never reads it, oneshot.ak:11)
#   redeemer: oneshot.ak:25-28 KIND Action = Mint (Constr 0) | Burn (Constr 1) for the mint handler; the spend handler takes _r: Data and never reads it (oneshot.ak:11)
# WIRE-DATUM: none|Constr(tags=0;arity=0) @ oneshot.ak:11
# WIRE-REDEEMER: Constr(tags=0|1;arity=0)|Constr(tags=2;arity=0)|int @ oneshot.ak:11-28
#   row 1: oneshot.ak:11-18
#   row 2: oneshot.ak:11
#   row 3: oneshot.ak:11
#   row 4: oneshot.ak:17
#   row 5: oneshot.ak:13-17
#   row 6: oneshot.ak:13-15
#   row 7: oneshot.ak:13-15
#   row 8: oneshot.ak:20-22
#   row 9: oneshot.ak:40-43
#   row 10: oneshot.ak:40
#   row 11: oneshot.ak:35-38
#   row 12: oneshot.ak:35-38
#   row 13: oneshot.ak:35-38
#   row 14: oneshot.ak:44-46
#   row 15: oneshot.ak:46
#   row 16: oneshot.ak:25-28
#   row 17: oneshot.ak:48-50
#!/usr/bin/env python3
"""Battery CU-092 gift-card (Wave 3d-2 open-world re-expression, FAITHFUL).

Oracle: pinned validators/oneshot.ak @ bb18f613. `redeem` (spend,
:10-23) burns exactly one (token_name, -1) pair under the gift policy
(:13-17) and ignores the datum and redeemer (:11); `gift_card` (mint,
:25-50) demands the same single pair (:35-38) and dispatches on the
Action redeemer: Mint additionally spends the pinned utxo_ref (:40)
with amount == 1 (:41-43), Burn needs amount == -1 (:46). Any other
purpose fails (else fail, :20-22, :48-50).

The artifact (open-world AdaBasic MULTI validator) hosts CASE SPENDING
(redeem) and CASE MINTING (gift_card); the deployment values token_name,
policy_id and utxo_ref ride as typed PARAMETERs from the --params
sidecar (SUB-PARAM-1). The mint Action strict-casts to the CHOICE
Mint/Burn (a Constr 2 redeemer fails on both sides, like the source
typed decode).

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1.
"""
import json as _json
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-092-mesh-gift-card"
TAG = "cu092"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes.fromhex("cc" * 32)
ANCHOR_TXID = bytes.fromhex("aa" * 32)
POL = bytes([0x05]) * 28
NAME = b"hello world"
WRONG_NAME = b"goodbye"
R0 = C.Constr(0, ())
R1 = C.Constr(1, ())
R2 = C.Constr(2, ())
RI = C.i(7)
MINT = C.minting_script_info(POL)


def burn_pair(qty=-1, name=NAME, policy=POL):
    return C.mint_value(policy, name, qty)


def two_pair_mint(qty=1, name=NAME):
    inner = C.Map(((C.b(name), C.i(qty)), (C.b(WRONG_NAME), C.i(qty))))
    return C.Map((((C.b(POL), inner)),))


def sctx(mint, datum=None, redeemer=R0):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes.fromhex("11" * 28), 5_000_000)],
                     mint=mint)
    si = C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


def mctx(mint, inputs, redeemer):
    info = C.tx_info(inputs=list(inputs), mint=mint)
    return C.script_context(info, redeemer, MINT)


_anchor = [C.tx_in(ANCHOR_TXID, 0, bytes.fromhex("11" * 28), 5_000_000)]
_other = [C.tx_in(TXID, 0, bytes.fromhex("11" * 28), 5_000_000)]

_sidecar = os.path.join(ART, "cu092.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"GiftName": NAME.hex(), "GiftPolicy": POL.hex(),
                "UtxoTxId": ANCHOR_TXID.hex(), "UtxoIdx": 0}, _f)

cases = [
    ("spend burn pair, datum-less", sctx(burn_pair()), None, R0, "accept", "accept"),  # oneshot.ak:11-18 single burn pair, datum ignored
    ("spend burn pair, datum present", sctx(burn_pair(), datum=R0), R0, R0, "accept", "accept"),  # oneshot.ak:11 Option<Data> ignored
    ("spend burn pair, int redeemer", sctx(burn_pair(), redeemer=RI), None, RI, "accept", "accept"),  # oneshot.ak:11 Data redeemer ignored
    ("spend wrong name", sctx(burn_pair(name=WRONG_NAME)), None, R0, "reject", "reject"),  # oneshot.ak:17 asset_name must be token_name
    ("spend qty -2", sctx(burn_pair(qty=-2)), None, R0, "reject", "reject"),  # oneshot.ak:13-17 amount must be -1
    ("spend two pairs", sctx(two_pair_mint(qty=-1)), None, R0, "reject", "reject"),  # oneshot.ak:13-15 expect [single] fails on two pairs
    ("spend empty mint", sctx(C.empty_map()), None, R0, "reject", "reject"),  # oneshot.ak:13-15 expect [single] fails on empty mint
    ("rewarding purpose, burn pair", C.script_context(C.tx_info(inputs=[C.tx_in(TXID, 0, bytes.fromhex("11" * 28), 5_000_000)], mint=burn_pair()), R0, C.rewarding_script_info()), None, R0, "reject", "reject"),  # oneshot.ak:20-22 else fail on other purposes
    ("mint Mint, anchor spent", mctx(burn_pair(qty=1), _anchor, R0), None, R0, "accept", "accept"),  # oneshot.ak:40-43 anchor found and amount 1
    ("mint Mint, anchor unspent", mctx(burn_pair(qty=1), _other, R0), None, R0, "reject", "reject"),  # oneshot.ak:40 list.find misses, expect fails
    ("mint Mint, wrong name", mctx(C.mint_value(POL, WRONG_NAME, 1), _anchor, R0), None, R0, "reject", "reject"),  # oneshot.ak:35-38 name must be token_name
    ("mint Mint, qty two", mctx(burn_pair(qty=2), _anchor, R0), None, R0, "reject", "reject"),  # oneshot.ak:35-38 single pair with amount 2 fails the Mint == 1
    ("mint Mint, two pairs", mctx(two_pair_mint(qty=1), _anchor, R0), None, R0, "reject", "reject"),  # oneshot.ak:35-38 expect [single] fails on two pairs
    ("mint Burn, no anchor needed", mctx(burn_pair(), _other, R1), None, R1, "accept", "accept"),  # oneshot.ak:44-46 Burn needs only amount -1 and the name
    ("mint Burn, qty plus one", mctx(burn_pair(qty=1), _other, R1), None, R1, "reject", "reject"),  # oneshot.ak:46 +1 is not -1
    ("mint Constr-2 redeemer", mctx(burn_pair(), _other, R2), None, R2, "reject", "reject"),  # oneshot.ak:25-28 typed Action decode rejects tag 2
    ("mint rewarding purpose", C.script_context(C.tx_info(inputs=_anchor, mint=burn_pair(qty=1)), R0, C.rewarding_script_info()), None, R0, "reject", "reject"),  # oneshot.ak:48-50 else fail on other purposes
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
