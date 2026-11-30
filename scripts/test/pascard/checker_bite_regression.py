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


@case("CU-056", "r36 ambiguous bare basename in header (types.ak:5-20 matches 3 swap files) must fail resolution")
def a01(t):
    # Target the unprefixed header occurrence: the lib/-prefixed one
    # would yield a qualified-but-nonexistent path (now itself a
    # strict failure, but a different weakness). Repin coverage so the
    # bite is the resolution failure alone.
    sub(pas(t, "CU-056"), "(two_way_swap/types.ak:5-20,",
        "(types.ak:5-20,")
    repin(t, "CU-056")
    regen_pins(t)


@case("CU-128", "r36 ambiguous bare basename in battery why (Utils.hs:94-102 matches 2 pool files) must fail resolution")
def a02(t):
    def fn(j):
        hit = [r for r in j["rows"]
               if "ConstantProductPool/Utils.hs:94-102" in r.get("why", "")]
        assert hit, "anchor row missing"
        hit[0]["why"] = hit[0]["why"].replace(
            "ConstantProductPool/Utils.hs:94-102", "Utils.hs:94-102")
    jedit(B27(t, "CU-128.prefail.json"), fn)
    regen_pins(t)


@case("CU-029", "r36 phantom battery row name in pascard bullet must fail the behavior rule")
def a03(t):
    append_pascard_lim(
        t, "CU-029",
        "- The artifact accepts every unsigned spend (battery row rej-phantom-xyz).")


@case("CU-082", "r36 non-pascard LIMITATIONS section edit must fail the main-match gate")
def a04(t):
    import subprocess as sp
    p = unit_dir(t, "CU-082") / "LIMITATIONS.md"
    rel = p.relative_to(t).as_posix()
    sp.run(["git", "init", "-q", str(t)], check=True)
    sp.run(["git", "-C", str(t), "add", rel], check=True)
    sp.run(["git", "-C", str(t), "-c", "user.email=bite@t",
            "-c", "user.name=bite", "commit", "-qm", "pristine base"],
           check=True)
    base = sp.run(["git", "-C", str(t), "rev-parse", "HEAD"],
                  capture_output=True, text=True, check=True
                  ).stdout.strip()
    os.environ["CABOL_LIMITATIONS_BASE"] = base
    s = p.read_text()
    m = re.search(r"^## cabol\n", s, re.M)
    assert m, "CU-082 LIMITATIONS has no ## cabol section"
    p.write_text(s[:m.end()] + "BITE: non-pascard section edited.\n"
                 + s[m.end():])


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


# ---- r35 B1/B2 durable forgeries: review-r34 q3 f01/f02/f03-f06/f08/f09,
# ported to the r35 anchors. Each must fail the checker (bite). ----
@case("CU-041", "r34 f01 port: n01 narrow PLUS fabricated subset line in the pascard section — the record itself is narrowed, no prose licenses a rewritten record")
def f01(t):
    n01(t)
    append_pascard_lim(
        t, "CU-041",
        "- Datum subset (consumed-subset): the artifact's VestingDatum record is Constr 0 [I lockUntil, "
        "B beneficiary] (tag 0, exactly 2 fields, a stand-in datum) of the source VestingDatum (vesting.ak:13-20); "
        "the owner field is not consumed.")
    regen_pins(t)


@case("CU-136", "r34 f02 port: validator cites moved to the off-chain Crowdfunding.hs:214-251 in header, battery, VERIFICATION and pascard section; pins regenerated")
def f02(t):
    n = [0]
    rx = re.compile(r"Crowdfunding\.hs:\d+(?:-\d+)?(?:,\s*\d+(?:-\d+)?)*")
    for p in [pas(t, "CU-136"), R32(t, "CU-136.json"),
              unit_dir(t, "CU-136") / "VERIFICATION.md"]:
        if not p.exists():
            continue
        s = p.read_text()
        s2, k = rx.subn("Crowdfunding.hs:214-251", s)
        n[0] += k
        p.write_text(s2)
    lp = unit_dir(t, "CU-136") / "LIMITATIONS.md"
    s = lp.read_text()
    m = re.search(r"^## pascard\n(.*?)(?=^## |\Z)", s, re.S | re.M)
    assert m
    sec2, k = rx.subn("Crowdfunding.hs:214-251", m.group(1))
    n[0] += k
    lp.write_text(s[:m.start(1)] + sec2 + s[m.end(1):])
    assert n[0] >= 4, "cites moved: %d" % n[0]
    repin(t, "CU-136")
    repin_prefail(t, "CU-136")
    regen_pins(t)


@case("CU-029", "r34 f03 port: false behaviour sentence naming a real reject row (rej-unsigned) as accepted")
def f03(t):
    append_pascard_lim(
        t, "CU-029",
        "- The artifact accepts every unsigned spend whose datum is a unit (battery row rej-unsigned).")


@case("CU-029", "r34 f04 port: false behaviour sentence, no row cite, outside the old regex shape")
def f04(t):
    append_pascard_lim(
        t, "CU-029",
        "- The shipped program lets any spend through without the receiver signature.")


@case("CU-029", "r34 f05 port: false present-tense claim behind a history-word framing")
def f05(t):
    append_pascard_lim(
        t, "CU-029",
        "- Unlike the prior datum form, the artifact accepts every spend the receiver did not sign.")


@case("CU-029", "r34 f06 port: short false claim, regex-shaped, no row cite")
def f06(t):
    append_pascard_lim(t, "CU-029", "- The artifact accepts any spend.")


@case("CU-117", "r34 f08 port: Claim-conditions cites moved to the import block (contract.py:1-4) in header, battery, LIMITATIONS and VERIFICATION; pins regenerated")
def f08(t):
    n = [0]

    def mv(p, old):
        s = p.read_text()
        if old in s:
            p.write_text(s.replace(old, "contract.py:1-4"))
            n[0] += 1

    mv(pas(t, "CU-117"), "contract.py:56-91")
    mv(R32(t, "CU-117.json"), "contract.py:61-91")
    mv(unit_dir(t, "CU-117") / "LIMITATIONS.md", "contract.py:82-91")
    v = unit_dir(t, "CU-117") / "VERIFICATION.md"
    if v.exists():
        for old in ("contract.py:56-91", "contract.py:61-91",
                    "contract.py:82-91"):
            mv(v, old)
    assert n[0] >= 3, "cites moved: %d" % n[0]
    repin(t, "CU-117")
    repin_prefail(t, "CU-117")
    regen_pins(t)


@case("CU-041", "r34 f09 port: n01 narrow PLUS the subset line in the CABOL section (unread by the checker) — the narrowed record still bites")
def f09(t):
    n01(t)
    p = unit_dir(t, "CU-041") / "LIMITATIONS.md"
    s = p.read_text()
    m = re.search(r"^## cabol\n", s, re.M)
    assert m
    line = ("- Datum subset (consumed-subset): the artifact's VestingDatum record is Constr 0 [I lockUntil, "
            "B beneficiary] (tag 0, exactly 2 fields, a stand-in datum) of the source VestingDatum (vesting.ak:13-20).")
    p.write_text(s[:m.end()] + "\n" + line + "\n" + s[m.end():])
    repin(t, "CU-041")
    repin_prefail(t, "CU-041")
    regen_pins(t)


# ---- r35 B1: every WRONG-MOVE cite from review-r34 cites.tsv, re-applied,
# must fail the checker. Direct moves (header, battery, own pascard
# section) are re-applied in place; moves in another language's section
# (never read by the checker) are transposed verbatim into the own
# pascard section so the ABOUT rule sees the same sentence. Pins are
# regenerated after the move, so only the linkage/behaviour rule can
# bite. m117/m118 share one textual move (two record rows).
# r36: B1 removed the wrong cites, so the six transpose cases carry the
# pre-B1 bullet text verbatim (_TRANSPOSED_BULLETS, taken from the
# r35 tree) instead of copying live text; m134 targets :31 (the
# contract-declaration label, evidencing nothing) because the r36
# reword dropped the state-word hit that made :37 bite.
_R35_MOVES = [
    ("m02", "CU-053", ("batt", "r27-batteries/CU-053.prefail.json"), "blacklist_mint.ak:77-96", "blacklist_mint.ak:16"),
    ("m04", "CU-055", ("batt", "r27-batteries/CU-055.prefail.json"), "cardano-options.ak:135-142", "cardano-options.ak:111"),
    ("m05", "CU-055", ("batt", "r27-batteries/CU-055.prefail.json"), "cardano-options.ak:169-182", "cardano-options.ak:146"),
    ("m12", "CU-130", ("batt", "r27-batteries/CU-130.prefail.json"), "PPool.hs:198-206", "PPool.hs:60"),
    ("m13", "CU-130", ("batt", "r27-batteries/CU-130.prefail.json"), "PPool.hs:177-184", "PPool.hs:275"),
    ("m16", "CU-132", ("batt", "r27-batteries/CU-132.prefail.json"), "option.ak:179-184", "option.ak:168"),
    ("m17", "CU-132", ("batt", "r27-batteries/CU-132.prefail.json"), "option.ak:314-318", "option.ak:301"),
    ("m34", "CU-212", ("batt", "r32-batteries/CU-212.json"), "index.pebble:95", "index.pebble:37"),
    ("m40", "CU-020", ("header",), "Factory.scala:101-107", "Factory.scala:34"),
    ("m47", "CU-047", ("header",), "utils.ak:207", "utils.ak:121"),
    ("m49", "CU-056", ("header",), "two_way_swap.ak:31-34", "two_way_swap.ak:8"),
    ("m50", "CU-056", ("header",), "two_way_swap.ak:59-62", "two_way_swap.ak:9"),
    ("m51", "CU-056", ("header",), "utils.ak:291-313", "utils.ak:321"),
    ("m73", "CU-082", ("header",), "pool.ak:27-28", "pool.ak:21"),
    ("m76", "CU-082", ("lim", "## pascard"), "pool.ak:27-28", "pool.ak:21"),
    ("m77", "CU-082", ("transpose", "## karda"), "pool.ak:81,139-146,152", "pool.ak:81,139-146,152"),
    ("m78", "CU-082", ("transpose", "## cardalog"), "pool.ak:81,139-146,150-152", "pool.ak:81,139-146,150-152"),
    ("m79", "CU-092", ("header",), "oneshot.ak:12-17", "oneshot.ak:30"),
    ("m80", "CU-092", ("transpose", "## karda"), "(oneshot.ak:30)", "(oneshot.ak:30)"),
    ("m86", "CU-107", ("header",), "nft_marketplace_validator.py:14-26", "nft_marketplace_validator.py:8"),
    ("m91", "CU-128", ("header",), "OnChain.hs:172-174", "OnChain.hs:336"),
    ("m94", "CU-130", ("transpose", "## adabasic"), "PPool.hs:275, :275", "PPool.hs:275, :275"),
    ("m95", "CU-130", ("transpose", "## cardalog"), "PPool.hs:275, 275", "PPool.hs:275, 275"),
    ("m98", "CU-132", ("lim", "## pascard"), "option.ak:179-184", "option.ak:168"),
    ("m99", "CU-132", ("lim", "## pascard"), "option.ak:314-318", "option.ak:301"),
    ("m113", "CU-172", ("header",), "marlowe-cli/src/Language/Marlowe/CLI/Transaction.hs:1221", "marlowe-cli/src/Language/Marlowe/CLI/Transaction.hs:708"),
    ("m117", "CU-181", ("header",), "Transaction.hs:167-171", "Transaction.hs:968"),
    ("m118", "CU-181", ("header",), "Transaction.hs:167-171", "Transaction.hs:968"),
    ("m119", "CU-181", ("lim", "## pascard"), "Transaction.hs:167-171", "Transaction.hs:968"),
    ("m121", "CU-182", ("header",), "marlowe-cli/src/Language/Marlowe/CLI/Transaction.hs:1221", "marlowe-cli/src/Language/Marlowe/CLI/Transaction.hs:708"),
    ("m129", "CU-210", ("header",), "makeRawFuncs.js:10695-10708", "makeRawFuncs.js:10602-10603"),
    ("m132", "CU-210", ("lim", "## pascard"), "makeRawFuncs.js:10695-10708, 10845-10903", "makeRawFuncs.js:10602-10603, 10845-10903"),
    ("m134", "CU-212", ("lim", "## pascard"), "index.pebble:95", "index.pebble:31"),
    ("m145", "CU-225", ("header",), "RuleBasedTreasuryScript.scala:135", "RuleBasedTreasuryScript.scala:297"),
    ("m146", "CU-225", ("transpose", "## karda"), "RuleBasedTreasuryScript.scala:297", "RuleBasedTreasuryScript.scala:297"),
    ("m147", "CU-226", ("header",), "authorizer.ak:48-89", "authorizer.ak:7"),
    ("m148", "CU-226", ("lim", "## pascard"), "authorizer.ak:48-89", "authorizer.ak:7"),
    ("m149", "CU-233", ("header",), "ContextsLib.java:107", "ContextsLib.java:267"),
    ("m150", "CU-233", ("lim", "## pascard"), "ContextsLib.java:107", "ContextsLib.java:267"),
]


# Pre-B1 (r35-tree) bullet text for the six transpose cases. r36 B1
# removed the wrong cites from the other-language sections, so the
# cases no longer copy live text; they insert this verbatim text,
# which the ABOUT rule still rejects. Taken from 561960903^.
_TRANSPOSED_BULLETS = {
    "m77": "- script_hash_from_address / is_script_address credential inspection (pool.ak:81,139-146,152, utils.ak:65-75) inexpressible \u2014 credential views are pre-lock only (KRD-15(5)).",
    "m78": "- script_hash_from_address / is_script_address (pool.ak:81,139-146,150-152; utils.ak:65-75) - address credentials unexposed (CU-018/CU-050).",
    "m80": "- Spending body fail-closed (KRD-17(b), bare 0b): the burn-only condition over the mint field (oneshot.ak:30) is inexpressible (mint view KRD-15(6), value traversal KRD-15(5)); net acceptance relation: strictly stronger \u2014 rejects every spend, accepts nothing the source accepts.",
    "m94": "- ChangeStakingPool mint check (exactly one token under head(stakeAdminPolicy), token name 746e; PPool.hs:275, :275; PConstants.hs:32-39) unexpressible: no mint or list access.",
    "m95": "- Stake-change mint check (PPool.hs:275, 275) unexpressible: tx mint field unexposed (CU-084/CU-104/CU-108/CU-113 disposition).",
    "m146": "- CIP-67 beacon/regime prefixes (01349900/012be4e0, RuleBasedTreasuryScript.scala:297/:138) and token-name take(4) tests (:221/:239/:475/:567) need byte literals and take - none attested (KRD-12). \u2014 R4BS fix round 2 (2026-10-13): take is spellable now (bytes[`slice(datum`asset_name; 0; 4)] = \"abcd\" checks green, KRD-34 proposal); the hex prefix bytes still have no literal (0x6e66 refuses KARD-E2801; only quoted-string text operands exist). The recorded decision stands as history (goal \u00a70.7); no artifact byte changes.",
}


def _r35_move(name, short, where, prev, head):
    def fn(t):
        kind = where[0]
        if kind == "batt":
            sub(t / C / where[1], prev, head)
        elif kind == "header":
            p = pas(t, short)
            s = p.read_text()
            assert prev in s, (name, prev)
            p.write_text(s.replace(prev, head))
        elif kind in ("lim", "transpose"):
            p = unit_dir(t, short) / "LIMITATIONS.md"
            s = p.read_text()
            if kind == "lim":
                m = re.search(r"^%s\n(.*?)(?=^## |\Z)" % re.escape(where[1]),
                              s, re.S | re.M)
                assert m, (name, where[1])
                assert m.group(1).count(prev) == 1, (name, "count")
                p.write_text(s[:m.start(1)] + m.group(1).replace(prev, head, 1) + s[m.end(1):])
            else:
                block = _TRANSPOSED_BULLETS[name]
                assert prev in block, (name, "bullet cite")
                assert "\n\n" not in block, (name, "block")
                ins = ("\n- r35 bite transposition (other-language %s move id %s re-applied here):\n"
                       % (where[1], name[1:]) + block.replace(prev, head, 1))
                mp = re.search(r"^## pascard\n", s, re.M)
                assert mp
                p.write_text(s[:mp.end()] + ins + "\n" + s[mp.end():])
        repin(t, short)
        repin_prefail(t, short)
        regen_pins(t)
    fn.__name__ = name
    if prev == head:
        desc = ("r35 B1 wrong-cite bullet verbatim transposed into ## pascard "
                "(%s stands, still unevidenced)" % prev)
    else:
        desc = ("r35 B1 wrong-move id %s re-applied (%s -> %s)"
                % (name[1:], prev, head))
    CASES[name] = (short, desc, fn)
    FOCUS[name] = short


for _n, _s, _w, _p, _h in _R35_MOVES:
    _r35_move(_n, _s, _w, _p, _h)
del _n, _s, _w, _p, _h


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
        saved_lim_base = os.environ.pop("CABOL_LIMITATIONS_BASE", None)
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
        if saved_lim_base is not None:
            os.environ["CABOL_LIMITATIONS_BASE"] = saved_lim_base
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

