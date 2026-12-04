# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-084-transaction-level-minting
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/tx-level-minter.ak
#   fetched blob sha: 4d2a22ea00b9b96c7232719daae9d561999e121e (origin: github; bytes fetched at the pinned commit)
#   source sha256: b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (the library takes no deployment constants; mint_script_hash and
# mint_validator are parameters of the source functions, tx-level-minter.ak:24-40, with no
# fabricated literals here; the oracle instantiates the mint_validator callback as const-True,
# disclosed below).
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: unit (the spend-side gate is datum-agnostic; the entry signature takes no
#     datum position at all, tx-level-minter.ak:24-30)
#   redeemer: unit (the spend-side redeemer is ignored; the paired mint redeemer rides in the
#     transaction redeemers map at mint_redeemer_index, tx-level-minter.ak:33)
#   accept rule (spending use): redeemers map has mint_redeemer_index entry whose purpose
#     equals Mint(mint_script_hash) (:33-35) AND the injected mint_validator decides True over
#     that redeemer and the policy tokens (:37-39); minimal gate: non-empty policy token map
#     (validate_mint_minimal, :45-47). Oracle rows fix the callback to const-True (disclosed).
# WIRE-DATUM: Constr(tags=0;arity=0) @ tx-level-minter.ak:24-30
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ tx-level-minter.ak:33
#   row 1: tx-level-minter.ak:33-39 (paired mint+purpose present, callback True: source ACCEPT; artifact REJECT: disclosed under-accept, leg dropped)
#   row 2: tx-level-minter.ak:33 (no redeemer entry: expect fails -> REJECT; artifact REJECT, leg dropped)
#   row 3: tx-level-minter.ak:45-47 (empty policy token map -> REJECT; artifact REJECT, leg dropped)
#   row 4: tx-level-minter.ak:35 (purpose mismatch -> REJECT; artifact REJECT, leg dropped)
#   row 5: tx-level-minter.ak:31-35 (mint purpose consumed by the paired-mint leg, not a standalone gate -> both reject)
#!/usr/bin/env python3
"""Battery CU-084-transaction-level-minting (RECORDED-GAP REJECT-ALL
gapdemo: spend leg dropped; entry predicate has no clause, every row
rejects).

Oracle: pinned original lib/aiken-design-patterns/tx-level-minter.ak @ dab05940 (fetched
b586a84b... bytes). The spend-side gate validate_mint/5 (:24-40) requires the paired mint
redeemer entry with Mint purpose plus a True callback verdict; validate_mint_minimal/2 (:45-47)
requires a non-empty policy token map. The oracle instantiates the injected mint_validator
callback as const-True (disclosed): rows 1-3, 5 carry source verdicts under that instantiation.
The whole gate body is inexpressible (no locked-surface relation reads the tx-level redeemers
list, the mint field, or a higher-order callback: CLG-15), so the r31 expressible-subset
clause is dropped — validate_mint/1 has no clause and rejects every spending context
fail-closed (CLG-17(b)). Row 1 (source ACCEPT) is a disclosed under-accept; rows 2-5
(source REJECT) reject on both sides. Dual-verdict rows.
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT_NAME = "CU-084-transaction-level-minting"
TAG = "cu084"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

P = bytes([7]) * 28
TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
VOID = C.Constr(0, ())
MINTPURPOSE = C.Constr(0, (C.b(P),))
def rmap(*keys):
    return C.Map(pairs=tuple((k, VOID) for k in keys))
def ctx(mint=None, redeemers=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)],
                     signatories=[H], mint=mint, redeemers=redeemers)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, VOID)
    return C.script_context(info, VOID, si)


MINTING = C.minting_script_info(P)
cases = [
    ("paired mint+purpose (source ACCEPT under const-True callback; artifact REJECT: disclosed under-accept, leg dropped)", ctx(mint=C.mint_value(P, b"t", 3), redeemers=rmap(MINTPURPOSE)), VOID, VOID, "accept", "reject"),  # tx-level-minter.ak:33-39
    ("no redeemer entry (source REJECT; artifact REJECT, leg dropped)", ctx(mint=C.mint_value(P, b"t", 3), redeemers=C.Map(pairs=())), VOID, VOID, "reject", "reject"),  # tx-level-minter.ak:33
    ("empty policy tokens (source REJECT; artifact REJECT, leg dropped)", ctx(), VOID, VOID, "reject", "reject"),  # tx-level-minter.ak:45-47
    ("purpose mismatch (source REJECT; artifact REJECT, leg dropped)", ctx(mint=C.mint_value(P, b"t", 3), redeemers=rmap(C.Constr(0, (C.b(bytes([8]) * 28),)))), VOID, VOID, "reject", "reject"),  # tx-level-minter.ak:35
    ("minting purpose (source REJECT not-spend; artifact REJECT)", ctx(mint=C.mint_value(P, b"t", 3), redeemers=rmap(MINTPURPOSE), purpose=MINTING), VOID, VOID, "reject", "reject"),  # tx-level-minter.ak:18-19

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
