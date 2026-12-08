# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-053-cip-113-programmable-tokens-platform):
#   unit: CU-053-cip-113-programmable-tokens-platform
#   original: cardano-foundation/cip113-programmable-tokens-platform @ e63fa0af433ee39b2069521c2dd7579e1c919f89 : src/substandards/freeze-and-seize/validators/blacklist_mint.ak
#   fetched blob sha: 001e468b387860ad7c776ce3b7ab87ccf039d65d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: utxo_ref and manager_pkh (blacklist_mint.ak:21) are bound as the
# `:- param(utxo_ref, data)` / `:- param(manager_pkh, bytes)` values from
# CU-053-cip-113-programmable-tokens-platform.params.json (utxo_ref = Constr 0 [tx id ee*32, 0],
# the original OutputReference shape; manager_pkh = 31*28; sha256 bound by the checker),
# in declaration order (SUB-PARAM-1; deployment configuration, never source literals).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: collect_node_ios address
# gate, node-output validation via nested map folds and padded-integer byte
# order, Init/Insert/Remove legs).
# LIBRARY: linked_list.ak / utils.ak / types.ak at the pinned commit (e63fa0af)
# and aiken stdlib v3.0.0 (aiken.toml) define the helpers the handler calls.
# WIRE SHAPE (verified row-by-row against the fetched original blacklist_mint.ak):
# ENCODER (original type definitions fixing tag/arity/field order): validator blacklist_mint(utxo_ref, manager_pkh), mint handler with redeemer BlacklistRedeemer (blacklist_mint.ak:22); `when redeemer is` arms in file order BlacklistInit (:27) / BlacklistInsert{key} (:37) / BlacklistRemove{key} (:90)
#   Constructor tags follow the declaration order of BlacklistRedeemer in types.ak (BlacklistInit = 0, BlacklistInsert = 1, BlacklistRemove = 2), the same order as the arms here; BlacklistNode{key, next} (the node datum, :48, :103) is Constr 0 [bytes, bytes].
# WIRE-DATUM: none @ blacklist_mint.ak:22
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..1) | Constr:3:0 (row 38 unknown redeemer tag) @ blacklist_mint.ak:26-90
#   row 1: blacklist_mint.ak:27-35 (init: utxo_ref spent, origin minted, one origin node output: both ACCEPT)
#   row 2: blacklist_mint.ak:28-32 (init without the utxo_ref input: both REJECT)
#   row 3: blacklist_mint.ak:34 (init node key not empty: both REJECT)
#   row 4: blacklist_mint.ak:34 (init node next not the 30-byte all-ff bound: both REJECT)
#   row 5: blacklist_mint.ak:34 (init origin token minted twice: both REJECT)
#   row 6: blacklist_mint.ak:34 (init mints a non-origin token: both REJECT)
#   row 7: blacklist_mint.ak:34 (init two node outputs: both REJECT)
#   row 8: blacklist_mint.ak:34 (init node output with an extra foreign token: both REJECT)
#   row 9: blacklist_mint.ak:34 (init while a node-token input is spent: both REJECT)
#   row 10: blacklist_mint.ak:34 (init node output without inline datum: both REJECT)
#   row 11: blacklist_mint.ak:34 (init mint also holds another name of the policy: has_nft only needs the origin quantity: both ACCEPT)
#   row 12: blacklist_mint.ak:34 (init mint also holds a foreign policy token: both ACCEPT)
#   row 13: blacklist_mint.ak:24,34 (init node output at any address, no node input fixes it: both ACCEPT)
#   row 14: blacklist_mint.ak:37-88 (insert: manager signed, valid covering split: both ACCEPT)
#   row 15: blacklist_mint.ak:39-43,78 (insert: manager did not sign: both REJECT)
#   row 16: blacklist_mint.ak:77 (insert: key shorter than 28 bytes: both REJECT)
#   row 17: blacklist_mint.ak:81 (insert: key not above the covering key: both REJECT)
#   row 18: blacklist_mint.ak:82 (insert: key not below the covering next: both REJECT)
#   row 19: blacklist_mint.ak:84 (insert: three node outputs: both REJECT)
#   row 20: blacklist_mint.ak:60-66,85 (insert: covering node output next is wrong: both REJECT)
#   row 21: blacklist_mint.ak:68-74,86 (insert: inserted node next is wrong: both REJECT)
#   row 22: blacklist_mint.ak:46 (insert: no node input: both REJECT)
#   row 23: blacklist_mint.ak:46 (insert: two node inputs: both REJECT)
#   row 24: blacklist_mint.ak:51,79 (insert: key minted twice: both REJECT)
#   row 25: blacklist_mint.ak:47 (insert: covering input without inline datum: both REJECT)
#   row 26: blacklist_mint.ak:54-58 (insert: an extra non-node output is ignored: both ACCEPT)
#   row 27: blacklist_mint.ak:24 (insert: node output at another address than the covering input: both REJECT)
#   row 28: blacklist_mint.ak:90-138 (remove: manager signed, valid merge: both ACCEPT)
#   row 29: blacklist_mint.ak:121-123 (remove: removed node first in input order: both ACCEPT)
#   row 30: blacklist_mint.ak:92-96,133 (remove: manager did not sign: both REJECT)
#   row 31: blacklist_mint.ak:119-130 (remove: wrong merge output next: both REJECT)
#   row 32: blacklist_mint.ak:128-130 (remove: neither input matches the key: both REJECT)
#   row 33: blacklist_mint.ak:116-117 (remove: burn quantity not -1: both REJECT)
#   row 34: blacklist_mint.ak:108 (remove: only one node input: both REJECT)
#   row 35: blacklist_mint.ak:108,136 (remove: three node inputs: both REJECT)
#   row 36: blacklist_mint.ak:111 (remove: two node outputs: both REJECT)
#   row 37: blacklist_mint.ak:98-106 (remove: a node input without inline datum: both REJECT)
#   row 38: blacklist_mint.ak:26 (redeemer constructor 3: both REJECT)
#   row 39: blacklist_mint.ak:143-145 (spending purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-053-cip-113-programmable-tokens-platform (FAITHFUL).

Oracle: pinned blacklist_mint.ak @ e63fa0af with the helpers of the pinned
linked_list.ak / utils.ak (collect_node_ios, validate_blacklist_init,
validate_blacklist_node_output) and aiken stdlib v3.0.0. Init, Insert and
Remove legs are expressed in full.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-053-cip-113-programmable-tokens-platform"
TAG = "cu053"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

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

cases = [
    ('init: utxo_ref spent, origin minted, one origin node output',
     mint_ctx([plain_in()], [GOOD_OUT], [], INIT, ORIGIN_MINT),
     None, INIT, "accept", "accept"),  # blacklist_mint.ak:27-35
    ('init without the utxo_ref input',
     mint_ctx([plain_in(1)], [GOOD_OUT], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:28-32
    ('init node key not empty',
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK, node(KEY, FF30))], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ('init node next not the 30-byte all-ff bound',
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK, node(b"", bytes([0xFF]) * 29))], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ('init origin token minted twice',
     mint_ctx([plain_in()], [node_out([(POLICY, b"", 2)], ORIGIN_NODE)], [], INIT, mint_of((POLICY, b"", 2))),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ('init mints a non-origin token',
     mint_ctx([plain_in()], [node_out([(POLICY, KEY, 1)], ORIGIN_NODE)], [], INIT, mint_of((POLICY, KEY, 1))),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ('init two node outputs',
     mint_ctx([plain_in()], [GOOD_OUT, GOOD_OUT], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ('init node output with an extra foreign token',
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK + [(FOREIGN, b"zz", 1)], ORIGIN_NODE)], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ('init while a node-token input is spent',
     mint_ctx([plain_in(), node_in(0, [(POLICY, b"", 1)], ORIGIN_NODE)], [GOOD_OUT], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ('init node output without inline datum',
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK, ORIGIN_NODE, inline=False)], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ('init mint also holds another name of the policy: has_nft only needs the origin quantity',
     mint_ctx([plain_in()], [GOOD_OUT], [], INIT, mint_of((POLICY, b"", 1), (POLICY, KEY, 1))),
     None, INIT, "accept", "accept"),  # blacklist_mint.ak:34
    ('init mint also holds a foreign policy token',
     mint_ctx([plain_in()], [GOOD_OUT], [], INIT, mint_of((POLICY, b"", 1), (FOREIGN, b"zz", 5))),
     None, INIT, "accept", "accept"),  # blacklist_mint.ak:34
    ('init node output at any address, no node input fixes it',
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK, ORIGIN_NODE, addr=OTHER_ADDR)], [], INIT, ORIGIN_MINT),
     None, INIT, "accept", "accept"),  # blacklist_mint.ak:24,34
    ('insert: manager signed, valid covering split',
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "accept", "accept"),  # blacklist_mint.ak:37-88
    ('insert: manager did not sign',
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT], [], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:39-43,78
    ('insert: key shorter than 28 bytes',
     mint_ctx([plain_in(), COVER_IN], [node_out([(POLICY, b"", 1)], node(b"", KEY[:27])), node_out([(POLICY, KEY[:27], 1)], node(KEY[:27], FF30))], [MGR], ins(KEY[:27]), mint_of((POLICY, KEY[:27], 1))),
     None, ins(KEY[:27]), "reject", "reject"),  # blacklist_mint.ak:77
    ('insert: key not above the covering key',
     mint_ctx([plain_in(), node_in(0, [(POLICY, KEY, 1)], node(KEY, FF30))], [node_out([(POLICY, KEY, 1)], node(KEY, SMALL)), node_out([(POLICY, SMALL, 1)], node(SMALL, FF30))], [MGR], ins(SMALL), mint_of((POLICY, SMALL, 1))),
     None, ins(SMALL), "reject", "reject"),  # blacklist_mint.ak:81
    ('insert: key not below the covering next',
     mint_ctx([plain_in(), node_in(0, [(POLICY, b"", 1)], node(b"", KEY))], [node_out([(POLICY, b"", 1)], node(b"", OTHER_KEY)), node_out([(POLICY, OTHER_KEY, 1)], node(OTHER_KEY, KEY))], [MGR], ins(OTHER_KEY), mint_of((POLICY, OTHER_KEY, 1))),
     None, ins(OTHER_KEY), "reject", "reject"),  # blacklist_mint.ak:82
    ('insert: three node outputs',
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:84
    ('insert: covering node output next is wrong',
     mint_ctx([plain_in(), COVER_IN], [node_out([(POLICY, b"", 1)], node(b"", OTHER_KEY)), INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:60-66,85
    ('insert: inserted node next is wrong',
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, KEY, 1)], node(KEY, bytes([0xFE]) * 30))], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:68-74,86
    ('insert: no node input',
     mint_ctx([plain_in()], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:46
    ('insert: two node inputs',
     mint_ctx([plain_in(), COVER_IN, node_in(1, [(POLICY, KEY, 1)], node(KEY, FF30))], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:46
    ('insert: key minted twice',
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, KEY, 2)], node(KEY, FF30))], [MGR], INSERT, mint_of((POLICY, KEY, 2))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:51,79
    ('insert: covering input without inline datum',
     mint_ctx([plain_in(), node_in(0, [(POLICY, b"", 1)], node(b"", FF30), inline=False)], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:47
    ('insert: an extra non-node output is ignored',
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT, node_out([], node(KEY, FF30))], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "accept", "accept"),  # blacklist_mint.ak:54-58
    ('insert: node output at another address than the covering input',
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, node_out([(POLICY, KEY, 1)], node(KEY, FF30), addr=OTHER_ADDR)], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:24
    ('remove: manager signed, valid merge',
     mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "accept", "accept"),  # blacklist_mint.ak:90-138
    ('remove: removed node first in input order',
     mint_ctx([plain_in(), B_IN2, A_IN2], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "accept", "accept"),  # blacklist_mint.ak:121-123
    ('remove: manager did not sign',
     mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:92-96,133
    ('remove: wrong merge output next',
     mint_ctx([plain_in(), A_IN, B_IN], [BAD_MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:119-130
    ('remove: neither input matches the key',
     mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [MGR], rem(OTHER_KEY), mint_of((POLICY, OTHER_KEY, -1))),
     None, rem(OTHER_KEY), "reject", "reject"),  # blacklist_mint.ak:128-130
    ('remove: burn quantity not -1',
     mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -2))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:116-117
    ('remove: only one node input',
     mint_ctx([plain_in(), B_IN], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:108
    ('remove: three node inputs',
     mint_ctx([plain_in(), A_IN, B_IN, node_in(2, [(POLICY, SMALL, 1)], node(SMALL, KEY))], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:108,136
    ('remove: two node outputs',
     mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT, MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:111
    ('remove: a node input without inline datum',
     mint_ctx([plain_in(), A_IN, node_in(1, [(POLICY, KEY, 1)], node(KEY, FF30), inline=False)], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:98-106
    ('redeemer constructor 3',
     mint_ctx([plain_in()], [GOOD_OUT], [MGR], C.Constr(3, ()), ORIGIN_MINT),
     None, C.Constr(3, ()), "reject", "reject"),  # blacklist_mint.ak:26
    ('spending purpose',
     mint_ctx([plain_in()], [GOOD_OUT], [MGR], INIT, ORIGIN_MINT, purpose=SPENDPUR),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:143-145
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
