# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-144-plutus-apps-use-case-multisig
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/MultiSig.hs
#   fetched blob sha: 7ea4cd23124d52d696510f153ab94baf9135c2bf (origin: github; bytes fetched at the pinned commit)
#   source sha256: 648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite, disclosed): the source
# validator is parameterised over MultiSig{signatories, minNumSignatures}
# (MultiSig.hs:46-54, applied at :71-74 via mkTypedValidatorParam). The
# battery instantiates S = {s1, s2, s3} (enrolled source facts, FC06 buyer
# precedent; SUB-PARAM-1 forbids key hashes in sidecars) with threshold 2
# (CU-144-plutus-apps-use-case-multisig.params.json sidecar, sha256 bound
# by the checker). The count logic is uniform over deployments.
# WIRE SHAPE (verified row-by-row against the fetched original MultiSig.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: unit; DatumType MultiSig = () (MultiSig.hs:67: `type instance DatumType MultiSig = ()`)
#   redeemer: unit; RedeemerType MultiSig = () (MultiSig.hs:66: `type instance RedeemerType MultiSig = ()`)
#   validator core: validate MultiSig{signatories, minNumSignatures} _ _ p (MultiSig.hs:62)
#   accept rule: length (filter (txSignedBy info . unPaymentPubKeyHash) signatories) >= minNumSignatures (MultiSig.hs:64-65)
# WIRE-DATUM: Constr(tags=0;arity=0) (unit) @ MultiSig.hs:67 | bytes (row 7 non-unit datum) @ MultiSig.hs:66-68
# WIRE-REDEEMER: Constr(tags=0;arity=0) (unit) @ MultiSig.hs:66 | Constr:5:1 (row 8 non-unit redeemer) @ MultiSig.hs:66-68
#   row 1: MultiSig.hs:64-65 (two enrolled signatories sign: present=2>=2)
#   row 2: MultiSig.hs:64-65 (three enrolled signatories sign: present=3>=2)
#   row 3: MultiSig.hs:64-65 (one enrolled signatory signs: present=1<2)
#   row 4: MultiSig.hs:64-65 (nobody signs: present=0<2)
#   row 5: MultiSig.hs:64-65 (only a non-member signs: present=0<2)
#   row 6: MultiSig.hs:64-65 (one member plus one non-member: present=1<2)
#   row 7: MultiSig.hs:66-68 (non-unit datum: source wrap rejects; artifact strict-shape head rejects -> match)
#   row 8: MultiSig.hs:66-68 (non-unit redeemer: source wrap rejects; artifact tx_redeemer_constr(0) rejects -> match)
#   row 9: MultiSig.hs:58-65 (minting purpose: not this spending script -> both reject)
#!/usr/bin/env python3
"""Battery CU-144-plutus-apps-use-case-multisig (FAITHFUL on the deployed instance).

Oracle: pinned original plutus-use-cases/src/Plutus/Contracts/MultiSig.hs
@ dbafa0ff (fetched 648c2e67... bytes, blob 7ea4cd23...). The on-chain
validator is `validate MultiSig{signatories, minNumSignatures} _ _ p`
(MultiSig.hs:62): datum and redeemer are both () and ignored; the check is
present = #{signatories signing} >= minNumSignatures (:64-65), failing with
traceIfFalse "not enough signatures".

The artifact instantiates the deployed MultiSig value S = {s1,s2,s3},
threshold 2 (see header). All 9 rows match: rows 1-6 and 9 on the policy
check and purpose, rows 7-8 on the tag-level () shape (the source wraps
datum/redeemer at type () (ValidatorTypes :66-68), so a non-unit datum or
redeemer fails to decode in the original; the artifact pins the tag only
with the just(D) + datum_constr_tag(D, 0) head and tx_redeemer_constr(0),
CU-148 tag-level precedent: same-tag non-unit shapes accept here while
the source rejects, a disclosed tag-level gap; FAITHFUL is tag-level).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-144-plutus-apps-use-case-multisig"
TAG = "cu144"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-144-plutus-apps-use-case-multisig.params.json")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

S1 = bytes.fromhex("11" * 28)
S2 = bytes.fromhex("22" * 28)
S3 = bytes.fromhex("33" * 28)
SX = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
UNIT_DATA = C.Constr(0, ())

MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, datum=UNIT_DATA, redeemer=UNIT_DATA, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("two enrolled sign (source ACCEPT 2>=2)", ctx([S1, S2]), UNIT_DATA, UNIT_DATA, "accept", "accept"),  # MultiSig.hs:64-65
    ("three enrolled sign (source ACCEPT 3>=2)", ctx([S1, S2, S3]), UNIT_DATA, UNIT_DATA, "accept", "accept"),  # MultiSig.hs:64-65
    ("one enrolled signs (source REJECT 1<2)", ctx([S1]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # MultiSig.hs:64-65
    ("nobody signs (source REJECT 0<2)", ctx([]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # MultiSig.hs:64-65
    ("non-member signs (source REJECT 0<2)", ctx([SX]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # MultiSig.hs:64-65
    ("member plus non-member (source REJECT 1<2)", ctx([S1, SX]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # MultiSig.hs:64-65
    ("non-unit datum (source REJECT decode; artifact REJECT)", ctx([S1, S2], datum=C.b(b"x" * 28)), C.b(b"x" * 28), UNIT_DATA, "reject", "reject"),  # MultiSig.hs:66-68
    ("non-unit redeemer (source REJECT decode; artifact REJECT)", ctx([S1, S2], redeemer=C.Constr(5, (C.i(1),))), UNIT_DATA, C.Constr(5, (C.i(1),)), "reject", "reject"),  # MultiSig.hs:66-68
    ("minting purpose (source REJECT not-spending; artifact REJECT)", ctx([S1, S2], purpose=MINT), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # MultiSig.hs:58-65
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
