# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-033-cardano-foundation-template-storage-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : storage/onchain/aiken/validators/storage.ak
#   fetched blob sha: d095ad6e9c738ec54d85b5211eabff743eba76b8 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b48a15ade7616ae25db08147c2a1c034854dd65fff4a15fc2638587ac501b4f3 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# storage.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: unknown (RegistryDatum imported from storage/types at storage.ak:6, def outside fetched bytes)
#   redeemer: storage.ak:11-11 KIND any Data (spend takes _redeemer: Data, ignored; arm hard-fails)
#   row 1: storage.ak:11-12
#   row 2: storage.ak:11-12
#   row 3: storage.ak:15-17
#!/usr/bin/env python3
"""Battery CU-033-cardano-foundation-template-storage-aike (PARTIAL: source accepts nothing;
datum encoding unverified -- RegistryDatum lives in the unpinned storage/types import).
Oracle: pinned original storage/onchain/aiken/validators/storage.ak @ cbc86fc5 (fetched
704 bytes). The spend arm is a hard-coded fail ("Storage UTxOs are immutable", storage.ak:12)
and the else(_) arm fails every non-spend purpose (:15-17); the artifact's single REJECT
under SPENDING CONTEXT accepts nothing on either side. Net acceptance relation: identical
(disclosed in header + LIMITATIONS.md adabasic).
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
UNIT = "CU-033-cardano-foundation-template-storage-aike"
TAG = "cu033"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-033-cardano-foundation-template-storage-aike")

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
OWNER = bytes([7]) * 28
MINT = C.minting_script_info(bytes([5]) * 28)
D0 = C.Constr(0, ())

def ctx(signers, lo=500, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, D0)
    return C.script_context(info, D0, si)

cases = [
    ("owner-signed spend (source REJECT hard-coded fail)", ctx([OWNER]), "reject"),
    ("unsigned spend (source REJECT hard-coded fail)", ctx([]), "reject"),
    ("owner-signed minting-purpose (source REJECT else-arm)", ctx([OWNER], purpose=MINT), "reject"),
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
print("BATTERY-RESULT: CU-033-cardano-foundation-template-storage-aike %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
