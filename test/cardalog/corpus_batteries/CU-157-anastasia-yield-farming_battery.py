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
#   row 7: YieldFarming.hs:144-145,153 (Harvest P1, owner signs, pubkey output to OWNER with inline farm datum, no script continuation: source REJECT address mismatch; artifact REJECT leg dropped r35)
#   row 8: YieldFarming.hs:144-145,153 (Harvest P2, owner signs, pubkey output to OWNER with inline Constr 0 [I 1], no continuation: source REJECT; artifact REJECT)
#   row 9: YieldFarming.hs:149-154 (Harvest P3, owner signs, continuation at script address with identical inline datum: source ACCEPT; artifact REJECT disclosed under-accept, leg dropped r35)
#   row 10: YieldFarming.hs:149-154 (Harvest P4, P3 plus undatumed change output to OWNER: source ACCEPT; artifact REJECT disclosed under-accept)
#!/usr/bin/env python3
"""Battery CU-157-anastasia-yield-farming (PARTIAL: 8/10 match; Terminate honored, Harvest/AddRewards dropped fail-closed).

Oracle: pinned original src/YieldFarming.hs @ ec10ce6 (fetched e088f24e...
bytes). Terminate accepts on the owner's signature alone (:129-134).
HarvestRewards (owner signature plus continuing-output equality with
ownIndex selection and datum byte-equality, :136-154) has no entry
clause (r35: the r34 tx_output_datum/2 coupling over-accepted
pubkey-output harvests and under-accepted honest continuations, and the
index/equality conjuncts are inexpressible), so every Harvest context
rejects, including the source-accepting harvests that carry the
continuing output (rows 9-10, disclosed under-accepts). AddRewards
(batcher authorization, datum/address equality, strict value growth,
five-token bound, :156-175) has no entry clause (r29 restructure of
the repo's clauseless-carrier clause; identical verdicts).

The Harvest/AddRewards acceptance gaps are documented, not row-proven
beyond rows 9-10. The datum owner is the lane-coarsened
payment_key_hash (CU-017 convention), not the source Address;
disclosed here and in LIMITATIONS.md.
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
SH = bytes.fromhex("77" * 28)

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


def farm_script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def farm_out(addr, lovelace, datum=None):
    od = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, C.ada_value(lovelace), od, C.nothing()))


def hctx(signers, outputs, own_addr):
    own_in = C.Constr(0, (C.tx_out_ref(TXID, 0),
                          farm_out(own_addr, 5_000_000, DAT)))
    info = C.tx_info(inputs=[own_in], outputs=outputs,
                     signatories=list(signers))
    return C.script_context(info, HARVEST,
                            C.spending_script_info(TXID, 0, DAT))


P2_DATUM = C.Constr(0, (C.i(1),))

cases = [
    ("terminate owner signs (source ACCEPT)", ctx([OWNER], TERMINATE), DAT, TERMINATE, "accept", "accept"),  # YieldFarming.hs:129-134
    ("terminate stranger (source REJECT)", ctx([STRANGER], TERMINATE), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:129-134
    ("harvest no continuation (source REJECT; artifact REJECT)", ctx([OWNER], HARVEST), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:136-154
    ("harvest stranger (source REJECT)", ctx([STRANGER], HARVEST), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:136-154
    ("add-rewards degenerate (source REJECT)", ctx([OWNER], ADD), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:156-175
    ("minting purpose (source REJECT)", ctx([OWNER], TERMINATE, purpose=MINT), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:179
    ("harvest P1 pubkey output to OWNER with inline farm datum, no continuation (source REJECT; artifact REJECT)", hctx([OWNER], [farm_out(C.ledger_address(OWNER), 2_000_000, DAT)], farm_script_addr(SH)), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:144-145,153
    ("harvest P2 pubkey output to OWNER with inline Constr 0 [I 1], no continuation (source REJECT; artifact REJECT)", hctx([OWNER], [farm_out(C.ledger_address(OWNER), 2_000_000, P2_DATUM)], farm_script_addr(SH)), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:144-145,153
    ("harvest P3 continuation at script address with identical inline datum (source ACCEPT; artifact REJECT disclosed under-accept)", hctx([OWNER], [farm_out(farm_script_addr(SH), 5_000_000, DAT)], farm_script_addr(SH)), DAT, HARVEST, "accept", "reject"),  # YieldFarming.hs:149-154
    ("harvest P4 P3 plus undatumed change to OWNER (source ACCEPT; artifact REJECT disclosed under-accept)", hctx([OWNER], [farm_out(farm_script_addr(SH), 5_000_000, DAT), farm_out(C.ledger_address(OWNER), 1_000_000)], farm_script_addr(SH)), DAT, HARVEST, "accept", "reject"),  # YieldFarming.hs:149-154
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
