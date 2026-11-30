# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-157-anastasia-yield-farming
#   original: Anastasia-Labs/yieldfarming @ ec10ce6bbf1c20338c6b786555319aa51fb042e4 : src/YieldFarming.hs
#   fetched blob sha: ca087937519933ed4296a67b3ad57e9405d4a41a (origin: github; bytes fetched at the pinned commit)
#   source sha256: e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (batcherCS/batcherTN have no locked construct and are not relocated; owner rides the spent datum coarsened to payment_key_hash, CU-017 Address convention, disclosed).
# SOURCE COPY: batch copy rewrite-CU-157-anastasia-yield-farming/CU-157-....clog
# (repo artifact minus the clauseless-carrier AddRewards clause/selector/decls,
# plus a same-verdict clause-absence note; see header note) plus authored
# yield_farming_datum_v1.clog carrying yield_farming_datum/3
# (payment_key_hash, currency_symbol, token_name) per YieldFarmingDatum
# (YieldFarming.hs:49-56, Constr 0, field order; owner coarsened from Address).
# The repo copy refuses check (CLOG-E3013: called-but-clauseless carriers);
# the batch copy checks and compiles default and -O1 with identical verdicts.
# WIRE SHAPE (verified row-by-row against the fetched original YieldFarming.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: YieldFarmingDatum{owner: Address, lpCS: CurrencySymbol, lpTN: TokenName} (YieldFarming.hs:49-56, Constr 0)
#   redeemer: Terminate = Constr 0 [] | HarvestRewards{ownIndex} = Constr 1 [int] | AddRewards{ownIndex, authIndex} = Constr 2 [int, int] (:81-90, :95-97)
#   validator core: Terminate -> owner signs (:129-134); HarvestRewards -> owner signs AND continuing-output equality (:136-154); AddRewards -> batcher auth + datum/address equality + strict value growth + five-token bound (:156-175)
# WIRE-DATUM: Constr(tags=0;arity=3) @ YieldFarming.hs:49-56
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=1) | Constr(tags=2;arity=2) @ YieldFarming.hs:81-97
#   row 1: YieldFarming.hs:129-134 (Terminate, owner signs: both ACCEPT)
#   row 2: YieldFarming.hs:129-134 (Terminate, stranger signs: both REJECT)
#   row 3: YieldFarming.hs:136-154 (Harvest, owner signs, no continuation output: both REJECT)
#   row 4: YieldFarming.hs:136-154 (Harvest, stranger signs: both REJECT)
#   row 5: YieldFarming.hs:156-175 (AddRewards, degenerate: both REJECT; source-accepting topups need batcher token + strict growth: disclosed in docstring)
#   row 6: YieldFarming.hs:179 (spend-only validator, minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-157-anastasia-yield-farming (FAITHFUL: 6/6 match; the AddRewards topup gap is documented, not row-proven).

Oracle: pinned original src/YieldFarming.hs @ ec10ce6 (fetched e088f24e...
bytes). Terminate accepts on the owner's signature alone (:129-134).
HarvestRewards adds the continuing-output equality and ownIndex selection
(:136-154); the artifact couples the leg to a tag-0 inline-datum output
to the owner (tx_output_datum/2), so harvest with no continuation output
rejects exactly as the source. AddRewards (batcher authorization,
datum/address equality, strict value growth, five-token bound, :156-175)
has no entry clause (r29 restructure of the repo's clauseless-carrier
clause; identical verdicts).

The AddRewards acceptance gap is documented, not row-proven. The datum
owner is the lane-coarsened payment_key_hash (CU-017 convention), not
the source Address; disclosed here and in LIMITATIONS.md.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-157-anastasia-yield-farming"
TAG = "cu157"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("5a" * 28)
STRANGER = bytes.fromhex("5b" * 28)
LPCS = bytes.fromhex("5c" * 28)
LPTN = b"LP"
TXID = bytes.fromhex("aa" * 32)

DAT = C.Constr(0, (C.b(OWNER), C.b(LPCS), C.b(LPTN)))
TERMINATE = C.Constr(0, ())
HARVEST = C.Constr(1, (C.i(0),))
ADD = C.Constr(2, (C.i(0), C.i(1)))
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


cases = [
    ("terminate owner signs (source ACCEPT)", ctx([OWNER], TERMINATE), DAT, TERMINATE, "accept", "accept"),  # YieldFarming.hs:129-134
    ("terminate stranger (source REJECT)", ctx([STRANGER], TERMINATE), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:129-134
    ("harvest no continuation (source REJECT; artifact REJECT)", ctx([OWNER], HARVEST), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:136-154
    ("harvest stranger (source REJECT)", ctx([STRANGER], HARVEST), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:136-154
    ("add-rewards degenerate (source REJECT)", ctx([OWNER], ADD), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:156-175
    ("minting purpose (source REJECT)", ctx([OWNER], TERMINATE, purpose=MINT), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:179
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
