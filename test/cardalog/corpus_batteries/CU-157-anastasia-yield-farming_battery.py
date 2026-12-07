# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-157-anastasia-yield-farming
#   original: Anastasia-Labs/yieldfarming @ ec10ce6bbf1c20338c6b786555319aa51fb042e4 : src/YieldFarming.hs
#   fetched blob sha: ca087937519933ed4296a67b3ad57e9405d4a41a (origin: github; bytes fetched at the pinned commit)
#   source sha256: e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none. (The source's batcherCS/batcherTN parameters feed only the
# AddRewards arm, which the artifact does not express.)
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): `:- data` types for
# the full ledger Address (credential / staking / address), farm_datum/3 and
# farm_action; Terminate and HarvestRewards clauses; AddRewards has no clause.
# WIRE SHAPE (verified row-by-row against the fetched original YieldFarming.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: YieldFarmingDatum{owner: Address, lpCS: CurrencySymbol, lpTN: TokenName} (YieldFarming.hs:49-56, Constr 0; owner is the full ledger Address = Constr 0 [Credential, Maybe StakingCredential])
#   redeemer: Terminate = Constr 0 [] | HarvestRewards{ownIndex} = Constr 1 [int] | AddRewards{ownIndex, authIndex} = Constr 2 [int, int] (:81-90, :95-97)
#   validator core: Terminate -> owner signs (:129-134); HarvestRewards -> owner signs AND continuing-output equality (:136-154); AddRewards -> batcher auth + datum/address equality + strict value growth + five-token bound (:156-175)
# WIRE-DATUM: Constr(tags=0;arity=3) @ YieldFarming.hs:49-56
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=1) | Constr(tags=2;arity=2) @ YieldFarming.hs:81-97
#   row 1: YieldFarming.hs:129-134 (Terminate, owner signs: both ACCEPT)
#   row 2: YieldFarming.hs:129-134 (Terminate, stranger signs: both REJECT)
#   row 3: YieldFarming.hs:136-154 (Harvest, owner signs, no continuation output: both REJECT)
#   row 4: YieldFarming.hs:136-154 (Harvest, stranger signs: both REJECT)
#   row 5: YieldFarming.hs:156-175 (AddRewards, degenerate: both REJECT)
#   row 6: YieldFarming.hs:179 (spend-only validator, minting purpose: both REJECT)
#   row 7: YieldFarming.hs:144-145,153 (Harvest P1, pubkey output to OWNER with inline farm datum, no script continuation: both REJECT address mismatch)
#   row 8: YieldFarming.hs:144-145,153 (Harvest P2, pubkey output to OWNER with inline Constr 0 [I 1], no continuation: both REJECT)
#   row 9: YieldFarming.hs:149-154 (Harvest P3, continuation at script address with identical inline datum: both ACCEPT)
#   row 10: YieldFarming.hs:149-154 (Harvest P4, P3 plus undatumed change output to OWNER: both ACCEPT)
#   row 11: YieldFarming.hs:132 (Terminate, owner is a script credential: both REJECT, perror)
#   row 12: YieldFarming.hs:144-145 (Harvest ownIndex 1 selects the change output, not the continuation: both REJECT)
#   row 13: YieldFarming.hs:153 (Harvest, continuation datum differs: both REJECT)
#   row 14: YieldFarming.hs:153 (Harvest, continuation address carries a staking credential the input lacks: both REJECT)
#   row 15: YieldFarming.hs:149-154 (Harvest ownIndex 1 selects the continuation, which follows a change output: both ACCEPT)
#   row 16: YieldFarming.hs:153 (Harvest, farm input AND continuation carry the same staking credential: source ACCEPT; artifact REJECT disclosed)
"""Battery CU-157-anastasia-yield-farming (PARTIAL).

Oracle: pinned original src/YieldFarming.hs @ ec10ce6 (fetched e088f24e...
bytes). Terminate accepts when the owner's pubkey credential signed
(:129-134). HarvestRewards needs the owner's signature AND the output at
index ownIndex to have the same address and datum as the spent input
(:136-154); the artifact reads the continuation as an output at the own
script hash with no staking credential and an inline datum equal to the
spent datum. The datum is on the ORIGINAL wire shape: owner = full ledger
Address (Constr 0 [Credential, Maybe StakingCredential]).

DISCLOSED (row 16, fail-closed): a farm input that itself carries a staking
credential, with a continuation carrying the same credential, is accepted by
the source and rejected by the artifact, because the live surface does not
expose the spent input's address and the artifact reconstructs it from the
own script hash with no staking part. A farm input whose datum is a hash
rather than inline is rejected the same way (not row-proven).
AddRewards (batcher authorization, datum/address equality, strict value
growth, five-token bound, :156-175) has no clause: it needs the value of the
spent input, which the surface does not expose, so every AddRewards context
rejects (fail-closed, no accept-side row: its oracle needs the deployed
batcherCS/batcherTN, which the source does not fix). Nothing the source
rejects is accepted by the artifact on any row.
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

def addr(h=None, pkh=None, stake=None):
    cred = C.Constr(1, (C.b(h),)) if h is not None else C.Constr(0, (C.b(pkh),))
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(1, (C.b(stake),)),)))
    return C.Constr(0, (cred, st))


DAT = C.Constr(0, (addr(pkh=OWNER), C.b(LPCS), C.b(LPTN)))
DAT_TN = C.Constr(0, (addr(pkh=OWNER), C.b(LPCS), C.b(b"XX")))
DAT_SCRIPT_OWNER = C.Constr(0, (addr(h=SH), C.b(LPCS), C.b(LPTN)))
TERMINATE = C.Constr(0, ())
HARVEST = C.Constr(1, (C.i(0),))
HARVEST1 = C.Constr(1, (C.i(1),))
ADD = C.Constr(2, (C.i(0), C.i(1)))
MINT = C.minting_script_info(bytes([5]) * 28)
STAKE = bytes.fromhex("5d" * 28)


def farm_script_addr(h, stake=None):
    return addr(h=h, stake=stake)


def farm_out(a, lovelace, datum=None):
    od = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (a, C.ada_value(lovelace), od, C.nothing()))


def hctx(signers, outputs, own_addr=None, redeemer=HARVEST, datum=DAT, purpose=None):
    """Spend of a farm UTXO at the script address SH (inline datum)."""
    own_in = C.Constr(0, (C.tx_out_ref(TXID, 0),
                          farm_out(own_addr or farm_script_addr(SH), 5_000_000, datum)))
    info = C.tx_info(inputs=[own_in], outputs=outputs,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


def ctx(signers, redeemer, datum_obj=DAT, purpose=None):
    return hctx(signers, [], redeemer=redeemer, datum=datum_obj, purpose=purpose)


P2_DATUM = C.Constr(0, (C.i(1),))
CONT = farm_out(farm_script_addr(SH), 5_000_000, DAT)
CHANGE = farm_out(C.ledger_address(OWNER), 1_000_000)

cases = [
    ("terminate owner signs (source ACCEPT)", ctx([OWNER], TERMINATE), DAT, TERMINATE, "accept", "accept"),  # YieldFarming.hs:129-134
    ("terminate stranger (source REJECT)", ctx([STRANGER], TERMINATE), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:129-134
    ("harvest no continuation (source REJECT)", ctx([OWNER], HARVEST), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:136-154
    ("harvest stranger (source REJECT)", ctx([STRANGER], HARVEST), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:136-154
    ("add-rewards degenerate (source REJECT)", ctx([OWNER], ADD), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:156-175
    ("minting purpose (source REJECT)", ctx([OWNER], TERMINATE, purpose=MINT), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:179
    ("harvest P1 pubkey output to OWNER with inline farm datum, no continuation (source REJECT)", hctx([OWNER], [farm_out(C.ledger_address(OWNER), 2_000_000, DAT)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:144-145,153
    ("harvest P2 pubkey output to OWNER with inline Constr 0 [I 1], no continuation (source REJECT)", hctx([OWNER], [farm_out(C.ledger_address(OWNER), 2_000_000, P2_DATUM)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:144-145,153
    ("harvest P3 continuation at script address with identical inline datum (source ACCEPT)", hctx([OWNER], [CONT]), DAT, HARVEST, "accept", "accept"),  # YieldFarming.hs:149-154
    ("harvest P4 P3 plus undatumed change to OWNER (source ACCEPT)", hctx([OWNER], [CONT, CHANGE]), DAT, HARVEST, "accept", "accept"),  # YieldFarming.hs:149-154
    ("terminate script-credential owner (source REJECT perror)", hctx([OWNER, SH], [], redeemer=TERMINATE, datum=DAT_SCRIPT_OWNER), DAT_SCRIPT_OWNER, TERMINATE, "reject", "reject"),  # YieldFarming.hs:132
    ("harvest ownIndex 1 selects the change output (source REJECT)", hctx([OWNER], [CONT, CHANGE], redeemer=HARVEST1), DAT, HARVEST1, "reject", "reject"),  # YieldFarming.hs:144-145
    ("harvest continuation datum differs (source REJECT)", hctx([OWNER], [farm_out(farm_script_addr(SH), 5_000_000, DAT_TN)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:153
    ("harvest continuation address adds a staking credential (source REJECT)", hctx([OWNER], [farm_out(farm_script_addr(SH, STAKE), 5_000_000, DAT)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:153
    ("harvest ownIndex 1 selects the continuation after a change output (source ACCEPT)", hctx([OWNER], [CHANGE, CONT], redeemer=HARVEST1), DAT, HARVEST1, "accept", "accept"),  # YieldFarming.hs:149-154
    ("harvest input and continuation share a staking credential (source ACCEPT; artifact REJECT: disclosed)", hctx([OWNER], [farm_out(farm_script_addr(SH, STAKE), 5_000_000, DAT)], own_addr=farm_script_addr(SH, STAKE)), DAT, HARVEST, "accept", "reject"),  # YieldFarming.hs:153
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
