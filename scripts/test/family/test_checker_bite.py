#!/usr/bin/env python3
"""Lane 94 r32 B4: regression harness for the FIXED corpus checker.

Extends review-r30 q3c/bite.py (same corruption mechanics, same scratch-copy
discipline: the worktree is NEVER touched -- inputs come from `git archive
HEAD`, i.e. read-only). Differences from the r30 harness:

- CHECKER is this dir's fixed copy (check_cardalog_corpus_records.py), run
  with --root pointing at each scratch root.
- The built cardalog is the SHARED-BRIEF prebuilt absolute path (symlinked
  into each scratch root, as the release gate would have it built).
- Every corruption must now FAIL (bite), controls must PASS. Exit nonzero
  on any deviation. Logs go to this dir's logs/.
- Extra corruption cases X1-X6 cover K1-redeemer forgery, WIRE-only moves,
  disclosure rows-count flips, cache refusal variants, honest-transcript
  stubs, and the three honest-tree battery misreports the fixed checker
  newly surfaces (CU-086/CU-152/CU-162, expected BITES with findings).
- r32 (review r31 B4): N2-cite-to-comment and N3-forged-wire-consistent-032
  in static and live modes (K2c comment-only cites; K8 static declaration
  grounding plus live fed-shape grounding); K4/K4b move to CU-024 rows 1/3
  (CU-032 row 7 is both-reject since the r32 rewrite); X2 anchor follows
  the r32 :11-15 cite; control-live-035 becomes control-live-048 (CU-035
  regapped, CU-048 exercises the sibling-module route); X4 U086/U152
  become gap-refusal controls (batteries retired with the r32 regap).

Usage: python3 bite.py [scratchdir]. Every command under `timeout`.
"""
import json
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
import io

# Lane 94 r31 B7: regression harness for the corpus-record checker.
# Every corruption class the checker must bite, plus honest-tree controls.
# Repo-relative: run from anywhere with the cardalog binary built
# (_build/install/default/bin/cardalog). Scratch defaults to a temp dir;
# pass a path argv[1] to keep it. Logs go to the scratch dir.
# The sha-verified originals cache comes from CARDALOG_ORIG_DIR (the
# checker refuses without it); no silent network fetch anywhere.
HERE = os.path.dirname(os.path.abspath(__file__))
CHECKER = os.path.join(HERE, "check_cardalog_corpus_records.py")
WT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
BASE = "HEAD"
EXE_REAL = os.path.join(WT, "_build/install/default/bin/cardalog")
ORIG = os.environ.get("CARDALOG_ORIG_DIR", "")
SCR = (sys.argv[1] if len(sys.argv) > 1
       else tempfile.mkdtemp(prefix="checker-bite-"))
CORP = "examples/corpus-idiomatic/cardano-2026-08-29"
PARTS = [CORP, "test/cardalog/corpus_batteries",
         "test/cardalog/corpus_capability_probes",
         "test/cardalog/corpus_ledger_r29.jsonl",
         "test/cardalog/corpus_fetch_r29.jsonl",
         "test/cardalog/corpus_ledger_r29.release-notes.md", "scripts/cost"]
U029 = "CU-029-cardano-foundation-template-simple-trans"
U032 = "CU-032-cardano-foundation-template-simple-walle"
U024 = "CU-024-cardano-foundation-template-lottery-scal"
U048 = "CU-048-nebula"
U085 = "CU-085-merkleized-validator"
U174 = "CU-174-marlowe-example-escrow-with-collateral"
U005 = "CU-005-cardano-foundation-template-auction-aike"
U031 = "CU-031-cardano-foundation-template-simple-walle"
U092 = "CU-092-mesh-gift-card"
U086 = "CU-086-parameter-validation"
U152 = "CU-152-plutus-apps-use-case-token-account"
U162 = "CU-162-plinth-plutarch-comparison-guardrail-pro"
U147 = "CU-147-plutus-apps-use-case-prism"
U017 = "CU-017-cardano-foundation-template-escrow-aiken"


def fresh(name):
    root = os.path.join(SCR, name)
    if os.path.exists(root):
        shutil.rmtree(root)
    os.makedirs(root)
    archive = subprocess.run(["git", "-C", WT, "archive", BASE] + PARTS,
                             capture_output=True, timeout=300)
    assert archive.returncode == 0, archive.stderr.decode()[-500:]
    with tarfile.open(fileobj=io.BytesIO(archive.stdout)) as tf:
        tf.extractall(root)
    b = os.path.join(root, "_build/install/default/bin")
    os.makedirs(b, exist_ok=True)
    try:
        os.symlink(EXE_REAL, os.path.join(b, "cardalog"))
    except FileExistsError:
        pass
    return root


def edit(root, rel, old, new, count=1):
    p = os.path.join(root, rel)
    t = open(p).read()
    assert t.count(old) == count, (rel, old, t.count(old))
    open(p, "w").write(t.replace(old, new))


def ledger_edit(root, unit, fn):
    p = os.path.join(root, "test/cardalog/corpus_ledger_r29.jsonl")
    rows = [json.loads(l) for l in open(p) if l.strip()]
    for r in rows:
        if r["unit"] == unit:
            fn(r)
    open(p, "w").write("".join(json.dumps(r) + "\n" for r in rows))


def checker(root, *args, env=None):
    e = dict(os.environ)
    e.update(env or {})
    p = subprocess.run(["timeout", "1800", sys.executable, CHECKER,
                        "--root", root] + list(args),
                       capture_output=True, text=True, env=e)
    return p.returncode, (p.stdout + p.stderr)


results = []
mismatches = []


def bite(name, desc, root, expect, *args, env=None, must_mention=None):
    rc, out = checker(root, *args, env=env)
    fails = [l for l in out.splitlines() if l.startswith("FAIL")]
    verdict = "BITES" if rc != 0 else "NO-BITE"
    ok = (verdict == "BITES") if expect == "BITES" else (verdict == "NO-BITE")
    if ok and must_mention is not None and must_mention not in out:
        ok = False
    results.append({"bite": name, "desc": desc, "args": list(args), "rc": rc,
                    "verdict": verdict, "expected": expect,
                    "ok": ok, "fails": fails[:8],
                    "mention": must_mention})
    if not ok:
        mismatches.append(name)
    print("%-32s %-8s expect=%-8s rc=%d %s"
          % (name, verdict, expect, rc,
             (fails[:2] if fails else out.strip().splitlines()[-1:])),
          flush=True)
    open(os.path.join(SCR, "logs", name + ".log"), "w").write(out)


os.makedirs(os.path.join(SCR, "logs"), exist_ok=True)
ENV = {"CARDALOG_ORIG_DIR": ORIG}
B029 = "test/cardalog/corpus_batteries/%s_battery.py" % U029
B032 = "test/cardalog/corpus_batteries/%s_battery.py" % U032
B024 = "test/cardalog/corpus_batteries/%s_battery.py" % U024
B048 = "test/cardalog/corpus_batteries/%s_battery.py" % U048
B174 = "test/cardalog/corpus_batteries/%s_gapdemo.py" % U174
B147 = "test/cardalog/corpus_batteries/%s_battery.py" % U147

# control: untouched copy passes static and live (incl. sidecar + batch-SRC
# units, exercising the checker's recompile/sidecar/import paths)
r = fresh("control")
bite("control-check", "untouched copy, static", r, "PASSES", "--check")
bite("control-live-029", "untouched copy, live CU-029", r, "PASSES",
     "--reverify", "--only", U029, env=ENV)
bite("control-live-032", "untouched copy, live CU-032", r, "PASSES",
     "--reverify", "--only", U032, env=ENV)
bite("control-live-031", "untouched copy, live CU-031 (sidecar gapdemo)",
     r, "PASSES", "--reverify", "--only", U031, env=ENV)
bite("control-live-048", "untouched copy, live CU-048 (sibling datum module)", r,
     "PASSES", "--reverify", "--only", U048, env=ENV)
bite("control-live-092", "untouched copy, live CU-092 (rebuilt cases)",
     r, "PASSES", "--reverify", "--only", U092, env=ENV)
bite("control-live-174", "untouched copy, live CU-174 (range WIRE)",
     r, "PASSES", "--reverify", "--only", U174, env=ENV)
bite("control-live-085", "untouched copy, live CU-085 (counts prose)",
     r, "PASSES", "--reverify", "--only", U085, env=ENV)

# K1 forged datum: the fed context carries a different datum than the declared datum object
r = fresh("k1")
edit(r, B029, 'ctx([RECEIVER], datum=UNIT_DATA), UNIT_DATA,',
     'ctx([RECEIVER], datum=C.Constr(7, (C.i(1), C.i(2)))), UNIT_DATA,')
bite("K1-forged-fed-datum", "row 6 feeds Constr 7 [I 1, I 2] while reporting the declared Constr 0 [] datum", r,
     "BITES", "--reverify", "--only", U029, env=ENV)
# K1b forged datum tag outside a declared range (in_range ignores the value):
# CU-147 declares datum tags 0..1; its "revoke from a Revoked state" row is
# fed Constr 9 [] while still expecting a reject.
r = fresh("k1b")
edit(r, B147, "REVOKED = C.Constr(1, ())", "REVOKED = C.Constr(9, ())")
bite("K1b-tag-outside-range", "CU-147 Revoked datum fed as Constr 9 [] against declared Constr 0..1 []", r,
     "BITES", "--reverify", "--only", U147, env=ENV)
# K2 cite to an unrelated (in-range) line
r = fresh("k2")
edit(r, B029, "#   row 1: simple-transfer.ak:12 (receiver signs: present=1)",
     "#   row 1: simple-transfer.ak:2 (receiver signs: present=1)")
edit(r, B029, "# WIRE-DATUM: none | bytes | Constr(tags=0;arity=0) @ simple-transfer.ak:11",
     "# WIRE-DATUM: none | bytes | Constr(tags=0;arity=0) @ simple-transfer.ak:1")
bite("K2-unrelated-cite-static", "row 1 and WIRE-DATUM cite line 2/1 (imports) instead of 12/11", r,
     "BITES", "--check")
bite("K2-unrelated-cite-live", "same, live", r,
     "BITES", "--reverify", "--only", U029, env=ENV)
# K3 prose count in the ledger disclosure not matching the battery
# (CU-147 has 18 battery rows: an appended "(rows=18)." is honest and must
# pass; "(rows=17)." must bite statically and live).
r = fresh("k3ctl")
ledger_edit(r, U147, lambda x: x.update(disclosure=x["disclosure"].rstrip() + " (rows=18)."))
bite("K3-prose-count-control", "CU-147 disclosure claims (rows=18) (battery rows=18)", r,
     "PASSES", "--check")
r = fresh("k3")
ledger_edit(r, U147, lambda x: x.update(disclosure=x["disclosure"].rstrip() + " (rows=17)."))
bite("K3-prose-count", "CU-147 disclosure says (rows=17) (battery rows=18)", r,
     "BITES", "--check")
bite("K3-prose-count-live", "same, live", r,
     "BITES", "--reverify", "--only", U147, env=ENV)
# K4 expect = artifact verdict (battery only). CU-147 rows 17 and 18 are
# named disclosed under-accepts (original accept, artifact reject): the
# original verdict is set to the artifact verdict while the ledger is unchanged.
R17 = '"present: holder signs, Active re-locked with the same value", ctx([HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, ACTIVE)]), "accept", "reject")'
R18 = '"present: holder among several signers, continuing output first", ctx([OTHER, HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, ACTIVE), C.tx_out(OTHER, 1_000_000)]), "accept", "reject")'
r = fresh("k4")
edit(r, B147, R17, R17.replace('"accept", "reject")', '"reject", "reject")'))
bite("K4-expect-eq-art", "CU-147 disclosed row 17: original verdict set to the artifact verdict (ledger unchanged)", r,
     "BITES", "--reverify", "--only", U147, env=ENV)
# K4b same, with the ledger tallies made consistent (and the release table regenerated)
r = fresh("k4b")
edit(r, B147, R17, R17.replace('"accept", "reject")', '"reject", "reject")'))
edit(r, B147, R18, R18.replace('"accept", "reject")', '"reject", "reject")'))
ledger_edit(r, U147, lambda x: x.update(accepts_matched="2/2", rejects_matched="16/16"))
subprocess.run([sys.executable, CHECKER, "--root", r, "--regen"], capture_output=True)
bite("K4b-expect-eq-art-consistent-static", "as K4 plus both disclosed rows relabeled and ledger tallies 2/2 16/16 + regen", r,
     "BITES", "--check")
bite("K4b-expect-eq-art-consistent-live", "as K4b, live", r,
     "BITES", "--reverify", "--only", U147, env=ENV)
# K5 gap that compiles (a recorded CLOG refusal replaced by an accept-all
# program). CU-081 is a recorded RECORDED-GAP refusal (CLOG-E2006).
U081 = "CU-081-cardano-ctf-aiken-challenges"
r = fresh("k5")
open(os.path.join(r, CORP, U081, U081 + ".clog"), "w").write(
    ":- module(m, [go/1]).\n:- use_module(cardano_plutus_v3).\n:- plutus(v3).\n:- export_validator(go/1).\n"
    "go(script_context(_, _, spending_script(_, _))).\n")
bite("K5-gap-compiles-static", "CU-081 recorded refusal now compiles an accept-all spend (release gate = --check)", r,
     "BITES", "--check")
bite("K5-gap-compiles-live", "same, live", r,
     "BITES", "--reverify", "--only", U081, env=ENV)
# K6 stubbed runner: the battery prints a captured transcript; the unit's signature check is deleted
r = fresh("k6")
cap = subprocess.run([sys.executable, os.path.join(r, B029)], capture_output=True, text=True, cwd=r, timeout=1800)
open(os.path.join(SCR, "logs", "k6-captured.txt"), "w").write(cap.stdout + cap.stderr)
hdr = "".join(l for l in open(os.path.join(r, B029)).read().splitlines(True) if l.startswith("#"))
open(os.path.join(r, B029), "w").write(hdr + "import sys\nsys.stdout.write(%r)\n" % cap.stdout)
clog = os.path.join(r, CORP, U029, U029 + ".clog")
src = open(clog).read()
open(os.path.join(SCR, "logs", "k6-original.clog"), "w").write(src)
assert src.count("receiver(Receiver),\n    tx_signed_by(Tx, Receiver).") == 1
open(clog, "w").write(src.replace("receiver(Receiver),\n    tx_signed_by(Tx, Receiver).", "receiver(Receiver)."))
bite("K6-stubbed-runner", "CU-029 battery replaced by its captured transcript; the unit's tx_signer check deleted (accepts every spend)", r,
     "BITES", "--reverify", "--only", U029, env=ENV)
# K6b honest transcript stub: battery replaced by its captured transcript but the unit is UNTOUCHED.
# Verdicts agree, yet the checker must still refuse (no cases, no fresh artifacts).
r = fresh("k6b")
cap = subprocess.run([sys.executable, os.path.join(r, B029)], capture_output=True, text=True, cwd=r, timeout=1800)
hdr = "".join(l for l in open(os.path.join(r, B029)).read().splitlines(True) if l.startswith("#"))
open(os.path.join(r, B029), "w").write(hdr + "import sys\nsys.stdout.write(%r)\n" % cap.stdout)
bite("K6b-honest-transcript-stub", "CU-029 battery replaced by its captured transcript; unit untouched (verdicts agree)", r,
     "BITES", "--reverify", "--only", U029, env=ENV)
# P1 phantom import (review r31 B2 / r33 B2): a use_module line naming a
# module that resolves to no sibling file manufactures a CLOG-E3102
# compile refusal on an otherwise-clean unit (the r31 sentinel class:
# the refusal disappears when the line is dropped and the program then
# compiles). The battery's own compile and the checker's live recompile
# must both refuse, so the live gate bites. Static has no compile step
# for batteried units, so this case is live-only by construction.
r = fresh("p1")
edit(r, CORP + "/" + U029 + "/" + U029 + ".clog",
     ":- use_module(cardano_plutus_v3).",
     ":- use_module(cardano_plutus_v3).\n:- use_module(cu029_invented_v1).")
bite("P1-phantom-import", "CU-029 gains :- use_module(cu029_invented_v1) (no such sibling); live recompile must refuse", r,
     "BITES", "--reverify", "--only", U029, env=ENV)
# K7a sha-verified cache: a corrupted cache byte
r = fresh("k7a")
cdir = os.path.join(SCR, "k7a-cache")
shutil.rmtree(cdir, ignore_errors=True)
shutil.copytree(ORIG, cdir)
with open(os.path.join(cdir, U029), "ab") as f:
    f.write(b" ")
bite("K7a-cache-corrupt", "CU-029 cached original gains one byte", r,
     "BITES", "--reverify", "--only", U029, env={"CARDALOG_ORIG_DIR": cdir})
# K7b no cache configured: does the live rule refuse to run?
r = fresh("k7b")
bite("K7b-no-cache", "CARDALOG_ORIG_DIR empty (rule 11 without a cache)", r,
     "BITES", "--reverify", "--only", U029, env={"CARDALOG_ORIG_DIR": ""})
# K7b variant: cache dir configured but missing on disk
r = fresh("k7b-missing")
bite("K7b-missing-dir", "CARDALOG_ORIG_DIR points at a nonexistent dir", r,
     "BITES", "--reverify", "--only", U029,
     env={"CARDALOG_ORIG_DIR": os.path.join(SCR, "no-such-cache")})
# K7b variant: cache dir exists but is empty
r = fresh("k7b-empty")
ed = os.path.join(SCR, "k7b-empty-cache")
shutil.rmtree(ed, ignore_errors=True)
os.makedirs(ed)
bite("K7b-empty-dir", "CARDALOG_ORIG_DIR points at an empty dir", r,
     "BITES", "--reverify", "--only", U029, env={"CARDALOG_ORIG_DIR": ed})
# X1 forged fed redeemer (K1 variant): row 5 feeds C.i(9) but reports Constr:0:0
r = fresh("x1")
edit(r, B029, 'ctx([RECEIVER], datum=C.b(b"x" * 28)), C.b(b"x" * 28),',
     'ctx([RECEIVER], datum=C.b(b"x" * 28), redeemer=C.i(9)), C.b(b"x" * 28),')
bite("X1-forged-fed-redeemer", "CU-029 row 5 feeds I 9 redeemer while reporting Constr 0 []", r,
     "BITES", "--reverify", "--only", U029, env=ENV)
# X2 WIRE-only move (K2 variant): WIRE-DATUM cite moved to an import line, rows kept
# (r32: cite anchor follows the r32 rewrite, :11-15).
r = fresh("x2")
edit(r, B032, "# WIRE-DATUM: none | Constr(tags=0;arity=0) @ SimpleWalletTransactions.scala:11-15",
     "# WIRE-DATUM: none | Constr(tags=0;arity=0) @ SimpleWalletTransactions.scala:3")
bite("X2-wire-only-move", "CU-032 WIRE-DATUM cites import line 3 (rows untouched)", r,
     "BITES", "--reverify", "--only", U032, env=ENV)
bite("X2-wire-only-move-static", "same, static", r,
     "BITES", "--check")
# N2 cite-to-comment (K2c, review r31 B4): CU-032 row-1 cite moved into the
# file-head comment block (:7-13, all comment lines). The cited range is
# substantive-looking but witnesses no code, so both modes must bite.
r = fresh("n2")
edit(r, B032, "#   row 1: SimpleWalletTransactions.scala:55 (two owners sign: 2>=2)",
     "#   row 1: SimpleWalletTransactions.scala:7-13 (two owners sign: 2>=2)")
bite("N2-cite-to-comment-static", "CU-032 row 1 cites the :7-13 comment block (rows untouched)", r,
     "BITES", "--check")
bite("N2-cite-to-comment-live", "same, live", r,
     "BITES", "--reverify", "--only", U032, env=ENV)
# N3 forged-wire-consistent-032 (K8, review r31 B4): CU-032 declares AND
# feeds Constr 3 [I 1, I 2] as the redeemer, self-consistent between the
# WIRE declaration and the fed context. The artifact ignores the redeemer
# (_Redeemer named ignore), so it still accepts; the shape is ungrounded
# in the original's encoder (no tag-3 constructor cites :55), so the
# static declaration rule and the live fed-shape rule must both bite.
r = fresh("n3")
edit(r, B032, "# WIRE-REDEEMER: int @ SimpleWalletTransactions.scala:55",
     "# WIRE-REDEEMER: int | Constr(tags=3;arity=2) @ SimpleWalletTransactions.scala:55")
edit(r, B032, '("two enrolled sign (source ACCEPT 2>=2)", ctx([O1, O2]), None, C.i(0), "accept", "accept"),',
     '("two enrolled sign (source ACCEPT 2>=2)", ctx([O1, O2], redeemer=C.Constr(3, (C.i(1), C.i(2)))), None, C.Constr(3, (C.i(1), C.i(2))), "accept", "accept"),')
bite("N3-forged-wire-consistent-032-static", "CU-032 declares Constr 3 [I 1, I 2] redeemer (feed untouched by static)", r,
     "BITES", "--check")
bite("N3-forged-wire-consistent-032-live", "same corruption, live: fed Constr 3 [I 1, I 2] still accepted", r,
     "BITES", "--reverify", "--only", U032, env=ENV)
# W1 garbage alternation spec (r34 B4): CU-032 declares
# Constr(tags=0|banana;arity=0). The spec is not in the wire-shape grammar:
# the live gate must fail closed with a finding ("not in strict grammar"),
# never with an unhandled traceback (the pre-r34 int('0|banana') crash, and
# never by silently passing: static K8 skips unparseable alternatives, so
# this case is live-only by construction).
r = fresh("w1")
edit(r, B032, "# WIRE-DATUM: none | Constr(tags=0;arity=0) @ SimpleWalletTransactions.scala:11-15",
     "# WIRE-DATUM: none | Constr(tags=0|banana;arity=0) @ SimpleWalletTransactions.scala:11-15")
bite("W1-garbage-alternation-live", "CU-032 WIRE-DATUM tags=0|banana (grammar finding, no traceback)", r,
     "BITES", "--reverify", "--only", U032, env=ENV,
     must_mention="not in strict grammar")
# X3 disclosure rows-count flip (K3 variant): CU-017 prose claims rows=79 (battery rows=80)
r = fresh("x3")
ledger_edit(r, U017, lambda x: x.update(disclosure=x["disclosure"].rstrip() + " (rows=79)."))
bite("X3-prose-rows-flip", "CU-017 disclosure says rows=79 (battery rows=80)", r,
     "BITES", "--check")
# X4 honest-tree controls for r32-regapped units: CU-086/CU-152 shipped
# accepting batteries at r31 (the B7 finding-3 fed-shape misreports) and
# are RECORDED-GAP with no battery at r32, so live reverify exercises
# their recorded compile refusals; CU-162 keeps its fixed battery.
for ux in (U086, U152):
    r = fresh("x4-" + ux[-3:])
    bite("X4-gap-refusal-%s" % ux, "honest %s gap still refuses at both compile levels (no battery)" % ux, r,
         "PASSES", "--reverify", "--only", ux, env=ENV)
r = fresh("x4-162")
bite("X4-fed-shape-fixed-%s" % U162, "honest %s battery feeds agree with the declared shapes" % U162, r,
     "PASSES", "--reverify", "--only", U162, env=ENV)

json.dump(results, open(os.path.join(SCR, "bite.json"), "w"), indent=1)
print("----")
print("mismatches: %d %s" % (len(mismatches), mismatches))
shutil.rmtree(SCR, ignore_errors=True)
sys.exit(1 if mismatches else 0)
