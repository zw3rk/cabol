# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-095-mesh-nft-minting-machine
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/plutus-nft/aiken-workspace/validators/plutus_nft.ak
#   fetched blob sha: 3db5250e6d74b1b4a65c62abc37f30d594b62799 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b77aab8e9233eba372a68d4e5d3a9d5624d69fb4429e20b433d9751dbbdf2021 (== SOURCE.md / .abas header)
# DEPLOYMENT: the validator is parameterised over collection_name and oracle_nft (plutus_nft.ak:18); the battery
# instantiates collection_name = "collection" and oracle_nft = 0xa0*28 through the --params sidecar
# (CollectionName, OracleNft), generated at runtime below.
# LIBRARY: vodka_converter / vodka_inputs / vodka_mints and the oracle module are outside the pinned snapshot;
# the file's own tests (plutus_nft.ak:43-160) fix the success and failure shapes of the first seven rows.
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the mint handler takes no datum, plutus_nft.ak:19; the OracleDatum rides an input, :24-25)
#   redeemer: plutus_nft.ak:13-16 KIND MintPolarity = RMint Constr 0 [] | RBurn Constr 1 []
# WIRE-DATUM: none @ plutus_nft.ak:19
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0) @ plutus_nft.ak:13-16
#   row 1: plutus_nft.ak:43-64
#   row 2: plutus_nft.ak:66-87
#   row 3: plutus_nft.ak:89-111
#   row 4: plutus_nft.ak:113-123
#   row 5: plutus_nft.ak:125-135
#   row 6: plutus_nft.ak:137-147
#   row 7: plutus_nft.ak:149-160
#   row 8: plutus_nft.ak:26-31
#   row 9: plutus_nft.ak:26-31
#   row 10: plutus_nft.ak:26-31
#   row 11: plutus_nft.ak:26-31
#   row 12: plutus_nft.ak:26-31
#   row 13: plutus_nft.ak:26-31
#   row 14: plutus_nft.ak:26-31
#   row 15: plutus_nft.ak:26-31
#   row 16: plutus_nft.ak:31
#   row 17: plutus_nft.ak:31
#   row 18: plutus_nft.ak:23
#   row 19: plutus_nft.ak:23
#   row 20: plutus_nft.ak:24
#   row 21: plutus_nft.ak:24
#   row 22: plutus_nft.ak:31
#   row 23: plutus_nft.ak:31
#   row 24: plutus_nft.ak:25
#   row 25: plutus_nft.ak:23
#   row 26: plutus_nft.ak:13-16
#   row 27: plutus_nft.ak:34
#   row 28: plutus_nft.ak:34
#   row 29: plutus_nft.ak:38-40
#!/usr/bin/env python3
"""Value battery CU-095 Mesh NFT minting machine (adabasic).

Oracle: pinned plutus_nft.ak @ bb18f613. RMint needs exactly one oracle-NFT
input with an inline OracleDatum, and mints exactly one token (quantity 1)
named collection_name ++ " (" ++ decimal(count) ++ ")" under the own policy;
RBurn rejects any non-negative own-policy mint entry. The first seven rows
are the file's own tests (plutus_nft.ak:43-160). The vodka helpers are
outside the pinned snapshot; rows use their documented meaning (and the
decimal digits of a non-negative count).
Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=12/12 rej=17/17 disclosed=0 rows=29.
"""
import json as _json
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-095-mesh-nft-minting-machine"
TAG = "cu095"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

COLL = b"collection"
ORACLE = bytes.fromhex("a0" * 28)
POL = bytes.fromhex("11" * 28)
FOREIGN = bytes.fromhex("22" * 28)
SH = bytes.fromhex("33" * 28)
USER = bytes.fromhex("55" * 28)
TX0 = bytes.fromhex("aa" * 32)
TX1 = bytes.fromhex("ab" * 32)
TXID = bytes.fromhex("bb" * 32)
SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
FEE_ADDR = C.ledger_address(USER)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu095.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"CollectionName": COLL.hex(), "OracleNft": ORACLE.hex()}, _f)


def oracle_datum(count):
    return C.Constr(0, (C.i(count) if isinstance(count, int) else count, C.i(1_000_000), FEE_ADDR))


def value(oracle=True):
    e = [(C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),)))]
    if oracle:
        e.append((C.b(ORACLE), C.Map(((C.b(b""), C.i(1)),))))
    return C.Map(tuple(e))


def txin(tx, idx, addr, val, dat=None):
    out = C.Constr(0, (addr, val, C.Constr(0, ()) if dat is None else dat, C.nothing()))
    return C.Constr(0, (C.tx_out_ref(tx, idx), out))


def oracle_in(count, tx=TX0, dat=None):
    return txin(tx, 0, SCRIPT_ADDR, value(), C.Constr(2, (oracle_datum(count),)) if dat is None else dat)


def name(n):
    return COLL + b" (" + str(n).encode() + b")"


def mint(*entries):
    """entries: (policy, name, qty) in policy order."""
    by = {}
    for p, n, q in entries:
        by.setdefault(p, []).append((n, q))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))) for p, toks in by.items()))


MINT, BURN = C.Constr(0, ()), C.Constr(1, ())
R2 = C.Constr(2, ())


def ctx(inputs, minted, red, info=None):
    tx = C.tx_info(inputs=list(inputs), mint=minted, tx_id=TXID)
    return C.script_context(tx, red, C.minting_script_info(POL) if info is None else info)


cases = [
    ("mint count 0", ctx([oracle_in(0)], mint((POL, name(0), 1)), MINT), None, MINT, "accept", "accept"),  # plutus_nft.ak:43-64 success_mint
    ("mint wrong name", ctx([oracle_in(0)], mint((POL, name(1), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:66-87 fail_mint_with_incorrect_name
    ("mint mixed with oracle policy", ctx([oracle_in(0)], mint((POL, name(0), 1), (ORACLE, name(0), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:89-111 fail_mint_with_mix
    ("burn", ctx([], mint((POL, b"", -1)), BURN), None, BURN, "accept", "accept"),  # plutus_nft.ak:113-123 success_burn
    ("burn two negative own entries", ctx([], mint((POL, b"", -1), (POL, b"x", -1)), BURN), None, BURN, "accept", "accept"),  # plutus_nft.ak:125-135 success_burn_with_other_minting
    ("burn with positive mint", ctx([], mint((POL, b"", 1)), BURN), None, BURN, "reject", "reject"),  # plutus_nft.ak:137-147 fail_burn_with_mint
    ("burn mixed signs", ctx([], mint((POL, b"", -1), (POL, b"1", 1)), BURN), None, BURN, "reject", "reject"),  # plutus_nft.ak:149-160 fail_burn_with_mix
    ("mint count 7", ctx([oracle_in(7)], mint((POL, name(7), 1)), MINT), None, MINT, "accept", "accept"),  # plutus_nft.ak:26-31 a single digit below ten
    ("mint count 10", ctx([oracle_in(10)], mint((POL, name(10), 1)), MINT), None, MINT, "accept", "accept"),  # plutus_nft.ak:26-31 two digits
    ("mint count 100", ctx([oracle_in(100)], mint((POL, name(100), 1)), MINT), None, MINT, "accept", "accept"),  # plutus_nft.ak:26-31 three digits
    ("mint count 123456", ctx([oracle_in(123456)], mint((POL, name(123456), 1)), MINT), None, MINT, "accept", "accept"),  # plutus_nft.ak:26-31 six digits
    ("mint count 10^9", ctx([oracle_in(1000000000)], mint((POL, name(1000000000), 1)), MINT), None, MINT, "accept", "accept"),  # plutus_nft.ak:26-31 ten digits
    ("mint count 10^18", ctx([oracle_in(10**18)], mint((POL, name(10**18), 1)), MINT), None, MINT, "accept", "accept"),  # plutus_nft.ak:26-31 nineteen digits, a 32-byte name
    ("mint leading zero name", ctx([oracle_in(0)], mint((POL, name("00"), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:26-31 the digits carry no leading zero
    ("mint zero padded count 5", ctx([oracle_in(5)], mint((POL, name("05"), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:26-31 a padded count names another token
    ("mint quantity 2", ctx([oracle_in(0)], mint((POL, name(0), 2)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:31 only_minted_token quantity 1
    ("mint quantity -1 under RMint", ctx([oracle_in(0)], mint((POL, name(0), -1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:31 a burn does not satisfy RMint
    ("mint no oracle input", ctx([txin(TX0, 0, SCRIPT_ADDR, value(oracle=False), C.Constr(2, (oracle_datum(0),)))], mint((POL, name(0), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:23 expect [auth_input]
    ("mint two oracle inputs", ctx([oracle_in(0), oracle_in(0, tx=TX1)], mint((POL, name(0), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:23 exactly one oracle input
    ("mint oracle input with datum hash", ctx([oracle_in(0, dat=C.Constr(1, (C.b(bytes.fromhex("12" * 32)),)))], mint((POL, name(0), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:24 expect InlineDatum
    ("mint oracle input without datum", ctx([oracle_in(0, dat=C.Constr(0, ()))], mint((POL, name(0), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:24 expect InlineDatum
    ("mint with unrelated extra token", ctx([oracle_in(0)], mint((POL, name(0), 1), (FOREIGN, b"x", 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:31 only_minted_token: the whole mint is the one token
    ("mint two names under own policy", ctx([oracle_in(0)], mint((POL, name(0), 1), (POL, name(1), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:31 only_minted_token: the whole mint is the one token
    ("mint count not an integer", ctx([oracle_in(C.b(b"zero"))], mint((POL, name(0), 1)), MINT), None, MINT, "reject", "reject"),  # plutus_nft.ak:25 expect OracleDatum { count, .. }
    ("mint with unrelated input", ctx([txin(TX1, 3, C.ledger_address(USER), value(oracle=False)), oracle_in(0)], mint((POL, name(0), 1)), MINT), None, MINT, "accept", "accept"),  # plutus_nft.ak:23 inputs without the oracle policy are ignored
    ("redeemer constructor 2", ctx([oracle_in(0)], mint((POL, name(0), 1)), R2), None, R2, "reject", "reject"),  # plutus_nft.ak:13-16 only RMint and RBurn exist
    ("burn empty mint", ctx([], C.Map(()), BURN), None, BURN, "accept", "accept"),  # plutus_nft.ak:34 check_policy_only_burn over no entries
    ("burn next to positive foreign mint", ctx([], mint((POL, b"", -1), (FOREIGN, b"y", 3)), BURN), None, BURN, "accept", "accept"),  # plutus_nft.ak:34 only own-policy entries count
    ("rewarding purpose", ctx([oracle_in(0)], mint((POL, name(0), 1)), MINT, info=C.rewarding_script_info()), None, MINT, "reject", "reject"),  # plutus_nft.ak:38-40 else(_) fail
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
