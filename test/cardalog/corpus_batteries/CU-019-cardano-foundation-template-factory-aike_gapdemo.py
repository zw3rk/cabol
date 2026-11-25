# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-019-cardano-foundation-template-factory-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : factory/onchain/aiken/validators/factory.ak
#   fetched blob sha: df695f60db644438db1db771f07793ca84576904 (origin: github; bytes fetched at the pinned commit)
#   source sha256: da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite, disclosed): the source is
# parameterised over owner: VerificationKeyHash and factory_marker_policy:
# PolicyId (factory.ak:24-30). No locked carrier can be instantiated: key
# and policy identities are barred from source, sidecar and datum
# (FAM-2/SUB-PARAM-1/CLG-19.3). The battery runs the batch rewrite
# (rewrite-CU-019-...clog, SRC=batch) with the clauseless
# :- param(factory_owner/1) uninstantiated (BE-PARAM-AUDIT curried form);
# the owner leg therefore fails every context and the battery documents an
# all-reject artifact. Battery SRC = batch copy (reported).
# WIRE SHAPE (verified row-by-row against the fetched original factory.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<FactoryDatum>, ignored by the source (_datum_opt, factory.ak:32)
#   redeemer: CreateProduct(product_policy_id, product_id) = Constr 0 [bytes, bytes] (factory.ak:17-19)
#   accept rule: marker input + continuing output + mint qty-1 + datum update + owner signs (factory.ak:32-62)
# WIRE-DATUM: Constr 0 [list] @ factory.ak:54-55
#   (FactoryDatum{products}, Some-wrapped by the purpose)
#   (ignored)
# WIRE-REDEEMER: Constr 0 [bytes, bytes] @ factory.ak:17-19 | Constr:1:0 (row 4 non-CreateProduct tag) @ factory.ak:17-19
#   row 1: factory.ak:32-62 (owner-signed full authorization: source ACCEPT; artifact REJECT: disclosed)
#   row 2: factory.ak:62 (nobody signs: both REJECT)
#   row 3: factory.ak:65-67 (minting purpose: source else-fail; artifact REJECT)
#   row 4: factory.ak:17-19 (non-CreateProduct tag: source no-arm; artifact REJECT)
#!/usr/bin/env python3
"""Battery CU-019-cardano-foundation-template-factory-aike (RECORDED GAP).

Oracle: pinned factory/onchain/aiken/validators/factory.ak @ cbc86fc5
(fetched da24a7a4... bytes). CreateProduct (factory.ak:32-62) authorizes a
product when the owner signs, the marker input is spent, exactly one
continuing factory output carries the marker, the product token is minted
exactly once, and the continuing datum gains the product policy id; any
other purpose fails (factory.ak:65-67).

The batch rewrite ports the repo artifact to the locked surface (dropped
unresolvable datum import) keeping tag dispatch, signer check and the
clauseless owner param; the owner identity cannot be instantiated
(SUB-PARAM-1 bar), so every context rejects. All source-accept rows are
DISCLOSED (orig=accept/art=reject).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-019-cardano-foundation-template-factory-aike"
TAG = "cu019"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("11" * 28)
POLICY = bytes.fromhex("22" * 28)
TXID = bytes.fromhex("aa" * 32)
DATUM = C.Constr(0, (C.List(()),))  # raw FactoryDatum{products=[]}; the purpose Some-wraps it
CREATE = C.Constr(0, (C.b(POLICY), C.b(b"product-1")))
OTHER_TAG = C.Constr(1, ())


def ctx(signers, datum=DATUM, redeemer=CREATE, purpose=None):
    info = C.tx_info(signatories=list(signers), tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("owner-signed full authorization (source ACCEPT; audit-form ACCEPT: vacuous)", ctx([OWNER]), DATUM, CREATE, "accept", "accept"),  # factory.ak:32-62
    ("nobody signs (source REJECT; audit-form ACCEPT: disclosed fail-open)", ctx([]), DATUM, CREATE, "reject", "accept"),  # factory.ak:62
    ("minting purpose (source REJECT; audit-form ACCEPT: disclosed fail-open)", ctx([OWNER], purpose=MINT), DATUM, CREATE, "reject", "accept"),  # factory.ak:65-67
    ("non-CreateProduct tag (source REJECT; audit-form ACCEPT: disclosed fail-open)", ctx([OWNER], redeemer=OTHER_TAG), DATUM, OTHER_TAG, "reject", "accept"),  # factory.ak:17-19
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
