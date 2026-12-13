#!/usr/bin/env python3
"""Mechanically checked AdaBasic corpus records (lane 99 r31).

Verifies EVERY AdaBasic corpus unit record, no hand-maintained text:
  B. .abas header source-commit/sha256/path == SOURCE.md pin == ledger row.
     Commits must be well-formed 40-hex (bites mangled pins).
  C. Provenance: the committed fetch manifest
     (corpus-idiomatic/.../adabasic-r28-fetch.jsonl, produced by the fetch
     script that actually fetched each original at its pinned commit) records
     the fetched blob sha per unit; the ledger carries the same blob sha and
     the manifest sha256 equals the SOURCE.md sha256.
  D. FAITHFUL/PARTIAL batteries: the ledger-named battery is a tracked file
     under test/adabasic/corpus_batteries/ carrying the pinned commit, the
     fetched blob sha, and per-row cites into the original's wire shape
     (<source-basename>:<lines>, at least rows_tested of them); tally fields
     parse and add up; dflt/o1 agree; no diagnostic (gaps carry the refusal).
     D4 (r29 ADDENDUM 16): the battery header names the ENCODER ranges --
     the original datum/redeemer type definitions fixing tag/arity/field
     order, with a KIND declaration -- and at least one row cite falls
     inside each ENCODER range (rows trace to the encoder).
     Every <orig-basename>:<line> cite in the battery (header rows,
     tuple comments, WIRE and ENCODER lines) must fall inside the
     fetched original's line count
     (scripts/test/family/adabasic_original_spans.json, vendored from
     pinned sha256-verified bytes; 153/155 units).
  E. RECORDED-GAP: no .uplc artifact under the unit dir; the ledger diagnostic
     is a located refusal (file:line:col error [ABAS-Exxxx]); adabasic-owned
     record text (.abas, LIMITATIONS.md ## adabasic, ledger disclosure/notes)
     contains none of the forbidden accept-language phrases (r28 trio plus
     the r29 B4 present-tense set); every ledger refusal code is quoted in
     the unit's own .abas/LIMITATIONS record (E4) and every .abas:L:C cite
     there equals the ledger location (E5).
  G. (r30 B6) Dual-verdict battery rows are 6-tuples carrying the fed wire:
     ("<name>", <data>, <datum>, <redeemer>, "<orig>", "<art>")
     # <orig-base>:<line> <why>
     where <orig> is the ORIGINAL's verdict (its own execution or a
     source-derived oracle with file:line) and <art> is the artifact's
     documented verdict; the harness asserts the artifact behaves as <art>
     at default and -O1 and prints one machine ROW line per row with the
     COMPUTED wire shapes plus
     BATTERY-RESULT: <unit> PASS rows=N b=B d=D disclosed=D dflt_o1_agree=...
     Ledger convention (checked statically in --check, confirmed live in
     --reverify): b = #{orig=accept, art=accept}, d = #{orig=reject,
     art=reject}, D = #{orig != art}; accepts_matched == "b/b",
     rejects_matched == "d/d", disclosed == D, rows_tested == b+d+D.
     r32 B6: original_accepts == #{orig=accept},
     artifact_accepts == #{art=accept}, original_rejects == #{orig=reject},
     artifact_rejects == #{art=reject} (0 for RECORDED-GAP); the
     release table shows all four plus the agreement.
     Every dual row carries a trailing <orig-base>:<line> oracle cite.
     No auto-pass: disclosed rows are counted differences, never matches.
     FAITHFUL requires D == 0. Every FAITHFUL/PARTIAL battery needs at
     least one honored original-shaped accept row (orig=accept,
     art=accept); a unit whose original accepts nothing instead carries
     `# ORIGINAL-NO-ACCEPT: <source-file>:<lines> <reason>`.
     FAITHFUL/PARTIAL batteries without dual-verdict 6-tuple rows FAIL.
     (Gap battery fields are historical scratch pointers, grandfathered;
     ledger log pointers must be empty (no static logs ship: battery
     evidence is the live --reverify run). The load-bearing
     gap evidence is the located refusal, re-proved live in --reverify mode,
     which additionally asserts the live first diagnostic equals the ledger
     refusal, requires both compile evidence lines in every battery's
     output (a battery that never compiles proves nothing), and reconciles
     every ROW datumobj against the fed datum.)
     WIRE (r30 B6, r31 shapes made explicit): the battery header declares
     the ORIGINAL's datum and redeemer wire values the rows must feed:
     `# WIRE-DATUM: Constr(tags=0|1;arity=4)|none @ storage.ak:11`
     with an original-rooted cite (no "*" wildcards: every fed tag is
     named); --reverify compares every row's COMPUTED fed shapes against
     the declaration -- the datum shape is read off the script-info datum
     of the CONTEXT ACTUALLY FED (never the tuple datum_obj), the tuple
     shape is printed as datumobj=, spending rows with datumobj != fed
     fail, and every ENCODER KIND Constr tag must be fed by >= 1 row.
     r32 B7: the fed REDEEMER is likewise derived from the fed context
     (printed as fedredeemer=; rows with fed != declared fail), the
     battery must run the release pipeline (shared harness entry
     points, pinned CLI path+sha and unit source printed at runtime, no
     runner surgery or result printing), capability probes pin code +
     construct detail with a compiling control twin, and one honored
     accept must feed a KIND tag.
  F. Tallies + the RELEASE-NOTES.md corpus table are generated from the ledger
     (measure: "fidelity on source-shaped data"); --check verifies the
     committed blocks are byte-identical to generated output, --regen writes
     them (STATUS.md lane-99 block + RELEASE-NOTES.md corpus table).

Usage:
  check_adabasic_corpus_records.py [--root R] [--check | --regen] [--reverify]
  [--only U1,U2: restrict --reverify to named units (probes always run)]
--reverify also recompiles every RECORDED-GAP unit (default and -O1, expects
refusal, no artifact) and re-runs every FAITHFUL/PARTIAL battery (expects the
ledger counts). Needs the built adabasic exe and the approved pluc; slow.
The make coverage gate runs --check only (static, offline, fast).
Exit 0 on pass; exit 1 with FAIL lines otherwise.
"""
import json
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
LEDGER_REL = ("corpus-idiomatic/cardano-2026-08-29/"
              "adabasic-r24-ledger.jsonl")
FETCH_REL = ("corpus-idiomatic/cardano-2026-08-29/"
             "adabasic-r28-fetch.jsonl")
UNITS_REL = "examples/corpus-idiomatic/cardano-2026-08-29"
STATUS_REL = "corpus-idiomatic/cardano-2026-08-29/STATUS.md"
NOTES_REL = "RELEASE-NOTES.md"
BATTERY_DIR_REL = "test/adabasic/corpus_batteries"
HARNESS_REL = "scripts/cost/battery_lib.py"
CONTEXTS_REL = "scripts/cost/contexts.py"
RUNNER_REL = "scripts/test/family/adabasic_harness_runner.py"
PRISTINE_DIRNAME = "adabasic-corpus-pristine"
CHECK_ART_DIRNAME = "adabasic-corpus-check"
# B2 (lane 99 r33): every checker/harness file a battery can import is
# content-pinned. Batteries run only from a pristine copy of these exact
# bytes (never importable or monkey-patchable from the battery), and the
# checker re-evaluates every row itself with the pinned release CLI and
# the approved pluc. Update a pin only with the lane's reviewed change.
HARNESS_PINS = {
    HARNESS_REL: "ebd60f66fb9ef45317ce397225d9d7cbe482a8faa11dba20632555667b1fe36a",
    # Phase 3 Batch 1: lane 86 r31 CBL-88 repair (CABOL_MINT_AUTH 28-byte
    # UTXO id -> 32-byte authority TxId; reviewed txid-width change).
    CONTEXTS_REL: "590dfb54645da53966837993d4a232ba7a9a23689095669a908ec9697063261a",
}
CAPABILITY_PROBES_REL = "test/adabasic/corpus_capability_probes"
CAPABILITY_MANIFEST = "capability_probes.jsonl"
POSITIVE_MANIFEST = "capability_probes_positive.jsonl"
EXE_REL = "_build/install/default/bin/adabasic"
PLUC = ("/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-"
        "pluc-0.1.0/bin/pluc")
MEASURE = "fidelity on source-shaped data"
FORBIDDEN = ("the artifact accepts", "fails OPEN", "accepts exactly",
              # r29 B4: present-tense acceptance claims about unshipped
              # gap text (each validated zero-false-positive over all
              # gap records; reword to conditional + unreached/unshipped).
              "accepts some transactions", "accepts without the",
              "accepted without oracle evidence", "accepted with no oracle",
              "accepts outright", "it also accepts", "covers exactly the",
              # r31 B6: paraphrased accept claims (zero false positives over
              # all gap adabasic texts + ledger disclosure/notes at add time;
              # source-behavior descriptions like "the source accepts every"
              # do not contain these phrases).
              "admits every", "admits any spend", "exactly like the source",
              "lets the owner spend", "executes the source",
              # r34 B3: arm-level present-tense acceptance claims
              # ("the arm accepts", "this validator accepts exactly",
              # "it accepts exactly" — zero hits over all gap abas +
              # adabasic sections + ledger disclosure/notes at add time;
              # fail-closed "accepts nothing/no spends" stays legal).
              "the arm accepts", "this validator accepts exactly",
              "it accepts exactly")
CLASSES = ("FAITHFUL", "PARTIAL", "RECORDED-GAP")
REFUSAL_RE_FMT = (r"%s\.abas:\d+:\d+: error: \[ABAS-[A-Z0-9-]+\]")
HEX40 = re.compile(r"^[0-9a-f]{40}$")
HEX64 = re.compile(r"^[0-9a-f]{64}$")
STATUS_BEGIN = "<!-- LANE99-TALLY-BEGIN: generated by check_adabasic_corpus_records.py -->"
STATUS_END = "<!-- LANE99-TALLY-END -->"
NOTES_BEGIN = "<!-- ADABASIC-CORPUS-BEGIN: generated by check_adabasic_corpus_records.py -->"
NOTES_END = "<!-- ADABASIC-CORPUS-END -->"

FAILURES = []


def fail(unit, rule, detail):
    FAILURES.append("FAIL %s [%s] %s" % (unit, rule, detail))


def sha256_file(path):
    import hashlib as _hashlib
    h = _hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def verify_harness_pins(root):
    """B2: the harness a battery can import must equal the pinned bytes.

    Any edit to battery_lib.py or contexts.py (the M4 family) changes
    what every battery run means, so the gate refuses to run on
    unpinned harness bytes. Runs in --check (static, offline) and
    before every reverify subprocess."""
    for rel, want in HARNESS_PINS.items():
        try:
            got = sha256_file(os.path.join(root, rel))
        except OSError:
            fail("-", "battery-harness-pin",
                 "pinned harness file missing: %s" % rel)
            continue
        if got != want:
            fail("-", "battery-harness-pin",
                 "harness %s sha %s != pin %s" % (rel, got, want))


def pristine_harness_dir(root):
    """Copy the pin-verified harness into an isolated directory and
    return it. Batteries are executed with this copy pre-seeded in
    sys.modules (see adabasic_harness_runner.py), so no sys.path game
    or attribute surgery in the battery can substitute harness code."""
    dest = os.path.join(root, "_build", PRISTINE_DIRNAME)
    os.makedirs(dest, exist_ok=True)
    for rel in HARNESS_PINS:
        src = os.path.join(root, rel)
        try:
            blob = open(src, "rb").read()
        except OSError:
            fail("-", "battery-harness-pin",
                 "pinned harness file missing: %s" % rel)
            continue
        import hashlib as _hashlib
        if _hashlib.sha256(blob).hexdigest() != HARNESS_PINS[rel]:
            fail("-", "battery-harness-pin",
                 "harness %s differs from pin; refusing pristine copy"
                 % rel)
            continue
        with open(os.path.join(dest, os.path.basename(rel)), "wb") as f:
            f.write(blob)
    return dest


def load_jsonl(path):
    with open(path) as f:
        return [json.loads(l) for l in f if l.strip()]


_SPANS = None


def load_spans(root):
    """Original-file line counts, vendored from pinned fetched bytes.

    scripts/test/family/adabasic_original_spans.json maps unit ->
    {file, lines}; every entry was verified sha256 == the unit
    SOURCE.md at generation. Cite checks resolve original-file cites
    against these counts (153/155 units; CU-116/CU-129 unfetchable at
    their pinned paths and skip span enforcement, documented)."""
    global _SPANS
    if _SPANS is None:
        with open(os.path.join(root, "scripts/test/family",
                               "adabasic_original_spans.json")) as f:
            _SPANS = json.load(f)
    return _SPANS


def check_cite_spans(u, base, txt, spans, rule, strict):
    """Fail original-file cites that fall outside the fetched original.

    Every `<base>:<lo>[-<hi>]` cite must satisfy 1 <= lo <= hi <= lines.
    Units without span coverage skip (documented); batteries require
    coverage (strict=True fails the missing entry)."""
    entry = spans.get(u)
    if entry is None or entry.get("file") != base:
        if strict:
            fail(u, rule, "no span coverage for %s" % base)
        return
    lines = entry.get("lines", 0)
    cite_re = r"(?<![A-Za-z0-9_./-])" + re.escape(base) + r":(\d+)(?:-(\d+))?"
    for m in re.finditer(cite_re, txt):
        lo, hi = int(m.group(1)), int(m.group(2) or m.group(1))
        if not (1 <= lo <= hi <= lines):
            fail(u, rule, "%s:%d-%d outside fetched %s (%d lines)"
                 % (base, lo, hi, base, lines))


def parse_header(abspath):
    hdr = {}
    try:
        with open(abspath) as f:
            for line in f:
                if not line.startswith("' "):
                    break
                m = re.match(r"' ([\w-]+): (.*)", line.rstrip("\n"))
                if m:
                    hdr[m.group(1)] = m.group(2).strip()
    except FileNotFoundError:
        return None
    return hdr


def parse_source_md(path):
    txt = open(path).read()
    commit = re.search(r"Pinned commit:\*\* ([0-9a-f]{40})", txt)
    sha = re.search(r"Source sha256:\*\* ([0-9a-f]{64})", txt)
    spath = re.search(r"Source path:\*\* (\S+)", txt)
    return ((commit.group(1) if commit else None),
            (sha.group(1) if sha else None),
            (spath.group(1) if spath else None))


def adabasic_texts(root, unit, row):
    """Adabasic-owned record text for the forbidden-phrase rule."""
    texts = {}
    abas = os.path.join(root, UNITS_REL, unit, unit + ".abas")
    if os.path.exists(abas):
        texts["abas"] = open(abas).read()
    lim = os.path.join(root, UNITS_REL, unit, "LIMITATIONS.md")
    if os.path.exists(lim):
        sec = open(lim).read()
        m = re.search(r"## adabasic(.*?)(?=\n## |\Z)", sec, re.S)
        texts["limitations-adabasic"] = m.group(1) if m else ""
    texts["ledger-disclosure"] = row.get("disclosure") or ""
    texts["ledger-notes"] = row.get("notes") or ""
    return texts


def frac(s):
    m = re.match(r"^(\d+)/(\d+)$", (s or "").strip())
    return (int(m.group(1)), int(m.group(2))) if m else None


def check_ledger_prose_counts(u, row):
    """r33 B2: counts restated in the ledger prose must be parts of the
    recorded wholes. A row-count claim bigger than rows_tested, an
    `N/M` fraction with N > M or M > rows_tested, or disclosed-group
    `xN` enumerations summing past disclosed, is a false tally in
    prose (the review's M9b and dropped-row #25); the battery, ledger
    and docstring can all agree while the record over-claims."""
    rt = row.get("rows_tested") or 0
    dis = row.get("disclosed") or 0
    text = ((row.get("disclosure") or "") + "\n"
            + (row.get("notes") or ""))
    for m in re.finditer(r"(\d+) original-shaped rows", text):
        if int(m.group(1)) > rt:
            fail(u, "ledger-prose-count",
                 "%s original-shaped rows exceeds rows_tested %d"
                 % (m.group(1), rt))
    for m in re.finditer(r"(\d+)/(\d+)", text):
        a, b = int(m.group(1)), int(m.group(2))
        if a > b or b > rt:
            fail(u, "ledger-prose-count",
                 "fraction %s/%s is not a part of rows_tested %d"
                 % (m.group(1), m.group(2), rt))
    for m in re.finditer(r"all (\d+) (?:accept|reject)", text):
        if int(m.group(1)) > rt:
            fail(u, "ledger-prose-count",
                 "all %s rows exceeds rows_tested %d" % (m.group(1), rt))
    disclosed_groups = [int(m.group(1)) for m in
                        re.finditer(r"x(\d+)\s+disclosed", text)]
    if sum(disclosed_groups) > dis:
        fail(u, "ledger-prose-count",
             "disclosed groups x%s sum to %d, ledger disclosed is %d"
             % ("+x".join(m.group(1) for m in
                          re.finditer(r"x(\d+)\s+disclosed", text)),
                sum(disclosed_groups), dis))


def check_row(root, row, fetch, batteries):
    u = row.get("unit")
    udir = os.path.join(root, UNITS_REL, u or "")
    if not u or not os.path.isdir(udir):
        fail(u or "?", "unit-dir", "missing unit dir %s" % udir)
        return
    cls = row.get("class")
    if cls not in CLASSES:
        fail(u, "class", "unknown class %r" % cls)
        return
    abas = os.path.join(udir, u + ".abas")
    srcmd = os.path.join(udir, "SOURCE.md")
    lim = os.path.join(udir, "LIMITATIONS.md")
    for p, name in ((abas, ".abas"), (srcmd, "SOURCE.md"), (lim, "LIMITATIONS.md")):
        if not os.path.exists(p):
            fail(u, "unit-files", "missing %s" % name)
    if not os.path.exists(abas) or not os.path.exists(srcmd):
        return
    hdr = parse_header(abas)
    scommit, ssha, spath = parse_source_md(srcmd)
    orig = row.get("original") or {}
    # --- rule B: header == SOURCE.md == ledger, well-formed ---
    for label, val in (("header-commit", hdr.get("source-commit")),
                       ("ledger-commit", orig.get("commit"))):
        if not val or not HEX40.match(val):
            fail(u, "commit-shape", "%s %r not well-formed 40-hex" % (label, val))
    for label, val in (("header-sha256", hdr.get("source-sha256")),):
        if not val or not HEX64.match(val):
            fail(u, "sha-shape", "%s %r not well-formed 64-hex" % (label, val))
    if not scommit:
        fail(u, "source-md", "SOURCE.md has no Pinned commit")
    if not ssha:
        fail(u, "source-md", "SOURCE.md has no Source sha256")
    if not spath:
        fail(u, "source-md", "SOURCE.md has no Source path")
    if hdr.get("source-commit") != scommit:
        fail(u, "header-sourcemd", "header commit %s != SOURCE.md %s"
             % (hdr.get("source-commit"), scommit))
    if hdr.get("source-sha256") != ssha:
        fail(u, "header-sourcemd", "header sha256 %s != SOURCE.md %s"
             % (hdr.get("source-sha256"), ssha))
    if hdr.get("source-path") != spath:
        fail(u, "header-sourcemd", "header path %s != SOURCE.md %s"
             % (hdr.get("source-path"), spath))
    if orig.get("commit") != scommit:
        fail(u, "ledger-sourcemd", "ledger commit %s != SOURCE.md %s"
             % (orig.get("commit"), scommit))
    if orig.get("path") != spath:
        fail(u, "ledger-sourcemd", "ledger path %s != SOURCE.md %s"
             % (orig.get("path"), spath))
    # --- rule C: fetch provenance ---
    frec = fetch.get(u)
    if frec is None:
        fail(u, "provenance", "no fetch-manifest record")
    else:
        if (frec.get("repo"), frec.get("commit"), frec.get("path")) != \
           (orig.get("repo"), orig.get("commit"), orig.get("path")):
            fail(u, "provenance", "fetch pin %s@%s:%s != ledger %s@%s:%s"
                 % (frec.get("repo"), (frec.get("commit") or "")[:12],
                    frec.get("path"), orig.get("repo"),
                    (orig.get("commit") or "")[:12], orig.get("path")))
        blob = (frec.get("blob_sha") or "")
        if not HEX40.match(blob):
            fail(u, "provenance", "fetch blob_sha %r not well-formed" % blob)
        if (orig.get("blob_sha") or "") != blob:
            fail(u, "provenance", "ledger blob_sha %r != fetched %r"
                 % (orig.get("blob_sha"), blob))
        if (frec.get("sha256") or "") != ssha:
            fail(u, "provenance", "fetched sha256 %s != SOURCE.md %s"
                 % (frec.get("sha256"), ssha))
    # --- tally fields parse for every row ---
    rt = row.get("rows_tested")
    am = frac(row.get("accepts_matched"))
    rm = frac(row.get("rejects_matched"))
    # r32 B6: original/artifact accept/reject denominators (0 for gaps).
    for field in ("original_accepts", "artifact_accepts",
                  "original_rejects", "artifact_rejects"):
        v = row.get(field)
        if not isinstance(v, int) or v < 0:
            fail(u, "tally", "%s=%r not a non-negative int" % (field, v))
    if not isinstance(rt, int) or rt < 0:
        fail(u, "tally", "rows_tested %r not a non-negative int" % rt)
    if am is None or rm is None:
        fail(u, "tally", "accepts_matched=%r rejects_matched=%r do not parse a/b"
             % (row.get("accepts_matched"), row.get("rejects_matched")))
    elif am[0] > am[1] or rm[0] > rm[1]:
        fail(u, "tally", "matched exceeds tested")
    dis = row.get("disclosed", 0)
    if not isinstance(dis, int) or dis < 0:
        fail(u, "tally", "disclosed=%r not a non-negative int" % dis)
        dis = 0
    elif am[1] + rm[1] + dis != rt:
        fail(u, "tally", "rows_tested=%d != accepts %s + rejects %s + disclosed %d"
             % (rt, row.get("accepts_matched"), row.get("rejects_matched"), dis))
    if row.get("dflt_o1_agree") is not True:
        fail(u, "tally", "dflt_o1_agree is not true")
    if not (row.get("disclosure") or "").strip():
        fail(u, "tally", "empty disclosure")
    if cls in ("FAITHFUL", "PARTIAL"):
        check_ledger_prose_counts(u, row)
        check_faithful_partial(root, row, u, hdr, orig, am, rm, rt, batteries)
    else:
        check_gap(root, row, u, udir)
    # --- rule E (all classes): no forbidden text in adabasic record ... ---
    # ... is enforced for RECORDED-GAP inside check_gap; FAITHFUL/PARTIAL
    # records describe measured verdicts, where accept language is evidence.


ENCODER_LINE_RE = re.compile(
    r"^#\s+(datum|redeemer):\s+(\S+?):(\d+)-(\d+)\s+KIND\s+(\S.*\S|\S)\s*$",
    re.M)
ENCODER_NONE_RE = re.compile(r"^#\s+(datum|redeemer):\s+none\s*(\((.+)\))?\s*$")
ENCODER_UNKNOWN_RE = re.compile(r"^#\s+(datum|redeemer):\s+unknown\s*(\((.+)\))?\s*$")
DIRECTIVE_RE = re.compile(
    r"^#\s+(datum|redeemer|WIRE-DATUM|WIRE-REDEEMER|row\s+\d+\s*:)\b")
# A none/unknown reason must prove itself with a cite into the fetched
# original (<orig-basename>:<line>); bare "none", a reason without a
# cite, or a cite to another file fails (r30 B6: headers must name a
# real encoder or a reason rooted in the original).
def encoder_reason_ok(reason, base):
    m = re.search(r"([A-Za-z0-9_./-]+\.[A-Za-z0-9+]+)\:(\d+)", reason or "")
    return bool(m) and os.path.basename(m.group(1)) == base


def unknown_encoder_ok(reason, base):
    """r32 B7 (review r30 #21): an unknown ENCODER lives outside the
    fetched original (an unpinned import), so its reason must name that
    other file — with evidence, not just a pointer. The file may be
    named with or without a line (lib/storage/types.ak); what fails is
    a reason citing only the original itself.
    r33 B2 (review r32 M12): the reason must also state the import
    mechanism and where the body lives relative to the fetched bytes
    (imported/pinned/unpinned, outside the fetched bytes, dependency).
    A bare "see <foreign>:<line>" with filler evidence ("evidence:
    none") names a file but proves no unpinned import."""
    files = re.findall(r"[A-Za-z0-9_./-]+\.(?:ak|py|hs|ts|js|scala|java|"
                       r"plutus|json|cabal)(?:\:\d+(?:-\d+)?)?",
                       reason or "")
    foreign = [f for f in files if os.path.basename(re.split(r":", f)[0])
               != base]
    if not foreign or not encoder_reason_has_evidence(reason):
        return False
    return bool(re.search(r"import|pinn|unpinned|fetch|outside|depend",
                          reason or "", re.I))


def encoder_reason_has_evidence(reason):
    """A none/unknown reason must state evidence, not just point at a
    line: strip every <file>:<line> cite and punctuation; a bare cite
    leaves nothing (r31 B6: 'unknown (vesting.py:1)' explains nothing)."""
    rest = re.sub(r"[A-Za-z0-9_./-]+\.[A-Za-z0-9+]+\:\d+(?:-\d+)?",
                  "", reason or "")
    rest = re.sub(r"[\s()\[\],;:\"]+", "", rest)
    return bool(rest)

# Rule G (r30 B6): dual-verdict rows are 6-tuples carrying the fed wire:
# ("<name>", <data-expr>, <datum-expr>, <redeemer-expr>, "<orig>", "<art>")
#   # <orig-base>:<line> <why>
# <datum-expr>/<redeemer-expr> are the exact Data objects fed (None when the
# row carries no datum); the harness prints their computed wire shapes per
# row and --reverify compares them against the WIRE declaration below.
DUAL_ROW_RE = re.compile(
    r'^\s*\("[^"]*",\s*.+,\s*.+,\s*.+,\s*"(accept|reject)",\s*"(accept|reject)"\)\s*,?\s*(?:#.*)?$')
NO_ACCEPT_RE = re.compile(
    r"^#\s+ORIGINAL-NO-ACCEPT:\s+(\S+?):(\d+)(?:-(\d+))?\s+(\S.*\S|\S)\s*$")
def kind_tag_numbers(kind):
    """Every datum-tag spelling in a KIND line: `Constr n` and
    `CONSTR_ID n` (CU-236 spells its datum KIND the pyscc way)."""
    return set(re.findall(r"(?:Constr\s+|CONSTR_ID\s+)(\d+)", kind or ""))


# B6 wire-shape declaration: the ORIGINAL's datum/redeemer wire values the
# rows must feed. Shapes separated by "|"; Constr tags/arity list explicit
# alternatives (no "*" wildcard: every fed tag is named); "none" for
# datum-less rows and non-spending purposes (no datum fed in script-info).
#   # WIRE-DATUM: Constr(tags=0|1;arity=4)|none @ storage.ak:11
#   # WIRE-REDEEMER: Constr(tags=0;arity=0)|int @ vesting.py:31-32
WIRE_RE = re.compile(
    r"^#\s+WIRE-(DATUM|REDEEMER):\s*(.+?)\s+@\s*(\S+?):(\d+)(?:-(\d+))?\s*$")
WIRE_SHAPE_RE = re.compile(
    r"^(Constr\(tags=[\d|]+;arity=[\d|]+\)|none|bytes|int|list|map)$")
ROW_LINE_RE = re.compile(
    r"^ROW\s+(\S+)\t(.*)\tdatum=(\S+)\s+datumobj=(\S+)\s+redeemer=(\S+)\s+"
    r"fedredeemer=(\S+)\s+"
    r"original_verdict=(accept|reject)\s+artifact_verdict=(accept|reject)\s+"
    r"dflt=(\S+)\s+o1=(\S+)(.*)$", re.M)
RESULT_LINE_RE = re.compile(
    r"^BATTERY-RESULT:\s+(\S+)\s+(PASS|FAIL)\s+rows=(\d+)\s+b=(\d+)\s+"
    r"d=(\d+)\s+disclosed=(\d+)\s+dflt_o1_agree=(\S+)\s*$", re.M)


def parse_wire(txt, u, orig):
    """Parse # WIRE-DATUM: / # WIRE-REDEEMER: declarations. Returns
    {"DATUM": [shapes], "REDEEMER": [shapes]} or None (fail recorded)."""
    base = os.path.basename(orig.get("path") or "")
    wire = {}
    for line in txt.splitlines():
        m = WIRE_RE.match(line)
        if not m:
            continue
        which, shapes, efile = m.group(1), m.group(2), m.group(3)
        if efile != base:
            fail(u, "battery-wire",
                 "WIRE-%s cite file %r != original %r" % (which, efile, base))
            return None
        parts = [s.strip() for s in _split_shapes(shapes)]
        if not parts or any(not WIRE_SHAPE_RE.match(p) for p in parts):
            fail(u, "battery-wire",
                 "WIRE-%s malformed shapes %r" % (which, shapes))
            return None
        wire[which] = parts
    for which in ("DATUM", "REDEEMER"):
        if which not in wire:
            fail(u, "battery-wire", "battery header names no WIRE-%s" % which)
            return None
    return wire


def _split_shapes(shapes):
    """Split a WIRE shape list on top-level "|" (not inside parens)."""
    parts, depth, cur = [], 0, ""
    for ch in shapes:
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth = max(0, depth - 1)
        if ch == "|" and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return parts


def wire_shape_ok(actual, declared):
    """Check one runtime wire shape against declared WIRE shape alternatives."""
    for shape in declared:
        if shape in ("bytes", "int", "none", "list", "map"):
            if actual == shape or actual.startswith(shape + ":"):
                return True
            continue
        m = re.match(r"^Constr\(tags=([^;]+);arity=([^)]+)\)$", shape)
        if m and actual.startswith("Constr:"):
            try:
                _, tag, arity = actual.split(":")
            except ValueError:
                continue
            tags = m.group(1).split("|")
            arities = m.group(2).split("|")
            if (tag in tags or "*" in tags) and (arity in arities
                                                 or "*" in arities):
                return True
    return False


def load_capability_probes(root):
    """Read the capability-probe manifest.

    Returns [(tag, probe, refusal, control, detail)]. r32 B7: every
    entry names its known-good control twin (compiled first; an
    inconclusive control fails the gate) and the refusal detail
    substring (the missing construct's name — a same-code typo fails
    the pin)."""
    path = os.path.join(root, CAPABILITY_PROBES_REL, CAPABILITY_MANIFEST)
    if not os.path.exists(path):
        fail("-", "capability-manifest", "missing %s" % path)
        return []
    entries = []
    for i, line in enumerate(open(path, encoding="utf-8")):
        line = line.strip()
        if not line:
            continue
        try:
            e = json.loads(line)
        except ValueError:
            fail("-", "capability-manifest", "line %d not JSON" % (i + 1))
            continue
        if not e.get("tag") or not e.get("probe") or not e.get("refusal"):
            fail("-", "capability-manifest",
                 "line %d needs tag/probe/refusal" % (i + 1))
            continue
        if not e.get("control") or not e.get("detail"):
            fail("-", "capability-manifest",
                 "line %d needs control/detail (r32 B7)" % (i + 1))
            continue
        entries.append((e["tag"], e["probe"], e["refusal"], e["control"],
                        e["detail"]))
    return entries


def load_capability_positives(root):
    """Read the positive-probe manifest (r32 B8: correct-spelling twins
    that must COMPILE at default and -O1).

    Returns [(tag, probe, detail)]."""
    path = os.path.join(root, CAPABILITY_PROBES_REL, POSITIVE_MANIFEST)
    if not os.path.exists(path):
        fail("-", "capability-manifest", "missing %s" % path)
        return []
    entries = []
    for i, line in enumerate(open(path, encoding="utf-8")):
        line = line.strip()
        if not line:
            continue
        try:
            e = json.loads(line)
        except ValueError:
            fail("-", "capability-manifest",
                 "line %d not JSON" % (i + 1))
            continue
        if not e.get("tag") or not e.get("probe") or not e.get("detail"):
            fail("-", "capability-manifest",
                 "line %d needs tag/probe/detail (r32 B8)" % (i + 1))
            continue
        entries.append((e["tag"], e["probe"], e["detail"]))
    return entries


def check_capability_manifest(root, rows, entries, positives=()):
    """Static half: probes tracked, refusal codes well-formed, every tag
    cited by at least one RECORDED-GAP adabasic section (relevance)."""
    if not entries:
        fail("-", "capability-manifest", "no probe entries")
        return
    cited = set()
    for r in rows:
        if r.get("class") != "RECORDED-GAP":
            continue
        try:
            sec = open(os.path.join(
                root, "examples/corpus-idiomatic/cardano-2026-08-29",
                r["unit"], "LIMITATIONS.md"), encoding="utf-8").read()
        except FileNotFoundError:
            continue
        m = re.search(r"## adabasic(.*?)(?=\n## |\Z)", sec, re.S)
        cited.update(re.findall(r"ABA-\d+", m.group(1) if m else ""))
    seen = set()
    for tag, probe, refusal, control, detail in entries:
        if (tag, probe) in seen:
            fail("-", "capability-manifest",
                 "duplicate probe %s for %s" % (probe, tag))
        seen.add((tag, probe))
        # r33 B2: a control twin must test the same contract (optionally
        # suffixed Control). A trivial unrelated program as the control
        # (the review's M6) proves nothing about the probe's construct.
        # r33 B3: existence is checked FIRST with fail (a missing probe
        # or control must fail the gate; silently continuing is fail-open).
        ppath = os.path.join(root, CAPABILITY_PROBES_REL, probe)
        if not os.path.exists(ppath):
            fail("-", "capability-manifest", "probe file missing: %s" % probe)
            continue
        cpath = os.path.join(root, CAPABILITY_PROBES_REL, control)
        if not os.path.exists(cpath):
            fail("-", "capability-manifest",
                 "control twin missing: %s" % control)
            continue
        try:
            pcode = open(ppath, encoding="utf-8").read()
            ccode = open(cpath, encoding="utf-8").read()
        except OSError as e:
            fail("-", "capability-manifest",
                 "probe/control unreadable: %s" % e)
            continue
        pname = re.search(r"(?m)^CONTRACT\s+(\S+)", pcode)
        cname = re.search(r"(?m)^CONTRACT\s+(\S+)", ccode)
        if (not pname or not cname
                or cname.group(1) not in (pname.group(1),
                                          pname.group(1) + "Control")):
            fail(control, "probe-control",
                 "control contract %s is not the probe contract %s (+Control)"
                 % (cname.group(1) if cname else None,
                    pname.group(1) if pname else None))
        if not detail or len(detail) < 8:
            fail("-", "capability-manifest",
                 "probe %s detail %r is not a refusal substring" % (probe,
                                                                    detail))
        if not re.match(r"^\[ABAS-[A-Za-z0-9-]+\]$", refusal):
            fail("-", "capability-manifest",
                 "probe %s refusal %r not an [ABAS-...] code" % (probe,
                                                                  refusal))
        if tag not in cited:
            fail("-", "capability-manifest",
                 "probe tag %s cited by no RECORDED-GAP adabasic section"
                 % tag)
    # r31 B6: per-claim pinning. A bare tag cite leaves the pinning probe
    # implicit, so dropping that probe's manifest entry passes silently.
    # Gap sections pin claims by probe FILENAME (e.g. ABA-20-let.abas);
    # every filename cite must resolve to a manifest entry, and every
    # manifest probe must be filename-cited by at least one gap section.
    probes_by_file = {probe: (tag, refusal)
                      for tag, probe, refusal, _ctl, _det in entries}
    # r32 B8: positive (must-compile) probes resolve filename cites too.
    for ptag, pprobe, _pdet in positives:
        if pprobe in probes_by_file:
            fail(pprobe, "probe-coverage",
                 "positive probe %s collides with a refusal probe file"
                 % pprobe)
        probes_by_file[pprobe] = (ptag, None)
    cited_files = set()
    for r in rows:
        # Filename pins live in any unit's adabasic section (batteries pin
        # their own claims too, e.g. CU-022's sha3 bullet).
        try:
            sec = open(os.path.join(
                root, "examples/corpus-idiomatic/cardano-2026-08-29",
                r["unit"], "LIMITATIONS.md"), encoding="utf-8").read()
        except FileNotFoundError:
            continue
        m = re.search(r"## adabasic(.*?)(?=\n## |\Z)", sec, re.S)
        cited_files.update(re.findall(r"ABA-[A-Za-z0-9-]+\.abas",
                                      m.group(1) if m else ""))
    for f in sorted(cited_files):
        if f not in probes_by_file:
            fail(f, "probe-coverage",
                 "gap cites probe file %s with no manifest entry" % f)
    for _tag, probe, _refusal, _ctl, _det in entries:
        if probe not in cited_files:
            fail(probe, "probe-relevance",
                 "probe %s filename-cited by no gap adabasic section"
                 % probe)


def check_capability_positives(root, rows, positives):
    """Static half (r32 B8): every positive probe file exists, its tag is
    cited by at least one RECORDED-GAP adabasic section, and its filename
    is filename-cited by at least one RECORDED-GAP adabasic section
    (per-claim pinning, mirroring the refusal-probe rule)."""
    if not positives:
        fail("-", "capability-manifest", "no positive probe entries")
        return
    gap_secs = []
    for r in rows:
        if r.get("class") != "RECORDED-GAP":
            continue
        try:
            sec = open(os.path.join(
                root, "examples/corpus-idiomatic/cardano-2026-08-29",
                r["unit"], "LIMITATIONS.md"), encoding="utf-8").read()
        except FileNotFoundError:
            continue
        m = re.search(r"## adabasic(.*?)(?=\n## |\Z)", sec, re.S)
        gap_secs.append(m.group(1) if m else "")
    seen = set()
    for tag, probe, detail in positives:
        if (tag, probe) in seen:
            fail("-", "capability-manifest",
                 "duplicate positive probe %s for %s" % (probe, tag))
        seen.add((tag, probe))
        # r33 B2: the positive probe's CODE (not its comments) must use
        # every construct its detail names. A trivial program in place
        # of the probe (the review's M5) compiles but proves none of
        # the claimed capability. Words the detail marks missing are
        # exempt (the live compile proves their absence).
        # r33 B3: a missing positive probe must fail loudly, not skip.
        ppath = os.path.join(root, CAPABILITY_PROBES_REL, probe)
        if not os.path.exists(ppath):
            fail("-", "capability-manifest",
                 "positive probe file missing: %s" % probe)
            continue
        try:
            code = "\n".join(
                line for line in open(
                    ppath, encoding="utf-8").read().splitlines()
                if not line.startswith("'"))
        except OSError as e:
            fail("-", "capability-manifest",
                 "positive probe unreadable: %s" % e)
            continue
        exempt = set()
        for m in re.finditer(r"[A-Z][A-Z0-9_]{2,}", detail):
            window = detail[max(0, m.start() - 40):m.end() + 40]
            if re.search(r"missing|without|absent|refus\w*|\bno\b",
                         window, re.I):
                exempt.add(m.group(0))
        for tok in sorted(set(re.findall(r"[A-Z][A-Z0-9_]{2,}",
                                         detail)) - exempt):
            if tok not in code:
                fail(probe, "probe-construct",
                     "positive probe code lacks its detail construct %r"
                     % tok)
        if not detail or len(detail) < 8:
            fail("-", "capability-manifest",
                 "positive probe %s detail %r too short" % (probe, detail))
        if not any(re.search(r"(?<![A-Za-z0-9-])" + re.escape(tag)
                             + r"(?![A-Za-z0-9-])", s) for s in gap_secs):
            fail("-", "capability-manifest",
                 "positive probe tag %s cited by no RECORDED-GAP section"
                 % tag)
        if not any(probe in s for s in gap_secs):
            fail(probe, "probe-relevance",
                 "positive probe %s filename-cited by no RECORDED-GAP section"
                 % probe)


def check_dual_verdict_rows(u, cls, txt, row):
    """Rule G: reconcile dual-verdict battery rows with the ledger."""
    base = os.path.basename((row.get("original") or {}).get("path") or "")
    pairs = []
    for line in txt.splitlines():
        m = DUAL_ROW_RE.match(line)
        if m:
            pairs.append((m.group(1), m.group(2)))
            # r33 B2: a row name that states the source's own verdict
            # ("(source ACCEPT...)" / "(source REJECT...)", including the
            # "(source-intent ...)" spelling) must agree with the row's
            # orig label. Relabelling orig while keeping the name (the
            # review's #23 and artifact-label lies) fails here.
            nm = re.match(r'^\s*\("([^"]*)"', line)
            name = nm.group(1) if nm else ""
            for marker, want in (("(source ACCEPT", "accept"),
                                 ("(source REJECT", "reject"),
                                 ("(source-intent ACCEPT", "accept"),
                                 ("(source-intent REJECT", "reject")):
                if marker in name and m.group(1) != want:
                    fail(u, "dual-name-orig",
                         "row %.60s names %s but labels orig %s"
                         % (name, marker[1:], m.group(1)))
            if base and not re.search(r"(?<![A-Za-z0-9_./-])" + re.escape(base) + r":\d+", line):
                fail(u, "dual-cite",
                     "dual row lacks a %s:<line> oracle cite: %.80s"
                     % (base, line.strip()))
    if not pairs:
        fail(u, "dual-rows",
             "FAITHFUL/PARTIAL battery has no dual-verdict 6-tuple rows; "
             "migrate to (name, data, datum, redeemer, orig, art)")
        return False
    b = sum(1 for o, a in pairs if o == "accept" and a == "accept")
    d = sum(1 for o, a in pairs if o == "reject" and a == "reject")
    disclosed = sum(1 for o, a in pairs if o != a)
    oA = sum(1 for o, a in pairs if o == "accept")
    aA = sum(1 for o, a in pairs if a == "accept")
    oR = sum(1 for o, a in pairs if o == "reject")
    aR = sum(1 for o, a in pairs if a == "reject")
    if row.get("accepts_matched") != "%d/%d" % (b, b):
        fail(u, "dual-tally", "accepts_matched %r != dual rows %d/%d"
             % (row.get("accepts_matched"), b, b))
    if row.get("rejects_matched") != "%d/%d" % (d, d):
        fail(u, "dual-tally", "rejects_matched %r != dual rows %d/%d"
             % (row.get("rejects_matched"), d, d))
    # r32 B6: the ledger states original-vs-artifact agreement truly:
    # original_accepts/artifact_accepts (and rejects) are the battery's
    # static orig/art label counts; the agreement columns (b/b, d/d)
    # are the honored overlap. A reader of "4/4" alone infers every
    # original accept matched; the orig/art columns give the denominator.
    if row.get("original_accepts") != oA:
        fail(u, "dual-tally", "original_accepts %r != orig accept labels %d"
             % (row.get("original_accepts"), oA))
    if row.get("artifact_accepts") != aA:
        fail(u, "dual-tally", "artifact_accepts %r != artifact accept labels %d"
             % (row.get("artifact_accepts"), aA))
    if row.get("original_rejects") != oR:
        fail(u, "dual-tally", "original_rejects %r != orig reject labels %d"
             % (row.get("original_rejects"), oR))
    if row.get("artifact_rejects") != aR:
        fail(u, "dual-tally", "artifact_rejects %r != artifact reject labels %d"
             % (row.get("artifact_rejects"), aR))
    if row.get("disclosed", 0) != disclosed:
        fail(u, "dual-tally", "disclosed %r != dual diff rows %d"
             % (row.get("disclosed"), disclosed))
    if row.get("rows_tested") != b + d + disclosed:
        fail(u, "dual-tally", "rows_tested %r != %d+%d+%d"
             % (row.get("rows_tested"), b, d, disclosed))
    # r31 B6: the battery docstring states the same denominators a
    # second time in prose ("denominators count honored rows only:
    # acc=A/B rej=C/D disclosed=E rows=N."). A liar that flips row
    # labels but leaves the prose (or vice versa) disagrees with
    # itself here; the prose is the human-review surface.
    m = re.search(r"denominators count honored rows only:\s*"
                  r"acc=(\d+)/\d+\s*rej=(\d+)/\d+\s*disclosed=(\d+)\s*"
                  r"rows=(\d+)", txt)
    if m and (b, d, disclosed, b + d + disclosed) != (
            int(m.group(1)), int(m.group(2)),
            int(m.group(3)), int(m.group(4))):
        fail(u, "dual-docstring",
             "docstring denominators acc=%s rej=%s disclosed=%s rows=%s "
             "!= live rows b=%d d=%d D=%d rows=%d"
             % (m.group(1), m.group(2), m.group(3), m.group(4),
                b, d, disclosed, b + d + disclosed))
    if cls == "FAITHFUL" and disclosed:
        fail(u, "dual-faithful", "FAITHFUL with %d disclosed diff rows" % disclosed)
    if not any(o == "accept" and a == "accept" for o, a in pairs):
        base = os.path.basename((row.get("original") or {}).get("path") or "")
        ok = False
        for line in txt.splitlines():
            m = NO_ACCEPT_RE.match(line)
            if m and m.group(1) == base:
                ok = True
        if not ok:
            fail(u, "dual-golden",
                 "no honored original-shaped accept row and no "
                 "ORIGINAL-NO-ACCEPT: <%s>:<lines> <reason>" % base)
    return True


def check_battery_encoder(u, txt, orig):
    """Rule D4 (r29 ADDENDUM 16): the battery header names the original
    type definitions that fix the datum/redeemer wire encoding, and at
    least one row cite falls inside each ENCODER range (rows trace to
    the encoder, not just to behavior lines)."""
    base = os.path.basename(orig.get("path") or "")
    enc = {}
    lines = txt.splitlines()
    for i, line in enumerate(lines):
        m = ENCODER_LINE_RE.match(line)
        if m:
            enc[m.group(1)] = (m.group(2), int(m.group(3)), int(m.group(4)),
                               m.group(5))
            continue
        m = ENCODER_NONE_RE.match(line)
        if m:
            reason = (m.group(3) or "").strip()
            if not reason and i + 1 < len(lines):
                nxt = lines[i + 1].strip()
                if nxt.startswith("#") and not DIRECTIVE_RE.match(nxt):
                    reason = nxt[1:].strip().strip("()")
            if not encoder_reason_ok(reason, base):
                fail(u, "battery-encoder",
                     "ENCODER %s none without reason citing %s:<line>"
                     % (m.group(1), base))
            elif not encoder_reason_has_evidence(reason):
                fail(u, "battery-encoder",
                     "ENCODER %s none reason is a bare cite, not evidence"
                     % m.group(1))
            enc[m.group(1)] = None
            continue
        # unknown: the encoder lives outside the fetched original
        # (unpinned import); the unit is PARTIAL with the gap disclosed,
        # and the human round verifies the claim once.
        # r32 B7 (review r30 #21): the evidence must name the unpinned
        # import file itself — a reason citing only the original
        # ("no idea, see vesting.py:1") is an unevidenced claim, not an
        # unpinned import.
        m = ENCODER_UNKNOWN_RE.match(line)
        if m:
            reason = (m.group(3) or "").strip()
            if not unknown_encoder_ok(reason, base):
                fail(u, "battery-encoder",
                     "ENCODER %s unknown without reason citing the unpinned "
                     "import file (not the original %s) with evidence"
                     % (m.group(1), base))
            enc[m.group(1)] = None
    for which in ("datum", "redeemer"):
        if which not in enc:
            fail(u, "battery-encoder", "header names no ENCODER %s range" % which)
            continue
        rng = enc[which]
        if rng is None:
            continue
        efile, start, end, kind = rng
        if efile != base:
            fail(u, "battery-encoder",
                 "ENCODER %s file %r != original %r" % (which, efile, base))
        if start <= 0 or end < start:
            fail(u, "battery-encoder",
                 "ENCODER %s range %d-%d malformed" % (which, start, end))
        if not kind.strip():
            fail(u, "battery-encoder", "ENCODER %s names no KIND" % which)
    # r31 B6: a KIND line pins the original's encoder site, and WIRE
    # pins the same site's allowed shapes: same file (enforced above)
    # and overlapping ranges, or one of the two cites is stale.
    wire_cites = {}
    wire_shapes = {}
    for m in re.finditer(
            r"^#\s+WIRE-(DATUM|REDEEMER):\s+(.+?)\s+@\s*(\S+?):(\d+)(?:-(\d+))?\s*$",
            txt, re.M):
        wire_cites[m.group(1).lower()] = (m.group(3), int(m.group(4)),
                                          int(m.group(5) or m.group(4)))
        wire_shapes[m.group(1).lower()] = m.group(2)
    for which in ("datum", "redeemer"):
        rng = enc.get(which)
        if rng is None or which not in wire_cites:
            continue
        efile, start, end, kind = rng
        wfile, wlo, whi = wire_cites[which]
        if wfile != efile or not (start <= whi and wlo <= end):
            fail(u, "battery-encoder",
                 "ENCODER %s range %s:%d-%d does not overlap WIRE-%s cite %s:%d-%d"
                 % (which, efile, start, end, which.upper(), wfile, wlo, whi))
        # r31 B6: every Constr tag the KIND line names as the
        # original's encoding must be a legal WIRE tag. Naming a
        # WIRE-foreign tag (or none the rows feed, caught live by
        # ENCODER-unfed) means the KIND pin is false.
        # r33 B2: every datum-tag spelling counts, including the
        # pyscc-style `CONSTR_ID n` (CU-236) and mixed
        # `Constr n ... (CONSTR_ID)` lines.
        kind_tags = kind_tag_numbers(kind)
        allowed = set()
        for tm in re.finditer(r"tags=([^;\)\s]+)",
                              wire_shapes.get(which, "")):
            allowed.update(tm.group(1).split("|"))
        if kind_tags - allowed:
            fail(u, "battery-encoder",
                 "ENCODER %s KIND tag(s) %s not in WIRE-%s tags %s"
                 % (which, sorted(kind_tags - allowed),
                    which.upper(), sorted(allowed)))
    # row cites: `# row N: <file>:<line>[-<line>]`
    cites = []
    for m in re.finditer(r"^#\s+row\s+\d+:\s+(\S+?):(\d+)(?:-(\d+))?\s*$",
                         txt, re.M):
        lo, hi = int(m.group(2)), int(m.group(3) or m.group(2))
        cites.append((m.group(1), lo, hi))
    for which in ("datum", "redeemer"):
        rng = enc.get(which)
        if rng is None:
            continue
        efile, start, end, _kind = rng
        if not any(f == efile and lo <= end and hi >= start
                   for f, lo, hi in cites):
            fail(u, "battery-encoder",
                 "no row cite falls inside ENCODER %s range %s:%d-%d"
                 % (which, efile, start, end))


def battery_src_value(u, txt):
    """Evaluate the battery's SRC assignment to a repo-relative path.

    SRC is built as os.path.join(W, <rel...>) with UNIT bound to the
    unit id; only os.path.join, string literals, UNIT and W are allowed.
    Anything else (a second program path, concatenation tricks) fails."""
    import ast as _ast
    m = re.search(r"(?m)^SRC\s*=(.*)$", txt)
    if not m:
        return None
    try:
        node = _ast.parse(m.group(1).strip(), mode="eval").body
    except SyntaxError:
        return None

    def ev(n):
        if isinstance(n, _ast.Constant) and isinstance(n.value, str):
            return n.value
        if isinstance(n, _ast.Name) and n.id == "UNIT":
            return u
        if isinstance(n, _ast.Name) and n.id == "W":
            return ""
        if isinstance(n, _ast.BinOp) and isinstance(n.op, _ast.Add):
            return ev(n.left) + ev(n.right)
        if (isinstance(n, _ast.Call) and isinstance(n.func, _ast.Attribute)
                and n.func.attr == "join"
                and isinstance(n.func.value, _ast.Attribute)
                and n.func.value.attr == "path"
                and isinstance(n.func.value.value, _ast.Name)
                and n.func.value.value.id == "os"
                and not n.keywords):
            parts = [p for p in (ev(a) for a in n.args) if p != ""]
            out = parts[0]
            for p in parts[1:]:
                out = out.rstrip("/") + "/" + p.lstrip("/")
            return out
        raise ValueError("non-literal SRC")

    try:
        return ev(node)
    except ValueError:
        return None


def check_battery_source(u, txt):
    """r32 B7: the battery must run the release pipeline, not print it.

    A battery that stubs the runner via setattr (review r31 N2), points
    SRC at another source (N3) or EXE at another compiler (N4), or
    prints its own ROW/BATTERY-RESULT lines (N11) proves only what it
    chooses to print. The source must import the shared harness and
    call its entry points, pin the release CLI and the unit-source
    root literally, name no other .abas file, and contain no runner
    surgery or result-line printing (only battery_lib prints those).

    r33 B2: the SRC assignment must evaluate to EXACTLY the unit's own
    .abas path (a suffix-matching twin elsewhere in the tree no longer
    passes), and the battery must call compile_levels exactly once (a
    second compile of another program runs nothing the gate trusts)."""
    if "battery_lib" not in txt:
        fail(u, "battery-harness", "battery imports no shared battery_lib")
    if "compile_levels(" not in txt:
        fail(u, "battery-harness", "battery never calls compile_levels")
    if "run_cases(" not in txt:
        fail(u, "battery-harness", "battery never calls run_cases")
    if txt.count("compile_levels(") != 1:
        fail(u, "battery-harness",
             "battery calls compile_levels %d times, want exactly 1"
             % txt.count("compile_levels("))
    if "_build/install/default/bin/adabasic" not in txt:
        fail(u, "battery-harness",
             "battery pins no release CLI _build/install/default/bin/adabasic")
    if "examples/corpus-idiomatic/cardano-2026-08-29" not in txt:
        fail(u, "battery-harness", "battery pins no unit source root")
    if 'UNIT = "%s"' % u not in txt:
        fail(u, "battery-source",
             "battery declares no UNIT = %r literal" % u)
    abases = set(os.path.basename(p) for p in re.findall(r"[\w./-]+\.abas", txt))
    for base in sorted(abases):
        if base != u + ".abas":
            fail(u, "battery-source",
                 "battery names non-unit source %r" % base)
    want_src = ("examples/corpus-idiomatic/cardano-2026-08-29/%s/%s.abas"
                % (u, u))
    got_src = battery_src_value(u, txt)
    if got_src != want_src:
        fail(u, "battery-source",
             "battery SRC evaluates to %r, want exactly %r"
             % (got_src, want_src))
    for pat in (r"B\.run\s*=", r"setattr\s*\(", r"__dict__",
                r"__setattr__", r"reload\s*\(", r"__import__\(",
                r'print\(\s*"ROW', r"print\(\s*'ROW",
                r'"ROW\s+%s', r'"ROW\s*\\t', r"BATTERY-RESULT"):
        if re.search(pat, txt):
            fail(u, "battery-harness",
                 "battery contains runner surgery or result printing %r" % pat)


def check_faithful_partial(root, row, u, hdr, orig, am, rm, rt, batteries):
    bat = row.get("battery") or ""
    if not bat:
        fail(u, "battery", "FAITHFUL/PARTIAL row names no battery")
        return
    bpath = os.path.join(root, bat) if not os.path.isabs(bat) else bat
    if BATTERY_DIR_REL not in bat.replace("\\", "/"):
        fail(u, "battery", "battery %r not under %s" % (bat, BATTERY_DIR_REL))
    if not os.path.exists(bpath):
        fail(u, "battery", "battery file missing: %s" % bat)
        return
    txt = open(bpath, errors="replace").read()
    # r32 B7: the battery must run the release pipeline, not print it
    # (source pins, harness entry points, no runner surgery).
    check_battery_source(u, txt)
    if (orig.get("commit") or "") not in txt:
        fail(u, "battery", "battery lacks pinned commit %s" % orig.get("commit"))
    if (orig.get("blob_sha") or "") not in txt:
        fail(u, "battery", "battery lacks fetched blob sha %s" % orig.get("blob_sha"))
    base = os.path.basename(orig.get("path") or "")
    cites = (re.findall(r"(?<![A-Za-z0-9_./-])" + re.escape(base) + r":\d+", txt)
             if base else [])
    need = rt if rt > 0 else 1
    if len(cites) < need:
        fail(u, "battery", "battery cites wire shape %dx, need >= %d rows"
             % (len(cites), need))
    if base:
        check_cite_spans(u, base, txt, load_spans(root), "battery-cite",
                         strict=True)
    if row.get("diagnostic"):
        fail(u, "battery", "FAITHFUL/PARTIAL row carries a refusal diagnostic")
    lg = (row.get("log") or "").strip()
    # r33 B2: no static logs ship. Battery evidence is the live
    # --reverify run; a ledger log pointer (even to an existing
    # unrelated file, the review's M9a) is not evidence.
    if lg:
        fail(u, "record-log", "ledger carries a log pointer: %r" % lg)
    for field in ("disclosure", "notes"):
        check_cite_spans(u, base, row.get(field) or "", load_spans(root),
                         "battery-cite", strict=False)
    check_battery_encoder(u, txt, orig)
    # r33 B2: missing-capability claims in a PARTIAL record need the
    # same probe backing as gap records (the review's CU-022/CU-117
    # class lives here, not only in gaps).
    try:
        lim_sec = open(os.path.join(
            root, UNITS_REL, u, "LIMITATIONS.md"),
            encoding="utf-8", errors="replace").read()
    except OSError:
        lim_sec = ""
    m_sec = re.search(r"## adabasic(.*?)(?=\n## |\Z)", lim_sec, re.S)
    if m_sec:
        check_claim_backing(u, "limitations-adabasic", m_sec.group(1),
                            root)
    check_dual_verdict_rows(u, row.get("class"), txt, row)
    wire = parse_wire(txt, u, orig)
    batteries.append((u, bpath, wire))


CLAIM_MISSING_RES = (
    r"cannot be (?:written|expressed|spelled|read)",
    r"can ?not be (?:written|expressed|spelled)",
    r"inexpressible",
    r"unwritable",
    r"impossible to (?:write|express|spell)",
    r"\bhas no\b",
    r"\bhave no\b",
    r"\blacks\b",
)
CLAIM_NOUN_RES = (
    r"construct", r"predicate", r"spelling", r"syntax", r"form",
    r"statement", r"leg", r"inspection", r"iteration", r"traversal",
    r"support", r"access", r"operation", r"arithmetic",
    r"primitive", r"builtin", r"operator", r"slot",
)
CLAIM_NEGATION_RES = r"not\s+(?:a\s+)?missing"
# r34 B3: refusing-probe construct pins. Each refusing manifest entry
# pins one construct (transcribed here from the entry's refusal
# detail + probe filename); a denial claim that cites a probe FILE
# must cite a refusing entry whose pinned construct is named in the
# claim. A denial that cites an exercising (must-compile) probe file
# without a balancing "spells" clause is mislabeled or false.
# Bare tags (ABA-20) keep the old pass. Tokens are plural-folded
# (inputs/input) before comparison.
CLAIM_BALANCE_RES = r"spell\w*|exceed\w*|in isolation"
REFUSING_CONSTRUCTS = {
    "ABA-08-ctx-inputs.abas": ("input", "txinputs", "spendsoutput",
                                "projection", "reference"),
    "ABA-08-ctx-outputs.abas": ("output", "txoutputs", "datum",
                                 "projection", "address"),
    "ABA-08-ctx-withdrawals.abas": ("withdrawal", "projection"),
    "ABA-13-foreach.abas": ("iteration", "loop", "foreach", "walk",
                             "scan"),
    "ABA-13-foreach-inputs.abas": ("input", "outputs", "expected",
                                    "projection"),
    "ABA-13-foreach-count.abas": ("count", "counting", "threshold"),
    "ABA-20-recursion.abas": ("recursion", "recursive", "recurse"),
    "ABA-20-param-select.abas": ("parameter",),
    "ABA-20-let.abas": ("require", "legs", "context"),
    "ABA-20-crypto-sha3.abas": ("sha3", "crypto"),
    "ABA-20-blake2b-256.abas": ("blake2b", "crypto"),
    "ABA-20-bls-pairing.abas": ("bls", "pairing", "crypto"),
    "ABA-20-rational.abas": ("rational",),
    "ABA-20-redeemer-payload.abas": ("redeemer", "payload"),
    "ABA-21-bound-value.abas": ("validityend", "validity", "fence",
                                "bound"),
    "ABA-03-bare-datum.abas": ("datum", "dim"),
    "ABA-03-constr-tag.abas": ("datum", "dim", "constr", "tag"),
    "ABA-03-nested-datum.abas": ("datum", "dim", "nested"),
    "ABA-03-flat-record.abas": ("datum", "dim", "record", "flat"),
    "ABA-03-address-field.abas": ("address",),
    "ABA-03-option-field.abas": ("option", "record", "field"),
    "ABA-16-const-key.abas": ("const", "key", "bytestring", "pin",
                              "datum", "field"),
}
_REFUSING_FILES = None
_POSITIVE_FILES = None


def _probe_direction_maps(root):
    """(refusing files, positive files) from the two manifests."""
    global _REFUSING_FILES, _POSITIVE_FILES
    if _REFUSING_FILES is None or _POSITIVE_FILES is None:
        _REFUSING_FILES, _POSITIVE_FILES = set(), set()
        for rel, store in ((CAPABILITY_MANIFEST, _REFUSING_FILES),
                           (POSITIVE_MANIFEST, _POSITIVE_FILES)):
            try:
                for line in open(os.path.join(
                        root, CAPABILITY_PROBES_REL, rel),
                        encoding="utf-8"):
                    line = line.strip()
                    if not line:
                        continue
                    try:
                        e = json.loads(line)
                    except ValueError:
                        continue
                    if e.get("probe"):
                        store.add(e["probe"])
            except OSError:
                pass
    return _REFUSING_FILES, _POSITIVE_FILES


def _fold_tok(s):
    return re.sub(r"s$", "", s)


def check_claim_backing(u, name, text, root=None):
    """r33 B2: every missing-capability claim in the record must cite
    the capability probe that the checker runs. A compiling probe for
    a "missing" feature fails the gate (reverify_capability_probes),
    so an uncited "cannot be written / has no X" sentence is either
    unbacked (the review's #30) or false. True gaps name their probe
    (ABA-20-let.abas); probe-coverage pins the filename.
    Quoted diagnostic strings are not claims, and neither are
    explicitly negated ones ("not a missing-capability case")."""
    for line in text.splitlines():
        unquoted = re.sub(r'"[^"]*"', "", line)
        missing = (
            any(re.search(p, unquoted) for p in CLAIM_MISSING_RES)
            or bool(re.search(
                r"\bno\b\s+(?:[A-Za-z0-9_+/-]+\s+){0,4}?(?:%s)\b"
                % "|".join(CLAIM_NOUN_RES), unquoted)))
        if not missing:
            # r34 B3: a bare "X refuses (probe F.abas)" still pins a
            # construct: the cited refusing probe must name it.
            if not (re.search(r"refus\w*", unquoted)
                    and re.search(r"ABA-[A-Za-z0-9-]+\.abas", line)):
                continue
        if re.search(CLAIM_NEGATION_RES, unquoted):
            continue
        files = re.findall(r"ABA-[A-Za-z0-9-]+\.abas", line)
        if not files:
            if re.search(r"ABA-\d+", line):
                continue
            fail(u, "claim-backing",
                 "%s capability claim cites no probe: %.120s"
                 % (name, line.strip()))
            continue
        refusing, positives = _probe_direction_maps(
            root if root is not None else REPO)
        if re.search(CLAIM_BALANCE_RES, line, re.I):
            continue
        toks = set(_fold_tok(t) for t in
                   re.findall(r"[A-Za-z0-9]+", line.lower()))
        for f in files:
            if f in positives:
                fail(u, "claim-backing",
                     "%s denial cites exercising probe %s with no "
                     "balancing spelling clause: %.120s"
                     % (name, f, line.strip()))
            elif f in refusing:
                want = REFUSING_CONSTRUCTS.get(f, ())
                if want and not (set(_fold_tok(w) for w in want)
                                 & toks):
                    fail(u, "claim-backing",
                         "%s cites refusing probe %s but names none of "
                         "its pinned constructs %s: %.120s"
                         % (name, f, "/".join(want), line.strip()))
            # Unknown probe files are probe-coverage's failure, not
            # this rule's: a phantom pin fails the gate exactly once.


def ledger_diag_codes(diag):
    return re.findall(r"\[ABAS-[A-Z0-9-]+\]", diag or "")


def ledger_diag_loc(diag):
    m = re.search(r"\.abas:(\d+):(\d+): error: ", diag or "")
    return (int(m.group(1)), int(m.group(2))) if m else None


def check_gap(root, row, u, udir):
    diag = row.get("diagnostic") or ""
    if re.search(r"/Users/|/home/|/tmp/", diag):
        fail(u, "gap-refusal", "diagnostic embeds a machine-local path: %r" % diag[:120])
    if not re.search(REFUSAL_RE_FMT % re.escape(u), diag):
        fail(u, "gap-refusal", "diagnostic is not a located refusal: %r" % diag[:160])
    # --- rule E4 (r29 B4): the ledger refusal code is quoted in the
    # unit's own record (.abas header or LIMITATIONS.md ## adabasic).
    # Short form (E2279) matches [ABAS-E2279], ABAS-E2279 and E2279.
    record = ""
    abas = os.path.join(udir, u + ".abas")
    if os.path.exists(abas):
        record += open(abas, errors="replace").read() + "\n"
    lim = os.path.join(udir, "LIMITATIONS.md")
    if os.path.exists(lim):
        sec = open(lim, errors="replace").read()
        m = re.search(r"## adabasic(.*?)(?=\n## |\Z)", sec, re.S)
        record += m.group(1) if m else ""
    for code in ledger_diag_codes(diag):
        short = code[len("[ABAS-"):-1]
        if not re.search(r"\b%s\b" % re.escape(short), record):
            fail(u, "gap-quote", "ledger refusal %s not quoted in .abas/LIMITATIONS" % code)
    # --- rule E5 (r29 B4): every <unit>.abas:L:C cited in the unit's
    # own record must equal the ledger diagnostic location (catches
    # stale line numbers quoted from older revisions).
    want = ledger_diag_loc(diag)
    if want is not None:
        for name, txt in adabasic_texts(root, u, row).items():
            for m in re.finditer(r"([A-Za-z0-9_.-]*\.abas):(\d+):(\d+)", txt):
                if m.group(1) in (u + ".abas", ".abas"):
                    if (int(m.group(2)), int(m.group(3))) != want:
                        fail(u, "gap-loc", "%s cites %s:%s, ledger has %s:%s"
                             % (name, m.group(1), m.group(2), u, "%d:%d" % want))
    # --- rule E5b (r31 B6): prose-form location claims ("line L column C")
    # in the unit's own record must equal the ledger diagnostic location.
    # (Zero such claims in the honest tree; any prose loc is an assertion.)
    if want is not None:
        for name, txt in adabasic_texts(root, u, row).items():
            for m in re.finditer(r"[Ll]ine (\d+)[, ]+column (\d+)", txt):
                if (int(m.group(1)), int(m.group(2))) != want:
                    fail(u, "gap-loc-prose",
                         "%s claims line %s column %s, ledger has %s:%d:%d"
                         % (name, m.group(1), m.group(2), u,
                            want[0], want[1]))
    # --- rules E5c/E5d (r33 B2): degraded refusal-location claims must
    # still be checked. A line-only `.abas:L` cite (E5c) or a prose
    # "line L (of <unit>.abas)" claim (E5d) on the same line as a
    # refusal code or "ledger diagnostic" IS a refusal-location claim:
    # its line must equal the ledger line. (Content cites elsewhere in
    # the record stay unchecked; a line that also carries the ledger
    # L:C cite documents history, e.g. a superseded expectation.)
    if want is not None:
        for name, txt in adabasic_texts(root, u, row).items():
            for line in txt.splitlines():
                if ".abas" not in line:
                    continue
                if ("ledger diagnostic" not in line
                        and not re.search(r"\[ABAS-[A-Za-z0-9-]+\]",
                                          line)):
                    continue
                if re.search(r"\.abas:%d:%d\b" % (want[0], want[1]),
                             line):
                    continue
                for m in re.finditer(
                        r"(?:[A-Za-z0-9_.-]+\.abas):(\d+)(?![:\d])",
                        line):
                    if int(m.group(1)) != want[0]:
                        fail(u, "gap-loc-line",
                             "%s claims refusal at %s, ledger has line %d"
                             % (name, m.group(0), want[0]))
                for m in re.finditer(
                        r"[Ll]ine (\d+)(?![,\s]*column)(?![\d:])", line):
                    if int(m.group(1)) != want[0]:
                        fail(u, "gap-loc-prose-line",
                             "%s claims refusal at line %s, ledger has line %d"
                             % (name, m.group(1), want[0]))
    for f in os.listdir(udir):
        if f.endswith(".uplc") or f.endswith(".flat"):
            fail(u, "gap-artifact", "RECORDED-GAP unit ships artifact %s" % f)
    texts = adabasic_texts(root, u, row)
    for name, text in texts.items():
        for pat in FORBIDDEN:
            if pat in text:
                i = text.index(pat)
                fail(u, "gap-text", "%s contains %r (...%s...)"
                     % (name, pat, text[max(0, i - 60):i + 60].replace("\n", " / ")))
        check_claim_backing(u, name, text, root)
    base = os.path.basename((row.get("original") or {}).get("path") or "")
    if base:
        check_cite_spans(u, base, "\n".join(texts.values()),
                         load_spans(root), "gap-cite", strict=False)
    lg = (row.get("log") or "").strip()
    # r33 B2: no static logs ship. Battery evidence is the live
    # --reverify run; a ledger log pointer (even to an existing
    # unrelated file, the review's M9a) is not evidence.
    if lg:
        fail(u, "record-log", "ledger carries a log pointer: %r" % lg)
    if row.get("battery"):
        pass  # historical scratch pointer, grandfathered (see header)


def render_status_block(rows):
    from collections import Counter
    n = Counter(r.get("class") for r in rows)
    f = sorted(u for u, r in ((r.get("unit"), r) for r in rows) if r.get("class") == "FAITHFUL")
    p = sorted(u for u, r in ((r.get("unit"), r) for r in rows) if r.get("class") == "PARTIAL")
    g = sorted(u for u, r in ((r.get("unit"), r) for r in rows) if r.get("class") == "RECORDED-GAP")
    short = lambda u: u.split("-", 2)[1]
    lines = []
    lines.append(STATUS_BEGIN)
    lines.append("## Lane 99 r34 — AdaBasic mechanically checked corpus records")
    lines.append("")
    lines.append("Value-battery classification of all %d AdaBasic corpus units," % len(rows))
    lines.append("checked by `scripts/test/family/check_adabasic_corpus_records.py`")
    lines.append("(make target `test-adabasic-corpus-records` in the coverage gate).")
    lines.append("Claims are value evidence only; exit 0 is not faithful. Measure:")
    lines.append(MEASURE + ". Machine-readable ledger:")
    lines.append("`corpus-idiomatic/cardano-2026-08-29/adabasic-r24-ledger.jsonl`;")
    lines.append("fetch provenance:")
    lines.append("`corpus-idiomatic/cardano-2026-08-29/adabasic-r28-fetch.jsonl`;")
    lines.append("batteries: `test/adabasic/corpus_batteries/`.")
    lines.append("")
    lines.append("- **Tallies (AdaBasic): %d FAITHFUL / %d PARTIAL / %d RECORDED-GAP.**"
                 % (n.get("FAITHFUL", 0), n.get("PARTIAL", 0), n.get("RECORDED-GAP", 0)))
    lines.append("- FAITHFUL (%d): %s." % (len(f), ", ".join(short(u) for u in f)))
    lines.append("- PARTIAL (%d): %s." % (len(p), ", ".join(short(u) for u in p)))
    lines.append("- RECORDED-GAP (%d): refusing with a located check/compile" % len(g))
    lines.append("  diagnostic, no artifact ships, no accept language in the record.")
    lines.append(STATUS_END)
    return "\n".join(lines) + "\n"


def render_notes_table(rows):
    # r32 B6: the table states original-vs-artifact agreement truly.
    # "Accepts matched 4/4" alone reads as if every original accept
    # matched; the Original/Artifact columns give the denominators
    # (e.g. CU-117: 14 original accepts, 6 artifact accepts, 6 agreed).
    # RECORDED-GAP rows carry 0 (no honored rows); their record lives in
    # the disclosure prose, not in this table.
    from collections import Counter
    n = Counter(r.get("class") for r in rows)
    lines = []
    lines.append(NOTES_BEGIN)
    lines.append("## AdaBasic corpus (measure: %s)" % MEASURE)
    lines.append("")
    lines.append("Tallies: %d FAITHFUL / %d PARTIAL / %d RECORDED-GAP"
                 % (n.get("FAITHFUL", 0), n.get("PARTIAL", 0), n.get("RECORDED-GAP", 0)))
    lines.append("(AdaBasic records, lane 99 r34.)")
    lines.append("")
    lines.append("Original accepts = battery rows the original accepts; "
                 "Artifact accepts = rows the artifact accepts; "
                 "Agreed accepts = rows both accept (likewise rejects).")
    lines.append("")
    lines.append("| Unit | Original | Class | Rows | Original accepts | Artifact accepts | Agreed accepts | Original rejects | Artifact rejects | Agreed rejects | Disclosed diffs | dflt/-O1 agree |")
    lines.append("|------|----------|-------|------|------------------|------------------|----------------|------------------|------------------|----------------|---------------|-----------------|")
    for r in sorted(rows, key=lambda r: r.get("unit")):
        o = r.get("original") or {}
        lines.append("| %s | %s@%s | %s | %d | %d | %d | %s | %d | %d | %s | %d | %s |"
                     % (r.get("unit"), o.get("repo"), (o.get("commit") or "")[:12],
                        r.get("class"), r.get("rows_tested"),
                        r.get("original_accepts", 0),
                        r.get("artifact_accepts", 0),
                        r.get("accepts_matched"),
                        r.get("original_rejects", 0),
                        r.get("artifact_rejects", 0),
                        r.get("rejects_matched"),
                        r.get("disclosed", 0), r.get("dflt_o1_agree")))
    lines.append(NOTES_END)
    return "\n".join(lines) + "\n"


def splice(path, begin, end, block):
    txt = open(path).read() if os.path.exists(path) else ""
    if begin in txt and end in txt:
        pre = txt[:txt.index(begin)]
        post = txt[txt.index(end) + len(end):]
        return pre + block + post
    return txt + ("" if txt.endswith("\n") or not txt else "\n") + "\n" + block


def reverify_capability_probes(root, entries):
    """Live half: every capability probe must still refuse with its recorded
    code. r32 B7: the known-good control twin compiles FIRST — a probe
    whose control refuses is inconclusive (a side reason, not the
    claimed gap): FAIL. Then the probe must refuse with its code AND
    its detail (the missing construct's name — a same-code typo fails
    the pin). A probe that compiles (rc 0 or artifact written) or
    refuses differently means a 'feature missing' claim is false: FAIL.
    """
    exe = os.path.join(root, EXE_REL)
    for tag, probe, refusal, control, detail in entries:
        cpath = os.path.join(root, CAPABILITY_PROBES_REL, control)
        cart = os.path.join(root, "_build", "adabasic-corpus-reverify",
                            control + ".uplc")
        if os.path.exists(cart):
            os.remove(cart)
        c = subprocess.run([exe, "compile", cpath, "-o", cart],
                           capture_output=True, text=True, timeout=300)
        if c.returncode != 0 or not os.path.exists(cart):
            fail(tag, "capability-control",
                 "control %s REFUSES (rc=%d); probe %s is inconclusive: %.160s"
                 % (control, c.returncode, probe,
                    (c.stdout + c.stderr).replace("\n", " / ")))
            continue
        ppath = os.path.join(root, CAPABILITY_PROBES_REL, probe)
        art = os.path.join(root, "_build", "adabasic-corpus-reverify",
                           probe + ".uplc")
        if os.path.exists(art):
            os.remove(art)
        outs = []
        ok = True
        for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
            p = subprocess.run([exe, "compile"] + flag + [ppath, "-o", art],
                               capture_output=True, text=True, timeout=300)
            blob = p.stdout + p.stderr
            outs.append(blob)
            if p.returncode == 0 or os.path.exists(art):
                fail(tag, "capability-probe",
                     "probe %s COMPILES at %s; every %s gap claim is false"
                     % (probe, lvl, tag))
                ok = False
                break
            if refusal not in blob:
                fail(tag, "capability-probe",
                     "probe %s at %s refuses without %s: %.160s"
                     % (probe, lvl, refusal, blob.replace("\n", " / ")))
                ok = False
                break
            if detail not in blob:
                fail(tag, "capability-probe",
                     "probe %s at %s refuses %s but not the recorded "
                     "construct %r: %.160s"
                     % (probe, lvl, refusal, detail,
                        blob.replace("\n", " / ")))
                ok = False
                break
        if ok:
            print("probe %s still refuses (%s)" % (probe, refusal))


def reverify_capability_positives(root, positives):
    """Live half (r32 B8): every positive probe must still compile at
    default and -O1 (rc 0 AND artifact written). A probe that stops
    compiling means a 'feature exists' pin broke: FAIL."""
    exe = os.path.join(root, EXE_REL)
    for tag, probe, detail in positives:
        ppath = os.path.join(root, CAPABILITY_PROBES_REL, probe)
        ok = True
        for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
            art = os.path.join(root, "_build", "adabasic-corpus-reverify",
                               "positive-" + lvl + "-" + probe + ".uplc")
            if os.path.exists(art):
                os.remove(art)
            p = subprocess.run([exe, "compile"] + flag + [ppath, "-o", art],
                               capture_output=True, text=True, timeout=300)
            blob = p.stdout + p.stderr
            if p.returncode != 0 or not os.path.exists(art):
                fail(tag, "capability-positive",
                     "positive probe %s FAILS at %s (rc=%d artifact=%s): "
                     "%.160s"
                     % (probe, lvl, p.returncode, os.path.exists(art),
                        blob.replace("\n", " / ")))
                ok = False
                break
        if ok:
            print("positive probe %s still compiles (default, -O1)" % probe)


def pluc_own_verdict(uplc, data, prefix=None):
    """Evaluate one fed ScriptContext with the approved pluc, using the
    exact accept/reject mapping of the pinned harness (battery_lib.run)
    so the checker's independent verdicts are comparable row for row."""
    cmd = [PLUC, "--timeout", "25", uplc]
    if prefix is not None:
        cmd += ["--arg", prefix]
    cmd += ["--arg", data]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=90)
    blob = (p.stdout or "") + (p.stderr or "")
    if p.returncode == 0 and "(con unit ())" in (p.stdout or ""):
        return "accept"
    # PV11 integer Case traps on an out-of-range constructor tag.
    # The pinned evaluator emits this bare diagnostic without an error prefix.
    if (p.returncode == 6 and not p.stdout
            and p.stderr == "Case out of bounds: Invalid case on builtin constant\n"):
        return "reject"
    if p.returncode != 0 and ("error" in blob.lower()
                              or "fail" in blob.lower()):
        return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")


def wire_decl_alternatives(wire):
    """Declared (tags, arities, atoms) per side from the parsed WIRE decl."""
    out = {}
    for which in ("DATUM", "REDEEMER"):
        tags, arities, atoms = set(), set(), set()
        for shape in (wire or {}).get(which, []):
            m = re.match(r"^Constr\(tags=([^;]+);arity=([^)]+)\)$", shape)
            if m:
                tags.update(m.group(1).split("|"))
                arities.update(m.group(2).split("|"))
            else:
                atoms.add(shape)
        out[which] = (tags, arities, atoms)
    return out


def reverify_own_eval(root, pristine, u, bpath, row, wire):
    """r33 B2: the checker evaluates every row itself. The battery's
    inputs are captured via the pristine-harness dump runner (the
    battery cannot substitute harness code or verdicts); the checker
    compiles the unit's own .abas with the pinned release CLI to its
    OWN artifact path, hashes the bytes immediately (no overwrite
    window: re-hashed right before evaluation), and evaluates each fed
    context with the approved pluc. Forged verdicts, substituted
    sources/compilers/artifacts (the review's M1-M3, N2-N4, N6, N11,
    X1-X3) fail here even when the battery's own output is consistent,
    and rows that dodge the declared original wire shape (#9a, author
    swaps, KIND-foreign feeds) fail the coverage rule."""
    dump_path = os.path.join(root, "_build", CHECK_ART_DIRNAME,
                             u + ".dump.json")
    os.makedirs(os.path.dirname(dump_path), exist_ok=True)
    if os.path.exists(dump_path):
        os.remove(dump_path)
    p = subprocess.run(
        [sys.executable, os.path.join(root, RUNNER_REL),
         pristine, bpath, "--dump", dump_path],
        capture_output=True, text=True, timeout=900, cwd=root)
    if p.returncode != 0 or not os.path.exists(dump_path):
        fail(u, "reverify-own-dump",
             "pristine dump failed (rc=%d): %.200s"
             % (p.returncode, ((p.stdout or "") + (p.stderr or "")
                               ).replace("\n", " / ")))
        return
    try:
        dump = json.load(open(dump_path))
    except ValueError:
        fail(u, "reverify-own-dump", "dump is not JSON")
        return
    compiles = dump.get("compiles") or []
    if len(compiles) != 1:
        fail(u, "reverify-own-compile",
             "battery records %d compile_levels calls, want exactly 1"
             % len(compiles))
        return
    comp = compiles[0]
    expect_src = os.path.join(root, UNITS_REL, u, u + ".abas")
    if os.path.normpath(comp.get("src") or "") != os.path.normpath(
            expect_src):
        fail(u, "reverify-own-src",
             "battery compiles %r, want exactly the unit %r"
             % (comp.get("src"), expect_src))
        return
    extra = comp.get("extra") or []
    if extra and not (len(extra) == 2 and extra[0] == "--params"
                      and os.path.exists(extra[1])):
        fail(u, "reverify-own-extra",
             "battery compile carries unapproved extra args %r" % (extra,))
        return
    exe = os.path.join(root, EXE_REL)
    own_dir = os.path.join(root, "_build", CHECK_ART_DIRNAME, u)
    os.makedirs(own_dir, exist_ok=True)
    arts, shas = {}, {}
    for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
        out = os.path.join(own_dir, "%s.%s.uplc" % (u, lvl))
        if os.path.exists(out):
            os.remove(out)
        c = subprocess.run([exe, "compile"] + flag + [expect_src]
                           + extra + ["-o", out],
                           capture_output=True, text=True, timeout=300,
                           cwd=root)
        if c.returncode != 0 or not os.path.exists(out):
            fail(u, "reverify-own-compile",
                 "checker compile %s failed (rc=%d): %.160s"
                 % (lvl, c.returncode,
                    ((c.stdout or "") + (c.stderr or "")
                     ).replace("\n", " / ")))
            return
        # The artifact sha is taken here, immediately after compile:
        # anything overwriting the file afterwards is detected below.
        arts[lvl] = out
        shas[lvl] = sha256_file(out)
    for lvl, art in arts.items():
        if sha256_file(art) != shas[lvl]:
            fail(u, "reverify-own-artifact",
                 "artifact %s changed between compile and evaluation "
                 "(overwrite window)" % lvl)
            return
    rows = (dump.get("run") or {})
    prefix = rows.get("prefix")
    cases = dump.get("rows") or []
    shapes = dump.get("raw_shapes") or []
    if len(cases) != len(shapes):
        fail(u, "reverify-own-dump", "dump rows/shapes diverge")
        return
    lb = lbd = lbD = 0
    fed_tags = {"DATUM": set(), "REDEEMER": set()}
    fed_tagarity = {"DATUM": ([set(), set()]), "REDEEMER": ([set(), set()])}
    fed_atoms = {"DATUM": set(), "REDEEMER": set()}
    accept_datum_shapes = set()
    by_data = {}
    altreq = wire_decl_alternatives(wire)
    for case, sh in zip(cases, shapes):
        name, data = case["name"], case["data"]
        ds, do, rs, frs = (sh["datum"], sh["datumobj"], sh["redeemer"],
                           sh["fedredeemer"])
        if (ds not in ("none", "unknown") and do not in ("none", "unknown")
                and ds != do):
            fail(u, "reverify-own-wire",
                 "row %.60s feeds datum %s but declares datumobj %s"
                 % (name, ds, do))
        if frs != rs:
            fail(u, "reverify-own-redeemer",
                 "row %.60s feeds redeemer %s but declares %s"
                 % (name, frs, rs))
        if wire:
            if not wire_shape_ok(ds, wire.get("DATUM", [])):
                fail(u, "reverify-own-wire",
                     "row %.60s datum shape %s not in declared %s"
                     % (name, ds, wire.get("DATUM")))
            if not wire_shape_ok(rs, wire.get("REDEEMER", [])):
                fail(u, "reverify-own-wire",
                     "row %.60s redeemer shape %s not in declared %s"
                     % (name, rs, wire.get("REDEEMER")))
        for which, shape in (("DATUM", ds), ("REDEEMER", rs)):
            m = re.match(r"^Constr:(\d+):(\d+)$", shape)
            if m:
                fed_tags[which].add("Constr:%s:" % m.group(1))
                fed_tagarity[which][0].add(m.group(1))
                fed_tagarity[which][1].add(m.group(2))
            else:
                fed_atoms[which].add(shape.split(":")[0])
        got_d = pluc_own_verdict(arts["dflt"], data, prefix)
        got_o = pluc_own_verdict(arts["o1"], data, prefix)
        if got_d.startswith("UNKNOWN") or got_o.startswith("UNKNOWN"):
            fail(u, "reverify-own-unknown",
                 "row %.60s evaluates UNKNOWN: %.80s"
                 % (name, got_d))
            continue
        if got_d != got_o:
            fail(u, "reverify-own-split",
                 "dflt/o1 split on row %.60s: %s vs %s" % (name, got_d,
                                                          got_o))
        if got_d != case["art"]:
            fail(u, "reverify-own-verdict",
                 "row %.60s runs %s, artifact verdict %s"
                 % (name, got_d, case["art"]))
        by_data.setdefault(data, set()).add(case["orig"])
        if case["orig"] == "accept" and case["art"] == "accept":
            lb += 1
            accept_datum_shapes.add(ds)
        elif case["orig"] == "reject" and case["art"] == "reject":
            lbd += 1
        else:
            lbD += 1
    for data, origs in sorted(by_data.items()):
        if len(origs) > 1:
            fail(u, "reverify-own-orig",
                 "identical fed bytes carry orig labels %s (one input, "
                 "one original verdict)" % sorted(origs))
    # Every declared wire alternative must be fed: a battery that no
    # longer exercises the original's tag/arity (the review's #9a and
    # the author-port swaps) proves nothing about the original shape.
    for which in ("DATUM", "REDEEMER"):
        tags, arities, atoms = altreq[which]
        for t in sorted(tags):
            if not any(s == "Constr:%s:" % t for s in fed_tags[which]):
                fail(u, "reverify-own-coverage",
                     "WIRE-%s tag %s fed by no row" % (which, t))
        for a in sorted(arities):
            if a not in fed_tagarity[which][1]:
                fail(u, "reverify-own-coverage",
                     "WIRE-%s arity %s fed by no row" % (which, a))
        for a in sorted(atoms):
            if a not in fed_atoms[which]:
                fail(u, "reverify-own-coverage",
                     "WIRE-%s shape %s fed by no row" % (which, a))
    want_datum_tags = set()
    for em in ENCODER_LINE_RE.finditer(
            open(bpath, encoding="utf-8", errors="replace").read()):
        if em.group(1).upper() == "DATUM":
            for tag in kind_tag_numbers(em.group(5)):
                want_datum_tags.add(tag)
    if want_datum_tags:
        fed = set(s.split(":")[1] for s in accept_datum_shapes
                  if s.startswith("Constr:"))
        if not (fed & want_datum_tags):
            fail(u, "reverify-own-kind-accept",
                 "no accept/accept row feeds a datum KIND tag %s"
                 % sorted(want_datum_tags))
    if row.get("accepts_matched") != "%d/%d" % (lb, lb):
        fail(u, "reverify-own-tally",
             "live accepts %d/%d != ledger %r" % (lb, lb,
                 row.get("accepts_matched")))
    if row.get("rejects_matched") != "%d/%d" % (lbd, lbd):
        fail(u, "reverify-own-tally",
             "live rejects %d/%d != ledger %r" % (lbd, lbd,
                 row.get("rejects_matched")))
    if row.get("disclosed", 0) != lbD:
        fail(u, "reverify-own-tally",
             "live disclosed %d != ledger %r" % (lbD, row.get("disclosed")))
    if row.get("rows_tested") != lb + lbd + lbD:
        fail(u, "reverify-own-tally",
             "live rows %d != ledger rows_tested %r"
             % (lb + lbd + lbD, row.get("rows_tested")))
    if row.get("original_accepts") != sum(
            1 for c in cases if c["orig"] == "accept"):
        fail(u, "reverify-own-tally",
             "live original accepts != ledger %r"
             % row.get("original_accepts"))
    if row.get("artifact_accepts") != sum(
            1 for c in cases if c["art"] == "accept"):
        fail(u, "reverify-own-tally",
             "live artifact accepts != ledger %r"
             % row.get("artifact_accepts"))
    print("own-eval %s: rows=%d b=%d d=%d D=%d" % (u, len(cases),
                                                  lb, lbd, lbD))


def reverify(root, rows, batteries, probe_entries=(), positive_entries=()):
    exe = os.path.join(root, EXE_REL)
    if not os.path.exists(exe):
        fail("-", "reverify", "missing built exe %s; build first" % EXE_REL)
        return
    if not os.path.exists(PLUC):
        fail("-", "reverify", "missing approved pluc %s" % PLUC)
        return
    for r in sorted(rows, key=lambda r: r.get("unit")):
        if r.get("class") != "RECORDED-GAP":
            continue
        u = r.get("unit")
        src = os.path.join(root, UNITS_REL, u, u + ".abas")
        for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
            out = os.path.join(root, "_build", "adabasic-corpus-reverify",
                                u + "." + lvl + ".uplc")
            os.makedirs(os.path.dirname(out), exist_ok=True)
            if os.path.exists(out):
                os.remove(out)
            p = subprocess.run([exe, "compile"] + flag + [src, "-o", out],
                               capture_output=True, text=True, timeout=300)
            if p.returncode == 0 or os.path.exists(out):
                fail(u, "reverify-refusal", "%s compiles (rc=%d artifact=%s)"
                     % (lvl, p.returncode, os.path.exists(out)))
            # r29 B4: the live first diagnostic must equal the ledger
            # refusal (unit file, line, column, diagnostic codes).
            if lvl == "dflt":
                live = re.search(r"([A-Za-z0-9_./-]+\.abas):(\d+):(\d+): error: ",
                                 (p.stderr or "") + "\n" + (p.stdout or ""))
                want_codes = ledger_diag_codes(r.get("diagnostic"))
                want_loc = ledger_diag_loc(r.get("diagnostic"))
                live_codes = re.findall(r"\[ABAS-[A-Z0-9-]+\]",
                                        (p.stderr or "") + (p.stdout or ""))
                if not live or want_loc is None:
                    fail(u, "reverify-diag", "no located diagnostic in live output")
                elif (os.path.basename(live.group(1)) != u + ".abas"
                      or (int(live.group(2)), int(live.group(3))) != want_loc
                      or live_codes[:len(want_codes)] != want_codes):
                    fail(u, "reverify-diag",
                         "live %s:%s:%s %s != ledger %s"
                         % (os.path.basename(live.group(1)), live.group(2),
                            live.group(3), live_codes[:len(want_codes)],
                            r.get("diagnostic")[:160]))
    by_unit = {r.get("unit"): r for r in rows}
    # r33 B2: every battery subprocess runs from a pristine copy of the
    # pinned harness (pre-seeded in sys.modules, never importable from
    # the battery); pins are re-verified here, before any execution.
    pristine = pristine_harness_dir(root)
    reverify_capability_probes(root, probe_entries)
    reverify_capability_positives(root, positive_entries)
    for u, bpath, wire in sorted(batteries):
        # B6 self-verifying gate: re-run the battery with the release CLI
        # and pluc, then independently reconcile EVERY row (never trust the
        # summary alone): dflt==o1, artifact verdicts match the run,
        # fed wire shapes match the WIRE declaration, the tuple datum_obj
        # matches the fed datum on spending rows, every ENCODER-declared
        # Constr tag is fed by at least one row, and the live tally
        # matches the ledger. The battery must print both compile lines
        # (a battery that never compiles proves nothing).
        # r32 B7: the battery must really run the release pipeline, not
        # print it. The artifacts are deleted before the run and must be
        # recreated by it (a printing stub leaves nothing behind); the
        # printed CLI identity (path + sha256, r32 battery_lib) must be
        # the release exe and the printed source the unit's own .abas
        # (a battery pointed at another source/compiler prints another
        # identity and fails the pin).
        # r33 B2: the battery's own output is cross-checked only. The
        # decisive verdicts come from reverify_own_eval below, which
        # compiles the unit itself and evaluates every fed row with the
        # approved pluc — no battery-printed verdict is trusted.
        import hashlib as _hashlib
        art_dir = os.path.join(root, "_build", "adabasic-corpus", u)
        for lvl in ("dflt", "o1"):
            stale = os.path.join(art_dir, "%s.%s.uplc" % (u, lvl))
            try:
                os.remove(stale)
            except OSError:
                pass
        p = subprocess.run([sys.executable,
                            os.path.join(root, RUNNER_REL),
                            pristine, bpath, "--run"],
                           capture_output=True, text=True, timeout=900,
                           cwd=root)
        out = p.stdout or ""
        if ("compile dflt rc=0" not in out or "compile o1 rc=0" not in out):
            fail(u, "reverify-battery",
                 "battery output lacks compile evidence lines")
        for lvl in ("dflt", "o1"):
            fresh = os.path.join(art_dir, "%s.%s.uplc" % (u, lvl))
            if not os.path.exists(fresh):
                fail(u, "reverify-battery",
                     "battery recreated no %s artifact (stub?)" % lvl)
        exe_path = os.path.join(root, EXE_REL)
        try:
            with open(exe_path, "rb") as f:
                exe_sha = _hashlib.sha256(f.read()).hexdigest()
        except OSError:
            exe_sha = "missing"
        cli_ok = src_ok = False
        for line in out.splitlines():
            if line.startswith("cli ") and " sha=" in line:
                cli, sha = line[4:].rsplit(" sha=", 1)
                if cli.replace("\\", "/").endswith(EXE_REL) and sha == exe_sha:
                    cli_ok = True
            if line.startswith("src "):
                if line[4:].replace("\\", "/").endswith(
                        "examples/corpus-idiomatic/cardano-2026-08-29/%s/%s.abas" % (u, u)):
                    src_ok = True
        if not cli_ok:
            fail(u, "reverify-cli",
                 "battery ran no pinned release CLI (path+sha)")
        if not src_ok:
            fail(u, "reverify-src",
                 "battery compiled no pinned unit source")
        btxt = open(bpath, encoding="utf-8", errors="replace").read()
        want_tags = {"DATUM": set(), "REDEEMER": set()}
        for em in ENCODER_LINE_RE.finditer(btxt):
            for tag in kind_tag_numbers(em.group(5)):
                want_tags[em.group(1).upper()].add("Constr:%s:" % tag)
        fed_tags = {"DATUM": set(), "REDEEMER": set()}
        m = RESULT_LINE_RE.search(out)
        if p.returncode != 0 or not m or m.group(2) != "PASS":
            tail = out[-400:] + (p.stderr or "")[-400:]
            fail(u, "reverify-battery", "battery did not PASS (rc=%d): %s"
                 % (p.returncode, tail.replace("\n", " / ")))
            # r32 B7: keep analyzing the printed ROWs anyway. A battery
            # that self-fails on fabricated rows (fed-vs-declared
            # divergence, KIND-foreign accepts) still names the row
            # below; the PASS gate above already failed it.
            if not m:
                continue
        if m.group(1) != u:
            fail(u, "reverify-battery",
                 "BATTERY-RESULT names %s" % m.group(1))
        r = by_unit.get(u, {})
        lb = lbd = lbD = 0
        accept_datum_shapes = set()
        for line in out.splitlines():
            rm = ROW_LINE_RE.match(line)
            if not rm:
                continue
            (_tag, name, ds, do, rs, frs, orig, art, dflt, o1,
             rest) = rm.groups()
            if (ds not in ("none", "unknown") and do not in ("none", "unknown")
                    and ds != do):
                fail(u, "reverify-wire",
                     "row %.60s feeds datum %s but declares datumobj %s"
                     % (name, ds, do))
            # r32 B7: the fed redeemer is derived from the context
            # actually fed, never trusted from the tuple. A row whose
            # fed redeemer differs from the declared one is a
            # fed-vs-declared divergence (review r31 N6).
            if frs != rs:
                fail(u, "reverify-redeemer",
                     "row %.60s feeds redeemer %s but declares %s"
                     % (name, frs, rs))
            if dflt != o1:
                fail(u, "reverify-row",
                     "dflt/o1 split on row %.60s: %s vs %s" % (name, dflt, o1))
            if dflt != art:
                fail(u, "reverify-row",
                     "row %.60s ran %s, artifact verdict %s"
                     % (name, dflt, art))
            if wire:
                if not wire_shape_ok(ds, wire.get("DATUM", [])):
                    fail(u, "reverify-wire",
                         "row %.60s datum shape %s not in declared %s"
                         % (name, ds, wire.get("DATUM")))
                if not wire_shape_ok(rs, wire.get("REDEEMER", [])):
                    fail(u, "reverify-wire",
                         "row %.60s redeemer shape %s not in declared %s"
                         % (name, rs, wire.get("REDEEMER")))
            if ds.startswith("Constr:"):
                fed_tags["DATUM"].add(ds[:ds.rfind(":") + 1])
            if rs.startswith("Constr:"):
                fed_tags["REDEEMER"].add(rs[:rs.rfind(":") + 1])
            if orig == "accept" and art == "accept":
                lb += 1
                accept_datum_shapes.add(ds)
            elif orig == "reject" and art == "reject":
                lbd += 1
            else:
                lbD += 1
        for which in ("DATUM", "REDEEMER"):
            for want in sorted(want_tags[which]):
                if not any(f.startswith(want) for f in fed_tags[which]):
                    fail(u, "reverify-wire",
                         "ENCODER %s Constr tag %s fed by no row"
                         % (which.lower(), want))
        # r32 B7 (review r30 #9): an honored accept must exercise the
        # original's own datum encoding. A battery whose accept/accept
        # rows all feed a self-declared wire tag while the ENCODER datum
        # KIND tag rides only reject rows proves nothing about the
        # original's shape — PARTIAL/FAITHFUL needs one honored accept
        # on a KIND-declared datum Constr tag. (Redeemer KIND tags are
        # covered by the every-tag-fed rule above.)
        kind_wants = sorted(want_tags["DATUM"])
        if kind_wants and not any(
                any(s.startswith(w) for w in kind_wants)
                for s in accept_datum_shapes):
            fail(u, "reverify-kind-accept",
                 "no accept/accept row feeds a datum KIND tag %s"
                 % kind_wants)
        if ((lb, lbd, lbD) != (int(m.group(4)), int(m.group(5)),
                               int(m.group(6)))):
            fail(u, "reverify-tally",
                 "ROW tally b=%d d=%d D=%d != summary b=%s d=%s disclosed=%s"
                 % (lb, lbd, lbD, m.group(4), m.group(5), m.group(6)))
        if r.get("accepts_matched") != "%d/%d" % (lb, lb):
            fail(u, "reverify-tally",
                 "live accepts %d/%d != ledger %r" % (lb, lb,
                     r.get("accepts_matched")))
        if r.get("rejects_matched") != "%d/%d" % (lbd, lbd):
            fail(u, "reverify-tally",
                 "live rejects %d/%d != ledger %r" % (lbd, lbd,
                     r.get("rejects_matched")))
        if r.get("disclosed", 0) != lbD:
            fail(u, "reverify-tally",
                 "live disclosed %d != ledger %r" % (lbD, r.get("disclosed")))
        if r.get("rows_tested") != lb + lbd + lbD:
            fail(u, "reverify-tally",
                 "live rows %d != ledger rows_tested %r"
                 % (lb + lbd + lbD, r.get("rows_tested")))
        if r.get("class") == "FAITHFUL" and (lbD or lb + lbd + lbD == 0):
            fail(u, "reverify-faithful",
                 "FAITHFUL with disclosed=%d rows=%d" % (lbD, lb + lbd + lbD))
        # r33 B2: decisive layer — the checker compiles the unit itself
        # and evaluates every fed row with the approved pluc. The
        # battery's printed verdicts above are cross-checks only.
        reverify_own_eval(root, pristine, u, bpath, by_unit.get(u, {}),
                          wire)


def main(argv):
    root = REPO
    mode = "--check"
    do_reverify = False
    only = None
    i = 0
    while i < len(argv):
        if argv[i] == "--root":
            root = argv[i + 1]
            i += 2
        elif argv[i] in ("--check", "--regen"):
            mode = argv[i]
            i += 1
        elif argv[i] == "--reverify":
            do_reverify = True
            i += 1
        elif argv[i] == "--only" and i + 1 < len(argv):
            only = set(argv[i + 1].split(","))
            i += 2
        else:
            print("usage: check_adabasic_corpus_records.py [--root R] "
                  "[--check|--regen] [--reverify] [--only U1,U2]")
            return 2
    ledger_p = os.path.join(root, LEDGER_REL)
    fetch_p = os.path.join(root, FETCH_REL)
    rows = load_jsonl(ledger_p)
    seen = set()
    for r in rows:
        if r.get("unit") in seen:
            fail(r.get("unit"), "ledger", "duplicate unit row")
        seen.add(r.get("unit"))
    if len(rows) != 155:
        fail("-", "ledger", "expected 155 rows, got %d" % len(rows))
    fetch = {}
    if os.path.exists(fetch_p):
        for r in load_jsonl(fetch_p):
            if r.get("ok"):
                fetch[r.get("unit")] = r
    else:
        fail("-", "provenance", "missing fetch manifest %s" % FETCH_REL)
    # r33 B2: the harness pins gate every mode (even --regen, before
    # anything executes or rewrites).
    verify_harness_pins(root)
    batteries = []
    for r in sorted(rows, key=lambda r: r.get("unit") or ""):
        check_row(root, r, fetch, batteries)
    probe_entries = load_capability_probes(root)
    positive_entries = load_capability_positives(root)
    check_capability_manifest(root, rows, probe_entries, positive_entries)
    check_capability_positives(root, rows, positive_entries)
    if mode == "--regen":
        sp = os.path.join(root, STATUS_REL)
        new_status = splice(sp, STATUS_BEGIN, STATUS_END,
                            render_status_block(rows))
        with open(sp, "w") as f:
            f.write(new_status)
        np = os.path.join(root, NOTES_REL)
        if not os.path.exists(np):
            with open(np, "w") as f:
                f.write("# RELEASE-NOTES\n")
        new_notes = splice(np, NOTES_BEGIN, NOTES_END,
                           render_notes_table(rows))
        with open(np, "w") as f:
            f.write(new_notes)
        print("regenerated STATUS block + RELEASE-NOTES corpus table")
    else:
        sp = os.path.join(root, STATUS_REL)
        stxt = open(sp).read() if os.path.exists(sp) else ""
        want_s = render_status_block(rows)
        if STATUS_BEGIN not in stxt or want_s not in stxt:
            fail("-", "generated", "STATUS.md lane-99 block not current; run --regen")
        ntxt = open(os.path.join(root, NOTES_REL)).read() \
            if os.path.exists(os.path.join(root, NOTES_REL)) else ""
        want_n = render_notes_table(rows)
        if NOTES_BEGIN not in ntxt or want_n not in ntxt:
            fail("-", "generated", "RELEASE-NOTES.md corpus table not current; run --regen")
        # r31 B6: accept-language belongs in the generated table only.
        # Prose outside the generated block must not claim AdaBasic
        # acceptance (a "10 FAITHFUL" sentence next to the table reads as
        # release truth).
        outside = ntxt.split(NOTES_BEGIN)[0] + ntxt.split(NOTES_END)[-1] \
            if NOTES_BEGIN in ntxt and NOTES_END in ntxt else ntxt
        if re.search(r"AdaBasic[^\n]*FAITHFUL", outside):
            fail("-", "generated",
                 "RELEASE-NOTES prose outside the generated block "
                 "claims AdaBasic acceptance")
    if do_reverify:
        if only is not None:
            batteries = [b for b in batteries if b[0] in only]
        reverify(root, rows, batteries, probe_entries, positive_entries)
    if FAILURES:
        print("%d FAILURES:" % len(FAILURES))
        for f in FAILURES:
            print(f)
        return 1
    print("PASS: %d units, %d batteries, measure '%s'"
          % (len(rows), len(batteries), MEASURE))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
