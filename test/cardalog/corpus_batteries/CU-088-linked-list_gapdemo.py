# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-088-linked-list
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/linked-list.ak
#   fetched blob sha: 8178453fab9623c9d075eec476f0f971cf8f885b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: consumer-wired policy P with root key b"root" under the
#   disclosed callback-true instantiation (see module docstring); no sidecar.
# WIRE SHAPE (verified row-by-row against the fetched original linked-list.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: consumer alias of linked_list.Element<RootType,NodeType> (linked-list.ak:28-30);
#     Element{data, link} = Constr 0 [ElementData, Link] (linked-list.ak:460-463);
#     ElementData Root{data} = Constr 0 [data], Node{data} = Constr 1 [data]
#     (linked-list.ak:470-473); Link = Option<NodeKey> (linked-list.ak:202-203);
#     battery feeds the GenericElement root shape Element{Root{bytes}, None}
#     (linked-list.ak:480-488: GenericElement = Element<Data,Data>).
#   redeemer: caller-selected (spend gates take indices/outrefs/inputs/outputs/mint
#     as arguments, linked-list.ak:1193-1198,1216-1231); unit Data fed, ignored by artifact.
#   validator core: spend_for_adding_or_removing_an_element (linked-list.ak:1193-1198) /
#     spend_for_updating_elements_data (linked-list.ak:1216-1314), each returning
#     ElementEval<Bool> over (policy, root key, node prefix) + caller callbacks.
#   accept rule (update leg): one-to-one indexer hit, authenticated element input
#     (exactly one list NFT + inline Element datum), continuation preserving
#     address/NFT/link (checks 1-3a/3b), callbacks true (4a/4b).
# WIRE-DATUM: Constr(tags=0;arity=2) (Element) @ linked-list.ak:460-463 | int (row 4 non-Element datum) @ linked-list.ak:1249
# WIRE-REDEEMER: unit @ linked-list.ak:1216-1231
#   row 1: linked-list.ak:1216-1314 (root update, continuation preserved, callbacks true: source ACCEPT; artifact REJECT: disclosed under-accept, legs dropped)
#   row 2: linked-list.ak:1216-1314 (root lovelace-only change, callbacks true: source ACCEPT; artifact REJECT: disclosed under-accept, legs dropped)
#   row 3: linked-list.ak:1193-1198,1473-1489 (no list-policy token: token-map empty -> REJECT;
#     artifact REJECT, legs dropped)
#   row 4: linked-list.ak:1249 (non-Element datum: expect Element fails -> REJECT;
#     artifact REJECT, legs dropped)
#   row 5: linked-list.ak:519-614 (empty mint: init/deinit/insert/remove need exact mint shape -> REJECT;
#     artifact minting head absent -> REJECT)
#   row 6: linked-list.ak:1193-1198 (rewarding purpose: spend-side gate only, no rewarding entry -> REJECT; artifact REJECT)
#!/usr/bin/env python3
"""Battery CU-088-linked-list (RECORDED-GAP REJECT-ALL gapdemo: spend
gates dropped; entry predicate has no clause, every row rejects).

Oracle: pinned original lib/aiken-design-patterns/linked-list.ak @ dab05940
(fetched 987a6817... bytes, blob 8178453f...). The source is a design-pattern
LIBRARY, not a validator: the spend-side gates admit structural spends only
through spend_for_adding_or_removing_an_element (:1193-1198: non-empty token
map under the list policy) and non-structural updates only through
spend_for_updating_elements_data (:1216-1314: one-to-one continuation
preserving address, NFT and link, plus caller callbacks). Every body
construct of both gates is inexpressible (inputs scan, output reads, mint
reads, callbacks: CLG-15), so the r31 one-entry shell is dropped —
linked_list/1 has no clause and rejects every spending context fail-closed
(CLG-17(b)).

DISCLOSED deployment instantiation (CU-144 precedent): rows 1-2 evaluate the
source gates with the caller callbacks instantiated as always-true and the
consumer policy/root key fixed (P, b"root"); the artifact takes no callbacks.
Rows 1-2 (source ACCEPT) are disclosed under-accepts; rows 3-6 (source
REJECT) reject on both sides.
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
UNIT = "CU-088-linked-list"
TAG = "cu088"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("dd" * 32)
POLICY = bytes.fromhex("ee" * 28)
ROOTKEY = b"root"
NFT_VALUE = C.Map(((C.b(POLICY), C.Map(((C.b(ROOTKEY), C.i(1)),))),))
UNIT_DATA = C.Constr(0, ())


def root_datum(payload: bytes):
    return C.Constr(0, (C.Constr(0, (C.b(payload),)), C.nothing()))


def tx_out_full(pkh: bytes, value, datum_opt) -> C.Data:
    return C.Constr(0, (C.ledger_address(pkh), value, datum_opt, C.nothing()))


def tx_in_full(tx_id: bytes, index: int, pkh: bytes, value, datum_opt) -> C.Data:
    return C.Constr(0, (C.tx_out_ref(tx_id, index), tx_out_full(pkh, value, datum_opt)))


def inline(datum) -> C.Data:
    return C.Constr(2, (datum,))


GOOD = root_datum(b"root-payload")
GOOD2 = root_datum(b"root-payload-v2")
ADA_PART = C.Map((((C.b(b""), C.i(2_000_000)),)))
NFT_PART = C.Map((((C.b(ROOTKEY), C.i(1)),)))
VAL = C.Map((((C.b(b""), ADA_PART), (C.b(POLICY), NFT_PART))))
OWN = bytes.fromhex("ab" * 28)

# Update-shaped tx: own input carries exactly one list NFT + inline root
# datum; continuation output preserves address, NFT and link.
upd_inputs = [tx_in_full(TXID, 0, OWN, VAL, inline(GOOD))]
upd_outputs = [tx_out_full(OWN, VAL, inline(GOOD2))]


def ctx_spending(inputs, outputs, datum, mint=None, signers=()):
    info = C.tx_info(inputs=inputs, outputs=outputs, mint=mint,
                     signatories=list(signers))
    return C.script_context(info, UNIT_DATA,
                            C.spending_script_info(TXID, 0, datum))


cases = [
    ("root update preserved continuation callbacks-true (source ACCEPT; artifact REJECT: disclosed under-accept, legs dropped)",  # linked-list.ak:1216-1314
     ctx_spending(upd_inputs, upd_outputs, GOOD), GOOD, UNIT_DATA, "accept", "reject"),
    ("root lovelace-only change callbacks-true (source ACCEPT; artifact REJECT: disclosed under-accept, legs dropped)",  # linked-list.ak:1216-1314
     ctx_spending(upd_inputs, [tx_out_full(OWN, VAL, inline(GOOD))], GOOD),
     GOOD, UNIT_DATA, "accept", "reject"),
    ("no list-policy token (source REJECT empty token-map; artifact REJECT, legs dropped)",  # linked-list.ak:1193-1198
     ctx_spending([C.tx_in(TXID, 0, OWN, 2_000_000)], upd_outputs, GOOD),
     GOOD, UNIT_DATA, "reject", "reject"),
    ("non-Element datum (source REJECT expect Element; artifact REJECT, legs dropped)",  # linked-list.ak:1249
     ctx_spending(upd_inputs, upd_outputs, C.i(7)),
     C.i(7), UNIT_DATA, "reject", "reject"),
    ("minting purpose empty mint (source REJECT no-mint; artifact REJECT)",  # linked-list.ak:519-614
     C.script_context(C.tx_info(signatories=[]), UNIT_DATA,
                      C.minting_script_info(POLICY)),
     GOOD, UNIT_DATA, "reject", "reject"),
    ("rewarding purpose (source REJECT spend/mint split; artifact REJECT)",  # linked-list.ak:33-40
     C.script_context(C.tx_info(signatories=[]), UNIT_DATA,
                      C.rewarding_script_info()),
     GOOD, UNIT_DATA, "reject", "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
