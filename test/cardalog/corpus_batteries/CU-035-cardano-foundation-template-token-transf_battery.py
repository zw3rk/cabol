# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-035-cardano-foundation-template-token-transf):
#   unit: CU-035-cardano-foundation-template-token-transf
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : token-transfer/onchain/aiken/validators/token-transfer.ak
#   fetched blob sha: 49e21c547ae3dc78023346f00c48d62b0e2f18a3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over receiver: VerificationKeyHash, policy: PolicyId,
# assetName: ByteArray (token-transfer.ak:25-29). The battery instantiates
# the pinned in-file test application: RECEIVER, POLICY, ASSET = TestAsset,
# the mocktail test values named in the pinned tests (should_withdraw_*,
# should_withdraw_other_assets). `:- param(receiver, pkh)`,
# `:- param(policy, bytes)` and `:- param(asset_name, bytes)` are bound
# from this sidecar in declaration order (SUB-PARAM-1; deployment
# configuration, never source literals).
# (CU-035-cardano-foundation-template-token-transf.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: single-input gate,
# out_value_data + map_entry folds, zero-count foreign-token checks).
# WIRE SHAPE (verified row-by-row against the fetched original token-transfer.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the spend arms ignore datum and redeemer: token-transfer.ak:33-34)
#   redeemer: ignored Data (token-transfer.ak:33-34)
# WIRE-DATUM: none @ token-transfer.ak:33-34
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ token-transfer.ak:33-34
#   row 1: token-transfer.ak should_withdraw_only_expected_input (receiver withdraws the expected asset: both ACCEPT)
#   row 2: token-transfer.ak should_not_withdraw_unwanted_spend (foreign token name leaves: both REJECT)
#   row 3: token-transfer.ak should_not_withdraw_unwanted_spend variant (foreign policy leaves: both REJECT)
#   row 4: token-transfer.ak should_not_withdraw_without_signature (receiver does not sign: both REJECT)
#   row 5: token-transfer.ak should_withdraw_other_assets (input lacks the target policy, dust escape: both ACCEPT)
#   row 6: token-transfer.ak:43-56 (re-locking to the script address may carry anything: both ACCEPT)
#   row 7: token-transfer.ak:43-56 (the expected asset alone may leave: no unexpected policy or name: both ACCEPT)
#   row 8: token-transfer.ak else (a spending validator handles no minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-035 token-transfer (FAITHFUL: receiver gate and anti-batching exact).

Oracle: pinned token-transfer/onchain/aiken/validators/token-transfer.ak
@ cbc86fc5d. The validator is parameterised on (receiver, policy,
assetName). When the spent input carries the target policy, only the
receiver can spend and no foreign token may leave the script address in
the same transaction; inputs lacking the target policy are spendable by
anyone (dust escape hatch).

The artifact reads the single spent input under a single-input gate and
checks the input value and every output value with map_entry folds
(Wave 3d-3 out_value_data/2).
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
UNIT = "CU-035-cardano-foundation-template-token-transf"
TAG = "cu035"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-035-cardano-foundation-template-token-transf.params.json")

RECEIVER = bytes.fromhex("22" * 28)
POLICY = bytes.fromhex("11" * 28)
OTHER_POLICY = bytes.fromhex("33" * 28)
ASSET = b"TestAsset"
UNWANTED = b"UnwantedAsset"
TXID = bytes.fromhex("ab" * 32)


def script_addr(ph=POLICY):
    return C.Constr(0, (C.Constr(1, (C.b(ph),)), C.nothing()))


def key_addr(pkh):
    return C.ledger_address(pkh)


def value(lovelace, assets=()):
    # Like aiken assets.add: same-policy assets merge into one inner map
    # (Value maps carry unique policy keys on a real ledger).
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def txout(addr, lovelace, assets=()):
    return C.Constr(0, (addr, value(lovelace, assets), C.Constr(0, ()), C.nothing()))


def txin(addr, lovelace, assets=()):
    return C.Constr(0, (C.tx_out_ref(TXID, 0), txout(addr, lovelace, assets)))


def ctx(inputs, outputs, signers):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs),
                     signatories=list(signers), tx_id=TXID)
    si = C.spending_script_info(TXID, 0, None)
    return C.script_context(info, C.Constr(0, ()), si)


SELF_IN = txin(script_addr(), 2_000_000, [(POLICY, ASSET, 10)])
DUST_IN = txin(script_addr(), 2_000_000, [(OTHER_POLICY, b"NotExpected", 10)])

cases = [
    ("receiver withdraws expected asset", ctx([SELF_IN], [], [RECEIVER]), None, C.Constr(0, ()), "accept", "accept"),  # should_withdraw_only_expected_input
    ("foreign token name leaves", ctx([SELF_IN], [txout(key_addr(RECEIVER), 1_000_000, [(POLICY, ASSET, 10), (POLICY, UNWANTED, 10)])], [RECEIVER]), None, C.Constr(0, ()), "reject", "reject"),  # should_not_withdraw_unwanted_spend
    ("foreign policy leaves", ctx([SELF_IN], [txout(key_addr(RECEIVER), 1_000_000, [(OTHER_POLICY, b"X", 5)])], [RECEIVER]), None, C.Constr(0, ()), "reject", "reject"),  # token-transfer.ak:47-52
    ("receiver does not sign", ctx([SELF_IN], [], []), None, C.Constr(0, ()), "reject", "reject"),  # should_not_withdraw_without_signature
    ("dust without target policy", ctx([DUST_IN], [], [bytes(28)]), None, C.Constr(0, ()), "accept", "accept"),  # should_withdraw_other_assets
    ("re-lock to self may carry anything", ctx([SELF_IN], [txout(script_addr(), 500_000, [(OTHER_POLICY, b"X", 5)])], [RECEIVER]), None, C.Constr(0, ()), "accept", "accept"),  # token-transfer.ak:43-56
    ("expected asset alone may leave", ctx([SELF_IN], [txout(key_addr(RECEIVER), 1_000_000, [(POLICY, ASSET, 10)])], [RECEIVER]), None, C.Constr(0, ()), "accept", "accept"),  # token-transfer.ak:43-56
    ("minting purpose", C.script_context(C.tx_info(tx_id=TXID), C.Constr(0, ()), C.minting_script_info(bytes(28))), None, C.Constr(0, ()), "reject", "reject"),  # token-transfer.ak else
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
