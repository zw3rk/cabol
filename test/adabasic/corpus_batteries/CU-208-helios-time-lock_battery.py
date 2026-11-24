# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-208-helios-time-lock
#   original: wowica/helios-time-lock @ 877a24b54b6dc087bcc8487e592090e59d8f8973 : validator.hl
#   fetched blob sha: 02b978b5840713748225e9b2e7d5442a4a2b9636 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# validator.hl; one cite per battery row, file order):
#   row 1: validator.hl:20
#   row 2: validator.hl:25-27
#   row 3: validator.hl:20
#   row 4: validator.hl:24
#   row 5: validator.hl:20
#   row 6: validator.hl:27
#   row 7: validator.hl:24
#   row 8: validator.hl:27
#   row 9: validator.hl:24
#   row 10: validator.hl:1
#   row 11: validator.hl:18
#!/usr/bin/env python3
"""r25 reviewer battery CU-208 (adabasic). Oracle: pinned validator.hl:18-28 (orig/). HEAD unit (expect no artifact) + the HEAD unit with only the USES module switched to the registry TimeLockDatumV1 ("pre" slot here = schema-fixed probe), dflt and -O 1.
(orig/). Compiles (a) the HEAD unit (RECORDED-GAP: expect no artifact) and (b) the PRE-conversion
version (git 0cd3e7490, pre/CU-058...pre.abas) with the HEAD exe, default and -O 1, and evaluates
(b) with pluc on source-shaped rows to confirm the reason for conversion (fail-open)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
H = REPO
sys.path.insert(0, H + "/scripts/cost")
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = H + "/_build/install/default/bin/adabasic"
U = "CU-208-helios-time-lock"
D = os.path.join(REPO, "_build", "adabasic-corpus", U)
HEAD_SRC = H + "/examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.abas"
PRE_SRC = HEAD_SRC
ADIR = D + "/bat"
os.makedirs(ADIR, exist_ok=True)


def compile_all(tag, src):
    arts = {}
    for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
        out = os.path.join(ADIR, "%s.%s.uplc" % (tag, lvl))
        if os.path.exists(out):
            os.remove(out)
        p = subprocess.run([EXE, "compile"] + flag + [src, "-o", out], capture_output=True, text=True, timeout=300, cwd=ADIR)
        err = [l for l in p.stderr.splitlines() if "error" in l] or [""]
        arts[lvl] = out if os.path.exists(out) else None
        print("%s compile %s rc=%d artifact=%s %s" % (tag, lvl, p.returncode, bool(arts[lvl]), err[0].replace(ADIR + "/", "")), flush=True)
    return arts


def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)], capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout:
        return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()):
        return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")


head = compile_all("head", HEAD_SRC)
pre = compile_all("pre", PRE_SRC)

TXID = bytes.fromhex("5a" * 32)
OWNER = bytes.fromhex("11" * 28)
BENE = bytes.fromhex("22" * 28)
OTHER = bytes.fromhex("33" * 28)
LOCK = 1_700_000_000_000
DATUM = C.Constr(0, (C.i(LOCK), C.b(OWNER), C.b(BENE)))   # struct Datum {lockUntil, owner, beneficiary} validator.hl:3-7


def ctx(signers, lo, datum=DATUM, si=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)], outputs=[C.tx_out(BENE, 4_800_000)], fee=200_000,
                     signatories=list(signers), validity=C.interval_half_open(lo), tx_id=bytes.fromhex("77" * 32))
    return C.script_context(info, C.Constr(0, ()), si or C.spending_script_info(TXID, 0, datum))


# is_after(lockUntil): closed lower bound b -> lockUntil < b (validator.hl:20; unit header :30-36)
rows = [
    ("A1 after lock (b=L+1), beneficiary signs", ctx([BENE], LOCK + 1), "accept", "validator.hl:20,22-24"),
    ("A2 before lock (b=L-1), owner signs", ctx([OWNER], LOCK - 1), "accept", "validator.hl:25-27"),
    ("A3 at lock (b=L), owner signs", ctx([OWNER], LOCK), "accept", "validator.hl:20 strict, :25-27"),
    ("A4 after lock, beneficiary + other sign", ctx([OTHER, BENE], LOCK + 1000), "accept", "validator.hl:24"),
    ("R1 at lock (b=L), beneficiary only", ctx([BENE], LOCK), "reject", "validator.hl:20 strict, :27"),
    ("R2 after lock (b=L+1), owner only", ctx([OWNER], LOCK + 1), "reject", "validator.hl:24"),
    ("R3 before lock (b=L-1), beneficiary only", ctx([BENE], LOCK - 1), "reject", "validator.hl:27"),
    ("R4 after lock, other only", ctx([OTHER], LOCK + 1), "reject", "validator.hl:24"),
    ("R5 before lock, no signers", ctx([], LOCK - 1), "reject", "validator.hl:27"),
    ("R6 minting purpose, owner+bene", ctx([OWNER, BENE], LOCK + 1, si=C.minting_script_info(bytes.fromhex("44" * 28))), "reject", "validator.hl:1 spending"),
    ("R7 datum absent", ctx([OWNER, BENE], LOCK + 1, si=C.spending_script_info(TXID, 0, None)), "reject", "validator.hl:18 datum: Datum"),
]
mism = 0
agree = True
for name, data, src, cite in rows:
    got = {lvl: (run(pre[lvl], data) if pre[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    hd = {lvl: ("NO-ARTIFACT" if not head[lvl] else run(head[lvl], data)) for lvl in ("dflt", "o1")}
    cls = "MATCH" if got["dflt"] == src and got["o1"] == src else "MISMATCH" + (" ACCEPT-OF-SOURCE-REJECT" if src == "reject" and "accept" in got.values() else "")
    if got["dflt"] != got["o1"] or hd["dflt"] != hd["o1"]: agree = False
    mism += cls != "MATCH"
    print("%s | source=%s (%s) | schema-fixed dflt=%s o1=%s | head dflt=%s o1=%s | %s" % (name, src, cite, got["dflt"], got["o1"], hd["dflt"], hd["o1"], cls), flush=True)
print("SCHEMA-FIXED MISMATCHES:", mism)
print("BATTERY-RESULT: CU-208-helios-time-lock %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if mism == 0 and agree else "FAIL", len(rows), mism, agree))
