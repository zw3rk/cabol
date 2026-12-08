# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-053-cip-113-programmable-tokens-platform
#   original: cardano-foundation/cip113-programmable-tokens-platform @ e63fa0af433ee39b2069521c2dd7579e1c919f89 : src/substandards/freeze-and-seize/validators/blacklist_mint.ak
#   fetched blob sha: 001e468b387860ad7c776ce3b7ab87ccf039d65d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327 (== SOURCE.md / .abas header)
# DEPLOYMENT: utxo_ref and manager_pkh (blacklist_mint.ak:21) travel in the --params sidecar
# (UtxoTx, UtxoIx, ManagerPkh; the OutputReference is two parameters because a record cannot be a
# deployment parameter), generated at runtime below.
# LIBRARY: linked_list.ak / utils.ak / types.ak at the pinned commit (e63fa0af) define the helpers the
# handler calls (collect_node_ios, validate_blacklist_node_output, validate_blacklist_init, bytearray_lt);
# aiken stdlib v3.0.0 (aiken.toml) defines assets.has_nft / quantity_of.
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the mint handler takes no datum, blacklist_mint.ak:22; the BlacklistNode datum rides node outputs, :48,:103)
#   redeemer: blacklist_mint.ak:26-90 KIND BlacklistRedeemer = BlacklistInit Constr 0 [] | BlacklistInsert{key} Constr 1 [key] | BlacklistRemove{key} Constr 2 [key] (types.ak:99-106)
# WIRE-DATUM: none @ blacklist_mint.ak:22
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0|1) @ blacklist_mint.ak:26-90
#   row 1: blacklist_mint.ak:27-35
#   row 2: blacklist_mint.ak:28-32
#   row 3: blacklist_mint.ak:34
#   row 4: blacklist_mint.ak:34
#   row 5: blacklist_mint.ak:34
#   row 6: blacklist_mint.ak:34
#   row 7: blacklist_mint.ak:34
#   row 8: blacklist_mint.ak:34
#   row 9: blacklist_mint.ak:34
#   row 10: blacklist_mint.ak:34
#   row 11: blacklist_mint.ak:24,34
#   row 12: blacklist_mint.ak:37-88
#   row 13: blacklist_mint.ak:39-43,78
#   row 14: blacklist_mint.ak:77
#   row 15: blacklist_mint.ak:81
#   row 16: blacklist_mint.ak:82
#   row 17: blacklist_mint.ak:84
#   row 18: blacklist_mint.ak:60-66,85
#   row 19: blacklist_mint.ak:68-74,86
#   row 20: blacklist_mint.ak:46
#   row 21: blacklist_mint.ak:46
#   row 22: blacklist_mint.ak:51,79
#   row 23: blacklist_mint.ak:47
#   row 24: blacklist_mint.ak:54-58
#   row 25: blacklist_mint.ak:24
#   row 26: blacklist_mint.ak:90-138
#   row 27: blacklist_mint.ak:121-123
#   row 28: blacklist_mint.ak:92-96,133
#   row 29: blacklist_mint.ak:119-130
#   row 30: blacklist_mint.ak:128-130
#   row 31: blacklist_mint.ak:116-117
#   row 32: blacklist_mint.ak:108
#   row 33: blacklist_mint.ak:108,136
#   row 34: blacklist_mint.ak:111
#   row 35: blacklist_mint.ak:98-106
#   row 36: blacklist_mint.ak:26
#   row 37: blacklist_mint.ak:143-145
#   row 38: blacklist_mint.ak:62-87
#   row 39: blacklist_mint.ak:81
#   row 40: blacklist_mint.ak:68-74
#   row 41: blacklist_mint.ak:68-74
#   row 42: blacklist_mint.ak:68-74
#   row 43: blacklist_mint.ak:120-127
#   row 44: blacklist_mint.ak:127
#   row 45: blacklist_mint.ak:24,34
#!/usr/bin/env python3
"""Value battery CU-053 CIP-113 blacklist minting policy (adabasic).

Oracle: pinned blacklist_mint.ak @ e63fa0af with the helpers of the pinned
linked_list.ak / utils.ak / types.ak (collect_node_ios,
validate_blacklist_node_output, validate_blacklist_init, bytearray_lt).
Init, Insert and Remove legs are expressed in full. The two mint-exclusivity
rows of the other languages' batteries (a second name or a foreign policy
token in the Init mint) are not carried: the pinned stdlib is not vendored
and assets.has_nft is read as quantity_of == 1 without exclusivity, a
reading the pinned source does not fix.
Instance: utxo_ref = (TxId 0xee*32, index 0), manager_pkh = 0x31*28.
Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=9/9 rej=36/36 disclosed=0 rows=45.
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
UNIT = "CU-053-cip-113-programmable-tokens-platform"
TAG = "cu053"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

POLICY = bytes([5]) * 28
FOREIGN = bytes([7]) * 28
MGR = bytes.fromhex("31" * 28)
SMALL = bytes.fromhex("30" * 28)
SCRIPT_ADDR = bytes.fromhex("61" * 28)
KEY = bytes.fromhex("41" * 28)
OTHER_KEY = bytes.fromhex("42" * 28)
FF30 = bytes([0xFF]) * 30
TXID = bytes.fromhex("ee" * 32)
NODE_TXID = bytes.fromhex("dd" * 32)
MINTPUR = C.minting_script_info(POLICY)
SPENDPUR = C.spending_script_info(TXID, 0, None)
OTHER_ADDR = bytes.fromhex("62" * 28)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu053.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"UtxoTx": TXID.hex(), "UtxoIx": 0, "ManagerPkh": MGR.hex()}, f)

INIT = C.Constr(0, ())
INSERT = C.Constr(1, (C.b(KEY),))
REMOVE = C.Constr(2, (C.b(KEY),))


def node(key, nxt):
    return C.Constr(0, (C.b(key), C.b(nxt)))


def value(ada, tokens):
    """tokens: list of (policy, name, qty), grouped by policy."""
    by_policy = {}
    for pol, name, qty in tokens:
        by_policy.setdefault(pol, []).append((C.b(name), C.i(qty)))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(ada)),)))]
    for pol, items in by_policy.items():
        pairs.append((C.b(pol), C.Map(tuple(items))))
    return C.Map(tuple(pairs))


def node_out(tokens, datum, addr=SCRIPT_ADDR, inline=True):
    od = C.Constr(2, (datum,)) if inline else C.Constr(0, ())
    return C.Constr(0, (C.ledger_address(addr), value(2_000_000, tokens), od, C.nothing()))


def node_in(ix, tokens, datum, inline=True):
    return C.Constr(0, (C.tx_out_ref(NODE_TXID, ix),
                        node_out(tokens, datum, inline=inline)))


def plain_in(ix=0, txid=TXID):
    return C.tx_in(txid, ix, MGR, 5_000_000)


def mint_of(*entries):
    """entries: (policy, name, qty)."""
    by_policy = {}
    for pol, name, qty in entries:
        by_policy.setdefault(pol, []).append((C.b(name), C.i(qty)))
    return C.Map(tuple((C.b(p), C.Map(tuple(v))) for p, v in by_policy.items()))


def mint_ctx(inputs, outputs, signers, redeemer, mint, purpose=MINTPUR):
    info = C.tx_info(inputs=inputs, outputs=outputs,
                     signatories=list(signers), mint=mint)
    return C.script_context(info, redeemer, purpose)


ORIGIN_NODE = node(b"", FF30)
ORIGIN_TOK = [(POLICY, b"", 1)]
ORIGIN_MINT = mint_of((POLICY, b"", 1))
GOOD_OUT = node_out(ORIGIN_TOK, ORIGIN_NODE)

# Insert fixture: covering node ("" -> ff30) is split into ("" -> KEY) and (KEY -> ff30).
COVER_IN = node_in(0, [(POLICY, b"", 1)], node(b"", FF30))
UPD_OUT = node_out([(POLICY, b"", 1)], node(b"", KEY))
INS_OUT = node_out([(POLICY, KEY, 1)], node(KEY, FF30))
# Remove fixture: nodes ("" -> KEY) and (KEY -> ff30) merge into ("" -> ff30), burning KEY.
A_IN = node_in(0, [(POLICY, b"", 1)], node(b"", KEY))
B_IN = node_in(1, [(POLICY, KEY, 1)], node(KEY, FF30))
MERGED_OUT = node_out([(POLICY, b"", 1)], node(b"", FF30))
BAD_MERGED_OUT = node_out([(POLICY, b"", 1)], node(b"", OTHER_KEY))


def ins(key):
    return C.Constr(1, (C.b(key),))


def rem(key):
    return C.Constr(2, (C.b(key),))


# Remove with the removed node (KEY -> ff30) first and the cover ("" -> KEY) second.
B_IN2 = node_in(0, [(POLICY, KEY, 1)], node(KEY, FF30))
A_IN2 = node_in(1, [(POLICY, b"", 1)], node(b"", KEY))

K_MID = bytes.fromhex("41" * 27 + "42")
# Insert between two real keys: covering (KEY -> OTHER_KEY) split by K_MID.
COVER_MID_IN = node_in(0, [(POLICY, KEY, 1)], node(KEY, OTHER_KEY))
UPD_MID_OUT = node_out([(POLICY, KEY, 1)], node(KEY, K_MID))
INS_MID_OUT = node_out([(POLICY, K_MID, 1)], node(K_MID, OTHER_KEY))
# Remove merging two real nodes (KEY -> K_MID) and (K_MID -> FF30), burning K_MID.
RA_IN = node_in(0, [(POLICY, KEY, 1)], node(KEY, K_MID))
RB_IN = node_in(1, [(POLICY, K_MID, 1)], node(K_MID, FF30))
RMERGED_OUT = node_out([(POLICY, KEY, 1)], node(KEY, FF30))

cases = [
    ("init: utxo_ref spent, origin minted, one origin node output", mint_ctx([plain_in()], [GOOD_OUT], [], INIT, ORIGIN_MINT), None, INIT, "accept", "accept"),  # blacklist_mint.ak:27-35 init: utxo_ref spent, origin minted, one origin node output
    ("init without the utxo_ref input", mint_ctx([plain_in(1)], [GOOD_OUT], [], INIT, ORIGIN_MINT), None, INIT, "reject", "reject"),  # blacklist_mint.ak:28-32 init without the utxo_ref input
    ("init node key not empty", mint_ctx([plain_in()], [node_out(ORIGIN_TOK, node(KEY, FF30))], [], INIT, ORIGIN_MINT), None, INIT, "reject", "reject"),  # blacklist_mint.ak:34 init node key not empty
    ("init node next not the 30-byte all-ff bound", mint_ctx([plain_in()], [node_out(ORIGIN_TOK, node(b"", bytes([0xFF]) * 29))], [], INIT, ORIGIN_MINT), None, INIT, "reject", "reject"),  # blacklist_mint.ak:34 init node next not the 30-byte all-ff bound
    ("init origin token minted twice", mint_ctx([plain_in()], [node_out([(POLICY, b"", 2)], ORIGIN_NODE)], [], INIT, mint_of((POLICY, b"", 2))), None, INIT, "reject", "reject"),  # blacklist_mint.ak:34 init origin token minted twice
    ("init mints a non-origin token", mint_ctx([plain_in()], [node_out([(POLICY, KEY, 1)], ORIGIN_NODE)], [], INIT, mint_of((POLICY, KEY, 1))), None, INIT, "reject", "reject"),  # blacklist_mint.ak:34 init mints a non-origin token
    ("init two node outputs", mint_ctx([plain_in()], [GOOD_OUT, GOOD_OUT], [], INIT, ORIGIN_MINT), None, INIT, "reject", "reject"),  # blacklist_mint.ak:34 init two node outputs
    ("init node output with an extra foreign token", mint_ctx([plain_in()], [node_out(ORIGIN_TOK + [(FOREIGN, b"zz", 1)], ORIGIN_NODE)], [], INIT, ORIGIN_MINT), None, INIT, "reject", "reject"),  # blacklist_mint.ak:34 init node output with an extra foreign token
    ("init while a node-token input is spent", mint_ctx([plain_in(), node_in(0, [(POLICY, b"", 1)], ORIGIN_NODE)], [GOOD_OUT], [], INIT, ORIGIN_MINT), None, INIT, "reject", "reject"),  # blacklist_mint.ak:34 init while a node-token input is spent
    ("init node output without inline datum", mint_ctx([plain_in()], [node_out(ORIGIN_TOK, ORIGIN_NODE, inline=False)], [], INIT, ORIGIN_MINT), None, INIT, "reject", "reject"),  # blacklist_mint.ak:34 init node output without inline datum
    ("init node output at any address, no node input fixes it", mint_ctx([plain_in()], [node_out(ORIGIN_TOK, ORIGIN_NODE, addr=OTHER_ADDR)], [], INIT, ORIGIN_MINT), None, INIT, "accept", "accept"),  # blacklist_mint.ak:24,34 init node output at any address, no node input fixes it
    ("insert: manager signed, valid covering split", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "accept", "accept"),  # blacklist_mint.ak:37-88 insert: manager signed, valid covering split
    ("insert: manager did not sign", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT], [], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:39-43,78 insert: manager did not sign
    ("insert: key shorter than 28 bytes", mint_ctx([plain_in(), COVER_IN], [node_out([(POLICY, b"", 1)], node(b"", KEY[:27])), node_out([(POLICY, KEY[:27], 1)], node(KEY[:27], FF30))], [MGR], ins(KEY[:27]), mint_of((POLICY, KEY[:27], 1))), None, ins(KEY[:27]), "reject", "reject"),  # blacklist_mint.ak:77 insert: key shorter than 28 bytes
    ("insert: key not above the covering key", mint_ctx([plain_in(), node_in(0, [(POLICY, KEY, 1)], node(KEY, FF30))], [node_out([(POLICY, KEY, 1)], node(KEY, SMALL)), node_out([(POLICY, SMALL, 1)], node(SMALL, FF30))], [MGR], ins(SMALL), mint_of((POLICY, SMALL, 1))), None, ins(SMALL), "reject", "reject"),  # blacklist_mint.ak:81 insert: key not above the covering key
    ("insert: key not below the covering next", mint_ctx([plain_in(), node_in(0, [(POLICY, b"", 1)], node(b"", KEY))], [node_out([(POLICY, b"", 1)], node(b"", OTHER_KEY)), node_out([(POLICY, OTHER_KEY, 1)], node(OTHER_KEY, KEY))], [MGR], ins(OTHER_KEY), mint_of((POLICY, OTHER_KEY, 1))), None, ins(OTHER_KEY), "reject", "reject"),  # blacklist_mint.ak:82 insert: key not below the covering next
    ("insert: three node outputs", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:84 insert: three node outputs
    ("insert: covering node output next is wrong", mint_ctx([plain_in(), COVER_IN], [node_out([(POLICY, b"", 1)], node(b"", OTHER_KEY)), INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:60-66,85 insert: covering node output next is wrong
    ("insert: inserted node next is wrong", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, KEY, 1)], node(KEY, bytes([0xFE]) * 30))], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:68-74,86 insert: inserted node next is wrong
    ("insert: no node input", mint_ctx([plain_in()], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:46 insert: no node input
    ("insert: two node inputs", mint_ctx([plain_in(), COVER_IN, node_in(1, [(POLICY, KEY, 1)], node(KEY, FF30))], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:46 insert: two node inputs
    ("insert: key minted twice", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, KEY, 2)], node(KEY, FF30))], [MGR], INSERT, mint_of((POLICY, KEY, 2))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:51,79 insert: key minted twice
    ("insert: covering input without inline datum", mint_ctx([plain_in(), node_in(0, [(POLICY, b"", 1)], node(b"", FF30), inline=False)], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:47 insert: covering input without inline datum
    ("insert: an extra non-node output is ignored", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT, node_out([], node(KEY, FF30))], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "accept", "accept"),  # blacklist_mint.ak:54-58 insert: an extra non-node output is ignored
    ("insert: node output at another address than the covering input", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, KEY, 1)], node(KEY, FF30), addr=OTHER_ADDR)], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:24 insert: node output at another address than the covering input
    ("remove: manager signed, valid merge", mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))), None, REMOVE, "accept", "accept"),  # blacklist_mint.ak:90-138 remove: manager signed, valid merge
    ("remove: removed node first in input order", mint_ctx([plain_in(), B_IN2, A_IN2], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))), None, REMOVE, "accept", "accept"),  # blacklist_mint.ak:121-123 remove: removed node first in input order
    ("remove: manager did not sign", mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [], REMOVE, mint_of((POLICY, KEY, -1))), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:92-96,133 remove: manager did not sign
    ("remove: wrong merge output next", mint_ctx([plain_in(), A_IN, B_IN], [BAD_MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:119-130 remove: wrong merge output next
    ("remove: neither input matches the key", mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [MGR], rem(OTHER_KEY), mint_of((POLICY, OTHER_KEY, -1))), None, rem(OTHER_KEY), "reject", "reject"),  # blacklist_mint.ak:128-130 remove: neither input matches the key
    ("remove: burn quantity not -1", mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -2))), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:116-117 remove: burn quantity not -1
    ("remove: only one node input", mint_ctx([plain_in(), B_IN], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:108 remove: only one node input
    ("remove: three node inputs", mint_ctx([plain_in(), A_IN, B_IN, node_in(2, [(POLICY, SMALL, 1)], node(SMALL, KEY))], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:108,136 remove: three node inputs
    ("remove: two node outputs", mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT, MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:111 remove: two node outputs
    ("remove: a node input without inline datum", mint_ctx([plain_in(), A_IN, node_in(1, [(POLICY, KEY, 1)], node(KEY, FF30), inline=False)], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:98-106 remove: a node input without inline datum
    ("redeemer constructor 3", mint_ctx([plain_in()], [GOOD_OUT], [MGR], C.Constr(3, ()), ORIGIN_MINT), None, C.Constr(3, ()), "reject", "reject"),  # blacklist_mint.ak:26 redeemer constructor 3
    ("spending purpose", mint_ctx([plain_in()], [GOOD_OUT], [MGR], INIT, ORIGIN_MINT, purpose=SPENDPUR), None, INIT, "reject", "reject"),  # blacklist_mint.ak:143-145 spending purpose
    ("insert between two real keys", mint_ctx([plain_in(), COVER_MID_IN], [UPD_MID_OUT, INS_MID_OUT], [MGR], ins(K_MID), mint_of((POLICY, K_MID, 1))), None, ins(K_MID), "accept", "accept"),  # blacklist_mint.ak:62-87 covering key < key < covering next, byte order over equal-length keys
    ("insert key equal to the covering key", mint_ctx([plain_in(), COVER_MID_IN], [node_out([(POLICY, KEY, 1)], node(KEY, KEY)), node_out([(POLICY, KEY, 1)], node(KEY, OTHER_KEY))], [MGR], ins(KEY), mint_of((POLICY, KEY, 1))), None, ins(KEY), "reject", "reject"),  # blacklist_mint.ak:81 bytearray_lt is strict
    ("insert inserted node token name neither key nor empty", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, OTHER_KEY, 1)], node(KEY, FF30))], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:68-74 validate_blacklist_node_output name check (linked_list.ak:71)
    ("insert inserted node with quantity 2 in the output", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, KEY, 2)], node(KEY, FF30))], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:68-74 node token quantity 1 (linked_list.ak:70)
    ("insert node output datum with key not below next", mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, KEY, 1)], node(KEY, bytes.fromhex("40" * 28)))], [MGR], INSERT, mint_of((POLICY, KEY, 1))), None, INSERT, "reject", "reject"),  # blacklist_mint.ak:68-74 key < next (linked_list.ak:65)
    ("remove merging two real nodes", mint_ctx([plain_in(), RA_IN, RB_IN], [RMERGED_OUT], [MGR], rem(K_MID), mint_of((POLICY, K_MID, -1))), None, rem(K_MID), "accept", "accept"),  # blacklist_mint.ak:120-127 removed node is the second input
    ("remove merged output keeps the removed key", mint_ctx([plain_in(), RA_IN, RB_IN], [node_out([(POLICY, K_MID, 1)], node(K_MID, FF30))], [MGR], rem(K_MID), mint_of((POLICY, K_MID, -1))), None, rem(K_MID), "reject", "reject"),  # blacklist_mint.ak:127 output.key must equal the cover key
    ("init with an extra non-node output", mint_ctx([plain_in()], [GOOD_OUT, node_out([], node(b"", FF30))], [], INIT, ORIGIN_MINT), None, INIT, "accept", "accept"),  # blacklist_mint.ak:24,34 only node outputs count
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
