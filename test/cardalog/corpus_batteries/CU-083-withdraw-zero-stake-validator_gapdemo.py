# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-083-withdraw-zero-stake-validator
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/stake-validator.ak
#   fetched blob sha: fdc4a1e0a829da86988922143fe231966520454b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 964a8ce3a73e457fc600700a835ca71cbb02d2292e9f62a5354987a70f352b1a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (library unit; no validator parameters relocated; no sidecar).
# WIRE SHAPE (verified row-by-row against the fetched original stake-validator.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: library is datum-agnostic (plain helper fns, no validator of its own, :27-33); spent datum unconstrained
#   redeemer: paired withdraw redeemer at the index (stake-validator.ak:33-38): Constr 0 [index, ...]? payload unreadable on surface; tag-only rows (example consumer passes ExampleSpendRedeemer, sibling file)
#   validator core: validate_withdraw/4 (:27-39): redeemer pair at withdraw_redeemer_index (utils.ak:18-26),
#     Withdraw(Script(hash)) purpose equality (:57, utils.ak:24), callback applied (:38)
#   accept rule: the gates accept only with the Withdraw-purpose coupling at the given index for the
#     given staking hash (:33/:57/:61) -- a bare spending context is REJECTED by every gate
# WIRE-DATUM: none (absent); Constr(tags=0;arity=0) (unit datum) @ stake-validator.ak:27-33
# WIRE-REDEEMER: Constr(tags=0;arity=0); Constr(tags=5;arity=0) @ stake-validator.ak:33-38
#   row 1: stake-validator.ak:33/:57 (bare spending, tag 0: gates REJECT for missing coupling, artifact ACCEPT -> disclosed)
#   row 2: stake-validator.ak:33/:57 (bare spending, tag 5: gates REJECT, artifact ACCEPT -> disclosed)
#   row 3: stake-validator.ak:33/:57 (bare spending with Just datum: gates REJECT, artifact ACCEPT -> disclosed)
#   row 4: stake-validator.ak:27-39 (rewarding purpose: spending-delegation surface only, no withdrawal entry: both REJECT)
#   row 5: stake-validator.ak:45-64 (minting purpose: spending-side gate only, no minting validator: both REJECT)
#   row 6: stake-validator.ak:69-77 (voting purpose: spending-delegation surface only, no entry: both REJECT)
#!/usr/bin/env python3
"""Battery CU-083-withdraw-zero-stake-validator (RECORDED-GAP: spending widening disclosed).

Oracle: pinned original lib/aiken-design-patterns/stake-validator.ak
@ dab0594 (fetched 2886 bytes, blob fdc1a0e0...). The source is a
design-pattern LIBRARY with three helpers (validate_withdraw/4 :27-39,
validate_withdraw_with_amount/6 :44-64, validate_withdraw_minimal/3
:69-77); it defines no acceptance relation of its own. Each gate
additionally requires the transaction redeemer pair at
withdraw_redeemer_index (utils.ak:18-26, :33), the
Withdraw(Script(withdraw_script_hash)) purpose equality (:57,
utils.ak:24), and the delegated callback verdict -- so a bare spending
context is rejected by every gate.

The artifact exports the spending half only (the documented primary use):
it accepts every well-formed spending-purpose context and rejects every
other purpose. Rows 1-3 are DISCLOSED widening (orig reject, artifact
accept on original-shaped spending data); rows 4-6 are matched rejects --
hence RECORDED-GAP, not PARTIAL. No rewrite with existing locked features
closes the gap (no redeemers-map, withdrawals-field, or callback relation
is attested; reference scan of the locked library predicate list).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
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
UNIT = "CU-083-withdraw-zero-stake-validator"
TAG = "cu083"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
S1 = bytes.fromhex("11" * 28)
NOTHING = C.nothing()
UNIT_DATA = C.Constr(0, ())
R0 = C.Constr(0, ())
R5 = C.Constr(5, ())


def spend(datum, redeemer):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)], signatories=[S1])
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


cases = [
    ("bare spending tag-0 (gates REJECT coupling: disclosed)", spend(None, R0), None, R0, "reject", "accept"),  # stake-validator.ak:33/:57
    ("bare spending tag-5 (gates REJECT coupling: disclosed)", spend(None, R5), None, R5, "reject", "accept"),  # stake-validator.ak:33/:57
    ("bare spending Just datum (gates REJECT coupling: disclosed)", spend(UNIT_DATA, R0), UNIT_DATA, R0, "reject", "accept"),  # stake-validator.ak:33/:57
    ("rewarding purpose (no library entry: both REJECT)", C.script_context(C.tx_info(signatories=[S1]), R0, C.rewarding_script_info()), None, R0, "reject", "reject"),  # stake-validator.ak:19-20
    ("minting purpose (no minting validator: both REJECT)", C.script_context(C.tx_info(signatories=[S1]), R0, C.minting_script_info(bytes([5]) * 28)), None, R0, "reject", "reject"),  # stake-validator.ak:19
    ("voting purpose (no entry: both REJECT)", C.script_context(C.tx_info(signatories=[S1]), R0, C.voting_script_info()), None, R0, "reject", "reject"),  # stake-validator.ak:19
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
