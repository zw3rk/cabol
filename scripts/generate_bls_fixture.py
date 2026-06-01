#!/usr/bin/env python3
# Generates BLS12-381 test fixtures (min-pk scheme, IETF DST) for
# examples/complex/lido_oracle. Emits compressed apk (G1, 48 bytes),
# message bytes, and compressed signature (G2, 96 bytes) as hex
# literals to paste into the integration test script.
#
# We model a "committee of three" by sampling three secret keys,
# deriving each member's public key, aggregating to apk = sum_i(pk_i),
# and producing the IETF BLS_POP-style aggregate signature on the
# canonical report message.
#
# Verification on chain:
#   finalVerify(millerLoop(G1_gen, sig), millerLoop(apk, H(m)))

from py_ecc.bls import G2ProofOfPossession as bls_pop
from py_ecc.bls.g2_primitives import G1_to_pubkey, pubkey_to_G1
from py_ecc.optimized_bls12_381 import (
    G1 as G1_GEN,
    add as ec_add,
)

def hex_quote(b: bytes) -> str:
    return b.hex()

# Three committee secret keys (deterministic for repeatable fixtures).
sks = [
    int.from_bytes(b"\x01" + b"\x00" * 31, "big"),
    int.from_bytes(b"\x02" + b"\x00" * 31, "big"),
    int.from_bytes(b"\x03" + b"\x00" * 31, "big"),
]

# Per-member public keys (G1 elements, returned as compressed bytes).
pks = [bls_pop.SkToPk(sk) for sk in sks]
print("Per-member pubkeys (compressed, 48 bytes each):")
for i, pk in enumerate(pks):
    print(f"  pk[{i}] = {hex_quote(pk)}")

# Aggregate public key. py_ecc gives us projective G1 points;
# aggregating in compressed form requires re-decompressing.
agg_point = pubkey_to_G1(pks[0])
for pk in pks[1:]:
    agg_point = ec_add(agg_point, pubkey_to_G1(pk))
apk_compressed = G1_to_pubkey(agg_point)
print(f"\napk (aggregated, 48 bytes compressed):\n  {hex_quote(apk_compressed)}")

# The signed report. In a real Lido-style oracle this would be a
# structured report (slot, epoch, totalValidatorBalance, ...).
# For demo purposes a simple 32-byte digest is enough.
message = bytes.fromhex(
    "deadbeef" + "00" * 28
)
print(f"\nmessage (32 bytes):\n  {hex_quote(message)}")

# Each committee member signs the same message; aggregate the
# resulting G2 signatures.
sigs = [bls_pop.Sign(sk, message) for sk in sks]
agg_sig = bls_pop.Aggregate(sigs)
print(f"\nagg sig (96 bytes compressed G2):\n  {hex_quote(agg_sig)}")

# Self-check off-chain so the fixture is known-good before we ask
# the on-chain pairing to confirm it.
ok = bls_pop.AggregateVerify(pks, [message] * len(pks), agg_sig)
print(f"\noff-chain AggregateVerify (same-message): {ok}")
assert ok, "fixture is broken; do not paste"

# Compressed G1 generator (well-known constant from the BLS12-381
# spec — IETF draft hash-to-curve appendix, encoded compressed).
G1_GENERATOR_COMPRESSED = bls_pop.SkToPk(1)
print(f"\nG1 generator (compressed, 48 bytes):\n  {hex_quote(G1_GENERATOR_COMPRESSED)}")

# Also produce an adversarial fixture: same apk + same message but
# a sig from sks=[1,2] only (missing the third member). The on-chain
# verify must reject it.
agg_sig_2 = bls_pop.Aggregate(sigs[:2])
print(f"\nadversarial agg sig (2-of-3 only, 96 bytes):\n  {hex_quote(agg_sig_2)}")
ok2 = bls_pop.AggregateVerify(pks[:2], [message] * 2, agg_sig_2)
print(f"off-chain AggregateVerify (2-of-3 vs 2-of-3): {ok2}")

# DST used by BLS_POP: "BLS_SIG_BLS12381G2_XMD:SHA-256_SSWU_RO_POP_".
dst = b"BLS_SIG_BLS12381G2_XMD:SHA-256_SSWU_RO_POP_"
print(f"\nDST ({len(dst)} bytes):\n  {hex_quote(dst)}")
