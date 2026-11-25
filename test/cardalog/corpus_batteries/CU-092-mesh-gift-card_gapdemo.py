# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-092-mesh-gift-card
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak
#   fetched blob sha: 4089af17ce2a06450cbfe40ad0fe66e7c88f51dd (origin: github; bytes fetched at the pinned commit)
#   source sha256: 59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none carried (token_name/policy_id/utxo_ref are Aiken script
# parameters with no locked-surface spelling: token bytes and the policy hash
# feed only the unexpressible mint-token-map checks, and utxo_ref feeds only
# the gift_card Mint one-shot input scan with no inputs relation, so no
# constant is fabricated and no sidecar is enrolled). The battery pins
# token_name = "hello world" and a 28-byte policy id, the exact values the
# source mocktail tests deploy (oneshot.ak:75,121-127).
# WIRE SHAPE (verified row-by-row against the fetched original oneshot.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, ignored (_d, oneshot.ak:11); Nothing or Just(any)
#   redeemer: Data, ignored (_r, oneshot.ak:11); unit shape stands in
#   validator core: redeem(token_name, policy_id) spend (oneshot.ak:10-23)
#   accept rule: exactly one (asset_name, amount) pair under policy_id in the
#   tx mint field with amount == -1 and asset_name == token_name
#   (oneshot.ak:13-17); paired gift_card Mint arm additionally consumes the
#   pinned utxo_ref (oneshot.ak:39-40); else fail (oneshot.ak:20-22,47-49)
# WIRE-DATUM: Constr(tags=1;arity=0) (Nothing) @ oneshot.ak:11; Constr(tags=0;arity=1) (Just unit) @ oneshot.ak:11
# WIRE-REDEEMER: Constr(tags=0;arity=0) (unit Data) @ oneshot.ak:11
#   row 1: oneshot.ak:13-17 (exact burn pair -1 with pinned name: source ACCEPT)
#   row 2: oneshot.ak:13-17 (empty mint, no pair: source REJECT, artifact ACCEPT -> disclosed)
#   row 3: oneshot.ak:11 (Just datum ignored by source yet burn absent: source REJECT, artifact ACCEPT -> disclosed)
#   row 4: oneshot.ak:151-163 (burn amount -2: source REJECT, artifact ACCEPT -> disclosed)
#   row 5: oneshot.ak:136-149 (wrong asset name: source REJECT, artifact ACCEPT -> disclosed)
#   row 6: oneshot.ak:20-22 (minting purpose reaches no spend arm: both REJECT)
#   row 7: oneshot.ak:47-49 (certifying purpose reaches no arm: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-092-mesh-gift-card (RECORDED GAP: ACCEPT-MORE).

Oracle: pinned original
packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak
@ bb18f613 (fetched 4644 bytes, sha256 59abdd35..., blob 4089af17...). The
redeem spend validator (oneshot.ak:10-23) ignores its datum and redeemer
(oneshot.ak:11) and accepts only when the tx mint field holds exactly one
(asset_name, amount) pair under policy_id with amount == -1 and
asset_name == token_name (oneshot.ak:13-17); the paired gift_card Mint arm
additionally requires consuming the pinned utxo_ref (oneshot.ak:39-40).
The artifact states only the spending endpoint head
script_context(_, _, spending_script(_, _)) with datum polymorphic, so it
accepts every spending-purpose context with none of the source's
burn-amount guarantee -- rows 2-5 are DISCLOSED widenings (orig reject,
artifact accept on original-shaped data). Rows 1 (exact burn) is the
matched accept; rows 6-7 (non-spending purposes) are matched rejects via
head-match failure. The mint endpoint is absent (fail-closed), so the
pinned-utxo leg stays a disclosed gap with no accept-more there. No
rewrite with existing locked features exists: the mint map, the token-map
projection, and the input scan have no locked-surface spelling.
Dual-verdict rows (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-092-mesh-gift-card"
TAG = "cu092"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
H = bytes([7]) * 28
POLICY = bytes([3]) * 28
TOKEN = b"hello world"
WRONG_NAME = b"goodbye"
NOTHING = C.nothing()
UNIT_DATA = C.Constr(0, ())
JUST_UNIT = C.just(UNIT_DATA)
UNIT_REDEEMER = C.Constr(0, ())

BURN_OK = C.mint_value(POLICY, TOKEN, -1)
BURN_WRONG_AMOUNT = C.mint_value(POLICY, TOKEN, -2)
BURN_WRONG_NAME = C.mint_value(POLICY, WRONG_NAME, -1)

MINTING = C.minting_script_info(bytes([5]) * 28)
CERTIFYING = C.certifying_script_info()


def spend_ctx(datum_obj, mint=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)],
                     mint=mint)
    si = C.spending_script_info(TXID, 0, None if datum_obj is NOTHING else datum_obj.fields[0])
    return C.script_context(info, UNIT_REDEEMER, si)


cases = [
    ("exact burn -1 pinned name (source ACCEPT)", spend_ctx(NOTHING, BURN_OK), NOTHING, UNIT_REDEEMER, "accept", "accept"),  # oneshot.ak:13-17
    ("empty mint no pair (source REJECT; artifact ACCEPT: disclosed)", spend_ctx(NOTHING, None), NOTHING, UNIT_REDEEMER, "reject", "accept"),  # oneshot.ak:13-17
    ("Just datum ignored yet burn absent (source REJECT; artifact ACCEPT: disclosed)", spend_ctx(JUST_UNIT, None), JUST_UNIT, UNIT_REDEEMER, "reject", "accept"),  # oneshot.ak:11
    ("burn amount -2 (source REJECT; artifact ACCEPT: disclosed)", spend_ctx(NOTHING, BURN_WRONG_AMOUNT), NOTHING, UNIT_REDEEMER, "reject", "accept"),  # oneshot.ak:151-163
    ("wrong asset name (source REJECT; artifact ACCEPT: disclosed)", spend_ctx(NOTHING, BURN_WRONG_NAME), NOTHING, UNIT_REDEEMER, "reject", "accept"),  # oneshot.ak:136-149
    ("minting purpose (source REJECT not-spending)", spend_ctx(NOTHING, BURN_OK), NOTHING, UNIT_REDEEMER, "reject", "reject"),  # oneshot.ak:20-22
    ("certifying purpose (source REJECT not-spending)", spend_ctx(NOTHING, BURN_OK), NOTHING, UNIT_REDEEMER, "reject", "reject"),  # oneshot.ak:47-49
]

# Rows 6-7 must carry non-spending purposes; rebuild those two contexts.
cases[5] = (cases[5][0], C.script_context(
    C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], mint=BURN_OK),
    UNIT_REDEEMER, MINTING), NOTHING, UNIT_REDEEMER, "reject", "reject")  # oneshot.ak:20-22
cases[6] = (cases[6][0], C.script_context(
    C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], mint=BURN_OK),
    UNIT_REDEEMER, CERTIFYING), NOTHING, UNIT_REDEEMER, "reject", "reject")  # oneshot.ak:47-49

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
