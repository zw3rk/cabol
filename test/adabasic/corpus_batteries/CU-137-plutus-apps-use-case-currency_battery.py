# PROVENANCE (Wave 3c-2, open-world re-expression; mechanically checked):
#   unit: CU-137-plutus-apps-use-case-currency
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Currency.hs
#   fetched blob sha: ae909b0d70599994b98d80930695499a381e43af (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8583f2176221615bb54b33b6a437fd87150385b6fa8d0db8da41c893e11c3d28 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Currency.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting policies take no datum: checkPolicy reads only the txinfo and the ignored redeemer, Currency.hs:87-89)
#   redeemer: Currency.hs:109-111 KIND unit redeemer () (Constr tag 0 arity 0)
# WIRE-DATUM: none @ Currency.hs:87
# WIRE-REDEEMER: Constr(tags=0|1;arity=0|1) @ Currency.hs:109-111
#   row 1: Currency.hs:92-99
#   row 2: Currency.hs:101-108
#   row 3: Currency.hs:92-99
#   row 4: Currency.hs:92-99
#   row 5: Currency.hs:92-99
#   row 6: Currency.hs:92-99
#   row 7: Currency.hs:87
#   row 8: Currency.hs:101-108
#   row 9: Currency.hs:101-108
#   row 10: Currency.hs:92-99
#   row 11: Currency.hs:92-99
#   row 12: Currency.hs:108-112
#   row 13: Currency.hs:108-112
#   row 14: Currency.hs:87
#   row 15: Currency.hs:92-99
#   row 16: Currency.hs:101-108
#   row 17: Currency.hs:92-99
#!/usr/bin/env python3
"""Battery CU-137 one-shot currency (Wave 3c-2 open-world re-expression, FAITHFUL).

Oracle: pinned original Currency.hs @ dbafa0ff, checkPolicy (Currency.hs:87-104).
The policy mints exactly the expected value under the own currency symbol
(mintOK, :92-99) and spends the designated output (txOutputSpent, :101-108);
the redeemer (unit ()) is ignored (:87). The tested instance fixes one token
name and amount plus the designated output through the --params sidecar.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=5/5 rej=12/12 disclosed=0 rows=17.
"""
import json as _json
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys_path = os.path.join(W, "scripts/cost")
import sys
sys.path.insert(0, sys_path)
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-137-plutus-apps-use-case-currency"
TAG = "cu137"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

P = bytes.fromhex("ab" * 28)
FOREIGN = bytes.fromhex("ac" * 28)
REF_TXID = bytes.fromhex("13" * 32)
OTHER_TXID = bytes.fromhex("14" * 32)
TOKEN = b"TKN"
AMOUNT = 100

_sidecar = os.path.join(ART, "cu137.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"RefTxId": REF_TXID.hex(), "RefIdx": 7,
                "TokenName": TOKEN.hex(), "Amount": AMOUNT}, _f)


def addr():
    return C.Constr(0, (C.Constr(0, (C.b(bytes(28)),)), C.nothing()))


def txin(txid, idx):
    return C.Constr(0, (C.tx_out_ref(txid, idx),
                        C.Constr(0, (addr(), C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),)),
                                         C.Constr(0, ()), C.nothing()))))


def mint_of(*entries):
    by = {}
    for pol, name, q in entries:
        by.setdefault(pol, []).append((name, q))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for pol, toks in sorted(by.items())))


MINTING = C.minting_script_info(P)
UNIT_R = C.Constr(0, ())
NONUNIT_R = C.Constr(1, (C.i(7),))
CONSTR0_R = C.Constr(0, (C.i(5),))
SEED = txin(REF_TXID, 7)
OTHER = txin(OTHER_TXID, 0)
GOOD_MINT = mint_of((P, TOKEN, AMOUNT))


def mctx(inputs, redeemer, mint, purpose=None):
    info = C.tx_info(inputs=list(inputs), outputs=[],
                     mint=mint if mint is not None else C.empty_map(),
                     signatories=[])
    si = purpose if purpose is not None else MINTING
    return C.script_context(info, redeemer, si)


cases = [
    ("valid mint, seed spent", mctx([SEED], UNIT_R, GOOD_MINT), None, UNIT_R, "accept", "accept"),  # Currency.hs:92-99 expected value minted and designated output spent
    ("seed not spent", mctx([OTHER], UNIT_R, GOOD_MINT), None, UNIT_R, "reject", "reject"),  # Currency.hs:101-108 pending transaction must spend the designated output
    ("wrong token name", mctx([SEED], UNIT_R, mint_of((P, b"OTHER", AMOUNT))), None, UNIT_R, "reject", "reject"),  # Currency.hs:92-99 value minted different from expected
    ("wrong amount", mctx([SEED], UNIT_R, mint_of((P, TOKEN, AMOUNT + 1))), None, UNIT_R, "reject", "reject"),  # Currency.hs:92-99 value minted different from expected
    ("extra own-policy token", mctx([SEED], UNIT_R, mint_of((P, TOKEN, AMOUNT), (P, b"EXTRA", 1))), None, UNIT_R, "reject", "reject"),  # Currency.hs:92-99 expected == minted fails on the extra token
    ("foreign policy token alongside", mctx([SEED], UNIT_R, mint_of((P, TOKEN, AMOUNT), (FOREIGN, b"X", 3))), None, UNIT_R, "reject", "reject"),  # Currency.hs:92-99 expected == minted fails on the foreign policy
    ("non-unit redeemer with a valid mint", mctx([SEED], NONUNIT_R, GOOD_MINT), None, NONUNIT_R, "accept", "accept"),  # Currency.hs:87 the redeemer is ignored
    ("seed among other inputs", mctx([OTHER, SEED], UNIT_R, GOOD_MINT), None, UNIT_R, "accept", "accept"),  # Currency.hs:101-108 spendsOutput is existential over the inputs
    ("right txid, wrong index", mctx([txin(REF_TXID, 8)], UNIT_R, GOOD_MINT), None, UNIT_R, "reject", "reject"),  # Currency.hs:101-108 the designated index must be spent
    ("empty mint", mctx([SEED], UNIT_R, C.empty_map()), None, UNIT_R, "reject", "reject"),  # Currency.hs:92-99 an empty mint is not the expected value
    ("burn of the token", mctx([SEED], UNIT_R, mint_of((P, TOKEN, -AMOUNT))), None, UNIT_R, "reject", "reject"),  # Currency.hs:92-99 a burn is not the expected value
    ("spending purpose", mctx([SEED], UNIT_R, GOOD_MINT, purpose=C.spending_script_info(REF_TXID, 7, None)), None, UNIT_R, "reject", "reject"),  # Currency.hs:108-112 a minting policy script handles no spending purpose
    ("rewarding purpose", mctx([SEED], UNIT_R, GOOD_MINT, purpose=C.rewarding_script_info()), None, UNIT_R, "reject", "reject"),  # Currency.hs:108-112 a minting policy script handles no rewarding purpose
    ("constr-0 non-unit redeemer with a valid mint", mctx([SEED], CONSTR0_R, GOOD_MINT), None, CONSTR0_R, "accept", "accept"),  # Currency.hs:87 the redeemer shape is never inspected
    ("foreign-only mint", mctx([SEED], UNIT_R, mint_of((FOREIGN, b"X", 3))), None, UNIT_R, "reject", "reject"),  # Currency.hs:92-99 a foreign-only mint is not the expected value
    ("seed spent twice", mctx([SEED, SEED], UNIT_R, GOOD_MINT), None, UNIT_R, "accept", "accept"),  # Currency.hs:101-108 spendsOutput holds on duplicates
    ("short mint", mctx([SEED], UNIT_R, mint_of((P, TOKEN, AMOUNT - 1))), None, UNIT_R, "reject", "reject"),  # Currency.hs:92-99 a short mint is not the expected value
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
