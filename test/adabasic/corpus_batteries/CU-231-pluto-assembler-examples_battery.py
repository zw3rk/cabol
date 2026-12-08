# PROVENANCE (Wave 3c, open-world re-expression; mechanically checked):
#   unit: CU-231-pluto-assembler-examples
#   original: Plutonomicon/pluto @ e0b3263702329be09a636a16b64251b15f5e1590 : examples/contracts/sample/validator.pluto
#   fetched blob sha: feec5828e939ebfe2cab935b5b9293cb9d26027e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# validator.pluto; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: validator.pluto:49-50 KIND bare B #pkh Data: the newtype PubKeyHash ToData is the raw key-hash bytes, not a Constr (pkh argument of the lambda)
#   redeemer: validator.pluto:49-50 KIND ignored second lambda argument `_`, any Data shape (Offchain unit redeemer Constr 0 [])
# WIRE-DATUM: bytes|int|Constr(tags=0;arity=1)|none @ validator.pluto:49-50
# WIRE-REDEEMER: Constr(tags=0|1;arity=0|1)|int @ validator.pluto:49-50
#   row 1: validator.pluto:56-61
#   row 2: validator.pluto:28-36
#   row 3: validator.pluto:28-36
#   row 4: validator.pluto:28-36
#   row 5: validator.pluto:49-50
#   row 6: validator.pluto:49-50
#   row 7: validator.pluto:33
#   row 8: validator.pluto:33
#   row 9: validator.pluto:50
#   row 10: validator.pluto:50
#   row 11: validator.pluto:33
#   row 12: validator.pluto:33
#   row 13: validator.pluto:28-36
#   row 14: validator.pluto:28-36
#   row 15: validator.pluto:50-61
#!/usr/bin/env python3
"""Battery CU-231 pluto assembler sample (Wave 3c open-world re-expression).

Oracle: pinned original validator.pluto @ e0b32637, the gift validator
(\\pkh _ ctx -> ...): accept iff the bare key-hash datum is an element of the
signatory list (hasElem, :28-36, applied at :56), else Error (:58-61). The
redeemer is the ignored second argument (:50). Era note: the source reads
the V1-era signatory slot (TxInfo field 7, :55); the oracle models the
signatory membership it intends on the V3 ScriptContext the battery feeds,
so the V3 signatory slot is the compared list. EqualsData compares raw
bytes at any width (:33), so a 27-byte key matching a 27-byte signer
accepts on both sides.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=5/5 rej=10/10 disclosed=0 rows=15.
"""
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-231-pluto-assembler-examples"
TAG = "cu231"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

BEN = bytes.fromhex("33" * 28)
STRANGER = bytes.fromhex("99" * 28)
OTHER = bytes.fromhex("44" * 28)
K27 = bytes.fromhex("27" * 27)
TXID = bytes.fromhex("71" * 32)
U = C.Constr(0, ())
R1 = C.Constr(1, (C.i(5),))
MINT = C.minting_script_info(bytes([5]) * 28)


def sctx(signers, datum, redeemer=U, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("beneficiary signs bare key-hash datum", sctx([BEN], C.b(BEN)), C.b(BEN), U, "accept", "accept"),  # validator.pluto:56-61 the datum key is in the signatories, so the gift unlocks
    ("stranger signs", sctx([STRANGER], C.b(BEN)), C.b(BEN), U, "reject", "reject"),  # validator.pluto:28-36 hasElem finds no match, Error at :60
    ("nobody signs", sctx([], C.b(BEN)), C.b(BEN), U, "reject", "reject"),  # validator.pluto:28-36 hasElem on the empty list is False
    ("beneficiary signs, datum names another key", sctx([BEN], C.b(OTHER)), C.b(OTHER), U, "reject", "reject"),  # validator.pluto:28-36 the datum key is not in the signatories
    ("beneficiary signs, no datum", sctx([BEN], None), None, U, "reject", "reject"),  # validator.pluto:49-50 the validator takes the datum as its first argument
    ("beneficiary signs, minting purpose", sctx([BEN], C.b(BEN), purpose=MINT), C.b(BEN), U, "reject", "reject"),  # validator.pluto:49-50 a spending datum argument is absent under minting
    ("beneficiary signs, Constr0[bytes] datum", sctx([BEN], C.Constr(0, (C.b(BEN),))), C.Constr(0, (C.b(BEN),)), U, "reject", "reject"),  # validator.pluto:33 EqualsData of a Constr against a bytes signatory is False
    ("beneficiary signs, integer datum", sctx([BEN], C.i(5)), C.i(5), U, "reject", "reject"),  # validator.pluto:33 EqualsData of an integer against a bytes signatory is False
    ("redeemer Constr1[I5] is ignored", sctx([BEN], C.b(BEN), redeemer=R1), C.b(BEN), R1, "accept", "accept"),  # validator.pluto:50 the second lambda argument is ignored
    ("redeemer integer is ignored", sctx([BEN], C.b(BEN), redeemer=C.i(7)), C.b(BEN), C.i(7), "accept", "accept"),  # validator.pluto:50 the second lambda argument is ignored
    ("27-byte datum key, 27-byte signer", sctx([K27], C.b(K27)), C.b(K27), U, "accept", "accept"),  # validator.pluto:33 EqualsData compares raw bytes at any width
    ("27-byte datum key, 28-byte signer", sctx([BEN], C.b(K27)), C.b(K27), U, "reject", "reject"),  # validator.pluto:33 differing lengths are not equal
    ("beneficiary signs among several signers", sctx([STRANGER, BEN, OTHER], C.b(BEN)), C.b(BEN), U, "accept", "accept"),  # validator.pluto:28-36 hasElem walks the whole list to the match
    ("strangers only, three signers", sctx([STRANGER, OTHER, K27], C.b(BEN)), C.b(BEN), U, "reject", "reject"),  # validator.pluto:28-36 the walk reaches the empty list, Error
    ("rewarding purpose", sctx([BEN], C.b(BEN), purpose=C.rewarding_script_info()), C.b(BEN), U, "reject", "reject"),  # validator.pluto:50-61 the gift gate is spending-only, no datum under rewarding
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
