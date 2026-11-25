# PROVENANCE (lane 99 r30, mechanically checked):
#   unit: CU-057-fluidswaps
#   original: FluidTokens/ft-cardano-fluidswaps-sc @ cf50edf86ffce037a2337ea834bc7d11a7079b56 : validators/swap.ak
#   fetched blob sha: 9b32675a8d7d28670e8eb281f3474a906f121b38 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# swap.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none (source ignores _datum: Option<Data>, swap.ak:20)
#   redeemer: unknown (SwapRedeemer 2 variants Claim Constr 0 [preimage, signature] / Cancel Constr 1 [], def in lib/redeemer.ak outside fetched bytes, imported swap.ak:10)
#   row 1: swap.ak:45-48
#   row 2: swap.ak:47
#   row 3: swap.ak:59-60
#   row 4: swap.ak:45-48
#   row 5: swap.ak:20
#   row 6: swap.ak:26-43
#   row 7: swap.ak:26-43
#   row 8: swap.ak:20
#   row 9: swap.ak:20
#   row 10: swap.ak:59-61
#   row 11: swap.ak:59-61
#   row 12: swap.ak:61
#   row 13: swap.ak:47
#   row 14: swap.ak:47
#   row 15: swap.ak:29
#   row 16: swap.ak:30-41
#   row 17: swap.ak:52-54
#   row 18: swap.ak:52-54
#   row 19: swap.ak:16-19
#   row 20: swap.ak:16-19
#   row 21: swap.ak:59-61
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
cancel accepts the open-bound-at-deadline tick the source rejects
(decided LD-A3 corner, disclosed).
"""
import os, struct, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-057-fluidswaps"
TAG = "cu057"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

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
_sidecar = os.path.join(ART, "cu057.params.json")
with open(_sidecar, "w") as f:
    _json.dump(_sc, f)

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")

def firstline(p):
    return (p.stderr.strip().splitlines() or [""])[0][:200]

arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(ART, "%s.%s.uplc" % (UNIT, lvl))
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "--params", _sidecar, "-o", out],
                       capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if (os.path.exists(out) and p.returncode == 0) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, firstline(p)), flush=True)

TXID = bytes.fromhex("aa" * 32)
CLAIM = lambda p, s: C.Constr(0, (C.b(p), C.b(s)))
CANCEL = C.Constr(1, ())
MARKER = lambda: C.Constr(0, (C.b(b"m"),))
PRE = b"preimage-open-sesame"
SIG = bytes.fromhex("ab" * 64)
MINT = C.minting_script_info(bytes([5]) * 28)

def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))

def ctx(signers, redeemer, datum, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

cases = [
    ("cancel lo=D+1 owner-signed datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), iv(D + 1, True, D + 1000001, False)), "accept", "accept"),  # swap.ak:45-48 fence + signature
    ("cancel lo=D+1 signers[C,A] datum=Some(bytes)", ctx([b"c" * 28, K_A], CANCEL, MARKER(), iv(D + 1, True, D + 1000001, False)), "accept", "accept"),  # swap.ak:47 list membership
    ("cancel open lower (D+1,False) datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(D + 1), False), C.bound(C.finite(D + 1000001), False)))), "accept", "accept"),  # swap.ak:59-60 raw (D+1)>D
    ("cancel lo=D+10^6 datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), iv(D + 10**6, True, D + 10**6 + 1, False)), "accept", "accept"),  # swap.ak:45-48 window
    ("cancel lo=D+1 datum-less", ctx([K_A], CANCEL, None, iv(D + 1, True, D + 1000001, False)), "accept", "reject"),  # swap.ak:20 decided datum-absent difference
    ("claim test vector datum-less", ctx([], CLAIM(PRE, SIG), None, iv(5, True, 1000005, False)), "accept", "reject"),  # swap.ak:26-43 fail-closed Claim
    ("claim test vector datum=Some(bytes)", ctx([], CLAIM(PRE, SIG), MARKER(), iv(5, True, 1000005, False)), "accept", "reject"),  # swap.ak:26-43 fail-closed Claim
    ("cancel datum=Some(I 0)", ctx([K_A], CANCEL, C.i(0), iv(D + 1, True, D + 1000001, False)), "accept", "reject"),  # swap.ak:20 wrong-shape strictness
    ("cancel datum=Some(Constr 5 [])", ctx([K_A], CANCEL, C.Constr(5, ()), iv(D + 1, True, D + 1000001, False)), "accept", "reject"),  # swap.ak:20 wrong-shape strictness
    ("cancel lo=D closed datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), iv(D, True, D + 1000000, False)), "reject", "reject"),  # swap.ak:59-61 strict fence
    ("cancel lo=D-1 datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), iv(D - 1, True, D + 999999, False)), "reject", "reject"),  # swap.ak:59-61 strict fence
    ("cancel NegInf lower datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(D + 1000000), False)))), "reject", "reject"),  # swap.ak:61 catch-all False
    ("cancel wrong signer datum=Some(bytes)", ctx([K_B], CANCEL, MARKER(), iv(D + 1, True, D + 1000001, False)), "reject", "reject"),  # swap.ak:47 key_signed fails
    ("cancel no signers datum=Some(bytes)", ctx([], CANCEL, MARKER(), iv(D + 1, True, D + 1000001, False)), "reject", "reject"),  # swap.ak:47 key_signed fails
    ("claim wrong preimage datum=Some(bytes)", ctx([], CLAIM(b"wrong", SIG), MARKER(), iv(5, True, 1000005, False)), "reject", "reject"),  # swap.ak:29 digest mismatch
    ("claim bad signature datum=Some(bytes)", ctx([], CLAIM(PRE, bytes.fromhex("cd" * 64)), MARKER(), iv(5, True, 1000005, False)), "reject", "reject"),  # swap.ak:30-41 ECDSA fails
    ("cancel minting purpose datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), iv(D + 1, True, D + 1000001, False), purpose=MINT), "reject", "reject"),  # swap.ak:52-54 else fail
    ("cancel rewarding purpose datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), iv(D + 1, True, D + 1000001, False), purpose=C.rewarding_script_info()), "reject", "reject"),  # swap.ak:52-54 else fail
    ("Cancel-with-field Constr 1 [I 0] datum=Some(bytes)", ctx([K_A], C.Constr(1, (C.i(0),)), MARKER(), iv(D + 1, True, D + 1000001, False)), "reject", "reject"),  # swap.ak:16-19 Aiken strict arity
    ("redeemer Constr 2 datum=Some(bytes)", ctx([K_A], C.Constr(2, ()), MARKER(), iv(D + 1, True, D + 1000001, False)), "reject", "reject"),  # swap.ak:16-19 two variants only
    ("cancel open lower (D,False) datum=Some(bytes)", ctx([K_A], CANCEL, MARKER(), C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(D), False), C.bound(C.finite(D + 1000000), False)))), "reject", "accept"),  # swap.ak:59-61 raw D>D false; decided LD-A3 corner
]

fails = 0
agree = True
b = d = disclosed = 0
for name, data, orig, art in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    behav = got["dflt"] == art and got["o1"] == art
    if not behav: fails += 1
    if orig == art == "accept": b += 1
    if orig == art == "reject": d += 1
    if orig != art: disclosed += 1
    cls = "MATCH" if orig == art else "DISCLOSED-DIFF(orig=%s,art=%s)" % (orig, art)
    bad = "" if behav else "  <-- ARTIFACT BEHAVES %s, DOCUMENTED %s" % (got["dflt"], art)
    print("%s\t%s\torig=%s\tart=%s\tdflt=%s\to1=%s\t%s%s%s" % (TAG, name, orig, art, got["dflt"], got["o1"], cls, split, bad), flush=True)
print("MISMATCHES: %d" % fails)
ok = fails == 0 and agree
print("BATTERY-RESULT: %s %s rows=%d acc=%d/%d rej=%d/%d disclosed=%d dflt_o1_agree=%s" % (UNIT, "PASS" if ok else "FAIL", len(cases), b, b, d, d, disclosed, agree))
