# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-022-cardano-foundation-template-htlc-scalus
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : htlc/fullstack/scalus/HtlcValidator.scala
#   fetched blob sha: f405e07f44fffdf449fcfe4cfa1fd655fea08dff (origin: github; bytes fetched at the pinned commit)
#   source sha256: a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# HtlcValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: HtlcValidator.scala:14-19 KIND case class Config (committer, receiver, image, timeout)
#   redeemer: HtlcValidator.scala:23-25 KIND enum Action: Timeout Constr 0 | Reveal(preimage) Constr 1
#   row 1: HtlcValidator.scala:14-19
#   row 2: HtlcValidator.scala:58-59
#   row 3: HtlcValidator.scala:58-59
#   row 4: HtlcValidator.scala:60
#   row 5: HtlcValidator.scala:23-25
#   row 6: HtlcValidator.scala:62-64
#   row 7: HtlcValidator.scala:40-43
#!/usr/bin/env python3
"""Battery CU-022-cardano-foundation-template-htlc-scalus (PARTIAL).
Oracle: pinned original htlc/fullstack/scalus/HtlcValidator.scala @ cbc86fc5 (fetched 2894 bytes).
Timeout: source requires config.timeout <= validRange.from.finite(0) (:57-58, inclusive lower)
+ committer signature (:60); artifact spells >= per ABA-21, boundary-exact on the closed-bound
ledger class. Reveal: source requires finite validTo <= timeout (:62-64) + receiver signature
(:65) + sha3_256(preimage)==image (:66); the hash leg is inexpressible so the arm fails closed
(disclosed in header + LIMITATIONS.md adabasic). Reveal redeemer is nullary in the artifact
(payload unbindable), mirroring the pilot GUESS posture.
Mirrors cu021_battery.py calling convention."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-022-cardano-foundation-template-htlc-scalus"
TAG = "cu022"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-022-cardano-foundation-template-htlc-scalus")

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace(chr(10), " ")

def firstline(p):
    return (p.stderr.strip().splitlines() or [""])[0][:200]

os.makedirs(ART, exist_ok=True)
ck = subprocess.run([EXE, "check", SRC], capture_output=True, text=True, timeout=300, cwd=W)
print("check %s rc=%d %s" % (TAG, ck.returncode, firstline(ck)), flush=True)
arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(ART, "%s.%s.uplc" % (UNIT, lvl))
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out],
                       capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, firstline(p)), flush=True)

TXID = bytes.fromhex("aa" * 32)
COMMITTER = bytes([7]) * 28
RECEIVER = bytes([8]) * 28
OTHER = bytes([9]) * 28
TIMEOUT = 1000
CONFIG = C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(b"image-digest-0123456789abcdef"), C.i(TIMEOUT)))
# Original-shaped REVEAL: Constr 1 [preimage] (HtlcValidator.scala:23-25).
# The artifact binds Reveal as Constr 1 () and cannot run the hash leg,
# so the accept row stays disclosed.
PREIMAGE = b"preimage-01"
TIMEOUT_R, REVEAL_R = C.Constr(0, ()), C.Constr(1, (C.b(PREIMAGE),))
MINT = C.minting_script_info(bytes([5]) * 28)

def ctx(red, signers, lo, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, COMMITTER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, CONFIG)
    return C.script_context(info, red, si)

cases = [
    ("timeout committer-signed lower=1001 (source ACCEPT)", ctx(TIMEOUT_R, [COMMITTER], 1001), "accept"),
    ("timeout committer-signed lower=1000 inclusive-boundary (source ACCEPT)", ctx(TIMEOUT_R, [COMMITTER], 1000), "accept"),
    ("timeout committer-signed lower=999 (source REJECT)", ctx(TIMEOUT_R, [COMMITTER], 999), "reject"),
    ("timeout wrong-signer lower=1001 (source REJECT)", ctx(TIMEOUT_R, [OTHER], 1001), "reject"),
    ("reveal receiver-signed in-time (source ACCEPT w/ preimage; artifact disclosed REJECT)", ctx(REVEAL_R, [RECEIVER], -999000), "disclosed"),
    ("reveal receiver-signed past timeout (source REJECT)", ctx(REVEAL_R, [RECEIVER], 500), "reject"),
    ("timeout minting-purpose (source REJECT MustBeSpending)", ctx(TIMEOUT_R, [COMMITTER], 1001, purpose=MINT), "reject"),
]
fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src == "disclosed") else "  <-- MISMATCH vs source"
    if ok and "MISMATCH" in ok: fails += 1
    print("%s\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (TAG, name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES: %d" % fails)
print("BATTERY-RESULT: CU-022-cardano-foundation-template-htlc-scalus %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
