# PROVENANCE (lane 99 r31 B5, mechanically checked):
#   unit: CU-057-fluidswaps
#   original: FluidTokens/ft-cardano-fluidswaps-sc @ cf50edf86ffce037a2337ea834bc7d11a7079b56 : validators/swap.ak
#   fetched blob sha: 9b32675a8d7d28670e8eb281f3474a906f121b38 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order,
# verified against swap.ak @cf50edf8; lane 99 r29 ADDENDUM 16):
# ENCODER (original type definitions; never self-declared):
#   datum: Option<Data>, ignored by the validator (swap.ak:20), so any
#     Option<Data> shape is encoder-valid; rows feed none | I 0 | Constr 0 [bytes].
#     Constr 5 [] is a beyond-encoder wrong-shape probe the original still accepts.
#   redeemer: Claim Constr 0 [preimage, signature] / Cancel Constr 1 [] per
#     SwapRedeemer (lib/redeemer.ak:16-19, outside fetched bytes; imported swap.ak:10).
#     Constr 1 [I 0], Constr 2 [] are beyond-encoder decoder rejects.
# WIRE-DATUM (fed shapes; encoder accepts any Option<Data>): none|int|Constr(tags=0|5;arity=0|1) @ swap.ak:20
# WIRE-REDEEMER (fed shapes; encoder is Claim 0[2] / Cancel 1[0]): Constr(tags=0;arity=2)|Constr(tags=1;arity=0|1)|Constr(tags=2;arity=0) @ swap.ak:10
#   row 1: swap.ak:45-48
#   row 2: swap.ak:47
#   row 3: swap.ak:59-60
#   row 4: swap.ak:45-48
#   row 5: swap.ak:20
#   row 6: swap.ak:29,30-41
#   row 7: swap.ak:29,30-41
#   row 8: swap.ak:26-43,103-112
#   row 9: swap.ak:26-43,103-112
#   row 10: swap.ak:20
#   row 11: swap.ak:20
#   row 12: swap.ak:59-61
#   row 13: swap.ak:59-61
#   row 14: swap.ak:61
#   row 15: swap.ak:47
#   row 16: swap.ak:47
#   row 17: swap.ak:29
#   row 18: swap.ak:30-41
#   row 19: swap.ak:52-54
#   row 20: swap.ak:52-54
#   row 21: Aiken expect fields_empty (gen_uplc.rs)
#   row 22: redeemer.ak:16-19
#   row 23: swap.ak:59-61
#!/usr/bin/env python3
"""Battery CU-057 fluidswaps (PARTIAL r30; typed-PARAMETER rewrite).

Oracle: pinned original swap.ak @ cf50edf8: validator swap(owner,
deadline, hashed_password, external_pubkey, _owner_external) (:12-15);
spend ignores _datum: Option<Data> (:20) and dispatches on Claim
[preimage, signature] / Cancel [] (lib/redeemer.ak:16-18, outside
fetched bytes); claim needs sha2_256(preimage) == hashed_password
(:29) plus BTC/ETH ECDSA over the framed digests (:26-43,65-101);
cancel needs Finite(begin) with begin > deadline (:59-61) plus the
owner among extra signatories (:47); every other purpose fails
(:52-54); the offchain driver locks with no datum. Instance: owner =
K_A, deadline = D (password/pubkeys consumed only by the
inexpressible Claim arm, not declared).

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1. The artifact is the
r30 rewrite: Owner/Deadline travel in the --params deployment sidecar
(generated here at runtime); the WITH DATUM nest is a surface formality
over a single-bytes record the arms never read; tag 0 (Claim) is
deliberately unrouted to WHEN OTHER (MATCH arms must end with ACCEPT).
Datum-less spends and non-bytes datums reject at the gate (disclosed);
the real test-vector Claim rows are original-accept / artifact-reject
(DISCLOSED claim fail-closed); dummy preimage/sig Claim rows are
original-reject (the executed original rejects them even with a
sha256-matched password: author-claim-rows-on-original.log); cancel
accepts the open-bound-at-deadline tick the source rejects (decided
LD-A3 corner, disclosed).
denominators count honored rows only: acc=4/4 rej=13/13 disclosed=6 rows=23.
"""
import os, struct, subprocess, sys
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
def cbor_bytes(b):
    return "58%02x" % len(b) + b.hex()

def cbor_int(n):
    assert n >= 0
    if n < 24: return "%02x" % n
    if n < 256: return "18" + struct.pack(">B", n).hex()
    if n < 65536: return "19" + struct.pack(">H", n).hex()
    if n < 2**32: return "1a" + struct.pack(">I", n).hex()
    return "1b" + struct.pack(">Q", n).hex()

import json as _json
K_A = bytes([7]) * 28
K_B = bytes([9]) * 28
D = 1700000000000
_sc = {"params": [
    {"name": "Owner", "data": cbor_bytes(K_A)},
    {"name": "Deadline", "data": cbor_int(D)}]}
# Lane 99 r31 B1: batteries create their own dirs so the reverify gate
# passes on a clean tree.
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu057.params.json")
with open(_sidecar, "w") as f:
    _json.dump(_sc, f)
TXID = bytes.fromhex("aa" * 32)
CLAIM = lambda p, s: C.Constr(0, (C.b(p), C.b(s)))
CANCEL = C.Constr(1, ())
MARKER = lambda: C.Constr(0, (C.b(b"m"),))
PRE = b"preimage-open-sesame"
SIG = bytes.fromhex("ab" * 64)
VPRE = bytes.fromhex("313233343536373839")
VSIG = bytes.fromhex("f290c3e41dc18886238c87e84b0e0aa6785c7d79d41b636a38cb2d480635565a0fb8b609e613d1c12fda4c0634ad6a90ec432dfb647fa1b6813f969eb2e2d4c4")
MARK = MARKER()
CLP = CLAIM(PRE, SIG)
CLV = CLAIM(VPRE, VSIG)
CLW = CLAIM(b"wrong", SIG)
CLB = CLAIM(PRE, bytes.fromhex("cd" * 64))
C1I = C.Constr(1, (C.i(0),))
C2 = C.Constr(2, ())
DI0 = C.i(0)
DC5 = C.Constr(5, ())
MINT = C.minting_script_info(bytes([5]) * 28)

def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))

def ctx(signers, redeemer, datum, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

cases = [
    ("cancel lo=D+1 owner-signed datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D + 1, True, D + 1000001, False)), MARK, CANCEL, "accept", "accept"),  # swap.ak:45-48 fence + signature
    ("cancel lo=D+1 signers[C,A] datum=Some(bytes)", ctx([b"c" * 28, K_A], CANCEL, MARK, iv(D + 1, True, D + 1000001, False)), MARK, CANCEL, "accept", "accept"),  # swap.ak:47 list membership
    ("cancel open lower (D+1,False) datum=Some(bytes)", ctx([K_A], CANCEL, MARK, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(D + 1), False), C.bound(C.finite(D + 1000001), False)))), MARK, CANCEL, "accept", "accept"),  # swap.ak:59-60 raw (D+1)>D
    ("cancel lo=D+10^6 datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D + 10**6, True, D + 10**6 + 1, False)), MARK, CANCEL, "accept", "accept"),  # swap.ak:45-48 window
    ("cancel lo=D+1 datum-less", ctx([K_A], CANCEL, None, iv(D + 1, True, D + 1000001, False)), None, CANCEL, "accept", "reject"),  # swap.ak:20 decided datum-absent difference
    ("claim non-vector preimage+sig datum-less", ctx([], CLP, None, iv(5, True, 1000005, False)), None, CLP, "reject", "reject"),  # swap.ak:29 digest mismatch; executed original rejects (author-claim-rows-on-original.log:6)
    ("claim non-vector preimage+sig datum=Some(bytes)", ctx([], CLP, MARK, iv(5, True, 1000005, False)), MARK, CLP, "reject", "reject"),  # swap.ak:29,30-41; executed original rejects (author-claim-rows-on-original.log:7)
    ("claim test vector datum-less", ctx([], CLV, None, iv(5, True, 1000005, False)), None, CLV, "accept", "reject"),  # swap.ak:26-43,103-112 oracle A06 original(executed)=accept (battery.log:11)
    ("claim test vector datum=Some(bytes)", ctx([], CLV, MARK, iv(5, True, 1000005, False)), MARK, CLV, "accept", "reject"),  # swap.ak:26-43,103-112 oracle A07 original(executed)=accept (battery.log:12)
    ("cancel datum=Some(I 0)", ctx([K_A], CANCEL, DI0, iv(D + 1, True, D + 1000001, False)), DI0, CANCEL, "accept", "reject"),  # swap.ak:20 wrong-shape strictness
    ("cancel datum=Some(Constr 5 [])", ctx([K_A], CANCEL, DC5, iv(D + 1, True, D + 1000001, False)), DC5, CANCEL, "accept", "reject"),  # swap.ak:20 wrong-shape strictness
    ("cancel lo=D closed datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D, True, D + 1000000, False)), MARK, CANCEL, "reject", "reject"),  # swap.ak:59-61 strict fence
    ("cancel lo=D-1 datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D - 1, True, D + 999999, False)), MARK, CANCEL, "reject", "reject"),  # swap.ak:59-61 strict fence
    ("cancel NegInf lower datum=Some(bytes)", ctx([K_A], CANCEL, MARK, C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(D + 1000000), False)))), MARK, CANCEL, "reject", "reject"),  # swap.ak:61 catch-all False
    ("cancel wrong signer datum=Some(bytes)", ctx([K_B], CANCEL, MARK, iv(D + 1, True, D + 1000001, False)), MARK, CANCEL, "reject", "reject"),  # swap.ak:47 key_signed fails
    ("cancel no signers datum=Some(bytes)", ctx([], CANCEL, MARK, iv(D + 1, True, D + 1000001, False)), MARK, CANCEL, "reject", "reject"),  # swap.ak:47 key_signed fails
    ("claim wrong preimage datum=Some(bytes)", ctx([], CLW, MARK, iv(5, True, 1000005, False)), MARK, CLW, "reject", "reject"),  # swap.ak:29 digest mismatch
    ("claim bad signature datum=Some(bytes)", ctx([], CLB, MARK, iv(5, True, 1000005, False)), MARK, CLB, "reject", "reject"),  # swap.ak:30-41 ECDSA fails
    ("cancel minting purpose datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D + 1, True, D + 1000001, False), purpose=MINT), MARK, CANCEL, "reject", "reject"),  # swap.ak:52-54 else fail
    ("cancel rewarding purpose datum=Some(bytes)", ctx([K_A], CANCEL, MARK, iv(D + 1, True, D + 1000001, False), purpose=C.rewarding_script_info()), MARK, CANCEL, "reject", "reject"),  # swap.ak:52-54 else fail
    ("Cancel-with-field Constr 1 [I 0] datum=Some(bytes)", ctx([K_A], C1I, MARK, iv(D + 1, True, D + 1000001, False)), MARK, C1I, "reject", "reject"),  # Aiken expect fields_empty (gen_uplc.rs); oracle R09
    ("redeemer Constr 2 datum=Some(bytes)", ctx([K_A], C2, MARK, iv(D + 1, True, D + 1000001, False)), MARK, C2, "reject", "reject"),  # redeemer.ak:16-19 two variants only; oracle R11
    ("cancel open lower (D,False) datum=Some(bytes)", ctx([K_A], CANCEL, MARK, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(D), False), C.bound(C.finite(D + 1000000), False)))), MARK, CANCEL, "reject", "accept"),  # swap.ak:59-61 raw D>D false; decided LD-A3 corner
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
