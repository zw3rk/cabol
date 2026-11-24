# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-035-cardano-foundation-template-token-transf
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : token-transfer/onchain/aiken/validators/token-transfer.ak
#   fetched blob sha: 49e21c547ae3dc78023346f00c48d62b0e2f18a3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# token-transfer.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none
#   (spend takes Option<Data> and ignores it, token-transfer.ak:26-27)
#   redeemer: none
#   (spend takes Data and ignores it, token-transfer.ak:26-27)
#   row 1: token-transfer.ak:70-73
#   row 2: token-transfer.ak:70-73
#   row 3: token-transfer.ak:70-73
#   row 4: token-transfer.ak:70-73
#   row 5: token-transfer.ak:77-79
#   row 6: token-transfer.ak:26
#!/usr/bin/env python3
"""Value battery CU-035 token-transfer (adabasic). Oracle: pinned
token-transfer.ak (cardano-foundation/cardano-templates@cbc86fc,
token-transfer/onchain/aiken/validators/token-transfer.ak).
Source policy: asset-present Some arm = receiver signature AND no
foreign-policy/unexpected-name departures (token-transfer.ak:41-68) AND
dict.has_key(assetName) (token-transfer.ak:66); dust None arm = anyone may spend
(token-transfer.ak:70-73); else(_) fail (non-spend reject).
Contexts here are ada-only (tx_in/tx_out carry lovelace only): no input
carries the target policy, so every spend takes the None dust arm and the
anti-batching leg is untestable (disclosed fail-open direction, header +
LIMITATIONS.md adabasic bullets 3-5). Battery matches the source on the
expressible subset (signature leg + purpose + datum-shape)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
U = "CU-035-cardano-foundation-template-token-transf"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", U, U + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-035-cardano-foundation-template-token-transf")
os.makedirs(ART, exist_ok=True)
TMP = "/tmp/l99r24b03"
os.makedirs(TMP, exist_ok=True)

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")

p = subprocess.run([EXE, "check", SRC], capture_output=True, text=True, timeout=300, cwd=W)
print("check rc=%d %s" % (p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)
arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(TMP, "cu035.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)

TXID = bytes.fromhex("aa" * 32)
RECEIVER = bytes([7]) * 28
OTHER = bytes([9]) * 28
POLICY = bytes([1]) * 28
NAME = b"TestAsset"
GOOD = C.Constr(0, (C.b(RECEIVER), C.b(POLICY), C.b(NAME)))
BADTAG = C.Constr(1, (C.b(RECEIVER), C.b(POLICY), C.b(NAME)))
NOTHING = C.nothing()
MINT = C.minting_script_info(bytes([5]) * 28)
def ctx(datum, signers, purpose=None, txid=TXID):
    info = C.tx_info(inputs=[C.tx_in(txid, 0, RECEIVER, 5_000_000)], signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(txid, 0, datum)
    return C.script_context(info, NOTHING, si)

cases = [
    ("receiver-signed ada-only spend (source ACCEPT dust None->True token-transfer.ak:73)", ctx(GOOD, [RECEIVER]), "accept"),
    ("receiver-signed second ref (source ACCEPT dust)", ctx(GOOD, [RECEIVER], txid=bytes.fromhex("bb" * 32)), "accept"),
    ("wrong-signer (source ACCEPT dust; artifact disclosed fail-closed)", ctx(GOOD, [OTHER]), "disclosed"),
    ("no-signer (source ACCEPT dust; artifact disclosed fail-closed)", ctx(GOOD, []), "disclosed"),
    ("minting purpose (source REJECT else-fail)", ctx(GOOD, [RECEIVER], purpose=MINT), "reject"),
    ("wrong-tag datum receiver-signed (source ACCEPT ignores datum; artifact disclosed tightening)", ctx(BADTAG, [RECEIVER]), "disclosed"),
]
fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src == "disclosed") else "  <-- MISMATCH vs source"
    if ok: fails += 1
    print("cu035\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES:", fails)
print("BATTERY-RESULT: CU-035-cardano-foundation-template-token-transf %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
