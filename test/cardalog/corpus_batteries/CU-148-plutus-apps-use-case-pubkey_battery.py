# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-148-plutus-apps-use-case-pubkey
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/PubKey.hs
#   fetched blob sha: 8005a08b463913235f42ef5e6764bdec835e5341 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source validator is parameterised over PaymentPubKeyHash
# (PubKey.hs:47-52, applied at :68-75 via mkTypedValidatorParam). The artifact
# instantiates the LD-D4 56-zero placeholder (CU-029 precedent; key hashes stay out of
# source AND sidecars per SUB-PARAM-1). The battery enrolls that placeholder as the
# signer, exactly as the deployment would enroll its own key value.
# NO SOURCE COPY: the repo artifact checks and compiles (default and -O1) with
# identical verdicts; there is nothing to rewrite with (single tx_signer/2 goal).
# WIRE SHAPE (verified row-by-row against the fetched original PubKey.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: unit; DatumType PubKeyContract = () (PubKey.hs:44-45)
#   redeemer: unit; RedeemerType PubKeyContract = () (PubKey.hs:44-45)
#   validator core: txSignedBy info pk' (PubKey.hs:38-39)
#   accept rule: the parameter key is among the transaction signatories (PubKey.hs:38-39)
# WIRE-DATUM: Constr(tags=0;arity=0) (unit) @ PubKey.hs:44-45 | bytes (row 5 non-unit datum) @ PubKey.hs:44-45
# WIRE-REDEEMER: Constr(tags=0;arity=0) (unit) @ PubKey.hs:44-45 | Constr:5:1 (row 6 non-unit redeemer) @ PubKey.hs:44-45
#   row 1: PubKey.hs:38-39 (parameter key signs: present=1)
#   row 2: PubKey.hs:38-39 (parameter key plus a non-member: present=1)
#   row 3: PubKey.hs:38-39 (nobody signs: present=0)
#   row 4: PubKey.hs:38-39 (only a non-member signs: present=0)
#   row 5: PubKey.hs:44-45 (non-unit datum: source wrap rejects; artifact head ignores -> disclosed)
#   row 6: PubKey.hs:44-45 (non-unit redeemer: source wrap rejects; artifact ignores -> disclosed)
#   row 7: PubKey.hs:38-39,47-52 (minting purpose: not this spending script -> both reject)
#!/usr/bin/env python3
"""Battery CU-148-plutus-apps-use-case-pubkey (PARTIAL: datum/redeemer looseness disclosed).

Oracle: pinned original plutus-use-cases/src/Plutus/Contracts/PubKey.hs
@ dbafa0ff (fetched c16a63c3... bytes, blob 8005a08b...). The on-chain
validator is `mkValidator pk' _ _ p` (PubKey.hs:38-39): datum and
redeemer are both () and ignored; the check is txSignedBy over the
parameter key (PubKey.hs:47-52, applied :68-75).

The artifact instantiates the deployed key as the disclosed 56-zero
LD-D4 placeholder (see header). Rows 1-4 and 7 match the original
exactly on original-shaped data. Rows 5-6 are DISCLOSED differences:
the source wraps datum/redeemer at type () (ValidatorTypes :44-45),
so a non-unit datum or redeemer fails to decode in the original, while
the artifact head binds them to ignored variables and accepts when the
key signs.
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
UNIT = "CU-148-plutus-apps-use-case-pubkey"
TAG = "cu148"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

KEY = bytes(28)
OTHER = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
UNIT_DATA = C.Constr(0, ())

MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, datum=UNIT_DATA, redeemer=UNIT_DATA, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, KEY, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("parameter key signs (source ACCEPT)", ctx([KEY]), UNIT_DATA, UNIT_DATA, "accept", "accept"),  # PubKey.hs:38-39
    ("key plus non-member (source ACCEPT)", ctx([KEY, OTHER]), UNIT_DATA, UNIT_DATA, "accept", "accept"),  # PubKey.hs:38-39
    ("nobody signs (source REJECT)", ctx([]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # PubKey.hs:38-39
    ("non-member signs (source REJECT)", ctx([OTHER]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # PubKey.hs:38-39
    ("non-unit datum (source REJECT decode; artifact ACCEPT: disclosed)", ctx([KEY], datum=C.b(b"x" * 28)), C.b(b"x" * 28), UNIT_DATA, "reject", "accept"),  # PubKey.hs:44-45
    ("non-unit redeemer (source REJECT decode; artifact ACCEPT: disclosed)", ctx([KEY], redeemer=C.Constr(5, (C.i(1),))), UNIT_DATA, C.Constr(5, (C.i(1),)), "reject", "accept"),  # PubKey.hs:44-45
    ("minting purpose (source REJECT not-spending; artifact REJECT)", ctx([KEY], purpose=MINT), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # PubKey.hs:38-39,47-52
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
