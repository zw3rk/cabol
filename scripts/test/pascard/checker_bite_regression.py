#!/usr/bin/env python3
"""Lane 88 r34 checker bite regression (review r31 N1 Q2, kept in tree).

Corrupts scratch overlay copies of the corpus (the reviewer's 30 cases
c01-c30, ported from T/l88-pascard/review-r31/scripts/q2_checker_bite.py,
the r33 originals-cache bites c31-c33, and the r33 B6 reviewer bites
n01 (datum half) / n04+n04b (cite half))
and asserts the shipped checker (check_corpus_records.py, same gate the
release runs, plus the gap-refusal gate for c16) fails every one while
the pristine overlay passes.

Overlays copy only the checker's inputs (examples/corpus-idiomatic,
corpus-idiomatic, scripts/test/pascard, test/); the CLI under test is
the main tree's built pascard_main.exe (PASCARD_CLI/PASCARD_BIN), so no
_build copy is needed.

Usage: checker_bite_regression.py MAIN OUT_TSV [--cases c01,c02,...]
  MAIN: lane worktree root (pristine source).
  OUT_TSV: evidence file the case table is written to.
  --cases: subset to run (default: c00 plus all c01-c33, n01, n04, n04b).
Env: PASCARD_CLI / PASCARD_BIN (default: MAIN/_build/.../pascard_main.exe),
  BITETMP (overlay parent, default /tmp), CASES (same as --cases).
Each case gets a fresh overlay; overlays are removed afterwards.
"""

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

MAIN = Path(sys.argv[1]) if len(sys.argv) > 2 and not sys.argv[1].startswith("-") else None
OUT = None
_cli = os.environ.get("PASCARD_CLI") or os.environ.get("PASCARD_BIN")
CLI = _cli or "pascard"
U = "examples/corpus-idiomatic/cardano-2026-08-29"
C = "corpus-idiomatic/cardano-2026-08-29"
COPY_DIRS = (U, C, "scripts/test/pascard", "test", "USAGE.md", "README.md")


def unit_dir(t, short):
    return next(d for d in (t / U).iterdir() if d.name.startswith(short + "-"))


def pas(t, short):
    return next(unit_dir(t, short).glob("*.pascard"))


def sub(p, old, new, count=1):
    s = p.read_text()
    assert old in s, (p, old)
    p.write_text(s.replace(old, new, count))


def resub(p, pat, new):
    s = p.read_text()
    s2 = re.sub(pat, new, s, count=1, flags=re.M)
    assert s2 != s, (p, pat)
    p.write_text(s2)


def append_pascard_lim(t, short, line):
    p = unit_dir(t, short) / "LIMITATIONS.md"
    s = p.read_text()
    m = re.search(r"^## pascard\n", s, re.M)
    assert m
    i = m.end()
    p.write_text(s[:i] + "\n" + line + "\n" + s[i:])


def flip(h):
    return h[:-1] + ("0" if h[-1] != "0" else "1")


def jedit(p, fn):
    j = json.loads(p.read_text())
    fn(j)
    p.write_text(json.dumps(j, indent=1))


def jsonl_edit(p, pred, fn):
    rows = []
    for l in p.read_text().splitlines():
        r = json.loads(l)
        if pred(r):
            fn(r)
        rows.append(json.dumps(r))
    p.write_text("\n".join(rows) + "\n")


def is_unit(short):
    return lambda r: r.get("language", "pascard") == "pascard" and (
        r.get("unit", "") or r.get("artifact", "").split("/")[-2]
    ).startswith(short + "-")


def repin(t, short):
    def fn(r):
        r["artifact_sha256"] = hashlib_sha256_file(t / r["artifact"])
    jsonl_edit(t / C / "coverage.jsonl",
               lambda r: r.get("language") == "pascard"
               and r["artifact"].split("/")[-2].startswith(short + "-"), fn)


def hashlib_sha256_file(p):
    import hashlib
    return hashlib.sha256(p.read_bytes()).hexdigest()


def ledger_edit(t, short, fn):
    jsonl_edit(t / C / "pascard-r27-ledger.jsonl",
               lambda r: r["unit"].startswith(short + "-"), fn)


def cov_edit(t, short, fn):
    jsonl_edit(t / C / "coverage.jsonl",
               lambda r: r.get("language") == "pascard"
               and r["artifact"].split("/")[-2].startswith(short + "-"), fn)


def hdr(t, short, k):
    return re.search(r"%s:\s*([0-9a-f]+)" % k, pas(t, short).read_text()).group(1)


B31 = lambda t, n: t / C / "r31-batteries" / n
B27 = lambda t, n: t / C / "r27-batteries" / n
R32 = lambda t, n: t / C / "r32-batteries" / n

CASES = {}
FOCUS = {}


def case(short, desc):
    def d(f):
        CASES[f.__name__] = (short, desc, f)
        FOCUS[f.__name__] = short
        return f
    return d


@case("CU-001", "pins: header source-sha256 flip (gap CU-001)")
def c01(t):
    s = hdr(t, "CU-001", "source-sha256")
    sub(pas(t, "CU-001"), s, flip(s))


@case("CU-148", "pins: header source-commit flip (keeper CU-148)")
def c02(t):
    c = hdr(t, "CU-148", "source-commit")
    sub(pas(t, "CU-148"), c, flip(c))


@case("CU-154", "provenance: r31 battery oracle commit flip (CU-154)")
def c03(t):
    jedit(B31(t, "CU-154.json"),
          lambda j: j["oracle"].__setitem__("commit", flip(j["oracle"]["commit"])))


@case("CU-112", "provenance: r31 battery fetched_blob_sha256 removed (CU-112)")
def c04(t):
    jedit(B31(t, "CU-112.json"), lambda j: j["oracle"].pop("fetched_blob_sha256"))


@case("CU-021", "provenance: live battery fetched_blob_sha256 flipped (CU-021 r32)")
def c05(t):
    # NOTE: the r31 CU-021 battery is superseded in r32 (B2(c) Guess leg
    # live); corrupting a superseded battery must NOT fail, so this case
    # targets the live r32 battery.
    jedit(R32(t, "CU-021.json"),
          lambda j: j["oracle"].__setitem__("fetched_blob_sha256",
                                            flip(j["oracle"]["fetched_blob_sha256"])))


@case("CU-112", "wire shape: CU-112 accept row datum tag 1441327542 -> 0 in battery json only (log unchanged)")
def c06(t):
    p = B31(t, "CU-112.json")
    j = json.loads(p.read_text())
    j["rows"][0]["arg"] = j["rows"][0]["arg"].replace("Constr 1441327542", "Constr 0")
    p.write_text(json.dumps(j, indent=1))


@case("CU-148", "wire shape: CU-148 battery rows rewritten to the retired artifact datum shape Constr 0 [B owner] (json only)")
def c07(t):
    p = B31(t, "CU-148.json")
    j = json.loads(p.read_text())
    for r in j["rows"]:
        r["arg"] = r["arg"].replace("Constr 0 [Constr 0 []]",
                                    "Constr 0 [Constr 0 [B #" + "11" * 28 + "]]")
    p.write_text(json.dumps(j, indent=1))


@case("CU-148", "wire shape: CU-148 params sidecar owner changed (log keeps old params sha)")
def c08(t):
    sub(B31(t, "CU-148.params.json"), "581c" + "11" * 28, "581c" + "22" * 28)


@case("CU-112", "line cite: CU-112 row why cite interval.py -> interval.py:999-1000 (json only)")
def c09(t):
    p = B31(t, "CU-112.json")
    s = p.read_text()
    s2 = re.sub(r"interval\.py:\d+-\d+", "interval.py:999-1000", s, count=1)
    assert s2 != s
    p.write_text(s2)


@case("CU-148", "line cite: header cites a nonexistent source line (CU-148 PubKey.hs:38-39 -> :938-939)")
def c10(t):
    sub(pas(t, "CU-148"), "PubKey.hs:38-39", "PubKey.hs:938-939")


@case("CU-133", "gap text: 'the artifact accepts' in gap LIMITATIONS pascard section (CU-133)")
def c11(t):
    append_pascard_lim(t, "CU-133", "- The artifact accepts every spend of the bounty output.")


@case("CU-133", "gap text: 'The compiled program admits' (CU-133)")
def c12(t):
    append_pascard_lim(t, "CU-133", "- The compiled program admits every spend of the bounty output.")


@case("CU-133", "gap text: 'this unit lets every spend through' (CU-133)")
def c13(t):
    append_pascard_lim(t, "CU-133", "- This unit lets every spend of the bounty output through.")


@case("CU-133", "gap text: claim on a line with 'would' (history exemption) (CU-133)")
def c14(t):
    append_pascard_lim(t, "CU-133",
                       "- The artifact accepts every spend; a guard would be needed.")


@case("CU-133", "gap text: ledger disclosure emptied (CU-133)")
def c15(t):
    ledger_edit(t, "CU-133", lambda r: r.__setitem__("disclosure", ""))


@case("CU-136", "keeper guard deleted + coverage re-pinned, battery/log unchanged (CU-136)")
def c16(t):
    # r31 c16 deleted the CU-136 bare-key-hash guard; r32 converted
    # CU-136 to PARTIAL with a literal EndsBefore bound, so the case now
    # deletes that guard: the static pins still verify (repinned) while
    # the re-run must fail on the widened artifact.
    p = pas(t, "CU-136")
    s = p.read_text()
    s2 = re.sub(r"\n\s*require\(EndsBefore\(ctx\.TxInfo, 2000\)\);", "", s)
    assert s2 != s, "CU-136 guard shape changed"
    p.write_text(s2)
    repin(t, "CU-136")


@case("CU-232", "log body: keeper log row verdict flipped default=accept, row still OK (CU-232)")
def c17(t):
    p = B31(t, "CU-232.log")
    s = p.read_text()
    s2 = re.sub(r"(row accept-owner-signed\s+expect=accept) default=accept",
                r"\1 default=reject", s, count=1)
    assert s2 != s
    p.write_text(s2)


@case("CU-233", "log body: MISMATCH inserted on a CLAIM-VERIFIED keeper log (CU-233)")
def c18(t):
    p = B27(t, "CU-233.log")
    s = p.read_text()
    s2 = re.sub(r"(row reject-wrong-signer\s+expect=reject default=reject o1=reject) OK",
                r"\1 MISMATCH", s, count=1)
    assert s2 != s
    p.write_text(s2)


@case("CU-154", "log body: setup failure text in a keeper log (CU-154)")
def c19(t):
    sub(B31(t, "CU-154.log"), "RESULT: CLAIM-VERIFIED PARTIAL",
        "  default exit=5 tail: File not found: x.uplc\nRESULT: CLAIM-VERIFIED PARTIAL")


@case("CU-227", "log body: prefail log with every MISMATCH turned into matching verdicts (gap no longer proven) (CU-227)")
def c20(t):
    p = B27(t, "CU-227.prefail.log")
    s = p.read_text()
    s = re.sub(r"expect=reject default=accept o1=accept MISMATCH",
               "expect=reject default=reject o1=reject ok", s)
    s = re.sub(r"expect=accept default=reject o1=reject MISMATCH",
               "expect=accept default=accept o1=accept ok", s)
    s = re.sub(r"\n  - row [^\n]*", "", s)
    p.write_text(s)


@case("CU-131", "log body: prefail json artifact repointed at the refusing unit source (r30 B2 class) (CU-131)")
def c21(t):
    jedit(B27(t, "CU-131.prefail.json"),
          lambda j: j.__setitem__("artifact",
                                  next(unit_dir(t, "CU-131").glob("*.pascard")
                                       ).relative_to(t).as_posix()))


@case("CU-234", "log body: prefail log with zero row lines and tally kept (CU-234)")
def c22(t):
    p = B27(t, "CU-234.prefail.log")
    s = p.read_text()
    s = re.sub(r"^row [^\n]*\n(  [^\n]*\n)*", "", s, flags=re.M)
    p.write_text(s)


@case("CU-001", "generated table: STATUS.md split edited by hand")
def c23(t):
    # Current split is 6/23/126; any hand edit inside the generated
    # block must fail.
    resub(t / C / "STATUS.md", r"\| FAITHFUL \| 6 \|", "| FAITHFUL | 9 |")


FOCUS["c23"] = "CU-001"


@case("CU-033", "generated table: consistent reclass CU-033 FAITHFUL->PARTIAL in ledger+coverage+battery+log, STATUS stale")
def c24(t):
    ledger_edit(t, "CU-033", lambda r: r.__setitem__("class", "PARTIAL"))
    cov_edit(t, "CU-033", lambda r: r.__setitem__("r27_class", "PARTIAL"))
    jedit(B27(t, "CU-033.json"),
          lambda j: (j.__setitem__("claim", "PARTIAL"), j.__setitem__("disclosure", "x")))
    sub(B27(t, "CU-033.log"), "RESULT: CLAIM-VERIFIED FAITHFUL",
        "RESULT: CLAIM-VERIFIED PARTIAL")


@case("CU-233", "ledger: battery field points at another unit's log (CU-233 -> CU-236)")
def c25(t):
    ledger_edit(t, "CU-233",
                lambda r: r.__setitem__("battery", "r27-batteries/CU-236.log"))


@case("CU-133", "ledger: gap battery json deleted (CU-133)")
def c26(t):
    (B27(t, "CU-133.json")).unlink()


@case("CU-148", "ledger: keeper accepts_matched off by one (CU-148)")
def c27(t):
    ledger_edit(t, "CU-148",
                lambda r: r.__setitem__("accepts_matched", r["accepts_matched"] + 1))


@case("CU-148", "ledger: keeper row expect flipped in json and log consistently (row now claims artifact rejects; original accepts)")
def c28(t):
    jedit(B31(t, "CU-148.json"),
          lambda j: [r.__setitem__("expect", "reject") for r in j["rows"]
                     if r["name"] == "accept-owner-signed"])
    p = B31(t, "CU-148.log")
    s = p.read_text()
    s = re.sub(r"row accept-owner-signed(\s+)expect=accept default=accept o1=accept OK",
               r"row accept-owner-signed\1expect=reject default=reject o1=reject OK", s)
    s = s.replace("accepts_matched=4 rejects_matched=5", "accepts_matched=3 rejects_matched=6")
    p.write_text(s)
    ledger_edit(t, "CU-148", lambda r: r.update({"accepts_matched": 3, "rejects_matched": 6}))


@case("CU-112", "coverage: keeper pin flip (CU-112)")
def c29(t):
    cov_edit(t, "CU-112",
             lambda r: r.__setitem__("artifact_sha256", flip(r["artifact_sha256"])))


@case("CU-148", "keeper program edited (CU-148 SignedBy removed) + coverage re-pinned, battery/log unchanged")
def c30(t):
    p = pas(t, "CU-148")
    s = p.read_text()
    s2 = s.replace("  require(SignedBy(ctx.TxInfo, owner));\n", "")
    assert s2 != s
    p.write_text(s2)
    repin(t, "CU-148")


@case("CU-029", "invented encoder text: every context of one real pinned cite names phantom FooBazValidator")
def c31(t):
    phantom = ("The FooBazValidator quux (simple-transfer.ak:10-11) "
               "zotifies blorps.")
    n = [0]

    def fn(j):
        for r in j.get("rows", []):
            if "simple-transfer.ak:10-11" in (r.get("why") or ""):
                r["why"] = phantom
                n[0] += 1

    # Every live context of the anchor cite must go phantom: the keeper
    # row (r32) AND both r27 prefail rows, else the honest context links.
    jedit(R32(t, "CU-029.json"), fn)
    jedit(B27(t, "CU-029.prefail.json"), fn)
    assert n[0] == 3, "anchor contexts: %d" % n[0]


@case("CU-029", "inflated cite: row cite range exceeds file length + cite pins re-pinned")
def c32(t):
    def fn(j):
        hit = [r for r in j["rows"]
               if "simple-transfer.ak:10-11" in r.get("why", "")]
        assert hit, "anchor row missing"
        hit[0]["why"] = hit[0]["why"].replace("simple-transfer.ak:10-11",
                                              "simple-transfer.ak:10-9999")
    jedit(R32(t, "CU-029.json"), fn)
    r = subprocess.run(
        [sys.executable, "-I", "scripts/test/pascard/regen_checker_pins.py",
         "--root", str(t), "--write"],
        capture_output=True, text=True, timeout=300, cwd=str(t))
    assert r.returncode == 0, r.stderr[-500:]


@case("CU-118", "swapped datum shape: row arg datum gains a ninth field, beyond the original arity (datum rule fires first; re-run secondarily mismatches)")
def c33(t):
    # Widen ONLY the row arg's datum (artifact untouched: coverage stays
    # green; the validator projects fields, so the re-run verdict stays
    # accept and the datum-shape rule fires alone). Both datum copies
    # (consumed input + script context) widen together, as in a real tx.
    def fn(j):
        hit = [r for r in j.get("rows", [])
               if r.get("name") == "acc-update-owner-signed-paused"]
        assert hit, "anchor row missing"
        a = hit[0].get("arg") or ""
        assert a.count("Constr 1 [I 0]]") == 2, "anchor datum moved"
        a2 = a.replace("Constr 1 [I 0]]", "Constr 1 [I 0], I 0]")
        import originals_lib as L
        assert L.scriptinfo_datum(a2) == ("datum", (0, 9)), \
            "bite must present shape (0, 9)"
        hit[0]["arg"] = a2
    jedit(R32(t, "CU-118.json"), fn)


def repin_prefail(t, short):
    """Re-pin every prefail json whose artifact lives under a unit dir
    starting with short (same sha rule the checker enforces)."""
    for p in (t / C).glob("r*-batteries/*.prefail.json"):
        j = json.loads(p.read_text())
        art = j.get("artifact") or ""
        if ("/" + short + "-") not in ("/" + art):
            continue
        t_art = t / art
        assert t_art.is_file(), (p, art)
        j["artifact_sha256"] = hashlib_sha256_file(t_art)
        p.write_text(json.dumps(j, indent=1))


def regen_pins(t):
    r = subprocess.run(
        [sys.executable, "-I", "scripts/test/pascard/regen_checker_pins.py",
         "--root", str(t), "--write"],
        capture_output=True, text=True, timeout=300, cwd=str(t))
    assert r.returncode == 0, r.stderr[-500:]


@case("CU-041", "datum half (review r33 B6 n01): record narrowed to 2 fields, rows narrowed, coverage re-pinned — original encoder makes 3")
def n01(t):
    p = pas(t, "CU-041")
    s = p.read_text()
    s2 = s.replace("    owner: PaymentKeyHash;\n", "")
    assert s2 != s and "owner: PaymentKeyHash;" not in s2
    p.write_text(s2)
    pat = re.compile(
        r"Constr 0 \[I 1000, B #[0-9a-f]{56}, (B #[0-9a-f]{56})\]")
    n = [0]

    def fn(j):
        for r in j.get("rows", []):
            a = r.get("arg") or ""
            a2, k = pat.subn(r"Constr 0 [I 1000, \1]", a)
            assert k == 1, (r.get("name"), k)
            r["arg"] = a2
            n[0] += 1

    jedit(B27(t, "CU-041.json"), fn)
    assert n[0] == 4, "rows narrowed: %d" % n[0]
    repin(t, "CU-041")


@case("CU-117", "cite half (review r33 B6 n04): Refund cite moved to the oracle PublishParams lines in header and battery, pins regenerated")
def n04(t):
    sub(pas(t, "CU-117"), "contract.py:92-93", "contract.py:25-26")
    n = [0]

    def fn(j):
        for r in j.get("rows", []):
            w = r.get("why", "")
            if "contract.py:92-93" in w:
                r["why"] = w.replace("contract.py:92-93",
                                     "contract.py:25-26")
                n[0] += 1

    jedit(R32(t, "CU-117.json"), fn)
    assert n[0] >= 1, "Refund why moved"
    repin(t, "CU-117")
    repin_prefail(t, "CU-117")
    regen_pins(t)


@case("CU-136", "cite half (review r33 B6 n04b): every Crowdfunding.hs cite moved to the module header in header and batteries, pins regenerated")
def n04b(t):
    pat = re.compile(
        r"Crowdfunding\.hs:\d+(?:-\d+)?(?:,\s*\d+(?:-\d+)?)*")

    def move_file(p):
        s = p.read_text()
        s2, k = pat.subn("Crowdfunding.hs:1-2", s)
        assert k >= 1, p
        p.write_text(s2)
        return k

    n = move_file(pas(t, "CU-136"))
    for b in (B31(t, "CU-136.json"), R32(t, "CU-136.json"),
              B27(t, "CU-136.prefail.json")):
        if b.is_file():
            n += move_file(b)
    assert n >= 5, "cites moved: %d" % n
    repin(t, "CU-136")
    repin_prefail(t, "CU-136")
    regen_pins(t)


def run_checker(t, focus):
    env = dict(os.environ)
    env["PASCARD_CLI"] = CLI
    # The checker shells to `timeout`; keep the caller's PATH (which has
    # it) rather than a bare system PATH that lacks it (macOS).
    cmd = [sys.executable, "-I",
           str(t / "scripts/test/pascard/check_corpus_records.py"),
           "--root", str(t)]
    if focus:
        cmd += ["--rerun-focus", focus]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=900, env=env)
    fails = [l.strip() for l in r.stdout.splitlines() if l.strip().startswith("- ")]
    first = " // ".join(fails[:3]) if fails else (
        r.stdout.strip().splitlines()[-1] if r.stdout.strip() else "")
    return r.returncode, first


def run_gap(t, only):
    env = dict(os.environ)
    env["PASCARD_BIN"] = CLI
    r = subprocess.run(
        [sys.executable, "-I",
         str(t / "scripts/test/pascard/check_gap_refusal.py"), "--only", only],
        capture_output=True, text=True, timeout=600, env=env)
    return r.returncode, " | ".join(r.stdout.strip().splitlines()[:2])


def main() -> int:
    import argparse
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("main", help="pristine lane worktree root")
    ap.add_argument("out", help="evidence TSV to write")
    ap.add_argument("--cases", default=os.environ.get("CASES", ""))
    args = ap.parse_args()
    global MAIN, OUT, CLI
    MAIN = Path(args.main).resolve()
    OUT = Path(args.out)
    if not (os.environ.get("PASCARD_CLI") or os.environ.get("PASCARD_BIN")):
        CLI = str(MAIN / "_build/default/src/pascard/pascard_main.exe")
    want = [c.strip() for c in args.cases.split(",") if c.strip()] or ["c00"] + sorted(CASES)
    tmp = Path(tempfile.mkdtemp(prefix="l88-bite-",
                                dir=os.environ.get("BITETMP", "/tmp")))
    outs = []
    for n in want:
        t = tmp / n
        if t.exists():
            shutil.rmtree(t)
        t.mkdir(parents=True)
        for d in COPY_DIRS:
            src = MAIN / d
            dst = t / d
            if src.is_dir():
                shutil.copytree(src, dst, ignore=shutil.ignore_patterns("__pycache__"))
            else:
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src, dst)
        desc, fn = ("pristine", None) if n == "c00" else (CASES[n][1], CASES[n][2])
        try:
            if fn:
                fn(t)
        except (AssertionError, FileNotFoundError, StopIteration) as e:
            outs.append((n, desc, "SETUP-FAILED", str(e)[:200], "", 0))
            shutil.rmtree(t, ignore_errors=True)
            continue
        focus = "" if n == "c00" else FOCUS.get(n, "")
        rc, first = run_checker(t, focus)
        extra = ""
        grc = 0
        if n == "c00":
            # CU-133 is a standing RECORDED-GAP unit (CU-136 converted
            # to PARTIAL in r32 B1); the pristine must refuse it.
            grc, gout = run_gap(t, "CU-133")
            extra = "gap-refusal rc=%d %s" % (grc, gout)
        outs.append((n, desc, rc, first[:220], extra, grc))
        shutil.rmtree(t, ignore_errors=True)
    with open(OUT, "w") as out:
        out.write("case\tdescription\tchecker_rc\tfirst_failure\textra\n")
        for n, desc, rc, first, extra, _ in outs:
            out.write("%s\t%s\t%s\t%s\t%s\n" % (n, desc, rc, first, extra))
    ok = True
    for n, desc, rc, first, extra, grc in outs:
        print("%s\t%s\t%s\t%s\t%s" % (n, desc, rc, first[:120], extra))
        if rc == "SETUP-FAILED":
            print("  SETUP FAILED: " + first)
            ok = False
        elif n == "c00":
            if rc != 0 or grc != 0:
                print("  PRISTINE SHOULD PASS (checker + gap-refusal)")
                ok = False
        elif rc == 0:
            print("  SHOULD BITE (checker rc=0)")
            ok = False
    if not ok:
        print("BITE-REGRESSION FAIL")
        return 1
    if "c00" in want:
        print("BITE-REGRESSION PASS: pristine passes, all corruptions bite")
    else:
        print("BITE-REGRESSION PASS (subset %s: all bite)" % ",".join(want))
    return 0


if __name__ == "__main__":
    sys.exit(main())

