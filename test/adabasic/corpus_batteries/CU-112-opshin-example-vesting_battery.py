# PROVENANCE (lane 99 r30, mechanically checked):
#   unit: CU-112-opshin-example-vesting
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/vesting.py
#   fetched blob sha: 2f3f9bab877b85c0c7f505ced9beefb668dc355c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# vesting.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: vesting.py:5-8 KIND Constr 1441327542 [beneficiary: bytes, deadline: int] (tag derived per opshin/type_inference.py:1877-1884, read tag-blind per vesting.py:31-37)
#   redeemer: vesting.py:31-32 KIND any (validator takes ScriptContext only; redeemer unchecked)
#   row 1: vesting.py:5-8
#   row 2: vesting.py:37
#   row 3: vesting.py:31-32
#   row 4: vesting.py:5-8
#   row 5: vesting.py:37
#   row 6: vesting.py:31-37
#   row 7: vesting.py:36
#   row 8: vesting.py:37
#   row 9: vesting.py:36
#   row 10: vesting.py:33
#   row 11: vesting.py:35
#   row 12: vesting.py:5-8
#!/usr/bin/env python3
"""Value battery CU-112 vesting spending over VestingParams beneficiary/deadline (opshin vesting.py) (adabasic). Oracle: pinned opshin vesting.py (see SOURCE.md).

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict (its tag-blind field read, vesting.py:31-37) and the ARTIFACT's
documented verdict; the harness asserts the artifact behaves as documented
at default and -O1. TAG-0 rows match (the original also accepts tag 0);
original-encoded tag-1441327542 rows (tag derived per
opshin/type_inference.py:1877-1884 and pycardano plutus.py:541-555) are
disclosed differences the strict tag-0 DIM rejects. denominators count
honored rows only: acc=3/3 rej=6/6 disclosed=3 rows=12.
"""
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
TAG = 1441327542
def ctx(signers, lo, redeemer=None, datum=None, purpose=None):
    if redeemer is None: redeemer = C.i(0)
    if datum is None: datum = C.Constr(0, (C.b(BEN), C.i(D)))
    info = C.tx_info(inputs=[], validity=C.interval_closed_from(lo), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)
MINT = C.minting_script_info(bytes([5]) * 28)
TAGDATUM = lambda tag: C.Constr(tag, (C.b(BEN), C.i(D)))
cases = [
    ("claim tag0 beneficiary-signed lower=deadline", ctx([BEN], 1000), "accept", "accept"),  # vesting.py:37 both accept tag 0
    ("claim tag0 beneficiary-signed lower=deadline+500", ctx([BEN], 1500), "accept", "accept"),  # vesting.py:37 both accept tag 0
    ("claim tag0 beneficiary-signed constr-redeemer", ctx([BEN], 1000, redeemer=C.Constr(0, ())), "accept", "accept"),  # vesting.py:31-32 redeemer-blind
    ("claim tag1441327542 beneficiary-signed lower=deadline", ctx([BEN], 1000, datum=TAGDATUM(TAG)), "accept", "reject"),  # vesting.py:5-8 original encoder tag; artifact strict tag-0 DIM rejects
    ("claim tag1441327542 beneficiary-signed lower=deadline+500", ctx([BEN], 1500, datum=TAGDATUM(TAG)), "accept", "reject"),  # vesting.py:37 tag-blind original accepts
    ("claim tag1 beneficiary-signed lower=deadline+500", ctx([BEN], 1500, datum=TAGDATUM(1)), "accept", "reject"),  # vesting.py:31-37 original reads fields tag-blind
    ("claim wrong-signer lower=deadline+500", ctx([OTHER], 1500), "reject", "reject"),  # vesting.py:36 both reject
    ("claim beneficiary-signed lower=deadline-1", ctx([BEN], 999), "reject", "reject"),  # vesting.py:37 fence both reject
    ("claim no-signer lower=deadline+500", ctx([], 1500), "reject", "reject"),  # vesting.py:36 both reject
    ("claim minting-purpose", ctx([BEN], 1500, purpose=MINT), "reject", "reject"),  # vesting.py:33 purpose gate both reject
    ("claim missing datum", ctx([BEN], 1500, purpose=C.spending_script_info(TXID, 0, None)), "reject", "reject"),  # vesting.py:35 resolve fails both reject
    ("claim 29-byte beneficiary tag0", ctx([BEN], 1500, datum=C.Constr(0, (C.b(B29), C.i(D)))), "reject", "reject"),  # vesting.py:5-8 bytes never in signatories; artifact PaymentKeyHash decode rejects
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
    print("CU-112\t%s\torig=%s\tart=%s\tdflt=%s\to1=%s\t%s%s%s" % (name, orig, art, got["dflt"], got["o1"], cls, split, bad), flush=True)
print("MISMATCHES:", fails)
ok = fails == 0 and agree
print("BATTERY-RESULT: CU-112-opshin-example-vesting %s rows=%d acc=%d/%d rej=%d/%d disclosed=%d dflt_o1_agree=%s" % ("PASS" if ok else "FAIL", len(cases), b, b, d, d, disclosed, agree))
