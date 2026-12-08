# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-108-opshin-example-nft-minting-policy):
#   unit: CU-108-opshin-example-nft-minting-policy
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/nft_minting_policy.py
#   fetched blob sha: 7d7821e77c4d9f1ac6cff456ffe2a877f3e62ef7 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: redeemer TxOutRef
# decode, cons_byte/append_bytes name derivation, tx_mint/5 census, tx_input/3
# provenance).
# WIRE SHAPE (verified row-by-row against the fetched original nft_minting_policy.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy has no datum; nft_minting_policy.py:10)
#   redeemer: initial_spend: TxOutRef = Constr 0 [txid bytes, idx int] (nft_minting_policy.py:17)
# WIRE-DATUM: none @ nft_minting_policy.py:10
# WIRE-REDEEMER: Constr(tags=0..1;arity=1..2) | int @ nft_minting_policy.py:17
#   (the TxOutRef Constr 0 [bytes, int] on every positive row; an integer,
#   a one-field and a tag-1 redeemer on the negative rows)
#   row 1: nft_minting_policy.py:5-30 (mint idx-3 name, ref spent: both ACCEPT)
#   row 2: nft_minting_policy.py:7,28-30 (idx 0 edge with an unrelated extra input: both ACCEPT)
#   row 3: nft_minting_policy.py:6-7 (idx 255 edge: both ACCEPT)
#   row 4: nft_minting_policy.py:6 (idx 256 too large: both REJECT)
#   row 5: nft_minting_policy.py:7 (negative idx: both REJECT)
#   row 6: nft_minting_policy.py:24-26 (wrong minted name: both REJECT)
#   row 7: nft_minting_policy.py:24-26 (name lacks the index byte: both REJECT)
#   row 8: nft_minting_policy.py:19 (two names minted: both REJECT)
#   row 9: nft_minting_policy.py:23 (quantity two: both REJECT)
#   row 10: nft_minting_policy.py:23 (burn quantity minus one: both REJECT)
#   row 11: nft_minting_policy.py:19 (empty token map under the own policy: both REJECT)
#   row 12: nft_minting_policy.py:18 (no own-policy mint entry: both REJECT)
#   row 13: nft_minting_policy.py:18 (foreign mint entry beside the valid own one: both ACCEPT)
#   row 14: nft_minting_policy.py:28-30 (initial spend not among the inputs: both REJECT)
#   row 15: nft_minting_policy.py:28-30 (same txid different index spent: both REJECT)
#   row 16: nft_minting_policy.py:28-30 (same index different txid spent: both REJECT)
#   row 17: nft_minting_policy.py:28-30 (initial spend only a reference input: both REJECT)
#   row 18: nft_minting_policy.py:17,6 (redeemer is an integer: both REJECT)
#   row 19: nft_minting_policy.py:17,6 (redeemer carries only the txid: both REJECT)
#   row 20: nft_minting_policy.py:28-30 (redeemer is a tag-1 TxOutRef lookalike: both REJECT)
#   row 21: nft_minting_policy.py:11-15 (spending purpose: both REJECT)
#   row 22: nft_minting_policy.py:11-15 (rewarding purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-108 OpShin one-shot NFT minting policy (FAITHFUL).

Oracle: pinned nft_minting_policy.py @ 870817746f. The redeemer is the
TxOutRef initial_spend; exactly one NFT named txid ++ bytes([idx]) is
minted and that ref is among the inputs. Dual-verdict rows:
(name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-108-opshin-example-nft-minting-policy"
TAG = "cu108"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWN = bytes.fromhex("11" * 28)
FOREIGN = bytes.fromhex("22" * 28)
TX = bytes.fromhex("ab" * 32)
OTHER_TX = bytes.fromhex("cd" * 32)
TXID = bytes.fromhex("ee" * 32)
NAME3 = TX + bytes([3])


def plain_out():
    return C.tx_out(bytes(28), 2_000_000)


def ref(idx):
    return C.tx_out_ref(TX, idx)


def ref_in(idx):
    return C.Constr(0, (ref(idx), plain_out()))


def mint_of(*entries):
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for p, toks in entries))


def ctx(inputs, mint, redeemer, refs=(), info=None):
    ti = C.tx_info(inputs=list(inputs), reference_inputs=list(refs), mint=mint, tx_id=TXID)
    data = C.script_context(ti, redeemer, info or C.minting_script_info(OWN))
    return data, redeemer


def row(name, dr, verdict):
    data, redeemer = dr
    return (name, data, None, redeemer, verdict, verdict)


REF3_IN = ref_in(3)
REF0_IN = ref_in(0)
OTHER_IN = C.Constr(0, (C.tx_out_ref(OTHER_TX, 9), plain_out()))
R3 = ref(3)
MINT3 = mint_of((OWN, [(NAME3, 1)]))

cases = [
    row("mint idx-3 name, ref spent", ctx([REF3_IN], MINT3, R3), "accept"),  # nft_minting_policy.py:5-30
    row("idx 0 edge with an unrelated extra input", ctx([OTHER_IN, REF0_IN], mint_of((OWN, [(TX + bytes([0]), 1)])), ref(0)), "accept"),  # nft_minting_policy.py:7,28-30
    row("idx 255 edge", ctx([ref_in(255)], mint_of((OWN, [(TX + bytes([255]), 1)])), ref(255)), "accept"),  # nft_minting_policy.py:6-7
    row("idx 256 too large", ctx([ref_in(256)], mint_of((OWN, [(TX + bytes([0]), 1)])), ref(256)), "reject"),  # nft_minting_policy.py:6
    row("negative idx", ctx([ref_in(-1)], mint_of((OWN, [(TX + bytes([255]), 1)])), ref(-1)), "reject"),  # nft_minting_policy.py:7
    row("wrong minted name", ctx([REF3_IN], mint_of((OWN, [(TX + bytes([4]), 1)])), R3), "reject"),  # nft_minting_policy.py:24-26
    row("name lacks the index byte", ctx([REF3_IN], mint_of((OWN, [(TX, 1)])), R3), "reject"),  # nft_minting_policy.py:24-26
    row("two names minted", ctx([REF3_IN], mint_of((OWN, [(NAME3, 1), (b'other', 1)])), R3), "reject"),  # nft_minting_policy.py:19
    row("quantity two", ctx([REF3_IN], mint_of((OWN, [(NAME3, 2)])), R3), "reject"),  # nft_minting_policy.py:23
    row("burn quantity minus one", ctx([REF3_IN], mint_of((OWN, [(NAME3, -1)])), R3), "reject"),  # nft_minting_policy.py:23
    row("empty token map under the own policy", ctx([REF3_IN], mint_of((OWN, [])), R3), "reject"),  # nft_minting_policy.py:19
    row("no own-policy mint entry", ctx([REF3_IN], mint_of((FOREIGN, [(NAME3, 1)])), R3), "reject"),  # nft_minting_policy.py:18
    row("foreign mint entry beside the valid own one", ctx([REF3_IN], mint_of((FOREIGN, [(b'x', 7)]), (OWN, [(NAME3, 1)])), R3), "accept"),  # nft_minting_policy.py:18
    row("initial spend not among the inputs", ctx([OTHER_IN], MINT3, R3), "reject"),  # nft_minting_policy.py:28-30
    row("same txid different index spent", ctx([ref_in(2)], MINT3, R3), "reject"),  # nft_minting_policy.py:28-30
    row("same index different txid spent", ctx([C.Constr(0, (C.tx_out_ref(OTHER_TX, 3), plain_out()))], MINT3, R3), "reject"),  # nft_minting_policy.py:28-30
    row("initial spend only a reference input", ctx([OTHER_IN], MINT3, R3, refs=[REF3_IN]), "reject"),  # nft_minting_policy.py:28-30
    row("redeemer is an integer", ctx([REF3_IN], MINT3, C.i(3)), "reject"),  # nft_minting_policy.py:17,6
    row("redeemer carries only the txid", ctx([REF3_IN], MINT3, C.Constr(0, (C.b(TX),))), "reject"),  # nft_minting_policy.py:17,6
    row("redeemer is a tag-1 TxOutRef lookalike", ctx([REF3_IN], MINT3, C.Constr(1, (C.b(TX), C.i(3)))), "reject"),  # nft_minting_policy.py:28-30
    row("spending purpose", ctx([REF3_IN], MINT3, R3, info=C.spending_script_info(TXID, 0, None)), "reject"),  # nft_minting_policy.py:11-15
    row("rewarding purpose", ctx([REF3_IN], MINT3, R3, info=C.rewarding_script_info()), "reject"),  # nft_minting_policy.py:11-15
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
