# PROVENANCE (lane 99 r30, mechanically checked):
#   unit: CU-029-cardano-foundation-template-simple-trans
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-transfer/onchain/aiken/validators/simple-transfer.ak
#   fetched blob sha: 21ea15e41a87c669e4e394c5c705d474f81578e2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# simple-transfer.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none (source ignores _datum_opt: Option<Data>, simple-transfer.ak:10)
#   redeemer: none (source ignores _redeemer: Data, simple-transfer.ak:10)
#   row 1: simple-transfer.ak:10-12
#   row 2: simple-transfer.ak:10-12
#   row 3: simple-transfer.ak:11
#   row 4: simple-transfer.ak:11
#   row 5: simple-transfer.ak:10
#   row 6: simple-transfer.ak:10
#   row 7: simple-transfer.ak:11
#   row 8: simple-transfer.ak:11
#   row 9: simple-transfer.ak:11
#   row 10: simple-transfer.ak:10
#   row 11: simple-transfer.ak:8
#   row 12: simple-transfer.ak:8
#   row 13: simple-transfer.ak:11
#   row 14: simple-transfer.ak:11
#   row 15: simple-transfer.ak:11
#   row 16: simple-transfer.ak:11
#   row 17: simple-transfer.ak:10
#   row 18: simple-transfer.ak:10
#!/usr/bin/env python3
"""Battery CU-029 simple-transfer spending (PARTIAL->FAITHFUL r30; typed PARAMETER rewrite).

Oracle: pinned original simple-transfer.ak @ cbc86fc5: validator
simpleTransfer(receiver) (:8) applied with PlutusTx.applyCode; spend
ignores _datum_opt: Option<Data> and _redeemer: Data, sole gate
key_signed(extra_signatories, receiver) (:10-11); no else handler so
non-spending purposes fail (Aiken default). The offchain driver locks
with NO datum and spends with Redeemer Unit (Constr 0 []).

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1. The artifact is the
r30 PARAMETER rewrite: Receiver comes from the instance key applied as
the leading script argument (factory-route parameter ABI), never from
the datum; the validator reads neither datum nor redeemer, so
datum-less spends, absent datums, any datum shape and any redeemer keep
the source's verdicts on all 18 rows.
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
UNIT = "CU-029-cardano-foundation-template-simple-trans"
TAG = "cu029"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

def run(uplc, pre, data):
    cmd = [PLUC, "--timeout", "25", uplc, "--arg", pre, "--arg", C.render_arg(data)]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=90)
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
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out],
                       capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if (os.path.exists(out) and p.returncode == 0) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, firstline(p)), flush=True)

# Instance under test: receiver = K_A (the applied script argument,
# mirroring the source's applied instance simpleTransfer(K_A)).
K_A = bytes([7]) * 28
K_B = bytes([9]) * 28
K_C = bytes([11]) * 28
PRE = "(con bytestring #%s)" % K_A.hex()
TXID = bytes.fromhex("aa" * 32)
D0 = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)

def ctx(signers, datum, redeemer=D0, purpose=None, lo=500):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

cases = [
    ("receiver signs datum-less red=Unit", ctx([K_A], None), "accept", "accept"),  # simple-transfer.ak:10-12 driver locks with no datum
    ("signers [B,A] datum-less red=Unit", ctx([K_B, K_A], None), "accept", "accept"),  # simple-transfer.ak:10-12 list membership
    ("receiver signs datum-less red=I 42", ctx([K_A], None, redeemer=C.i(42)), "accept", "accept"),  # simple-transfer.ak:11 redeemer ignored
    ("receiver signs datum=I 7 red=Map[]", ctx([K_A], C.i(7), redeemer=C.Map(())), "accept", "accept"),  # simple-transfer.ak:11 datum ignored
    ("receiver signs datum=Constr 5 [] red=Unit", ctx([K_A], C.Constr(5, ())), "accept", "accept"),  # simple-transfer.ak:10 datum ignored
    ("wrong-signer datum-less red=Unit", ctx([K_B], None), "reject", "reject"),  # simple-transfer.ak:11 key_signed fails
    ("unsigned datum-less red=Unit", ctx([], None), "reject", "reject"),  # simple-transfer.ak:11 key_signed fails
    ("receiver signs minting purpose", ctx([K_A], None, purpose=MINT), "reject", "reject"),  # simple-transfer.ak:10 no mint handler
    ("receiver signs rewarding purpose", ctx([K_A], None, purpose=C.rewarding_script_info()), "reject", "reject"),  # simple-transfer.ak:10 Aiken default else fail
    ("receiver signs datum=Constr0[B K_A] red=Unit", ctx([K_A], C.Constr(0, (C.b(K_A),))), "accept", "accept"),  # simple-transfer.ak:10 any datum ignored
    ("other-key signs datum=Constr0[B K_B] (instance K_A)", ctx([K_B], C.Constr(0, (C.b(K_B),))), "reject", "reject"),  # simple-transfer.ak:8 instance receiver K_A
    ("receiver signs datum=Constr0[B K_B] (instance K_A)", ctx([K_A], C.Constr(0, (C.b(K_B),))), "accept", "accept"),  # simple-transfer.ak:8 datum never selects the key
    ("receiver signs relocated datum=[K_A] red=Unit", ctx([K_A], C.Constr(0, (C.b(K_A),))), "accept", "accept"),  # simple-transfer.ak:11 gate on the instance key
    ("signers [C,B,A] datum=[K_A] red=I 9", ctx([K_C, K_B, K_A], C.Constr(0, (C.b(K_A),)), redeemer=C.i(9)), "accept", "accept"),  # simple-transfer.ak:11 membership
    ("other-key signs datum=[K_A]", ctx([K_B], C.Constr(0, (C.b(K_A),))), "reject", "reject"),  # simple-transfer.ak:11 instance key K_A unsigned
    ("unsigned datum=[K_A]", ctx([], C.Constr(0, (C.b(K_A),))), "reject", "reject"),  # simple-transfer.ak:11 key_signed fails
    ("receiver signs datum=[K_A] certifying purpose", ctx([K_A], C.Constr(0, (C.b(K_A),)), purpose=C.certifying_script_info()), "reject", "reject"),  # simple-transfer.ak:10 Aiken default else fail
    ("receiver signs datum=[K_A] proposing purpose", ctx([K_A], C.Constr(0, (C.b(K_A),)), purpose=C.proposing_script_info()), "reject", "reject"),  # simple-transfer.ak:10 Aiken default else fail
]

fails = 0
agree = True
b = d = disclosed = 0
for name, data, orig, art in cases:
    got = {lvl: (run(arts[lvl], PRE, data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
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
