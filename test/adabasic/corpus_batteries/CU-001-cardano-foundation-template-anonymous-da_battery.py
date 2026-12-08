# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-001-cardano-foundation-template-anonymous-da
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : anonymous-data/onchain/aiken/validators/anonymous-data.ak
#   fetched blob sha: d1eeb83398c6327f2880228ddeebf0fa4b265791 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# anonymous-data.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (source ignores _datum_opt: Option<Data>, anonymous-data.ak:44)
#   redeemer: none (both handlers take a bare ByteArray redeemer, id at anonymous-data.ak:17 and nonce at anonymous-data.ak:45; no record type is declared)
# WIRE-DATUM: Constr(tags=0;arity=0)|none @ anonymous-data.ak:44
# WIRE-REDEEMER: bytes|int @ anonymous-data.ak:17-45
#   row 1: anonymous-data.ak:56-59
#   row 2: anonymous-data.ak:56
#   row 3: anonymous-data.ak:44
#   row 4: anonymous-data.ak:51
#   row 5: anonymous-data.ak:58
#   row 6: anonymous-data.ak:53
#   row 7: anonymous-data.ak:58
#   row 8: anonymous-data.ak:56-58
#   row 9: anonymous-data.ak:56
#   row 10: anonymous-data.ak:58
#   row 11: anonymous-data.ak:53
#   row 12: anonymous-data.ak:53
#   row 13: anonymous-data.ak:53
#   row 14: anonymous-data.ak:53
#   row 15: anonymous-data.ak:51
#   row 16: anonymous-data.ak:45
#   row 17: anonymous-data.ak:62-64
#   row 18: anonymous-data.ak:62-64
#   row 19: anonymous-data.ak:17-36
#   row 20: anonymous-data.ak:30
#   row 21: anonymous-data.ak:20
#   row 22: anonymous-data.ak:20
#   row 23: anonymous-data.ak:20
#   row 24: anonymous-data.ak:24-35
#   row 25: anonymous-data.ak:30
#!/usr/bin/env python3
"""Battery CU-001 anonymous-data (Wave 3c-2 open-world re-expression, FAITHFUL).

Oracle: pinned original anonymous-data.ak @ cbc86fc5 (vodka helpers read
from sidan-lab/vodka 0.1.23, Value helpers from aiken-lang/stdlib
v3.1.0, the dependency versions in the template's aiken.toml). The
validator has a mint handler (:17-37, commit) and a spend handler
(:43-60, reveal); anything else fails (else, :62-64). The spend handler
ignores _datum_opt (:44), takes the nonce ByteArray redeemer (:45),
locates the spent input (:51), requires its non-Ada value to be exactly
one entry of quantity one (:53, value_tokens) and some signer with
blake2b_256(pkh ++ nonce) == the entry's asset name (:56-59).

The MULTI artifact hosts CASE SPENDING (reveal) and CASE MINTING
(commit, anonymous-data.ak:17-37): the id token is minted exactly once
under the own policy and some output carries it with an inline datum.
Every mint row matches (orig == art). Spending rows carry the
original's verdict.
"""
import hashlib
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-001-cardano-foundation-template-anonymous-da"
TAG = "cu001"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

KEY = bytes([0x11]) * 28
KEY2 = bytes([0x12]) * 28
STRANGER = bytes([0x99]) * 28
NONCE = b"nonce-1"
POL = bytes([0x05]) * 28
POL2 = bytes([0x06]) * 28
SCRIPT = bytes([0x01]) * 28
TXID = bytes.fromhex("01" * 32)
OTHER_TXID = bytes.fromhex("02" * 32)


def blake(b):
    return hashlib.blake2b(b, digest_size=32).digest()


ID = blake(KEY + NONCE)
ID_EMPTY_NONCE = blake(KEY)
ID2 = blake(KEY2 + b"other")


def script_address():
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))


def value(lovelace, *assets):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


NO_DATUM = C.Constr(0, ())


def out(address, val, datum=NO_DATUM):
    return C.Constr(0, (address, val, datum, C.nothing()))


def in_with(v, tx=TXID):
    return C.Constr(0, (C.tx_out_ref(tx, 0), out(script_address(), v)))


COMMIT_VALUE = value(2_000_000, (POL, ((ID, 1),)))
OTHER_IN = C.Constr(0, (C.tx_out_ref(OTHER_TXID, 4), out(script_address(), value(1_000_000))))


def ctx(signers=(KEY,), v=COMMIT_VALUE, redeemer=None, datum=None, inputs=None,
        purpose=None, outputs=(), mint=None):
    r = C.b(NONCE) if redeemer is None else redeemer
    info = C.tx_info(inputs=[in_with(v)] if inputs is None else inputs,
                     outputs=list(outputs), mint=mint, signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, r, si)


def mctx(redeemer, mint, outputs):
    info = C.tx_info(outputs=list(outputs), mint=mint)
    return C.script_context(info, redeemer, C.minting_script_info(POL))


RN = C.b(NONCE)
RI = C.i(7)
D0 = C.Constr(0, ())
CARRIER = value(2_000_000, (POL, ((ID, 1),)))
COMMIT_MINT = C.mint_value(POL, ID, 1)
INLINE = C.Constr(2, (C.i(99),))
RID = C.b(ID)

cases = [
    ("reveal: signer reconstructs the committed id", ctx(), None, RN, "accept", "accept"),  # anonymous-data.ak:56-59 blake2b_256(pkh ++ nonce) == id
    ("reveal: matching signer among others", ctx(signers=(STRANGER, KEY)), None, RN, "accept", "accept"),  # anonymous-data.ak:56 list.any over signers
    ("reveal: spent datum present, ignored", ctx(datum=D0), D0, RN, "accept", "accept"),  # anonymous-data.ak:44 _datum_opt ignored
    ("reveal: unrelated input listed first", ctx(inputs=[OTHER_IN, in_with(COMMIT_VALUE)]), None, RN, "accept", "accept"),  # anonymous-data.ak:51 find_input by output reference
    ("reveal: empty nonce commitment", ctx(v=value(2_000_000, (POL, ((ID_EMPTY_NONCE, 1),))), redeemer=C.b(b"")), None, C.b(b""), "accept", "accept"),  # anonymous-data.ak:58 concat with an empty nonce
    ("reveal: second key and nonce pair", ctx(signers=(KEY2,), v=value(2_000_000, (POL2, ((ID2, 1),))), redeemer=C.b(b"other")), None, C.b(b"other"), "accept", "accept"),  # anonymous-data.ak:53 any policy is accepted
    ("reveal: wrong nonce", ctx(redeemer=C.b(b"nonce-2")), None, C.b(b"nonce-2"), "reject", "reject"),  # anonymous-data.ak:58 hash differs from committed id
    ("reveal: signer is not the committed key", ctx(signers=(STRANGER,)), None, RN, "reject", "reject"),  # anonymous-data.ak:56-58 no signer matches
    ("reveal: no signers", ctx(signers=()), None, RN, "reject", "reject"),  # anonymous-data.ak:56 list.any over an empty list
    ("reveal: nonce and key concatenated in the wrong order", ctx(v=value(2_000_000, (POL, ((blake(NONCE + KEY), 1),)))), None, RN, "reject", "reject"),  # anonymous-data.ak:58 concat(pkh, nonce) order
    ("reveal: spent value holds only Ada", ctx(v=value(2_000_000)), None, RN, "reject", "reject"),  # anonymous-data.ak:53 expect [(_, id, 1)] fails on []
    ("reveal: committed token quantity two", ctx(v=value(2_000_000, (POL, ((ID, 2),)))), None, RN, "reject", "reject"),  # anonymous-data.ak:53 quantity pattern 1
    ("reveal: two names under the policy", ctx(v=value(2_000_000, (POL, ((ID, 1), (b"extra", 1))))), None, RN, "reject", "reject"),  # anonymous-data.ak:53 exactly one entry
    ("reveal: two policies hold a token", ctx(v=value(2_000_000, (POL, ((ID, 1),)), (POL2, ((b"x", 1),)))), None, RN, "reject", "reject"),  # anonymous-data.ak:53 exactly one entry
    ("reveal: spent input missing", ctx(inputs=[OTHER_IN]), None, RN, "reject", "reject"),  # anonymous-data.ak:51 expect Some(own_input)
    ("reveal: redeemer is an integer", ctx(redeemer=RI), None, RI, "reject", "reject"),  # anonymous-data.ak:45 nonce: ByteArray cast
    ("rewarding purpose", ctx(purpose=C.rewarding_script_info()), None, RN, "reject", "reject"),  # anonymous-data.ak:62-64 else(_) fail
    ("certifying purpose", ctx(purpose=C.certifying_script_info()), None, RN, "reject", "reject"),  # anonymous-data.ak:62-64 else(_) fail
    ("commit (minting): id token minted with an inline datum", mctx(RID, COMMIT_MINT, [out(script_address(), CARRIER, INLINE)]), None, RID, "accept", "accept"),  # anonymous-data.ak:17-37 commit mint arm accepts
    ("commit (minting): carrying output without datum", mctx(RID, COMMIT_MINT, [out(script_address(), CARRIER)]), None, RID, "reject", "reject"),  # anonymous-data.ak:30 expect InlineDatum fails
    ("commit (minting): token not minted", mctx(RID, C.empty_map(), [out(script_address(), CARRIER, INLINE)]), None, RID, "reject", "reject"),  # anonymous-data.ak:20 token_minted fails
    ("commit (minting): token quantity two", mctx(RID, C.mint_value(POL, ID, 2), [out(script_address(), CARRIER, INLINE)]), None, RID, "reject", "reject"),  # anonymous-data.ak:20 token_minted quantity one
    ("commit (minting): redeemer id differs from minted name", mctx(C.b(bytes([9]) * 28), COMMIT_MINT, [out(script_address(), CARRIER, INLINE)]), None, C.b(bytes([9]) * 28), "reject", "reject"),  # anonymous-data.ak:20 token name must be the redeemer id
    ("commit (minting): first carrier lacks inline datum", mctx(RID, COMMIT_MINT, [out(script_address(), CARRIER), out(script_address(), CARRIER, INLINE)]), None, RID, "reject", "reject"),  # anonymous-data.ak:24-35 list.find takes the first carrier
    ("commit (minting): carrier output has datum hash", mctx(RID, COMMIT_MINT, [C.Constr(0, (script_address(), CARRIER, C.Constr(1, (C.b(bytes(28)),)), C.nothing()))]), None, RID, "reject", "reject"),  # anonymous-data.ak:30 InlineDatum expected
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
