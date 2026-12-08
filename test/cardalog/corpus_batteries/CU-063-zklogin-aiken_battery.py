# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-063-zklogin-aiken):
#   unit: CU-063-zklogin-aiken
#   original: eryxcoop/zklogin-aiken @ 315893c64eb782634906992d47191489eb0f01c8 : backend/validators/zk_login.ak
#   fetched blob sha: ff0969befbac4b0ab8aa6f06622b370b4cf7edff (origin: github; bytes fetched at the pinned commit)
#   source sha256: 78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is parameterised by zk_login_id: Int
# (zk_login.ak:15). The battery instantiates it with the upstream test value
# (zk_login.ak:98) through the sidecar (CU-063-zklogin-aiken.params.json),
# bound as `:- param(zk_login_id, integer)`.
# SOURCE COPY: v0.2.0 open-world artifact: redeemer decoded strictly as
# ZK{ZkLoginRedeemer{max_epoch, key}, proofs}, raw tx_validity/2 matched
# against entirely_before(max_epoch), blake2b_224 signer membership, the
# 16+16 big-endian key split and a Groth16 verifier over the BLS12-381
# builtins with the source's hardcoded verification key (zk_login.ak:48-63).
# ORACLE (the upstream libraries are outside the pinned file, so they were fetched
# read-only at their pins: aiken-lang/stdlib v2.2.0 interval.ak entirely_before
# :135-146 = lower NegativeInfinity inclusive, upper Finite(n) exclusive;
# modulo-p/ak-381 v0.1 groth16.ak groth_verify :63-86 and derive :40-61;
# ephemeral_auth.ak:6-9). The accepting proof is the genuine Groth16 proof of
# the upstream test (zk_login.ak:86-126) for the hardcoded verification key;
# py-ecc (bls12_381 pairing, point compression) independently confirmed that
# it satisfies e(A,B) = e(alpha,beta) e(vk_x,gamma) e(C,delta) for
# [eph_pk_high, eph_pk_low, zk_login_id, max_epoch], and that every tampered
# proof below (A doubled, C negated, B replaced, A/C swapped, A at infinity,
# max_epoch+1) fails it. Those tampered encodings are valid curve points
# produced with py-ecc point arithmetic and compression, so the rejects come
# from the pairing equation, not from a decoder error; the malformed ones
# (zeros, off-curve x, on-curve x outside the subgroup, truncated G2) are
# rejected by the uncompress builtins inside groth_verify (groth16.ak:35-36).
# WIRE SHAPE (verified row-by-row against the fetched original zk_login.ak):
# ENCODER (original type definitions fixing tag/arity/field order): ZK<redeemer_type> {redeemer, proofs} (zk_login.ak:10-13); ZkLoginRedeemer {max_epoch, ephemeral_public_key} (types.ak:3-6, used :22-32); Proof {piA, piB, piC} (:87-91)
#   datum: Option<Data>, never read (zk_login.ak:17)
#   redeemer: Constr 0 [Constr 0 [max_epoch, ephemeral_public_key], [Constr 0 [piA, piB, piC]]]
#   accept rule (zk_login.ak:28-34): signer blake2b_224(key) in extra_signatories && validity_range == entirely_before(max_epoch) && groth_verify(vk, head(proofs), [key_high, key_low, zk_login_id, max_epoch])
# WIRE-DATUM: none @ zk_login.ak:17 | Constr(tags=0;arity=1) @ zk_login.ak:17
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ zk_login.ak:10-13
#   row 1: zk_login.ak:86-126 (the upstream test context: key signer, entirely_before(max_epoch), real proof: both ACCEPT)
#   row 2: zk_login.ak:17 (a spent datum is ignored, Option<Data>: both ACCEPT)
#   row 3: zk_login.ak:28 (extra signatories besides the key hash: both ACCEPT)
#   row 4: zk_login.ak:65 (a second proof is never used: both ACCEPT)
#   row 5: zk_login.ak:28-34 (nobody signs: both REJECT)
#   row 6: zk_login.ak:28 (only a different hash signs: both REJECT)
#   row 7: zk_login.ak:28 (the raw key, not its blake2b_224, signs: both REJECT)
#   row 8: zk_login.ak:30 (upper bound max_epoch+1: both REJECT)
#   row 9: zk_login.ak:30 (inclusive upper bound: both REJECT)
#   row 10: zk_login.ak:30 (finite lower bound: both REJECT)
#   row 11: zk_login.ak:30 (exclusive lower bound: both REJECT)
#   row 12: zk_login.ak:30 (upper bound positive infinity: both REJECT)
#   row 13: zk_login.ak:30 (upper bound negative infinity: both REJECT)
#   row 14: zk_login.ak:32 (max_epoch+1 with a matching fence: proof inputs change: both REJECT)
#   row 15: zk_login.ak:22-32 (another ephemeral key with its own signer: both REJECT)
#   row 16: zk_login.ak:22-26 (33-byte key, split differs: both REJECT)
#   row 17: zk_login.ak:75-81 (piA and piC exchanged: both REJECT)
#   row 18: zk_login.ak:75-81 (piA doubled, a valid point: both REJECT)
#   row 19: zk_login.ak:75-81 (piC negated, a valid point: both REJECT)
#   row 20: zk_login.ak:75-81 (piB replaced by the G2 generator: both REJECT)
#   row 21: zk_login.ak:75-81 (piA at infinity: both REJECT)
#   row 22: zk_login.ak:65 (valid proof only second, head bad: both REJECT)
#   row 23: zk_login.ak:65 (empty proof list: both REJECT)
#   row 24: zk_login.ak:75 (piA 48 zero bytes, not a point: both REJECT)
#   row 25: zk_login.ak:75 (piA with x not on the curve: both REJECT)
#   row 26: zk_login.ak:75 (piA on the curve, outside the subgroup: both REJECT)
#   row 27: zk_login.ak:75 (piB one byte short: both REJECT)
#   row 28: zk_login.ak:75 (piC 48 zero bytes: both REJECT)
#   row 29: zk_login.ak:16-35 (minting purpose, no handler: both REJECT)
#   row 30: zk_login.ak:16-35 (rewarding purpose, no handler: both REJECT)
#   row 31: zk_login.ak:22-32 (inner redeemer is an integer: both REJECT)
#   row 32: zk_login.ak:65 (head proof has the wrong arity: both REJECT)
#!/usr/bin/env python3
"""Battery CU-063 zkLogin (Aiken), CardaLog open-world re-expression.

Oracle: pinned backend/validators/zk_login.ak @ 315893c (fetched
78bc5fb1... bytes) together with the libraries it imports (stdlib v2.2.0
interval.ak entirely_before, modulo-p/ak-381 v0.1 groth16.ak groth_verify).
A spend is valid iff the ephemeral signature holds (leg 1), the validity
range equals entirely_before(max_epoch) (leg 2) and groth_verify accepts
the first proof over [eph_hi, eph_lo, zk_login_id, max_epoch] (leg 3,
zk_login.ak:28-34). The proofs are real: the accepting one is the upstream
Groth16 proof and the tampered ones are derived with py-ecc point
arithmetic; see the header. Each row's `orig` verdict is derived from the
cited source lines.
"""
import hashlib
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
UNIT = "CU-063-zklogin-aiken"
TAG = "cu063"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

# The upstream test (zk_login.ak:98-101): zkLoginId is the sidecar value.
MAX_EPOCH = 1773682160000
KEY = bytes.fromhex("fb6f79e1239c9f2db1c7a35ad06d72a4993971c90bc8d0d68c063cdbd9213c05")
KEY2 = bytes.fromhex("0f" * 32)
KEY33 = KEY + b"\x00"
TXID = bytes.fromhex("aa" * 32)
STRANGER = bytes.fromhex("99" * 28)

# The genuine Groth16 proof of the upstream test (zk_login.ak:87-91).
PA = "96b7e34a3418f3c5f0504a062b94b1901e7a5a7c7d58c71832c8949dc57f4accb5bfd04ba24c3fc17d9e9f252c05d081"
PB = ("806b5dc799f4e691826781d1071d4c20101cdb2acddb35a6f2a5074410136cdba3ba07c878c31f58aaa8f3fe863dfeb5"
      "082097cf3e09351d3ddd6a38a7f5b5cd008ae3c2838b971b82886dd2eba8e6e23b09623472bdaa1b695142a963ac42a3")
PC = "8ebc3dbdceddf187f81e2bacbbfe4c30b2bd3abbf441c592319c8c204f8bc30d26167cc59b1c764b3b47d31dcba68582"
# py-ecc derived encodings (bls12_381 arithmetic + Zcash point compression):
#   2*A, -C, the G2 generator, the point at infinity, an on-curve point of the
#   curve group outside the prime-order subgroup (x = 4), and an x with no y.
A_DOUBLED = "a9b5550f657b712d6e6f1a7221a711660c8f79ffeef4e140e4a8799f34130060eeefef493a7597012fd386a8bd25454b"
C_NEG = "aebc3dbdceddf187f81e2bacbbfe4c30b2bd3abbf441c592319c8c204f8bc30d26167cc59b1c764b3b47d31dcba68582"
B_GEN = ("93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e"
         "024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8")
G1_INF = "c0" + "00" * 47
G1_OFF_SUBGROUP = "80" + "00" * 46 + "04"
G1_OFF_CURVE = "80" + "00" * 46 + "01"
ZERO48 = "00" * 48


def h224(data):
    return hashlib.blake2b(data, digest_size=28).digest()


def proof(a=PA, b=PB, c=PC):
    return C.Constr(0, (C.b(bytes.fromhex(a)), C.b(bytes.fromhex(b)), C.b(bytes.fromhex(c))))


def redeemer(proofs, max_epoch=MAX_EPOCH, key=KEY):
    return C.Constr(0, (C.Constr(0, (C.i(max_epoch), C.b(key))), C.List(tuple(proofs))))


def entirely_before(n):
    """stdlib interval.ak:135-146: -inf inclusive, Finite(n) exclusive."""
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True),
                                     C.bound(C.finite(n), False)))


def iv(lo, hi):
    return C.Constr(C.INTERVAL_TAG, (lo, hi))


def ctx(red, datum=None, signers=None, validity=None, purpose=None, max_epoch=MAX_EPOCH, key=KEY):
    if signers is None:
        signers = [h224(key)]
    if validity is None:
        validity = entirely_before(max_epoch)
    info = C.tx_info(signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, red, si)


GOOD = redeemer([proof()])
DATUM = C.Constr(0, (C.i(7),))
NEG = C.Constr(C.NEG_INF_TAG, ())
POS = C.Constr(C.POS_INF_TAG, ())


def row(name, red, orig, art, datum=None, **kw):
    return (name, ctx(red, datum, **kw), datum, red, orig, art)


cases = [
    row("accept: the upstream test spend", GOOD, "accept", "accept"),  # zk_login.ak:86-126 test_example holds all three conjuncts
    row("accept: any datum is ignored", GOOD, "accept", "accept", datum=DATUM),  # zk_login.ak:17 _datum is never read
    row("accept: other signatories as well", GOOD, "accept", "accept", signers=[STRANGER, h224(KEY), bytes.fromhex("11" * 28)]),  # zk_login.ak:28 list.has is a membership test
    row("accept: a second proof is never used", redeemer([proof(), proof()]), "accept", "accept"),  # zk_login.ak:65 only list.head
    row("reject: nobody signs", GOOD, "reject", "reject", signers=[]),  # zk_login.ak:28-34 list.has on no signatory is False
    row("reject: only a different hash signs", GOOD, "reject", "reject", signers=[STRANGER]),  # zk_login.ak:28 hash not in extra_signatories
    row("reject: the raw key signs, not its hash", GOOD, "reject", "reject", signers=[KEY]),  # zk_login.ak:28 compares blake2b_224(key)
    row("reject: upper bound max_epoch+1", GOOD, "reject", "reject", validity=entirely_before(MAX_EPOCH + 1)),  # zk_login.ak:30 range == entirely_before(max_epoch)
    row("reject: inclusive upper bound", GOOD, "reject", "reject", validity=iv(C.bound(NEG, True), C.bound(C.finite(MAX_EPOCH), True))),  # zk_login.ak:30 entirely_before makes it exclusive
    row("reject: finite lower bound", GOOD, "reject", "reject", validity=iv(C.bound(C.finite(0), True), C.bound(C.finite(MAX_EPOCH), False))),  # zk_login.ak:30 entirely_before has NegativeInfinity below
    row("reject: exclusive lower bound", GOOD, "reject", "reject", validity=iv(C.bound(NEG, False), C.bound(C.finite(MAX_EPOCH), False))),  # zk_login.ak:30 entirely_before has it inclusive
    row("reject: upper bound positive infinity", GOOD, "reject", "reject", validity=iv(C.bound(NEG, True), C.bound(POS, True))),  # zk_login.ak:30 unbounded range is not entirely_before
    row("reject: upper bound negative infinity", GOOD, "reject", "reject", validity=iv(C.bound(NEG, True), C.bound(NEG, False))),  # zk_login.ak:30 upper must be Finite(max_epoch)
    row("reject: max_epoch+1 with a matching fence", redeemer([proof()], max_epoch=MAX_EPOCH + 1), "reject", "reject", max_epoch=MAX_EPOCH + 1),  # zk_login.ak:32 public input max_epoch changes, groth_verify fails
    row("reject: another ephemeral key with its own signer", redeemer([proof()], key=KEY2), "reject", "reject", key=KEY2),  # zk_login.ak:22-32 key halves are public inputs
    row("reject: 33-byte key", redeemer([proof()], key=KEY33), "reject", "reject", key=KEY33),  # zk_login.ak:22-26 drop(key,16) changes eph_pk_low
    row("reject: piA and piC exchanged", redeemer([proof(PC, PB, PA)]), "reject", "reject"),  # zk_login.ak:75-81 not a proof for the key
    row("reject: piA doubled", redeemer([proof(A_DOUBLED)]), "reject", "reject"),  # zk_login.ak:75-81 pairing equation fails (py-ecc)
    row("reject: piC negated", redeemer([proof(c=C_NEG)]), "reject", "reject"),  # zk_login.ak:75-81 pairing equation fails (py-ecc)
    row("reject: piB the G2 generator", redeemer([proof(b=B_GEN)]), "reject", "reject"),  # zk_login.ak:75-81 pairing equation fails (py-ecc)
    row("reject: piA at infinity", redeemer([proof(G1_INF)]), "reject", "reject"),  # zk_login.ak:75-81 pairing equation fails (py-ecc)
    row("reject: valid proof only second", redeemer([proof(A_DOUBLED), proof()]), "reject", "reject"),  # zk_login.ak:65 only list.head is verified
    row("reject: empty proof list", redeemer([]), "reject", "reject"),  # zk_login.ak:65 expect Some(proof) fails on []
    row("reject: piA 48 zero bytes", redeemer([proof(ZERO48)]), "reject", "reject"),  # zk_login.ak:75 uncompress fails
    row("reject: piA x not on the curve", redeemer([proof(G1_OFF_CURVE)]), "reject", "reject"),  # zk_login.ak:75 uncompress fails
    row("reject: piA outside the subgroup", redeemer([proof(G1_OFF_SUBGROUP)]), "reject", "reject"),  # zk_login.ak:75 uncompress checks the subgroup
    row("reject: piB one byte short", redeemer([proof(b=PB[:-2])]), "reject", "reject"),  # zk_login.ak:75 G2 uncompress needs 96 bytes
    row("reject: piC 48 zero bytes", redeemer([proof(c=ZERO48)]), "reject", "reject"),  # zk_login.ak:75 uncompress fails
    ("reject: minting purpose", ctx(GOOD, purpose=C.minting_script_info(bytes.fromhex("14" * 28))), None, GOOD, "reject", "reject"),  # zk_login.ak:16-35 only a spend handler exists
    ("reject: rewarding purpose", ctx(GOOD, purpose=C.rewarding_script_info()), None, GOOD, "reject", "reject"),  # zk_login.ak:16-35 only a spend handler exists
    row("reject: inner redeemer is an integer", C.Constr(0, (C.i(5), C.List((proof(),)))), "reject", "reject"),  # zk_login.ak:22 redeemer.redeemer.ephemeral_public_key needs a record
    row("reject: head proof of wrong arity", redeemer([C.Constr(0, (C.i(1),))]), "reject", "reject"),  # zk_login.ak:65 head must be a Proof{piA, piB, piC}
]


if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
