# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-063-zklogin-aiken
#   original: eryxcoop/zklogin-aiken @ 315893c64eb782634906992d47191489eb0f01c8 : backend/validators/zk_login.ak
#   fetched blob sha: ff0969befbac4b0ab8aa6f06622b370b4cf7edff (origin: github; bytes fetched at the pinned commit)
#   source sha256: 78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# zk_login.ak and its sibling modules ephemeral_auth.ak / types.ak; one cite
# per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: zk_login.ak:15-18 KIND _datum: Option<Data> Constr 0 [Data] (never read)
#   redeemer: zk_login.ak:10-13 KIND ZK<ZkLoginRedeemer> Constr 0 [redeemer: Constr 0 [max_epoch: Int, ephemeral_public_key: ByteArray], proofs: List<Proof: Constr 0 [piA, piB, piC]>]
# WIRE-DATUM: Constr(tags=0;arity=1)|none @ zk_login.ak:17
# WIRE-REDEEMER: Constr(tags=0;arity=2)|Constr(tags=0;arity=0)|int @ zk_login.ak:10-18
#   row 1: zk_login.ak:86-126
#   row 2: zk_login.ak:17
#   row 3: zk_login.ak:17
#   row 4: zk_login.ak:28
#   row 5: zk_login.ak:65
#   row 6: zk_login.ak:28
#   row 7: zk_login.ak:28
#   row 8: zk_login.ak:30
#   row 9: zk_login.ak:30
#   row 10: zk_login.ak:30
#   row 11: zk_login.ak:30
#   row 12: zk_login.ak:30
#   row 13: zk_login.ak:30
#   row 14: zk_login.ak:30
#   row 15: zk_login.ak:32,75-81
#   row 16: zk_login.ak:22-32,75-81
#   row 17: zk_login.ak:75-81
#   row 18: zk_login.ak:65
#   row 19: zk_login.ak:65
#   row 20: zk_login.ak:75
#   row 21: zk_login.ak:75
#   row 22: zk_login.ak:16-35
#   row 23: zk_login.ak:16-35
#   row 24: zk_login.ak:10-13
#   row 25: zk_login.ak:10-13
#!/usr/bin/env python3
"""Battery CU-063 zkLogin Aiken (Wave 3d-3, FAITHFUL: 0 disclosed rows).

Oracle: pinned original backend/validators/zk_login.ak @ 315893c6 (fetched
78bc5fb1... bytes) with ephemeral_auth.ak:6-9 and types.ak:11-14 from the
same commit. The spend handler (:16-35) conjoins: the blake2b_224 of the
redeemer's ephemeral key is an extra signatory (ephemeral_auth.ak:8), the
validity range equals entirely_before(max_epoch) structurally (:30:
lower NegInf inclusive, upper Finite(max_epoch) exclusive), and a Groth16
proof over [eph_pk_high, eph_pk_low, zk_login_id, max_epoch] verifies
(:32, :43-84) against the hardcoded verification key. Only the first proof
is used (:65). The datum is _datum: Option<Data> (:17) and never read, so
datum-less spends are accepted. The accepting row is the upstream
test_example context (:86-126) with its real proof, key, epoch and
zkLoginId (the --params sidecar generated here carries zkLoginId).
groth_verify lives in the ak_381 dependency outside the pinned source;
the verifier equation in the artifact is its standard Groth16 form and is
corroborated by the upstream proof verifying on row 1.
Dual-verdict rows: (name, data, datum, redeemer, orig, art)."""
import hashlib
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
UNIT = "CU-063-zklogin-aiken"
TAG = "cu063"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

# zk_login.ak:96-101 (test_proof_is_valid) and :88-91 (test_example proof).
ZK_LOGIN_ID = 51494094427672739461613002722322509891295132526275668950929699073883077957783
EPOCH = 1773682160000
KEY = bytes.fromhex("fb6f79e1239c9f2db1c7a35ad06d72a4993971c90bc8d0d68c063cdbd9213c05")
KEY2 = bytes.fromhex("11" * 32)
PI_A = bytes.fromhex("96b7e34a3418f3c5f0504a062b94b1901e7a5a7c7d58c71832c8949dc57f4accb5bfd04ba24c3fc17d9e9f252c05d081")
PI_B = bytes.fromhex("806b5dc799f4e691826781d1071d4c20101cdb2acddb35a6f2a5074410136cdba3ba07c878c31f58aaa8f3fe863dfeb5082097cf3e09351d3ddd6a38a7f5b5cd008ae3c2838b971b82886dd2eba8e6e23b09623472bdaa1b695142a963ac42a3")
PI_C = bytes.fromhex("8ebc3dbdceddf187f81e2bacbbfe4c30b2bd3abbf441c592319c8c204f8bc30d26167cc59b1c764b3b47d31dcba68582")
STRANGER = bytes.fromhex("22" * 28)
STRANGER2 = bytes.fromhex("33" * 28)
TXID = bytes.fromhex("aa" * 32)
MINT = C.minting_script_info(bytes([5]) * 28)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu063.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"ZkLoginId": str(ZK_LOGIN_ID)}, _f)


def proof(a=PI_A, b=PI_B, c=PI_C):
    return C.Constr(0, (C.b(a), C.b(b), C.b(c)))


PROOF = proof()
SWAPPED = proof(a=PI_C, c=PI_A)
BAD_G1 = proof(a=bytes(48))
BAD_G2 = proof(b=PI_B[:-1])
JUNK_PROOF = proof(a=b"x", b=b"y", c=b"z")
DATUM = C.Constr(0, (C.i(42),))
NEG, POS = C.Constr(0, ()), C.Constr(2, ())


def FIN(t):
    return C.Constr(1, (C.i(t),))


def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(0, (C.bound(lo, lo_closed), C.bound(hi, hi_closed)))


def blake224(k):
    return hashlib.blake2b(k, digest_size=28).digest()


EPH_HASH = blake224(KEY)


def RED(epoch=EPOCH, key=KEY, proofs=None):
    """ZK<ZkLoginRedeemer> = Constr 0 [Constr 0 [max_epoch, key], proofs] (zk_login.ak:10-13, types.ak:11-14)."""
    ps = [PROOF] if proofs is None else proofs
    return C.Constr(0, (C.Constr(0, (C.i(epoch), C.b(key))), C.List(tuple(ps))))


def mk(epoch=EPOCH, key=KEY, proofs=None, signers=None, validity=None, datum=None, purpose=None, red=None):
    """Spend context: signer blake2b_224(key), validity entirely_before(epoch)."""
    sg = [blake224(key)] if signers is None else signers
    vr = iv(NEG, True, FIN(epoch), False) if validity is None else validity
    info = C.tx_info(signatories=sg, validity=vr)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    rd = RED(epoch=epoch, key=key, proofs=proofs) if red is None else red
    return C.script_context(info, rd, si)


cases = [
    ("valid upstream test_example context", mk(), None, RED(), "accept", "accept"),  # zk_login.ak:86-126 upstream test_example: real proof, key, epoch, signer, entirely_before(max_epoch)
    ("datum present is ignored", mk(datum=DATUM), DATUM, RED(), "accept", "accept"),  # zk_login.ak:17 _datum: Option<Data> is never read
    ("datum-less spend accepted", mk(datum=None), None, RED(), "accept", "accept"),  # zk_login.ak:17 the spend handler never reads its datum
    ("extra signers besides the ephemeral key hash", mk(signers=[STRANGER, EPH_HASH, STRANGER2]), None, RED(), "accept", "accept"),  # zk_login.ak:28 ephemeral_auth.ak:8 list.has is a membership test
    ("trailing second proof is ignored", mk(proofs=[PROOF, JUNK_PROOF]), None, RED(proofs=[PROOF, JUNK_PROOF]), "accept", "accept"),  # zk_login.ak:65 only list.head(proofs) is verified
    ("no signer", mk(signers=[]), None, RED(), "reject", "reject"),  # zk_login.ak:28 ephemeral_auth.ak:8 key hash not among signatories
    ("wrong signer only", mk(signers=[STRANGER]), None, RED(), "reject", "reject"),  # zk_login.ak:28 ephemeral_auth.ak:8 key hash not among signatories
    ("validity upper bound max_epoch+1", mk(validity=iv(NEG, True, FIN(EPOCH + 1), False)), None, RED(), "reject", "reject"),  # zk_login.ak:30 range != entirely_before(max_epoch)
    ("validity upper bound closed", mk(validity=iv(NEG, True, FIN(EPOCH), True)), None, RED(), "reject", "reject"),  # zk_login.ak:30 entirely_before is exclusive
    ("validity lower bound finite", mk(validity=iv(FIN(0), True, FIN(EPOCH), False)), None, RED(), "reject", "reject"),  # zk_login.ak:30 entirely_before has a NegInf lower bound
    ("validity lower bound open", mk(validity=iv(NEG, False, FIN(EPOCH), False)), None, RED(), "reject", "reject"),  # zk_login.ak:30 entirely_before lower bound is inclusive
    ("validity unbounded above", mk(validity=iv(NEG, True, POS, True)), None, RED(), "reject", "reject"),  # zk_login.ak:30 upper bound PosInf != Finite(max_epoch)
    ("validity upper bound NegInf", mk(validity=iv(NEG, True, NEG, False)), None, RED(), "reject", "reject"),  # zk_login.ak:30 upper bound NegInf != Finite(max_epoch)
    ("validity lower bound PosInf", mk(validity=iv(POS, True, FIN(EPOCH), False)), None, RED(), "reject", "reject"),  # zk_login.ak:30 lower bound PosInf != NegInf
    ("wrong max_epoch with matching validity", mk(epoch=EPOCH + 1), None, RED(epoch=EPOCH + 1), "reject", "reject"),  # zk_login.ak:32,75-81 public input max_epoch changes, groth_verify fails
    ("wrong ephemeral key with its own signer", mk(key=KEY2), None, RED(key=KEY2), "reject", "reject"),  # zk_login.ak:22-32,75-81 split public inputs change, groth_verify fails
    ("proof points A and C swapped", mk(proofs=[SWAPPED]), None, RED(proofs=[SWAPPED]), "reject", "reject"),  # zk_login.ak:75-81 not a valid Groth16 proof
    ("valid proof second, bad proof first", mk(proofs=[SWAPPED, PROOF]), None, RED(proofs=[SWAPPED, PROOF]), "reject", "reject"),  # zk_login.ak:65 only the head is verified
    ("empty proof list", mk(proofs=[]), None, RED(proofs=[]), "reject", "reject"),  # zk_login.ak:65 expect Some(proof) = list.head([]) fails
    ("malformed compressed G1 point piA", mk(proofs=[BAD_G1]), None, RED(proofs=[BAD_G1]), "reject", "reject"),  # zk_login.ak:75 g1 uncompress fails
    ("malformed compressed G2 point piB", mk(proofs=[BAD_G2]), None, RED(proofs=[BAD_G2]), "reject", "reject"),  # zk_login.ak:75 g2 uncompress fails
    ("minting purpose", mk(purpose=MINT), None, RED(), "reject", "reject"),  # zk_login.ak:16-35 no handler for other purposes
    ("rewarding purpose", mk(purpose=C.rewarding_script_info()), None, RED(), "reject", "reject"),  # zk_login.ak:16-35 no handler for other purposes
    ("integer redeemer", mk(red=C.i(7)), None, C.i(7), "reject", "reject"),  # zk_login.ak:10-13 a ZK record is required, field access on an integer fails
    ("empty constructor redeemer", mk(red=C.Constr(0, ())), None, C.Constr(0, ()), "reject", "reject"),  # zk_login.ak:10-13 ZK fields missing
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
