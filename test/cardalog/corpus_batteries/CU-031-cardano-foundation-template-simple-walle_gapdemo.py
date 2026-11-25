# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-031-cardano-foundation-template-simple-walle
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-wallet/onchain/aiken/validators/funds.ak
#   fetched blob sha: 1d9fa58ef29fd8fce3f27e51bc67ac9cdb7c207e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over (owner, wallet_script_hash) (funds.ak:20). Only the
# owner parameter has a cardalog call site (tx_signer/2 over funds_owner/1,
# funds.ak:67-70,75); wallet_script_hash feeds only the gapped
# intent-input/value/mint legs and takes no sidecar value (disclosed dead
# payload, not fabricated). The battery instantiates owner = S1 (enrolled
# source fact) via the sidecar funds_owner/1 (CBOR bytes of the 28-byte key).
# WIRE SHAPE (verified row-by-row against the fetched original funds.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, ignored (_datum_opt, funds.ak:22); Nothing or Just(any)
#   redeemer: Action = ExecuteTx | Withdraw (funds.ak:15-18), Constr 0 / Constr 1, nullary
#   validator core: funds(owner, wallet_script_hash) spend validator (funds.ak:21-23)
#   accept rule: ExecuteTx needs intent flow + exact payment + burn + owner (funds.ak:35-70);
#     Withdraw needs owner signature only (funds.ak:75); else fail (funds.ak:79-81)
# WIRE-DATUM: Constr(tags=1;arity=0) (Nothing) @ funds.ak:22; Constr(tags=0;arity=1) (Just unit) @ funds.ak:22
# WIRE-REDEEMER: Constr(tags=0;arity=0) (ExecuteTx) @ funds.ak:15-18; Constr(tags=1;arity=0) (Withdraw) @ funds.ak:15-18; Constr:5:0 (row 9 unknown tag) @ funds.ak:15-18
#   row 1: funds.ak:75 (owner-signed Withdraw: source ACCEPT)
#   row 2: funds.ak:22 (owner-signed Withdraw with Just datum: source ignores datum, ACCEPT)
#   row 3: funds.ak:35-70 (owner-signed ExecuteTx without intent flow: source REJECT, artifact ACCEPT -> disclosed)
#   row 4: funds.ak:35-70 (owner + non-member ExecuteTx without intent flow: source REJECT, artifact ACCEPT -> disclosed)
#   row 5: funds.ak:75 (non-member Withdraw: source REJECT)
#   row 6: funds.ak:75 (unsigned Withdraw: source REJECT)
#   row 7: funds.ak:35-70 (unsigned ExecuteTx: source REJECT)
#   row 8: funds.ak:79-81 (minting purpose: source REJECT not-spending, artifact REJECT)
#   row 9: funds.ak:15-18 (unknown redeemer tag: source REJECT, artifact REJECT)
#!/usr/bin/env python3
"""Battery CU-031-cardano-foundation-template-simple-walle (RECORDED-GAP: ExecuteTx widening disclosed).

Oracle: pinned original simple-wallet/onchain/aiken/validators/funds.ak
@ cbc86fc5 (fetched 2903 bytes, blob 1d9fa58e...). The spend validator has
two redeemer paths: ExecuteTx (Constr 0) consumes the intent UTxO, pays the
recipient exactly, burns the marker, and needs the owner signature
(funds.ak:35-70); Withdraw (Constr 1) is an unconditional owner-only sweep
(funds.ak:75); any other purpose fails (funds.ak:79-81).

The artifact (with funds_owner := S1) carries the expressible subset: the
spending head with the datum ignored, redeemer tag dispatch, and the
owner-signature check on both paths. The Withdraw leg, non-spending
rejection, and unknown-redeemer rejection match the source exactly. The
ExecuteTx leg accepts any owner-signed Constr-0 spend, omitting the gapped
intent-consumption/exact-payment/marker-burn conjuncts (rows 3-4 DISCLOSED:
orig reject, artifact accept on original-shaped data) -- hence
RECORDED-GAP, not PARTIAL.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-031-cardano-foundation-template-simple-walle"
TAG = "cu031"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

S1 = bytes.fromhex("11" * 28)
SX = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
NOTHING = C.nothing()
UNIT_DATA = C.Constr(0, ())
JUST_UNIT = C.just(UNIT_DATA)
EXEC_TX = C.Constr(0, ())
WITHDRAW = C.Constr(1, ())
WRONG_TAG = C.Constr(5, ())

MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, datum=NOTHING, redeemer=WITHDRAW, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum if datum is not None else None)
    return C.script_context(info, redeemer, si)


cases = [
    ("owner-signed Withdraw Nothing datum (source ACCEPT)", ctx([S1]), NOTHING, WITHDRAW, "accept", "accept"),  # funds.ak:75
    ("owner-signed Withdraw Just-unit datum (source ACCEPT datum ignored)", ctx([S1], datum=JUST_UNIT), JUST_UNIT, WITHDRAW, "accept", "accept"),  # funds.ak:22
    ("owner-signed ExecuteTx no intent flow (source REJECT: disclosed)", ctx([S1], redeemer=EXEC_TX), NOTHING, EXEC_TX, "reject", "accept"),  # funds.ak:35-70
    ("owner plus non-member ExecuteTx no intent flow (source REJECT: disclosed)", ctx([S1, SX], redeemer=EXEC_TX), NOTHING, EXEC_TX, "reject", "accept"),  # funds.ak:35-70
    ("non-member Withdraw (source REJECT)", ctx([SX]), NOTHING, WITHDRAW, "reject", "reject"),  # funds.ak:75
    ("unsigned Withdraw (source REJECT)", ctx([]), NOTHING, WITHDRAW, "reject", "reject"),  # funds.ak:75
    ("unsigned ExecuteTx (source REJECT)", ctx([], redeemer=EXEC_TX), NOTHING, EXEC_TX, "reject", "reject"),  # funds.ak:35-70
    ("minting purpose (source REJECT not-spending)", ctx([S1], purpose=MINT), NOTHING, WITHDRAW, "reject", "reject"),  # funds.ak:79-81
    ("unknown redeemer tag (source REJECT)", ctx([S1], redeemer=WRONG_TAG), NOTHING, WRONG_TAG, "reject", "reject"),  # funds.ak:15-18
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
