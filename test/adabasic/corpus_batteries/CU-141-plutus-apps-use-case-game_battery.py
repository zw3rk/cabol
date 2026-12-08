# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-141-plutus-apps-use-case-game
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs
#   fetched blob sha: 47da38447e11997a5194d930e807b3d41ea88aff (origin: github; bytes fetched at the pinned commit)
#   source sha256: 7f54f265ffa2d2837913421ac50fc6d7699d041064537edcac34962e8dd9e044 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Alonzo.hs:82-83 KIND newtype HashedString BuiltinByteString, newtype-derived ToData/FromData = bare bytes (no constructor tag)
#   redeemer: Alonzo.hs:87-88 KIND newtype ClearString BuiltinByteString, newtype-derived ToData/FromData = bare bytes (no constructor tag)
# WIRE-DATUM: bytes|int|none|Constr(tags=0;arity=1) @ Alonzo.hs:82-83
# WIRE-REDEEMER: bytes|int|Constr(tags=0;arity=1) @ Alonzo.hs:87-88
#   row 1: Alonzo.hs:124-125
#   row 2: Alonzo.hs:124-125
#   row 3: Alonzo.hs:124-125
#   row 4: Alonzo.hs:124-125
#   row 5: Alonzo.hs:124-125
#   row 6: Alonzo.hs:99
#   row 7: Alonzo.hs:82-83
#   row 8: Alonzo.hs:82-83
#   row 9: Alonzo.hs:87-88
#   row 10: Alonzo.hs:87-88
#   row 11: Alonzo.hs:120-121
#   row 12: Alonzo.hs:124-125
#   row 13: Alonzo.hs:124-125
#   row 14: Alonzo.hs:124-125
#   row 15: Alonzo.hs:124-125
#!/usr/bin/env python3
"""Value battery CU-141 Alonzo guessing game (Game/Alonzo.hs) (adabasic).

Oracle: pinned original Alonzo.hs @ dbafa0ff. mkValidator accepts iff the
bare-bytes datum (HashedString, :82-83) equals sha2_256 of the bare-bytes
redeemer (ClearString, :87-88); the GameParam and the script context are
ignored (:120-125). The validator is a datum-first spend validator (wrapped
by mkUntypedValidator over d, r, ctx), so a spend without a datum and every
non-spending purpose (no datum in the V3 script info) reject.

Dual-verdict rows: each row carries the ORIGINAL's verdict (Alonzo.hs, one
cite per row) and the ARTIFACT's documented verdict; the harness asserts
the artifact behaves as documented at default and -O1. Every row agrees (no
disclosed difference).

NOT BATTERY-WITNESSED (not claimed): a V2 script context (the rows are fed
the V3 ScriptContext only); the off-chain endpoints (:127-203).
"""
import hashlib
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-141-plutus-apps-use-case-game"
TAG = "cu141"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

TXID = bytes.fromhex("ab" * 32)
PLAYER = bytes.fromhex("22" * 28)


def sha(b):
    return hashlib.sha256(b).digest()


def ctx(datum, redeemer):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, PLAYER, 5_000_000)],
                     outputs=[C.tx_out(PLAYER, 4_000_000)], tx_id=bytes.fromhex("77" * 32))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


SECRET = b"eagle"
LONG = bytes(range(200))
D = C.b(sha(SECRET))
R = C.b(SECRET)
MINT_CTX = C.script_context(C.tx_info(tx_id=bytes.fromhex("77" * 32)), R,
                            C.minting_script_info(PLAYER))
cases = [
    ("good guess", ctx(D, R), D, R, "accept", "accept"),  # Alonzo.hs:124-125 the datum is sha2_256 of the redeemer
    ("wrong guess", ctx(D, C.b(b"hawk")), D, C.b(b"hawk"), "reject", "reject"),  # Alonzo.hs:124-125 the digest differs
    ("empty guess", ctx(C.b(sha(b"")), C.b(b"")), C.b(sha(b"")), C.b(b""), "accept", "accept"),  # Alonzo.hs:124-125 the empty guess against the digest of the empty string
    ("datum holds the clear text", ctx(C.b(SECRET), R), C.b(SECRET), R, "reject", "reject"),  # Alonzo.hs:124-125 the datum is compared with the digest, not the text
    ("truncated digest", ctx(C.b(sha(SECRET)[:31]), R), C.b(sha(SECRET)[:31]), R, "reject", "reject"),  # Alonzo.hs:124-125 a 31-byte datum is not the digest
    ("absent datum", ctx(None, R), None, R, "reject", "reject"),  # Alonzo.hs:99,121 the datum-first validator has no datum to compare
    ("datum is an integer", ctx(C.i(7), R), C.i(7), R, "reject", "reject"),  # Alonzo.hs:82-83 the newtype decodes bare bytes, an integer fails the unsafe decode
    ("datum is a constructor wrapping the digest", ctx(C.Constr(0, (D,)), R), C.Constr(0, (D,)), R, "reject", "reject"),  # Alonzo.hs:82-83 the newtype is bare bytes, a wrapped constructor is not bytes
    ("redeemer is an integer", ctx(D, C.i(7)), D, C.i(7), "reject", "reject"),  # Alonzo.hs:87-88 the newtype decodes bare bytes, an integer fails the unsafe decode
    ("redeemer is a constructor wrapping the secret", ctx(D, C.Constr(0, (R,))), D, C.Constr(0, (R,)), "reject", "reject"),  # Alonzo.hs:87-88 the newtype is bare bytes, a wrapped constructor is not bytes
    ("minting purpose", MINT_CTX, None, R, "reject", "reject"),  # Alonzo.hs:120-121 a datum-first spend validator has no datum under a minting purpose
    ("long secret", ctx(C.b(sha(LONG)), C.b(LONG)), C.b(sha(LONG)), C.b(LONG), "accept", "accept"),  # Alonzo.hs:124-125 a 200-byte secret
    ("guess differing only in case", ctx(D, C.b(b"Eagle")), D, C.b(b"Eagle"), "reject", "reject"),  # Alonzo.hs:124-125 byte-exact comparison
    ("redeemer repeats the digest", ctx(D, D), D, D, "reject", "reject"),  # Alonzo.hs:124-125 the digest is not its own preimage
    ("datum carries the digest of a longer secret", ctx(C.b(sha(SECRET + b"s")), R), C.b(sha(SECRET + b"s")), R, "reject", "reject"),  # Alonzo.hs:124-125 a prefix of the secret does not hash to the datum
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
