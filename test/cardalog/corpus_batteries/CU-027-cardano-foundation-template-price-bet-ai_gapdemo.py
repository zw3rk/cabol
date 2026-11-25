# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-027-cardano-foundation-template-price-bet-ai
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : pricebet/onchain/aiken/validators/bet.ak
#   fetched blob sha: bffb8523287ec1fa17ec305aa52d244b9b0cbff0 (origin: github; bytes fetched at the pinned commit)
#   source sha256: f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params; bet.ak thin entry over lib/price_bet.ak).
# Battery SRC = batch copy (rewrite-CU-027-...clog, reported): locked-surface
# port with the expressible Timeout fence real and the owner-signer conjunct
# fail-closed (probe-cap-datum-pkh).
# WIRE SHAPE (verified row-by-row against the fetched originals):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PriceBetDatum{owner, player: Option<VKH>, oracle_vkh, target_rate, deadline, bet_amount}
#     = Constr 0 [bytes, Option, bytes, int, int, int] (price_bet.ak: PriceBetDatum decl; None = Constr 1 [])
#   redeemer: PriceBetRedeemer{Join, Win, Timeout} = Constr 0/1/2 [] (price_bet.ak)
#   accept rules: Join (price_bet.ak Join arm), Win (Win arm: price>=target + oracle-valid + payout + upper<=deadline),
#     Timeout (Timeout arm: lower>deadline + owner signs + owner payout) @ price_bet.ak:142-168
# WIRE-DATUM: Constr 0 [bytes28, Constr 1 [], bytes28, int, int, int] @ price_bet.ak PriceBetDatum
# WIRE-REDEEMER: Constr 0 [] | Constr 1 [] | Constr 2 [] @ price_bet.ak PriceBetRedeemer
#   row 1: price_bet.ak Timeout arm (owner reclaim past deadline: source ACCEPT; artifact REJECT: disclosed)
#   row 2: Timeout arm (nobody signs: both REJECT)
#   row 3: price_bet.ak Join arm (matched join: source ACCEPT; artifact REJECT: disclosed)
#   row 4: price_bet.ak Win arm (price clears target: source ACCEPT; artifact REJECT: disclosed)
#   row 5: bet.ak (minting purpose: not this spending script; both REJECT)
#!/usr/bin/env python3
"""Battery CU-027-cardano-foundation-template-price-bet-ai (RECORDED GAP).

Oracle: pinned validators/bet.ak + lib/price_bet.ak @ cbc86fc5 (fetched
f51c8a73... bytes). Join matches the owner's stake before the deadline
(Join arm); Win pays the player when the oracle price clears the target
with a fresh oracle and a pre-deadline upper bound (Win arm); Timeout lets
the owner reclaim once the lower bound passes the deadline (Timeout arm,
price_bet.ak:142-168).

The batch rewrite keeps the Timeout fence real (positional datum read) but
fail-closed on the datum-sourced owner key (probe-cap-datum-pkh, E3010);
Join/Win have no clause. All source-accept rows are DISCLOSED.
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
UNIT = "CU-027-cardano-foundation-template-price-bet-ai"
TAG = "cu027"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("11" * 28)
ORACLE = bytes.fromhex("22" * 28)
TXID = bytes.fromhex("aa" * 32)
DEADLINE = 1000
NONE = C.Constr(1, ())
DATUM = C.Constr(0, (C.b(OWNER), NONE, C.b(ORACLE), C.i(50), C.i(DEADLINE), C.i(100)))
JOIN = C.Constr(0, ())
WIN = C.Constr(1, ())
TIMEOUT = C.Constr(2, ())


def ctx(signers, lower, datum=DATUM, redeemer=TIMEOUT, purpose=None):
    info = C.tx_info(signatories=list(signers), tx_id=TXID,
                     validity=C.interval_closed_from(lower))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("Timeout owner reclaim past deadline (source ACCEPT; artifact REJECT: disclosed)", ctx([OWNER], DEADLINE + 1), DATUM, TIMEOUT, "accept", "reject"),  # price_bet.ak Timeout arm
    ("Timeout nobody signs (both REJECT)", ctx([], DEADLINE + 1), DATUM, TIMEOUT, "reject", "reject"),  # price_bet.ak Timeout arm
    ("Join matched stake (source ACCEPT; artifact REJECT: disclosed)", ctx([bytes.fromhex("33" * 28)], 0, redeemer=JOIN), DATUM, JOIN, "accept", "reject"),  # price_bet.ak Join arm
    ("Win price clears target (source ACCEPT; artifact REJECT: disclosed)", ctx([bytes.fromhex("33" * 28)], 0, redeemer=WIN), DATUM, WIN, "accept", "reject"),  # price_bet.ak Win arm
    ("minting purpose (both REJECT)", ctx([OWNER], DEADLINE + 1, purpose=MINT), DATUM, TIMEOUT, "reject", "reject"),  # bet.ak
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
