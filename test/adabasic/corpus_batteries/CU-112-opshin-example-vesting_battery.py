# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-112-opshin-example-vesting
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/vesting.py
#   fetched blob sha: 2f3f9bab877b85c0c7f505ced9beefb668dc355c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# vesting.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: vesting.py:5-8 KIND Constr 0 [beneficiary: bytes, deadline: POSIXTime]
#   redeemer: vesting.py:31-32 KIND any (validator takes ScriptContext only; redeemer unchecked)
#   row 1: vesting.py:5-8
#   row 2: vesting.py:37
#   row 3: vesting.py:31-32
#   row 4: vesting.py:36
#   row 5: vesting.py:37
#   row 6: vesting.py:36
#   row 7: vesting.py:33
#   row 8: vesting.py:35
#   row 9: vesting.py:35
#   row 10: vesting.py:5-8
#!/usr/bin/env python3
"""Battery CU-112 vesting spending over VestingParams beneficiary/deadline (opshin vesting.py) (adabasic). Oracle: pinned opshin vesting.py (see SOURCE.md)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-112-opshin-example-vesting")
os.makedirs(ART, exist_ok=True)
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas")

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")

arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(ART, "cu112.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)


TXID = bytes.fromhex("aa" * 32)
BEN = b"b" * 28
OTHER = b"x" * 28
B29 = b"c" * 29
D = 1000
def ctx(signers, lo, redeemer=None, datum=None, purpose=None):
    if redeemer is None: redeemer = C.i(0)
    if datum is None: datum = C.Constr(0, (C.b(BEN), C.i(D)))
    info = C.tx_info(inputs=[], validity=C.interval_closed_from(lo), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)
MINT = C.minting_script_info(bytes([5]) * 28)
BADDATUM = C.Constr(1, (C.b(BEN), C.i(D)))
cases = [
    ("claim beneficiary-signed lower=deadline (source ACCEPT)", ctx([BEN], 1000), "accept"),
    ("claim beneficiary-signed lower=deadline+500 (source ACCEPT)", ctx([BEN], 1500), "accept"),
    ("claim beneficiary-signed lower=deadline constr-redeemer (source ACCEPT redeemer-blind)", ctx([BEN], 1000, redeemer=C.Constr(0, ())), "accept"),
    ("claim wrong-signer lower=deadline+500 (source REJECT)", ctx([OTHER], 1500), "reject"),
    ("claim beneficiary-signed lower=deadline-1 (source REJECT fence)", ctx([BEN], 999), "reject"),
    ("claim no-signer lower=deadline+500 (source REJECT)", ctx([], 1500), "reject"),
    ("claim minting-purpose (source REJECT else-fail)", ctx([BEN], 1500, purpose=MINT), "reject"),
    ("claim malformed datum tag (source REJECT decode)", ctx([BEN], 1500, datum=BADDATUM), "reject"),
    ("claim missing datum (source REJECT decode)", ctx([BEN], 1500, datum=None, purpose=C.spending_script_info(TXID, 0, None)), "reject"),
    # Original-shaped non-28-byte beneficiary (VestingParams.beneficiary is
    # plain bytes, vesting.py:7): the source rejects (never in signatories)
    # and the translation rejects (PaymentKeyHash decode / IN-signers fail).
    ("claim 29-byte beneficiary (source REJECT not-in-signers)", ctx([BEN], 1500, datum=C.Constr(0, (C.b(B29), C.i(D)))), "reject"),
]

fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src in ("disclosed", "param")) else "  <-- MISMATCH vs source"
    if ok: fails += 1
    print("CU-112\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES:", fails)
print("BATTERY-RESULT: CU-112-opshin-example-vesting %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
