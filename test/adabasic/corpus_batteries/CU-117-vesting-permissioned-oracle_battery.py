# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-117-vesting-permissioned-oracle
#   original: cardano-apexpool/opshin-smart-contract-examples @ 686fa1a8fa2bb895400044f5a03e1df07d7022ce : vesting_oracle_fee/vesting/contract.py
#   fetched blob sha: 386cd36a6db08f05fc2b7c74449360e288ce90c5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d9c5f49170301048149b3e7cae3645645bec76dbc1b0b84f91cd22bf476b6f61 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# contract.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: contract.py:5-22 KIND Constr 0 [source: PubKeyHash, beneficiary: PubKeyHash, fee_address: bytes, fee: int, deadline: POSIXTime, limit: int]
#   redeemer: contract.py:40-47 KIND Constr 0 ClaimRedeemer / Constr 1 RefundRedeemer (CONSTR_ID)
#   row 1: contract.py:5-22
#   row 2: contract.py:46-47
#   row 3: contract.py:93
#   row 4: contract.py:70-78
#   row 5: contract.py:61-63
#   row 6: contract.py:64-66
#   row 7: contract.py:94-95
#   row 8: contract.py:51-55
#!/usr/bin/env python3
"""Battery CU-117 refund/claim spending over VestingParams (vesting_oracle_fee contract.py) (adabasic). Oracle: pinned vesting_oracle_fee/vesting/contract.py (see SOURCE.md)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-117-vesting-permissioned-oracle")
os.makedirs(ART, exist_ok=True)
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.abas")

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")

arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(ART, "cu117.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)


TXID = bytes.fromhex("aa" * 32)
SRCKEY = b"s" * 28
BEN = b"b" * 28
FEE = b"f" * 28
OTHER = b"x" * 28
DL = 1000
def datum():
    return C.Constr(0, (C.b(SRCKEY), C.b(BEN), C.b(FEE), C.i(5), C.i(DL), C.i(42)))
CLAIM, REFUND, ELSE = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
def ctx(red, signers, lo, purpose=None):
    info = C.tx_info(inputs=[], validity=C.interval_closed_from(lo), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum())
    return C.script_context(info, red, si)
MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("refund source-signed lower=500 (source ACCEPT)", ctx(REFUND, [SRCKEY], 500), "accept"),
    ("refund source-signed lower=2000 (source ACCEPT anytime)", ctx(REFUND, [SRCKEY], 2000), "accept"),
    ("refund wrong-signer (source REJECT)", ctx(REFUND, [OTHER], 500), "reject"),
    ("claim beneficiary-signed time-ok no-fee-outputs (source REJECT fee leg)", ctx(CLAIM, [BEN], 1500), "reject"),
    ("claim wrong-signer (source REJECT)", ctx(CLAIM, [OTHER], 1500), "reject"),
    ("claim beneficiary-signed lower=deadline-1 (source REJECT deadline leg)", ctx(CLAIM, [BEN], 999), "reject"),
    ("else-redeemer source-signed (source REJECT wrong redeemer)", ctx(ELSE, [SRCKEY], 500), "reject"),
    ("refund minting-purpose (source REJECT)", ctx(REFUND, [SRCKEY], 500, purpose=MINT), "reject"),
]

fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src in ("disclosed", "param")) else "  <-- MISMATCH vs source"
    if ok: fails += 1
    print("CU-117\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES:", fails)
print("BATTERY-RESULT: CU-117-vesting-permissioned-oracle %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
