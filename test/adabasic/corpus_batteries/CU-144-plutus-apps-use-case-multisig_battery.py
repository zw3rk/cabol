# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-144-plutus-apps-use-case-multisig
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/MultiSig.hs
#   fetched blob sha: 7ea4cd23124d52d696510f153ab94baf9135c2bf (origin: github; == ledger original.blob_sha)
#   source sha256: 648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# MultiSig.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: MultiSig.hs:67-69 KIND unit datum () (Constr tag 0 arity 0; unsafeFromBuiltinData index-only)
#   redeemer: MultiSig.hs:67-68 KIND unit redeemer () (Constr tag 0 arity 0; unsafeFromBuiltinData index-only)
# WIRE-DATUM: Constr(tags=0;arity=0)|Constr(tags=0;arity=1)|Constr(tags=1;arity=0)|int|none @ MultiSig.hs:67-69
# WIRE-REDEEMER: Constr(tags=0;arity=0)|Constr(tags=0;arity=1)|Constr(tags=1;arity=0)|int @ MultiSig.hs:67-68
#   row 1: MultiSig.hs:62-65
#   row 2: MultiSig.hs:62-65
#   row 3: MultiSig.hs:62-65
#   row 4: MultiSig.hs:62-65
#   row 5: MultiSig.hs:62-65
#   row 6: MultiSig.hs:62-65
#   row 7: MultiSig.hs:62-65
#   row 8: MultiSig.hs:62-65
#   row 9: MultiSig.hs:62-65
#   row 10: MultiSig.hs:62-65
#   row 11: MultiSig.hs:62-65
#   row 12: MultiSig.hs:62-65
#   row 13: MultiSig.hs:69
#   row 14: MultiSig.hs:68
#   row 15: MultiSig.hs:69
#   row 16: MultiSig.hs:69
#   row 17: MultiSig.hs:68
#   row 18: MultiSig.hs:68
#   row 19: MultiSig.hs:69
#   row 20: MultiSig.hs:71-76
#   row 21: MultiSig.hs:71-76
#   row 22: MultiSig.hs:71-76
#   row 23: MultiSig.hs:71-76
#!/usr/bin/env python3
"""Battery CU-144 plutus-apps MultiSig (Wave 3c-3 open-world re-expression, PARTIAL).

Oracle: pinned original MultiSig.hs @ dbafa0ff, validate (MultiSig.hs:62-65):
validate MultiSig{signatories, minNumSignatures} _ _ p = present >= minNumSignatures
with present = length (filter (txSignedBy (scriptContextTxInfo p) . unPaymentPubKeyHash) signatories),
one count per entry of the signatories list. Rows are derived by hand from
those lines; the original (a V2 ScriptContext validator) was not executed on
the V3 wire, so every original verdict is a source-derived oracle.
The MultiSig value (MultiSig.hs:46-56) is the validator parameter applied per
instance (MultiSig.hs:71-76), delivered as the typed PARAMETERs S1, S2, S3,
MinNumSignatures through the --params sidecar (ByteString and Integer values
only, so the signatories list is fixed at three entries). Tested instance:
signatories [S1, S2, S3] all distinct, minNumSignatures 2; other list lengths,
thresholds and duplicate entries are not fed (no row for them).
Datum and redeemer are () (MultiSig.hs:67-69), decoded by mkUntypedValidator's
unsafeFromBuiltinData, whose TH unsafeReconstructCase tests the constructor
index only for nullary constructors (field lists unread): a non-Constr or a
Constr with a non-zero tag fails, but Constr 0 [B ...] still decodes to ().
The artifact reads the zero-field CONSTR 0 record with an arity-exact decode and
rejects Constr 0 [B ...]; those two rows are disclosed stricter-artifact
differences. A spend without a datum is fed as reject/reject (the source decodes
a datum that is absent).
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=5/5 rej=16/16 disclosed=2 rows=23.
"""
import json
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
UNIT = "CU-144-plutus-apps-use-case-multisig"
TAG = "cu144"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

S1 = bytes.fromhex("11" * 28)
S2 = bytes.fromhex("22" * 28)
S3 = bytes.fromhex("33" * 28)
FOREIGN = bytes.fromhex("44" * 28)
FOREIGN2 = bytes.fromhex("55" * 28)
WALLET = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("bb" * 32)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu144.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"S1": S1.hex(), "S2": S2.hex(), "S3": S3.hex(),
               "MinNumSignatures": 2}, _f)

U = C.Constr(0, ())
D0 = U
R0 = U
D0X = C.Constr(0, (C.b(bytes([3])),))
R0X = C.Constr(0, (C.b(bytes([1])),))
D1 = C.Constr(1, ())
R1 = C.Constr(1, ())
DI = C.i(3)
RI = C.i(5)
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, datum=D0, redeemer=R0, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, WALLET, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("s1 and s2 sign", ctx([S1, S2]), D0, R0, "accept", "accept"),  # MultiSig.hs:62-65 present 2 >= 2
    ("s2 and s3 sign, foreign listed first", ctx([FOREIGN, S2, S3]), D0, R0, "accept", "accept"),  # MultiSig.hs:62-65 txSignedBy ignores foreign signers, present 2 >= 2
    ("s1 and s3 sign", ctx([S3, S1]), D0, R0, "accept", "accept"),  # MultiSig.hs:62-65 present 2 >= 2 in any signer order
    ("all three sign", ctx([S1, S2, S3]), D0, R0, "accept", "accept"),  # MultiSig.hs:62-65 present 3 >= 2
    ("s1 and s3 sign plus two foreign signers", ctx([S1, FOREIGN, S3, FOREIGN2]), D0, R0, "accept", "accept"),  # MultiSig.hs:62-65 present 2 >= 2, extra signers irrelevant
    ("only s1 signs", ctx([S1]), D0, R0, "reject", "reject"),  # MultiSig.hs:62-65 present 1 < 2, traceIfFalse fails
    ("only s3 signs", ctx([S3]), D0, R0, "reject", "reject"),  # MultiSig.hs:62-65 present 1 < 2
    ("only s1 signs, listed twice in the signer set", ctx([S1, S1]), D0, R0, "reject", "reject"),  # MultiSig.hs:62-65 the count is over signatories entries, a repeated signer adds nothing
    ("one signatory plus foreign signers", ctx([FOREIGN, S2, FOREIGN2]), D0, R0, "reject", "reject"),  # MultiSig.hs:62-65 foreign keys are not in signatories
    ("foreign signers only", ctx([FOREIGN, FOREIGN2, WALLET]), D0, R0, "reject", "reject"),  # MultiSig.hs:62-65 present 0 < 2
    ("no signers", ctx([]), D0, R0, "reject", "reject"),  # MultiSig.hs:62-65 present 0 < 2
    ("s2 signs once among foreign keys", ctx([FOREIGN, FOREIGN2, S2, FOREIGN]), D0, R0, "reject", "reject"),  # MultiSig.hs:62-65 present 1 < 2
    ("datum Constr 0 [B], two signatories", ctx([S1, S2], datum=D0X), D0X, R0, "accept", "reject"),  # MultiSig.hs:69 index-only nullary decode accepts Constr 0 [B]; artifact Unit decode is arity-exact (stricter, disclosed)
    ("redeemer Constr 0 [B], two signatories", ctx([S1, S2], redeemer=R0X), D0, R0X, "accept", "reject"),  # MultiSig.hs:68 index-only nullary decode accepts Constr 0 [B]; artifact Unit decode is arity-exact (stricter, disclosed)
    ("integer datum, two signatories", ctx([S1, S2], datum=DI), DI, R0, "reject", "reject"),  # MultiSig.hs:69 the datum is the unit type (), a non-Constr fails the decode
    ("datum Constr 1 [], two signatories", ctx([S1, S2], datum=D1), D1, R0, "reject", "reject"),  # MultiSig.hs:69 the datum is the unit type (), tag 1 fails the decode
    ("integer redeemer, two signatories", ctx([S1, S2], redeemer=RI), D0, RI, "reject", "reject"),  # MultiSig.hs:68 the redeemer is the unit type (), a non-Constr fails the decode
    ("redeemer Constr 1 [], two signatories", ctx([S1, S2], redeemer=R1), D0, R1, "reject", "reject"),  # MultiSig.hs:68 the redeemer is the unit type (), tag 1 fails the decode
    ("datum-less spend, two signatories", ctx([S1, S2], datum=None), None, R0, "reject", "reject"),  # MultiSig.hs:69 mkUntypedValidator decodes a datum that is absent
    ("minting purpose, two signatories", ctx([S1, S2], purpose=MINT), None, R0, "reject", "reject"),  # MultiSig.hs:71-76 typedValidator is a spending validator only
    ("rewarding purpose, two signatories", ctx([S1, S2], purpose=C.rewarding_script_info()), None, R0, "reject", "reject"),  # MultiSig.hs:71-76 typedValidator is a spending validator only
    ("certifying purpose, two signatories", ctx([S1, S2], purpose=C.certifying_script_info()), None, R0, "reject", "reject"),  # MultiSig.hs:71-76 typedValidator is a spending validator only
    ("proposing purpose, two signatories", ctx([S1, S2], purpose=C.proposing_script_info()), None, R0, "reject", "reject"),  # MultiSig.hs:71-76 typedValidator is a spending validator only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
