# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-148-plutus-apps-use-case-pubkey
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/PubKey.hs
#   fetched blob sha: 8005a08b463913235f42ef5e6764bdec835e5341 (origin: github; == ledger original.blob_sha)
#   source sha256: c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the source semantics
# PubKey.hs:38-52; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: PubKey.hs:38-45 KIND unit () (Constr tag 0 arity 0; unsafeFromBuiltinData index-only)
#   redeemer: PubKey.hs:44-44 KIND unit () (Constr tag 0 arity 0; unsafeFromBuiltinData index-only)
# WIRE-DATUM: Constr(tags=0;arity=0)|Constr(tags=0;arity=1)|Constr(tags=1;arity=0)|bytes|none @ PubKey.hs:39
# WIRE-REDEEMER: Constr(tags=0;arity=0)|Constr(tags=0;arity=1)|Constr(tags=1;arity=0)|int|bytes @ PubKey.hs:44
#   row 1: PubKey.hs:44-52
#   row 2: PubKey.hs:44-52
#   row 3: PubKey.hs:44-52
#   row 4: PubKey.hs:44-52
#   row 5: PubKey.hs:44
#   row 6: PubKey.hs:44
#   row 7: PubKey.hs:44
#   row 8: PubKey.hs:44
#   row 9: PubKey.hs:39
#   row 10: PubKey.hs:39
#   row 11: PubKey.hs:39
#   row 12: PubKey.hs:39
#   row 13: PubKey.hs:44-52
#   row 14: PubKey.hs:44-52
#   row 15: PubKey.hs:44-52
#   row 16: PubKey.hs:44-52
#!/usr/bin/env python3
"""Battery CU-148 pubkey spending (Wave 3a open-world re-expression, ADDENDUM 13(3)).

Oracle: PubKey.hs @ dbafa0ff: mkValidator key () () ctx succeeds
exactly when the spending transaction is signed by the key hash the
validator was compiled against (V2.txSignedBy, PubKey.hs:44-52). The
datum () (PubKey.hs:39) and redeemer () (PubKey.hs:44) decode through
mkUntypedValidator's unsafeFromBuiltinData, whose TH
unsafeReconstructCase tests only the constructor index for nullary
constructors (field lists unread): a non-Constr or a Constr with a
non-zero tag fails, but Constr 0 [B ...] still decodes to ().

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1. The artifact is the
Wave 3a open-world rewrite: `PARAMETER Key AS PaymentKeyHash` is the
applied instance key (PubKey.hs:47-48), supplied through the --params
sidecar generated here at runtime; the compiled instance takes a bare
ScriptContext. Datum and redeemer are decoded as the open tag-shape
`TYPE Unit CONSTR 0 OPEN` (Wave 3d-2): the tag must be 0 and trailing
fields are accepted, rendering the source's index-only nullary decode.
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-148-plutus-apps-use-case-pubkey"
TAG = "cu148"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
# Instance under test: key = K_A (the applied script argument,
# mirroring the source's applied instance mkValidator K_A).
K_A = bytes([0xA1]) * 28
K_B = bytes([0xB2]) * 28
import json as _json
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu148.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Key": K_A.hex()}, _f)
TXID = bytes.fromhex("bb" * 32)
D0 = C.Constr(0, ())
R0 = C.Constr(0, ())
R1 = C.Constr(1, ())
R0X = C.Constr(0, (C.b(bytes([1])),))
RI0 = C.i(0)
RB = C.b(bytes([2]))
D0X = C.Constr(0, (C.b(bytes([3])),))
D1 = C.Constr(1, ())
DB = C.b(bytes([4]))
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, datum, redeemer=R0, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("key signs datum=C0[] red=C0[]", ctx([K_A], D0), D0, R0, "accept", "accept"),  # PubKey.hs:44-52 txSignedBy key
    ("signers [B,A] datum=C0[] red=C0[]", ctx([K_B, K_A], D0), D0, R0, "accept", "accept"),  # PubKey.hs:44-52 membership
    ("other-key signs datum=C0[] red=C0[]", ctx([K_B], D0), D0, R0, "reject", "reject"),  # PubKey.hs:39 txSignedBy fails on key mismatch
    ("unsigned datum=C0[] red=C0[]", ctx([], D0), D0, R0, "reject", "reject"),  # PubKey.hs:44-52 no signature
    ("key signs red=C1[]", ctx([K_A], D0, redeemer=R1), D0, R1, "reject", "reject"),  # PubKey.hs:44 strict () decode rejects tag 1
    ("key signs red=C0[B]", ctx([K_A], D0, redeemer=R0X), D0, R0X, "accept", "accept"),  # PubKey.hs:44-52 mkUntypedValidator index-only nullary decode accepts Constr 0 [B]; artifact OPEN tag-shape accepts trailing fields
    ("key signs red=int", ctx([K_A], D0, redeemer=RI0), D0, RI0, "reject", "reject"),  # PubKey.hs:44 strict () decode rejects non-Constr
    ("key signs red=bytes", ctx([K_A], D0, redeemer=RB), D0, RB, "reject", "reject"),  # PubKey.hs:44 strict () decode rejects non-Constr
    ("key signs datum=C0[B]", ctx([K_A], D0X), D0X, R0, "accept", "accept"),  # PubKey.hs:39 index-only nullary decode accepts Constr 0 [B]; artifact OPEN tag-shape accepts trailing fields
    ("key signs datum=C1[]", ctx([K_A], D1), D1, R0, "reject", "reject"),  # PubKey.hs:39 strict () decode rejects tag 1
    ("key signs datum=bytes", ctx([K_A], DB), DB, R0, "reject", "reject"),  # PubKey.hs:39 strict () decode rejects non-Constr
    ("key signs datum-less", ctx([K_A], None), None, R0, "reject", "reject"),  # PubKey.hs:39 mkUntypedValidator decodes a datum that is absent
    ("key signs minting purpose", ctx([K_A], D0, purpose=MINT), D0, R0, "reject", "reject"),  # PubKey.hs:44-52 spending only
    ("key signs rewarding purpose", ctx([K_A], D0, purpose=C.rewarding_script_info()), D0, R0, "reject", "reject"),  # PubKey.hs:44-52 spending only
    ("key signs certifying purpose", ctx([K_A], D0, purpose=C.certifying_script_info()), D0, R0, "reject", "reject"),  # PubKey.hs:44-52 spending only
    ("key signs proposing purpose", ctx([K_A], D0, purpose=C.proposing_script_info()), D0, R0, "reject", "reject"),  # PubKey.hs:44-52 spending only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
