# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-231-pluto-assembler-examples
#   original: Plutonomicon/pluto @ e0b3263702329be09a636a16b64251b15f5e1590 : examples/contracts/sample/validator.pluto
#   fetched blob sha: feec5828e939ebfe2cab935b5b9293cb9d26027e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the Pluto sample closes over the beneficiary pkh as its first
# lambda argument (validator.pluto). The artifact relocates it into the
# gift datum (gift_datum_v1, Constr 0 [payment_key_hash]); the battery's
# beneficiary is 0x33*28.
# WIRE SHAPE (verified against fetched validator.pluto):
# ENCODER (original type definitions fixing tag/arity/field order):
#   (\pkh _ ctx -> ... isBeneficiary = hasElem pkh signatories) (validator.pluto:50-60):
#   first arg pkh, datum IGNORED, redeemer IGNORED, accept iff pkh in signatories.
#   artifact relocates beneficiary into gift datum just(bytes) (measured 2026-11-25).
#   rows 4-5 feed bytes / absent datum (source ACCEPT since datum ignored): disclosed.
# WIRE-DATUM: Constr(tags=0;arity=1) | bytes | none @ validator.pluto:50
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ validator.pluto:50
#   row 1: validator.pluto (beneficiary signs, gift datum -> source ACCEPT)
#   row 2: validator.pluto (stranger signs -> source REJECT)
#   row 3: validator.pluto (nobody signs -> source REJECT)
#   row 4: validator.pluto (beneficiary signs, non-gift datum: source ACCEPT since datum ignored -> disclosed, artifact rejects)
#   row 5: validator.pluto (beneficiary signs, no datum: source ACCEPT -> disclosed, artifact rejects)
#   row 6: validator.pluto (beneficiary signs, minting purpose -> source REJECT: spending-only sample -> both reject)
#!/usr/bin/env python3
"""Battery CU-231-pluto-assembler-examples (PARTIAL: datum tightening, disclosed).

Oracle: pinned examples/contracts/sample/validator.pluto @ e0b32637.
The sample checks pkh membership in signatories and ignores datum and
redeemer. The artifact additionally requires just(gift_datum(pkh));
non-gift datums are DISCLOSED differences.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-231-pluto-assembler-examples"
TAG = "cu231"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

BEN = bytes.fromhex("33" * 28)
STRANGER = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("71" * 32)
UNIT_DATA = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def gift(ben):
    # NOTE (measured 2026-11-25): the gift_datum/1 single-field constructor is
    # transparent on the wire; the artifact accepts just(bytes), i.e. the
    # unwrapped field. just(Constr(0,[bytes])) is rejected by the artifact.
    return C.b(ben)


def ctx(signers, datum, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, UNIT_DATA, si)


cases = [
    ("beneficiary signs gift datum (source ACCEPT)", ctx([BEN], C.just(gift(BEN))), C.just(gift(BEN)), UNIT_DATA, "accept", "accept"),  # validator.pluto hasElem
    ("stranger signs (source REJECT)", ctx([STRANGER], C.just(gift(BEN))), C.just(gift(BEN)), UNIT_DATA, "reject", "reject"),  # validator.pluto hasElem
    ("nobody signs (source REJECT)", ctx([], C.just(gift(BEN))), C.just(gift(BEN)), UNIT_DATA, "reject", "reject"),  # validator.pluto hasElem
    ("beneficiary signs bytes datum (source ACCEPT datum ignored)", ctx([BEN], C.b(b"z" * 28)), C.b(b"z" * 28), UNIT_DATA, "accept", "reject"),  # validator.pluto ignores datum
    ("beneficiary signs no datum (source ACCEPT)", ctx([BEN], None), None, UNIT_DATA, "accept", "reject"),  # validator.pluto ignores datum
    ("minting purpose beneficiary signs (source REJECT)", ctx([BEN], C.just(gift(BEN)), purpose=MINT), C.just(gift(BEN)), UNIT_DATA, "reject", "reject"),  # spending-only sample
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
