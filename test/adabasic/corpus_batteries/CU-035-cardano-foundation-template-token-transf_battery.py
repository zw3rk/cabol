# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-035-cardano-foundation-template-token-transf
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : token-transfer/onchain/aiken/validators/token-transfer.ak
#   fetched blob sha: 49e21c547ae3dc78023346f00c48d62b0e2f18a3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# token-transfer.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (source ignores _datum_opt: Option<Data>, token-transfer.ak:26)
#   redeemer: none (source ignores _redeemer: Data, token-transfer.ak:27)
# WIRE-DATUM: Constr(tags=0;arity=0)|none @ token-transfer.ak:26
# WIRE-REDEEMER: Constr(tags=0;arity=0)|int @ token-transfer.ak:27
#   row 1: token-transfer.ak:73
#   row 2: token-transfer.ak:73
#   row 3: token-transfer.ak:73
#   row 4: token-transfer.ak:73
#   row 5: token-transfer.ak:63-68
#   row 6: token-transfer.ak:58-60
#   row 7: token-transfer.ak:47-56
#   row 8: token-transfer.ak:67
#   row 9: token-transfer.ak:67
#   row 10: token-transfer.ak:49-50
#   row 11: token-transfer.ak:53-56
#   row 12: token-transfer.ak:66
#   row 13: token-transfer.ak:41
#   row 14: token-transfer.ak:58-60
#   row 15: token-transfer.ak:77-79
#   row 16: token-transfer.ak:77-79
#   row 17: token-transfer.ak:32
#   row 18: token-transfer.ak:26
#   row 19: token-transfer.ak:27
#   row 20: token-transfer.ak:46-50
#   row 21: token-transfer.ak:49-50
#   row 22: token-transfer.ak:58-60
#!/usr/bin/env python3
"""Battery CU-035 token-transfer spending (Wave 3a open-world re-expression).

Oracle: pinned original token-transfer.ak @ cbc86fc5: validator
token_transfer(receiver, policy, assetName) (:20-24) applied per
instance; spend ignores _datum_opt and _redeemer (:26-27), locates the
spent input (:32), and branches on whether the spent value holds the
target policy (:34-36). Some: no non-script-address output may carry a
foreign policy or an unexpected asset name of the policy (:42-62), the
spent value must hold the target asset name (:66) and the receiver must
sign (:67). None: unconditionally True (:73). else(_) fail (:77-79).

Instance under test: receiver = 0xaa*28, policy = 0x05*28, assetName =
"tok" (hex 746f6b), delivered through the --params deployment sidecar
generated here at runtime. The artifact decodes the spent input and every
output as shaped records (value as a nested map), so every row carries
the original's verdict (no disclosed differences).
"""
import json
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
UNIT = "CU-035-cardano-foundation-template-token-transf"
TAG = "cu035"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

RECEIVER = bytes([0xaa]) * 28
STRANGER = bytes([0x99]) * 28
POLICY = bytes([5]) * 28
OTHER_POLICY = bytes([9]) * 28
NAME = b"tok"
OTHER_NAME = b"other"
SCRIPT = bytes([0x35]) * 28
TXID = bytes.fromhex("35" * 32)
ELSEWHERE = bytes.fromhex("36" * 32)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu035.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Receiver": RECEIVER.hex(), "TargetPolicy": POLICY.hex(),
               "TargetName": NAME.hex()}, _f)

UNIT_DATA = C.Constr(0, ())
RED_INT = C.i(42)
MINT = C.minting_script_info(bytes([6]) * 28)


def script_address():
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))


def value(lovelace, *assets):
    """assets: (policy, ((name, qty), ...)) groups after the ADA entry."""
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def out(address, val):
    return C.Constr(0, (address, val, C.Constr(0, ()), C.nothing()))


def pk_out(pkh, val):
    return out(C.ledger_address(pkh), val)


def tx_in_value(tx_id, index, val):
    return C.Constr(0, (C.tx_out_ref(tx_id, index), out(script_address(), val)))


def ctx(signers, spent_value, outputs, purpose=None, datum=None,
        redeemer=UNIT_DATA, spent_ref=TXID):
    info = C.tx_info(inputs=[tx_in_value(spent_ref, 0, spent_value)],
                     outputs=list(outputs), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


DUST = value(2_000_000)
OTHER_ASSET = value(2_000_000, (OTHER_POLICY, ((b"zzz", 7),)))
WITH_ASSET = value(2_000_000, (POLICY, ((NAME, 5),)))
WITH_EXTRA = value(2_000_000, (POLICY, ((NAME, 5), (OTHER_NAME, 1))))
WRONG_NAME = value(2_000_000, (POLICY, ((OTHER_NAME, 1),)))
CLEAN = [pk_out(STRANGER, value(2_000_000))]
FOREIGN_POLICY_OUT = [pk_out(STRANGER, value(2_000_000, (OTHER_POLICY, ((b"evil", 1),))))]
FOREIGN_NAME_OUT = [pk_out(STRANGER, value(2_000_000, (POLICY, ((OTHER_NAME, 1),))))]
TOKEN_TO_RECEIVER = [pk_out(RECEIVER, value(2_000_000, (POLICY, ((NAME, 5),))))]
RELOCK = [out(script_address(), value(2_000_000, (POLICY, ((NAME, 5),))))]
SCRIPT_FOREIGN = [out(script_address(),
                      value(2_000_000, (OTHER_POLICY, ((b"evil", 1),))))]

cases = [
    ("dust receiver signs", ctx([RECEIVER], DUST, CLEAN), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:73 None branch True
    ("dust stranger signs", ctx([STRANGER], DUST, CLEAN), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:73 escape hatch
    ("dust unsigned, foreign policy leaves", ctx([], DUST, FOREIGN_POLICY_OUT), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:73 None branch skips the scan
    ("other policy held, stranger signs", ctx([STRANGER], OTHER_ASSET, CLEAN), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:73 unrelated tokens spendable by anyone
    ("asset present receiver signs ada-only output", ctx([RECEIVER], WITH_ASSET, CLEAN), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:63-68 and{} holds
    ("asset present, token re-locked at script address", ctx([RECEIVER], WITH_ASSET, RELOCK), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:58-60 same address is not a departure
    ("asset present, expected token paid to receiver", ctx([RECEIVER], WITH_ASSET, TOKEN_TO_RECEIVER), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:47-56 expected policy and name are not unexpected
    ("asset present stranger signs", ctx([STRANGER], WITH_ASSET, CLEAN), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:67 key_signed fails
    ("asset present unsigned", ctx([], WITH_ASSET, CLEAN), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:67 key_signed fails
    ("asset present, foreign policy departs", ctx([RECEIVER], WITH_ASSET, FOREIGN_POLICY_OUT), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:49-50 has_unexpected_policies
    ("asset present, unexpected name of policy departs", ctx([RECEIVER], WITH_ASSET, FOREIGN_NAME_OUT), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:53-56 has_unexpected_names
    ("policy held under another name only, receiver signs", ctx([RECEIVER], WRONG_NAME, CLEAN), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:66 has_key(expected_tokens, assetName) fails
    ("asset present with an extra name in the input", ctx([RECEIVER], WITH_EXTRA, CLEAN), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:41 input tokens are not scanned for names
    ("asset present, foreign policy stays at script address", ctx([RECEIVER], WITH_ASSET, SCRIPT_FOREIGN), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:58-60 address == spent address is never a departure
    ("asset present minting purpose", ctx([RECEIVER], WITH_ASSET, CLEAN, purpose=MINT), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:77-79 else fail
    ("dust rewarding purpose", ctx([RECEIVER], DUST, CLEAN, purpose=C.rewarding_script_info()), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:77-79 else fail
    ("spent input missing from inputs", ctx([RECEIVER], DUST, CLEAN, spent_ref=ELSEWHERE), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:32 expect Some(spent_input) fails
    ("dust, datum Constr 0 [] present", ctx([STRANGER], DUST, CLEAN, datum=UNIT_DATA), UNIT_DATA, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:26 datum ignored
    ("asset present, redeemer I 42", ctx([RECEIVER], WITH_ASSET, CLEAN, redeemer=RED_INT), None, RED_INT, "accept", "accept"),  # token-transfer.ak:27 redeemer ignored
    ("asset present, foreign policy and name both depart", ctx([RECEIVER], WITH_ASSET, FOREIGN_POLICY_OUT + FOREIGN_NAME_OUT), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:46-50 any() over outputs
    ("asset present, clean output then foreign output", ctx([RECEIVER], WITH_ASSET, CLEAN + FOREIGN_POLICY_OUT), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:49-50 any() finds the second output
    ("asset present, relock plus ada-only to stranger", ctx([RECEIVER], WITH_ASSET, RELOCK + CLEAN), None, UNIT_DATA, "accept", "accept"),  # token-transfer.ak:58-60 only departures matter
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
