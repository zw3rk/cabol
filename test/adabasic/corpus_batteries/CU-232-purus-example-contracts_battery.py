# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-232-purus-example-contracts
#   original: mlabs-haskell/purus @ f4d50126ecccb92cf4d939f0c0a18dc5294c4692 : tests/purus/passing/CoreFn/Validator/Validator.purs
#   fetched blob sha: 59ef1b65ad2f1f3635368973945afa930cfeee45 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Validator.purs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (validateIfSignedBy binds the datum as an ignored BuiltinData `_`, Validator.purs:43; no datum record is declared)
#   redeemer: none (validateIfSignedBy binds the redeemer as an ignored BuiltinData `_`, Validator.purs:43; no redeemer record is declared)
# WIRE-DATUM: Constr(tags=0;arity=0)|bytes|none @ Validator.purs:43
# WIRE-REDEEMER: Constr(tags=0;arity=0)|bytes|int @ Validator.purs:43
#   row 1: Validator.purs:42-43
#   row 2: Validator.purs:42-43
#   row 3: Validator.purs:42-43
#   row 4: Validator.purs:43
#   row 5: Validator.purs:43
#   row 6: Validator.purs:43
#   row 7: Validator.purs:43
#   row 8: Validator.purs:43
#   row 9: Validator.purs:43
#   row 10: Validator.purs:43
#   row 11: Validator.purs:43
#   row 12: Validator.purs:40
#   row 13: Validator.purs:40
#   row 14: Validator.purs:40
#   row 15: Validator.purs:40
#   row 16: Validator.purs:40
#   row 17: Validator.purs:40
#   row 18: Validator.purs:53
#   row 19: Validator.purs:42-43
#   row 20: Validator.purs:43
#   row 21: Validator.purs:43
#   row 22: Validator.purs:43
#   row 23: Validator.purs:43
#   row 24: Validator.purs:43
#   row 25: Validator.purs:43
#!/usr/bin/env python3
"""Battery CU-232 purus example contracts (Wave 3c-3 open-world re-expression, FAITHFUL).

Oracle: Validator.purs @ f4d50126. validateIfSignedBy pkh _ _ cxtData
(Validator.purs:42-48) deserializes the script context and returns
anyList (equalsPKH pkh) signatories: it accepts exactly when some
transaction signatory equals pkh, compared by equalsByteString on the
two underlying ByteStrings (Validator.purs:39-40). validate
(Validator.purs:50-53) fixes pkh = PubKeyHash (encodeUtf8 "woop"), the
four bytes 776f6f70. Datum and redeemer are ignored (`_ _`, :43) and the
ScriptInfo purpose is never inspected.

The original is a compiler-test stand-in, not a deployable policy: a
ledger signatory is a 28-byte key hash, so a 4-byte woop signatory
cannot occur on the ledger and the original rejects every ledger-reachable
spend. The accept rows therefore feed hand-built contexts whose
signatories carry the 4-byte woop bytes the original compares against;
they are source-shaped, not ledger-reachable, and are reported that way.

The artifact is the open-world MULTI form: the same raw-bytes signatory
membership against the 4-byte constant under every purpose, never reading
the datum or redeemer. Every row carries the original's verdict
(orig == art, no disclosed differences).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-232-purus-example-contracts"
TAG = "cu232"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

WOOP = bytes.fromhex("776f6f70")  # encodeUtf8 "woop" (Validator.purs:53)
OWNER = bytes([0x11]) * 28
STRANGER = bytes([0x99]) * 28
WOOP_PREFIXED = WOOP + bytes([0x22]) * 24  # 28 bytes, first four are woop
TXID = bytes.fromhex("bb" * 32)
D0 = C.Constr(0, ())
DB = C.b(bytes([4]))
R0 = C.Constr(0, ())
RI = C.i(7)
RB = C.b(bytes([2]))


def ctx(signers, datum=None, redeemer=RI, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    si = (purpose if purpose is not None
          else C.spending_script_info(TXID, 0, datum))
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)
REW = C.rewarding_script_info()
CERT = C.certifying_script_info()
VOTE = C.voting_script_info()
PROP = C.proposing_script_info()

cases = [
    ("woop signs", ctx([WOOP]), None, RI, "accept", "accept"),  # Validator.purs:42-43 anyList (equalsPKH woop) signatories holds (ledger-unreachable: 4-byte signatory)
    ("woop plus owner", ctx([WOOP, OWNER]), None, RI, "accept", "accept"),  # Validator.purs:42-43 membership over the full list (ledger-unreachable)
    ("owner then woop", ctx([OWNER, WOOP]), None, RI, "accept", "accept"),  # Validator.purs:42-43 membership is order-free (ledger-unreachable)
    ("woop signs datum=C0[] red=C0[]", ctx([WOOP], D0, R0), D0, R0, "accept", "accept"),  # Validator.purs:43 datum and redeemer ignored
    ("woop signs datum=bytes red=bytes", ctx([WOOP], DB, RB), DB, RB, "accept", "accept"),  # Validator.purs:43 datum and redeemer ignored
    ("woop signs minting purpose", ctx([WOOP], purpose=MINT), None, RI, "accept", "accept"),  # Validator.purs:43 purpose not inspected
    ("woop signs rewarding purpose", ctx([WOOP], purpose=REW), None, RI, "accept", "accept"),  # Validator.purs:43 purpose not inspected
    ("woop signs certifying purpose", ctx([WOOP], purpose=CERT), None, RI, "accept", "accept"),  # Validator.purs:43 purpose not inspected
    ("woop signs voting purpose", ctx([WOOP], purpose=VOTE), None, RI, "accept", "accept"),  # Validator.purs:43 purpose not inspected
    ("woop signs proposing purpose", ctx([WOOP], purpose=PROP), None, RI, "accept", "accept"),  # Validator.purs:43 purpose not inspected
    ("unsigned", ctx([]), None, RI, "reject", "reject"),  # Validator.purs:43 anyList over [] is False
    ("stranger signs", ctx([STRANGER]), None, RI, "reject", "reject"),  # Validator.purs:40 28-byte key /= 4-byte woop
    ("owner signs datum=C0[]", ctx([OWNER], D0), D0, RI, "reject", "reject"),  # Validator.purs:40 datum ignored, owner /= woop
    ("woop-prefixed 28-byte key", ctx([WOOP_PREFIXED]), None, RI, "reject", "reject"),  # Validator.purs:40 equalsByteString needs equal length
    ("3-byte woo prefix", ctx([WOOP[:3]]), None, RI, "reject", "reject"),  # Validator.purs:40 shorter than woop
    ("5-byte woop plus NUL", ctx([WOOP + b"\x00"]), None, RI, "reject", "reject"),  # Validator.purs:40 longer than woop
    ("uppercase WOOP", ctx([b"WOOP"]), None, RI, "reject", "reject"),  # Validator.purs:40 byte comparison is case-sensitive
    ("many strangers no woop", ctx([STRANGER, OWNER, bytes([0x33]) * 28]), None, RI, "reject", "reject"),  # Validator.purs:53 no signatory equals woop
    ("empty-bytes signatory", ctx([b""]), None, RI, "reject", "reject"),  # Validator.purs:43 empty /= woop
    ("owner signs redeemer=bytes", ctx([OWNER], redeemer=RB), None, RB, "reject", "reject"),  # Validator.purs:43 redeemer ignored, owner /= woop
    ("owner signs datum=bytes", ctx([OWNER], DB), DB, RI, "reject", "reject"),  # Validator.purs:43 datum ignored, owner /= woop
    ("owner signs minting purpose", ctx([OWNER], purpose=MINT), None, RI, "reject", "reject"),  # Validator.purs:43 purpose not inspected, no woop
    ("owner signs rewarding purpose", ctx([OWNER], purpose=REW), None, RI, "reject", "reject"),  # Validator.purs:43 purpose not inspected, no woop
    ("owner signs voting purpose", ctx([OWNER], purpose=VOTE), None, RI, "reject", "reject"),  # Validator.purs:43 purpose not inspected, no woop
    ("owner signs proposing purpose", ctx([OWNER], purpose=PROP), None, RI, "reject", "reject"),  # Validator.purs:43 purpose not inspected, no woop
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
