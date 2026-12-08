# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-141-plutus-apps-use-case-game):
#   unit: CU-141-plutus-apps-use-case-game
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs
#   fetched blob sha: 47da38447e11997a5194d930e807b3d41ea88aff (origin: github; bytes fetched at the pinned commit)
#   source sha256: 7f54f265ffa2d2837913421ac50fc6d7699d041064537edcac34962e8dd9e044 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: bare-bytes datum and
# redeemer read with un_b_data/2, sha2_256 digest equality).
# WIRE SHAPE (verified row-by-row against the fetched original Alonzo.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: newtype HashedString BuiltinByteString, newtype-derived ToData/FromData = bare bytes (Alonzo.hs:82-83)
#   redeemer: newtype ClearString BuiltinByteString, newtype-derived ToData/FromData = bare bytes (Alonzo.hs:87-88)
# WIRE-DATUM: bytes @ Alonzo.hs:82-83 | none @ Alonzo.hs:99 | int @ Alonzo.hs:82-83
# WIRE-REDEEMER: bytes @ Alonzo.hs:87-88 | int @ Alonzo.hs:87-88
#   row 1: Alonzo.hs:124-125 (the datum is sha2_256 of the redeemer: both ACCEPT)
#   row 2: Alonzo.hs:124-125 (a wrong guess: both REJECT)
#   row 3: Alonzo.hs:124-125 (the empty guess against the digest of the empty string: both ACCEPT)
#   row 4: Alonzo.hs:124-125 (the datum holds the clear text, not its digest: both REJECT)
#   row 5: Alonzo.hs:124-125 (a truncated 31-byte digest: both REJECT)
#   row 6: Alonzo.hs:99,121 (the spending datum is absent: both REJECT)
#   row 7: Alonzo.hs:82-83 (the datum is an integer, not a bytestring: both REJECT)
#   row 8: Alonzo.hs:87-88 (the redeemer is an integer, not a bytestring: both REJECT)
#   row 9: Alonzo.hs:120-121 (a minting purpose is not a spend of the game: both REJECT)
#   row 10: Alonzo.hs:124-125 (a 200-byte secret: both ACCEPT)
#   row 11: Alonzo.hs:124-125 (a guess differing only in case: both REJECT)
#   row 12: Alonzo.hs:124-125 (the redeemer repeats the digest itself: both REJECT)
#!/usr/bin/env python3
"""Battery CU-141 Alonzo guessing game (FAITHFUL: digest equality exact).

Oracle: pinned Game/Alonzo.hs @ dbafa0ff. mkValidator accepts iff the
bare-bytes datum equals sha2_256 of the bare-bytes redeemer
(Alonzo.hs:120-125); GameParam and the script context are ignored.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-141-plutus-apps-use-case-game"
TAG = "cu141"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("ab" * 32)
PLAYER = bytes.fromhex("22" * 28)


def sha(b):
    return hashlib.sha256(b).digest()


def ctx(datum, redeemer):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, PLAYER, 5_000_000)],
                     outputs=[C.tx_out(PLAYER, 4_000_000)], tx_id=bytes.fromhex("77" * 32))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


def row(name, datum, redeemer, verdict):
    return (name, ctx(datum, redeemer), datum, redeemer, verdict, verdict)


SECRET = b"eagle"
LONG = bytes(range(200))
cases = [
    row("good guess", C.b(sha(SECRET)), C.b(SECRET), "accept"),  # Alonzo.hs:124-125
    row("wrong guess", C.b(sha(SECRET)), C.b(b"hawk"), "reject"),  # :124-125
    row("empty guess", C.b(sha(b"")), C.b(b""), "accept"),  # :124-125
    row("datum holds clear text", C.b(SECRET), C.b(SECRET), "reject"),  # :124-125
    row("truncated digest", C.b(sha(SECRET)[:31]), C.b(SECRET), "reject"),  # :124-125
    ("absent datum", ctx(None, C.b(SECRET)), None, C.b(SECRET), "reject", "reject"),  # :99,121
    row("datum is an integer", C.i(7), C.b(SECRET), "reject"),  # :82-83
    row("redeemer is an integer", C.b(sha(SECRET)), C.i(7), "reject"),  # :87-88
    ("minting purpose", C.script_context(C.tx_info(tx_id=bytes.fromhex("77" * 32)), C.b(SECRET), C.minting_script_info(PLAYER)), None, C.b(SECRET), "reject", "reject"),  # :120-121
    row("long secret", C.b(sha(LONG)), C.b(LONG), "accept"),  # :124-125
    row("case differs", C.b(sha(SECRET)), C.b(b"Eagle"), "reject"),  # :124-125
    row("redeemer repeats the digest", C.b(sha(SECRET)), C.b(sha(SECRET)), "reject"),  # :124-125
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
