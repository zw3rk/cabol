# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-182-marlowe-example-financial-swap
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml
#   fetched blob sha: 369cd9f80530fc5e9a4da169f975fd7414052253 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (Marlowe CLI test: no validator parameters; timeouts below are the
# source constants, swap-of-ada-for-ada.yaml).
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none on-chain in the source (CLI test over the Marlowe runtime; the clog
#     models awaiting_ada_deposit / awaiting_other_deposit. Fed unit, disclosed).
#   redeemer: none on-chain (fed unit, disclosed).
#   accept rule (ada leg): ADA-provider deposit of 30000000 before the stage-1 timeout
#     1929587625000 (swap-of-ada-for-ada.yaml Initialize/when); other leg: provider deposit
#     before the stage-2 timeout 1961123625000. Rewrite as CU-169 (<= timeout - 1, carriers
#     fail-closed).
# WIRE-DATUM: Constr:0:0 (unit stage stand-in; disclosed) @ swap-of-ada-for-ada.yaml:31-36
# WIRE-REDEEMER: Constr:0:0 (unit; disclosed) @ swap-of-ada-for-ada.yaml:31-36
#   row 1: swap-of-ada-for-ada.yaml Initialize (timely ADA deposit: ACCEPT)
#   row 2: swap-of-ada-for-ada.yaml (late ADA deposit: REJECT)
#   row 3: swap-of-ada-for-ada.yaml (timely other deposit: ACCEPT)
#   row 4: swap-of-ada-for-ada.yaml (late other deposit: REJECT)
#   row 5: swap-of-ada-for-ada.yaml (minting purpose: no entry -> both reject)
#!/usr/bin/env python3
"""Battery CU-182-marlowe-example-financial-swap (RECORDED-GAP: reject-all rewrite).

Oracle: pinned original swap-of-ada-for-ada.yaml @ 99f432d8 (fetched 01153ef6... bytes).
The CLI flow advances on timely deposits per stage. The shard-2 rewrite mirrors CU-169
(<= timeout - 1, phantom stage module dropped, carriers fail-closed), so it rejects
everything: rows 1 and 3 are DISCLOSED source ACCEPTs, rows 2, 4, 5 matched rejects. Battery
SRC is the batch-dir rewrite (reported). Dual-verdict rows.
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
UNIT_NAME = "CU-182-marlowe-example-financial-swap"
TAG = "cu182"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
VOID = C.Constr(0, ())
T1 = 1929587625000
T2 = 1961123625000
def ctx(lower, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)],
                     validity=C.interval_closed_from(lower))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, VOID)
    return C.script_context(info, VOID, si)


MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("timely ADA deposit (source ACCEPT; artifact REJECT: disclosed gap)", ctx(0), VOID, VOID, "accept", "reject"),  # swap-of-ada-for-ada.yaml: Initialize/when
    ("late ADA deposit (source REJECT; artifact REJECT)", ctx(T1 + 1), VOID, VOID, "reject", "reject"),  # swap-of-ada-for-ada.yaml: stage-1 timeout
    ("timely other deposit (source ACCEPT; artifact REJECT: disclosed gap)", ctx(0), VOID, VOID, "accept", "reject"),  # swap-of-ada-for-ada.yaml: stage-2 when
    ("late other deposit (source REJECT; artifact REJECT)", ctx(T2 + 1), VOID, VOID, "reject", "reject"),  # swap-of-ada-for-ada.yaml: stage-2 timeout
    ("minting purpose (no source entry; both REJECT)", ctx(0, purpose=MINT), VOID, VOID, "reject", "reject"),  # swap-of-ada-for-ada.yaml

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
