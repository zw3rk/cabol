# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-152-plutus-apps-use-case-token-account
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs
#   fetched blob sha: d4e4fcca2d0a100591d29337be1cf3cc4d1f3768 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# TokenAccount.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: TokenAccount.hs:77-78 KIND unit datum () (Constr tag 0 arity 0)
#   redeemer: TokenAccount.hs:77-78 KIND unit redeemer () (Constr tag 0 arity 0)
# WIRE-DATUM: Constr(tags=0;arity=0|1)|int|none @ TokenAccount.hs:77-78
# WIRE-REDEEMER: Constr(tags=0;arity=0|1)|int @ TokenAccount.hs:77-78
#   row 1: TokenAccount.hs:128-129
#   row 2: TokenAccount.hs:128-129
#   row 3: TokenAccount.hs:128-129
#   row 4: TokenAccount.hs:128-129
#   row 5: TokenAccount.hs:128-129
#   row 6: TokenAccount.hs:128-129
#   row 7: TokenAccount.hs:128-129
#   row 8: TokenAccount.hs:123-125
#   row 9: TokenAccount.hs:123-125
#   row 10: TokenAccount.hs:128-129
#   row 11: TokenAccount.hs:128-129
#   row 12: TokenAccount.hs:128-129
#   row 13: TokenAccount.hs:77-78
#   row 14: TokenAccount.hs:77-78
#   row 15: TokenAccount.hs:77-78
#   row 16: TokenAccount.hs:77-78
#   row 17: TokenAccount.hs:131-136
#   row 18: TokenAccount.hs:131-136
#!/usr/bin/env python3
"""Battery CU-152 plutus-apps TokenAccount (Wave 3c-3 open-world re-expression, FAITHFUL).

Oracle: pinned original TokenAccount.hs @ dbafa0ff, validate (TokenAccount.hs:128-129):
validate account _ _ ptx = valueSpent (scriptContextTxInfo ptx) `geq` accountToken account,
accountToken = assetClassValue currency 1 (:123-125). valueSpent is the sum of
the resolved outputs of every transaction input (no reference inputs, mint, or
outputs), so the validator accepts exactly when the inputs hold >= 1 unit of the
account asset class. The account asset class (:69) is the instance, delivered as the
typed PARAMETERs Cur/Tok through the --params sidecar. Datum and redeemer are
() (:77-78). Rows feed only unit values of tag 0 (the zero-field constructor);
data of other constructor tags with no fields is not fed, so the strictness of
the artifact on such values is not claimed either way.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=6/6 rej=12/12 disclosed=0 rows=18.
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
UNIT = "CU-152-plutus-apps-use-case-token-account"
TAG = "cu152"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

CUR = bytes.fromhex("77" * 28)
TOK = b"account"
OTHER_TOK = b"other"
OTHER_CUR = bytes.fromhex("66" * 28)
WALLET = bytes.fromhex("99" * 28)
SCRIPT = bytes.fromhex("5c" * 28)
TXID = bytes.fromhex("54" * 32)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu152.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Cur": CUR.hex(), "Tok": TOK.hex()}, _f)

U = C.Constr(0, ())
D0 = U


def value(*assets, lovelace=3_000_000):
    """Value Map: lovelace first, then (policy, name, qty) entries sorted by policy."""
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, name, q in sorted(assets):
        pairs.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(pairs))


def txout(val, pkh=WALLET):
    addr = C.Constr(0, (C.Constr(0, (C.b(pkh),)), C.nothing()))
    return C.Constr(0, (addr, val, C.Constr(0, ()), C.nothing()))


def txin(idx, val, script=False):
    addr = C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)) if script else C.Constr(0, (C.b(WALLET),)), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, idx),
                        C.Constr(0, (addr, val, C.Constr(0, ()), C.nothing()))))


TOKEN1 = (CUR, TOK, 1)
OWN = txin(0, value(TOKEN1), script=True)
PLAIN = txin(1, value())


def sctx(inputs, redeemer=U, dat=D0, refs=(), outputs=(), mint=None, purpose=None):
    info = C.tx_info(inputs=list(inputs), reference_inputs=list(refs),
                     outputs=list(outputs), mint=mint, signatories=[WALLET],
                     tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


cases = [
    ("token in own script input", sctx([OWN]), D0, U, "accept", "accept"),  # TokenAccount.hs:128-129 valueSpent holds the account token
    ("token in second input", sctx([txin(0, value(), script=True), txin(1, value(TOKEN1))]), D0, U, "accept", "accept"),  # TokenAccount.hs:128-129 valueSpent sums every input
    ("token quantity 3", sctx([txin(0, value((CUR, TOK, 3)), script=True)]), D0, U, "accept", "accept"),  # TokenAccount.hs:128-129 geq holds for 3 >= 1
    ("token split over two inputs", sctx([txin(0, value(TOKEN1), script=True), txin(1, value(TOKEN1))]), D0, U, "accept", "accept"),  # TokenAccount.hs:128-129 valueSpent adds 1 + 1 >= 1
    ("token with other assets", sctx([txin(0, value((OTHER_CUR, OTHER_TOK, 7), TOKEN1), script=True)]), D0, U, "accept", "accept"),  # TokenAccount.hs:128-129 other assets do not matter to geq
    ("token in input with outputs present", sctx([OWN], outputs=[txout(value())]), D0, U, "accept", "accept"),  # TokenAccount.hs:128-129 outputs are not checked
    ("no token in any input", sctx([txin(0, value(), script=True), PLAIN]), D0, U, "reject", "reject"),  # TokenAccount.hs:128-129 valueSpent lacks the account token
    ("same currency, other token name", sctx([txin(0, value((CUR, OTHER_TOK, 1)), script=True)]), D0, U, "reject", "reject"),  # TokenAccount.hs:123-125 the account asset class names the token
    ("same token name, other currency", sctx([txin(0, value((OTHER_CUR, TOK, 1)), script=True)]), D0, U, "reject", "reject"),  # TokenAccount.hs:123-125 the account asset class names the currency
    ("token only minted", sctx([txin(0, value(), script=True)], mint=C.mint_value(CUR, TOK, 1)), D0, U, "reject", "reject"),  # TokenAccount.hs:128-129 valueSpent reads inputs, a mint does not count
    ("token only in a reference input", sctx([txin(0, value(), script=True)], refs=[txin(2, value(TOKEN1))]), D0, U, "reject", "reject"),  # TokenAccount.hs:128-129 valueSpent reads spent inputs, not reference inputs
    ("token only in an output", sctx([txin(0, value(), script=True)], outputs=[txout(value(TOKEN1))]), D0, U, "reject", "reject"),  # TokenAccount.hs:128-129 valueSpent reads inputs, an output does not count
    ("integer datum", sctx([OWN], dat=C.i(3)), C.i(3), U, "reject", "reject"),  # TokenAccount.hs:77-78 the datum is the unit type ()
    ("datum with a field", sctx([OWN], dat=C.Constr(0, (C.i(1),))), C.Constr(0, (C.i(1),)), U, "reject", "reject"),  # TokenAccount.hs:77-78 the datum is the unit type ()
    ("integer redeemer", sctx([OWN], redeemer=C.i(5)), D0, C.i(5), "reject", "reject"),  # TokenAccount.hs:77-78 the redeemer is the unit type ()
    ("redeemer with a field", sctx([OWN], redeemer=C.Constr(0, (C.i(1),))), D0, C.Constr(0, (C.i(1),)), "reject", "reject"),  # TokenAccount.hs:77-78 the redeemer is the unit type ()
    ("minting purpose", sctx([OWN], purpose=C.minting_script_info(CUR)), None, U, "reject", "reject"),  # TokenAccount.hs:131-136 typedValidator is a spending validator only
    ("rewarding purpose", sctx([OWN], purpose=C.rewarding_script_info()), None, U, "reject", "reject"),  # TokenAccount.hs:131-136 typedValidator is a spending validator only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
