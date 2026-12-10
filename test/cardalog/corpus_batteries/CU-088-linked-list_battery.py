# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-088-linked-list):
#   unit: CU-088-linked-list
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/linked-list.ak
#   fetched blob sha: 8178453fab9623c9d075eec476f0f971cf8f885b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3f rewrite): the library function takes
# list_nft_policy_id: PolicyId (linked-list.ak:1194). The battery
# instantiates a spending validator over spend_for_adding_or_removing_an_element
# with LIST_POLICY = 0x88*28; `:- param(list_nft_policy_id, bytes)` is bound
# from the sidecar (SUB-PARAM-1; deployment configuration, never a source
# literal) (CU-088-linked-list.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f: tx_mint_data +
# map_lookup/map_entry non-emptiness).
# WIRE SHAPE (verified row-by-row against the fetched original linked-list.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: the gate takes no datum; the consumer's spent list element carries
#   Element { data: Root | Node, link } (Constr 0 [ElementData, Link]) @ linked-list.ak:460-473,
#   unread by the gate @ linked-list.ak:1193-1198;
#   redeemer: unread (the gate takes none) @ linked-list.ak:1193-1198
# WIRE-DATUM: Constr(tags=0;arity=0) @ linked-list.ak:1193-1198 | Constr(tags=0;arity=2) @ linked-list.ak:460-473 | none @ linked-list.ak:1193-1198
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ linked-list.ak:1193-1198
#   row 1: linked-list.ak:1193-1198 (one list NFT minted: the policy's token map is non-empty, both ACCEPT)
#   row 2: linked-list.ak:1193-1198 (one list NFT burnt: both ACCEPT)
#   row 3: linked-list.ak:1193-1198 (several tokens and another policy alongside: both ACCEPT)
#   row 4: linked-list.ak:1193-1198 (a root Element datum on the spent input does not matter: both ACCEPT)
#   row 5: linked-list.ak:1193-1198 (a node Element datum with a link does not matter: both ACCEPT)
#   row 6: linked-list.ak:1193-1198 (empty mint field: both REJECT)
#   row 7: linked-list.ak:1193-1198 (only another policy is minted: both REJECT)
#   row 8: linked-list.ak:1193-1198 (the policy key maps to an empty token dict: dict.is_empty, both REJECT)
#   row 9: linked-list.ak:1193-1198 (a minting purpose is not a spending consumer: both REJECT)
#!/usr/bin/env python3
"""Battery CU-088 linked-list (PARTIAL: spend_for_adding_or_removing_an_element exact).

Oracle: pinned lib/aiken-design-patterns/linked-list.ak @ dab05940,
spend_for_adding_or_removing_an_element(list_nft_policy_id, tx_mint)
(:1193-1198) = !(assets.tokens(tx_mint, list_nft_policy_id) |> dict.is_empty).
The library's other exports (the update gate :1216-1314, the minting-side
helpers and the readers) are callback-parameterised or need the internal
helper modules and are not instantiated.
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
UNIT = "CU-088-linked-list"
TAG = "cu088"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

POLICY = bytes.fromhex("88" * 28)
OTHER = bytes.fromhex("89" * 28)
TXID = bytes.fromhex("ab" * 32)
R0 = C.Constr(0, ())
# Element { data: Root { data }, link: None } and
# Element { data: Node { data }, link: Some(key) } (linked-list.ak:460-473).
ROOT_ELEM = C.Constr(0, (C.Constr(0, (C.i(7),)), C.Constr(1, ())))
NODE_ELEM = C.Constr(0, (C.Constr(1, (C.i(1),)), C.Constr(0, (C.b(b"key"),))))


def mint(*entries):
    inner = {}
    for pol, tok, qty in entries:
        inner.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))) for p, toks in inner.items()))


def ctx(mnt, datum=None):
    info = C.tx_info(mint=mnt, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, R0, C.spending_script_info(TXID, 0, datum))


rows = []


def R(cite, desc, name, data, dt, v):
    rows.append((cite, desc, name, data, dt, R0, v))


G = "linked-list.ak:1193-1198"
R(G, "one list NFT minted: the policy's token map is non-empty, both ACCEPT",
  "mint one", ctx(mint((POLICY, b"t", 1))), None, "accept")
R(G, "one list NFT burnt: both ACCEPT",
  "burn one", ctx(mint((POLICY, b"t", -1))), None, "accept")
R(G, "several tokens and another policy alongside: both ACCEPT",
  "mint several", ctx(mint((POLICY, b"a", 3), (POLICY, b"b", -2), (OTHER, b"z", 9))), None, "accept")
R(G, "a root Element datum on the spent input does not matter: both ACCEPT",
  "root element datum", ctx(mint((POLICY, b"t", 1)), datum=ROOT_ELEM), ROOT_ELEM, "accept")
R(G, "a node Element datum with a link does not matter: both ACCEPT",
  "node element datum", ctx(mint((POLICY, b"t", 1)), datum=NODE_ELEM), NODE_ELEM, "accept")
R(G, "empty mint field: both REJECT",
  "empty mint", ctx(C.Map(())), None, "reject")
R(G, "only another policy is minted: both REJECT",
  "other policy only", ctx(mint((OTHER, b"t", 1))), None, "reject")
R(G, "the policy key maps to an empty token dict: dict.is_empty, both REJECT",
  "empty inner map", ctx(C.Map(((C.b(POLICY), C.Map(())),))), None, "reject")
R(G, "a minting purpose is not a spending consumer: both REJECT",
  "minting purpose", C.script_context(C.tx_info(mint=mint((POLICY, b"t", 1)), tx_id=TXID), R0, C.minting_script_info(POLICY)), None, "reject")

cases = [(n, d, dt, rd, v, v) for (_c, _d, n, d, dt, rd, v) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
