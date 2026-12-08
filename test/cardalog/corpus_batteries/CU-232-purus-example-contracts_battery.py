# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-232-purus-example-contracts
#   original: mlabs-haskell/purus @ f4d50126ecccb92cf4d939f0c0a18dc5294c4692 : tests/purus/passing/CoreFn/Validator/Validator.purs
#   fetched blob sha: 59ef1b65ad2f1f3635368973945afa930cfeee45 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none. The pinned key PubKeyHash (encodeUtf8 "woop") (Validator.purs:50-53)
# is a source literal restated as bytes('776f6f70') in the artifact, not a deployment value.
# WIRE SHAPE (verified row-by-row against the fetched original Validator.purs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: ignored (`_ _`, Validator.purs:43); any Plutus Data is the original wire shape
#   redeemer: ignored (`_ _`, Validator.purs:43); any Plutus Data is the original wire shape
#   validator core: anyList (equalsPKH pkh) signatories (Validator.purs:43) with
#   byte equality (equalsPKH, Validator.purs:39-40) against pkh = PubKeyHash
#   (encodeUtf8 "woop") (Validator.purs:50-53); the key is the 4 bytes 776f6f70,
#   so a ledger-reachable 28-byte signatory never equals it
# WIRE-DATUM: bytes | Constr(tags=0;arity=1) | Constr(tags=1;arity=0) @ Validator.purs:43
# WIRE-REDEEMER: int | bytes | Constr(tags=0;arity=0) @ Validator.purs:43
#   row 1: Validator.purs:42-43 (spending, woop plus stranger: both ACCEPT; LEDGER-IMPOSSIBLE 4-byte signatory)
#   row 2: Validator.purs:42-43 (spending, woop only with Constr datum: both ACCEPT)
#   row 3: Validator.purs:43 (spending, woop, datum-less: both ACCEPT; datum ignored even when absent)
#   row 4: Validator.purs:42-43 (minting, woop present: both ACCEPT; purpose-free source, MULTI reading)
#   row 5: Validator.purs:42-43 (spending, 28-byte stranger only: both REJECT)
#   row 6: Validator.purs:42-43 (spending, empty signatories: both REJECT)
#   row 7: Validator.purs:39-40 (spending, well-formed 28-byte key without woop: both REJECT; length difference)
#   row 8: Validator.purs:39-40 (spending, 3-byte woop prefix only: both REJECT)
#   row 9: Validator.purs:42-43 (minting without woop: both REJECT)
#   row 10: Validator.purs:42-43 (rewarding without woop: both REJECT)
#   row 11: Validator.purs:42-43 (voting without woop: both REJECT)
#   row 12: Validator.purs:42-43 (certifying without woop: both REJECT)
#   row 13: Validator.purs:42-43 (proposing without woop: both REJECT)
#!/usr/bin/env python3
"""Battery CU-232-purus-example-contracts (FAITHFUL).

Oracle: pinned tests/purus/passing/CoreFn/Validator/Validator.purs
@ f4d5012. validateIfSignedBy pkh _ _ cxtData (Validator.purs:42-43)
accepts iff some transaction signatory equals pkh as raw bytes
(equalsPKH via equalsByteString, Validator.purs:39-40); validate pins
pkh = PubKeyHash (encodeUtf8 "woop") (Validator.purs:50-53), the four
bytes 776f6f70. Datum and redeemer are ignored. Every row matches the
original exactly on original-shaped ScriptContext data; the woop-present
accept rows feed a 4-byte signatory no real ledger carries
(LEDGER-IMPOSSIBLE, accepted exactly as the source accepts them, karda
precedent), while every 28-byte (ledger-shaped) key is correctly rejected
by the length difference.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-232-purus-example-contracts"
TAG = "cu232"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

WOOP = bytes.fromhex("776f6f70")
STRANGER = bytes.fromhex("11" * 28)
OTHER = bytes.fromhex("22" * 28)
TXID = bytes.fromhex("aa" * 32)


def spend_ctx(signers, datum, redeemer):
    info = C.tx_info(signatories=list(signers))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


def other_ctx(signers, redeemer, purpose):
    info = C.tx_info(signatories=list(signers))
    return C.script_context(info, redeemer, purpose)


MINT = C.minting_script_info(OTHER)
REWARD = C.rewarding_script_info()
VOTE = C.voting_script_info()
CERT = C.certifying_script_info()
PROP = C.proposing_script_info()

cases = [
    ("spending woop plus stranger (source ACCEPT)", spend_ctx([WOOP, STRANGER], C.b(b"datum"), C.i(0)), C.b(b"datum"), C.i(0), "accept", "accept"),  # Validator.purs:42-43
    ("spending woop only constr datum (source ACCEPT)", spend_ctx([WOOP], C.Constr(0, (C.b(b"x"),)), C.Constr(0, ())), C.Constr(0, (C.b(b"x"),)), C.Constr(0, ()), "accept", "accept"),  # Validator.purs:42-43
    ("spending woop datum-less (source ACCEPT)", spend_ctx([WOOP], None, C.b(b"r")), C.nothing(), C.b(b"r"), "accept", "accept"),  # Validator.purs:43
    ("minting woop present (source ACCEPT)", other_ctx([WOOP], C.i(7), MINT), C.b(WOOP), C.i(7), "accept", "accept"),  # Validator.purs:42-43
    ("spending stranger only (source REJECT)", spend_ctx([STRANGER], C.b(b"datum"), C.i(0)), C.b(b"datum"), C.i(0), "reject", "reject"),  # Validator.purs:42-43
    ("spending empty signatories (source REJECT)", spend_ctx([], C.b(b"datum"), C.i(0)), C.b(b"datum"), C.i(0), "reject", "reject"),  # Validator.purs:42-43
    ("spending well-formed key without woop (source REJECT)", spend_ctx([OTHER], C.b(b"datum"), C.i(0)), C.b(b"datum"), C.i(0), "reject", "reject"),  # Validator.purs:39-40
    ("spending woop prefix only (source REJECT)", spend_ctx([b"woo"], C.b(b"datum"), C.i(0)), C.b(b"datum"), C.i(0), "reject", "reject"),  # Validator.purs:39-40
    ("minting without woop (source REJECT)", other_ctx([STRANGER], C.i(7), MINT), C.b(STRANGER), C.i(7), "reject", "reject"),  # Validator.purs:42-43
    ("rewarding without woop (source REJECT)", other_ctx([STRANGER], C.i(0), REWARD), C.b(STRANGER), C.i(0), "reject", "reject"),  # Validator.purs:42-43
    ("voting without woop (source REJECT)", other_ctx([STRANGER], C.i(0), VOTE), C.b(STRANGER), C.i(0), "reject", "reject"),  # Validator.purs:42-43
    ("certifying without woop (source REJECT)", other_ctx([STRANGER], C.i(0), CERT), C.b(STRANGER), C.i(0), "reject", "reject"),  # Validator.purs:42-43
    ("proposing without woop (source REJECT)", other_ctx([STRANGER], C.i(0), PROP), C.b(STRANGER), C.i(0), "reject", "reject"),  # Validator.purs:42-43
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
