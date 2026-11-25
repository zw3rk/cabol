# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-113-opshin-example-wrapped-token
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/wrapped_token.py
#   fetched blob sha: 03982c22297e10797c0ea21bf24816e24c92beed (origin: github; bytes fetched at the pinned commit)
#   source sha256: e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: token_policy_id/token_name/wrapping_factor relocate to
# deployment configuration; no hex literals fabricated (CLG-19.3).
# Battery SRC = repo.
# WIRE SHAPE (verified row-by-row against the fetched original wrapped_token.py):
# ENCODER (original shapes fixing tag/arity/field order):
#   datum: Empty(CONSTR_ID 0) = Constr 0 [] (wrapped_token.py:5-8); spent datum unread by the validator
#   redeemer: none declared (parameterized 3-virtual-param shape; unit fed, disclosed)
#   accept rule: (all_locked - all_unlocked) * wrapping_factor == all_minted
#     (wrapped_token.py:96-98), with per-output inline empty-bytes datum assert (:54-56)
# WIRE-DATUM: Constr 0 [] (Empty) | none on minting @ wrapped_token.py:5-8
# WIRE-REDEEMER: unit (no redeemer declared) @ wrapped_token.py:60-68
#   row 1: wrapped_token.py:96-98 (balanced unlock: source ACCEPT; artifact REJECT: disclosed)
#   row 2: wrapped_token.py:96-98 (unbalanced unlock: both REJECT)
#   row 3: wrapped_token.py:74-77,92-98 (balanced mint: source ACCEPT; artifact REJECT: disclosed)
#   row 4: wrapped_token.py:92-98 (mint over-issue: both REJECT)
#!/usr/bin/env python3
"""Battery CU-113-opshin-example-wrapped-token (RECORDED GAP).

Oracle: pinned examples/smart_contracts/wrapped_token.py @ 87081774
(fetched e65a8864... bytes). Unlocks and mints are valid iff locked minus
unlocked, scaled by wrapping_factor, equals minted, with each locked
output carrying an inline empty-bytes datum (wrapped_token.py:46-56,96-98).

The repo artifact is whole-policy reject-all. Pilot claims re-verified:
mint head, input/output enumeration and value reads EXIST now, but the
wrapping equation still needs multiply/subtract construction
(probe-cap-int-mul) and the mint leg needs byte-concat b"w"+token_name
(probe-cap-bytes-concat) plus output-datum asserts on unexposed datums --
so no honest leg can be added (equation-free shells authorize unbacked
unlocks/mints). Source-accept rows DISCLOSED.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-113-opshin-example-wrapped-token"
TAG = "cu113"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
SCRIPT = bytes.fromhex("11" * 28)
EMPTY = C.Constr(0, ())
UNIT_DATA = C.Constr(0, ())


def spend_ctx(inputs, outputs, datum=EMPTY):
    info = C.tx_info(tx_id=TXID, inputs=list(inputs), outputs=list(outputs))
    return C.script_context(info, UNIT_DATA, C.spending_script_info(TXID, 0, datum))


def mint_ctx(mint):
    info = C.tx_info(tx_id=TXID, mint=mint)
    return C.script_context(info, UNIT_DATA, C.minting_script_info(SCRIPT))


LOCKED = (C.tx_out(SCRIPT, 10_000_000),)
UNLOCKED_IN = (C.tx_in(TXID, 0, SCRIPT, 4_000_000),)
MINT6 = C.mint_value(SCRIPT, b"wMILK", 6)

cases = [
    ("balanced unlock (source ACCEPT; artifact REJECT: disclosed)", spend_ctx(UNLOCKED_IN, LOCKED), EMPTY, UNIT_DATA, "accept", "reject"),  # wrapped_token.py:96-98
    ("unbalanced unlock (both REJECT)", spend_ctx(UNLOCKED_IN, ()), EMPTY, UNIT_DATA, "reject", "reject"),  # wrapped_token.py:96-98
    ("balanced mint (source ACCEPT; artifact REJECT: disclosed)", mint_ctx(MINT6), None, UNIT_DATA, "accept", "reject"),  # wrapped_token.py:74-77,92-98
    ("mint over-issue (both REJECT)", mint_ctx(C.mint_value(SCRIPT, b"wMILK", 60)), None, UNIT_DATA, "reject", "reject"),  # wrapped_token.py:92-98
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
