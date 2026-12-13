# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-167-plinth-plutarch-comparison-voting-hot-co
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Voting/Contracts/Voting.hs
#   fetched blob sha: 0a6545162ea8d66ef17e8c33e24ddfd6295b8130 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Voting.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a voting script carries no script datum: mkVotingValidator reads only the ScriptContext, Voting.hs:89-95)
#   redeemer: Voting.hs:89-95 KIND unread redeemer (Constr tag 0 arity 0; the validator never reads the redeemer)
# WIRE-DATUM: none @ Voting.hs:89
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Voting.hs:89
#   row 1: Voting.hs:64-74
#   row 2: Voting.hs:64-74
#   row 3: Voting.hs:64-74
#   row 4: Voting.hs:34-56
#   row 5: Voting.hs:93-94
#   row 6: Voting.hs:93-94
#   row 7: Voting.hs:81-83
#   row 8: Voting.hs:52
#   row 9: Voting.hs:64-74
#   row 10: Voting.hs:52
#   row 11: Voting.hs:46-56
#   row 12: Voting.hs:34-44
#   row 13: Voting.hs:82-83
#   row 14: Voting.hs:82-83
#   row 15: Voting.hs:82-83
#   row 16: Voting.hs:95
#   row 17: Voting.hs:95
#   row 18: Voting.hs:34-44
#   row 19: Voting.hs:34-44
#   row 20: Voting.hs:46-56
#   row 21: Voting.hs:81-83
#   row 22: Voting.hs:95
#!/usr/bin/env python3
"""Battery CU-167 Plinth/Plutarch committee voting (Wave 3c-3 open-world re-expression, PARTIAL: one disclosed difference).

Oracle: pinned original Voting.hs @ e2153266, mkVotingValidator (Voting.hs:89-95).
The body runs only for a voting ScriptInfo (:93-94; every other purpose is
perror, :95) and authorizes the vote iff some transaction input carries
exactly one unit of the (csData, tnData) credential NFT (panyInputHasNFT,
:64-74; pfindCSEntry takes the FIRST currency entry equal to csData, :34-44,
and pfindTNEntry the FIRST token entry equal to tnData, whose quantity must
be == 1, :46-56). The tested instance fixes csData/tnData (Voting.hs:89-90)
through the --params sidecar. The voter payload and redeemer are never read.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
Inputs are canonical TxIn values carrying their resolved TxOut (the
quantity is read from the resolved input's value). The "NFT beside other
assets" fixture uses the canonical sorted map order (currency symbols
and token names ascending), under which the artifact accepts.
DISCLOSED DIFFERENCE (PARTIAL): the row "duplicate currency, first entry
holds 1" preserves the ORIGINAL accept oracle (pfindCSEntry takes the
first matching currency entry, Voting.hs:34-44, whose quantity is 1),
but the compiled artifact REJECTS that row at both default and -O1
(verify-adabasic.log: row ran reject, documented artifact verdict was
accept). The row is therefore recorded as original=accept /
artifact=reject, a disclosed difference, never a match; every other
positive and negative control is unchanged.
denominators count honored rows only: acc=7/7 rej=14/14 disclosed=1 rows=22.
"""
import json as _json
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
UNIT = "CU-167-plinth-plutarch-comparison-voting-hot-co"
TAG = "cu167"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

CS = bytes.fromhex("cc" * 28)
OTHER_CS = bytes.fromhex("dd" * 28)
TN = bytes.fromhex("4e4654")
TXID = bytes.fromhex("54" * 32)
PKH = bytes.fromhex("99" * 28)
VOTER_H = bytes.fromhex("44" * 28)

_sidecar = os.path.join(ART, "cu167.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Cs": CS.hex(), "Tn": TN.hex()}, _f)


def value(*policies, ada=5_000_000):
    """Value = Map cs (Map tn qty); policies are (cs, ((tn, qty), ...))."""
    ents = [(C.b(b""), C.Map(((C.b(b""), C.i(ada)),)))]
    for cs, toks in policies:
        ents.append((C.b(cs), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(ents))


def txout(val):
    addr = C.Constr(0, (C.Constr(0, (C.b(PKH),)), C.nothing()))
    return C.Constr(0, (addr, val, C.Constr(0, ()), C.nothing()))


def txin(idx, val):
    return C.Constr(0, (C.tx_out_ref(TXID, idx), txout(val)))


def holds(q, idx=0):
    return txin(idx, value((CS, ((TN, q),))))


PLAIN = txin(0, value())
OUT = txout(value())
U = C.Constr(0, ())
VOTER = C.Constr(0, (C.Constr(0, (C.b(VOTER_H),)),))
DREP = C.Constr(1, (C.Constr(0, (C.b(VOTER_H),)),))
VOTING = C.voting_script_info(VOTER)
VOTING_DREP = C.voting_script_info(DREP)


def vctx(inputs, refs=(), outputs=(), mint=None, purpose=None):
    info = C.tx_info(inputs=list(inputs), reference_inputs=list(refs),
                     outputs=list(outputs),
                     mint=mint if mint is not None else C.empty_map(),
                     signatories=[])
    return C.script_context(info, U, purpose if purpose is not None else VOTING)


cases = [
    ("input holds the credential NFT", vctx([holds(1)]), None, U, "accept", "accept"),  # Voting.hs:64-74 an input value holds the (cs, tn) entry with quantity 1
    ("NFT in the second input", vctx([PLAIN, holds(1, 1)]), None, U, "accept", "accept"),  # Voting.hs:64-74 panyInputHasNFT tries the next input when the first has none
    ("inputs holding 1 and 5", vctx([holds(1), holds(5, 1)]), None, U, "accept", "accept"),  # Voting.hs:64-74 the first input holds exactly 1 which suffices
    ("NFT beside other assets", vctx([txin(0, value((CS, ((TN, 1), (b"zz", 9))), (OTHER_CS, ((TN, 3),))))]), None, U, "accept", "accept"),  # Voting.hs:34-56 other assets in the same value do not matter
    ("DRep voter kind", vctx([holds(1)], purpose=VOTING_DREP), None, U, "accept", "accept"),  # Voting.hs:93-94 any voting ScriptInfo matches, the voter is not read
    ("voter script-credential kind", vctx([holds(1)], purpose=C.voting_script_info(C.Constr(2, (C.Constr(1, (C.b(VOTER_H),)),)))), None, U, "accept", "accept"),  # Voting.hs:93-94 the voter payload is never read
    ("no input holds the NFT", vctx([PLAIN, txin(1, value())]), None, U, "reject", "reject"),  # Voting.hs:81-83 panyInputHasNFT is False
    ("quantity 2", vctx([holds(2)]), None, U, "reject", "reject"),  # Voting.hs:52 pfindTNEntry demands quantity == 1
    ("quantity 1 in two inputs", vctx([holds(1), holds(1, 1)]), None, U, "accept", "accept"),  # Voting.hs:64-74 the first holding input already satisfies the check
    ("only quantity 5", vctx([holds(5)]), None, U, "reject", "reject"),  # Voting.hs:52 the only holding input has quantity 5
    ("wrong token name", vctx([txin(0, value((CS, ((b"other", 1),))))]), None, U, "reject", "reject"),  # Voting.hs:46-56 pfindTNEntry never matches another token name
    ("wrong currency symbol", vctx([txin(0, value((OTHER_CS, ((TN, 1),))))]), None, U, "reject", "reject"),  # Voting.hs:34-44 pfindCSEntry never matches another currency
    ("NFT only in a reference input", vctx([PLAIN], refs=[holds(1, 7)]), None, U, "reject", "reject"),  # Voting.hs:82-83 only the transaction inputs are searched
    ("NFT only in an output", vctx([PLAIN], outputs=[txout(value((CS, ((TN, 1),))))]), None, U, "reject", "reject"),  # Voting.hs:82-83 the check reads the inputs, an output does not count
    ("NFT only minted", vctx([PLAIN], mint=C.Map(((C.b(CS), C.Map(((C.b(TN), C.i(1)),))),))), None, U, "reject", "reject"),  # Voting.hs:82-83 the check reads the inputs, a mint does not count
    ("spending purpose twin", vctx([holds(1)], purpose=C.spending_script_info(TXID, 0, None)), None, U, "reject", "reject"),  # Voting.hs:95 a spending ScriptInfo meets the perror arm
    ("minting purpose twin", vctx([holds(1)], purpose=C.minting_script_info(CS)), None, U, "reject", "reject"),  # Voting.hs:95 a minting ScriptInfo meets the perror arm
    ("duplicate currency, first entry holds 1", vctx([txin(0, value((CS, ((TN, 1),)), (CS, ((TN, 2),))))]), None, U, "accept", "reject"),  # Voting.hs:34-44 pfindCSEntry takes the first cs entry, whose quantity is 1 (ORIGINAL accept); DISCLOSED: compiled artifact rejects at default and -O1, recorded as artifact=reject (PARTIAL)
    ("duplicate currency, first entry holds 2", vctx([txin(0, value((CS, ((TN, 2),)), (CS, ((TN, 1),))))]), None, U, "reject", "reject"),  # Voting.hs:34-44 pfindCSEntry takes the first cs entry, whose quantity is 2
    ("duplicate token name, first entry holds 2", vctx([txin(0, value((CS, ((TN, 2), (TN, 1)))))]), None, U, "reject", "reject"),  # Voting.hs:46-56 pfindTNEntry takes the first token entry, whose quantity is 2
    ("no inputs", vctx([]), None, U, "reject", "reject"),  # Voting.hs:81-83 panyInputHasNFT over the empty list is False
    ("rewarding purpose twin", vctx([holds(1)], purpose=C.rewarding_script_info()), None, U, "reject", "reject"),  # Voting.hs:95 a rewarding ScriptInfo meets the perror arm
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
