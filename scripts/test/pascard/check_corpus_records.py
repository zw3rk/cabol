#!/usr/bin/env python3
"""PasCard corpus record checker (lane 88 r30, closing review r29 REVISE).

Corpus records failed review twice by hand-maintained text; this script
makes them MECHANICALLY CHECKED. It verifies, for EVERY PasCard corpus
unit under examples/corpus-idiomatic/cardano-2026-08-29/:

  1. The .pascard header source-sha256 / source-commit are well-formed
     (64 / 40 lowercase hex) and EQUAL to the unit's SOURCE.md
     (Source sha256 / Pinned commit). Values are copied from SOURCE.md
     mechanically, never by hand.
  2. EVERY battery JSON's oracle.commit is well-formed (40 hex) and EQUAL
     to the unit's SOURCE.md pinned commit — main and .prefail batteries
     alike. A fetch failure never verifies: FAITHFUL/PARTIAL batteries
     must record fetched_blob_sha256, equal to the SOURCE.md sha256,
     proving the battery was built from the original fetched at the
     pinned commit.
  3. Units classed RECORDED-GAP contain none of the fail-open phrases
     ("the artifact accepts" / "fails open" / "accepts exactly") in the
     .pascard header or LIMITATIONS.md, and their battery is a refusal
     battery: expect_compiles false, no rows, and a committed log showing
     parse exit 0 with check/compile (default and -O1) refused and no
     artifact written (RESULT: CLAIM-VERIFIED RECORDED-GAP).
  4. Every main battery's claim EQUALS the live class (coverage.jsonl
     r27_class), and its committed .log re-states the same oracle and
     ends in RESULT: CLAIM-VERIFIED <claim> (main) or
     RESULT: CLAIM-NOT-VERIFIED (prefail probes of retired forms).
     Batteries marked superseded_by (retired-form history whose live
     battery carries the claim) need only a well-formed oracle commit.
  5. The ledger row class EQUALS the live class; gap rows carry
     0/0/0 tallies; FAITHFUL rows carry >=1 accept and >=1 reject;
     PARTIAL rows carry >=1 tested row; every battery pointer exists.
  6. The originals-cache rule: the sha-verified cache of fetched
     originals must exist (refuses to run without it); every pinned
     cite resolves to the cached file, whose sha256 matches the pin,
     whose cited line range exists and itself contains a
     code-shaped encoder/constructor token the citing context names
     (r34 B6: the +-5 window and the plain-word tier are gone); every
     keeper-battery accept row's spending datum has EXACTLY the
     original type's field count, unless a dual disclosure line both
     licenses the narrower shape and cites the decided subset rule
     (consumed-subset / review r31 B2(a)). Units whose original is
     gone at pin (fetch-failures.json, oracle-note precedent) and
     expect=reject rows (negative probes) are exempt.
  7. The behaviour-cite rule (r34 B3): every behavioural
     accepts/rejects sentence about the shipped artifact in a keeper
     unit's record (header, LIMITATIONS.md pascard section,
     VERIFICATION.md) must cite at least one row of the unit's live
     battery by row name in the same paragraph; gap units carry no
     rows, so any present-tense artifact-accept sentence there fails
     under rule 3 instead.

The live class store is coverage.jsonl [r27_class] (the r27 ledger
narrative froze at 6/13/136; conversions update both the coverage row
and the ledger row). Exit 0 prints the live split; exit 1 lists every
failure. Usage: check_corpus_records.py [--root TREE].

Bite test: scripts/test/pascard/checker_bite_regression.py replays the
review r31 Q2 30-case corruption battery (c01-c30) on scratch overlays
and asserts this checker fails every case (c16 via the gap-refusal
gate) while the pristine overlay passes; evidence lands in
scripts/test/pascard/checker_bite_evidence.tsv. Run it with
make test-pascard-checker-bite.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

REPO = Path(__file__).resolve().parents[3]
# Unit records (.pascard header, SOURCE.md, LIMITATIONS.md) live here ...
UNITS = Path("examples/corpus-idiomatic/cardano-2026-08-29")
# ... while the ledger, coverage, and batteries live here.
CORPUS = Path("corpus-idiomatic/cardano-2026-08-29")
BATTERY_DIRS = ("r27-batteries", "r28-batteries", "r30-batteries",
                "r31-batteries", "r32-batteries", "r37-batteries")

HEX64 = re.compile(r"\A[0-9a-f]{64}\Z")
HEX40 = re.compile(r"\A[0-9a-f]{40}\Z")
CLASSES = ("FAITHFUL", "PARTIAL", "RECORDED-GAP")

# A RECORDED-GAP unit ships no artifact, so its PasCard record (the
# .pascard header and the ## pascard LIMITATIONS section; other
# languages' sections belong to their lanes) must carry no present-tense
# claim that an artifact accepts (review r29 B3(b), r31 N1 c11-c14).
# CLAIM fires on the order's phrases plus the reviewer's listed variants
# ("artifact accepts" without "the", "artifact's acceptance set",
# "the compiled program admits", "lets every spend through"); the
# hyphenated "fail-open" record vocabulary ("documented fail-open (PAS-19(c))",
# "fail-open proof", past-tense history) is NOT a claim about a shipped
# artifact and does not fire. "Admit" fires with the artifact (or the
# program/unit standing for it) as the subject ("the artifact admits",
# "the compiled program admits", "artifact's admission",
# "admitted by the artifact"): the r31 audit found every other "admit"
# in a gap record describes the source rule or a hypothetical branch
# (CU-141:9, CU-203:4, CU-157:71...), so a broader "admit" would false-
# positive; these forms close the unambiguous hole with zero clean-tree
# hits (verified 2026-11-25). VACUOUS exempts statements true of a
# refusal ("accepts nothing", ...). HISTORY exempts text marked as the
# retired form or written past-tense (the CU-208 rewrite model: mark the
# old text "(retired form)" or delete it); r32 drops the "would"
# exemption (review r31 N1 c14: a counterfactual modal must not rescue
# a present-tense acceptance claim — reword the sentence instead).
GAP_CLAIM = re.compile(
    r"(the\s+artifact\s+accepts"
    r"|artifact'?s?\s+accepts"
    r"|artifact'?s?\s+acceptance"
    r"|the\s+artifact\s+admit"
    r"|artifact'?s?\s+admission"
    r"|admitted\s+by\s+the\s+artifact"
    r"|(artifact|compiled program|the program|this unit)\s+admits?\b"
    r"|lets?\s+every\b.{0,30}through"
    r"|fails?\s+open"
    r"|accepts\s+exactly"
    # r34 B3: the r33 review showed the rule missing "accepting any
    # datum" (CU-025:77) and "it accepts every ..." (CU-016:39)
    # present-tense claims. The wider bare-accept / guard-free /
    # fail-open posture vocabulary stays the campaign's recorded
    # PAS-19(c) convention (controller-owned); these two additions
    # cover the review-named misses.
    r"|accepting\s+any\b"
    r"|\bit\s+accepts\s+every\b)",
    re.IGNORECASE)
GAP_VACUOUS = re.compile(
    r"(accepts\s+nothing|accepts\s+no\s+\w+|nothing\s+the\s+artifact\s+accepts)",
    re.IGNORECASE)
GAP_HISTORY = re.compile(
    r"(retired|superseded|pre-conversion|no\s+artifact|ships\s+no"
    r"|former\s+|prior\s+|\bwas\b|\bwast\b|\bwere\b|\bhad\b)",
    re.IGNORECASE)

# Units whose source arm unconditionally fails (no accept row can exist);
# filled from batteries carrying vacuous_source:true (the run_battery.py
# escape hatch, requiring "unconditional" in reason+disclosure).
VACUOUS_UNITS: set[str] = set()
# Units whose original accepts nothing on the battery rows (B3 honest
# recount, e.g. CU-232); filled from batteries carrying
# original_accepts_nothing:true with a disclosure saying so.
ORIGINAL_NOTHING_UNITS: set[str] = set()

# Lane 88 r32 missing-feature rule: every "no X / X inexpressible"
# claim in a gap record must name a capability tag [CAP:TAG], and the
# checker compiles the tag's probe and FAILS if the probe compiles
# (the claim would be false). Probes live in
# test/pascard/capability_probes/ and are verified to refuse; if the
# surface ever gains the capability, the probe compiles and this rule
# forces the records to be rewritten.
CAPABILITY_PROBES = {
    "ARITH": "cap-arith.pascard",
    "DATUM-NESTED": "cap-datum-nested.pascard",
    "DATUM-LIST": "cap-datum-list.pascard",
    "DATUM-BARE": "cap-datum-bare.pascard",
    "DATUM-ABSENT": "cap-datum-absent.pascard",
    "HASH-BLAKE": "cap-hash-blake.pascard",
    "CONCAT": "cap-concat.pascard",
    "VALUE-SUM": "cap-value-sum.pascard",
    "OUTPUT-SCAN": "cap-output-scan.pascard",
    "MINT": "cap-mint.pascard",
    "LOOPS": "cap-loops.pascard",
    "INPUT-ENUM": "cap-input-enum.pascard",
    "SECP": "cap-secp.pascard",
    "REF-INPUT": "cap-ref-input.pascard",
}
# A line states a capability claim when it denies/limits surface
# expressiveness: an explicit inexpressible-family word, or a
# no/has-no/lacks/absence denial mentioning a capability stem. True
# boundary remarks (PAS-07 reject channel, test forms, off-chain and
# tooling scope, non-fabrication policy) are not capability claims.
_CAP_STEMS = ("inexpressib", "unspellable", "not spellable", "cannot be spelled",
              "equal", "disjunct", "payload", "param", "bound", "posix",
              "purpose", "cast", "arithmetic", "value", "output", "datum",
              "hash", "blake", "sha3", "keccak", "concat", "mint", "token",
              "loop", "aggregat", "input", "secp", "reference", "upper",
              "lower", "second-precision")
_CAP_NON_CLAIM = re.compile(
    r"PAS-07|test form|off-chain|tooling|plumbing|not translated|fabricat|invent",
    re.IGNORECASE)
# Shipped features: a claim denying any of these is always false (no tag
# can rescue it; the sentence must be corrected or retired).
_CAP_SHIPPED_DENY = [
    r"no if/then/else", r"no disjunction", r"\bno or\b.{0,20}surface",
    r"no (validator|script)[- ]parameter (construct|form|spelling)",
    r"no constructor[- ]payload",
    r"upper-bound.{0,50}inexpressib|inexpressib.{0,50}upper-bound",
    r"no equality\b",
    r"only lower-bound .* evidenced",
    r"no upper-bound (view|endpoint|spelling)",
    r"no PosixTime",
    r"no (general )?equality (operator|predicate)",
    r"(voting|certifying|rewarding|minting|proposing) purpose (unavailable|inexpressible|has no)",
    r"no SpendingScript cast",
    r"no (before|negation|after) spelling",
]


def _cap_cli():
    import os
    import shutil
    env = os.environ.get("PASCARD_CLI", "")
    if env:
        return env
    exe = REPO / "_build/default/src/pascard/pascard_main.exe"
    if exe.exists():
        return str(exe)
    found = shutil.which("pascard")
    return found or "pascard"


_CAP_TAG_RX = re.compile(r"\[CAP:([A-Za-z\-]+)\]")
_CAP_DENY_RX = re.compile("|".join(_CAP_SHIPPED_DENY), re.IGNORECASE)
_CAP_DENY_PREFIX_RX = re.compile(
    r"\b(no|has no|lacks|absence of|absent from)\b", re.IGNORECASE)
_CAP_EXPLICIT_RX = re.compile(
    r"inexpressib|unspellable|not spellable|cannot be spelled",
    re.IGNORECASE)


def classify_capability_line(s):
    """Classify one gap-record line. Returns (kind, tags) where kind is
    "deny" (false shipped-feature denial), "claim" (capability claim
    needing tags), or None (not a claim)."""
    if not s or GAP_HISTORY.search(s):
        return None, []
    if "neginf" not in s.lower() and _CAP_DENY_RX.search(s):
        return "deny", []
    sl = s.lower()
    if _CAP_NON_CLAIM.search(s):
        return None, []
    if not explicit_claim(s):
        if not (_CAP_DENY_PREFIX_RX.search(s)
                and any(stem in sl for stem in _CAP_STEMS)):
            return None, []
    return "claim", _CAP_TAG_RX.findall(s)


def explicit_claim(s):
    return bool(_CAP_EXPLICIT_RX.search(s))


def self_test_capabilities():
    """Focused self-test for the missing-feature rule: every probe must
    refuse, and the line classifier must sort known sentences."""
    import subprocess
    bad = []
    cli = _cap_cli()
    for tag, probe in sorted(CAPABILITY_PROBES.items()):
        p = subprocess.run(["timeout", "60", cli, "check",
                            str(REPO / "test/pascard/capability_probes" / probe)],
                           capture_output=True, text=True, timeout=90)
        if p.returncode == 0:
            bad.append("probe %s (%s) compiles" % (tag, probe))
    cases = [
        ("- (t0In, amountIn) have no constructor-payload binding form",
         "deny", []),
        ("- X inexpressible - no output scan or counting", "claim", []),
        ("- X inexpressible - no output scan [CAP:OUTPUT-SCAN]",
         "claim", ["OUTPUT-SCAN"]),
        ("- (retired form) X inexpressible - no output scan", None, []),
        ("- Start spends (no reject statement on this surface; branch kept",
         None, []),
        ("- test blocks not carried: no test form exists", None, []),
        ("- off-chain AuctionFactory classes not carried", None, []),
        ("- datum stays unread, exactly like the source", None, []),
    ]
    for text, want_kind, want_tags in cases:
        kind, tags = classify_capability_line(text)
        if kind != want_kind or tags != want_tags:
            bad.append("classify %r -> (%r, %r), want (%r, %r)"
                       % (text, kind, tags, want_kind, want_tags))
    return bad


def check_capability_tags(units, live, root):
    import subprocess
    tag_rx = _CAP_TAG_RX
    cli = _cap_cli()
    probe_cache = {}
    unrunnable: list[str] = []

    def probe_refuses(tag):
        if tag not in probe_cache:
            probe = root / "test/pascard/capability_probes" / CAPABILITY_PROBES[tag]
            try:
                p = subprocess.run(["timeout", "60", cli, "check", str(probe)],
                                   capture_output=True, text=True, timeout=90)
            except (OSError, subprocess.TimeoutExpired):
                p = None
            if p is None:
                unrunnable.append(tag)
                probe_cache[tag] = True
            else:
                probe_cache[tag] = p.returncode != 0
        return probe_cache[tag]

    explicit_rx = re.compile(
        r"inexpressib|unspellable|not spellable|cannot be spelled",
        re.IGNORECASE)
    for unit in sorted(u for u in units if live.get(u) == "RECORDED-GAP"):
        art = "examples/corpus-idiomatic/cardano-2026-08-29/%s/%s.pascard" % (unit, unit)
        try:
            header_lines = open(root / art).read().splitlines()
        except OSError:
            continue
        lim = root / "examples/corpus-idiomatic/cardano-2026-08-29" / unit / "LIMITATIONS.md"
        try:
            sec = lim.read_text().split("## pascard\n", 1)[1].split("\n## ", 1)[0]
        except (OSError, IndexError):
            sec = ""
        # The shipped-feature denylist applies to the whole gap record
        # (header + pascard section): those sentences are always false.
        for ln in header_lines + sec.splitlines():
            kind, _ = classify_capability_line(ln.strip())
            if kind == "deny":
                fail("%s: false shipped-feature denial %r" % (unit, ln.strip()[:120]))
        # The tag rule applies to LIMITATIONS pascard-section bullets
        # that state an explicit capability claim.
        for ln in sec.splitlines():
            s = ln.strip()
            if not s.startswith("- "):
                continue
            kind, tags = classify_capability_line(s)
            if kind != "claim":
                continue
            if not tags:
                fail("%s: capability claim names no [CAP:TAG] %r" % (unit, s[:120]))
                continue
            for tag in tags:
                if tag not in CAPABILITY_PROBES:
                    fail("%s: unknown capability tag [CAP:%s]" % (unit, tag))
                elif not probe_refuses(tag):
                    fail("%s: false capability claim [CAP:%s] (probe compiles) %r"
                         % (unit, tag, s[:100]))
    for tag in unrunnable:
        fail("capability probe %s could not run (no verdict; failing closed)"
             % tag)


def pascard_section(lim_text: str) -> str:
    m = re.search(r"^## pascard\n(.*?)(?=^## |\Z)", lim_text, re.S | re.M)
    return m.group(1) if m else ""

FAILURES: list[str] = []


def fail(msg: str) -> None:
    FAILURES.append(msg)


def read(p: Path) -> str:
    return p.read_text(encoding="utf-8")


def header_of(pascard: Path) -> str:
    text = read(pascard)
    i = text.find("*)")
    return text[:i] if i >= 0 else text


def parse_source_md(unit_dir: Path) -> tuple[str, str]:
    s = read(unit_dir / "SOURCE.md")
    m_sha = re.search(r"Source sha256:\*\*\s*([0-9a-f]+)", s)
    m_com = re.search(r"Pinned commit:\*\*\s*([0-9a-f]+)", s)
    sha = m_sha.group(1) if m_sha else ""
    com = m_com.group(1) if m_com else ""
    if not HEX64.match(sha):
        fail("%s: SOURCE.md sha malformed %r" % (unit_dir.name, sha))
    if not HEX40.match(com):
        fail("%s: SOURCE.md commit malformed %r" % (unit_dir.name, com))
    return sha, com


def check_unit(unit_dir: Path, live_class: str, root: Path) -> tuple[str, str]:
    name = unit_dir.name
    short = name.split("-")[0] + "-" + name.split("-")[1]
    files = list(unit_dir.glob("*.pascard"))
    if len(files) != 1:
        fail("%s: want exactly one .pascard, found %d" % (name, len(files)))
        return "", ""
    header = header_of(files[0])
    m_sha = re.search(r"source-sha256:\s*([0-9a-fA-F]+)", header)
    m_com = re.search(r"source-commit:\s*([0-9a-fA-F]+)", header)
    sha, com = parse_source_md(unit_dir)
    if not m_sha:
        fail("%s: header has no source-sha256" % name)
    elif m_sha.group(1) != sha:
        fail("%s: header sha %r != SOURCE.md %r" % (name, m_sha.group(1), sha))
    if not m_com:
        fail("%s: header has no source-commit" % name)
    elif m_com.group(1) != com:
        fail("%s: header commit %r != SOURCE.md %r" % (name, m_com.group(1), com))
    if live_class == "RECORDED-GAP":
        lim_path = unit_dir / "LIMITATIONS.md"
        texts = [(files[0].name, header)]
        if lim_path.exists():
            texts.append(("LIMITATIONS.md ## pascard",
                          pascard_section(read(lim_path))))
        for rel, text in texts:
            lines = text.splitlines()
            for i, line in enumerate(lines, 1):
                prev = lines[i - 2] if i >= 2 else ""
                joined = prev + " " + line
                if (GAP_CLAIM.search(line)
                        and not GAP_VACUOUS.search(joined)
                        and not GAP_HISTORY.search(joined)):
                    fail("%s: %s:%d carries a present-tense artifact-accept "
                         "claim: %r" % (name, rel, i, line.strip()[:120]))
    return sha, com


def check_battery(batt_path: Path, units: dict[str, tuple[str, str, str]],
                  live: dict[str, str], root: Path) -> None:
    try:
        batt = json.loads(read(batt_path))
    except json.JSONDecodeError as e:
        fail("%s: not valid JSON: %s" % (batt_path.name, e))
        return
    unit = batt.get("unit", "")
    if unit not in units:
        fail("%s: unit %r matches no corpus dir" % (batt_path.name, unit))
        return
    if batt.get("superseded_by"):
        # Retired-form history (e.g. an r27 battery of a unit since
        # converted to RECORDED-GAP): the live battery carries the claim.
        # The oracle commit must still be well-formed; nothing else binds.
        ocom = (batt.get("oracle") or {}).get("commit", "")
        if not HEX40.match(ocom or ""):
            fail("%s: superseded battery oracle commit malformed %r"
                 % (batt_path.name, ocom))
        return
    sha, com, _corpus_row = units[unit]
    oracle = batt.get("oracle") or {}
    ocom = oracle.get("commit", "")
    if not HEX40.match(ocom or ""):
        fail("%s: oracle commit malformed %r" % (batt_path.name, ocom))
    elif ocom != com:
        fail("%s: oracle commit %r != SOURCE.md %r" % (batt_path.name, ocom, com))
    blob = oracle.get("fetched_blob_sha256", "")
    if blob and blob != sha:
        fail("%s: fetched_blob_sha256 %r != SOURCE.md %r"
             % (batt_path.name, blob, sha))
    claim = batt.get("claim", "")
    if claim not in CLASSES:
        fail("%s: bad claim %r" % (batt_path.name, claim))
        return
    is_prefail = batt_path.name.endswith(".prefail.json")
    if not is_prefail and claim != live.get(unit, ""):
        fail("%s: claim %s != live class %s" % (batt_path.name, claim, live.get(unit, "")))
    if is_prefail and "PROBE" not in (batt.get("reason", "") or ""):
        fail("%s: prefail reason must mark the probe" % batt_path.name)
    if claim in ("FAITHFUL", "PARTIAL") and not is_prefail and not blob:
        fail("%s: %s battery records no fetched_blob_sha256" % (batt_path.name, claim))
    if claim in ("FAITHFUL", "PARTIAL") and not is_prefail:
        rows = batt.get("rows") or []
        if not rows:
            fail("%s: %s battery has no rows" % (batt_path.name, claim))
        expects = {r.get("expect") for r in rows}
        if claim == "FAITHFUL" and not ({"accept", "reject"} <= expects):
            if batt.get("vacuous_source") is True and expects == {"reject"} \
                    and "unconditional" in ((batt.get("reason") or "")
                                            + (batt.get("disclosure") or "")).lower():
                VACUOUS_UNITS.add(unit)
            else:
                fail("%s: FAITHFUL battery needs accept and reject rows "
                     "(or vacuous_source with an unconditional arm)" % batt_path.name)
        elif claim == "FAITHFUL" and batt.get("vacuous_source") is True:
            fail("%s: vacuous_source set but accept rows present" % batt_path.name)
        if claim == "PARTIAL" and not batt.get("disclosure"):
            fail("%s: PARTIAL battery needs a disclosure pointer" % batt_path.name)
        for r in rows:
            # review r31 N1 c28: expect names the ARTIFACT's verdict, so it
            # must equal the recorded artifact verdict; flipping expect
            # (and the log/ledger tallies) consistently is still caught.
            if r.get("artifact_verdict") and r.get("expect") != r.get("artifact_verdict"):
                fail("%s: row %s expect=%s != recorded artifact_verdict=%s"
                     % (batt_path.name, r.get("name", "?"), r.get("expect"),
                        r.get("artifact_verdict")))
    if batt.get("original_accepts_nothing") is True \
            and "accepts nothing" in (batt.get("disclosure") or "").lower():
        # lane 88 r32 B3: the original accepts nothing on the battery
        # rows (e.g. CU-232); the FAITHFUL claim rests on all-reject
        # agreement. Registered independent of the expects shape: the
        # battery may still carry artifact-accept rows the original
        # rejects (disclosed diffs).
        ORIGINAL_NOTHING_UNITS.add(unit)
    if claim == "RECORDED-GAP" and not is_prefail:
        if batt.get("expect_compiles", True):
            fail("%s: gap battery must set expect_compiles false" % batt_path.name)
        if batt.get("rows"):
            fail("%s: gap battery must have no rows" % batt_path.name)
        if not batt.get("refusal_re"):
            fail("%s: gap battery needs refusal_re" % batt_path.name)
    log_path = batt_path.with_suffix(".log")
    if not log_path.exists():
        fail("%s: missing committed log %s" % (batt_path.name, log_path.name))
        return
    log = read(log_path)
    if '"commit":"%s"' % ocom not in log.replace(" ", ""):
        fail("%s: log does not re-state oracle commit %s" % (batt_path.name, ocom))
    if is_prefail:
        if "RESULT: CLAIM-NOT-VERIFIED" not in log:
            fail("%s: prefail log lacks CLAIM-NOT-VERIFIED" % batt_path.name)
    else:
        if "RESULT: CLAIM-VERIFIED %s" % claim not in log:
            fail("%s: log lacks CLAIM-VERIFIED %s" % (batt_path.name, claim))
        if claim == "RECORDED-GAP" and (
                "compile default exit=1" not in log or "compile -O1 exit=1" not in log):
            fail("%s: gap log lacks refused compiles at both levels" % batt_path.name)
    check_log_body(batt_path, batt, log, is_prefail)
    if is_prefail:
        # review r31 N1 c20: a NOT-VERIFIED proof must exhibit its
        # mismatch; turning every MISMATCH row into a match fails.
        if not any(ln.startswith("row ") and "MISMATCH" in ln
                   for ln in log.splitlines()):
            fail("%s: prefail log shows no MISMATCH row" % batt_path.name)
        # review r31 N1 c21: the prefail artifact file is pinned; the
        # proof was recorded against that exact program, so repointing
        # the artifact (or editing its content) fails until a human
        # re-runs regen_checker_pins.py.
        pin = batt.get("artifact_sha256", "")
        art = root / (batt.get("artifact") or "")
        if not HEX64.match(pin or ""):
            fail("%s: prefail records no artifact_sha256" % batt_path.name)
        elif not art.is_file():
            fail("%s: prefail artifact %s missing" % (batt_path.name, batt.get("artifact")))
        elif hashlib.sha256(art.read_bytes()).hexdigest() != pin:
            fail("%s: prefail artifact %s content != pinned sha"
                 % (batt_path.name, batt.get("artifact")))
    else:
        check_params_binding(batt_path, batt, log, root)


def agreement_tallies(rows: list[dict]) -> tuple[int, int]:
    """Lane 88 r32 B3: tallies compare the artifact's verdict with the
    ORIGINAL's verdict per row. Rows without recorded verdicts fall back
    to the lane expect (legacy keeper batteries)."""
    if all(r.get("original_verdict") and r.get("artifact_verdict") for r in rows):
        return (
            sum(1 for r in rows if r.get("original_verdict") == "accept"
                and r.get("artifact_verdict") == "accept"),
            sum(1 for r in rows if r.get("original_verdict") == "reject"
                and r.get("artifact_verdict") == "reject"))
    return (
        sum(1 for r in rows if r.get("expect") == "accept"),
        sum(1 for r in rows if r.get("expect") == "reject"))


def check_log_body(batt_path: Path, batt: dict, log: str, is_prefail: bool) -> None:
    """B2: read every log body. Fail on any setup failure, missing row,
    verdict mismatch, tally mismatch or result/claim mismatch. A keeper
    battery (non-prefail) must end CLAIM-VERIFIED <its claim> or
    REFUSAL-VERIFIED <its claim>; a CLAIM-NOT-VERIFIED body is allowed
    only for .prefail.json gap-proof batteries."""
    name = batt_path.name
    for bad in ("OPERATIONAL-ERROR", "File not found", "No such file"):
        if bad in log:
            fail("%s: log body contains setup failure %r" % (name, bad))
    results = [ln for ln in log.splitlines() if ln.startswith("RESULT:")]
    if len(results) != 1:
        fail("%s: log body has %d RESULT lines, want 1" % (name, len(results)))
        return
    m = re.match(
        r"RESULT: (CLAIM-VERIFIED|CLAIM-NOT-VERIFIED|REFUSAL-VERIFIED)( (\S+))?$",
        results[0])
    if not m:
        fail("%s: log body RESULT line has unknown form %r" % (name, results[0]))
        return
    status, result_claim = m.group(1), m.group(3)
    rows = batt.get("rows") or []
    if status in ("CLAIM-VERIFIED", "REFUSAL-VERIFIED"):
        if result_claim != batt.get("claim"):
            fail("%s: log body RESULT claim %s != battery claim %s"
                 % (name, result_claim, batt.get("claim")))
        if status == "REFUSAL-VERIFIED" and batt.get("expect_compiles", True):
            fail("%s: REFUSAL-VERIFIED log on an expect_compiles battery" % name)
    else:
        if not is_prefail:
            fail("%s: keeper log body ends CLAIM-NOT-VERIFIED" % name)
    if status == "CLAIM-NOT-VERIFIED" and not is_prefail:
        return
    tally = re.search(
        r"rows_tested=(\S+) accepts_matched=(\S+) rejects_matched=(\S+)", log)
    if not tally:
        fail("%s: log body lacks a tally line" % name)
        return
    try:
        tested, acc, rej = int(tally.group(1)), int(tally.group(2)), int(tally.group(3))
    except ValueError:
        fail("%s: log body tally line is not numeric" % name)
        return
    if tested != len(rows):
        fail("%s: log body rows_tested=%d != battery rows %d"
             % (name, tested, len(rows)))
    if status == "CLAIM-VERIFIED":
        want = agreement_tallies(rows)
        if (acc, rej) != want:
            fail("%s: log body tallies accept=%d reject=%d do not match battery rows"
                 % (name, acc, rej))
    seen: dict[str, str] = {}
    for ln in log.splitlines():
        rm = re.match(r"row (\S+)\s+expect=(\S+) default=(\S+) o1=(\S+)(.*)$", ln)
        if rm:
            seen[rm.group(1)] = ln
    want = {r.get("name", "") for r in rows}
    if set(seen) != want:
        fail("%s: log body rows %s != battery rows %s"
             % (name, sorted(seen), sorted(want)))
        return
    by_name = {r.get("name", ""): r for r in rows}
    for row_name, ln in seen.items():
        rm = re.match(r"row \S+\s+expect=(\S+) default=(\S+) o1=(\S+)(.*)$", ln)
        assert rm is not None
        expect, default, o1, tail = rm.group(1), rm.group(2), rm.group(3), rm.group(4)
        if default not in ("accept", "reject") or o1 not in ("accept", "reject"):
            fail("%s: log body row %s has no real verdicts (%s/%s)"
                 % (name, row_name, default, o1))
        if expect != (by_name[row_name].get("expect") or ""):
            fail("%s: log body row %s expect=%s != battery expect=%s"
                 % (name, row_name, expect, by_name[row_name].get("expect")))
        if status == "CLAIM-VERIFIED":
            # The tail names the row's disclosure class (r32 batteries):
            # OK (artifact behaved as expected), FAIL-CLOSED (a dropped
            # leg the artifact rejects), DISCLOSED-DIFF (a disclosed
            # artifact-accept/original-reject difference). Anything else
            # (notably MISMATCH) fails a verified log.
            tok = tail.strip().split()[-1] if tail.strip() else ""
            if tok == "OK":
                # review r31 N1 c17: the log's fresh artifact verdicts
                # must equal the row's expect; flipping a verdict while
                # keeping the OK tail (and the json expect) is caught.
                if default != expect or o1 != expect:
                    fail("%s: log body row %s verdicts default=%s o1=%s != expect=%s"
                         % (name, row_name, default, o1, expect))
            elif tok == "FAIL-CLOSED":
                if (default != "reject" or o1 != "reject" or expect != "reject"
                        or "FAILCLOSED" not in row_name.upper()):
                    fail("%s: log body row %s bad FAIL-CLOSED row (%s/%s/%s)"
                         % (name, row_name, expect, default, o1))
            elif tok == "DISCLOSED-DIFF":
                if (default != "accept" or o1 != "accept" or expect != "accept"
                        or "DISCLOSED" not in row_name.upper()):
                    fail("%s: log body row %s bad DISCLOSED-DIFF row (%s/%s/%s)"
                         % (name, row_name, expect, default, o1))
            else:
                fail("%s: log body row %s not clean on a CLAIM-VERIFIED log (%r)"
                     % (name, row_name, tok))


def check_params_binding(batt_path: Path, batt: dict, log: str, root: Path) -> None:
    """Review r31 N1 c08: every params sidecar the log pins must hash to
    the committed sha, and a battery-level params field must be pinned.
    Changing the sidecar while keeping the log's old sha fails."""
    name = batt_path.name
    rel: str | None = None
    pinned: list[str] = []
    for ln in log.splitlines():
        m = re.match(r"params:\s+(\S+)", ln)
        if m:
            rel = None if m.group(1) == "none" else m.group(1)
            continue
        m = re.match(r"params sha256:\s+([0-9a-f]{64})$", ln)
        if m:
            if rel is None:
                fail("%s: log pins a params sha with no sidecar line" % name)
                continue
            pinned.append(rel)
            p = root / rel
            if not p.is_file():
                fail("%s: log-pinned sidecar %s missing" % (name, rel))
            elif hashlib.sha256(p.read_bytes()).hexdigest() != m.group(1):
                fail("%s: log-pinned sidecar %s sha != committed %s"
                     % (name, rel, m.group(1)[:16]))
            rel = None
    want = batt.get("params")
    if want and want not in pinned:
        fail("%s: battery params %s has no sha-pinned log line" % (name, want))


def _pluc_verdict(pluc: str, uplc: Path, arg: str) -> str | None:
    """Evaluate one row arg with the pinned pluc: accept iff pluc exits
    0 evaluating to unit, else reject. None when pluc itself cannot
    run (fails the row: the record is not reproducible)."""
    import subprocess
    try:
        p = subprocess.run(["timeout", "60", pluc, "--timeout", "25",
                            str(uplc), "--arg", arg],
                           capture_output=True, text=True, timeout=90)
    except (OSError, subprocess.TimeoutExpired):
        return None
    if p.returncode == 0 and "(con unit ())" in (p.stdout + p.stderr):
        return "accept"
    return "reject"


def reverify_keepers(root: Path, keeper_batts: list[tuple[str, Path, dict]],
                     focus: set[str]) -> None:
    """Review r31 N1 c06/c07/c08/c30: re-run every live FAITHFUL/PARTIAL
    battery row with the built CLI and the log-pinned pluc. The fresh
    artifact verdicts must equal the recorded artifact_verdict at both
    opt levels: rewritten row args (c06/c07), a swapped sidecar (c08 is
    also bound by check_params_binding), or an edited program (c30, and
    any deleted-signature corruption) all fail here. A compile failure
    on a keeper program fails too."""
    import subprocess
    import tempfile
    cli = _cap_cli()
    try:
        subprocess.run(["timeout", "10", cli, "--help"],
                       capture_output=True, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        fail("re-run: pascard CLI %s not runnable" % cli)
        return
    with tempfile.TemporaryDirectory(prefix="l88-rerun-") as tmp:
        arts: dict[tuple[str, str, str], Path | None] = {}
        seq = [0]

        def compiled(src: str, side: str | None, lvl: str) -> Path | None:
            key = (src, side or "", lvl)
            if key not in arts:
                seq[0] += 1
                out = Path(tmp) / ("a%03d.%s.uplc" % (seq[0], lvl))
                cmd = [cli, "compile"] + (["-O", "1"] if lvl == "o1" else []) \
                    + [src] + (["--params", side] if side else []) + ["-o", str(out)]
                try:
                    p = subprocess.run(["timeout", "300"] + cmd,
                                       capture_output=True, text=True,
                                       timeout=330, cwd=str(root))
                except (OSError, subprocess.TimeoutExpired):
                    p = None
                arts[key] = out if p is not None and p.returncode == 0 \
                    and out.exists() else None
                if arts[key] is None:
                    fail("re-run: compile %s %s %s failed (rc=%s)"
                         % (src, side or "no-params", lvl,
                            p.returncode if p is not None else "timeout"))
            return arts[key]

        for unit, batt_path, batt in keeper_batts:
            # focus holds unit shorts (CU-148); the ledger carries full
            # unit dir names.
            short = unit.split("-")[0] + "-" + unit.split("-")[1]
            if focus and short not in focus:
                continue
            log = read(batt_path.with_suffix(".log"))
            m = re.search(r"^pluc:\s*(\S+)", log, re.M)
            if not m:
                fail("re-run %s: log names no pluc binary" % batt_path.name)
                continue
            pluc = m.group(1)
            if not Path(pluc).is_file():
                fail("re-run %s: log-pinned pluc %s missing" % (batt_path.name, pluc))
                continue
            src = batt.get("artifact") or ""
            if not (root / src).is_file():
                fail("re-run %s: artifact %s missing" % (batt_path.name, src))
                continue
            for r in batt.get("rows", []):
                if not r.get("arg"):
                    fail("re-run %s: row %s carries no arg"
                         % (batt_path.name, r.get("name", "?")))
                    continue
                side = r.get("params") or batt.get("params")
                if side and not (root / side).is_file():
                    fail("re-run %s: sidecar %s missing" % (batt_path.name, side))
                    continue
                fresh: dict[str, str | None] = {}
                for lvl in ("default", "o1"):
                    u = compiled(src, side, lvl)
                    fresh[lvl] = _pluc_verdict(pluc, u, r["arg"]) if u else None
                want = r.get("artifact_verdict")
                if fresh["default"] != want or fresh["o1"] != want:
                    fail("re-run %s: row %s fresh %s/%s != recorded %s"
                         % (batt_path.name, r.get("name", "?"),
                            fresh["default"], fresh["o1"], want))


def _originals_cache_dir() -> Path:
    import os

    d = os.environ.get("CABOL_ORIGINALS_CACHE", "")
    return Path(d).expanduser() if d else Path.home() / ".cache/cabol-pascard-originals"


def check_originals_cache(root: Path, keepers: list[tuple[str, Path, dict]]) -> None:
    """Originals-cache rule (family rule).

    The sha-verified cache of fetched originals (SOURCE.md pins) must
    exist — the rule refuses to run without it. For every unit it
    checks (a) each pinned cite resolves to the cached file, whose
    sha256 matches the manifest pin, whose cited line range lies
    within the file, and whose cited range itself contains a
    code-shaped encoder/constructor token the citing context names
    (contexts naming no code pass on existence+range; r34 B6 drops
    the +-5 window and the plain-word tier); (b) each keeper-battery
    accept row's spending datum has exactly the original type's
    field count, unless a dual disclosure line both licenses the
    narrower shape and cites the decided subset rule. expect=reject
    rows are negative probes and exempt. Units recorded in
    fetch-failures.json (original gone at pin, oracle-note precedent)
    are exempt with the reason.
    """
    import originals_lib as L

    cache = _originals_cache_dir()
    man_path = cache / "manifest.json"
    if not man_path.is_file():
        fail("originals cache missing at %s (refuses to run without it; "
             "run scripts/test/pascard/fetch_originals.py)" % cache)
        return
    try:
        man = json.loads(man_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        fail("originals manifest unparseable: %s" % e)
        return
    ff_path = cache / "fetch-failures.json"
    ff = (json.loads(ff_path.read_text(encoding="utf-8"))
          if ff_path.is_file() else {})
    # --- cite/encoder half, over the live cite universe.
    units = sorted(ud.name for ud in (root / UNITS).iterdir()
                   if ud.is_dir() and list(ud.glob("*.pascard")))

    def check_cite(unit, entry, cite, contexts, strict):
        # Returns True when the ABOUT rule bites (failure recorded).
        r = L.resolve_cite(entry, cite, cache)
        if r[0] is None:
            if strict:
                fail("originals[%s]: cite %s %s" % (unit, cite, r[1]))
                return True
            return False
        _kind, repo, com, path, want = r
        if _kind == "self":
            fp = root / path
            if not fp.is_file():
                if strict:
                    fail("originals[%s]: self-cite %s missing"
                         % (unit, cite))
                    return True
                return False
            lines = fp.read_text(encoding="utf-8",
                                 errors="replace").splitlines()
        else:
            fp = cache / repo / com / path
            if not fp.is_file():
                if strict:
                    fail("originals[%s]: cached file %s missing"
                         % (unit, path))
                    return True
                return False
            raw = fp.read_bytes()
            if want and hashlib.sha256(raw).hexdigest() != want:
                fail("originals[%s]: %s sha256 mismatch" % (unit, path))
                return True
            lines = raw.decode("utf-8", errors="replace").splitlines()
        _fn, lohi = L.cite_file_and_spec(cite)
        if any(b > len(lines) for _, b in lohi):
            # r35 B1: a resolved-but-out-of-range cite evidences
            # nothing (the lenient lim half skips only unresolvable
            # cites, never a range past end-of-file).
            fail("originals[%s]: cite %s beyond EOF (%d lines)"
                 % (unit, cite, len(lines)))
            return True
        fn0 = cite.split(":")[0]
        stem = fn0.rsplit("/", 1)[-1].rsplit(".", 1)[0].lower()
        drop = {stem} | set(re.split(r"[_.-]+", stem))
        # r35 B1 (the ABOUT rule): the cited range must contain the
        # token the sentence is ABOUT (the named function/check),
        # not any word of the sentence. A context naming no ABOUT
        # word makes no linkable claim (existence+range suffices),
        # but it must not excuse a sibling context that DOES name
        # ABOUT words the range lacks. EVERY cited sub-range must
        # bind (a mixed cite with one good half still misattributes
        # the bad half). A cite fails when it carries at least one
        # ABOUT claim and none of its ABOUT claims bind.
        claimed = []
        for ctx in contexts:
            pre, post = L._about_words(ctx, drop)
            if [w for (w, _s) in pre + post if L._about_ok((w, _s), drop)]:
                claimed.append(ctx)
        bound = False
        for ctx in claimed:
            ok_all = True
            for lo1, hi1 in lohi:
                rng = "\n".join(lines[max(0, lo1 - 1):hi1])
                if not L.about_binds(ctx, rng, drop)[0]:
                    ok_all = False
                    break
            if ok_all:
                bound = True
                break
        if claimed and not bound:
            fail("originals[%s]: cite %s names no encoder at cited lines"
                 % (unit, cite))
            return True
        return False

    for unit in units:
        if unit in ff:
            continue
        entry = man.get(unit)
        if entry is None:
            fail("originals[%s]: no manifest entry" % unit)
            continue
        for cite, contexts in sorted(L.unit_cites(unit, root).items()):
            check_cite(unit, entry, cite, contexts, True)
        # r35 B1: the unit's own ## pascard LIMITATIONS section is
        # linkage-checked too (other languages' sections are never
        # read), but leniently: prose there legitimately cites
        # unenforceable artifacts (lockfiles, selection docs) that the
        # cache does not carry, so unresolvable cites are skipped, not
        # failed. The pins still cover every extracted string.
        for cite, contexts in sorted(
                L.lim_pascard_cites(unit, root).items()):
            check_cite(unit, entry, cite, contexts, False)
    # --- datum-shape half, over live keeper batteries.
    for unit, _bp, bj in keepers:
        if unit in ff:
            continue
        entry = man.get(unit, {})
        udir = root / UNITS / unit
        if not udir.is_dir():
            fail("originals[%s]: unit dir missing" % unit)
            continue
        srcs = [(p, m) for p, m in entry.get("files", {}).items()
                if m.get("via") == "SOURCE"]
        shapes, bound = L.unit_datum_records(udir)
        dlines = L.disclosure_lines(udir)
        dshapes = L.disclosure_shapes(dlines)
        dual = [ln.strip()[:160] for ln in dlines
                if L.DATUM_DISC_RX.search(ln) and L.GROUND_RX.search(ln)]
        # The subset marker may sit past the 160-char quote window, so
        # match it on the untruncated line.
        subset = [ln.strip()[:160] for ln in dlines
                  if L.DATUM_DISC_RX.search(ln)
                  and L.GROUND_RX.search(ln)
                  and L.SUBSET_RULE_RX.search(ln)]
        licensed = set(shapes.values()) | {(t, a) for t, a, _ in dshapes}
        got: tuple = ("unknown", "no manifest SOURCE")
        if srcs:
            spath = srcs[0][0]
            ext = spath.rsplit(".", 1)[-1]
            fbase = cache / entry["repo"] / entry["commit"]
            try:
                src = (fbase / spath).read_text(errors="replace")
            except OSError:
                src = None
            if src is None:
                got = ("unknown", "unreadable SOURCE")
            else:
                sibs = []
                for p, m in entry.get("files", {}).items():
                    if (p == spath or p.startswith("SELF:")
                            or m.get("pin_repo")
                            or p.rsplit(".", 1)[-1] != ext):
                        continue
                    try:
                        sibs.append(((fbase / p).read_text(errors="replace"),
                                     ext))
                    except OSError:
                        pass
                got = L.datum_type_of(src, ext, sibs)
        # r35 B2: a BOUND datum record must carry the original's shape.
        # Narrowing the record itself (r33 n01 / r34 f01-f09: a 2-field
        # record against a 3-field original) is not the consumed-subset
        # stand-in convention — the stand-in licenses narrowed ROWS
        # against an exact record, never a rewritten record. Unknown or
        # non-concrete originals cannot be compared and are skipped; a
        # None original tag matches any record tag (compiler-assigned).
        if bound and got[0] == "concrete":
            for b in sorted(bound):
                if b not in shapes:
                    continue
                bt, ba = shapes[b]
                if not any((t is None or t == bt) and a == ba
                           for t, _n, a in got[1]):
                    fail("originals[%s]: bound datum record %s %s != "
                         "original %s" % (unit, b, shapes[b], got[1]))
                    break
        for row in bj.get("rows", []):
            if row.get("expect") != "accept":
                continue
            s = L.scriptinfo_datum(row.get("arg", ""))
            if s[0] in ("absent", "nondatum"):
                continue
            if s[0] == "unparsed":
                fail("originals[%s]: row %s datum unparsed (%s)"
                     % (unit, row.get("name"), s[1]))
                continue
            verdict, info = L.assess_row(s[1], got, licensed, dual,
                                         subset)
            if verdict == "fail":
                fail("originals[%s]: row %s datum %s"
                     % (unit, row.get("name"), info))


def check_behavior_cites(root: Path,
                       keepers: list[tuple[str, Path, dict]]) -> None:
    """Review r33 B3 (r34): every behavioural accepts/rejects sentence
    about the shipped artifact in a keeper unit's record (header,
    LIMITATIONS.md pascard section, VERIFICATION.md) must cite at
    least one row of the unit's live battery by row name in the same
    paragraph. The battery rows are the only evidence a behaviour
    sentence may rest on."""
    import originals_lib as L
    for unit, _bp, bj in keepers:
        udir = root / UNITS / unit
        names = [r.get("name", "") for r in bj.get("rows", [])]
        verdicts = {r.get("name", ""): r.get("artifact_verdict", "")
                    for r in bj.get("rows", [])}
        for origin, sent in L.behavior_violations(udir, names, verdicts):
            fail("behavior[%s]: %s claims behaviour but cites no "
                 "battery row: %r" % (unit, origin, sent))


def check_cite_pins(root: Path) -> None:
    """Review r31 N1 c09/c10: every path:lines source cite in a unit
    header and in any battery row why is pinned in checker_cite_pins.txt.
    A rewritten cite fails until a human re-runs regen_checker_pins.py
    and reviews the manifest diff."""
    import importlib.util
    spec = importlib.util.spec_from_file_location(
        "regen_checker_pins",
        str(root / "scripts/test/pascard/regen_checker_pins.py"))
    regen = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(regen)
    man = root / "scripts/test/pascard/checker_cite_pins.txt"
    if not man.is_file():
        fail("cite pin manifest %s missing" % man)
        return
    want = man.read_text(encoding="utf-8").splitlines()
    got = regen.extract_cites(root)
    if want != got:
        added = sorted(set(got) - set(want))[:8]
        removed = sorted(set(want) - set(got))[:8]
        fail("cite pins drift: +%d %s / -%d %s (regen_checker_pins.py --write)"
             % (len(set(got) - set(want)), added,
                len(set(want) - set(got)), removed))


# Wave 3A: the lane base is the Wave 2 integration commit (the v0.1.0-era
# lane base 53da77f9cf predates the sibling lanes' section additions
# (`## r29`, `## lane-90-r31 ...`, ...), which are legitimate on the
# integrated tree). CABOL_LIMITATIONS_BASE still overrides.
LIM_BASE = os.environ.get("CABOL_LIMITATIONS_BASE", "4e6551f84")


# Sibling-lane-owned LIMITATIONS sections. Batch 1 (Phase 3) lands AdaBasic
# (62b9d43c6) and PasCard (ec2b09561) on one tree: both lanes edit disjoint
# per-language sections of the same 156 LIMITATIONS.md files (owning-lane
# rule R1/R3). The AdaBasic checker avoids the collision by reading only
# its own `## adabasic` slice and never gating siblings. This gate mirrors
# that: it still pins every other non-PasCard section to LIM_BASE, but
# `## adabasic` is owned by lane 99 and exempt here.
SIBLING_SECTIONS = frozenset({"## adabasic"})
# Wave 3A: on the integrated open-world tree every sibling frontend owns its
# own sections (`## adabasic*`, `## karda*`, `## cardalog*`, `## cabol*`) and
# edits them in the same units this checker covers, exactly the situation
# the `## adabasic` exemption above was made for. Their content is gated by
# the sibling's own checker; this gate keeps pinning every other section.
SIBLING_PREFIXES = ("## adabasic", "## karda", "## cardalog", "## cabol",
                    # Karda (lane 90) and CardaLog (lane 94) provenance
                    # sections, rewritten by their own lanes' checkers.
                    "## lane-90", "## lane 90", "## r29 (lane 94",
                    "## r32 (lane 94", "## r31 recorded-gap appendix",
                    "## r34 battery", "## r31 (lane 90", "## r36")


def _sibling_owned(k):
    return k in SIBLING_SECTIONS or k.startswith(SIBLING_PREFIXES)


def check_limitations_main_match(root: Path, unit_dirs: list) -> None:
    """Review r36 B1: every non-PasCard section of every unit
    LIMITATIONS.md must be byte-identical to the lane base commit
    (4e6551f84, the Wave 2 integration commit; CABOL_LIMITATIONS_BASE overrides). Lane 88 owns only
    the `## pascard` section; r35 spliced 19 files to the wrong base
    and silently rewrote 26 non-PasCard sections. Only the pascard
    section may differ, plus sibling-lane-owned sections already landed
    on the merged tree (`## adabasic`: lane 99 owns it, exempt here so
    this gate does not collide with the landed sibling). Files absent
    from the base are new units and are skipped; worktrees without git
    history skip loudly."""
    import subprocess
    if subprocess.run(["git", "-C", str(root), "rev-parse", "--git-dir"],
                       capture_output=True, text=True).returncode != 0:
        print("limitations-main-match SKIP: %s is not a git worktree" % root)
        return

    def sections(text):
        parts = re.split(r"(?m)^(##\s.*)$", text)
        out = [("@preamble", parts[0])]
        for i in range(1, len(parts), 2):
            out.append((parts[i].strip(), parts[i + 1]))
        return out

    for d in unit_dirs:
        for lim in sorted(d.glob("LIMITATIONS.md")):
            rel = lim.relative_to(root).as_posix()
            p = subprocess.run(
                ["git", "-C", str(root), "show", "%s:%s" % (LIM_BASE, rel)],
                capture_output=True, text=True)
            if p.returncode != 0:
                continue  # new file, nothing to drift from
            want = dict(sections(p.stdout))
            got = dict(sections(lim.read_text(encoding="utf-8",
                                              errors="replace")))
            gated = lambda k: k != "## pascard" and not _sibling_owned(k)
            if [k for k in want if gated(k)] != \
                    [k for k in got if gated(k)]:
                fail("LIMITATIONS %s: non-pascard section list differs "
                     "from base %s" % (rel, LIM_BASE))
                continue
            for k, v in want.items():
                if gated(k) and (got.get(k) or "").rstrip() != v.rstrip():  # Wave 3A: sibling edits may move trailing blank lines
                    fail("LIMITATIONS %s: section %r differs from base %s "
                         "(lane owns only ## pascard)" % (rel, k, LIM_BASE))


def check_status_table(corpus: Path, root: Path) -> None:
    """N1: the STATUS.md release table must equal the generator output
    byte-for-byte. Any hand edit inside the generated block fails."""
    import importlib.util
    from collections import Counter
    spec = importlib.util.spec_from_file_location(
        "regen_corpus_table",
        str(root / "scripts/test/pascard/regen_corpus_table.py"))
    regen = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(regen)
    ledger = [
        json.loads(line)
        for line in read(corpus / "pascard-r27-ledger.jsonl").splitlines()
        if line.strip()
    ]
    split = Counter(r["class"] for r in ledger)
    gen = regen.render_block(split, len(ledger), ledger).splitlines()
    st = read(corpus / "STATUS.md").splitlines()
    marker = ("<!-- generated by scripts/test/pascard/regen_corpus_table.py;"
              " do not edit by hand -->")
    if marker not in st:
        fail("STATUS.md lacks the generated release-table marker")
        return
    i = st.index(marker)
    want = st[i:i + len(gen)]
    if want != gen:
        for k, (a, b) in enumerate(zip(want, gen)):
            if a != b:
                fail("STATUS.md release table differs from generator output"
                     " at block line %d: file=%r generator=%r" % (k, a, b))
                return
        fail("STATUS.md release table length %d != generator output %d"
             % (len(want), len(gen)))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", type=Path, default=REPO)
    ap.add_argument("--self-test-capabilities", action="store_true",
                    help="verify the capability-tripwire probes refuse and "
                         "the claim classifier sorts known sentences")
    ap.add_argument("--rerun-focus", default="",
                    help="comma-separated unit shorts (CU-148,...) limiting "
                         "the battery re-run (regression speed); default "
                         "re-runs every live keeper battery")
    args = ap.parse_args()
    if args.self_test_capabilities:
        bad = self_test_capabilities()
        if bad:
            print("capability self-test FAIL %d:" % len(bad))
            for b in bad:
                print("  - " + b)
            return 1
        print("capability self-test PASS: %d probes refuse, classifier sorts fixtures"
              % len(CAPABILITY_PROBES))
        return 0
    root = args.root
    corpus = root / CORPUS

    coverage: dict[str, dict] = {}
    for line in read(corpus / "coverage.jsonl").splitlines():
        if not line.strip():
            continue
        r = json.loads(line)
        # Wave 2 note: coverage.jsonl carries two pascard rows per unit
        # (a parse-state twin without r27_class plus the fidelity row
        # carrying it, same artifact path+sha). The live-class store is
        # the fidelity row, so only rows carrying r27_class qualify.
        if r.get("language") == "pascard" and "r27_class" in r:
            coverage[r["artifact"].split("/")[-2]] = r
    live = {u: r.get("r27_class", "") for u, r in coverage.items()}

    units_root = root / UNITS
    unit_dirs = sorted(
        d for d in units_root.iterdir()
        if d.is_dir() and list(d.glob("*.pascard")))
    if len(unit_dirs) != 155:
        fail("want 155 pascard units, found %d" % len(unit_dirs))

    units: dict[str, tuple[str, str, str]] = {}
    for d in unit_dirs:
        cls = live.get(d.name, "")
        if cls not in CLASSES:
            fail("%s: live class %r not FAITHFUL/PARTIAL/RECORDED-GAP" % (d.name, cls))
            continue
        sha, com = check_unit(d, cls, root)
        m_row = re.search(r"corpus-row:\s*(CC-\d+)", header_of(next(d.glob("*.pascard"))))
        units[d.name] = (sha, com, m_row.group(1) if m_row else "")

    for bdir in BATTERY_DIRS:
        bp = corpus / bdir
        if not bp.is_dir():
            if bdir == "r30-batteries":
                continue
            fail("missing battery dir %s" % bdir)
            continue
        for bj in sorted(bp.glob("*.json")):
            if bj.name.endswith(".params.json"):
                continue  # deployment sidecar, not a battery (r31)
            # Wave 3A note: battery dirs are shared across languages
            # (e.g. r31 carries karda CU-005.json beside pascard rows).
            # Only .pascard-artifact batteries are PasCard evidence;
            # other languages' batteries belong to their own checkers.
            try:
                _art = (json.loads(read(bj)).get("artifact") or "")
            except json.JSONDecodeError:
                _art = ""
            if _art and not _art.endswith(".pascard"):
                continue
            check_battery(bj, units, live, root)
    check_capability_tags([d.name for d in unit_dirs], live, root)
    check_cite_pins(root)
    check_limitations_main_match(root, unit_dirs)
    check_status_table(corpus, root)
    focus = {s.strip() for s in args.rerun_focus.split(",") if s.strip()}

    ledger_rows = [
        json.loads(line)
        for line in read(corpus / "pascard-r27-ledger.jsonl").splitlines()
        if line.strip()
    ]
    if len(ledger_rows) != 155:
        fail("ledger has %d rows, want 155" % len(ledger_rows))
    for r in ledger_rows:
        unit = r.get("unit", "")
        cls = r.get("class", "")
        if cls != live.get(unit, ""):
            fail("ledger %s class %s != live class %s" % (unit, cls, live.get(unit, "")))
        # review r31 N1 c15: every ledger row discloses its basis.
        if not (r.get("disclosure") or "").strip():
            fail("ledger %s disclosure is empty" % unit)
        # review r31 N1 c25: the battery pointer must name this unit's
        # own battery log, and both the .log and its .json sibling must
        # exist (c26: deleting the json while keeping the log fails).
        short = unit.split("-")[0] + "-" + unit.split("-")[1]
        batt_rel = r.get("battery", "")
        stem = batt_rel.rsplit("/", 1)[-1].rsplit(".", 1)[0]
        if stem != short:
            fail("ledger %s battery %s names another unit's battery"
                 % (unit, batt_rel))
        else:
            base = batt_rel.rsplit(".", 1)[0]
            for ext in (".log", ".json"):
                if not (corpus / (base + ext)).is_file():
                    fail("ledger %s battery file %s missing" % (unit, base + ext))
            # review r31 N1 c27: the ledger's tallies are recomputed from
            # the battery rows (artifact vs original per row); an
            # off-by-one in the ledger fails even when log and json agree.
            if cls in ("FAITHFUL", "PARTIAL"):
                try:
                    bj = json.loads(read(corpus / (base + ".json")))
                except (OSError, json.JSONDecodeError):
                    bj = {}
                if isinstance(bj, dict) and not bj.get("superseded_by") and bj.get("rows"):
                    want_acc, want_rej = agreement_tallies(bj["rows"])
                    have = (r.get("rows_tested"), r.get("accepts_matched"),
                            r.get("rejects_matched"))
                    if have != (len(bj["rows"]), want_acc, want_rej):
                        fail("ledger %s tallies %s != battery rows %s"
                             % (unit, have,
                                (len(bj["rows"]), want_acc, want_rej)))
        tested, acc, rej = r.get("rows_tested", -1), r.get("accepts_matched", -1), r.get("rejects_matched", -1)
        if cls == "RECORDED-GAP" and (tested, acc, rej) != (0, 0, 0):
            fail("ledger %s gap tallies must be 0/0/0, got %s" % (unit, (tested, acc, rej)))
        if cls == "FAITHFUL" and not (tested > 0 and rej > 0
                                          and (acc > 0 or unit in VACUOUS_UNITS
                                               or unit in ORIGINAL_NOTHING_UNITS)):
            fail("ledger %s FAITHFUL needs tested/accept/reject rows" % unit)
        if cls == "PARTIAL" and not (tested > 0 and acc + rej > 0):
            fail("ledger %s PARTIAL needs tested rows" % unit)
        batt = corpus / (r.get("battery", "") or "")
        if not batt.exists():
            fail("ledger %s battery %s missing" % (unit, r.get("battery", "")))

    keepers: list[tuple[str, Path, dict]] = []
    for r in ledger_rows:
        if r.get("class") in ("FAITHFUL", "PARTIAL"):
            bp = corpus / (r.get("battery", "").rsplit(".", 1)[0] + ".json")
            try:
                bj = json.loads(read(bp))
            except (OSError, json.JSONDecodeError):
                continue
            if isinstance(bj, dict) and not bj.get("superseded_by") and bj.get("rows"):
                keepers.append((r["unit"], bp, bj))
    check_originals_cache(root, keepers)
    check_behavior_cites(root, keepers)
    reverify_keepers(root, keepers, focus)

    for unit, row in coverage.items():
        pin = row.get("artifact_sha256", "")
        if not HEX64.match(pin or ""):
            fail("coverage %s pin malformed %r" % (unit, pin))
            continue
        art = root / row.get("artifact", "")
        if not art.exists():
            fail("coverage %s artifact missing %s" % (unit, row.get("artifact", "")))
            continue
        actual = hashlib.sha256(art.read_bytes()).hexdigest()
        if actual != pin:
            fail("coverage %s pin %s != file %s" % (unit, pin, actual))

    from collections import Counter
    split = Counter(live.values())
    print("pascard corpus records: %d units" % len(live))
    print("FAITHFUL %d / PARTIAL %d / RECORDED GAP %d"
          % (split.get("FAITHFUL", 0), split.get("PARTIAL", 0),
             split.get("RECORDED-GAP", 0)))
    if FAILURES:
        print("FAIL %d:" % len(FAILURES))
        for f in FAILURES:
            print("  - " + f)
        return 1
    print("PASS: every header, battery commit, gap record, claim, log, tally, behaviour cite and originals-cache check checks out")
    return 0


if __name__ == "__main__":
    sys.exit(main())
