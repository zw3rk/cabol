# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-039-cardano-foundation-template-vault-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vault/onchain/aiken/validators/vault.ak
#   fetched blob sha: f6196f0754dd960649ca0aa02e22da7ac3192cd3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source validator is parameterised over owner/waitTime
# (vault.ak:30, applied per deployment in vault.py:244-249). The battery binds
# waitTime 3600 (rewrite-CU-039/...deployment.json sidecar, copied from the repo
# unit) and the LD-D4 placeholder owner pkh('000...0') (CU-029 precedent; key
# hashes stay out of source AND sidecars per SUB-PARAM-1).
# SOURCE COPY: batch copy rewrite-CU-039-cardano-foundation-template-vault-aiken/CU-039-....clog
# (repo artifact with three r29 changes: infix `From > WaitTime + LockTime`
# lowered to int_add/3 + ground comparison (the locked surface now attests
# int_add/3); :- param(vault_wait_time/1) gains its integer argument decl so
# the lowerer types the sidecar value; vault_owner/1 clauseless->placeholder
# fact via CU-029 LD-D4 convention) plus authored vault_datum_v1.clog carrying
# vault_datum/1 (integer) per WithdrawDatum{lock_time} (vault.ak:75 area). The repo
# copy refuses parse (CLOG-LC2-E-PARSE infix +); the batch copy checks and
# compiles default and -O1.
# WIRE SHAPE (verified row-by-row against the fetched original vault.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: withdrawn state ignored on WITHDRAW/CANCEL; Some WithdrawDatum{lock_time} on FINALIZE (vault.ak:75)
#   redeemer: Action = WITHDRAW = Constr 0 [] | FINALIZE = Constr 1 [] | CANCEL = Constr 2 [] (vault.ak:20-24)
#   validator core: WITHDRAW -> owner signs + conservation (vault.ak:46-51,66); FINALIZE -> owner signs + From strictly past waitTime + lock_time (vault.ak:71-73, vodka valid_after); CANCEL -> owner signs + conservation (:88-94)
# WIRE-DATUM: none | Constr(tags=0;arity=1) @ vault.ak:75
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr(tags=2;arity=0) @ vault.ak:20-24
#   row 1: vault.ak:71-73 (FINALIZE, owner signs, From=4000 past 3600+100: both ACCEPT)
#   row 2: vault.ak:71-73 (FINALIZE, From=3700 == cool end, strict: both REJECT)
#   row 3: vault.ak:71-73 (FINALIZE, stranger signs: both REJECT)
#   row 4: vault.ak:46-51 (WITHDRAW, owner signs, no conservation outputs: source REJECTS, artifact ACCEPTS: disclosed)
#   row 5: vault.ak:88-94 (CANCEL, owner signs, no conservation outputs: source REJECTS, artifact ACCEPTS: disclosed)
#   row 6: vault.ak:75 (FINALIZE, datum Nothing: both REJECT head mismatch)
#   row 7: vault.ak:44-45 (spend-only validator, minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-039-cardano-foundation-template-vault-aiken (PARTIAL).

Oracle: pinned original vault/onchain/aiken/validators/vault.ak @ cbc86fc5
(fetched 7b3968ac... bytes). FINALIZE accepts on the owner's signature plus
the strict cool-down (From past waitTime + lock_time, vault.ak:71-73, no
output checks). WITHDRAW/CANCEL add conservation and continuing-output
checks (vault.ak:46-51, :88-94), dropped by the artifact.

Row 1 is the honored accept. Rows 4-5 are DISCLOSED weakenings. Rows 2-3,
6-7 match.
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
UNIT = "CU-039-cardano-foundation-template-vault-aiken"
TAG = "cu039"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/7/rewrite-" + UNIT
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-039-cardano-foundation-template-vault-aiken.deployment.json")

OWNER = bytes(28)
STRANGER = bytes.fromhex("09" * 28)
TXID = bytes.fromhex("aa" * 32)
LOCK = 100

WITHDRAW = C.Constr(0, ())
FINALIZE = C.Constr(1, ())
CANCEL = C.Constr(2, ())
LOCKDAT = C.Constr(0, (C.i(LOCK),))
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, validity, redeemer, datum_obj, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


cases = [
    ("finalize owner past cooldown (source ACCEPT)", ctx([OWNER], C.interval_half_open(4000, 4001), FINALIZE, LOCKDAT), LOCKDAT, FINALIZE, "accept", "accept"),  # vault.ak:71-73
    ("finalize at cool end (source REJECT strict)", ctx([OWNER], C.interval_half_open(3700, 3701), FINALIZE, LOCKDAT), LOCKDAT, FINALIZE, "reject", "reject"),  # vault.ak:71-73
    ("finalize stranger (source REJECT)", ctx([STRANGER], C.interval_half_open(4000, 4001), FINALIZE, LOCKDAT), LOCKDAT, FINALIZE, "reject", "reject"),  # vault.ak:71-73
    ("withdraw no conservation (source REJECT; artifact ACCEPTS: disclosed)", ctx([OWNER], C.interval_closed_from(0), WITHDRAW, None), None, WITHDRAW, "reject", "accept"),  # vault.ak:46-51
    ("cancel no conservation (source REJECT; artifact ACCEPTS: disclosed)", ctx([OWNER], C.interval_closed_from(0), CANCEL, None), None, CANCEL, "reject", "accept"),  # vault.ak:88-94
    ("finalize datum nothing (source REJECT)", ctx([OWNER], C.interval_half_open(4000, 4001), FINALIZE, None), None, FINALIZE, "reject", "reject"),  # vault.ak:75
    ("minting purpose (source REJECT)", ctx([OWNER], C.interval_half_open(4000, 4001), FINALIZE, LOCKDAT, purpose=MINT), LOCKDAT, FINALIZE, "reject", "reject"),  # vault.ak:44-45
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
