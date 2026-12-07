# PROVENANCE (lane 99 r31 B5; Wave 3a open-world re-expression, mechanically checked):
#   unit: CU-057-fluidswaps
#   original: FluidTokens/ft-cardano-fluidswaps-sc @ cf50edf86ffce037a2337ea834bc7d11a7079b56 : validators/swap.ak
#   fetched blob sha: 9b32675a8d7d28670e8eb281f3474a906f121b38 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order,
# verified against swap.ak @cf50edf8; lane 99 r29 ADDENDUM 16):
# ENCODER (original type definitions; never self-declared):
#   datum: none (source ignores _datum: Option<Data>, swap.ak:20)
#   redeemer: unknown (SwapRedeemer Claim 0[2]/Cancel 1[0], imported swap.ak:10; def lib/redeemer.ak:16-19 outside fetched bytes)
# WIRE-DATUM: none|int|Constr(tags=0|5;arity=0|1) @ swap.ak:20
# WIRE-REDEEMER: Constr(tags=0;arity=2)|Constr(tags=1;arity=0|1)|Constr(tags=2;arity=0) @ swap.ak:10
# WIRE NOTE: the datum encoder (swap.ak:20) accepts any Option<Data>, so every
#   fed datum shape is encoder-valid; Constr 5 [] is a beyond-encoder wrong-shape
#   probe the original still accepts. The redeemer encoder is Claim 0[2]/Cancel 1[0].
#   row 1: swap.ak:45-48
#   row 2: swap.ak:47
#   row 3: swap.ak:59-60
#   row 4: swap.ak:45-48
#   row 5: swap.ak:20
#   row 6: swap.ak:59-61
#   row 7: swap.ak:20
#   row 8: swap.ak:20
#   row 9: swap.ak:26-43,103-112
#   row 10: swap.ak:26-43
#   row 11: swap.ak:26-43
#   row 12: swap.ak:29
#   row 13: swap.ak:29
#   row 14: swap.ak:30-41
#   row 15: swap.ak:30-41
#   row 16: swap.ak:99-101
#   row 17: swap.ak:26-29
#   row 18: swap.ak:26-43
#   row 19: swap.ak:59-61
#   row 20: swap.ak:59-61
#   row 21: swap.ak:61
#   row 22: swap.ak:47
#   row 23: swap.ak:47
#   row 24: swap.ak:52-54
#   row 25: swap.ak:52-54
#   row 26: swap.ak:52-54
#   row 27: swap.ak:25
#   row 28: swap.ak:25
#   row 29: swap.ak:59-61
#!/usr/bin/env python3
"""Battery CU-057 fluidswaps (Wave 3a open-world re-expression of the r30 PARTIAL).

Oracle: pinned original swap.ak @ cf50edf8: validator swap(hashed_password,
owner_ada_pubkey_hash, _owner_external_chain_pubkey, deadline,
external_user_chain_pubkey) (:12-18); spend ignores _datum: Option<Data>
(:20) and dispatches on Claim [preimage, signature] / Cancel []
(lib/redeemer.ak:16-18, outside fetched bytes); Claim needs
sha2_256(preimage) == hashed_password (:29) plus a BTC or ETH framed
ECDSA secp256k1 verification of the signature (:26-43,65-101); Cancel
needs Finite(begin) with begin > deadline (:57-63) plus the owner among
the extra signatories (:47); every other purpose fails (:52-54).

The artifact is open-world Structured BASIC: all five validator
parameters travel in the --params deployment sidecar generated here at
runtime. The instance is the source's own test fixture (swap.ak:103-112:
preimage 123456789, hashed_password = its sha2_256, the external pubkey
and the signature), so the real Claim rows are accepts of the original
(test validation, :114-129). The datum is never read. The only
difference from the source is an open lower bound sitting exactly on the
deadline (decided LD-A3 corner), disclosed in the last row.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's documented verdict; the harness asserts the artifact behaves
as documented at default and -O1.
12 accepts matched, 16 rejects matched, 1 disclosed, rows=29.
"""
import hashlib, json, os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-057-fluidswaps"
TAG = "cu057"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
K_A = bytes([7]) * 28
K_B = bytes([9]) * 28
D = 1700000000000
# swap.ak:103-112 fixture: preimage, signature, external user pubkey.
VPRE = bytes.fromhex("313233343536373839")
VSIG = bytes.fromhex("f290c3e41dc18886238c87e84b0e0aa6785c7d79d41b636a38cb2d480635565a0fb8b609e613d1c12fda4c0634ad6a90ec432dfb647fa1b6813f969eb2e2d4c4")
VPUB = bytes.fromhex("03b965b721e56c9cb4148fd25476484c43a94efbba97a8ab70df37b6f6ac7f5be2")
VHASH = hashlib.sha256(VPRE).digest()
assert VHASH.hex() == "15e2b0d3c33891ebb0f1ef609ec419420c20e320ce94c65fbc8c3312448eb225"  # swap.ak:108-109
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu057.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"HashedPassword": VHASH.hex(),
               "Owner": K_A.hex(),
               "OwnerExternalChainPubkey": VPUB.hex(),
               "Deadline": D,
               "ExternalUserChainPubkey": VPUB.hex()}, _f)
TXID = bytes.fromhex("aa" * 32)
CLAIM = lambda p, s: C.Constr(0, (C.b(p), C.b(s)))
CANCEL = C.Constr(1, ())
MARK = C.Constr(0, (C.b(b"m"),))
PRE = b"preimage-open-sesame"
SIG = bytes.fromhex("ab" * 64)
CLV = CLAIM(VPRE, VSIG)
CLP = CLAIM(PRE, SIG)
CLW = CLAIM(b"wrong", VSIG)
CLB = CLAIM(VPRE, SIG)
CLF = CLAIM(VPRE, bytes([VSIG[0] ^ 1]) + VSIG[1:])
CLS = CLAIM(VPRE, VSIG[:63])
CLI = C.Constr(0, (C.i(1), C.i(2)))
C1I = C.Constr(1, (C.i(0),))
C2 = C.Constr(2, ())
DI0 = C.i(0)
DC5 = C.Constr(5, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))


ivo = iv


def ctx(signers, redeemer, datum, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("cancel lo=D+1 owner-signed datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D + 1, True, D + 1000001, False)), MARK, CANCEL, "accept", "accept"),  # swap.ak:45-48 owner signs, lower bound past the deadline
    ("cancel lo=D+1 signers[C,A] datum-less", ctx([b"c" * 28, K_A], CANCEL, None, iv(D + 1, True, D + 1000001, False)), None, CANCEL, "accept", "accept"),  # swap.ak:47 list.has over extra_signatories; datum never read (:20)
    ("cancel open lower (D+1,False) datum=Some(bytes)", ctx([K_A], CANCEL, MARK, ivo(D + 1, False, D + 1000001, False)), MARK, CANCEL, "accept", "accept"),  # swap.ak:59-60 raw begin D+1 > D
    ("cancel lo=D+10^6 datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D + 10**6, True, D + 10**6 + 1, False)), MARK, CANCEL, "accept", "accept"),  # swap.ak:45-48 far past the deadline
    ("cancel lo=D+1 datum-less", ctx([K_A], CANCEL, None, iv(D + 1, True, D + 1000001, False)), None, CANCEL, "accept", "accept"),  # swap.ak:20 datum-less spend: _datum is ignored
    ("cancel lo=D+1 upper=PosInf datum-less", ctx([K_A], CANCEL, None, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(D + 1), True), C.bound(C.pos_inf(), True)))), None, CANCEL, "accept", "accept"),  # swap.ak:59-61 only the lower bound is read; an unbounded upper is fine
    ("cancel datum=Some(I 0)", ctx([K_A], CANCEL, DI0, iv(D + 1, True, D + 1000001, False)), DI0, CANCEL, "accept", "accept"),  # swap.ak:20 unread datum of any shape is accepted
    ("cancel datum=Some(Constr 5 [])", ctx([K_A], CANCEL, DC5, iv(D + 1, True, D + 1000001, False)), DC5, CANCEL, "accept", "accept"),  # swap.ak:20 unread datum of any shape is accepted
    ("claim test vector datum-less", ctx([], CLV, None, iv(5, True, 1000005, False)), None, CLV, "accept", "accept"),  # swap.ak:26-43,103-112 test vector (preimage 123456789, :103-112) passes both gates, as test validation does (:114-129)
    ("claim test vector datum=Some(bytes)", ctx([], CLV, MARK, iv(5, True, 1000005, False)), MARK, CLV, "accept", "accept"),  # swap.ak:26-43 claim needs no signer and no validity bound
    ("claim test vector validity unbounded", ctx([], CLV, None, C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), False), C.bound(C.pos_inf(), True)))), None, CLV, "accept", "accept"),  # swap.ak:26-43 claim never reads the validity range
    ("claim wrong preimage datum=Some(bytes)", ctx([], CLW, MARK, iv(5, True, 1000005, False)), MARK, CLW, "reject", "reject"),  # swap.ak:29 sha2_256(preimage) != hashed_password
    ("claim non-vector preimage datum-less", ctx([], CLP, None, iv(5, True, 1000005, False)), None, CLP, "reject", "reject"),  # swap.ak:29 digest mismatch
    ("claim bad signature datum=Some(bytes)", ctx([], CLB, MARK, iv(5, True, 1000005, False)), MARK, CLB, "reject", "reject"),  # swap.ak:30-41 both ECDSA legs false
    ("claim flipped-bit signature datum-less", ctx([], CLF, None, iv(5, True, 1000005, False)), None, CLF, "reject", "reject"),  # swap.ak:30-41 r component altered: both legs false
    ("claim short signature datum-less", ctx([], CLS, None, iv(5, True, 1000005, False)), None, CLS, "reject", "reject"),  # swap.ak:99-101 verify_ecdsa_secp256k1_signature fails on a 63-byte signature
    ("claim non-bytes fields Constr 0 [I 1, I 2]", ctx([], CLI, MARK, iv(5, True, 1000005, False)), MARK, CLI, "reject", "reject"),  # swap.ak:26-29 preimage is read as ByteArray
    ("claim test vector with owner signing too datum-less", ctx([K_A], CLV, None, iv(D + 1, True, D + 1000001, False)), None, CLV, "accept", "accept"),  # swap.ak:26-43 extra signer and a late window do not matter to Claim
    ("cancel lo=D closed datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D, True, D + 1000000, False)), MARK, CANCEL, "reject", "reject"),  # swap.ak:59-61 strict begin > deadline
    ("cancel lo=D-1 datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D - 1, True, D + 999999, False)), MARK, CANCEL, "reject", "reject"),  # swap.ak:59-61 strict begin > deadline
    ("cancel NegInf lower datum=Some(bytes)", ctx([K_A], CANCEL, MARK, C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(D + 1000000), False)))), MARK, CANCEL, "reject", "reject"),  # swap.ak:61 catch-all arm returns False
    ("cancel wrong signer datum=Some(bytes)", ctx([K_B], CANCEL, MARK, iv(D + 1, True, D + 1000001, False)), MARK, CANCEL, "reject", "reject"),  # swap.ak:47 owner not among signers
    ("cancel no signers datum=Some(bytes)", ctx([], CANCEL, MARK, iv(D + 1, True, D + 1000001, False)), MARK, CANCEL, "reject", "reject"),  # swap.ak:47 owner not among signers
    ("cancel minting purpose datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D + 1, True, D + 1000001, False), purpose=MINT), MARK, CANCEL, "reject", "reject"),  # swap.ak:52-54 else(_) fail
    ("cancel rewarding purpose datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D + 1, True, D + 1000001, False), purpose=C.rewarding_script_info()), MARK, CANCEL, "reject", "reject"),  # swap.ak:52-54 else(_) fail
    ("claim test vector certifying purpose", ctx([], CLV, None, iv(5, True, 1000005, False), purpose=C.certifying_script_info()), None, CLV, "reject", "reject"),  # swap.ak:52-54 else(_) fail
    ("Cancel-with-field Constr 1 [I 0] datum=Some(bytes)", ctx([K_A], C1I, MARK, iv(D + 1, True, D + 1000001, False)), MARK, C1I, "reject", "reject"),  # swap.ak:25 redeemer dispatch rejects Constr 1 [I 0]: Aiken expects an empty field list (gen_uplc.rs); oracle R09
    ("redeemer Constr 2 datum=Some(bytes)", ctx([K_A], C2, MARK, iv(D + 1, True, D + 1000001, False)), MARK, C2, "reject", "reject"),  # swap.ak:25 dispatch has Claim and Cancel only (redeemer.ak:16-19); oracle R11
    ("ledger-unreachable open lower bound (LD-A3): cancel open lower (D,False) datum=Some(bytes)", ctx([K_A], CANCEL, MARK, ivo(D, False, D + 1000000, False)), MARK, CANCEL, "reject", "accept"),  # swap.ak:59-61 raw begin D > D is false; the checked view normalises an open lower bound to D+1 (decided LD-A3 corner, disclosed)
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
