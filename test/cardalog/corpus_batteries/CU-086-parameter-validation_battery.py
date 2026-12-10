# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-086-parameter-validation):
#   unit: CU-086-parameter-validation
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/parameter-validation.ak
#   fetched blob sha: 1c75a0e7d84c8672917ee9cfaa56ee0cbaed195d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5bfa97d4b9918fdd6a916358121046cd2ee4641ed352265f6eba7e43bf591d2b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3f wallet instance): the library wrapper
# wrapper(hashed_parameter, parameter_serialiser, outer_redeemer,
# validator_function) (parameter-validation.ak:179-188) instantiated as
# the spending handler of one parameterized script, the doc's own worked
# example (parameter-validation.ak:4-6): an instance parameterized keyed
# to a user's wallet. parameter_serialiser = CBOR of the parameter Data
# (Plutus serialiseData over bData) and validator_function = the wallet
# signature rule (the param among tx signatories). HASHED =
# blake2b_224(cbor(wallet param 0x86*28)) is bound from the sidecar via
# `:- param(hashed_parameter, bytes)` (SUB-PARAM-1).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f wallet instance).
# WIRE SHAPE (verified row-by-row against the fetched original parameter-validation.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: the wrapper takes no datum; the consumer datum is unread @ parameter-validation.ak:179-188;
#   redeemer: ParameterizedRedeemer { param, redeemer } = Constr 0 [param, redeemer]
#   @ parameter-validation.ak:171-174
# WIRE-DATUM: Constr(tags=0;arity=0) @ parameter-validation.ak:179-188 | none @ parameter-validation.ak:179-188
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ parameter-validation.ak:171-174 | int (malformed non-record redeemer) @ parameter-validation.ak:185-186 | Constr:0:1 (row 11 one field) @ parameter-validation.ak:171-174 | Constr:1:2 (row 12 tag variant) @ parameter-validation.ak:171-174 | bytes (row 14 bare bytes) @ parameter-validation.ak:171-174
#   row 1: parameter-validation.ak:185-187 (hash ok, wallet signed: both ACCEPT)
#   row 2: parameter-validation.ak:185-187 (hash ok, extra signers: both ACCEPT)
#   row 3: parameter-validation.ak:185-187 (inner redeemer a list: both ACCEPT)
#   row 4: parameter-validation.ak:185-187 (inner redeemer Constr 1: both ACCEPT)
#   row 5: parameter-validation.ak:185-186 (hash mismatch, other wallet signs: both REJECT)
#   row 6: parameter-validation.ak:185-186 (hash mismatch, deployed wallet signs: both REJECT)
#   row 7: parameter-validation.ak:185-186 (empty param: both REJECT)
#   row 8: parameter-validation.ak:185-187 (hash ok, no signer: both REJECT)
#   row 9: parameter-validation.ak:185-187 (hash ok, other signer: both REJECT)
#   row 10: parameter-validation.ak:171-174 (param is an int: both REJECT)
#   row 11: parameter-validation.ak:171-174 (redeemer one field only: both REJECT)
#   row 12: parameter-validation.ak:171-174 (redeemer tag variant: both REJECT)
#   row 13: parameter-validation.ak:171-174 (bare int redeemer: both REJECT)
#   row 14: parameter-validation.ak:171-174 (bare bytes redeemer: both REJECT)
#   row 15: parameter-validation.ak:179-188 (minting purpose: both REJECT)
#   row 16: parameter-validation.ak:179-188 (rewarding purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-086 parameter-validation (PARTIAL: single-parameter wrapper hash gate).

Oracle: pinned lib/aiken-design-patterns/parameter-validation.ak @ dab05940,
wrapper(hashed_parameter, parameter_serialiser, outer_redeemer,
validator_function) (:179-188): destructure ParameterizedRedeemer { param,
redeemer } (:185), `expect blake2b_224(parameter_serialiser(param)) ==
hashed_parameter` (:186), then validator_function(param, redeemer) (:187),
instantiated here with the CBOR serialiser and the wallet signature rule.
The verdicts are computed by hashlib.blake2b(digest_size=28) over the
Plutus serialiseData encoding implemented below, independent of the
artifact. The apply_param family returns a hash and authorises nothing.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-086-parameter-validation"
TAG = "cu086"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

TXID = bytes.fromhex("ab" * 32)
R0 = C.Constr(0, ())
WALLET = bytes.fromhex("86" * 28)


def _head(major, n):
    if n < 24:
        return bytes([(major << 5) | n])
    if n < 256:
        return bytes([(major << 5) | 24, n])
    if n < 65536:
        return bytes([(major << 5) | 25]) + n.to_bytes(2, "big")
    return bytes([(major << 5) | 26]) + n.to_bytes(4, "big")


def cbor(d):
    """Plutus serialiseData encoding (CIP-0042 constr tags, indefinite
    non-empty lists, definite maps, 64-byte bytestring chunks)."""
    if isinstance(d, C.Integer):
        n = d.value
        return _head(0, n) if n >= 0 else _head(1, -1 - n)
    if isinstance(d, C.Bytes):
        b = d.value
        if len(b) <= 64:
            return _head(2, len(b)) + b
        out = b"\x5f"
        for i in range(0, len(b), 64):
            out += _head(2, len(b[i:i + 64])) + b[i:i + 64]
        return out + b"\xff"
    if isinstance(d, C.List):
        return b"\x80" if not d.items else b"\x9f" + b"".join(cbor(x) for x in d.items) + b"\xff"
    if isinstance(d, C.Map):
        return _head(5, len(d.pairs)) + b"".join(cbor(a) + cbor(b) for a, b in d.pairs)
    lst = b"\x80" if not d.fields else b"\x9f" + b"".join(cbor(x) for x in d.fields) + b"\xff"
    assert 0 <= d.tag <= 6
    return _head(6, 121 + d.tag) + lst


def digest(param):
    return hashlib.blake2b(cbor(param), digest_size=28).digest()


HASHED = digest(C.b(WALLET))   # the sidecar value (blake2b_224 of the CBOR of the wallet parameter)


WALLET2 = bytes.fromhex("97" * 28)


def oracle(redeemer, signers, spending=True):
    """The wrapper with serialiser = cbor-of-bData, callback = wallet signature."""
    if not spending:
        return "reject"
    if not isinstance(redeemer, C.Constr) or redeemer.tag != 0 or len(redeemer.fields) != 2:
        return "reject"
    param = redeemer.fields[0]
    if not isinstance(param, C.Bytes):
        return "reject"
    if digest(param) != HASHED:
        return "reject"
    return "accept" if param.value in signers else "reject"


def ctx(red, signers=(), datum=None, script_info=None):
    info = C.tx_info(tx_id=bytes.fromhex("ee" * 32), signatories=list(signers))
    return C.script_context(info, red, script_info or C.spending_script_info(TXID, 0, datum))


def pr(param, inner=R0):
    return C.Constr(0, (param, inner))



rows = []


def R(name, red, signers=(WALLET,), datum=None, script_info=None):
    spending = script_info is None
    rows.append((name, ctx(red, signers, datum, script_info), datum, red,
                 oracle(red, signers, spending)))


R("hash ok wallet signed", pr(C.b(WALLET)))
R("hash ok extra signers", pr(C.b(WALLET)), signers=(WALLET2, WALLET))
R("inner redeemer list", pr(C.b(WALLET), C.List((C.i(1),))))
R("inner redeemer constr1", pr(C.b(WALLET), C.Constr(1, ())))
R("hash mismatch other wallet signs", pr(C.b(WALLET2)), signers=(WALLET2,))
R("hash mismatch deployed wallet signs", pr(C.b(WALLET2)))
R("empty param", pr(C.b(b"")), signers=(b"",))
R("hash ok no signer", pr(C.b(WALLET)), signers=())
R("hash ok other signer", pr(C.b(WALLET)), signers=(WALLET2,))
R("param is int", pr(C.i(3)))
R("redeemer one field", C.Constr(0, (C.b(WALLET),)))
R("redeemer tag variant", C.Constr(1, (C.b(WALLET), R0)))
R("bare int redeemer", C.i(3))
R("bare bytes redeemer", C.b(WALLET))
R("minting purpose", pr(C.b(WALLET)), script_info=C.minting_script_info(bytes.fromhex("44" * 28)))
R("rewarding purpose", pr(C.b(WALLET)), script_info=C.rewarding_script_info())

cases = [(n, d, dt, rd, v, v) for (n, d, dt, rd, v) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
