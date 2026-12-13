#!/usr/bin/env python3
"""Mechanically checked Karda corpus records (lane 90 r34).

Verifies EVERY Karda corpus unit record, no hand-maintained text:
  B. .karda header source-commit/sha256/path == SOURCE.md pin == ledger row.
     Commits must be well-formed 40-hex, shas 64-hex, ledger `original` in
     canonical repo@commit:path form (bites mangled pins).
  C. Provenance: the committed fetch manifest
     (corpus-idiomatic/.../karda-r34-fetch.jsonl, produced by the fetch
     script that actually fetched each original at its SOURCE.md pin)
     records the fetched blob sha per unit; the ledger row carries the same
     blob sha and the manifest sha256 equals the SOURCE.md sha256.
  D. FAITHFUL/PARTIAL batteries: the ledger-named battery under
     corpus-idiomatic/.../r36-batteries/ (.log + sibling .json) carries the
     pinned commit, the fetched blob sha + sha256, the row purpose, and
     per-row cites into the original's wire shape
     (<source-basename>:<lines>, at least rows_tested of them); `expect`
     holds the ORIGINAL's verdict and `artifact` the artifact's (a row
     where they differ is a disclosed DIFF, PARTIAL only); every row
     carries its own `encode:` log line naming the original's encoder
     for the datum/redeemer bytes used in that row (the encoder
     definition, test vector, or datum constructor in the fetched
     original, cited as <source-basename>:<lines> with a `def:` quote
     of the definition), and the sibling spec row carries the same cite
     in its `encoder` field (also with `def:`); every cite names a file
     that exists in the sha-verified originals cache
     (fetch_karda_originals.py) at the cited lines — line counts come
     from the cache, never from self-declared `source_lines` — and
     every encoder cite exists; the encoder field as a whole grounds
     the encoding in a named constructor (at least one source-file
     cite carries a CamelCase encoder name; context cites at endpoints
     and handlers ride along existence-checked; generic data-model words
     count only for library-file cites); every spending row whose
     context carries a datum states `datum_shape` (tag + top-level field
     kinds; bare datums state the kind as tag), verified against the
     spending ScriptInfo's Just datum extracted from the row arg; the
     unit `wire` (the original's datum type: cite plus tag/field shapes)
     is the ORIGINAL's type the unit actually uses — the cite resolves
     to the unit's own SOURCE-pinned file, or to a file that source
     uses (its text names the cited declaration), or to a same-stem
     sibling (human source beside a generated artifact); shapes are
     derived from the FULL declaration in the pinned source (truncated
     cites expand; unresolvable types fail closed) and battery
     wire.shapes must equal the derived set exactly; every unit whose
     rows carry datums declares the wire; a datum-carrying row matches
     the derived wire or carries a `non_wire` reason from the fixed
     list (tag-variant, extra-field, fewer-field, field-kind,
     bare-instead-of-constr, constr-instead-of-bare, bare-kind,
     unwired-probe), each verified against the derived type: tag-variant
     is a Constr tag outside the derived set, extra/fewer-field are
     arity relations (fewer-field additionally requires a
     kind-compatible shared prefix — a subset claim verified against
     the original type). Without the
     cache the D2 rule refuses to run. A battery whose rows were
     not generated from the original's encoding fails; tally lines
     parse and add up from ORIGINAL verdicts; every row is
     default==o1==artifact; claim line matches the class; RESULT is
     CLAIM-VERIFIED; no machine-local absolute path in either file.
  E. RECORDED-GAP: no .uplc/.flat artifact under the unit dir; the
     ledger-named refusal battery shows a located KARD-E refusal at default
     and -O1 with no artifact and RESULT CLAIM-VERIFIED (sibling .json
     refusal_re matches); prefail triples where present carry provenance
     and wire-shape cites; every karda-owned record text (.karda leading
     comment, LIMITATIONS.md ## karda... sections, VERIFICATION.md
     ## karda... sections, ledger disclosure) contains no bare universal
     acceptance claim by the artifact, translation, compiled script, or
     karda program (normalised wording: no determiner needed, adverbs
     skipped, verbs accepts/accept/will-accept/fails-open/accepts-exactly
     with an every/all/any (or N%-of) object, active or passive voice;
     a benign quantifier between verb and object stays benign), while
     qualified comparative claims stay benign; the exact fail-closed
     registration "the artifact accepts nothing and rejects nothing"
     stays benign unless voided by "but". The header read covers the
     WHOLE comment block (a bare "/" line continues it) and every
     VERIFICATION bullet naming the current battery is count-checked.
     Bare "fails OPEN" / "accepts exactly" in the raw text still fail
     (raw, so a comma-qualified "accepts, exactly as the source"
     stays benign).
  F. Tallies + the RELEASE-NOTES.md corpus table are generated from the
     ledger (measure: "fidelity on source-shaped data"); --check verifies
     the committed blocks are byte-identical to generated output, --regen
     writes them (STATUS.md lane-90 block + RELEASE-NOTES.md corpus table).
  H. Disclosure counts (lane 90 r39, review r38 B2): every disclosure
     count in the CURRENT prose claim — the ledger disclosure, the
     .karda header comment block, the plain `## karda` section and the
     newest `## karda-rNN battery` section of LIMITATIONS.md, and the
     `## karda` section of VERIFICATION.md minus dated-provenance
     bullets — equals the battery's counts: `<n> disclosed DIFF(s)`
     (one middle adjective allowed) the DIFF count, `<n> MATCH` the
     MATCH count, `<n> original accepts/rejects` the ORIGINAL verdict
     counts, `<n>-row` / `Rows: <n> tested` the row total. A PARTIAL
     unit with DIFFs states its DIFF count at least once; a PARTIAL
     unit with no DIFFs states its MATCH count. Dated-provenance
     bullets describe superseded batteries and stay history — except a
     dated bullet that names the current battery (newest karda-rNN),
     which states current counts and is checked like the rest.

Usage:
  check_karda_corpus_records.py [--root R] [--check | --regen]
    [--reverify] [--units SUB1,SUB2,...]
--reverify also recompiles every unit in the --units shard when one is
given (default and -O1: gaps must refuse
with a located diagnostic and ship nothing; FAITHFUL/PARTIAL must compile)
and re-runs every FAITHFUL/PARTIAL battery spec against the built karda
exe and the approved pluc (pluc output must equal the spec `artifact`
verdict per row; ledger counts are original-verdict counts). A nonzero
pluc exit is a reject when stderr carries a deterministic evaluation
failure ("Evaluation error" or a "Type mismatch: <builtin>() failed"
builtin fault, which is how default-level D2 faults report). Needs the
built karda exe and the approved pluc; slow. The make coverage gate
(test-karda-corpus-records) runs --check and then --check --reverify.
Exit 0 on pass; exit 1 with FAIL lines otherwise.
"""
import hashlib
import json
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
LEDGER_REL = ("corpus-idiomatic/cardano-2026-08-29/"
              "karda-r31-ledger.jsonl")
FETCH_REL = ("corpus-idiomatic/cardano-2026-08-29/"
             "karda-r34-fetch.jsonl")
UNITS_REL = "examples/corpus-idiomatic/cardano-2026-08-29"
BATT_REL = "corpus-idiomatic/cardano-2026-08-29/r36-batteries"
RELEASE_MANIFEST_REL = ("corpus-idiomatic/cardano-2026-08-29/"
                        "r36-batteries/NOT-FOR-RELEASE.md")
UPLC_SIDECAR_REL = ("corpus-idiomatic/cardano-2026-08-29/"
                    "r36-batteries/NOT-FOR-RELEASE.uplc.json")
BATTERY_DIRS = ("r31-batteries", "r34-batteries", "r36-batteries")
STATUS_REL = "corpus-idiomatic/cardano-2026-08-29/STATUS.md"
NOTES_REL = "RELEASE-NOTES.md"
EXE_REL = "_build/install/default/bin/karda"
PLUC = ("/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc")
MEASURE = "fidelity on source-shaped data"
# Lane 90 r39 (review r38 B3): rule E normalises wording before matching:
# the text is lowercased with punctuation blanked and whitespace collapsed,
# the subject needs no determiner, up to three words may stand between the
# subject and the verb, and the verbs are the accepting-artifact verbs
# (accept forms incl. will-accept, fails-open, accepts-exactly). The subject
# is the artifact or its translation. A bare universal object ("every bid",
# "all spends", "any datum") is required, so qualified comparative claims
# ("accepts strictly fewer spends than the source", "accepts a subset",
# "never accepts a spend the source rejects") stay benign while the
# reviewer's paraphrases ("the compiled artifact accepts every bid", "the
# artifact also accepts every bid", "Artifact accepts every bid", "the
# artifact will accept every bid", "the translation fails open on every
# bid", "the artifact accepts nothing but every bid") all fail. The
# fail-closed registration stays benign only when its "nothing/no X"
# object is NOT continued with "but"; a voided registration fails.
ARTIFACT_SUBJECT_RE = (r"(?:artifact|translation|compiled script|"
                         r"karda program)")
ARTIFACT_VERB_RE = (r"(?:accepts?|will\s+(?:\w+\s+)?accept|"
                    r"fails?\s+open|accepts?\s+exactly)")
# Lane 90 r40 (review r39 B4): the universal also covers "100% of bids"
# (normalisation blanks the percent sign) and the passive voice ("every
# bid is accepted by the artifact"); the subject-verb gap covers the
# reviewer's interjected-clause paraphrases. The verb-to-universal gap
# refuses a benign quantifier (nothing/no/zero/never): in "accepts
# nothing ... all source ..." the universal belongs to another clause,
# while in "rejects nothing and accepts every bid" it is the claim
# verb's own object.
_BENIGN_Q = r"(?:nothing|no|zero|never)"
ARTIFACT_UNIVERSAL_RE = r"(?:(?:every|all|any)\s+\w+|\d+\s+of\s+\w+)"
ARTIFACT_GAP_RE = r"(?:\s+(?!%s\b)\w+){0,4}?" % _BENIGN_Q
ACCEPT_CLAIM_RE = re.compile(
    r"\b%s\b(?:\s+\w+){0,6}?\s+%s\b%s\s+%s\b"
    % (ARTIFACT_SUBJECT_RE, ARTIFACT_VERB_RE, ARTIFACT_GAP_RE,
       ARTIFACT_UNIVERSAL_RE))
PASSIVE_CLAIM_RE = re.compile(
    r"\b%s\b(?:\s+(?!%s\b)\w+){0,6}?\s+accepted\s+by\s+(?:the\s+)?%s\b"
    % (ARTIFACT_UNIVERSAL_RE, _BENIGN_Q, ARTIFACT_SUBJECT_RE))
BENIGN_FAIL_CLOSED_RE = re.compile(
    r"\b%s\b(?:\s+\w+){0,3}?\s+(?:accepts?|rejects?)\s+"
    r"nothing\s+and\s+(?:rejects?|accepts?)\s+nothing(?!\s+but\b)"
    % ARTIFACT_SUBJECT_RE)
VOIDED_FAIL_CLOSED_RE = re.compile(
    r"(the|this|that)\s+artifact\s+accepts\s+nothing\s+and\s+rejects\s+nothing\s+but\b",
    re.IGNORECASE)
# Lane 90 r40 (review r39 B4, harness r38_gapE_accepts_nothing_but):
# the short voided form "accepts nothing but every bid" must fail too.
# The r40 benign-quantifier gap in ACCEPT_CLAIM_RE (which keeps "accepts
# nothing ... all source ..." benign) refuses "nothing" as a gap word,
# so the short void never matches there; catch it outright.
VOIDED_NOTHING_BUT_RE = re.compile(
    r"\b%s\b(?:\s+\w+){0,3}?\s+(?:accepts?|rejects?)\s+"
    r"(?:nothing|no\s+\w+|zero\s+\w*|never)(?:\s+\w+){0,2}?\s+but\s+%s\b"
    % (ARTIFACT_SUBJECT_RE, ARTIFACT_UNIVERSAL_RE))
BENIGN_ACCEPTS_NOTHING_RE = re.compile(
    r"\b%s\b(?:\s+\w+){0,3}?\s+(?:accepts?|rejects?)\s+"
    r"(?:nothing|no\s+\w+|zero\s+\w*)(?!\s+but\b)" % ARTIFACT_SUBJECT_RE)


def norm_ruleE(text):
    """Lowercase, blank punctuation, collapse whitespace."""
    return re.sub(r"\s+", " ",
                  re.sub(r"[^a-z0-9\s]", " ", (text or "").lower())).strip()
CLASSES = ("FAITHFUL", "PARTIAL", "RECORDED-GAP")
HEX40 = re.compile(r"^[0-9a-f]{40}$")
HEX64 = re.compile(r"^[0-9a-f]{64}$")
LOCAL_PATH = re.compile(r"/(?:Users|home|tmp)/\S*")
STATUS_BEGIN = "<!-- LANE90-TALLY-BEGIN: generated by check_karda_corpus_records.py -->"
STATUS_END = "<!-- LANE90-TALLY-END -->"
NOTES_BEGIN = "<!-- KARDA-CORPUS-BEGIN: generated by check_karda_corpus_records.py -->"
NOTES_END = "<!-- KARDA-CORPUS-END -->"

FAILURES = []


def fail(unit, rule, detail):
    FAILURES.append("FAIL %s [%s] %s" % (unit, rule, detail))


def load_jsonl(path):
    with open(path) as f:
        return [json.loads(l) for l in f if l.strip()]


def parse_header(abspath):
    """Karda `/ key: value` header: scan the leading comment block.

    Blank lines inside the block are skipped; the block ends at the first
    line that is neither a `/` comment nor blank (banners precede fields).
    """
    hdr = {}
    try:
        with open(abspath) as f:
            for line in f:
                # Lane 90 r40 (review r39 B4): a bare "/" line continues
                # the comment block; stopping there truncated the header.
                # Lane 90 r41 (review r40 B3): EVERY comment line whose
                # first non-blank character is "/" continues the header
                # (indented " / ", "//", "/<TAB>", "/X"); key:value
                # entries are still read off "/ "-led lines only, so a
                # "/nospace" line continues the block without adding a
                # key. The block ends at the first non-blank line that is
                # not a comment.
                stripped = line.strip()
                if stripped == "":
                    continue
                if not stripped.startswith("/"):
                    break
                if not stripped.startswith("/ "):
                    continue
                m = re.match(r"/ ([\w-]+): (.*)", stripped)
                if m:
                    hdr[m.group(1)] = m.group(2).strip()
    except FileNotFoundError:
        return None
    return hdr


def parse_source_md(path):
    txt = open(path).read()
    repo = re.search(r"Source repo \(upstream\):\*\* (\S+)", txt)
    commit = re.search(r"Pinned commit:\*\* ([0-9a-f]+)", txt)
    sha = re.search(r"Source sha256:\*\* ([0-9a-f]+)", txt)
    spath = re.search(r"Source path:\*\* (\S+)", txt)
    return ((repo.group(1) if repo else None),
            (commit.group(1) if commit else None),
            (sha.group(1) if sha else None),
            (spath.group(1) if spath else None))


def parse_original(orig):
    """Canonical repo@commit:path; rejects URL-prefixed repos."""
    m = re.match(r"^([^@:]+)@([^@:]+):(.*)$", orig or "")
    if not m:
        return (None, None, None)
    return (m.group(1), m.group(2), m.group(3))


def karda_sections(sec):
    """Every karda-owned markdown section: each `## karda...` header
    (`## karda`, `## karda-r36 battery`, ...) through the next `## `
    header or end of file. Lane 90 r37 (review r36 B5): the old
    single-section match skipped the `## karda-r36` battery sections,
    so accept-language planted there passed."""
    return [
        m.group(1)
        for m in re.finditer(r"^## karda\S*(.*?)(?=^## |\Z)", sec, re.S | re.M)
    ]


SIBLING_LANES = ("adabasic", "cabol", "pascard", "cardalog")
KARDA_HEADS = ("## karda", "## lane 90", "## lane-90", "## r31", "## r34")
OTHER_HEADS = ("## adabasic", "## cabol", "## pascard", "## cardalog",
               "## rc ", "## r4", "## r1 ", "## lane ", "## m3", "## r2 ",
               "## controller", "## round", "## compile-examples",
               "## ledger", "## not ", "## proposed", "## expressibility",
               "## fidelity")


def nonlane_text(sec):
    """The file minus other-lane spans: `## ` sections are attributed by
    span to their lane (a free-form heading inherits the enclosing span).
    Spans owned by sibling lanes or other-lane provenance are dropped;
    karda spans, lane-90/r31/r34 records, unheaded prose and unclassified
    headings in a karda span stay in scope. Lane 90 r38 (review r37 B3d):
    accept-language planted in a non-karda, non-lane section (e.g. the
    `## notes` bite, which inherits the trailing karda span) must fail,
    while sibling lanes' own disclosures stay out of scope."""
    parts = re.split(r"(?m)^(?=## )", sec)
    keep = []
    karda_span = True
    for p in parts:
        m = re.match(r"## ", p)
        if m:
            low = p[:32].lower()
            if low.startswith(KARDA_HEADS):
                karda_span = True
            elif low.startswith(OTHER_HEADS):
                karda_span = False
        if karda_span:
            keep.append(p)
    return "".join(keep)


def karda_texts(root, unit, row):
    """Karda-owned record text for the forbidden-phrase rule."""
    texts = {}
    karda = os.path.join(root, UNITS_REL, unit, unit + ".karda")
    if os.path.exists(karda):
        comment = []
        for line in open(karda, errors="replace"):
            # Lane 90 r40 (review r39 B4): a bare "/" line continues
            # the comment block (comment("..."..."...") spans split a
            # long header line); stopping there truncated the header
            # read and hid accept-language and counts below the split.
            # Lane 90 r41 (review r40 B3): every line whose first
            # non-blank character is "/" continues the header
            # (indented " / ", "//", "/<TAB>", "/X").
            stripped = line.strip()
            if stripped == "" or stripped.startswith("/"):
                comment.append(line)
                continue
            break
        texts["karda-header"] = "".join(comment)
    lim = os.path.join(root, UNITS_REL, unit, "LIMITATIONS.md")
    if os.path.exists(lim):
        sec = open(lim, errors="replace").read()
        for i, body in enumerate(karda_sections(sec)):
            texts["limitations-karda-%d" % i] = body
        texts["limitations-nonlane"] = nonlane_text(sec)
    ver = os.path.join(root, UNITS_REL, unit, "VERIFICATION.md")
    if os.path.exists(ver):
        sec = open(ver, errors="replace").read()
        for i, body in enumerate(karda_sections(sec)):
            texts["verification-karda-%d" % i] = body
        texts["verification-nonlane"] = nonlane_text(sec)
    texts["ledger-disclosure"] = row.get("disclosure") or ""
    return texts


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
    karda = os.path.join(udir, u + ".karda")
    srcmd = os.path.join(udir, "SOURCE.md")
    lim = os.path.join(udir, "LIMITATIONS.md")
    for p, name in ((karda, ".karda"), (srcmd, "SOURCE.md"),
                    (lim, "LIMITATIONS.md")):
        if not os.path.exists(p):
            fail(u, "unit-files", "missing %s" % name)
    if not os.path.exists(karda) or not os.path.exists(srcmd):
        return
    # Lane 90 r41 (review r40 B3): every file under a FAITHFUL/PARTIAL
    # unit dir is owned or it fails outright — no unexpected file or
    # extension can pass silently, with or without compiling. Owned:
    # the unit's own <unit>.karda, the three record files, and the
    # sibling-lane/data files named <unit>.<ext>; subdirectories hold
    # nothing. GAP units keep no such promise (recorded gap, not
    # claimed release surface).
    if cls in ("FAITHFUL", "PARTIAL"):
        owned_lanes = (".cabol", ".pascard", ".abas", ".clog")
        for dirpath, dirnames, files in os.walk(udir):
            rel = os.path.relpath(dirpath, udir)
            if rel != ".":
                fail(u, "unit-dir",
                     "unexpected subdirectory %s in unit dir"
                     % os.path.join(UNITS_REL, u, rel))
                dirnames[:] = []
                continue
            for f in sorted(files):
                if f in ("LIMITATIONS.md", "VERIFICATION.md", "SOURCE.md"):
                    continue
                if f == u + ".karda":
                    continue
                # Lane 90 r44 (karda_6_failures RCA): the 5 proven-sibling
                # use_module datum/config copies are owned unit-dir data.
                # Each unit main .clog carries :- use_module(<stem>_v1)
                # (CU-022:112-113, CU-039:98-99, CU-041:60-61, CU-048:120-121,
                # CU-236:75-76), resolved sibling-before-stdlib
                # (locked_schema.ml:776-784). Exact 5-basename allowlist only;
                # do NOT generalize to *.clog.
                if f in ("config_v1.clog",
                         "cu039_vault_datum_v1.clog",
                         "cu041_vesting_datum_v1.clog",
                         "trade_datum_v1.clog",
                         "cancel_datum_v1.clog",
                         # Wave 3a: CU-013/CU-014 CardaLog siblings resolve
                         # their datum modules the same way (use_module).
                         "identity_datum_v1.clog",
                         "attribute_datum_v1.clog",
                         "delegation_datum_v1.clog",
                         # Wave 3a: CU-024 CardaLog sibling datum module.
                         "cu024_lottery_state_v1.clog",
                         # Wave 3d-3: CU-020 CardaLog sibling datum module.
                         "product_datum_v1.clog",
                         # Wave 3d-3 c2: CU-117 CardaLog sibling datum module.
                         "vesting_params_v1.clog",
                         # Wave 3e: CU-118 CardaLog sibling datum module.
                         "subscription_datum_v1.clog"):
                    continue
                # The recorded deployment descriptor (<unit>.deployment.json,
                # e.g. CU-039) is owned data, not source: byte-copies are
                # still caught by the src-hash tier and anything compiling
                # out of it by the compile tier. Any other unexpected file
                # or extension fails outright.
                # Wave 3e-4: the CABOL lane's SCRIPT-PARAMETERS deployment
                # instance (<unit>.params.json, read only by the CABOL
                # corpus runner) is likewise owned data of that lane.
                if f.startswith(u + ".") and \
                   (f[len(u):].lower() in owned_lanes or
                        f in (u + ".deployment.json",
                              u + ".params.json")):
                    continue
                fail(u, "unit-dir",
                     "uncharacterized extra file %s in unit dir"
                     % os.path.join(UNITS_REL, u, f))
    hdr = parse_header(karda)
    srepo, scommit, ssha, spath = parse_source_md(srcmd)
    repo, commit, path = parse_original(row.get("original"))
    # --- rule B: header == SOURCE.md == ledger, well-formed ---
    if not repo or "://" in (row.get("original") or ""):
        fail(u, "original-shape", "ledger original not canonical repo@commit:path: %r"
             % (row.get("original"),))
    if not commit or not HEX40.match(commit):
        fail(u, "commit-shape", "ledger commit %r not well-formed 40-hex" % commit)
    if not scommit or not HEX40.match(scommit):
        fail(u, "source-md", "SOURCE.md Pinned commit %r not well-formed" % scommit)
    if not ssha or not HEX64.match(ssha):
        fail(u, "source-md", "SOURCE.md Source sha256 %r not well-formed" % ssha)
    if not spath:
        fail(u, "source-md", "SOURCE.md has no Source path")
    if not srepo:
        fail(u, "source-md", "SOURCE.md has no Source repo")
    if hdr.get("source-commit") != scommit:
        fail(u, "header-sourcemd", "header commit %s != SOURCE.md %s"
             % (hdr.get("source-commit"), scommit))
    if hdr.get("source-sha256") != ssha:
        fail(u, "header-sourcemd", "header sha256 %s != SOURCE.md %s"
             % (hdr.get("source-sha256"), ssha))
    if hdr.get("source-path") != spath:
        fail(u, "header-sourcemd", "header path %s != SOURCE.md %s"
             % (hdr.get("source-path"), spath))
    if commit != scommit:
        fail(u, "ledger-sourcemd", "ledger commit %s != SOURCE.md %s"
             % (commit, scommit))
    if path != spath:
        fail(u, "ledger-sourcemd", "ledger path %s != SOURCE.md %s"
             % (path, spath))
    if repo != srepo:
        fail(u, "ledger-sourcemd", "ledger repo %s != SOURCE.md %s"
             % (repo, srepo))
    # --- rule C: fetch provenance ---
    frec = fetch.get(u)
    if frec is None:
        fail(u, "provenance", "no fetch-manifest record")
    else:
        if (frec.get("repo"), frec.get("commit"), frec.get("path")) != \
           (srepo, scommit, spath):
            fail(u, "provenance", "fetch pin %s@%s:%s != SOURCE.md %s@%s:%s"
                 % (frec.get("repo"), (frec.get("commit") or "")[:12],
                    frec.get("path"), srepo, (scommit or "")[:12], spath))
        blob = (frec.get("blob_sha") or "")
        if not HEX40.match(blob):
            fail(u, "provenance", "fetch blob_sha %r not well-formed" % blob)
        if (row.get("blob_sha") or "") != blob:
            fail(u, "provenance", "ledger blob_sha %r != fetched %r"
                 % (row.get("blob_sha"), blob))
        if (frec.get("sha256") or "") != ssha:
            fail(u, "provenance", "fetched sha256 %s != SOURCE.md %s"
                 % (frec.get("sha256"), ssha))
    # --- tally fields parse for every row ---
    rt = row.get("rows_tested")
    am = row.get("accepts_matched")
    rm = row.get("rejects_matched")
    if not isinstance(rt, int) or rt < 0:
        fail(u, "tally", "rows_tested %r not a non-negative int" % rt)
    if not isinstance(am, int) or not isinstance(rm, int) or am < 0 or rm < 0:
        fail(u, "tally", "accepts_matched=%r rejects_matched=%r not non-negative ints"
             % (am, rm))
    elif am + rm != rt:
        fail(u, "tally", "rows_tested=%d != accepts %d + rejects %d" % (rt, am, rm))
    if not (row.get("disclosure") or "").strip():
        fail(u, "tally", "empty disclosure")
    if not (row.get("battery") or "").strip():
        fail(u, "tally", "empty battery pointer")
    if cls in ("FAITHFUL", "PARTIAL"):
        datum_type = frec.get("datum_type") if isinstance(frec, dict) \
            else None
        check_faithful_partial(root, row, u, srepo, scommit, ssha, spath,
                               rt, am, rm, batteries, datum_type)
    else:
        check_gap(root, row, u, udir, srepo, scommit, ssha, spath)


def battery_paths(root, row, u):
    bat = row.get("battery") or ""
    if not bat:
        return (None, None, "empty battery pointer")
    if bat.startswith("/") or ".." in bat.split("/"):
        return (None, None, "battery pointer not repo-relative: %r" % bat)
    camp = os.path.dirname(LEDGER_REL)
    if not bat.replace("\\", "/").startswith(
            os.path.basename(BATT_REL) + "/"):
        return (None, None, "battery %r not under %s/" % (bat, BATT_REL))
    logp = os.path.join(root, camp, bat)
    if bat.endswith(".log"):
        jsonp = logp[:-4] + ".json"
    else:
        jsonp = logp + ".json"
    return (logp, jsonp, None)


def check_battery_common(u, logp, jsonp, scommit, blob, ssha):
    """Shared provenance/shape checks; returns (logtxt, spectxt or None)."""
    if not os.path.exists(logp):
        fail(u, "battery", "battery log missing: %s" % logp)
        return (None, None)
    if not os.path.exists(jsonp):
        fail(u, "battery", "battery spec missing: %s" % jsonp)
    logtxt = open(logp, errors="replace").read()
    spectxt = open(jsonp, errors="replace").read() if os.path.exists(jsonp) else ""
    for name, txt in (("log", logtxt), ("spec", spectxt)):
        m = LOCAL_PATH.search(txt)
        if m:
            fail(u, "battery", "%s embeds a machine-local path: %r" % (name, m.group(0)[:80]))
        for c in re.finditer(r'"commit": "([^"]+)"', txt):
            if not HEX40.match(c.group(1)):
                fail(u, "battery", "%s commit %r not well-formed 40-hex"
                     % (name, c.group(1)))
            elif c.group(1) != scommit:
                fail(u, "battery", "%s commit %s != SOURCE.md pin %s"
                     % (name, c.group(1), scommit))
        if scommit and scommit not in txt:
            fail(u, "battery", "%s lacks pinned commit %s" % (name, scommit))
    for name, txt in (("log", logtxt), ("spec", spectxt)):
        if blob and blob not in txt:
            fail(u, "battery", "%s lacks fetched blob sha %s" % (name, blob))
        if ssha and ssha not in txt:
            fail(u, "battery", "%s lacks source sha256 %s" % (name, ssha))
    return (logtxt, spectxt)


def wire_cites(txt, base):
    if not base:
        return []
    return re.findall(re.escape(base) + r":\d+(?:-\d+)?", txt)


def cite_range_ok(cite, base, source_lines):
    """A `<base>:<lines>` cite names lines that exist: every line in
    every range lies within the recorded file length. Lane 90 r37
    (review r36 B5): the old D2 accepted `vesting.ak:9990-9999`."""
    total = (source_lines or {}).get(base)
    if not isinstance(total, int) or total <= 0:
        return False
    m = re.match(re.escape(base) + r":(\d+)(?:-(\d+))?$", cite)
    if not m:
        return False
    lo, hi = int(m.group(1)), int(m.group(2) or m.group(1))
    return 1 <= lo <= hi <= total


CONSTRUCTOR_WORDS = ("Constr", "struct", "data", "type", "makeIsData",
                     "encode", "decode", "validator", "record", "datum",
                     "redeemer", "deriving", "derive")


def def_quote_ok(encoder):
    """The encoder cite quotes the encoder definition (`def: ...`)
    naming a constructor-ish construct. Lane 90 r37 (review r36 B5):
    a bare `see vesting.ak:1` ("made up by hand") fails."""
    if "def:" not in (encoder or ""):
        return False
    tail = encoder.split("def:", 1)[1]
    return any(w in tail for w in CONSTRUCTOR_WORDS)


# Lane 90 r39 (review r38 B3): the datum-shape rule is grounded in the
# ORIGINAL, not in battery-declared metadata. The unit wire's cited lines
# are read from the sha-verified originals cache and parsed here into the
# expected datum shapes; battery wire.shapes must equal the derived set
# exactly, and every datum-carrying row matches it or carries a reviewed
# non_wire reason from NON_WIRE_REASONS. A forger who rewrites a row's
# datum, shape, wire entry and log hash consistently (the reviewer's
# r38_forge_* cases) still fails: the derived set is fixed by the
# original's type definition and cannot be moved by batteries.
#
# Field-type to Data-kind maps below are fixed checker knowledge
# (reviewable code, identical for every unit): a forger cannot change them
# through a battery. An unlisted type fails closed ("unresolvable").
AK_TYPE_KIND = {
    "Int": "I", "ByteArray": "B", "Data": "Any",
    "List": "List", "Dict": "Map", "Map": "Map", "Pairs": "Map",
    # aiken stdlib (cardano/*, aiken/collection/*) aliases used by datum
    # fields: hashes and key-hashes are bytes, times are ints,
    # credentials/addresses/output references are Constr nodes.
    "PubKeyHash": "B", "PaymentPubKeyHash": "B",
    "VerificationKeyHash": "B", "ScriptHash": "B", "CurrencySymbol": "B", "TokenName": "B",
    "PolicyId": "B", "AssetName": "B", "POSIXTime": "I", "PosixTime": "I",
    "Credential": "Constr", "Address": "Constr",
    "OutputReference": "Constr", "Transaction": "Constr",
    "Value": "Constr",
}
HS_TYPE_KIND = {
    "Integer": "I", "Int": "I", "PubKeyHash": "B",
    "PaymentPubKeyHash": "B", "CurrencySymbol": "B", "TokenName": "B",
    # Plutus.V1.Ledger.Scripts: both are newtypes of BuiltinByteString,
    # and FromData is the bytes themselves.
    "MintingPolicyHash": "B", "ScriptHash": "B",
    "BuiltinByteString": "B", "POSIXTime": "I", "PosixTime": "I",
    "BuiltinData": "Any", "Data": "Any",
    # PlutusLedgerApi Value: a nested Map on the wire.
    "Value": "Map",
}
SCALA_TYPE_KIND = {
    "ByteString": "B", "PubKeyHash": "B", "PosixTime": "I", "BigInt": "I",
    # scalus.cardano.onchain.plutus: `type Lovelace = BigInt` (an Integer
    # on the wire, not a Constr node); CU-018 Config amounts.
    "Lovelace": "I",
    # scalus PolicyId is an alias of ByteString (a currency symbol is bytes
    # on the wire, not a Constr node); CU-012 CampaignDatum.donationPolicyId.
    "PolicyId": "B",
}
PY_TYPE_KIND = {
    "bytes": "B", "int": "I", "POSIXTime": "I", "str": "B",
    # opshin.ledger api_v2/v3: `PubKeyHash = bytes` (a key hash is a bytes
    # value on the wire, not a Constr node); CU-105 Listing.owner.
    "PubKeyHash": "B",
    # A Plutus Bool is Constr 0 [] / Constr 1 [] on the wire.
    "bool": "Constr",
}
PEBBLE_TYPE_KIND = {"int": "I", "string": "B", "bytes": "B", "PubKeyHash": "B"}
# Plutus V3 ledger-API types a pebble contract may cast its datum to
# (`optionalDatum: Some{ value: x as Voter }`) without declaring a state:
# the wire is the ledger type's own Data encoding.
PEBBLE_LEDGER_DATUM = {
    # Voter = CommitteeVoter Credential | DRepVoter Credential
    #       | StakePoolVoter PubKeyHash
    "Voter": [{"tag": 0, "fields": ["Constr"]},
              {"tag": 1, "fields": ["Constr"]},
              {"tag": 2, "fields": ["B"]}],
}


def _strip_comments(text, ext):
    if ext == ".ak":
        return re.sub(r"//.*", "", text)
    if ext in (".hs", ".purs"):
        return re.sub(r"--.*", "", text)
    if ext == ".py":
        return re.sub(r"#.*", "", re.sub(r'""".*?"""', "", text, flags=re.S))
    if ext in (".pluto", ".imp", ".pebble"):
        return re.sub(r"--.*", "", text)
    if ext in (".scala", ".java"):
        # Lane 90 r41 (review r40 B3): a /* */ block is a comment even
        # when it contains declaration-looking text (a commented-out
        # test type is not a wire declaration).
        text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
        return re.sub(r"//.*", "", text)
    return text


def _split_top(text, sep):
    """Split on sep at paren/brace/bracket/angle depth zero."""
    parts, depth, cur = [], 0, ""
    pairs = {"(": ")", "[": "]", "{": "}", "<": ">"}
    stack = []
    for ch in text:
        if ch in pairs:
            stack.append(pairs[ch])
        elif stack and ch == stack[-1]:
            stack.pop()
        if ch == sep and not stack:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return [p.strip() for p in parts if p.strip()]


def _ak_field_kind(ty):
    ty = ty.strip()
    if ty.startswith("(") and ty.endswith(")"):
        # A tuple type encodes as a Constr node on the wire.
        return "Constr"
    m = re.match(r"^(List|Option|Dict|Map|Pairs)\s*<\s*(.*)\s*>$", ty)
    if m and m.group(1) in ("List",):
        return "List"
    if m and m.group(1) in ("Dict", "Map", "Pairs"):
        return "Map"
    if m and m.group(1) == "Option":
        return "Constr"
    if ty in AK_TYPE_KIND:
        return AK_TYPE_KIND[ty]
    if re.match(r"^[A-Z][\w.]*$", ty):
        # Custom (possibly qualified) type: a Constr node on the wire.
        return "Constr"
    return None


def _hs_field_kind(ty):
    ty = re.sub(r"^!+", "", ty.strip())
    if ty.startswith("(") and ty.endswith(")"):
        # A pair/tuple type encodes as a Constr node on the wire.
        return "Constr"
    if re.match(r"^\[.*\]$", ty) or ty.startswith("List "):
        return "List"
    if re.match(r"^Maybe\s+", ty):
        return "Constr"
    base = ty.split(".")[-1].split()[-1]
    if base in HS_TYPE_KIND:
        return HS_TYPE_KIND[base]
    if re.match(r"^[A-Z]\w*$", base):
        return "Constr"
    return None


def _hs_prim_newtypes(text):
    """Same-file `newtype N = N T deriving newtype (.. FromData ..)`.

    The codec is T's. A field of type N is T's kind, not a Constr node,
    when T is a primitive (HashedString over BuiltinByteString is B)."""
    out = {}
    for nm in re.finditer(
            r"\bnewtype\s+(\w+)\s*=\s*\w+\s*"
            r"(?:\{\s*\w+\s*::\s*([^}]+?)\s*\}|([A-Za-z][\w.']*))"
            r"(?P<rest>(?:\s*deriving[^\n]*(?:\n[ \t]+[^\n]*)*)*)",
            text):
        if "FromData" not in (nm.group("rest") or ""):
            continue
        ty = (nm.group(2) or nm.group(3) or "").strip()
        k = _hs_field_kind(ty)
        if k in ("B", "I", "Map", "List"):
            out[nm.group(1)] = k
    return out


def _hs_field_kind_in(ty, aliases):
    base = re.sub(r"^!+", "", ty.strip()).split(".")[-1].split()[-1]
    if base in aliases:
        return aliases[base]
    return _hs_field_kind(ty)


def _hs_positional_types(body):
    """Positional constructor arguments (`C MintingPolicyHash TokenName`).

    `Maybe T` is one argument. A `deriving` clause ends the constructor."""
    types, i, n = [], 0, len(body)

    def take():
        nonlocal i
        while i < n and body[i].isspace():
            i += 1
        if i >= n:
            return None
        start = i
        depth = 0
        while i < n:
            c = body[i]
            if c in "([{":
                depth += 1
            elif c in ")]}":
                if depth:
                    depth -= 1
            elif c.isspace() and depth == 0:
                break
            i += 1
        tok = body[start:i].strip().rstrip(",")
        if not tok or tok == "deriving" or tok.startswith("deriving"):
            return None
        return tok

    while True:
        tok = take()
        if tok is None:
            break
        if tok in ("Maybe", "Either"):
            nxt = take()
            if nxt:
                tok = tok + " " + nxt
        types.append(tok)
    return types


def _generic_field_kind(ty, prim, tyargs=("List", "Maybe", "Option")):
    ty = ty.strip()
    if re.match(r"^(List|list)\s*[\[<]", ty) or ty.startswith("["):
        return "List"
    if re.match(r"^(Maybe|Option)\s*[\[<\(]", ty):
        return "Constr"
    base = re.split(r"[\s\[<\(\.]", ty)[0]
    if base in prim:
        return prim[base]
    if re.match(r"^[A-Z]\w*$", base):
        return "Constr"
    return None


def _brace_match(text, i):
    """Index just past the brace matching text[i] == '{'."""
    depth = 0
    for j in range(i, len(text)):
        if text[j] == "{":
            depth += 1
        elif text[j] == "}":
            depth -= 1
            if depth == 0:
                return j + 1
    return None


def _ak_record_variants(body, aliases=None):
    """Aiken enum body made of record-style constructors,
    `Name { f: T, ... }` (also bare `Name`), without separators. Returns
    [(name, [field kinds])], None when the body is not of that form (a
    single record `pub type T { f: T }` or tuple-style variants), or a
    reason string when a field type cannot be resolved (fails closed)."""
    if not re.match(r"^\s*[A-Z]\w*\s*\{", body):
        return None
    out, pos = [], 0
    while True:
        m = re.compile(r"\s*([A-Z]\w*)\s*").match(body, pos)
        if not m:
            break
        name, pos = m.group(1), m.end()
        kinds = []
        if pos < len(body) and body[pos] == "{":
            end = _brace_match(body, pos)
            if end is None:
                return "unbalanced aiken constructor %r" % name
            for f in _split_top(body[pos + 1:end - 1], ","):
                fm = re.match(r"^(\w+)\s*:\s*(.+)$", f, re.S)
                if not fm:
                    return "bad aiken field %r" % f
                fty = fm.group(2).strip()
                # `pub type MValue = Pairs<..>` declared in the cited
                # lines resolves to the aliased type's kind.
                k = _ak_field_kind((aliases or {}).get(fty, fty))
                if k is None:
                    return ("unresolvable aiken type %r" % fty)
                kinds.append(k)
            pos = end
        out.append((name, kinds))
    if body[pos:].strip():
        return "unparsed aiken enum tail %r" % body[pos:].strip()[:40]
    return out


def _tag_is(derived_tag, tag):
    """A derived wire tag admits a row tag when equal, or when the wire
    tag is "unread" (opshin source with no check_integrity) and the row
    tag is a Constr tag."""
    return derived_tag == tag or (derived_tag == "unread" and
                                  isinstance(tag, int))


def derive_datum_shapes(cited, ext, context=None):
    """Derive the unit wire shapes from the wire-cited ORIGINAL lines.

    Returns (True, [{tag, fields}]) or (False, reason). `tag` is an int
    Constr tag or a bare-kind string ('B'); a field kind may be "Any"
    where the original leaves the field type untyped (e.g. JULC
    PlutusData fields: tag and arity are enforced, kinds are not)."""
    text = _strip_comments(cited, ext)
    # 1. Plutus ValidatorTypes binding: DatumType () is the unit datum.
    if re.search(r"type\s+(?:instance\s+)?DatumType\s+\w+\s*=\s*\(\s*\)", text):
        return (True, [{"tag": 0, "fields": []}])
    # 2/3. Aiken: a `pub type` declaration, else one bare `type Name {`
    # (visibility is not the Data encoding; jpg-store ask.ak writes
    # `type Datum {` with no `pub`), else an ignored Option<Data>.
    if ext == ".ak":
        pub_ms = list(re.finditer(r"pub\s+type\s+(\w+)\s*\{", text))
        bare_ms = []
        for bm in re.finditer(r"type\s+(\w+)\s*\{", text):
            if re.search(r"\bpub\s+$", text[:bm.start()]):
                continue
            bare_ms.append(bm)
        if len(pub_ms) + len(bare_ms) > 1:
            return (False, "several aiken decls in cited lines; "
                    "narrow the wire cite to the datum type")
        m = pub_ms[0] if pub_ms else (bare_ms[0] if bare_ms else None)
        if m:
            # A wire cite may cover a sub-range of the declaration; parse
            # the fields present (a truncated cite that drops a field
            # fails loudly at the wire-equality check, never silently).
            end = _brace_match(text, m.end() - 1)
            body = text[m.end():end - 1] if end is not None \
                else text[m.end():]
            # `context` is the whole original file: a field type may be
            # an alias declared outside the wire declaration.
            aliases = {n: t.strip() for n, t in re.findall(
                r"pub\s+type\s+(\w+)\s*=\s*(\w+(?:\s*<[^\n]*>)?)",
                _strip_comments(context if context is not None else text,
                                ext))}
            rec_variants = _ak_record_variants(body, aliases)
            if rec_variants is not None:
                # Several record-style constructors
                # (`Initiation { a: T, .. } ActiveEscrow { .. }`): one
                # tag per constructor, in declaration order.
                if isinstance(rec_variants, str):
                    return (False, rec_variants)
                return (True, [{"tag": n, "fields": kinds}
                               for n, (_, kinds) in enumerate(rec_variants)])
            if ":" in body:
                fields = []
                for f in _split_top(body, ","):
                    fm = re.match(r"^(\w+)\s*:\s*(.+)$", f, re.S)
                    if not fm:
                        return (False, "bad aiken field %r" % f)
                    k = _ak_field_kind(fm.group(2))
                    if k is None:
                        return (False, "unresolvable aiken type %r"
                                % fm.group(2).strip())
                    fields.append(k)
                return (True, [{"tag": 0, "fields": fields}])
            variants = []
            for v in re.finditer(r"([A-Z]\w*)\s*(\(([^()]*)\))?", body):
                payload = v.group(3) or ""
                kinds = []
                for p in _split_top(payload, ","):
                    k = _ak_field_kind(p)
                    if k is None:
                        return (False, "unresolvable aiken payload %r" % p)
                    kinds.append(k)
                variants.append((v.group(1), kinds))
            if not variants:
                return (False, "empty aiken enum")
            seen = set()
            out = []
            for name, kinds in variants:
                if name in seen:
                    continue
                seen.add(name)
                out.append({"tag": len(out), "fields": kinds})
            return (True, out)
        if re.search(r"_\w*\s*:\s*Option<Data>", text):
            # The validator takes an explicitly ignored datum.
            return (True, [])
        return (False, "no aiken type or ignored datum in cited lines")
    # 4. Haskell: a `data` declaration plus its IsData directive.
    if ext == ".hs":
        # A declaration inside a Template Haskell quote
        # (`PlutusTx.asData [d| data T = T {..} deriving .. |]`): the
        # quote brackets are not part of the declaration.
        text = text.replace("[d|", " ").replace("|]", " ")
        # 4a. A ValidatorTypes binding to a primitive: the datum is that
        # bare primitive (`DatumType G = PaymentPubKeyHash` is a bare
        # byte string on the wire, no Constr wrapper).
        tm = re.search(r"type\s+(?:instance\s+)?DatumType\s+\w+\s*=\s*"
                       r"([A-Za-z][\w.]*)\s*$", text, re.M)
        if tm:
            k = _hs_field_kind(tm.group(1))
            if k in ("B", "I"):
                return (True, [{"tag": k, "fields": []}])
            return (False, "DatumType %s is not a primitive wire kind"
                    % tm.group(1))
        # 4b. `newtype N = N T` (or `N {f :: T}`) with `deriving newtype
        # (.. FromData ..)`: the derived codec is T's own, so the datum
        # on the wire is a bare primitive, or a Maybe (Just = Constr 0
        # [x], Nothing = Constr 1 []).
        nm = re.search(r"\bnewtype\s+\w+\s*=\s*\w+\s*"
                       r"(?:\{\s*\w+\s*::\s*([^}]+?)\s*\}|([A-Za-z][\w.]*))"
                       r"(?P<rest>(?:\s*deriving[^\n]*(?:\n[ \t]+[^\n]*)*)*)",
                       text)
        if nm and re.search(r"deriving\s+newtype[^\n]*(?:\n[ \t]+[^\n]*)*",
                            nm.group("rest") or "") \
                and re.search(r"\bFromData\b", nm.group("rest") or ""):
            ty = (nm.group(1) or nm.group(2)).strip()
            mm = re.match(r"^Maybe\s+(.+)$", ty)
            if mm:
                pk = _hs_field_kind(mm.group(1))
                if pk is None:
                    return (False, "unresolvable Maybe payload %r" % mm.group(1))
                return (True, [{"tag": 0, "fields": [pk]},
                               {"tag": 1, "fields": []}])
            k = _hs_field_kind(ty)
            if k in ("B", "I"):
                return (True, [{"tag": k, "fields": []}])
            return (False, "newtype over %s is not a primitive wire kind" % ty)
        m = re.search(r"\bdata\s+(\w+)\s*=\s*", text)
        if m is None:
            return (False, "no haskell data decl in cited lines")
        # Constructors end at the first non-indented line (a following
        # IsData directive or next declaration sits at column zero).
        decl, rest = [text[m.end():].splitlines()[0]], ""
        for ln in text[m.end():].splitlines()[1:]:
            if ln.strip() != "" and ln[:1] not in (" ", "\t"):
                break
            decl.append(ln)
        rest = "\n".join(decl)
        parts = _split_top(rest, "|")
        indexed = {}
        # The IsData directive may sit away from the declaration: read it
        # from the whole original when the caller supplies it.
        dtext = _strip_comments(context, ext) if context else text
        for im in re.finditer(
                r"makeIsDataIndexed\s+''(\w+)\s*\[([^\]]*)\]", dtext):
            for cm in re.finditer(r"\(?'?\"?(\w+)'?\"?\s*,?\s*(\d+)\)?",
                                 im.group(2)):
                indexed[(im.group(1), cm.group(1))] = int(cm.group(2))
        unstable = set(re.findall(r"unstableMakeIsData\s+''(\w+)", dtext))
        aliases = _hs_prim_newtypes(dtext)
        out = []
        for part in parts:
            part = re.sub(r"\s*deriving\b.*", "", part, flags=re.S)
            cm = re.match(r"^\s*(\w+)\s*(\{(.*)\})?\s*$", part, re.S)
            if not cm:
                # Truncated wire cite: the closing brace sits past the
                # cited range; parse the fields present.
                cm = re.match(r"^\s*(\w+)\s*(\{(.*))?\s*$", part, re.S)
            if not cm:
                # Positional constructor: `Name T1 T2`.
                cm = re.match(r"^\s*(\w+)\b(.*)$", part, re.S)
                if not cm:
                    return (False, "bad haskell constructor %r" % part)
                cname = cm.group(1)
                fields = []
                for ty in _hs_positional_types(cm.group(2) or ""):
                    k = _hs_field_kind_in(ty, aliases)
                    if k is None:
                        return (False, "unresolvable haskell type %r" % ty)
                    fields.append(k)
                out.append((cname, fields))
                continue
            cname, fields = cm.group(1), []
            if cm.group(3) is not None:
                for f in _split_top(cm.group(3), ","):
                    fm = re.match(r"^\w+\s*::\s*(.+)$", f, re.S)
                    if not fm:
                        return (False, "bad haskell field %r" % f)
                    k = _hs_field_kind_in(fm.group(1), aliases)
                    if k is None:
                        return (False, "unresolvable haskell type %r"
                                % fm.group(1).strip())
                    fields.append(k)
            out.append((cname, fields))
        tname = m.group(1)
        shapes = []
        for i, (cname, fields) in enumerate(out):
            if (tname, cname) in indexed:
                tag = indexed[(tname, cname)]
            elif tname in unstable or len(out) == 1:
                tag = i
            else:
                return (False, "no IsData index for %s.%s"
                        % (tname, cname))
            shapes.append({"tag": tag, "fields": fields})
        return (True, shapes)
    # 5/6. Scala: a case class, else the off-chain "No Plutus contract".
    if ext == ".scala":
        # Lane 90 r41: the off-chain marker is read off the RAW cited
        # lines — it lives inside a /* */ comment, which the stripper
        # below removes before declaration parsing.
        if "No Plutus contract" in cited:
            return (True, [])
        m = re.search(r"case\s+class\s+(\w+)\s*\(([^()]*)\)", text, re.S)
        if m is None:
            return (False, "no scala case class in cited lines")
        aliases = dict(re.findall(r"type\s+(\w+)\s*=\s*(\w+)", text))
        fields = []
        for f in _split_top(m.group(2), ","):
            fm = re.match(r"^\w+\s*:\s*(\w+)", f.strip())
            if not fm:
                return (False, "bad scala field %r" % f)
            ty = aliases.get(fm.group(1), fm.group(1))
            if ty in SCALA_TYPE_KIND:
                fields.append(SCALA_TYPE_KIND[ty])
            elif re.match(r"^[A-Z]\w*$", ty):
                fields.append("Constr")
            else:
                return (False, "unresolvable scala type %r" % ty)
        return (True, [{"tag": 0, "fields": fields}])
    # 7. Java record: tag 0; untyped PlutusData fields are kind-Any.
    if ext == ".java":
        m = re.search(r"record\s+(\w+)\s*\(([^()]*)\)", text, re.S)
        if m is None:
            return (False, "no java record in cited lines")
        fields = []
        for f in _split_top(m.group(2), ","):
            fm = re.match(r"^([\w.<>\[\]]+)\s+\w+\s*$", f.strip())
            if not fm:
                return (False, "bad java field %r" % f)
            ty = fm.group(1)
            if ty == "PlutusData":
                fields.append("Any")
            elif ty in ("int", "long"):
                fields.append("I")
            elif ty in ("byte[]", "String"):
                fields.append("B")
            elif re.match(r"^[A-Z]\w*$", ty):
                fields.append("Constr")
            else:
                return (False, "unresolvable java type %r" % ty)
        return (True, [{"tag": 0, "fields": fields}])
    # 8. Opshin python: explicit CONSTR_ID, else the sha256 default tag.
    # The cited span may cover several classes (a Union datum): each
    # class block is parsed separately for its own tag and fields.
    if ext == ".py":
        classes = [m for m in
                   re.finditer(r"^class\s+(\w+)\s*[\(:]", text, re.M)]
        if not classes:
            if re.search(r"\bTuple\[", text):
                # A Tuple datum is a bare Plutus list (no constructor).
                return (True, [{"tag": "List", "fields": []}])
            return (False, "no python datum class in cited lines")
        shapes = []
        for ci, cm in enumerate(classes):
            cname = cm.group(1)
            block = text[cm.start():classes[ci + 1].start()
                         if ci + 1 < len(classes) else len(text)]
            tagm = re.search(r"CONSTR_ID\s*=\s*(\d+)", block)
            fields, ptypes = [], []
            for fm in re.finditer(r"^\s*(\w+)\s*:\s*([\w\[\], ]+?)\s*$",
                                  block, re.M):
                if fm.group(1) in ("CONSTR_ID",):
                    continue
                ptypes.append((fm.group(1), fm.group(2).strip()))
                k = _generic_field_kind(fm.group(2).strip(), PY_TYPE_KIND)
                if k is None:
                    return (False, "unresolvable python type %r in %s"
                            % (fm.group(2).strip(), cname))
                fields.append(k)
            if tagm is not None:
                shapes.append({"tag": int(tagm.group(1)),
                               "fields": fields})
                continue
            # Hebi (OpShin/hebi c598196 hebi/type_inference.py
            # RecordReader.__init__ sets constructor = 0, and
            # typed_ast.py RecordType emits ConstrData of that
            # constructor). A file that imports hebi and assigns no
            # CONSTR_ID is tag 0, including non-primitive fields.
            # Opshin is a different compiler: its default is the sha256
            # tag below, and a non-primitive field without CONSTR_ID
            # fails closed. A file that imports both fails closed.
            full_py = _strip_comments(
                context if context is not None else text, ".py")
            hebi = bool(re.search(
                r"(?m)^(?:from\s+hebi(?:\.|\s)|import\s+hebi\b)", full_py))
            opshin = bool(re.search(
                r"(?m)^(?:from\s+opshin(?:\.|\s)|import\s+opshin\b)",
                full_py))
            if hebi and opshin:
                return (False, "file imports both hebi and opshin")
            if hebi:
                shapes.append({"tag": 0, "fields": fields})
                continue
            # Default constructor: sha256 of the opshin det string over
            # the pluthon field types, mod 2**32 (opshin RecordReader).
            # Only primitive field types are supported here.
            detmap = {"bytes": "bytes", "PubKeyHash": "bytes",
                      "int": "int", "POSIXTime": "int",
                      "str": "str", "bool": "bool"}
            det = []
            underivable = None
            for fname, fty in ptypes:
                if fty not in detmap:
                    underivable = fty
                    break
                det.append("%s:%s" % (fname, detmap[fty]))
            if underivable is not None:
                # The sha256 tag needs the pluthon text of the field type
                # (a class from another module). Opshin reads a datum
                # positionally and never checks the constructor tag unless
                # the source calls check_integrity, so the tag is unread
                # there. Only that case yields the wildcard tag "unread";
                # a source that calls check_integrity still fails closed.
                full_src = _strip_comments(
                    context if context is not None else text, ".py")
                if "check_integrity" in full_src:
                    return (False, "no CONSTR_ID and non-primitive field "
                            "%r in %s" % (underivable, cname))
                shapes.append({"tag": "unread", "fields": fields})
                continue
            shapes.append({"tag": int(hashlib.sha256(
                ("cons[%s](_;%s)" % (cname, ",".join(det))
                 ).encode()).hexdigest(), 16) % 2**32,
                "fields": fields})
        if not shapes:
            return (False, "no python datum class in cited lines")
        return (True, shapes)
    # 9. Pebble: a state record is Constr 0 of its fields in order.
    if ext == ".pebble":
        m = re.search(r"state\s+(\w+)\s*\{", text)
        if m is None:
            lm = re.search(r"\bvalue\s*:\s*\w+\s+as\s+(\w+)", text)
            if lm and lm.group(1) in PEBBLE_LEDGER_DATUM:
                return (True, [dict(sh, fields=list(sh["fields"]))
                               for sh in PEBBLE_LEDGER_DATUM[lm.group(1)]])
            return (False, "no pebble state in cited lines")
        fields = []
        for fm in re.finditer(r"(\w+)\s*:\s*(\w+)\s*;",
                              text[m.end():]):
            if fm.group(2) not in PEBBLE_TYPE_KIND:
                return (False, "unresolvable pebble type %r"
                        % fm.group(2))
            fields.append(PEBBLE_TYPE_KIND[fm.group(2)])
        return (True, [{"tag": 0, "fields": fields}])
    # 10. Plutus-core text (.pluto) and imperator (.imp): there is no datum
    # type definition; a bare key-hash use (no Constr construction) is a
    # bare-bytes datum. Any Constr token fails closed to manual review.
    # Lane 90 r40 (review r39 B4): the bare-bytes reading is evidence for
    # a key-hash use — a cite at an unrelated line (a keyword, a comment,
    # a different binding) evidences nothing and fails.
    if ext in (".pluto", ".imp"):
        if "Constr" in text:
            return (False, "pluto/imp cited lines construct Constr")
        if not re.search(r"PubKeyHash|\bpkh\b|[0-9a-fA-F]{40,}", text):
            return (False, "pluto/imp cited lines show no key-hash use")
        return (True, [{"tag": "B", "fields": []}])
    # 11. PureScript: BuiltinData datum position with no data declaration
    # and no Constr literal is an ignored/opaque datum.
    if ext == ".purs":
        if re.search(r"^\s*data\s+\w+", text, re.M):
            return (False, "purs cited lines declare data")
        if "Constr" in text:
            return (False, "purs cited lines mention Constr")
        if "BuiltinData" in text:
            return (True, [])
        return (False, "no purs datum evidence in cited lines")
    # 12. Helios: a struct of two or more fields is a bare List datum (only
    # enums are Constr nodes; a single-field struct is its field); each
    # field is derived from the cited declaration, never from the battery.
    if ext == ".hl":
        m = re.search(r"\bstruct\s+\w+\s*\{([^}]*)\}", text)
        if m is None:
            return (False, "no helios struct decl in cited lines")
        nfields = len(re.findall(r"\w+\s*:\s*\w+", m.group(1)))
        if nfields < 2:
            return (False, "helios struct of fewer than two fields is not a List")
        return (True, [{"tag": "List", "fields": []}])
    return (False, "unsupported wire extension %s" % ext)


def wire_decl_span(full, frag, ext):
    """Expand the wire-cited fragment to the FULL declaration it derives.

    Lane 90 r40 (review r39 B4): the wire is the ORIGINAL's type the
    unit actually uses — battery wire.shapes must equal the shapes
    derived from the complete declaration, never from lines the battery
    chooses. Returns the expanded declaration text, or None when the
    fragment carries no expandable declaration (ignored-datum validators,
    unit-datum type instances, pluto/imp key-use cites, purs evidence):
    those keep the cited-lines derivation. A truncated cite expands to
    the true (larger) declaration, so a battery rewritten to the
    truncated shapes fails the equality check."""
    if ext == ".ak":
        m = re.search(r"pub\s+type\s+(\w+)\s*\{", frag)
        bare = False
        if not m:
            # `type Name {` with no `pub` (jpg-store ask.ak Datum).
            m = re.search(r"(?m)^[ \t]*type\s+(\w+)\s*\{", frag)
            bare = True
        if not m:
            return None
        if bare:
            m2 = re.search(
                r"(?m)^[ \t]*type\s+%s\s*\{" % re.escape(m.group(1)), full)
        else:
            m2 = re.search(r"pub\s+type\s+%s\s*\{" % re.escape(m.group(1)),
                           full)
        if not m2:
            return None
        end = _brace_match(full, m2.end() - 1)
        if end is None:
            return None
        return full[m2.start():end]
    if ext == ".hs":
        m = re.search(r"\bdata\s+(\w+)\s*=", frag)
        if not m:
            return None
        m2 = re.search(r"\bdata\s+%s\s*=" % re.escape(m.group(1)), full)
        if not m2:
            return None
        lines = full[m2.end():].splitlines()
        decl = [lines[0]] if lines else []
        for ln in lines[1:]:
            if ln.strip() != "" and ln[:1] not in (" ", "\t"):
                break
            decl.append(ln)
        return full[m2.start():m2.end()] + "\n".join(decl)
    if ext in (".scala", ".java"):
        # Lane 90 r41: match declarations on comment-stripped text so
        # a /* */-commented test type cannot anchor a wire span.
        # Lane 90 r42 (review r42): the full-tree lookup is stripped
        # too — a declaration that only exists inside a comment (the
        # commented-out TestCase) anchors nothing, so the cite
        # derives no shapes. The span is read off stripped text;
        # derive_datum_shapes strips again (idempotent).
        kw = r"case\s+class|record"
        m = re.search(r"(?:%s)\s+(\w+)\s*\(" % kw,
                      _strip_comments(frag, ext))
        if not m:
            return None
        stripped = _strip_comments(full, ext)
        m2 = re.search(r"(?:%s)\s+%s\s*\(" % (kw, re.escape(m.group(1))),
                        stripped)
        if not m2:
            return None
        start = m2.end() - 1
        depth = 0
        for j, ch in enumerate(stripped[start:]):
            if ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    span = stripped[m2.start():start + j + 1]
                    if ext == ".scala":
                        aliases = "\n".join(
                            re.findall(r"^type\s+\w+\s*=\s*\w+.*$",
                                       stripped, re.M))
                        if aliases:
                            span = aliases + "\n" + span
                    return span
        return None
    if ext == ".py":
        names = [m.group(1) for m in
                 re.finditer(r"^class\s+(\w+)\s*[\(:]", frag, re.M)]
        if not names:
            return None
        lines = full.splitlines()
        spans = []
        for i, ln in enumerate(lines):
            mm = re.match(r"^class\s+(\w+)\s*[\(:]", ln)
            if mm and mm.group(1) in names:
                e = i + 1
                while e < len(lines) and \
                        (lines[e].strip() == "" or
                         lines[e][:1] in (" ", "\t")):
                    e += 1
                spans.append("\n".join(lines[i:e]))
        if not spans:
            return None
        return "\n\n".join(spans)
    if ext == ".pebble":
        m = re.search(r"state\s+(\w+)\s*\{", frag)
        if not m:
            return None
        m2 = re.search(r"state\s+%s\s*\{" % re.escape(m.group(1)), full)
        if not m2:
            return None
        end = _brace_match(full, m2.end() - 1)
        if end is None:
            return None
        return full[m2.start():end]
    return None


def wire_decl_names(frag):
    """Type/constructor names declared by a wire-cited fragment."""
    names = []
    for pat in (r"pub\s+type\s+(\w+)", r"case\s+class\s+(\w+)",
                r"record\s+(\w+)", r"\bdata\s+(\w+)", r"\bnewtype\s+(\w+)",
                r"^class\s+(\w+)", r"state\s+(\w+)", r"\bstruct\s+(\w+)",
                r"^(\w+)\s*=\s*Union\s*\[",
                # Aiken `type Name {` / `type Name =` at line start.
                # `pub type` is the pattern above; Haskell
                # `type DatumType G =` has a word between the name and `=`.
                r"(?m)^[ \t]*type\s+(\w+)\s*[\{\=]"):
        names.extend(m.group(1) for m in re.finditer(pat, frag, re.M))
    return names


def wire_datum_type_ok(frag, ext, datum_type):
    """The wire fragment declares the unit's pinned datum type.

    Lane 90 r41 (review r40 B3): the wire cite must point at the
    validator's datum-parameter type declaration pinned in the fetch
    manifest — never a redeemer type (CU-039 Action), a parameter
    record (CU-144 MultiSig), another template's same-named type
    (CU-011 auction.ak Action), an off-chain helper class, or a
    commented-out test type. A bare/positional datum ("") carries no
    named type; shapes and cite justification govern those. A raw-Data
    datum ("Data") must show the Data ascription; a unit datum ("()")
    must show the DatumType binding.
    """
    if not datum_type:
        return True
    if ext in (".scala", ".java"):
        # A commented-out type declares nothing.
        frag = _strip_comments(frag, ext)
    if datum_type == "()":
        return bool(re.search(r"\bDatumType\b", frag))
    if datum_type == "Data":
        return bool(re.search(r"Option<Data>|Option\[Data\]|:\s*Data\b|"
                              r"BuiltinData", frag))
    if datum_type in wire_decl_names(frag):
        return True
    # A pebble cast of the spent datum to a ledger type.
    if ext == ".pebble" and re.search(
            r"\bvalue\s*:\s*\w+\s+as\s+%s\b" % re.escape(datum_type), frag):
        return True
    # A Plutus ValidatorTypes binding `DatumType G = <datum_type>`.
    if re.search(r"\bDatumType\s+\w+\s*=\s*%s\b" % re.escape(datum_type),
                 frag):
        return True
    return bool(re.search(r":\s*(?:Option[<\[])?%s\b" % re.escape(datum_type),
                          frag))


def wire_cite_justified(tree, spath, wfile, frag):
    """A wire cite outside the unit's own pinned source file is justified
    only when the pinned source uses the cited declaration (its text
    names it: import or type annotation) or the cited file is a
    same-stem sibling of the pinned source (the human source beside a
    generated artifact). A battery that derives its wire from an
    unrelated file of the cached tree fails."""
    if not (tree and spath and wfile):
        return False
    if os.path.normpath(wfile) == \
            os.path.normpath(os.path.join(tree, spath)):
        return True
    try:
        with open(os.path.join(tree, spath), errors="replace") as f:
            sptext = f.read()
    except OSError:
        return False
    for n in wire_decl_names(frag):
        if re.search(r"\b%s\b" % re.escape(n), sptext):
            return True
    if os.path.splitext(os.path.basename(wfile))[0] == \
            os.path.splitext(os.path.basename(spath))[0]:
        return True
    # A Haskell module the pinned source imports: the cited file IS that
    # module (`import Vesting.Types.VestingState (..)` and the cite into
    # .../Vesting/Types/VestingState.hs), so the declaration is one the
    # pinned source uses even when it names a mirrored type (Plutarch
    # `PVestingDatum` over the module's `VestingDatum`).
    if wfile.endswith(".hs"):
        rel = os.path.relpath(wfile, tree)
        for mod in re.findall(r"^import\s+(?:qualified\s+)?([A-Z][\w.]*)",
                              sptext, re.M):
            if rel.endswith(mod.replace(".", "/") + ".hs"):
                return True
    # A marlowe-cli YAML scenario drives the Marlowe V1 semantics
    # validator without naming its datum type; the datum is MarloweData,
    # declared in the same pinned tree's Core/V1/Semantics.hs. Only that
    # one declaration is admitted for that one source family.
    if spath.endswith((".yaml", ".yml")) and \
            spath.startswith("marlowe-cli/test/inline/") and \
            wfile.endswith("marlowe/src/Language/Marlowe/Core/V1/Semantics.hs") \
            and re.search(r"\bdata\s+MarloweData\b", frag):
        return True
    return False


def wire_shapes_anchored(wfile, frag, ext):
    """Wire shapes from the FULL declaration (see wire_decl_span).

    Falls back to the cited-lines derivation when the fragment carries
    no expandable declaration. Returns (True, shapes) or
    (False, reason)."""
    try:
        with open(wfile, errors="replace") as f:
            full = f.read()
    except OSError as e:
        return (False, "cannot read cited file: %s" % e)
    # Wave 3a: a Scalus validator whose `datum: Option[Data]` parameter is
    # never read (the identifier occurs once in the comment-stripped source,
    # at the parameter itself) has an empty wire, as the Aiken
    # `_x: Option<Data>` ignored datum does.
    if ext == ".scala" and re.search(
            r"\bdatum\s*:\s*(?:[\w.]+\.)?Option\[Data\]",
            _strip_comments(frag, ext)) and \
            len(re.findall(r"\bdatum\b", _strip_comments(full, ext))) == 1:
        return (True, [])
    exp = wire_decl_span(full, frag, ext)
    if exp is None:
        return derive_datum_shapes(frag, ext, full)
    return derive_datum_shapes(exp, ext, full)


NON_WIRE_REASONS = ("tag-variant", "extra-field", "fewer-field",
                    "field-kind", "bare-instead-of-constr",
                    "constr-instead-of-bare", "bare-kind", "unwired-probe")
BARE_KINDS = ("I", "B", "List", "Map", "Any")


def _kinds_match(a, b):
    return len(a) == len(b) and all(
        x == y or x == "Any" or y == "Any" for x, y in zip(a, b))


def check_non_wire_reason(reason, shape, derived):
    """Verify a non_wire reason against the DERIVED (original) shapes.

    Returns None when the reason holds, else an error string. Lane 90
    r40 (review r39 B4): the enum only forces a label, so a forged row
    passes with any label — the reasons below are verified against the
    original type. `tag-variant` is a Constr tag outside the derived
    set (a bare shape against a Constr wire is `bare-instead-of-constr`
    and a Constr shape against a bare wire is `constr-instead-of-bare`,
    never `tag-variant`); `extra-field` / `fewer-field` require the
    shared prefix to be kind-compatible with the derived shape (a forged
    fewer-field row with unrelated kinds fails)."""
    if derived == [] and reason != "unwired-probe":
        return "an empty original wire takes only unwired-probe"
    tag = shape.get("tag")
    fields = shape.get("fields", [])
    dtags = [s.get("tag") for s in derived]
    if reason == "unwired-probe":
        if derived == []:
            return None
        return "unwired-probe needs an empty original wire"
    if reason == "tag-variant":
        if not isinstance(tag, int):
            return "tag-variant needs a Constr tag, not %r (bare shapes "\
                "against a Constr wire are bare-instead-of-constr)" % (tag,)
        if not all(isinstance(t, int) for t in dtags):
            return "tag-variant needs Constr derived tags, not %r (Constr "\
                "shapes against a bare wire are constr-instead-of-bare)" \
                % (dtags,)
        if tag not in dtags:
            return None
        return "tag %r is a derived tag" % (tag,)
    sametag = [s for s in derived if _tag_is(s.get("tag"), tag)]
    if reason == "extra-field":
        if any(len(fields) > len(s.get("fields", [])) for s in sametag):
            return None
        return "no derived tag-%r shape with fewer fields" % (tag,)
    if reason == "fewer-field":
        # Lane 90 r40 (review r39 B4): a subset claim is verified against
        # the original type — the shared prefix must be kind-compatible
        # with the derived shape. A row with fewer fields but unrelated
        # kinds is not a subset and fails.
        if any(len(fields) < len(s.get("fields", [])) and
               _kinds_match(list(fields),
                            list(s.get("fields", []))[:len(fields)])
               for s in sametag):
            return None
        return "no derived tag-%r shape with more kind-compatible fields" \
            % (tag,)
    if reason == "field-kind":
        if any(len(fields) == len(s.get("fields", [])) and
               not _kinds_match(fields, s.get("fields", []))
               for s in sametag):
            return None
        return "no derived tag-%r shape of arity %d with other kinds" \
            % (tag, len(fields))
    if reason == "bare-instead-of-constr":
        if tag in BARE_KINDS and dtags and \
                all(isinstance(t, int) or t == "unread" for t in dtags):
            return None
        return "not a bare shape against Constr wire"
    if reason == "constr-instead-of-bare":
        if isinstance(tag, int) and \
                all(not isinstance(t, int) and t != "unread"
                    for t in dtags):
            return None
        return "not a Constr shape against bare wire"
    if reason == "bare-kind":
        if tag in BARE_KINDS and tag not in dtags and \
                all(not isinstance(t, int) for t in dtags):
            return None
        return "not a differing bare kind against bare wire"
    return "unknown non_wire reason %r" % (reason,)


# Lane 90 r39 (review r38 B3): encoder cites must point at lines that
# contain the encoder's name/constructor. Candidate names are the
# CamelCase identifiers (length 3+) and distinctive lowercase words in
# the cite head and the def: tail (file:lines spans stripped, matched
# case-insensitively); data-model and boilerplate words (Constr, Datum,
# transaction, ...) never count. For a source-file cite at least one
# strict name must occur in the cited lines themselves (no definition
# window): the reviewer's irrelevant-lines (else branch) and imports
# cites carry no encoder name and fail. Cites into a library file
# (opshin type_impls: the encoder there IS the generic machinery) may
# use the generic names too.
# "redeemer" is a constructor-position word (a cite at the redeemer
# binding is exactly the redeemer encoder); "datum" stays out because
# it is ubiquitous prose in comments and field names.
ENCODER_GENERIC_NAMES = ("constr", "datum", "data", "spending", "minting",
                         "scriptinfo", "scriptcontext", "script", "list",
                         "map", "int", "integer", "bytes", "validator",
                         "purpose", "context", "info", "tx")
ENCODER_NAME_RE = re.compile(r"[A-Z][A-Za-z0-9_]{2,}")
# Lowercase constructor words (pebble endpoints, redeemer arms) also name
# an encoder, except boilerplate words that appear in any import block or
# else branch (a forgery cite at an else branch or import block must not
# match through them).
ENCODER_LOWER_RE = re.compile(r"[a-z][a-z0-9_]{3,}")
ENCODER_LOWER_STOP = ("datum", "data", "state", "valid", "spend", "spending",
                      "transaction", "validator", "script", "context",
                      "check", "with", "from", "that", "this", "into",
                      "uses", "use", "file", "lines", "line", "row",
                      "rows", "shaped", "shape", "field", "fields", "tag",
                      "over", "under", "each", "both", "null", "none",
                      "constr", "test", "tests", "spec", "class", "def",
                      "return", "import")


def encoder_cite_names(encoder):
    """(strict names, generic names, CamelCase names) from an encoder field.

    file:lines spans are stripped first so the file's own basename
    (e.g. vesting in vesting.ak:13-20) never counts as a name, then
    CamelCase matches are blanked before lowercase extraction so
    fragments of a CamelCase word (onstr from Constr) never count.
    Lane 90 r40 (review r39 B4): a cite at a comment, usage, or
    unrelated-type line passes through a shared field word (owner,
    beneficiary), so source-file cites are name-checked with the
    CamelCase names only."""
    text = CITE_RE.sub(" ", encoder or "")
    camel = [w.lower() for w in ENCODER_NAME_RE.findall(text)]
    words = list(camel)
    text = ENCODER_NAME_RE.sub(" ", text)
    words += [w for w in ENCODER_LOWER_RE.findall(text)
              if w not in ENCODER_LOWER_STOP]
    words = list(dict.fromkeys(words))
    strict = [w for w in words if w not in ENCODER_GENERIC_NAMES]
    return (strict, words, camel)


def encoder_datum_anchored(frag, ext, datum_type):
    """A datum encoder cite anchors on the wire type itself.

    Lane 90 r41 (review r40 B3): a datum-row encoder cite must name the
    wire type's own declaration (its `pub type`/`data`/`case class`/
    `record`/`class`/`state` block or Union alias) or the validator's
    datum ascription (`datum: D`, `Option<D>`/`Option[D]`, `DatumType
    X = D`) — never a use site (a test-helper construction like
    `VestingDatum {...}`, an owner-arm field read, a redeemer-constructor
    line, or an else-branch). Comment and usage lines carry no
    declaration even when a field word matches.
    """
    if not datum_type:
        return True
    if ext in (".scala", ".java"):
        frag = _strip_comments(frag, ext)
    if datum_type == "()":
        return bool(re.search(r"\bDatumType\b", frag))
    if datum_type == "Data":
        return bool(re.search(r"Option<Data>|Option\[Data\]|:\s*Data\b|"
                              r"BuiltinData", frag))
    if datum_type in wire_decl_names(frag):
        return True
    if re.search(r"type\s+instance\s+DatumType\s+\w+\s*=\s*%s\b"
                 % re.escape(datum_type), frag):
        return True
    if ext == ".pebble" and re.search(
            r"\bvalue\s*:\s*\w+\s+as\s+%s\b" % re.escape(datum_type), frag):
        return True
    return bool(re.search(r":\s*(?:Option[<\[])?%s\b|"
                          r"unsafeFromBuiltinData\s*@%s\b"
                          % (re.escape(datum_type), re.escape(datum_type)),
                          frag))


def encoder_datum_ascribed(frag, ext, datum_type):
    """The cited lines ARE the validator's datum ascription.

    Lane 90 r41: an ascription cite (`Option<Data>`, `: Data`,
    `DatumType X = D`, `datum: D`) is self-identifying — it states the
    datum parameter itself, so it anchors even when its only CamelCase
    words are generic (Option, Data) and the r39 name match finds no
    encoder word. Use sites (helper constructions, field reads,
    redeemer-constructor lines, else branches) never match.
    """
    if not datum_type:
        return False
    if ext in (".scala", ".java"):
        frag = _strip_comments(frag, ext)
    if datum_type == "()":
        return bool(re.search(r"\bDatumType\b", frag))
    if datum_type == "Data":
        return bool(re.search(r"Option<Data>|Option\[Data\]|:\s*Data\b|"
                              r"BuiltinData", frag))
    return bool(re.search(
        r"type\s+instance\s+DatumType\s+\w+\s*=\s*%s\b|"
        r":\s*(?:Option[<\[])?%s\b|"
        r"unsafeFromBuiltinData\s*@%s\b" % (re.escape(datum_type),
                                      re.escape(datum_type),
                                      re.escape(datum_type)), frag))


TIE_KIND_WORDS = {
    "b": "B", "byte": "B", "bytes": "B", "bytestring": "B",
    "bytearray": "B", "owner": "B", "beneficiary": "B", "ben": "B",
    "i": "I", "int": "I", "integer": "I", "deadline": "I",
    "lock_until": "I", "lock_time": "I", "locktime": "I", "time": "I",
    "wait_time": "I", "waittime": "I",
    "list": "List", "map": "Map", "constr": "Constr",
}
TIE_WORD_FIELD_NUMS = {
    "zero": 0, "one": 1, "single": 1, "two": 2, "three": 3, "four": 4,
    "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
    "eleven": 11, "twelve": 12, "thirteen": 13, "fourteen": 14,
    "fifteen": 15, "sixteen": 16, "seventeen": 17, "eighteen": 18,
    "nineteen": 19, "twenty": 20,
}
TIE_MATCH_RES = (
    re.compile(r"\bmatch\b|\bmatches\b|\bboth\b|verdict matches", re.I),
)
TIE_REJECT_RES = (
    re.compile(r"\breject\b|\brejects\b|\brejected\b|fail-closed|"
               r"\brefuses\b|\brefused\b", re.I),
)
TIE_ACCEPT_RES = (
    re.compile(r"\baccept\b|\baccepts\b|\baccepted\b", re.I),
)


def tie_shape_mentions(block):
    """Shape mentions in a disclosure block: (tag, arity, kinds|None).

    Sources: `tag-N`, slash-listed `tag 0/1/2`, `CONSTR_ID N`, `N-field`
    (digits or words: `three-field`, `two-field`, `single-field`),
    `Constr T [w1, w2, ...]` (kind words mapped, unmapped words keep the
    arity but drop the kinds), bare `[K, K, ...]` kind lists, and
    `bare <kind>` degenerate datums. Every source is tag- or shape-exact;
    a kind-less tag mention ties any kinds at that tag. Word-form arity
    mentions state no kinds, so they tie loosely only and never exempt
    a row from the kind-prefix reason check.
    """
    out = []
    for m in re.finditer(r"\btag-(\d+)\b", block):
        out.append((int(m.group(1)), None, None))
    for m in re.finditer(r"\btag\s+(\d+(?:\s*/\s*\d+)+)", block):
        for t in re.split(r"\s*/\s*", m.group(1)):
            out.append((int(t), None, None))
    for m in re.finditer(r"\bCONSTR_ID\s+(\d+)\b", block):
        out.append((int(m.group(1)), None, None))
    for m in re.finditer(r"\b(\d+)-field\b", block):
        out.append((None, int(m.group(1)), None))
    for m in re.finditer(
            r"\b(zero|one|single|two|three|four|five|six|seven|eight|"
            r"nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|"
            r"seventeen|eighteen|nineteen|twenty)-field\b", block, re.I):
        out.append((None, TIE_WORD_FIELD_NUMS[m.group(1).lower()], None))
    for m in re.finditer(r"Constr\s+(\d+)\s*\[([^\]]*)\]", block):
        words = [w.strip().strip(",").strip("'\"").lower()
                 for w in m.group(2).split()]
        words = [w for w in words if w]
        kinds = [TIE_KIND_WORDS[w] for w in words if w in TIE_KIND_WORDS]
        if len(kinds) == len(words) and words:
            out.append((int(m.group(1)), len(words), tuple(kinds)))
        else:
            out.append((int(m.group(1)), len(words) or None, None))
    for m in re.finditer(r"\[((?:List|Map|Constr|[BI])"
                         r"(?:\s*,\s*(?:List|Map|Constr|[BI]))*)\]",
                         block):
        kinds = tuple(k.strip() for k in m.group(1).split(","))
        out.append((None, len(kinds), kinds))
    for m in re.finditer(r"\bbare\b\s+(\w+)", block, re.I):
        k = TIE_KIND_WORDS.get(m.group(1).lower())
        if k:
            out.append((k, 0, ()))
    return out


def tie_block_verdicts(block):
    """Verdict language in a disclosure block: (match, reject, accept)."""
    low = block
    has = lambda rx: bool(re.search(rx, low))
    return (any(has(r) for r in TIE_MATCH_RES),
            any(has(r) for r in TIE_REJECT_RES),
            any(has(r) for r in TIE_ACCEPT_RES))


def disclosure_blocks(root, row, u):
    """Disclosure scope blocks for the non_wire tie (rule-H scope).

    Mirrors the check_disclosure_counts gathering: unit .karda header
    (whole-header rule), LIMITATIONS ##karda plus the newest
    ##karda-rNN battery section, VERIFICATION ##karda with dated
    non-current bullets dropped, and the ledger disclosure. Split into
    blank-line-separated blocks; a shape mention ties only with
    verdict language from its own block.
    """
    texts = []
    karda = os.path.join(root, UNITS_REL, u, u + ".karda")
    if os.path.exists(karda):
        comment = []
        for line in open(karda, errors="replace"):
            stripped = line.strip()
            if stripped == "" or stripped.startswith("/"):
                comment.append(line)
                continue
            break
        texts.append("".join(comment))
    lim = os.path.join(root, UNITS_REL, u, "LIMITATIONS.md")
    best, best_n = None, -1
    if os.path.exists(lim):
        sec = open(lim, errors="replace").read()
        for m in DISC_SEC_RE.finditer(sec):
            tok = m.group(1).split()[0]
            if tok == "karda":
                texts.append(m.group(2))
            else:
                vm = re.match(r"karda-r(\d+)", tok)
                if vm and int(vm.group(1)) > best_n:
                    best, best_n = m.group(2), int(vm.group(1))
        if best is not None:
            texts.append(best)
    ver = os.path.join(root, UNITS_REL, u, "VERIFICATION.md")
    if os.path.exists(ver):
        sec = open(ver, errors="replace").read()
        for m in DISC_SEC_RE.finditer(sec):
            if m.group(1).split()[0] == "karda":
                kept, skipping = [], False
                for ln in m.group(2).splitlines(keepends=True):
                    if re.match(r"\s*-\s+", ln):
                        current = best_n > 0 and bool(
                            re.search(r"(?:karda-)?r%d\b" % best_n, ln))
                        skipping = bool(DISC_DATED_RE.match(ln)) \
                            and not current
                        if not skipping:
                            kept.append(ln)
                    elif skipping and re.match(r"\s+\S", ln):
                        continue
                    else:
                        skipping = False
                        kept.append(ln)
                texts.append("".join(kept))
                break
    texts.append(row.get("disclosure") or "")
    blocks = []
    for text in texts:
        blocks.extend(re.split(r"\n\s*\n", text))
    return blocks


def row_tied_to_disclosure(blocks, shape, expect, artifact,
                           wire_tag=None, require_kinds=False,
                           derived=None):
    """A non_wire row ties to a disclosed datum class.

    Lane 90 r41 (review r40 B3): every non-wire datum shape must be an
    actually disclosed class — some block of the unit's disclosure
    scope (rule-H scope) names a compatible shape (tag, arity, and
    kinds when stated) with compatible verdict language: MATCH rows
    need match language, fail-closed DIFF rows need reject language,
    wrong-accept DIFF rows need accept language. An undisclosed shape
    (a novel tag, an unstated arity, kinds no disclosed class states)
    fails, even when the spec row itself is self-consistent.
    Unwired-probe rows on an empty wire are exempt (the empty-wire rule
    governs them). `wire_tag` grounds `canonical-minus-1` prose to the
    derived wire tag minus one.
    Lane 90 r42 (review r42): `require_kinds` keeps only ties through
    a mention stating the row's exact kinds. Kind-less mentions (a
    bare tag or arity) tie loosely — enough for the tie rule itself,
    but not a ground for skipping the kind-prefix reason check: only
    a disclosed exact-kinds class exempts a row from it.
    Lane 90 r44 (review r43 B1): an arity-only mention (bare digit or
    word-form arity with no tag and no kinds) never ties a novel tag
    or a same-arity kinds change. It still ties a same-tag shape whose
    arity differs from the derived wire (extra/fewer-field). Novelty
    and kinds change are grounded in `derived` (the derived original
    wire shapes); when `derived` is absent, `wire_tag` grounds the
    novel-tag half only.
    """
    tag = shape.get("tag") if isinstance(shape, dict) else None
    kinds = tuple(shape.get("fields", [])) if isinstance(shape, dict) \
        else ()
    arity = len(kinds)
    is_match = (expect == artifact)
    dtags = None
    if derived is not None:
        dtags = [d.get("tag") for d in derived
                 if isinstance(d, dict)]
    for block in blocks:
        mentions = tie_shape_mentions(block)
        if wire_tag is not None and re.search(
                r"canonical-minus-1|can-minus-1|canonminus1", block, re.I):
            mentions = mentions + [(wire_tag - 1, None, None)]
        if not mentions:
            continue
        match_w, reject_w, accept_w = tie_block_verdicts(block)
        for (mtag, marity, mkinds) in mentions:
            if mtag is not None and mtag != tag:
                continue
            if marity is not None and marity != arity:
                continue
            if mkinds is not None and tuple(mkinds) != kinds:
                continue
            if require_kinds and (mkinds is None or
                                  tuple(mkinds) != kinds):
                continue
            if mtag is None and mkinds is None and marity is not None:
                blocked = False
                if dtags is not None:
                    if not any(_tag_is(t, tag) for t in dtags):
                        blocked = True
                    else:
                        sametag = [
                            d for d in derived
                            if isinstance(d, dict) and
                            _tag_is(d.get("tag"), tag)]
                        for d in sametag:
                            df = list(d.get("fields", []))
                            if len(df) == arity and not _kinds_match(
                                    list(kinds), df):
                                if not any(
                                        len(list(d2.get("fields", []))) ==
                                        arity and _kinds_match(
                                            list(kinds),
                                            list(d2.get("fields", [])))
                                        for d2 in sametag):
                                    blocked = True
                                break
                elif wire_tag is not None and tag != wire_tag:
                    blocked = True
                if blocked:
                    continue
            if is_match and not match_w:
                continue
            if not is_match and artifact == "reject" and not reject_w:
                continue
            if not is_match and artifact == "accept" and not accept_w:
                continue
            return True
    return False


def encoder_cite_ok(path, cite, names):
    """The cited lines name the encoder (case-insensitively).

    Returns (ok, lines-or-error). An empty name list fails: every
    datum-carrying row's encoder cite must name its encoder. Only the
    cited lines count (no definition window): a cite at an else branch
    or an import block carries no encoder name even though a definition
    stands ten lines above it."""

    if not names:
        return (False, "cite %s names no encoder (no constructor name "
                "in the cite head or def: quote)" % cite)
    m = re.match(r"^(.*?):(\d+)(?:-(\d+))?$", cite)
    if not m:
        return (False, "malformed cite %r" % cite)
    try:
        with open(path, errors="replace") as f:
            content = f.read().splitlines()
    except OSError as e:
        return (False, "cannot read %s: %s" % (path, e))
    lo, hi = int(m.group(2)), int(m.group(3) or m.group(2))
    if not (1 <= lo <= hi <= len(content)):
        return (False, "cite %s names no line (file has %d)"
                % (cite, len(content)))
    frag = "\n".join(content[lo - 1:hi]).lower()
    if any(w in frag for w in names):
        return (True, frag)
    return (False, "cite %s lines name no encoder (%s)"
            % (cite, ",".join(names[:6])))


def parse_data_sexpr(text):
    """Minimal parser for the `(con data EXPR)` UPLC Data literals the
    batteries carry in spec row args (the `uplc` pretty-printer leaves
    constructors bare and parenthesises only `con` and Map pairs).
    Returns nested tuples: ("Constr", tag, [fields]) /
    ("Map", [(k, v)]) / ("List", [items]) / ("I", int) / ("B", hex).
    Raises ValueError on malformed input."""
    toks = re.findall(r"\(|\)|\[|\]|#[0-9a-fA-F]*|-?\d+|[A-Za-z_][A-Za-z0-9_]*", text)
    pos = [0]

    def peek():
        return toks[pos[0]] if pos[0] < len(toks) else None

    def next():
        t = peek()
        pos[0] += 1
        return t

    def parse_bare_inner():
        t = next()
        if t == "Constr":
            tag = int(next())
            assert next() == "["
            fields = []
            while peek() != "]":
                fields.append(parse_bare())
            next()
            return ("Constr", tag, fields)
        if t == "Map":
            assert next() == "["
            pairs = []
            while peek() != "]":
                assert next() == "("
                k = parse_bare()
                v = parse_bare()
                assert next() == ")"
                pairs.append((k, v))
            next()
            return ("Map", pairs)
        if t == "List":
            assert next() == "["
            items = []
            while peek() != "]":
                items.append(parse_bare())
            next()
            return ("List", items)
        if t == "I":
            return ("I", int(next()))
        if t == "B":
            h = next()
            if h.startswith("#"):
                h = h[1:]
            return ("B", h)
        raise ValueError("unexpected token %r" % t)

    def parse_bare():
        # The pretty-printer parenthesises some nodes (always the
        # outermost); accept either form. Map pairs are handled in
        # parse_bare_inner and never take this branch.
        if peek() == "(":
            next()
            node = parse_bare_inner()
            assert next() == ")"
            return node
        return parse_bare_inner()

    assert next() == "("
    assert next() == "con"
    assert next() == "data"
    e = parse_bare()
    assert next() == ")"
    if pos[0] != len(toks):
        raise ValueError("trailing tokens in data literal")
    return e


def data_kind(node):
    if not isinstance(node, tuple):
        return "?"
    if node[0] == "I":
        return "I"
    if node[0] == "B":
        return "B"
    return node[0]


def spending_datum(arg):
    """The spending ScriptInfo's datum from a row arg, or None when the
    context carries no datum (Nothing) or is not a spending context.
    Raises ValueError on malformed args."""
    ctx = parse_data_sexpr(arg)
    if ctx[0] != "Constr" or ctx[1] != 0 or len(ctx[2]) != 3:
        raise ValueError("row arg is not a ScriptContext Constr 0 [_,_,_]")
    si = ctx[2][2]
    if si[0] != "Constr" or si[1] != 1 or len(si[2]) != 2:
        return None
    maybe_d = si[2][1]
    if maybe_d[0] != "Constr":
        raise ValueError("spending datum cell is not a Constr")
    if maybe_d[1] == 0 and len(maybe_d[2]) == 1:
        return maybe_d[2][0]
    if maybe_d[1] == 1 and len(maybe_d[2]) == 0:
        return None
    raise ValueError("spending datum cell is not Just/Nothing")


PURPOSES = ("spending", "minting", "certifying", "rewarding", "voting",
            "proposing")


def check_faithful_partial(root, row, u, srepo, scommit, ssha, spath,
                           rt, am, rm, batteries, datum_type=None):
    logp, jsonp, err = battery_paths(root, row, u)
    if err:
        fail(u, "battery", err)
        return
    # blob comes from the manifest via check_row; re-derive cheaply here
    blob = row.get("blob_sha") or ""
    logtxt, spectxt = check_battery_common(u, logp, jsonp, scommit, blob, ssha)
    if logtxt is None:
        return
    base = os.path.basename(spath or "")
    cites = wire_cites(logtxt, base) + wire_cites(spectxt or "", base)
    if len(cites) < max(rt, 1):
        fail(u, "battery", "battery cites wire shape %dx, need >= %d rows"
             % (len(cites), max(rt, 1)))
    # --- rule D2 (r36/r37): every row proves it was generated from the
    # original's encoding. Lane 90 r37 (review r36 B4/B5): `expect`
    # holds the ORIGINAL's verdict and `artifact` the artifact's; the
    # spec carries the row purpose, the cited files' line counts, an
    # encoder definition quote, and (spending rows) the claimed datum
    # shape, all verified below.
    try:
        spec = json.loads(spectxt or "{}")
    except ValueError:
        spec = {}
    spec_purpose = spec.get("purpose")
    if spec_purpose not in PURPOSES:
        fail(u, "battery", "spec purpose %r not one of %s"
             % (spec_purpose, "/".join(PURPOSES)))
    # Lane 90 r38 (review r37 B3c): the D2 rule runs against the
    # sha-verified cache of fetched originals and refuses without it.
    # Every cite (encoder and otherwise) names a file that exists in
    # the cached original at the cited lines; encoder cites name lines
    # containing an encoder/constructor definition. Line counts come
    # from the cached files, never from self-declared source_lines.
    cache = originals_cache_dir(root)
    tree = original_tree(cache, srepo, scommit)
    if tree is None:
        fail(u, "originals-cache", "no sha-verified original for %s@%s; "
             "run scripts/test/family/fetch_karda_originals.py %s"
             % (srepo, scommit, u))
        tree = None
    wire = spec.get("wire")
    # Lane 90 r39 (review r38 B3): the unit wire is grounded in the
    # original. The wire-cited lines are read from the sha-verified cache
    # and derived into datum shapes; battery wire.shapes must equal the
    # derived set exactly (a forged wire entry that is consistent with
    # the forged rows still fails). A unit whose rows carry datums must
    # declare the wire.
    derived = None
    if wire is not None:
        wcite = wire.get("cite", "")
        wfile = find_cited_file(tree, wcite.split(":")[0],
                                oracle_path=spath) if tree else None
        if wfile is None:
            fail(u, "battery", "wire cite %r resolves to no cached file"
                 % wcite)
        else:
            ok, frag = cited_lines_ok(wfile, wcite)
            if not ok:
                fail(u, "battery", "wire cite %s: %s" % (wcite, frag))
            # Lane 90 r40 (review r39 B4): the wire is the ORIGINAL's
            # datum type the unit actually uses, resolved from the unit's
            # own SOURCE pin — never a file the battery chooses. A cite
            # into an unrelated file of the cached tree fails, even when
            # the derived shapes happen to match the battery's wire.
            elif not wire_cite_justified(tree, spath, wfile, frag):
                fail(u, "battery", "wire cite %r names %s, not the datum "
                     "type the unit's pinned source %s uses"
                     % (wcite,
                        os.path.relpath(wfile, tree)
                        if (tree and wfile and wfile.startswith(tree))
                        else wfile, spath))
            else:
                dok, dshapes = wire_shapes_anchored(
                    wfile, frag, os.path.splitext(wfile)[1])
                if not dok:
                    fail(u, "battery", "wire cite %s derives no shapes: %s"
                         % (wcite, dshapes))
                elif datum_type is None:
                    fail(u, "battery",
                         "wire present but fetch manifest pins no "
                         "datum_type for %s" % u)
                elif not wire_datum_type_ok(
                        frag, os.path.splitext(wfile)[1], datum_type):
                    fail(u, "battery",
                         "wire cite %s names no %r datum-type declaration "
                         "(not the validator's datum parameter type)"
                         % (wcite, datum_type))
                else:
                    derived = dshapes
        for wshape in wire.get("shapes", []):
            if not isinstance(wshape.get("tag"), (int, str)) or \
                    not isinstance(wshape.get("fields"), list):
                fail(u, "battery", "wire shape %r is not {tag, fields}"
                     % (wshape,))
        if derived is not None:
            normshape = lambda s: (s.get("tag"),
                                   tuple(s.get("fields", [])))
            if sorted(map(normshape, wire.get("shapes", []))) != \
                    sorted(map(normshape, derived)):
                fail(u, "battery", "wire shapes %r != shapes %r derived "
                     "from the original at %s"
                     % (wire.get("shapes", []), derived, wcite))
    spec_rows = spec.get("rows", []) if isinstance(spec, dict) else []
    if len(spec_rows) != rt:
        fail(u, "battery", "spec has %d rows, ledger rows_tested=%d"
             % (len(spec_rows), rt))
    # Lane 90 r41 (review r40 B3): disclosure blocks for the non_wire
    # tie, gathered once per unit (rule-H scope).
    tie_blocks = disclosure_blocks(root, row, u)
    tied_names = set()
    if wire is None and any(isinstance(r.get("datum_shape"), dict)
                            for r in spec_rows):
        fail(u, "battery", "datum-carrying rows but no unit wire; declare "
             "the original's datum wire (shapes derived from the cited "
             "original lines)")
    for brow in spec_rows:
        name = brow.get("name")
        enc = brow.get("encoder", "") or ""
        if not re.search(re.escape(base) + r":\d+(?:-\d+)?", enc):
            fail(u, "battery", "spec row %s lacks encoder cite <%s>:<lines>"
                 % (name, base))
        cites_ok = tree is not None
        strict_names, all_names, camel_names = encoder_cite_names(enc)
        for cite in all_cites(enc) if cites_ok else []:
            fp = find_cited_file(tree, cite.split(":")[0],
                                 oracle_path=spath)
            if fp is None:
                fail(u, "battery", "spec row %s encoder cite %s names no "
                     "cached file" % (name, cite))
                continue
            ok, frag = cited_lines_ok(fp, cite)
            if not ok:
                fail(u, "battery", "spec row %s encoder cite %s: %s"
                     % (name, cite, frag))
            # Lane 90 r39 (review r38 B3): library-file cites (the
            # generic PlutusData machinery, not the unit source) must
            # name the encoder with the generic names. Datum-less rows
            # test purpose/redeemer paths; their cites are context cites,
            # existence-checked only.
            if brow.get("datum_shape") is not None and \
                    os.path.basename(cite.split(":")[0]) != base:
                ok, why = encoder_cite_ok(fp, cite, all_names)
                if not ok:
                    fail(u, "battery", "spec row %s encoder cite %s: %s"
                         % (name, cite, why))
        if brow.get("datum_shape") is not None:
            src_cites = [c for c in all_cites(enc) if cites_ok and
                         os.path.basename(c.split(":")[0]) == base]
            anchored = False
            for cite in src_cites:
                fp = find_cited_file(tree, cite.split(":")[0],
                                     oracle_path=spath)
                if fp is None:
                    continue
                ok, frag = cited_lines_ok(fp, cite)
                if not ok:
                    continue
                # Lane 90 r40 (review r39 B4): the encoder field must
                # ground the encoding in a named constructor — one
                # source-file cite carrying a CamelCase encoder name. A
                # cite at a comment, usage, or unrelated-type line
                # carries no constructor name even though a field word
                # matches; a field whose every cite moved off the
                # constructors fails. Context cites (endpoints, handlers)
                # ride along existence-checked. Lane 90 r41 (review r40
                # B3): the cite must anchor on the wire type's own
                # declaration or the validator's datum ascription — a
                # test-helper construction, owner-arm read,
                # redeemer-constructor line, or else-branch carries no
                # declaration even when an encoder name matches.
                ok, _why = encoder_cite_ok(fp, cite, camel_names)
                if (ok and encoder_datum_anchored(
                        frag, os.path.splitext(fp)[1], datum_type)) or \
                        encoder_datum_ascribed(
                            frag, os.path.splitext(fp)[1], datum_type):
                    anchored = True
                    break
            if src_cites and not anchored:
                fail(u, "battery",
                     "spec row %s encoder cites name no encoder "
                     "constructor" % name)
        if not def_quote_ok(enc):
            fail(u, "battery", "spec row %s encoder lacks a def: quote"
                 % name)
        for cite in all_cites(brow.get("why", "") or "") if cites_ok else []:
            fp = find_cited_file(tree, cite.split(":")[0],
                                 oracle_path=spath)
            if fp is None:
                fail(u, "battery", "spec row %s why cite %s names no "
                     "cached file" % (name, cite))
                continue
            ok, frag = cite_lines_exist(fp, cite)
            if not ok:
                fail(u, "battery", "spec row %s why cite %s: %s"
                     % (name, cite, frag))
        if brow.get("expect") not in ("accept", "reject"):
            fail(u, "battery", "spec row %s expect %r not accept/reject"
                 % (name, brow.get("expect")))
        if brow.get("artifact") not in ("accept", "reject"):
            fail(u, "battery", "spec row %s artifact %r not accept/reject"
                 % (name, brow.get("artifact")))
        # Lane 90 r38 (review r37 B3a): a FAITHFUL battery carries no
        # DIFF row — expect and artifact agree on every row. (A row
        # where they differ is a disclosed DIFF, PARTIAL only.)
        if row.get("class") == "FAITHFUL" and \
                brow.get("expect") != brow.get("artifact"):
            fail(u, "battery", "FAITHFUL spec row %s is a DIFF row "
                 "expect=%s artifact=%s" % (name, brow.get("expect"),
                                            brow.get("artifact")))
        # Lane 90 r38 (review r37 B3c): a spending row whose context
        # carries a datum MUST state its datum_shape (bare datums state
        # the kind as tag with empty fields); the shape must equal the
        # context datum. Rows with no datum carry no shape. Lane 90 r39
        # (review r38 B3): the row shape is verified against the shapes
        # derived from the original's type definition at the wire-cited
        # lines: a matching row carries no non_wire flag, any other shape
        # carries a reason from the fixed NON_WIRE_REASONS list, verified
        # against the derived set.
        shape = brow.get("datum_shape")
        try:
            datum = spending_datum(brow.get("arg", "") or "")
        except ValueError as e:
            fail(u, "battery", "spec row %s arg is not a context: %s"
                 % (name, e))
            continue
        if datum is None:
            if shape is not None:
                fail(u, "battery", "spec row %s claims datum_shape but the "
                     "context carries no datum" % name)
            continue
        if spec_purpose != "spending":
            fail(u, "battery", "spec row %s datum on %s purpose"
                 % (name, spec_purpose))
            continue
        if shape is None:
            fail(u, "battery", "spec row %s carries a datum but states no "
                 "datum_shape" % name)
            continue
        if datum[0] == "Constr":
            want_tag = shape.get("tag")
            want_fields = shape.get("fields", [])
            got_fields = [data_kind(f) for f in datum[2]]
            if datum[1] != want_tag or got_fields != want_fields:
                fail(u, "battery", "spec row %s datum is Constr %s [%s], "
                     "not the claimed Constr %s [%s]"
                     % (name, datum[1], " ".join(got_fields), want_tag,
                        " ".join(want_fields)))
        elif shape.get("tag") != data_kind(datum) or \
                shape.get("fields", []) != []:
            fail(u, "battery", "spec row %s datum is bare %s, not the "
                 "claimed %r" % (name, data_kind(datum), shape))
        # Lane 90 r39 (review r38 B3): the row shape is checked against
        # the DERIVED original shapes, not the battery-declared wire. A
        # matching row carries no non_wire flag; any other shape needs a
        # reason from the fixed NON_WIRE_REASONS list, verified against
        # the derived set (no free-text escape: an invented `reviewed`
        # flag fails). Lane 90 r41 (review r40 B3): every non-wire
        # datum shape must additionally tie to an actually disclosed
        # class in the unit's disclosure scope — an undisclosed shape
        # fails even when the spec row is self-consistent. Lane 90 r42
        # (review r42): only a kinds-exact tie (the disclosure states
        # the row's exact kinds) exempts the row from the kind-prefix
        # rule. A loosely tied row still satisfies the tie, but its
        # reason faces the kind-prefix check like any untied shape.
        if derived is not None:
            norm = {"tag": shape.get("tag"),
                    "fields": list(shape.get("fields", []))}
            if any((norm["tag"] == d.get("tag") or
                    (d.get("tag") == "unread" and
                     isinstance(norm["tag"], int))) and
                   _kinds_match(norm["fields"], d.get("fields", []))
                   for d in derived):
                if brow.get("non_wire"):
                    fail(u, "battery", "spec row %s datum shape %r matches "
                         "the derived original wire yet carries non_wire "
                         "%r" % (name, norm, brow.get("non_wire")))
            else:
                flag = brow.get("non_wire")
                reason = flag.split(";", 1)[0].strip() \
                    if isinstance(flag, str) else ""
                # Unwired-probe rows on an empty wire are exempt from the
                # tie (the empty-wire rule below governs them). Degenerate
                # probes against a bare wire (constr-instead-of-bare,
                # bare-instead-of-constr, bare-kind: the reason enum admits
                # each only against a bare derived wire) are exempt too —
                # the probed class is the bare encoding itself, disclosed
                # as the wire. Every other non-wire shape must tie.
                exempt = (reason == "unwired-probe") or reason in (
                    "constr-instead-of-bare", "bare-instead-of-constr",
                    "bare-kind")
                dtags = [s.get("tag") for s in (derived or [])
                         if isinstance(s, dict)]
                wire_tag = dtags[0] if len(dtags) == 1 and \
                    isinstance(dtags[0], int) else None
                tied = exempt or row_tied_to_disclosure(
                    tie_blocks, norm, brow.get("expect"),
                    brow.get("artifact"), wire_tag,
                    derived=derived)
                # Lane 90 r42 (review r42): a loose kind-less tie does
                # not exempt the row from the kind-prefix reason check
                # — only a disclosed exact-kinds class does.
                # Lane 90 r44 (review r43 B1): arity-only mentions never
                # tie a novel tag or a same-arity kinds change (grounded
                # in the derived wire via derived=).
                strict = exempt or (tied and row_tied_to_disclosure(
                    tie_blocks, norm, brow.get("expect"),
                    brow.get("artifact"), wire_tag, require_kinds=True,
                    derived=derived))
                if tied and reason != "unwired-probe":
                    tied_names.add(name)
                if not tied and not exempt:
                    fail(u, "battery", "spec row %s non_wire %r ties to "
                         "no disclosed datum class" % (name, reason))
                if reason not in NON_WIRE_REASONS:
                    fail(u, "battery", "spec row %s datum shape %r is not "
                         "the derived original wire and carries no "
                         "non_wire reason from %s (got %r)"
                         % (name, norm, "/".join(NON_WIRE_REASONS), flag))
                elif exempt or not strict:
                    err = check_non_wire_reason(reason, norm, derived)
                    if err:
                        fail(u, "battery", "spec row %s non_wire %r: %s"
                             % (name, reason, err))
                    elif row.get("class") == "FAITHFUL" and \
                            brow.get("expect") != brow.get("artifact"):
                        fail(u, "battery", "FAITHFUL spec row %s is a DIFF "
                             "row on a non_wire datum" % name)
    # Lane 90 r41 (review r40 B3): every verdict class present among a
    # battery's datum rows keeps an on-wire row or a tied non-wire
    # row — a battery with zero on-wire rows and only untied deviations
    # fails, even when each spec row is self-consistent. An empty wire
    # (ignored datum) has no on-wire rows by definition: every datum row
    # is an unwired probe, governed by the empty-wire rule above.
    if derived:
        for verdict in ("accept", "reject"):
            class_rows = [b for b in spec_rows
                          if isinstance(b.get("datum_shape"), dict)
                          and b.get("expect") == verdict]
            if class_rows and not any(
                    b.get("name") in tied_names or not b.get("non_wire")
                    for b in class_rows):
                fail(u, "battery",
                     "no on-wire or tied %s row among %d datum rows"
                     % (verdict, len(class_rows)))
    m = re.search(r"^claim: (\S+)", logtxt, re.M)
    if not m or m.group(1) != row.get("class"):
        fail(u, "battery", "log claim %r != ledger class %r"
             % (m.group(1) if m else None, row.get("class")))
    if "RESULT: CLAIM-VERIFIED" not in logtxt:
        fail(u, "battery", "log RESULT is not CLAIM-VERIFIED")
    if "MISMATCH" in logtxt:
        fail(u, "battery", "log contains MISMATCH rows")
    for lvl in ("default", "o1"):
        if not re.search(r"^compile %s exit=0" % lvl, logtxt, re.M):
            fail(u, "battery", "log lacks compile %s exit=0" % lvl)
    rows = re.findall(r"^row (\S+)  expect=(accept|reject) artifact=(accept|reject)\n"
                      r"^  why: (.*)\n"
                      r"^  arg-sha: ([0-9a-f]{64})\n"
                      r"^  (default|o1)=(accept|reject|ERROR[^\n]*) (o1|default)=(accept|reject|ERROR[^\n]*) (OK|MISMATCH)",
                      logtxt, re.M)
    if len(rows) != rt:
        fail(u, "battery", "log has %d rows, ledger rows_tested=%d"
             % (len(rows), rt))
    # Lane 90 r38 (review r37 B3b): every spec row is cross-checked
    # against its log row — the name sets agree and expect/artifact are
    # identical per row. A JSON-only flip (spec row expect/artifact
    # changed with the log untouched) fails here.
    spec_by_name = {}
    for brow in spec_rows:
        if brow.get("name") in spec_by_name:
            fail(u, "battery", "spec has duplicate row %r" % brow.get("name"))
        spec_by_name[brow.get("name")] = brow
    log_by_name = {}
    for lname, lexpect, lartifact, _why, _sha, _l1, _g1, _l2, _g2, _v in rows:
        if lname in log_by_name:
            fail(u, "battery", "log has duplicate row %r" % lname)
        log_by_name[lname] = (lexpect, lartifact)
    # Lane 90 r38 (review r37 B3b): the log carries each row's arg sha;
    # it must equal the spec arg sha (a JSON-only arg swap fails here).
    for brow in spec_rows:
        lrow = [r for r in rows if r[0] == brow.get("name")]
        if not lrow:
            continue
        want_sha = hashlib.sha256(
            (brow.get("arg", "") or "").encode()).hexdigest()
        if lrow[0][4] != want_sha:
            fail(u, "battery", "spec row %s arg-sha %s != log arg-sha %s"
                 % (brow.get("name"), want_sha, lrow[0][4]))
    for sname, brow in sorted(spec_by_name.items()):
        if sname not in log_by_name:
            fail(u, "battery", "spec row %s has no log row" % sname)
        elif log_by_name[sname] != (brow.get("expect"), brow.get("artifact")):
            fail(u, "battery", "spec row %s is expect=%s artifact=%s, "
                 "log row is expect=%s artifact=%s"
                 % ((sname, brow.get("expect"), brow.get("artifact"))
                    + log_by_name[sname]))
    for lname in sorted(log_by_name):
        if lname not in spec_by_name:
            fail(u, "battery", "log row %s has no spec row" % lname)
    n_acc = n_rej = 0
    for name, expect, artifact, why, sha, l1, g1, l2, g2, verdict in rows:
        if verdict != "OK" or g1 != artifact or g2 != artifact:
            fail(u, "battery", "row %s not default==o1==artifact %s"
                 % (name, artifact))
        elif row.get("class") == "FAITHFUL" and expect != artifact:
            fail(u, "battery", "FAITHFUL log row %s is a DIFF row "
                 "expect=%s artifact=%s" % (name, expect, artifact))
        elif expect == "accept":
            n_acc += 1
        else:
            n_rej += 1
    encodes = re.findall(r"^  encode: (.*)", logtxt, re.M)
    if len(encodes) != len(rows):
        fail(u, "battery", "log has %d encode lines for %d rows"
             % (len(encodes), len(rows)))
    spec_by_name = dict((r.get("name"), r)
                        for r in ((spec.get("rows") or [])
                                  if isinstance(spec, dict) else [])
                        if isinstance(r, dict))
    for (name, expect, artifact, why, sha, l1, g1, l2, g2, verdict), enc in \
            zip(rows, encodes + [""] * max(0, len(rows) - len(encodes))):
        if not re.search(re.escape(base) + r":\d+(?:-\d+)?", enc):
            fail(u, "battery", "row %s encode line lacks <%s>:<lines> cite"
                 % (name, base))
        if tree is not None:
            brow = spec_by_name.get(name) or {}
            _, log_all, log_camel = encoder_cite_names(
                brow.get("encoder", ""))
            for cite in all_cites(enc):
                fp = find_cited_file(tree, cite.split(":")[0],
                                     oracle_path=spath)
                if fp is None:
                    fail(u, "battery", "row %s encode cite %s names no "
                         "cached file" % (name, cite))
                    continue
                ok, frag = cited_lines_ok(fp, cite)
                if not ok:
                    fail(u, "battery", "row %s encode cite %s: %s"
                         % (name, cite, frag))
                # Lane 90 r39 (review r38 B3): library log cites name the
                # encoder with the generic names.
                if brow.get("datum_shape") is not None and \
                        os.path.basename(cite.split(":")[0]) != base:
                    ok, why = encoder_cite_ok(fp, cite, log_all)
                    if not ok:
                        fail(u, "battery",
                             "row %s log encode cite %s: %s"
                             % (name, cite, why))
            # Lane 90 r40 (review r39 B4): the log encode: field must
            # ground the encoding like the spec field — one source-file
            # cite carrying a CamelCase encoder name. A log line moved to
            # an else branch or unrelated lines fails. Lane 90 r41
            # (review r40 B3): like the spec field, the cite must anchor
            # on the wire type's own declaration or the validator's
            # datum ascription (M8b: a log-only move to a usage line,
            # test helper, or else branch carries no declaration).
            if brow.get("datum_shape") is not None:
                anchored = False
                for cite in all_cites(enc):
                    if os.path.basename(cite.split(":")[0]) != base:
                        continue
                    fp = find_cited_file(tree, cite.split(":")[0],
                                         oracle_path=spath)
                    if fp is None:
                        continue
                    ok, frag = cited_lines_ok(fp, cite)
                    if not ok:
                        continue
                    ok, _why = encoder_cite_ok(fp, cite, log_camel)
                    if (ok and encoder_datum_anchored(
                            frag, os.path.splitext(fp)[1], datum_type)) or \
                            encoder_datum_ascribed(
                                frag, os.path.splitext(fp)[1], datum_type):
                        anchored = True
                        break
                if not anchored:
                    fail(u, "battery",
                         "row %s log encode cites name no encoder "
                         "constructor" % name)
        if not def_quote_ok(enc):
            fail(u, "battery", "row %s encode line lacks a def: quote"
                 % name)
    if (n_acc, n_rej) != (am, rm):
        fail(u, "battery", "log original-verdict counts %d/%d != ledger %d/%d"
             % (n_acc, n_rej, am, rm))
    m = re.search(r"^rows_tested=(\d+) accepts_matched=(\d+) rejects_matched=(\d+)",
                  logtxt, re.M)
    if not m or tuple(map(int, m.groups())) != (rt, am, rm):
        fail(u, "battery", "log tally line != ledger %d/%d/%d" % (rt, am, rm))
    batteries.append((u, jsonp))
    check_disclosure_counts(root, row, u, jsonp, rt, am, rm)


# Lane 90 r39 (review r38 B2): every disclosure count in prose equals the
# battery's DIFF count. The scope is the CURRENT claim only: the ledger
# disclosure, the .karda header comment block, the plain `## karda`
# section and the newest `## karda-rNN battery` section of LIMITATIONS.md,
# and the `## karda` section of VERIFICATION.md minus dated-provenance
# bullets (dated bullets describe superseded batteries and stay history).
# In each scope text every `<n> disclosed DIFF(s)` (one middle adjective
# allowed: "N disclosed fail-closed DIFFs") must equal the battery DIFF
# count; bare delta phrasing without "disclosed" ("N new DIFF rows") is
# history, not a total, and stays out of scope,
# every `<n> MATCH` the MATCH count, `<n> original accepts/rejects` the
# ORIGINAL verdict counts, and `<n>-row` / `Rows: <n> tested` the row total.
# A PARTIAL unit states its DIFF count at least once across the scope
# (hand-written counts with no battery behind them fail here).
DISC_DIFF_RE = re.compile(r"(\d+)\s+disclosed(?:\s+[\w-]+)?\s+DIFFs?\b")
DISC_MATCH_RE = re.compile(r"(\d+)\s+MATCH\b", re.IGNORECASE)
DISC_ACCEPTS_RE = re.compile(r"(\d+)\s+original\s+accepts?\b", re.IGNORECASE)
DISC_REJECTS_RE = re.compile(r"(\d+)\s+original\s+rejects?\b", re.IGNORECASE)
DISC_NROW_RE = re.compile(r"(\d+)-row\b")
DISC_NTESTED_RE = re.compile(r"Rows:\s*(\d+)\s+tested", re.IGNORECASE)
DISC_DATED_RE = re.compile(r"^\s*-\s+(\d{4}-\d\d-\d\d|lane\b|Lane\b|verdict\b)")
DISC_SEC_RE = re.compile(r"(?m)^##\s+(karda[^\n]*)\n(.*?)(?=^##\s|\Z)", re.S)


def check_disclosure_counts(root, row, u, jsonp, rt, am, rm):
    try:
        spec = json.load(open(jsonp))
    except (OSError, ValueError):
        return
    srows = spec.get("rows") or []
    diff = sum(1 for r in srows if r.get("expect") != r.get("artifact"))
    match = sum(1 for r in srows if r.get("expect") == r.get("artifact"))
    texts = []
    karda = os.path.join(root, UNITS_REL, u, u + ".karda")
    if os.path.exists(karda):
        comment = []
        for line in open(karda, errors="replace"):
            # Lane 90 r40 (review r39 B4): a bare "/" line continues
            # the comment block (comment("..."..."...") spans split a
            # long header line); stopping there truncated the header
            # read and hid accept-language and counts below the split.
            # Lane 90 r41 (review r40 B3): every line whose first
            # non-blank character is "/" continues the header
            # (indented " / ", "//", "/<TAB>", "/X").
            stripped = line.strip()
            if stripped == "" or stripped.startswith("/"):
                comment.append(line)
                continue
            break
        texts.append(("karda-header", "".join(comment)))
    lim = os.path.join(root, UNITS_REL, u, "LIMITATIONS.md")
    if os.path.exists(lim):
        sec = open(lim, errors="replace").read()
        plain, best, best_n = None, None, -1
        for m in DISC_SEC_RE.finditer(sec):
            tok = m.group(1).split()[0]
            if tok == "karda":
                plain = m.group(2)
            else:
                vm = re.match(r"karda-r(\d+)", tok)
                if vm and int(vm.group(1)) > best_n:
                    best, best_n = m.group(2), int(vm.group(1))
        if plain is not None:
            texts.append(("limitations-##karda", plain))
        if best is not None:
            texts.append(("limitations-newest-battery", best))
    ver = os.path.join(root, UNITS_REL, u, "VERIFICATION.md")
    if os.path.exists(ver):
        sec = open(ver, errors="replace").read()
        for m in DISC_SEC_RE.finditer(sec):
            if m.group(1).split()[0] == "karda":
                # Dated-provenance bullets describe superseded batteries and
                # stay history; a wrapped bullet's continuation lines (not
                # starting a new bullet) inherit the skip. Lane 90 r40
                # (review r39 B4): a dated bullet that names the current
                # battery (the newest karda-rNN section, best_n) still
                # states current counts and is checked.
                kept, skipping = [], False
                for ln in m.group(2).splitlines(keepends=True):
                    if re.match(r"\s*-\s+", ln):
                        current = best_n > 0 and bool(
                            re.search(r"(?:karda-)?r%d\b" % best_n, ln))
                        skipping = bool(DISC_DATED_RE.match(ln)) \
                            and not current
                        if not skipping:
                            kept.append(ln)
                    elif skipping and re.match(r"\s+\S", ln):
                        continue
                    else:
                        skipping = False
                        kept.append(ln)
                texts.append(("verification-##karda", "".join(kept)))
                break
    texts.append(("ledger-disclosure", row.get("disclosure") or ""))
    found_diff = False
    for name, text in texts:
        for n in DISC_DIFF_RE.findall(text):
            found_diff = True
            if int(n) != diff:
                fail(u, "disclosure-count",
                     "%s states %s DIFFs, battery has %d" % (name, n, diff))
        for n in DISC_MATCH_RE.findall(text):
            if int(n) != match:
                fail(u, "disclosure-count",
                     "%s states %s MATCH, battery has %d" % (name, n, match))
        for n in DISC_ACCEPTS_RE.findall(text):
            if int(n) != am:
                fail(u, "disclosure-count",
                     "%s states %s original accepts, battery has %d"
                     % (name, n, am))
        for n in DISC_REJECTS_RE.findall(text):
            if int(n) != rm:
                fail(u, "disclosure-count",
                     "%s states %s original rejects, battery has %d"
                     % (name, n, rm))
        for n in DISC_NROW_RE.findall(text) + DISC_NTESTED_RE.findall(text):
            if int(n) != rt:
                fail(u, "disclosure-count",
                     "%s states %s rows, battery has %d" % (name, n, rt))
    found_match = any(DISC_MATCH_RE.search(t) for _, t in texts)
    if row.get("class") == "PARTIAL" and diff > 0 and not found_diff:
        fail(u, "disclosure-count",
             "PARTIAL unit states no DIFF count in prose")
    if row.get("class") == "PARTIAL" and diff == 0 and not found_match:
        fail(u, "disclosure-count",
             "PARTIAL unit with no DIFFs states no MATCH count in prose")


def check_gap(root, row, u, udir, srepo, scommit, ssha, spath):
    logp, jsonp, err = battery_paths(root, row, u)
    if err:
        fail(u, "battery", err)
        return
    # Lane 90 r38 (review r37 B3d): a gap source that compiles is a
    # fail-open plant (checker_bite gap_source_now_compiles). Probe it
    # here in --check: gap sources refuse in milliseconds, so this costs
    # seconds across all gaps; --reverify keeps the full default/-O1
    # refusal proof with artifact checks.
    exe = os.path.join(root, EXE_REL)
    if not os.path.isfile(exe):
        fail(u, "gap-refusal", "missing built exe %s; build first" % EXE_REL)
    else:
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            out = os.path.join(tmp, "gap.uplc")
            try:
                p = subprocess.run([exe, "compile",
                                    os.path.join(root, UNITS_REL, u,
                                                 u + ".karda"),
                                    "-o", out],
                                   capture_output=True, timeout=300)
            except subprocess.TimeoutExpired:
                fail(u, "gap-refusal", "gap compile probe timed out")
                p = None
            if p is not None and p.returncode == 0:
                fail(u, "gap-refusal",
                     "gap source compiles (fail-open plant?)")
    blob = row.get("blob_sha") or ""
    logtxt, spectxt = check_battery_common(u, logp, jsonp, scommit, blob, ssha)
    if logtxt is None:
        return
    if "RESULT: CLAIM-VERIFIED" not in logtxt:
        fail(u, "gap-refusal", "refusal log RESULT is not CLAIM-VERIFIED")
    located = re.findall(r"KARD-E[0-9A-Z-]+\s+line \d+", logtxt)
    if not located:
        fail(u, "gap-refusal", "refusal log has no located KARD-E diagnostic")
    for lvl in ("default", "o1"):
        if not re.search(r"^compile %s exit=[1-9]" % lvl, logtxt, re.M) and \
           not re.search(r"^compile exit=[1-9]", logtxt, re.M):
            fail(u, "gap-refusal", "refusal log lacks %s refusal exit" % lvl)
    if "artifact ships: True" in logtxt:
        fail(u, "gap-refusal", "refusal log ships an artifact")
    m = re.search(r'"refusal_re": "(.*)"', spectxt or "")
    if m:
        try:
            pat = m.group(1)
            if not re.search(pat, logtxt):
                fail(u, "gap-refusal", "refusal_re %r matches nothing in the log" % pat)
        except re.error as e:
            fail(u, "gap-refusal", "refusal_re is not a regex: %s" % e)
    for f in os.listdir(udir):
        if f.endswith(".uplc") or f.endswith(".flat"):
            fail(u, "gap-artifact", "RECORDED-GAP unit ships artifact %s" % f)
    # prefail triple where present: same provenance + wire-shape cites
    base = os.path.basename(spath or "")
    prefail_log = None
    prefail_spec = None
    d = os.path.dirname(logp)
    stem = os.path.basename(logp[:-4] if logp.endswith(".log") else logp)
    for b in (stem + ".prefail.log",):
        if os.path.exists(os.path.join(d, b)):
            prefail_log = os.path.join(d, b)
    for b in (stem + ".prefail.json",):
        if os.path.exists(os.path.join(d, b)):
            prefail_spec = os.path.join(d, b)
    # also accept CU-XXX.prefail.* short-stem siblings
    cux = ("CU-" + u.split("-")[1]) if "-" in u else None
    if cux:
        for b in (cux + ".prefail.log", cux + ".prefail.json"):
            if b not in (os.path.basename(prefail_log or ""),
                         os.path.basename(prefail_spec or "")) \
               and os.path.exists(os.path.join(d, b)):
                if b.endswith(".log") and prefail_log is None:
                    prefail_log = os.path.join(d, b)
                if b.endswith(".json") and prefail_spec is None:
                    prefail_spec = os.path.join(d, b)
    if prefail_log or prefail_spec:
        if not (prefail_log and prefail_spec):
            fail(u, "gap-prefail", "prefail triple incomplete: log=%s spec=%s"
                 % (bool(prefail_log), bool(prefail_spec)))
        else:
            plt, pst = check_battery_common(u, prefail_log, prefail_spec,
                                            scommit, blob, ssha)
            if plt is not None:
                cites = wire_cites(plt, base) + wire_cites(pst or "", base)
                if len(cites) < 1:
                    fail(u, "gap-prefail", "prefail battery has no wire-shape cite")
                if "RESULT: CLAIM-NOT-VERIFIED" not in plt and \
                   "RESULT: CLAIM-VERIFIED" not in plt:
                    fail(u, "gap-prefail", "prefail log has no RESULT line")
    # --- rule E (text): no accept language in karda-owned record text ---
    # Lane 90 r37: the check covers every ## karda... section (rule E
    # bit on the ## karda-r36 battery sections). The old single-section
    # match skipped the ## karda-r36 battery sections, so accept-language
    # planted there passed. Lane 90 r38 (review r37 B3d): the match is
    # case-insensitive and determiner-robust ("The ...", "this ..."),
    # and the benign fail-closed registration no longer masks a
    # continuation ("... rejects nothing but every bid" fails). Lane 90
    # r39 (review r38 B3): the match runs on normalised wording
    # (lowercased, punctuation blanked, whitespace collapsed), needs no
    # determiner, allows up to three words between subject and verb, and
    # accepts the accepting-artifact verbs (accepts/accept, will accept,
    # fails open, accepts exactly) with a bare universal object ("every
    # bid"): the reviewer's paraphrases ("the compiled artifact accepts
    # every bid", "the artifact also accepts every bid", "Artifact accepts
    # every bid", "the artifact will accept every bid", "the translation
    # fails open on every bid", "the artifact accepts nothing but every
    # bid") all fail, while qualified comparative claims ("accepts
    # strictly fewer spends than the source", "never accepts a spend the
    # source rejects") stay benign. The scope is the karda-owned file
    # minus sibling-lane sections (the .karda header, the ## karda...
    # sections, the ledger disclosure, and the non-lane remainder:
    # provenance, battery appendices, free-form notes). Accept-language in
    # a sibling lane's own ## adabasic/cabol/pascard/cardalog section
    # stays out of scope; a `## notes` plant in the karda unit's file
    # fails. A fail-closed registration voided by a `but` continuation
    # fails outright instead of scrubbing clean.
    for name, text in karda_texts(root, u, row).items():
        norm = norm_ruleE(text)
        vm = VOIDED_FAIL_CLOSED_RE.search(norm)
        if vm:
            i = vm.start()
            fail(u, "gap-text", "%s voids a fail-closed claim with 'but' (...%s...)"
                 % (name, norm[max(0, i - 60):i + 60]))
            continue
        vm = VOIDED_NOTHING_BUT_RE.search(norm)
        if vm:
            i = vm.start()
            fail(u, "gap-text", "%s voids a nothing-claim with 'but' (...%s...)"
                 % (name, norm[max(0, i - 60):i + 60]))
            continue
        # Lane 90 r40 (review r39 B4): test the unscrubbed norm first —
        # scrubbing "rejects nothing" out of "rejects nothing and
        # accepts every bid" removes the subject the claim needs.
        m = ACCEPT_CLAIM_RE.search(norm) or PASSIVE_CLAIM_RE.search(norm)
        if m:
            i = m.start()
            fail(u, "gap-text", "%s contains %r (...%s...)"
                 % (name, m.group(0),
                    norm[max(0, i - 60):i + 60]))
            continue
        scrubbed = BENIGN_FAIL_CLOSED_RE.sub(
            "", BENIGN_ACCEPTS_NOTHING_RE.sub("", norm))
        m = ACCEPT_CLAIM_RE.search(scrubbed) or \
            PASSIVE_CLAIM_RE.search(scrubbed)
        if m:
            i = m.start()
            fail(u, "gap-text", "%s contains %r (...%s...)"
                 % (name, m.group(0),
                    scrubbed[max(0, i - 60):i + 60]))
        # Lane 90 r39 fix (review r38 B3): the bare backstop matches the
        # RAW text, as r38 did. Normalisation blanks punctuation, so
        # CU-201's qualified comparative "any redeemer accepts, exactly
        # as the source" (LIMITATIONS.md: "exactly" modifies the "as the
        # source" comparison) false-positived. Paraphrases carrying a
        # bare universal object stay caught by ACCEPT_CLAIM_RE above.
        for pat in ("fails OPEN", "accepts exactly"):
            pm = re.search(pat, text, re.IGNORECASE)
            if pm:
                i = pm.start()
                fail(u, "gap-text", "%s contains %r (...%s...)"
                     % (name, pat,
                        text[max(0, i - 60):i + 60].replace("\n", " / ")))


def check_release_manifest(root):
    """Rule G2 (r36, r37, r38): the NOT-FOR-RELEASE manifest lists
    exactly ALL tracked fail-open prefail sources in every frozen
    battery dir (r31, r34, r36: 98 + 98 + 100 = 296 — evidence, not
    examples), and no *.prefail.karda lives anywhere else in the tree.
    Lane 90 r37 (review r36 B5): the r36 check listed only the 100 r36
    sources, so 196 tracked r31/r34 sources and new prefail files under
    docs/ (or any other dir) passed unchecked. Lane 90 r38 (review
    r37 B3e): the extension match is case-insensitive (a .PREFAIL.karda
    plant fails); the walk covers the whole tree on disk (untracked
    plants included), not just git-tracked paths."""
    manp = os.path.join(root, RELEASE_MANIFEST_REL)
    if not os.path.exists(manp):
        fail("-", "release-manifest", "missing %s" % RELEASE_MANIFEST_REL)
        return
    listed = set()
    for m in re.finditer(r"^-\s+(\S+)$", open(manp).read(), re.M):
        listed.add(m.group(1))
    camp = os.path.join(root, os.path.dirname(LEDGER_REL))
    present = set()
    for batt_dir in BATTERY_DIRS:
        batt = os.path.join(camp, batt_dir)
        if not os.path.isdir(batt):
            continue
        for f in os.listdir(batt):
            if f.lower().endswith(".prefail.karda"):
                present.add("corpus-idiomatic/cardano-2026-08-29/"
                            + batt_dir + "/" + f)
    for p in sorted(present - listed):
        fail("-", "release-manifest", "prefail source not listed: %s" % p)
    for p in sorted(listed - present):
        fail("-", "release-manifest", "listed prefail source missing: %s" % p)
    frozen = set(os.path.join(camp, d) for d in BATTERY_DIRS)
    for dirpath, dirnames, files in os.walk(root):
        if dirpath == root:
            dirnames[:] = [d for d in dirnames if not _is_scratch_dir(d)]
        if dirpath in frozen:
            dirnames[:] = []
            continue
        for f in files:
            if f.lower().endswith(".prefail.karda"):
                fail("-", "release-manifest",
                     "prefail source outside frozen battery dirs: %s"
                     % os.path.relpath(os.path.join(dirpath, f), root))


# Top-level directories that hold VCS state, build output, or agent/controller
# worktree shadows (full checkouts of the tree). They are never corpus
# sources, so the repo-root walks must not read them as such.
_SCRATCH_DIRS = (".controller", ".git", ".muse", ".claude", ".glm-wo")


def _is_scratch_dir(name):
    return name in _SCRATCH_DIRS or name.startswith("_build")


def check_failopen_content(root, do_reverify):
    """Rule G2 by CONTENT (lane 90 r38, review r37 B3d): any source that
    compiles to a known fail-open artifact must be on the NOT-FOR-RELEASE
    list, regardless of its name or extension.

    The sidecar NOT-FOR-RELEASE.uplc.json records {source: {src_sha256,
    uplc_sha256}} for every manifest-listed prefail source, compiled with
    the built karda exe. The check: (1) the sidecar covers exactly the
    manifest list and every listed source still hashes to its recorded
    src_sha256 (else the sidecar is stale); (2 --check, no compiles) every
    .karda on disk outside the frozen battery dirs whose source bytes are
    identical to a listed source fails (byte-copy under any name); (3
    --reverify) a 3-source probe tripwire recompiles listed sources and
    requires the recorded UPLC hashes (a compiler change that moves UPLC
    fails loudly instead of silently missing), then every remaining
    candidate source is compiled and its UPLC hash compared against the
    known fail-open set (reformatted copies fail). Refusals (rc != 0)
    cannot be fail-open artifacts and are skipped. *.prefail.karda
    outside the frozen dirs stays owned by the extension rule.

    Scope of the compile tier: UPLC identity evidences shared program
    structure, not over-acceptance — an owner-gate unit (e.g. CU-029)
    legitimately compiles to the same UPLC as another contract's pre-gap
    owner-gate form while being exact to its own source. So the compile
    tier exempts (a) the unit's own source file (<unit>/<unit>.karda
    for FAITHFUL/PARTIAL batteries: their behavior is characterized by
    their own battery, which recompiles the unit source every regen;
    any other file in the unit dir is uncharacterized and fails), and
    (b) other lanes' owned dirs
    (examples/family) and dev-only dirs (test, lode), which are not karda
    release surface. The src-hash tier stays global: a byte-copy of a
    listed program is that program."""
    manp = os.path.join(root, RELEASE_MANIFEST_REL)
    sidep = os.path.join(root, UPLC_SIDECAR_REL)
    try:
        side = json.load(open(sidep))
        sources = side.get("sources") or {}
    except (OSError, ValueError):
        fail("-", "failopen-content", "missing or unreadable %s" % UPLC_SIDECAR_REL)
        return
    listed = set()
    try:
        for m in re.finditer(r"^-\s+(\S+)$", open(manp).read(), re.M):
            listed.add(m.group(1))
    except OSError:
        fail("-", "failopen-content", "missing %s" % RELEASE_MANIFEST_REL)
        return
    if set(sources) != listed:
        fail("-", "failopen-content",
             "sidecar covers %d sources, manifest lists %d"
             % (len(sources), len(listed)))
        return
    for rel in sorted(listed):
        p = os.path.join(root, rel)
        try:
            with open(p, "rb") as f:
                digest = hashlib.sha256(f.read()).hexdigest()
        except OSError:
            fail("-", "failopen-content", "listed source unreadable: %s" % rel)
            continue
        if digest != (sources[rel].get("src_sha256") or ""):
            fail("-", "failopen-content",
                 "sidecar stale for %s (source changed); rebuild %s"
                 % (rel, UPLC_SIDECAR_REL))
    failopen = set(s.get("uplc_sha256") for s in sources.values()
                   if s.get("uplc_sha256"))
    if not failopen:
        fail("-", "failopen-content", "sidecar holds no UPLC hashes")
        return
    by_src = {}
    for rel, s in sources.items():
        if s.get("src_sha256"):
            by_src.setdefault(s["src_sha256"], []).append(rel)
    frozen = set(os.path.join(root, "corpus-idiomatic/cardano-2026-08-29", d)
                 for d in BATTERY_DIRS)
    # Lane 90 r41 (review r40 B3): the src-hash tier scans EVERY file
    # regardless of name or extension — a fail-open byte copy renamed to
    # .txt or suffixed .karda~ is still that program. Hashing is pure
    # python (no subprocess), so the full-tree scan stays fast.
    all_files = []
    for dirpath, dirnames, files in os.walk(root):
        if dirpath == root:
            dirnames[:] = [d for d in dirnames if not _is_scratch_dir(d)]
        if dirpath in frozen:
            dirnames[:] = []
            continue
        for f in files:
            if f.lower().endswith(".prefail.karda"):
                continue
            all_files.append(os.path.join(dirpath, f))
    # Lane 90 r41 (review r40 B3): read each file once: the src-hash
    # tier compares the digest, and the compile tier keeps every file
    # that could be karda source regardless of its extension. Any file
    # that compiles must name the exportValidator entry (the locked
    # surface refuses without it), so files containing that symbol are
    # exactly the compilable candidates — no extension allowlist, and a
    # reformatted fail-open copy named .txt is still compiled and
    # hash-matched.
    candidates = []
    for cand in sorted(all_files):
        rel = os.path.relpath(cand, root)
        try:
            with open(cand, "rb") as f:
                data = f.read()
        except OSError:
            continue
        digest = hashlib.sha256(data).hexdigest()
        if digest in by_src:
            fail("-", "failopen-content",
                 "%s is byte-identical to listed fail-open source %s"
                 % (rel, by_src[digest][0]))
        if b"exportValidator" in data:
            candidates.append(cand)
    if not do_reverify:
        return
    exe = os.path.join(root, EXE_REL)
    if not os.path.isfile(exe):
        fail("-", "failopen-content", "missing built exe %s; build first" % EXE_REL)
        return
    probe = []
    for d in BATTERY_DIRS:
        for rel in sorted(listed):
            if ("/" + d + "/") in rel:
                probe.append(rel)
                break
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        for rel in probe:
            out = os.path.join(tmp, "probe.uplc")
            p = subprocess.run([exe, "compile", os.path.join(root, rel),
                                "-o", out],
                               capture_output=True, timeout=300)
            if p.returncode != 0 or not os.path.isfile(out):
                # Wave 3a: the open-world compiler retired the v0.1.0 route
                # these fail-open sources compiled through. A located
                # refusal (rc != 0 with a file:line:col error, no output)
                # cannot be a fail-open artifact, so it is a safe outcome;
                # a silent failure (no diagnostic) still fails loudly.
                err = p.stderr.decode("utf-8", "replace")
                if (p.returncode != 0 and not os.path.isfile(out)
                        and re.search(r":\d+:\d+: error: \[KARD-", err)):
                    continue
                fail("-", "failopen-content",
                     "probe source %s fails without a located refusal" % rel)
                continue
            with open(out, "rb") as f:
                got = hashlib.sha256(f.read()).hexdigest()
            if got != sources[rel].get("uplc_sha256"):
                fail("-", "failopen-content",
                     "probe UPLC moved for %s (compiler changed?); rebuild %s"
                     % (rel, UPLC_SIDECAR_REL))
        known_src = set(by_src)
        # Lane 90 r39 (review r38 B3): the exemption is the unit's OWN
        # source file only, not the whole unit dir. The battery
        # characterizes <unit>/<unit>.karda (recompiled every regen);
        # an extra compilable file in the dir is uncharacterized, so a
        # reformatted fail-open copy planted there fails. Every unit
        # dir holds exactly its own .karda, so the clean tree is
        # unaffected.
        own_source = set()
        try:
            for line in open(os.path.join(root, LEDGER_REL)):
                line = line.strip()
                if not line:
                    continue
                lr = json.loads(line)
                if lr.get("class") in ("FAITHFUL", "PARTIAL") and lr.get("unit"):
                    own_source.add(os.path.join(UNITS_REL, lr["unit"],
                                                lr["unit"] + ".karda"))
        except (OSError, ValueError):
            pass
        scoped_out = ("examples/family/", "test/", "lode/")
        unit_dirs = set(os.path.dirname(s) for s in own_source)
        for cand in sorted(candidates):
            rel = os.path.relpath(cand, root)
            if rel.startswith(scoped_out):
                continue
            if rel in own_source:
                continue
            try:
                with open(cand, "rb") as f:
                    digest = hashlib.sha256(f.read()).hexdigest()
            except OSError:
                continue
            if digest in known_src:
                continue
            out = os.path.join(tmp, "cand.uplc")
            try:
                p = subprocess.run([exe, "compile", cand, "-o", out],
                                   capture_output=True, timeout=300)
            except subprocess.TimeoutExpired:
                fail("-", "failopen-content",
                     "candidate compile timed out: %s" % rel)
                continue
            if p.returncode != 0 or not os.path.isfile(out):
                continue
            # Lane 90 r40 (review r39 B4): any other file in a
            # FAITHFUL/PARTIAL unit dir that compiles is uncharacterized
            # and fails — regardless of its UPLC hash. The battery
            # characterizes the unit's own source only. Lane 90 r41
            # (review r40 B3): the dir test is a prefix match, so a
            # plant in a SUBDIRECTORY of the unit dir fails too, and
            # the candidate set is no longer limited to .karda* names
            # (a .txt plant compiles just the same). The per-unit
            # ownership rule in check_row fails unexpected unit-dir
            # files outright, with or without compiling.
            if any(rel == ud or rel.startswith(ud + "/")
                   for ud in unit_dirs):
                fail("-", "failopen-content",
                     "%s compiles inside FAITHFUL/PARTIAL unit dir "
                     "(uncharacterized extra source)" % rel)
                continue
            with open(out, "rb") as f:
                got = hashlib.sha256(f.read()).hexdigest()
            if got in failopen:
                fail("-", "failopen-content",
                     "%s compiles to a known fail-open artifact" % rel)


def short(u):
    return u.split("-")[1] if "-" in (u or "") else (u or "?")


def render_status_block(rows):
    from collections import Counter
    n = Counter(r.get("class") for r in rows)
    f = sorted(u for u, r in ((r.get("unit"), r) for r in rows) if r.get("class") == "FAITHFUL")
    p = sorted(u for u, r in ((r.get("unit"), r) for r in rows) if r.get("class") == "PARTIAL")
    g = sorted(u for u, r in ((r.get("unit"), r) for r in rows) if r.get("class") == "RECORDED-GAP")
    lines = []
    lines.append(STATUS_BEGIN)
    lines.append("## Lane 90 r44 — Karda mechanically checked corpus records")
    lines.append("")
    lines.append("Value-battery classification of all %d Karda corpus units," % len(rows))
    lines.append("checked by `scripts/test/family/check_karda_corpus_records.py`")
    lines.append("(make target `test-karda-corpus-records` in the coverage gate).")
    lines.append("Claims are value evidence only; exit 0 is not faithful. Measure:")
    lines.append(MEASURE + ". Machine-readable ledger:")
    lines.append("`corpus-idiomatic/cardano-2026-08-29/karda-r31-ledger.jsonl`;")
    lines.append("fetch provenance:")
    lines.append("`corpus-idiomatic/cardano-2026-08-29/karda-r34-fetch.jsonl`;")
    lines.append("batteries: `corpus-idiomatic/cardano-2026-08-29/r36-batteries/`.")
    lines.append("")
    lines.append("- **Tallies (Karda): %d FAITHFUL / %d PARTIAL / %d RECORDED-GAP.**"
                 % (n.get("FAITHFUL", 0), n.get("PARTIAL", 0), n.get("RECORDED-GAP", 0)))
    lines.append("- FAITHFUL (%d): %s." % (len(f), ", ".join(short(u) for u in f)))
    lines.append("- PARTIAL (%d): %s." % (len(p), ", ".join(short(u) for u in p)))
    lines.append("- RECORDED-GAP (%d): refusing with a located check/compile" % len(g))
    lines.append("  diagnostic, no artifact ships, no accept language in the record.")
    lines.append(STATUS_END)
    return "\n".join(lines) + "\n"


def render_notes_table(rows):
    from collections import Counter
    n = Counter(r.get("class") for r in rows)
    lines = []
    lines.append(NOTES_BEGIN)
    lines.append("## Karda corpus (measure: %s)" % MEASURE)
    lines.append("")
    lines.append("Tallies: %d FAITHFUL / %d PARTIAL / %d RECORDED-GAP"
                 % (n.get("FAITHFUL", 0), n.get("PARTIAL", 0), n.get("RECORDED-GAP", 0)))
    lines.append("(SOURCE.md-pinned Karda records, lane 90 r44).")
    lines.append("")
    lines.append("| Unit | Original | Class | Rows | Accepts | Rejects | dflt/-O1 agree |")
    lines.append("|------|----------|-------|------|---------|---------|-----------------|")
    for r in sorted(rows, key=lambda r: r.get("unit")):
        o = r.get("original") or ""
        m = parse_original(o)
        pin = (m[1] or "")[:12]
        repo = m[0] or ""
        agree = "refuses" if r.get("class") == "RECORDED-GAP" else "yes"
        lines.append("| %s | %s@%s | %s | %d | %d | %d | %s |"
                     % (r.get("unit"), repo, pin,
                        r.get("class"), r.get("rows_tested"),
                        r.get("accepts_matched"), r.get("rejects_matched"),
                        agree))
    lines.append(NOTES_END)
    return "\n".join(lines) + "\n"


def splice(path, begin, end, block):
    txt = open(path).read() if os.path.exists(path) else ""
    if begin in txt and end in txt:
        pre = txt[:txt.index(begin)]
        post = txt[txt.index(end) + len(end):]
        # The block carries its own trailing newline; drop the one that
        # followed the old end marker so a regen is idempotent.
        if block.endswith("\n") and post.startswith("\n"):
            post = post[1:]
        return pre + block + post
    return txt + ("" if txt.endswith("\n") or not txt else "\n") + "\n" + block


# Lane 90 r38 (review r37 B3c): the sha-verified cache of fetched
# originals. Layout .karda-originals/<repo-slug>/<commit>/<path...>
# (populated by fetch_karda_originals.py, gitignored). The D2 rule
# verifies every encoder cite against the cached original and refuses
# to run without it.
CACHE_ENV = "KARDA_ORIGINALS_CACHE"
CACHE_DIRNAME = ".karda-originals"

DEFINITION_WORDS = ("def", "data", "type", "struct", "class", "constr",
                    "validator", "datum", "redeemer", "encode", "decode",
                    "record", "deriving", "derive", "makeisdata", "::",
                    "contract", "spend", "state", "param", "function")
MARLOWE_YAML_DEFINITION_KEYS = ("initialize:", "source:")


def originals_cache_dir(root):
    return os.environ.get(CACHE_ENV, os.path.join(root, CACHE_DIRNAME))


def original_tree(cache, repo, commit):
    """The cached tree dir for repo@commit, or None (missing PIN)."""
    if not repo or not commit:
        return None
    dest = os.path.join(cache, repo.replace("/", "__"), commit)
    pin = os.path.join(dest, "PIN")
    if not os.path.isdir(dest) or not os.path.exists(pin):
        return None
    try:
        if ("commit: %s\n" % commit) not in open(pin).read():
            return None
    except OSError:
        return None
    return dest


# Basename index per cached tree (perf): find_cited_file runs once per
# cited file, and a cold os.walk of a large originals tree on every call
# pushes --check past its 300s budget. Each tree is walked once; hit
# order matches a fresh walk, so resolution is unchanged.
_CITED_FILE_INDEX = {}


def _cited_file_index(treedir):
    index = _CITED_FILE_INDEX.get(treedir)
    if index is None:
        index = {}
        for dirpath, dirnames, files in os.walk(treedir):
            for name in files:
                index.setdefault(name, []).append(os.path.join(dirpath, name))
        _CITED_FILE_INDEX[treedir] = index
    return index


def find_cited_file(treedir, base, oracle_path=None):
    """Basename lookup in the cached tree. A qualified cite
    (<dir>/<base>:<lines>) resolves under the tree directly. Otherwise
    exactly one basename match wins; when several files share the
    basename, the one in the oracle file's directory wins (the cited
    definition lives next to the pinned source path); anything still
    ambiguous resolves to None."""
    if "/" in base:
        cand = os.path.join(treedir, base)
        return cand if os.path.isfile(cand) else None
    hits = list(_cited_file_index(treedir).get(base, ()))
    if len(hits) == 1:
        return hits[0]
    if oracle_path:
        want = os.path.join(treedir, os.path.dirname(oracle_path), base)
        if want in hits:
            return want
    return None


CITE_RE = re.compile(r"([A-Za-z0-9_][\w.\-/]*\.\w+):(\d+)(?:-(\d+))?")


def all_cites(txt):
    """Every <file>:<lines> cite in a record string (encoder fields and
    why alike). Basenames carry an extension so bare ratios, versions
    and clock times do not match."""
    return ["%s:%s%s" % (m.group(1), m.group(2),
                         ("-" + m.group(3)) if m.group(3) else "")
            for m in CITE_RE.finditer(txt or "")]


def read_cite_lines(path, cite):
    """The cite names lines that exist in the CACHED file. Returns
    (ok, lines-or-error). Line counts come from the cache, never from
    self-declared source_lines."""
    m = re.match(r"^(.*?):(\d+)(?:-(\d+))?$", cite)
    if not m:
        return (False, "malformed cite %r" % cite)
    try:
        with open(path, errors="replace") as f:
            content = f.read().splitlines()
    except OSError as e:
        return (False, "cannot read %s: %s" % (path, e))
    lo, hi = int(m.group(2)), int(m.group(3) or m.group(2))
    if not (1 <= lo <= hi <= len(content)):
        return (False, "cite %s names no line (file has %d)"
                % (cite, len(content)))
    return (True, "\n".join(content[lo - 1:hi]))


cite_lines_exist = read_cite_lines


def cited_lines_ok(path, cite):
    """The cite names lines that exist in the CACHED file and contain a
    definition/encoder token — either in the cited lines themselves or
    in the ten lines above them (the cited usage sits directly under
    the definition it exercises). Returns (ok, lines-or-error)."""
    ok, frag = read_cite_lines(path, cite)
    if not ok:
        return (False, frag)
    m = re.match(r"^(.*?):(\d+)(?:-(\d+))?$", cite)
    lo = int(m.group(2))
    try:
        with open(path, errors="replace") as f:
            content = f.read().splitlines()
    except OSError as e:
        return (False, "cannot read %s: %s" % (path, e))
    window = "\n".join(content[max(0, lo - 11):lo])
    words = DEFINITION_WORDS
    # A marlowe-cli YAML scenario defines the encoded Contract as the
    # `source:` block of its `Initialize:` operation (no Haskell-style
    # declaration word exists in the file). Only that one source family
    # admits those two keys as definition anchors.
    if "/marlowe-cli/test/inline/" in path and \
            path.endswith((".yaml", ".yml")):
        words = DEFINITION_WORDS + MARLOWE_YAML_DEFINITION_KEYS
    if not any(w in frag.lower() for w in words) and \
            not any(w in window.lower() for w in words):
        return (False, "cite %s lines contain no encoder/constructor "
                "definition" % cite)
    return (True, frag)


BUILTIN_FAIL = re.compile(r"Type mismatch: \w+\(.*\) failed")


def pluc_reject(se, code=None, stdout=None):
    """A nonzero pluc exit after a successful compile is a reject when
    stderr carries a deterministic evaluation failure: the standard
    "Evaluation error" or a UPLC builtin failure ("Type mismatch:
    <builtin>() failed", e.g. unConstrData on a non-Constr datum at
    default level while -O1 reports Evaluation error for the same
    input). Lane 90 r37 (review r36 B5): the old law required
    "Evaluation error" only, so every default-level D2 fault (exit 6)
    misclassified as ERROR. Anything else (timeout, harness crash) is
    not a reject."""
    if (code == 6 and stdout == ""
            and se == "Case out of bounds: Invalid case on builtin constant\n"):
        return True
    se = se or ""
    if "Evaluation error" in se:
        return True
    return BUILTIN_FAIL.search(se) is not None


REVERIFY_TIMEOUT = int(os.environ.get("KARDA_REVERIFY_TIMEOUT", "300"))


def run_cmd(args, timeout=None):
    if timeout is None:
        timeout = REVERIFY_TIMEOUT
    try:
        p = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return None, "TIMEOUT", ""
    return p.returncode, (p.stdout or ""), (p.stderr or "")


def reverify(root, rows, batteries, units=()):
    exe = os.environ.get("KARDA_BIN") or os.path.join(root, EXE_REL)
    if not os.path.exists(exe):
        fail("-", "reverify", "missing built exe %s; build first" % EXE_REL)
        return
    if not os.path.exists(PLUC):
        fail("-", "reverify", "missing approved pluc %s" % PLUC)
        return
    outdir = os.path.join(root, "_build", "karda-corpus-reverify")
    try:
        os.makedirs(outdir, exist_ok=True)
    except OSError as e:
        fail("-", "reverify", "cannot create scratch outdir: %s" % e)
        return
    for r in sorted(rows, key=lambda r: r.get("unit") or ""):
        u = r.get("unit")
        # Shard parity with main(): --units SUBS limits reverify to the
        # same units check_row records battery specs for, so a sharded
        # run never reports "no battery spec recorded" for units outside
        # the shard.
        if units and not any(s in (u or "") for s in units):
            continue
        src = os.path.join(root, UNITS_REL, u, u + ".karda")
        if r.get("class") == "RECORDED-GAP":
            for lvl, flag in (("default", []), ("o1", ["-O", "1"])):
                out = os.path.join(outdir, u + "." + lvl + ".uplc")
                if os.path.exists(out):
                    os.remove(out)
                code, so, se = run_cmd([exe, "compile"] + flag + [src, "-o", out])
                diag = ((se or "") + (so or "")).strip().splitlines()
                diag1 = diag[0][:300] if diag else ""
                shipped = os.path.exists(out) and os.path.getsize(out) > 0
                if code == 0 or shipped:
                    fail(u, "reverify-refusal", "%s compiles (rc=%s artifact=%s)"
                         % (lvl, code, shipped))
                # Wave 3a: the open-world compiler prints one-line located
                # diagnostics `FILE:LINE:COL: error: [KARD-Exxxx] msg`; the
                # v0.1.0 `KARD-Exxxx line N, column M` form is still accepted.
                elif not (re.search(r"KARD-E[0-9A-Z-]+.*line \d+", diag1) or
                          re.search(r"\.karda:\d+:\d+: error: "
                                    r"\[KARD-E[0-9A-Z-]+\]", diag1)):
                    fail(u, "reverify-refusal", "%s refusal not located: %r"
                         % (lvl, diag1[:160]))
        else:
            spec_p = row_battery_json(batteries, u)
            if not spec_p or not os.path.isfile(spec_p):
                fail(u, "reverify-battery", "no battery spec recorded")
                continue
            try:
                spec = json.loads(open(spec_p).read())
            except ValueError as e:
                fail(u, "reverify-battery", "spec is not JSON: %s" % e)
                continue
            # Script-parameter units: a spec-level `params` sidecar (and an
            # optional per-row override) is applied with `--params`, so each
            # distinct deployment instance is compiled and evaluated.
            outs = {}
            ok = True
            side_set = [spec.get("params")]
            for brow in spec.get("rows", []):
                if brow.get("params") not in side_set:
                    side_set.append(brow.get("params"))
            for side in side_set:
                for lvl, flag in (("default", []), ("o1", ["-O", "1"])):
                    tag = "" if side is None else "." + hashlib.sha256(
                        side.encode()).hexdigest()[:8]
                    out = os.path.join(outdir, u + tag + "." + lvl + ".uplc")
                    if os.path.exists(out):
                        os.remove(out)
                    pflag = [] if side is None else [
                        "--params", os.path.join(root, side)]
                    code, so, se = run_cmd(
                        [exe, "compile"] + flag + pflag +
                        [os.path.join(root, spec.get("artifact", "")), "-o", out])
                    if code != 0 or not (os.path.exists(out) and os.path.getsize(out) > 0):
                        fail(u, "reverify-battery", "%s compile failed (rc=%s)"
                             % (lvl, code))
                        ok = False
                        break
                    outs[(side, lvl)] = out
                if not ok:
                    break
            if not ok:
                continue
            n_acc = n_rej = 0
            for brow in spec.get("rows", []):
                expect = brow.get("expect")
                artifact = brow.get("artifact")
                got = {}
                bad = None
                side = brow.get("params", spec.get("params"))
                for lvl in ("default", "o1"):
                    code, so, se = run_cmd([PLUC, outs[(side, lvl)], "--arg", brow.get("arg", "")])
                    if code == 0 and "con unit" in (so or ""):
                        got[lvl] = "accept"
                    elif code != 0 and pluc_reject(se, code, so):
                        got[lvl] = "reject"
                    else:
                        bad = "pluc %s ERROR(code=%s)" % (lvl, code)
                if bad or got.get("default") != artifact or got.get("o1") != artifact:
                    fail(u, "reverify-battery", "row %s: default=%s o1=%s artifact=%s%s"
                         % (brow.get("name"), got.get("default"), got.get("o1"),
                            artifact, (" " + bad) if bad else ""))
                elif expect == "accept":
                    n_acc += 1
                else:
                    n_rej += 1
            if (n_acc, n_rej) != (r.get("accepts_matched"), r.get("rejects_matched")):
                fail(u, "reverify-battery", "counts %d/%d != ledger %s/%s"
                     % (n_acc, n_rej, r.get("accepts_matched"), r.get("rejects_matched")))


def row_battery_json(batteries, u):
    for bu, jp in batteries:
        if bu == u:
            return jp
    return None


def main(argv):
    root = REPO
    mode = "--check"
    do_reverify = False
    units = []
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
        elif argv[i] == "--units":
            units = argv[i + 1].split(",")
            i += 2
        else:
            print("usage: check_karda_corpus_records.py [--root R] "
                  "[--check|--regen] [--reverify] [--units SUBS]")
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
    batteries = []
    for r in sorted(rows, key=lambda r: r.get("unit") or ""):
        # Lane 90 r39 (review r38 B3): --units SUBS limits check_row to
        # units whose name contains one of the comma-separated
        # substrings, so the forgery harness runs each case in seconds.
        # The ledger row count, generated blocks, release manifest and G2
        # gates still run over the full tree.
        if units and not any(s in (r.get("unit") or "") for s in units):
            continue
        check_row(root, r, fetch, batteries)
    check_release_manifest(root)
    check_failopen_content(root, do_reverify)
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
            fail("-", "generated", "STATUS.md lane-90 block not current; run --regen")
        ntxt = open(os.path.join(root, NOTES_REL)).read() \
            if os.path.exists(os.path.join(root, NOTES_REL)) else ""
        want_n = render_notes_table(rows)
        if NOTES_BEGIN not in ntxt or want_n not in ntxt:
            fail("-", "generated", "RELEASE-NOTES.md corpus table not current; run --regen")
    if do_reverify:
        reverify(root, rows, batteries, units)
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
