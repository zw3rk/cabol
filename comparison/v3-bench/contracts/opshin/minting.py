"""Minting policy (v3-bench workload), OpShin Python -> UPLC.

Wire ABI: accept iff OWNER (28 x 0x0a) signed and the own policy mints
exactly {b"TKN": 1}; other policies in the same mint are ignored.
"""

from opshin.prelude import *


def signed_by(tx: TxInfo, pkh: PubKeyHash) -> bool:
    result = False
    for s in tx.signatories:
        if s == pkh:
            result = True
    return result


def validator(context: ScriptContext) -> None:
    tx = context.transaction
    purpose = context.purpose
    assert isinstance(purpose, Minting), "expected minting purpose"
    owner: PubKeyHash = b"\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a"
    assert signed_by(tx, owner), "owner must sign"
    tokens = tx.mint.get(purpose.policy_id, {b"": 0})
    assert tokens.get(b"TKN", 0) == 1, "must mint exactly 1 TKN"
    assert len(tokens) == 1, "own policy must mint exactly one token name"
