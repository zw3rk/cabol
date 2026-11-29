# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-232-purus-example-contracts
#   original: mlabs-haskell/purus @ f4d50126ecccb92cf4d939f0c0a18dc5294c4692 : tests/purus/passing/CoreFn/Validator/Validator.purs
#   fetched blob sha: 59ef1b65ad2f1f3635368973945afa930cfeee45 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite, disclosed): the source pins
# its key in-module: pkh = PubKeyHash (Builtin.encodeUtf8 "woop")
# (Validator.purs:53) -- the 4 bytes 776f6f70, a compiler-test stand-in,
# not a well-formed key hash. No locked spelling can carry it: pkh/1
# demands 56 hex (LD-D4), datum relocation would change the policy (the
# source ignores its datum), and SUB-PARAM-1 bars identity literals in
# source and sidecars -- so the artifact carries the CU-148 56-zero
# instantiation placeholder (each real deployment instantiates its own
# key). The signature-membership policy shape is otherwise exact.
# WIRE SHAPE (verified row-by-row against the fetched original Validator.purs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: ignored `_ _` (Validator.purs:43) -- any Data; fed unit (+ one bytes row)
#   redeemer: ignored `_ _` (Validator.purs:43) -- any Data; fed unit
#   accept rule: anyList (equalsPKH pkh) signatories (Validator.purs:43)
# WIRE-DATUM: unit (ignored) | bytes @ Validator.purs:43-53
# WIRE-REDEEMER: unit (ignored) @ Validator.purs:50-53
#   row 1: Validator.purs:43,53 ("woop"-bytes signs: source ACCEPT; artifact REJECT: disclosed instantiation)
#   row 2: Validator.purs:43,53 (zero-key signs: source REJECT woop absent; artifact ACCEPT: disclosed)
#   row 3: Validator.purs:43 (nobody signs: both REJECT)
#   row 4: Validator.purs:43 (non-member signs: both REJECT)
#   row 5: Validator.purs:43 (bytes datum ignored by source; zero-key signs: disclosed as row 2)
#   row 6: Validator.purs:43 (minting purpose: not this spending script; both REJECT)
#!/usr/bin/env python3
"""Battery CU-232-purus-example-contracts (PARTIAL: instantiation key disclosed).

Oracle: pinned tests/purus/passing/CoreFn/Validator/Validator.purs @
f4d50126 (fetched c11d9354... bytes). The whole on-chain policy is one
signer leg: validate = validateIfSignedBy pkh ignoring datum and redeemer
(Validator.purs:50-53), admitting iff anyList (equalsPKH pkh) signatories
(:43) with pkh = PubKeyHash (Builtin.encodeUtf8 "woop") (:53).

The artifact renders that exact shape with the 56-zero instantiation
placeholder for the malformed 4-byte source key (see header). Rows 1-2 and
5 are DISCLOSED instantiation differences: the source accepts exactly the
transactions whose signatory set contains the "woop" bytes (row 1 feeds a
ledger-uninhabited 4-byte signatory to exhibit the pure-script verdict)
and the artifact accepts exactly those containing the zero key.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-232-purus-example-contracts"
TAG = "cu232"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

ZERO = bytes(28)
WOOP = b"woop"
RANDOM = bytes.fromhex("ab" * 28)
TXID = bytes.fromhex("aa" * 32)
UNIT_DATA = C.Constr(0, ())


def ctx(signers, datum=UNIT_DATA, redeemer=UNIT_DATA, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, ZERO, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("woop-bytes sign (source ACCEPT pure-script; artifact REJECT: disclosed)", ctx([WOOP]), UNIT_DATA, UNIT_DATA, "accept", "reject"),  # Validator.purs:43,53
    ("zero-key signs (source REJECT; artifact ACCEPT: disclosed)", ctx([ZERO]), UNIT_DATA, UNIT_DATA, "reject", "accept"),  # Validator.purs:43,53
    ("nobody signs (both REJECT)", ctx([]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # Validator.purs:43
    ("non-member signs (both REJECT)", ctx([RANDOM]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # Validator.purs:43
    ("bytes datum ignored (source REJECT; artifact ACCEPT: disclosed)", ctx([ZERO], datum=C.b(b"x" * 28)), C.b(b"x" * 28), UNIT_DATA, "reject", "accept"),  # Validator.purs:43
    ("minting purpose (both REJECT)", ctx([ZERO], purpose=MINT), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # Validator.purs:43
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
