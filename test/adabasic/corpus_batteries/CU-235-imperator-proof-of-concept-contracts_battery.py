# PROVENANCE (Wave 3c, open-world re-expression; mechanically checked):
#   unit: CU-235-imperator-proof-of-concept-contracts
#   original: OpShin/imperator @ d9e7464b39f5cd9dec57b680ad29d1f57b31a8c2 : examples/validator/validator.pluto
#   fetched blob sha: 2eabd2520c7840f3add29e6e6ec23ad21386348f (origin: github; == ledger original.blob_sha)
#   source sha256: 177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# validator.pluto, a single compiled line; its readable twin validator.imp at
# the same pinned commit carries the source lines cited in the row notes;
# one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: validator.pluto:1-1 KIND bare ByteString key hash compared with ==d (first ABI argument pkh, not a Constr record; validator.imp:1,8)
#   redeemer: none (the second ABI argument is the ignored `_`; validator.pluto:1-1 never reads it, validator.imp:1)
# WIRE-DATUM: bytes|Constr(tags=0;arity=1)|int @ validator.pluto:1
# WIRE-REDEEMER: Constr(tags=0|5;arity=0)|bytes @ validator.pluto:1
#   row 1: validator.pluto:1
#   row 2: validator.pluto:1
#   row 3: validator.pluto:1
#   row 4: validator.pluto:1
#   row 5: validator.pluto:1
#   row 6: validator.pluto:1
#   row 7: validator.pluto:1
#   row 8: validator.pluto:1
#   row 9: validator.pluto:1
#   row 10: validator.pluto:1
#   row 11: validator.pluto:1
#   row 12: validator.pluto:1
#   row 13: validator.pluto:1
#!/usr/bin/env python3
"""Battery CU-235 Imperator proof of concept (Wave 3c open-world re-expression, FAITHFUL).

Oracle: pinned original validator.pluto @ d9e7464b (compiled output of
validator.imp main(pkh, _, ctx)): the datum is the bare key-hash Data
(validator.imp:1), the signatories are read at the TxInfo signatory
field (validator.imp:2-3), every signatory that is Data-equal to the
key is counted (validator.imp:6-12, `=d`), and the run fails unless the
count is at least one (validator.imp:13-16). A bare Data key never
equals a Constr or an integer, so those datums reject (validator.imp:8).
The redeemer is the ignored second argument (validator.imp:1).
Spending-only rows: the pluto program takes three arguments
(validator.pluto:1), the spending ABI.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=6/6 rej=7/7 disclosed=0 rows=13.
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
UNIT = "CU-235-imperator-proof-of-concept-contracts"
TAG = "cu235"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

A = bytes.fromhex("a1" * 28)
X = bytes.fromhex("5c" * 28)
TXID = bytes.fromhex("11" * 32)
U = C.Constr(0, ())
TAG5 = C.Constr(5, ())
VAL = C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(10000), True), C.bound(C.finite(20000), False)))


def txin():
    addr = C.Constr(0, (C.Constr(0, (C.b(bytes(28)),)), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, 0),
                        C.Constr(0, (addr, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(5_000_000)),))),)),
                                     C.Constr(0, ()), C.nothing()))))


def txout():
    addr = C.Constr(0, (C.Constr(0, (C.b(bytes(28)),)), C.nothing()))
    return C.Constr(0, (addr, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(1_000_000)),))),)),
                        C.Constr(0, ()), C.nothing()))


IN = txin()


def sctx(redeemer, dat, signers, outputs=()):
    info = C.tx_info(inputs=[IN], outputs=list(outputs),
                     signatories=list(signers), validity=VAL)
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, dat))


DA = C.b(A)
REC_A = C.Constr(0, (C.b(A),))
cases = [
    ("bare key datum, key holder signs", sctx(U, DA, [A]), DA, U, "accept", "accept"),  # validator.pluto:1 one signatory ==d the key, valid_sigs=1 (validator.imp:6-16)
    ("bare key datum, key holder co-signs", sctx(U, DA, [X, A]), DA, U, "accept", "accept"),  # validator.pluto:1 one ==d match suffices (validator.imp:13)
    ("bare key datum, stranger signs", sctx(U, DA, [X]), DA, U, "reject", "reject"),  # validator.pluto:1 no match, valid_sigs <i 1 (validator.imp:13-16)
    ("bare key datum, nobody signs", sctx(U, DA, []), DA, U, "reject", "reject"),  # validator.pluto:1 valid_sigs=0 (validator.imp:13-16)
    ("record datum Constr 0 [key], key holder signs", sctx(U, REC_A, [A]), REC_A, U, "reject", "reject"),  # validator.pluto:1 Constr ==d bytes is False (validator.imp:8)
    ("record datum Constr 0 [key], stranger signs", sctx(U, REC_A, [X]), REC_A, U, "reject", "reject"),  # validator.pluto:1 no ==d match (validator.imp:13-16)
    ("integer datum, key holder signs", sctx(U, C.i(7), [A]), C.i(7), U, "reject", "reject"),  # validator.pluto:1 Int ==d bytes is False (validator.imp:8)
    ("tag-5 redeemer ignored", sctx(TAG5, DA, [A]), DA, TAG5, "accept", "accept"),  # validator.pluto:1 the second argument is `_` (validator.imp:1)
    ("bytes redeemer ignored", sctx(C.b(b"claim"), DA, [A]), DA, C.b(b"claim"), "accept", "accept"),  # validator.pluto:1 the second argument is `_` (validator.imp:1)
    ("key holder listed twice", sctx(U, DA, [A, A]), DA, U, "accept", "accept"),  # validator.pluto:1 count 2 >= 1 (validator.imp:10,13)
    ("signer key extends the datum key", sctx(U, DA, [A + b"\x00"]), DA, U, "reject", "reject"),  # validator.pluto:1 ==d is exact byte equality (validator.imp:8)
    ("empty bare datum, key holder signs", sctx(U, C.b(b""), [A]), C.b(b""), U, "reject", "reject"),  # validator.pluto:1 empty key matches no 28-byte signatory (validator.imp:8)
    ("outputs present do not matter", sctx(U, DA, [A], outputs=[txout()]), DA, U, "accept", "accept"),  # validator.pluto:1 outputs are never read (validator.imp:1-17)
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
