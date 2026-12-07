# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-053-cip-113-programmable-tokens-platform
#   original: cardano-foundation/cip113-programmable-tokens-platform @ e63fa0af433ee39b2069521c2dd7579e1c919f89 : src/substandards/freeze-and-seize/validators/blacklist_mint.ak
#   fetched blob sha: 001e468b387860ad7c776ce3b7ab87ccf039d65d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: utxo_ref (blacklist_mint.ak:21) is bound as the `:- param(utxo_ref, out_ref)`
# value from CU-053-cip-113-programmable-tokens-platform.params.json (Constr 0 [tx id ee*32, 0],
# the original OutputReference shape; sha256 bound by the checker). manager_pkh (:21) is only
# read by the Insert/Remove arms, which the artifact does not express, so it is not bound.
# WIRE SHAPE (verified against fetched blacklist_mint.ak):
# ENCODER (original type definitions fixing tag/arity/field order): validator blacklist_mint(utxo_ref, manager_pkh), mint handler with redeemer BlacklistRedeemer (blacklist_mint.ak:22); `when redeemer is` arms in file order BlacklistInit (:27) / BlacklistInsert{key} (:37) / BlacklistRemove{key} (:90)
#   Constructor tags follow the declaration order of BlacklistRedeemer in the sibling types.ak (BlacklistInit = 0, BlacklistInsert = 1, BlacklistRemove = 2), the same order as the arms here; BlacklistNode{key, next} (the node datum, :48, :103) is Constr 0 [bytes, bytes].
# WIRE-DATUM: none @ blacklist_mint.ak:22
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..1) @ blacklist_mint.ak:26-90
#   row 1: blacklist_mint.ak:27-35 (BlacklistInit, one-shot input spent, origin token minted, origin node output: source ACCEPT)
#   row 2: blacklist_mint.ak:28-32 (BlacklistInit without the utxo_ref input: source REJECT)
#   row 3: blacklist_mint.ak:34 (BlacklistInit, node key not empty: source REJECT)
#   row 4: blacklist_mint.ak:34 (BlacklistInit, node next not the all-ff bound: source REJECT)
#   row 5: blacklist_mint.ak:34 (BlacklistInit, origin token minted twice: source REJECT)
#   row 6: blacklist_mint.ak:34 (BlacklistInit, minted token is not the origin token: source REJECT)
#   row 7: blacklist_mint.ak:34 (BlacklistInit, two node outputs: source REJECT)
#   row 8: blacklist_mint.ak:34 (BlacklistInit, node output with an extra foreign token: source REJECT, artifact accepts)
#   row 9: blacklist_mint.ak:34 (BlacklistInit, a node-token input is spent: source REJECT, artifact accepts)
#   row 10: blacklist_mint.ak:34 (BlacklistInit, node output without inline datum: source REJECT)
#   row 11: blacklist_mint.ak:37-88 (BlacklistInsert, manager signed, valid covering/insert nodes: source ACCEPT, artifact rejects)
#   row 12: blacklist_mint.ak:37-88 (BlacklistInsert, manager did not sign: source REJECT)
#   row 13: blacklist_mint.ak:90-138 (BlacklistRemove, manager signed, valid merge: source ACCEPT, artifact rejects)
#   row 14: blacklist_mint.ak:90-138 (BlacklistRemove, manager did not sign: source REJECT)
#   row 15: blacklist_mint.ak:119-130 (BlacklistRemove, wrong merge output: source REJECT)
#   row 16: blacklist_mint.ak:143-145 (spending purpose, not mint: source REJECT)
#!/usr/bin/env python3
"""Battery CU-053-cip-113-programmable-tokens-platform (PARTIAL: BlacklistInit leg; Insert/Remove not expressed).

Oracle: pinned blacklist_mint.ak @ e63fa0af, with the helpers of the pinned
linked_list.ak (validate_blacklist_init, validate_blacklist_node_output).
The artifact expresses BlacklistInit: utxo_ref spent (:28-32), exactly one
origin-token mint of quantity 1, exactly one node output with an inline
BlacklistNode datum (empty key, 30-byte all-ff next). Rows 1-7 and 10 match
the source (accept 1, rejects 2-7, 10).
Disclosed differences:
- row 8 is FAIL-OPEN: the source requires the node output to hold exactly two
  unique tokens (ada and the node token); the surface cannot count the tokens
  of one value, so an origin node output that also carries a foreign token is
  accepted.
- row 9 is FAIL-OPEN: the source requires that no node-token input is spent
  (list.is_empty(node_inputs)); the surface exposes inputs only as (tx id,
  index), so the artifact cannot see it. The shape is unreachable on chain
  (utxo_ref can be spent once, so no node token exists before Init).
- rows 11 and 13 (valid BlacklistInsert / BlacklistRemove, source ACCEPT):
  the artifact rejects (fail-closed). Both arms read the inline datum of the
  covering / removed node inputs and compare bytearrays (less_than_bytearray,
  length_of_bytearray); neither is available. Rows 12, 14 and 15 reject on
  both sides.
dflt/-O1 agree.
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
SCRIPT_ADDR = bytes.fromhex("61" * 28)
KEY = bytes.fromhex("41" * 28)
OTHER_KEY = bytes.fromhex("42" * 28)
FF30 = bytes([0xFF]) * 30
TXID = bytes.fromhex("ee" * 32)
NODE_TXID = bytes.fromhex("dd" * 32)
MINTPUR = C.minting_script_info(POLICY)
SPENDPUR = C.spending_script_info(TXID, 0, None)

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


def node_in(ix, tokens, datum):
    return C.Constr(0, (C.tx_out_ref(NODE_TXID, ix),
                        node_out(tokens, datum)))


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

cases = [
    ("init: utxo_ref spent, origin minted, origin node out (source ACCEPT)",
     mint_ctx([plain_in()], [GOOD_OUT], [], INIT, ORIGIN_MINT),
     None, INIT, "accept", "accept"),  # blacklist_mint.ak:27-35
    ("init without the utxo_ref input (source REJECT)",
     mint_ctx([plain_in(1)], [GOOD_OUT], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:28-32
    ("init node key not empty (source REJECT)",
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK, node(KEY, FF30))], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ("init node next not the all-ff bound (source REJECT)",
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK, node(b"", bytes([0xFF]) * 29))], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ("init origin token minted twice (source REJECT)",
     mint_ctx([plain_in()], [node_out([(POLICY, b"", 2)], ORIGIN_NODE)], [], INIT,
              mint_of((POLICY, b"", 2))),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ("init mints a non-origin token (source REJECT)",
     mint_ctx([plain_in()], [node_out([(POLICY, KEY, 1)], ORIGIN_NODE)], [], INIT,
              mint_of((POLICY, KEY, 1))),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ("init two node outputs (source REJECT)",
     mint_ctx([plain_in()], [GOOD_OUT, GOOD_OUT], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ("init node output with an extra foreign token (source REJECT; artifact FAIL-OPEN)",
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK + [(FOREIGN, b"zz", 1)], ORIGIN_NODE)], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "accept"),  # blacklist_mint.ak:34
    ("init while a node-token input is spent (source REJECT; artifact FAIL-OPEN, unreachable)",
     mint_ctx([plain_in(), node_in(0, [(POLICY, b"", 1)], ORIGIN_NODE)], [GOOD_OUT], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "accept"),  # blacklist_mint.ak:34
    ("init node output without inline datum (source REJECT)",
     mint_ctx([plain_in()], [node_out(ORIGIN_TOK, ORIGIN_NODE, inline=False)], [], INIT, ORIGIN_MINT),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:34
    ("insert: manager signed, valid covering split (source ACCEPT)",
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT], [MGR], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "accept", "reject"),  # blacklist_mint.ak:37-88
    ("insert: manager did not sign (source REJECT)",
     mint_ctx([plain_in(), COVER_IN], [UPD_OUT, INS_OUT], [], INSERT, mint_of((POLICY, KEY, 1))),
     None, INSERT, "reject", "reject"),  # blacklist_mint.ak:78
    ("remove: manager signed, valid merge (source ACCEPT)",
     mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "accept", "reject"),  # blacklist_mint.ak:90-138
    ("remove: manager did not sign (source REJECT)",
     mint_ctx([plain_in(), A_IN, B_IN], [MERGED_OUT], [], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:133
    ("remove: wrong merge output next (source REJECT)",
     mint_ctx([plain_in(), A_IN, B_IN], [BAD_MERGED_OUT], [MGR], REMOVE, mint_of((POLICY, KEY, -1))),
     None, REMOVE, "reject", "reject"),  # blacklist_mint.ak:119-130
    ("spending purpose (source REJECT else)",
     mint_ctx([plain_in()], [GOOD_OUT], [MGR], INIT, ORIGIN_MINT, purpose=SPENDPUR),
     None, INIT, "reject", "reject"),  # blacklist_mint.ak:143-145
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
