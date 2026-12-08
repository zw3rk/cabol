# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-095-mesh-nft-minting-machine):
#   unit: CU-095-mesh-nft-minting-machine
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/plutus-nft/aiken-workspace/validators/plutus_nft.ak
#   fetched blob sha: 3db5250e6d74b1b4a65c62abc37f30d594b62799 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b77aab8e9233eba372a68d4e5d3a9d5624d69fb4429e20b433d9751dbbdf2021 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is parameterised over (collection_name:
# ByteArray, oracle_nft: PolicyId) (plutus_nft.ak:18). The battery
# instantiates collection_name = "collection" (the pinned in-file tests,
# plutus_nft.ak:63) and a battery-chosen 28-byte oracle policy
# a0a0...a0 (the tests use mock_policy_id(0)). `:- param(collection_name,
# bytes)` and `:- param(oracle_nft, bytes)` are bound from this sidecar in
# declaration order (SUB-PARAM-1; deployment configuration, never source
# literals).
# (CU-095-mesh-nft-minting-machine.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: append_bytes name
# build, a statically bounded decimal digit chain for convert_int_to_bytes
# (29 digits; a count of 30 or more digits names a token over the 32-byte
# ledger bound, which no authentic context carries, so no row feeds one),
# exactly-one oracle input, inline OracleDatum decode, whole-mint exactness
# via count_all over tx_mint/5).
# LIBRARY: vodka_inputs.inputs_with_policy, vodka_mints.only_minted_token /
# check_policy_only_burn and vodka_converter.convert_int_to_bytes are outside
# the pinned bytes; the oracle reads sidan-lab/vodka 0.1.0-beta (identical
# definitions on main).
# WIRE SHAPE (verified row-by-row against the fetched original plutus_nft.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy, plutus_nft.ak:19); the oracle input datum is OracleDatum { count, lovelace_price, fee_address } = Constr 0 [int, int, Address] (test shapes plutus_nft.ak:54-58)
#   redeemer: MintPolarity = RMint Constr 0 [] | RBurn Constr 1 [] (plutus_nft.ak:13-16)
# WIRE-DATUM: none @ plutus_nft.ak:19
# WIRE-REDEEMER: Constr(tags=0..1;arity=0) @ plutus_nft.ak:13-16 | Constr:2:0 (row 25 unknown polarity tag) @ plutus_nft.ak:20
#   row 1: plutus_nft.ak:43-64 success_mint (count 0, name "collection (0)", quantity 1: both ACCEPT)
#   row 2: plutus_nft.ak:66-87 fail_mint_with_incorrect_name (count 0, name "collection (1)": both REJECT)
#   row 3: plutus_nft.ak:89-111 fail_mint_with_mix (the same name also minted under the oracle policy: both REJECT)
#   row 4: plutus_nft.ak:26-31 (count 7: both ACCEPT)
#   row 5: plutus_nft.ak:26-31 (count 10, two digits: both ACCEPT)
#   row 6: plutus_nft.ak:26-31 (count 100, three digits: both ACCEPT)
#   row 7: plutus_nft.ak:26-31 (count 123456: both ACCEPT)
#   row 8: plutus_nft.ak:26-31 (count 1000000000: both ACCEPT)
#   row 9: plutus_nft.ak:26-31 (count -1, convert_int_to_bytes yields the single byte 0x2f: both ACCEPT)
#   row 10: plutus_nft.ak:26-31 (leading zero name "collection (00)" for count 0: both REJECT)
#   row 11: plutus_nft.ak:31 (quantity 2 minted: both REJECT)
#   row 12: plutus_nft.ak:31 (quantity -1 under RMint: both REJECT)
#   row 13: plutus_nft.ak:23 (no oracle input: both REJECT)
#   row 14: plutus_nft.ak:23 (two oracle inputs: both REJECT)
#   row 15: plutus_nft.ak:24 (oracle input with a datum hash: both REJECT)
#   row 16: plutus_nft.ak:24 (oracle input without a datum: both REJECT)
#   row 17: plutus_nft.ak:31 (an unrelated token is minted next to the name: both REJECT)
#   row 18: plutus_nft.ak:31 (two distinct names minted under the own policy: both REJECT)
#   row 19: plutus_nft.ak:25 (OracleDatum count is not an integer: both REJECT)
#   row 20: plutus_nft.ak:23 (an input without the oracle policy next to the oracle input: both ACCEPT)
#   row 21: plutus_nft.ak:113-123 success_burn (burn -1: both ACCEPT)
#   row 22: plutus_nft.ak:125-135 success_burn_with_other_minting (two negative own entries: both ACCEPT)
#   row 23: plutus_nft.ak:137-147 fail_burn_with_mint (positive mint under RBurn: both REJECT)
#   row 24: plutus_nft.ak:149-159 fail_burn_with_mix (negative and positive own entries: both REJECT)
#   row 25: plutus_nft.ak:20 (redeemer constructor 2: both REJECT)
#   row 26: plutus_nft.ak:34 (burn with an empty mint: both ACCEPT)
#   row 27: plutus_nft.ak:34 (burn next to a positive foreign-policy mint: both ACCEPT)
#   row 28: plutus_nft.ak:38-40 (rewarding purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-095 Mesh NFT minting machine (FAITHFUL).

Oracle: pinned plutus_nft.ak @ bb18f6138. RMint needs exactly one oracle-NFT
input with an inline OracleDatum, and mints exactly one token (quantity 1)
named collection_name ++ " (" ++ decimal(count) ++ ")" under the own policy;
RBurn rejects any non-negative own-policy mint entry.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-095-mesh-nft-minting-machine"
TAG = "cu095"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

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


def ctx(inputs, minted, red, info=None):
    tx = C.tx_info(inputs=list(inputs), mint=minted, tx_id=TXID)
    return C.script_context(tx, red, C.minting_script_info(POL) if info is None else info)


def row(name_, inputs, minted, orig, red=MINT, info=None):
    return (name_, ctx(inputs, minted, red, info), None, red, orig, orig)


cases = [
    row("mint count 0", [oracle_in(0)], mint((POL, name(0), 1)), "accept"),
    row("mint wrong name", [oracle_in(0)], mint((POL, name(1), 1)), "reject"),
    row("mint mixed with oracle policy", [oracle_in(0)], mint((POL, name(0), 1), (ORACLE, name(0), 1)), "reject"),
    row("mint count 7", [oracle_in(7)], mint((POL, name(7), 1)), "accept"),
    row("mint count 10", [oracle_in(10)], mint((POL, name(10), 1)), "accept"),
    row("mint count 100", [oracle_in(100)], mint((POL, name(100), 1)), "accept"),
    row("mint count 123456", [oracle_in(123456)], mint((POL, name(123456), 1)), "accept"),
    row("mint count 10^9", [oracle_in(1000000000)], mint((POL, name(1000000000), 1)), "accept"),
    row("mint count -1", [oracle_in(-1)], mint((POL, COLL + b" (" + bytes([0x2f]) + b")", 1)), "accept"),
    row("mint leading zero name", [oracle_in(0)], mint((POL, name("00"), 1)), "reject"),
    row("mint quantity 2", [oracle_in(0)], mint((POL, name(0), 2)), "reject"),
    row("mint quantity -1 under RMint", [oracle_in(0)], mint((POL, name(0), -1)), "reject"),
    row("mint no oracle input", [txin(TX0, 0, SCRIPT_ADDR, value(oracle=False), C.Constr(2, (oracle_datum(0),)))], mint((POL, name(0), 1)), "reject"),
    row("mint two oracle inputs", [oracle_in(0), oracle_in(0, tx=TX1)], mint((POL, name(0), 1)), "reject"),
    row("mint oracle input with datum hash", [oracle_in(0, dat=C.Constr(1, (C.b(bytes.fromhex("12" * 32)),)))], mint((POL, name(0), 1)), "reject"),
    row("mint oracle input without datum", [oracle_in(0, dat=C.Constr(0, ()))], mint((POL, name(0), 1)), "reject"),
    row("mint with unrelated extra token", [oracle_in(0)], mint((POL, name(0), 1), (FOREIGN, b"x", 1)), "reject"),
    row("mint two names under own policy", [oracle_in(0)], mint((POL, name(0), 1), (POL, name(1), 1)), "reject"),
    row("mint count not an integer", [oracle_in(C.b(b"zero"))], mint((POL, name(0), 1)), "reject"),
    row("mint with unrelated input", [txin(TX1, 3, C.ledger_address(USER), value(oracle=False)), oracle_in(0)], mint((POL, name(0), 1)), "accept"),
    row("burn", [], mint((POL, b"", -1)), "accept", red=BURN),
    row("burn two negative own entries", [], mint((POL, b"", -1), (POL, b"x", -1)), "accept", red=BURN),
    row("burn with positive mint", [], mint((POL, b"", 1)), "reject", red=BURN),
    row("burn mixed signs", [], mint((POL, b"", -1), (POL, b"1", 1)), "reject", red=BURN),
    row("redeemer constructor 2", [oracle_in(0)], mint((POL, name(0), 1)), "reject", red=C.Constr(2, ())),
    row("burn empty mint", [], C.Map(()), "accept", red=BURN),
    row("burn next to positive foreign mint", [], mint((POL, b"", -1), (FOREIGN, b"y", 3)), "accept", red=BURN),
    row("rewarding purpose", [oracle_in(0)], mint((POL, name(0), 1)), "reject", info=C.rewarding_script_info()),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
