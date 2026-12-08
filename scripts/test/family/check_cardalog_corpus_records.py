#!/usr/bin/env python3
"""Self-verifying ADDENDUM 16 corpus ledger checker for CardaLog (lane 94 r29).

Verifies the three-class ledger (FAITHFUL / PARTIAL / RECORDED-GAP) for every
CU-*.clog unit on data in the ORIGINAL's own wire shape:

  --check     static verification, no builds, no network:
                ledger/fetch/SOURCE.md/battery-header pin chain, schema,
                tallies arithmetic, WIRE declarations + cite ranges against
                recorded source_lines, gap refusal records, probe manifest
                coverage, generated-block byte identity.
  --reverify  live verification (needs built cardalog + pluc + original bytes
                via --orig-dir or network fetch at the pinned commit):
                re-run every FAITHFUL/PARTIAL battery and every shipped
                reject-all gapdemo, assert PASS + tallies + dflt/-O1 agreement
                + WIRE shapes against the header declaration; recompile every
                refusing repo .clog at default and -O1 and assert the recorded
                refusal code; re-run every capability probe and assert the
                recorded refusal; verify original bytes (sha256/blob/lines)
                and every cite range against those bytes.
  --regen     regenerate the tallies + RELEASE-NOTES table from the ledger.

Every rule has a bite proof: corrupt one record per rule in a scratch copy
and this checker must fail (see T/l94-count/r29/checker-bite.sh).
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time

UNIT_RE = re.compile(r"^CU-\d{3}-[a-z0-9-]+$")
SHA_RE = re.compile(r"^[0-9a-f]{64}$")
BLOB_RE = re.compile(r"^[0-9a-f]{40}$")
COMMIT_RE = re.compile(r"^[0-9a-f]{40}$")
CLOG_CODE_RE = re.compile(r"^CLOG-[A-Z0-9-]+(-E-[A-Z]+)?$")
CITE_RE = re.compile(r":(\d+)(?:-(\d+))?$")
WIRE_RE = re.compile(
    r"^# WIRE-(DATUM|REDEEMER):\s+(.+?)\s+@\s+(\S+?):(\d+)(?:-(\d+))?\s*$")
ROWCITE_RE = re.compile(r"^#\s+row\s+(\d+)\s*:\s*(.+)$")
CITEPIECE_RE = re.compile(r"(\S+?):(\d+)(?:-(\d+))?")
TALLY_RE = re.compile(r"^(\d+)/(\d+)$")

# K2: a cite that names only imports (or blanks) witnesses nothing. Lines
# matching IMPORT_LINE_RE carry no wire-shape or verdict information.
IMPORT_LINE_RE = re.compile(r"^\s*(use|import|from)\b")
IDENT_RE = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
# K3: battery tally claims inside ledger disclosure prose. b/d/disclosed/rows
# must equal the ledger tallies (static) and the live BATTERY-RESULT (live).
B_COUNT_RE = re.compile(r"(?<![A-Za-z])b=(\d+)")
D_COUNT_RE = re.compile(r"(?<![A-Za-z])d=(\d+)")
DISCLOSED_COUNT_RE = re.compile(r"disclosed=(\d+)")
ROWS_COUNT_RE = re.compile(r"(?<![A-Za-z])rows=(\d+)")
# K4b: "row N" named inside a disclosure sentence about disclosed differences.
NAMED_ROW_RE = re.compile(r"\brow\s+(\d+)\b")
# Default sha-verified originals cache (the release-gate default; the live
# rule refuses without a cache, the static K2 rule best-efforts with it).
DEFAULT_ORIG_CACHE = ("/Users/angerman/Projects/zw3rk/cabol/"
                      ".controller/l94-count/r29/orig-cache")

CLASSES = ("FAITHFUL", "PARTIAL", "RECORDED-GAP")

# K2c: per-language comment markers. A cited line is comment-only when its
# stripped form starts with one of these prefixes (or is an exact block
# closer). Extensions absent from this table are skipped (no fail).
COMMENT_PREFIX = {
    ".ak": ("//", "/*", "*"),
    ".hl": ("//", "/*", "*"),
    ".scala": ("//", "/*", "*"),
    ".java": ("//", "/*", "*"),
    ".ts": ("//", "/*", "*"),
    ".tsx": ("//", "/*", "*", "{/*"),
    ".js": ("//", "/*", "*"),
    ".hs": ("--", "{-"),
    ".lhs": ("--", "{-"),
    ".purs": ("--", "{-"),
    ".py": ("#",),
    ".pebble": ("//", "/*", "*"),
    ".cabal": ("--",),
    ".toml": ("#",),
    ".sh": ("#",),
}
COMMENT_EXACT = ("*/", "-}", "{/*}")

# K8: checker-owned per-language encoder table.
# Helios struct lowering by pinned compiler version (N3, lane 94 r34;
# verified pins, 2026-11-29):
# - multi-field structs lower to a plain Data List for 0.10-0.13
#   (changelog 2022/11/25 "use []Data instead of ConstrData for structs
#   with more than one field"; vendored v0.11.2 StructStatement
#   getConstrIndex returns -1; wowica/helios-time-lock package-lock pins
#   0.10.6; lley154 repos pin ^0.11.2 / 0.12.12; see also the CU-131 and
#   CU-204 gapdemo headers, which record the littercoin 0.12.12 and
#   helios-examples 0.11.2 pins against the fetched sources).
# - 0.16+ repos are out of scope (encoding uncertain, no in-corpus battery
#   asserts a struct shape there).
# The rule keys on the version, not on the repo name: a repo pinned at
# 0.16+ (or with no pinned version on record, e.g. the 2024-era
# gimbalabs/ppbl-2024-helios-examples) does NOT get the List treatment
# and falls through to the generic constructor inventory (lenient skip,
# as for every other out-of-scope language shape).
HELIOS_COMPILER_VERSIONS = {
    "lley154/helios-examples": "0.11.2",
    "lley154/littercoin": "0.12.12",
    "wowica/helios-time-lock": "0.10.6",
}


def helios_list_struct_repo(repo):
    """N3: True when the repo's pinned Helios compiler lowers multi-field
    structs to a plain Data List (0.10-0.13 era)."""
    v = HELIOS_COMPILER_VERSIONS.get(repo or "")
    if v is None:
        return False
    try:
        major, minor = (int(x) for x in v.split(".")[:2])
    except ValueError:
        return False
    return major == 0 and 10 <= minor <= 13
# Prelude Data shapes shared by the account-model languages (unit/False as
# Constr 0 [], True/Nothing as Constr 1 [], Some/single-payload as
# Constr 0 [x]). A declared Constr alternative with one of these shapes is
# prelude-grounded without a unit-source definition; anything else needs a
# matching constructor in the cited original lines.
PRELUDE_SHAPES = frozenset([(0, 0), (1, 0), (0, 1)])


def clean_cite_file(path):
    return os.path.basename(path).lstrip("([")


def refs_in_text(text):
    """All (file, start, end) cites in free text (ENCODER prose, row notes)."""
    out = []
    for m in CITEPIECE_RE.finditer(text):
        if "=" in m.group(1):
            continue
        f = clean_cite_file(m.group(1))
        if "." not in f and "/" not in f:
            continue
        out.append((f, int(m.group(2)), int(m.group(3) or m.group(2))))
    return out


def encoder_paragraph(lines):
    """The header's ENCODER declaration: marker line through the following
    contiguous # lines (stops at WIRE/row lines or non-# lines)."""
    enc = []
    inenc = False
    for line in lines:
        if not inenc:
            if "ENCODER" in line and ("original type definitions" in line
                                     or "original shapes fixing" in line):
                inenc = True
                enc.append(line)
        else:
            if not line.startswith("#"):
                break
            if re.match(r"^#\s+row\s+\d+\s*:", line) or WIRE_RE.match(line):
                break
            enc.append(line)
    return enc


def encoder_idents(lines):
    return {w for w in IDENT_RE.findall("\n".join(encoder_paragraph(lines)))
            if len(w) >= 3}


def is_comment_line(text, ext):
    """K2c: True when the source line is comment-only for the language."""
    toks = COMMENT_PREFIX.get(ext)
    if toks is None:
        return False
    s = text.strip()
    if not s:
        return False
    if s in COMMENT_EXACT:
        return True
    return s.startswith(toks)


def _brace_block(src, open_idx):
    """Match the { opened at open_idx; return (inner, close_idx)."""
    depth = 0
    i = open_idx
    n = len(src)
    while i < n:
        if src[i] == "{":
            depth += 1
        elif src[i] == "}":
            depth -= 1
            if depth == 0:
                return src[open_idx + 1:i], i
        i += 1
    return src[open_idx + 1:], n


def _line_of(src, idx):
    return src.count("\n", 0, idx) + 1


def _split_top_commas(text):
    parts, depth, cur = [], 0, ""
    for ch in text:
        if ch in "{[(":
            depth += 1
        elif ch in "}])":
            depth -= 1
        if ch == "," and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return parts


def _split_top_commas_nl(text):
    """Split on top-level commas AND newlines (Aiken/Helios blocks list
    members one per line without separators)."""
    parts, depth, cur = [], 0, ""
    for ch in text:
        if ch in "{[(":
            depth += 1
        elif ch in "}])":
            depth -= 1
        if (ch == "," or ch == "\n") and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return parts


def aiken_constructors(src):
    """K8 Aiken inventory: [(tag, arity, startline, endline)] per `type`
    block, in declaration order (bare names and {..}-payload variants;
    single-constructor records count as one tag-0 constructor). Members
    split on top-level commas and newlines: Aiken lists variants one per
    line with no separator."""
    out = []
    for m in re.finditer(r"(?:pub\s+)?type\s+(\w+)\s*\{", src):
        inner, close = _brace_block(src, m.end() - 1)
        s, e = _line_of(src, m.start()), _line_of(src, close)
        chunks = [re.sub(r"//[^\n]*", "", c).strip()
                  for c in _split_top_commas_nl(inner)]
        chunks = [c for c in chunks if c]
        if not chunks:
            continue
        if all(re.match(r"\w+\s*:", c) for c in chunks):
            # A struct-like block whose members are `name: Type` fields
            # and not variants: one tag-0 constructor, arity = field count.
            out.append((0, len(chunks), s, e))
            continue
        variants = []
        for chunk in chunks:
            vm = re.match(r"(\w+)\s*(\{.*\}|\(.*\))?\s*$", chunk, re.S)
            if not vm:
                continue
            payload = vm.group(2) or ""
            if payload.startswith("{"):
                fields = [f for f in _split_top_commas(payload[1:-1])
                          if ":" in f]
                variants.append(len(fields))
            elif payload.startswith("("):
                variants.append(len(_split_top_commas(payload[1:-1])))
            else:
                variants.append(0)
        for tag, arity in enumerate(variants):
            out.append((tag, arity, s, e))
    return out


def helios_definitions(src):
    """K8 Helios inventory: structs -> ("struct", name, nfields, s, e),
    enums -> ("enum", name, [(tag, arity)], s, e)."""
    out = []
    for m in re.finditer(r"struct\s+(\w+)\s*\{", src):
        inner, close = _brace_block(src, m.end() - 1)
        s, e = _line_of(src, m.start()), _line_of(src, close)
        # Helios lists struct fields one per line with no separators.
        fields = [f for f in _split_top_commas_nl(inner)
                  if re.match(r"\s*\w+\s*:", re.sub(r"//[^\n]*", "", f))]
        out.append(("struct", m.group(1), len(fields), s, e))
    for m in re.finditer(r"enum\s+(\w+)\s*\{", src):
        inner, close = _brace_block(src, m.end() - 1)
        s, e = _line_of(src, m.start()), _line_of(src, close)
        variants = []
        for chunk in _split_top_commas_nl(inner):
            chunk = re.sub(r"//[^\n]*", "", chunk).strip()
            if not chunk:
                continue
            vm = re.match(r"(\w+)\s*(\{.*\})?\s*$", chunk, re.S)
            if not vm:
                continue
            payload = vm.group(2) or ""
            if payload:
                fields = [f for f in _split_top_commas_nl(payload[1:-1])
                          if re.match(r"\s*\w+\s*:",
                                      re.sub(r"//[^\n]*", "", f))]
                variants.append(len(fields))
            else:
                variants.append(0)
        out.append(("enum", m.group(1), variants, s, e))
    return out


def scalus_constructors(src):
    """K8 Scalus inventory: [(tag, arity, s, e)]. case classes count as one
    tag-0 constructor; enum cases count in declaration order."""
    out = []
    for m in re.finditer(r"case\s+class\s+(\w+)\s*\(", src):
        depth = 0
        i = m.end() - 1
        n = len(src)
        while i < n:
            if src[i] == "(":
                depth += 1
            elif src[i] == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        inner = src[m.end():i]
        params = [p for p in _split_top_commas(inner) if ":" in p]
        out.append((0, len(params), _line_of(src, m.start()),
                    _line_of(src, min(i + 1, n))))
    # Scala 3 enums open with ':' (indentation) or '{' (braces).
    for m in re.finditer(r"enum\s+(\w+)[^:{]*[:{]", src):
        tail = src[m.end():m.end() + 2000]
        variants = re.findall(r"^\s*case\s+(\w+)\s*(\([^)]*\))?",
                              tail, re.M)[:16]
        if variants:
            s = _line_of(src, m.start())
            for tag, (_, params) in enumerate(variants):
                arity = len(_split_top_commas(params[1:-1])) if params \
                    else 0
                out.append((tag, arity, s, s + 40))
    return out


def opshin_constructors(src):
    """K8 OpShin inventory: [(tag, arity, s, e)]. @dataclass bodies count
    annotated fields; IntEnum-style classes count members in order."""
    out = []
    for m in re.finditer(r"@dataclass\s*\nclass\s+(\w+)[^:]*:", src):
        s = _line_of(src, m.start())
        tail = src[m.end():m.end() + 1500].splitlines()
        arity = 0
        e = s
        for j, ln in enumerate(tail):
            if j > 0 and ln.strip() and not ln.startswith((" ", "\t")):
                break
            if re.match(r"\s*\w+\s*:\s*\w+", ln):
                arity += 1
            e = s + j
        out.append((0, arity, s, e))
    for m in re.finditer(r"class\s+(\w+)\((?:Int)?Enum\)[^:]*:", src):
        s = _line_of(src, m.start())
        members = re.findall(r"^\s{2,}(\w+)\s*=", src[m.end():m.end() + 1200],
                             re.M)[:16]
        for tag in range(len(members)):
            out.append((tag, 0, s, s + 30))
    return out


def haskell_constructors(src):
    """K8 Plutus inventory: [(tag, arity, s, e)]. Each `data` declaration
    is scoped to its own paragraph (up to the first blank line, `deriving`
    cut off); alternatives split on top-level | in declaration order.
    Record syntax `C { f :: T, ... }` counts its fields; plain
    applications count their argument tokens. `newtype` counts as one
    tag-0 constructor of arity 1 (its bare inner shape is NOT Constr)."""
    out = []
    # Strip line/block comments first: commented-out record fields must
    # not count toward arities.
    code = re.sub(r"--[^\n]*", "", src)
    code = re.sub(r"\{-.*?\}", "", code, flags=re.S)
    for m in re.finditer(r"(?m)^\s*\bdata\s+(\w+)[^=\n]*=\s*", code):
        s = _line_of(src, m.start())
        tail = code[m.end():].splitlines()
        decl = []
        for ln in tail:
            if not ln.strip() or re.match(r"^\s*deriving\b", ln):
                break
            decl.append(ln)
        body = " ".join(decl)
        # Top-level | marks alternatives; member splitting is
        # newline-tolerant (braces shield record commas/line breaks).
        alts = [a for a in _split_top_commas_nl(body.replace("|", "\n"))
                if a.strip()]
        tag = 0
        for alt in alts:
            alt = alt.strip()
            if not alt or not re.match(r"[A-Z]\w*", alt):
                continue
            rm = re.match(r"[A-Z]\w*\s*(\{.*\})?\s*$", alt, re.S)
            if rm and rm.group(1):
                arity = len(_split_top_commas(rm.group(1)[1:-1]))
            else:
                arity = max(0, len(alt.split()) - 1)
            out.append((tag, arity, s, s + len(decl)))
            tag += 1
    for m in re.finditer(r"(?m)^\s*\bnewtype\s+(\w+)\s*=\s*(\w+)", src):
        s = _line_of(src, m.start())
        out.append((0, 1, s, s))
    return out


def k8_inventory(lang_ext, blob_text):
    """Checker-owned constructor inventory for the language, or None when
    the original has no parseable definitions (lenient skip)."""
    if lang_ext == ".ak":
        inv = aiken_constructors(blob_text)
    elif lang_ext == ".hl":
        inv = []
        for kind, _name, payload, s, e in helios_definitions(blob_text):
            if kind == "enum":
                for tag, arity in enumerate(payload):
                    inv.append((tag, arity, s, e))
            else:
                inv.append((0, payload, s, e))
    elif lang_ext == ".scala":
        inv = scalus_constructors(blob_text)
    elif lang_ext == ".py":
        inv = opshin_constructors(blob_text)
    elif lang_ext in (".hs", ".lhs", ".purs"):
        inv = haskell_constructors(blob_text)
    else:
        return None
    return inv or None


def check_k8_static(errors, u, o, battery_path):
    """K8-static (B4): declaration-level encoder grounding against the
    checker's own per-language table. For a Helios-citing battery from a
    List-struct repo, a declared Constr alternative overlapping a
    multi-field struct definition fails (the forged CU-208/CU-204 class),
    as does a Constr tag range outside the cited enum's variants. For
    every language, a declared single-tag single-arity Constr alternative
    must be grounded in the constructor inventory for its own cited
    lines (the N3 forged-wire-consistent class). Best-effort without the
    cache (skipped)."""
    repo = (o.get("repo") or "")
    blines = static_orig_lines(None, o, u, errors)
    if not blines:
        return
    blob_text = "\n".join(blines)
    try:
        lines = open(battery_path).read().splitlines()
    except FileNotFoundError:
        return
    base = os.path.basename(o.get("path", ""))
    defs = helios_definitions(blob_text) \
        if helios_list_struct_repo(repo) else []
    for line in lines:
        if not WIRE_RE.match(line):
            continue
        m = re.match(r"^#\s+WIRE-(?:DATUM|REDEEMER):\s+(.*?)\s*$", line)
        if not m or "@" not in m.group(1):
            continue
        for alt in split_alternatives(m.group(1)):
            parsed = parse_shape_alt(alt.strip())
            if parsed is None or parsed[0] not in ("constr",
                                                   "constr-any-arity"):
                continue
            for (f, s, e) in wire_cite_sites(line):
                if f != base:
                    continue
                for kind, _name, payload, ds, de in defs:
                    if not (s <= de and ds <= e):
                        continue
                    if kind == "struct" and payload > 1:
                        fail(errors, "%s: K8 Helios struct=List violated: "
                             "declared %s overlaps multi-field struct "
                             "(%s:%d-%d)" % (u, alt.strip(), f, s, e))
                    elif kind == "enum":
                        tags = [t for t, _ in enumerate(payload)]
                        mt = re.search(r"tags=(\d+)(?:\.\.(\d+))?", alt)
                        if mt:
                            lo, hi = int(mt.group(1)), \
                                int(mt.group(2) or mt.group(1))
                            if any(t < min(tags) or t > max(tags)
                                   for t in range(lo, hi + 1)):
                                fail(errors, "%s: K8 Helios enum violated: "
                                     "declared %s outside variants of "
                                     "(%s:%d-%d)" % (u, alt.strip(), f, s, e))
    # K8-static-general (B4): every declared single-tag single-arity
    # Constr alternative must be grounded in the checker's own
    # per-language constructor inventory for its own cited lines (the
    # N3 forged-wire-consistent class: a self-consistent
    # declaration+feed the original's encoder never produces). Lenient
    # skips: prelude shapes, ranges/any-arity, cites outside the
    # original basename, lane-module cites, and sites overlapping no
    # inventoried constructor (those cites are policed by K2 instead).
    lang = os.path.splitext(base)[1].lower()
    for line in lines:
        m = re.match(r"^#\s+WIRE-(?:DATUM|REDEEMER):\s+(.*?)\s*$", line)
        if not m or "@" not in m.group(1):
            continue
        # Pair each alternative with the chunk carrying its own cite:
        # split the line on top-level | first (one chunk per
        # alternative group), then on top-level ; within each chunk.
        for chunk in split_top_level(m.group(1), "|"):
            sites = [s for s in wire_cite_sites("# WIRE-DATUM: " + chunk)
                     if s[0] == base]
            for alt in split_top_level(chunk, ";"):
                if parse_shape_alt(alt.strip()) is None \
                        or parse_shape_alt(alt.strip())[0] != "constr":
                    continue
                mt = re.search(r"tags=(\d+)(?:\.\.(\d+))?", alt)
                ma = re.search(r"arity=(\d+)(?:\.\.(\d+))?", alt)
                if not mt or not ma or mt.group(2) or ma.group(2):
                    continue
                tag, arity = int(mt.group(1)), int(ma.group(1))
                if (tag, arity) in PRELUDE_SHAPES:
                    continue
                if not sites:
                    continue
                sf, ss, se = sites[0]
                if sf.endswith(".clog") or "/" in sf:
                    continue
                ok, reason = k8_ground_shape(lang, tag, arity,
                                             (sf, ss, se), blob_text, repo)
                if not ok:
                    fail(errors, "%s: K8 encoder violated: declared %s "
                         "ungrounded in %s (%s)" %
                         (u, alt.strip(), sf, reason))


def check_k8_live(errors, u, r, cases, rows, bdir, rel, cache_dir):
    """K8-live (B4): every ARTIFACT-ACCEPT row's fed Constr datum/redeemer
    shape must be grounded in the checker's own per-language constructor
    inventory for the cited original lines (or a prelude shape, or a lane
    schema-module cite). A self-consistent declaration+feed the original's
    encoder never produces (the N3 forged-wire class) fails here even when
    every other rule passes. Lenient skips: unknown languages, unparseable
    originals, lane-module cites, non-Constr shapes (except Helios list
    length)."""
    o = r.get("original") or {}
    repo = o.get("repo") or ""
    base = os.path.basename(o.get("path") or "")
    lang = os.path.splitext(base)[1].lower()
    if lang not in (".ak", ".hl", ".scala", ".py", ".hs", ".lhs",
                    ".purs"):
        return
    dest = os.path.join(cache_dir, u) if cache_dir else None
    if dest is None or not os.path.isfile(dest):
        return
    blob = open(dest, "rb").read()
    if hashlib.sha256(blob).hexdigest() != o.get("sha256"):
        return
    blob_text = blob.decode("utf-8", "replace")
    try:
        blines = open(os.path.join(bdir, rel)).read().splitlines()
    except FileNotFoundError:
        return
    wire = {}
    for line in blines:
        m = re.match(r"^#\s+WIRE-(DATUM|REDEEMER):\s+(.*?)\s*$", line)
        if not m or "@" not in m.group(2):
            continue
        alts = [a.strip() for a in split_alternatives(m.group(2))]
        sites = wire_cite_sites(line)
        site = sites[0] if sites else (base, 0, 0)
        wire[m.group(1)] = (alts, site)
    for i, (case, row) in enumerate(zip(cases, rows), 1):
        if row.get("art") != "accept":
            continue
        for kind, fed_shape in (("DATUM", row.get("datum")),
                                ("REDEEMER", row.get("redeemer"))):
            if not isinstance(fed_shape, str):
                continue
            cm = re.match(r"Constr:(\d+):(\d+)$", fed_shape)
            lm = re.match(r"list:(\d+)$", fed_shape)
            if cm is None and lm is None:
                continue
            entry = wire.get(kind)
            if entry is None:
                continue
            alts, (sf, ss, se) = entry
            matched = [a for a in alts
                       if shape_matches(a, fed_shape)]
            if not matched:
                continue
            if sf.endswith(".clog") or "/" in sf:
                continue
            if sf != base:
                continue
            if cm is not None:
                tag, arity = int(cm.group(1)), int(cm.group(2))
                ok, reason = k8_ground_shape(lang, tag, arity,
                                             (sf, ss, se), blob_text, repo)
                if not ok:
                    fail(errors, "%s row %d: K8 encoder violated: fed %s "
                         "%s ungrounded in %s (%s)" %
                         (u, i, kind.lower(), fed_shape, sf, reason))
            elif lang == ".hl" and helios_list_struct_repo(repo):
                n = int(lm.group(1))
                for dkind, _name, payload, ds, de in \
                        helios_definitions(blob_text):
                    if dkind == "struct" and ss <= de and ds <= se \
                            and payload != n:
                        fail(errors, "%s row %d: K8 Helios list length: "
                             "fed %s vs %d-field struct (%s:%d-%d)" %
                             (u, i, fed_shape, payload, sf, ss, se))


def k8_ground_shape(lang_ext, tag, arity, site, blob_text, repo):
    """K8: is fed Constr (tag, arity) grounded in the cited original lines?
    Returns (True, "") or (False, reason). Anything unparseable or
    out-of-scope is a lenient skip (True)."""
    if (tag, arity) in PRELUDE_SHAPES:
        return True, ""
    _f, s, e = site
    lang = lang_ext.lower()
    if lang == ".hl" and helios_list_struct_repo(repo):
        for kind, _name, payload, ds, de in \
                helios_definitions(blob_text):
            if not (s <= de and ds <= e):
                continue
            if kind == "struct":
                if payload > 1:
                    return False, \
                        "Helios 0.10-0.13 multi-field struct is List, not Constr"
                if (tag, arity) != (0, 1):
                    return False, "single-field Helios struct is Constr 0 [1 field]"
                return True, ""
            if (tag, arity) in [(t, a) for t, a in enumerate(payload)]:
                return True, ""
            return False, "tag/arity not among the cited Helios enum variants"
        return True, ""
    inv = k8_inventory(lang, blob_text)
    if inv is None:
        return True, ""
    for (t, a, ds, de) in inv:
        if t == tag and a == arity and s <= de and ds <= e:
            return True, ""
    if not any(s <= de and ds <= e for (_, _, ds, de) in inv):
        return True, ""
    return False, "no cited %s constructor has tag %d arity %d" % (
        lang_ext, tag, arity)


def encoder_refs(lines):
    return [x for x in refs_in_text("\n".join(encoder_paragraph(lines)))]


def wire_cite_sites(line):
    """Every @ file:lines site on one WIRE-DATUM/WIRE-REDEEMER header line
    (a WIRE line may carry several alternatives, each with its own cite)."""
    m = re.match(r"^#\s+WIRE-(?:DATUM|REDEEMER):\s+(.*?)\s*$", line)
    if not m or "@" not in m.group(1):
        return []
    sites = []
    for chunk in m.group(1).split("@")[1:]:
        for cm in CITEPIECE_RE.finditer(chunk):
            if "=" in cm.group(1):
                continue
            f = clean_cite_file(cm.group(1))
            if "." not in f and "/" not in f:
                continue
            sites.append((f, int(cm.group(2)), int(cm.group(3) or cm.group(2))))
            break
    return sites


def row_cite_sites(header_row_text):
    return refs_in_text(header_row_text)


def check_cite_content(errors, u, base, battery_path, blob_lines):
    """K2: cites must witness substance against the ORIGINAL itself.

    - Every same-basename cite (WIRE or row) whose every substantive line
      is an import witnesses nothing: the declaration it should anchor has
      been moved to an unrelated line. Purely blank ranges are left alone.
    - Every same-basename WIRE cite must additionally anchor to the header's
      ENCODER declaration: overlap an ENCODER-cited range, share vocabulary
      (identifiers, len>=3, case-sensitive) with the ENCODER paragraph over
      the cited lines +-2 (imports excluded), or equal a same-file row cite
      (the wire alternative witnesses exactly its row's oracle lines).
    Without the original bytes (static run with no reachable cache) the rule
    is skipped; the live rule always enforces it because live refuses to run
    without the cache (K7b)."""
    if blob_lines is None:
        return
    try:
        lines = open(battery_path).read().splitlines()
    except FileNotFoundError:
        fail(errors, "%s: battery unreadable: %s" % (u, battery_path))
        return
    eids = encoder_idents(lines)
    enc_refs = [x for x in encoder_refs(lines) if x[0] == base]
    wire_sites = []
    for line in lines:
        if WIRE_RE.match(line):
            for (f, s, e) in wire_cite_sites(line):
                if f == base:
                    wire_sites.append((s, e))
    row_sites = set()
    for line in lines:
        m = ROWCITE_RE.match(line)
        if m:
            for (f, s, e) in row_cite_sites(m.group(2)):
                if f == base:
                    row_sites.add((s, e))
    for (s, e) in wire_sites + sorted(row_sites):
        if not (1 <= s <= e <= len(blob_lines)):
            continue  # range sanity is enforced elsewhere
        rng = blob_lines[s - 1:e]
        # K2 vacuity: a cite whose every substantive line is an import
        # witnesses nothing (moved to an unrelated line). Purely blank
        # ranges are sloppy but pre-existing, so they are left alone.
        nonblank = [ln for ln in rng if ln.strip()]
        if nonblank and all(IMPORT_LINE_RE.match(ln) for ln in nonblank):
            fail(errors, "%s: cite %s:%d-%d witnesses only imports "
                 "(moved to an unrelated line)" % (u, base, s, e))
        # K2c (N2): a cite whose every substantive line is a comment
        # witnesses nothing (points at prose, not the witnessed code).
        ext = os.path.splitext(base)[1].lower()
        if nonblank and COMMENT_PREFIX.get(ext) is not None and \
                all(is_comment_line(ln, ext) for ln in nonblank):
            fail(errors, "%s: cite %s:%d-%d witnesses only comments "
                 "(no substantive lines)" % (u, base, s, e))
    for (s, e) in wire_sites:
        if not (1 <= s <= e <= len(blob_lines)):
            continue
        if any(s <= he and es <= e for (_, es, he) in enc_refs):
            continue
        lo = max(1, s - 2)
        hi = min(len(blob_lines), e + 2)
        win = [ln for ln in blob_lines[lo - 1:hi]
               if ln.strip() and not IMPORT_LINE_RE.match(ln)]
        if set(IDENT_RE.findall("\n".join(win))) & eids:
            continue
        if (s, e) in row_sites:
            continue
        fail(errors, "%s: WIRE cite %s:%d-%d shares nothing with the "
             "ENCODER declaration" % (u, base, s, e))


def static_orig_lines(root, o, u, errors):
    """Original bytes for the static K2 rule: the sha-verified cache when
    reachable (CARDALOG_ORIG_DIR, else the release-gate default). Returns
    decoded lines, or None when no cache is reachable (rule skipped)."""
    d = os.environ.get("CARDALOG_ORIG_DIR") or DEFAULT_ORIG_CACHE
    p = os.path.join(d, u)
    if not os.path.isfile(p):
        return None
    blob = open(p, "rb").read()
    if hashlib.sha256(blob).hexdigest() != o["sha256"]:
        fail(errors, "%s: cached original != pinned sha256" % u)
        return None
    if len(blob.split(b"\n")) != o["source_lines"]:
        fail(errors, "%s: cached original lines != source_lines" % u)
        return None
    return blob.decode("utf-8", "replace").splitlines()


def check_disclosure_counts(errors, u, r, b, d, disclosed, rows):
    """K3: every b=/d=/disclosed=/rows= claim in the disclosure prose must
    equal the authoritative counts (ledger tallies statically, the live
    BATTERY-RESULT in live mode)."""
    dis = r.get("disclosure") or ""
    for pat, name, want in ((B_COUNT_RE, "b", b),
                            (D_COUNT_RE, "d", d),
                            (DISCLOSED_COUNT_RE, "disclosed", disclosed),
                            (ROWS_COUNT_RE, "rows", rows)):
        for m in pat.finditer(dis):
            if int(m.group(1)) != want:
                fail(errors, "%s: disclosure %s=%s != %d"
                     % (u, name, m.group(1), want))


def named_disclosed_rows(disclosure):
    """Row numbers the disclosure prose names as disclosed differences:
    singular 'row N' inside a sentence about disclosed content."""
    out = []
    for sent in re.split(r"[.!?;]\s+", disclosure or ""):
        if "disclos" in sent.lower():
            for m in NAMED_ROW_RE.finditer(sent):
                out.append(int(m.group(1)))
    return out


def fail(errors, msg):
    errors.append(msg)


def load_jsonl(path, errors):
    rows = []
    try:
        with open(path) as f:
            for i, line in enumerate(f, 1):
                if line.strip():
                    try:
                        rows.append(json.loads(line))
                    except json.JSONDecodeError as e:
                        fail(errors, "%s line %d: bad JSON: %s" % (path, i, e))
    except FileNotFoundError:
        fail(errors, "missing file: %s" % path)
    return rows


def parse_source_md(path):
    """Parse the authoritative per-unit SOURCE.md pins. Returns dict or None."""
    try:
        text = open(path).read()
    except FileNotFoundError:
        return None
    out = {}
    for key, pat in (
        ("repo", r"Source repo \(upstream\):\*\*\s*(\S+)"),
        ("commit", r"Pinned commit:\*\*\s*([0-9a-f]{40})"),
        ("upath", r"Source path:\*\*\s*(\S+)"),
        ("sha256", r"Source sha256:\*\*\s*([0-9a-f]{64})"),
    ):
        m = re.search(pat, text)
        if m:
            out[key] = m.group(1)
    return out


def battery_header(path):
    """Parse the machine-checked header block of a battery file."""
    hdr = {"wires": {}, "rows": {}, "encoders": [], "provenance": {},
           "cites": []}
    try:
        with open(path) as f:
            lines = f.read().splitlines()
    except FileNotFoundError:
        return None
    for line in lines:
        if not line.startswith("#"):
            break
        m = re.match(r"#\s+unit:\s*(\S+)", line)
        if m:
            hdr["provenance"]["unit"] = m.group(1)
        m = re.match(r"#\s+original:\s*(\S+)\s+@\s+([0-9a-f]{40})\s*:\s*(\S+)",
                     line)
        if m:
            hdr["provenance"]["repo"] = m.group(1)
            hdr["provenance"]["commit"] = m.group(2)
            hdr["provenance"]["path"] = m.group(3)
        m = re.match(r"#\s+fetched blob sha:\s*([0-9a-f]{40})", line)
        if m:
            hdr["provenance"]["blob_sha"] = m.group(1)
        m = re.match(r"#\s+source sha256:\s*([0-9a-f]{64})", line)
        if m:
            hdr["provenance"]["sha256"] = m.group(1)
        m = WIRE_RE.match(line)
        if m:
            hdr["wires"][m.group(1)] = {
                "shape": m.group(2).strip(),
                "file": m.group(3),
                "start": int(m.group(4)),
                "end": int(m.group(5) or m.group(4)),
            }
        m = ROWCITE_RE.match(line)
        if m:
            hdr["rows"][int(m.group(1))] = m.group(2).strip()
        if "ENCODER" in line and ("original type definitions" in line
                                   or "original shapes fixing" in line):
            hdr["encoders"].append(line.strip())
        for cm in CITEPIECE_RE.finditer(line):
            if "WIRE" in line or "row " in line or "ENCODER" in line:
                hdr["cites"].append(
                    {"file": cm.group(1), "start": int(cm.group(2)),
                     "end": int(cm.group(3) or cm.group(2))})
    return hdr


def check_tally(errors, unit, name, value, total_must=None):
    m = TALLY_RE.match(str(value or ""))
    if not m:
        fail(errors, "%s: %s %r not N/M" % (unit, name, value))
        return (0, 0)
    a, b = int(m.group(1)), int(m.group(2))
    if a > b:
        fail(errors, "%s: %s %r matched exceeds tested" % (unit, name, value))
    if total_must is not None and b != total_must:
        fail(errors, "%s: %s denominator %d != %d" % (unit, name, b,
                                                     total_must))
    return (a, b)


_GAP_EXE_NOTE_DONE = []


def static_gap_refusal(errors, root, bdir, u, r):
    """K6 (static half of the compiling-gap bite): a RECORDED-GAP unit with
    no battery ships no artifact, so its .clog must still refuse with the
    recorded code. Uses the built compiler when present; when the exe is
    absent the rule is skipped (noted once) and the live gate enforces it."""
    ref = r.get("refusal") or {}
    route, code = ref.get("route"), ref.get("code")
    clog = os.path.join(root, "examples/corpus-idiomatic/cardano-2026-08-29",
                        u, u + ".clog")
    exe = os.path.join(root, "_build/install/default/bin/cardalog")
    if not os.path.isfile(exe):
        if not _GAP_EXE_NOTE_DONE:
            print("note: cardalog exe missing; static gap-refusal "
                  "enforcement skipped (live gate enforces it)")
            _GAP_EXE_NOTE_DONE.append(True)
        return
    params = []
    sc = r.get("sidecar")
    if isinstance(sc, dict) and sc.get("file"):
        params = ["--params", os.path.join(bdir, sc["file"])]
    if route == "check":
        rc, got = clog_run(exe, ["check", clog], 300, root)
        if rc == 0 or got != code:
            fail(errors, "%s: static check rc=%d code=%s want refusal %s"
                 % (u, rc, got, code))
    elif route == "compile":
        rc, got = clog_run(exe, ["check", clog], 300, root)
        if rc != 0:
            fail(errors, "%s: static check refuses but route=compile" % u)
            return
        for flag in ([], ["-O", "1"]):
            fd, out = tempfile.mkstemp(suffix=".uplc")
            os.close(fd)
            try:
                rc, got = clog_run(exe, ["compile", clog] + flag + params
                                   + ["-o", out], 300, root)
            finally:
                if os.path.exists(out):
                    os.remove(out)
            if rc == 0 or got != code:
                fail(errors, "%s: static compile%s rc=%d code=%s want "
                     "refusal %s" % (u, flag, rc, got, code))


def check_battery_header(errors, u, o, bdir, bf, rt, blob_lines=None):
    """Shared F/P + gapdemo header verification. Returns hdr or None."""
    hdr = battery_header(bf)
    if hdr is None:
        fail(errors, "%s: battery unreadable" % u)
        return None
    # Rule 8: shipped batteries reference only tracked tree paths.
    for pat in ("/Users/", "/private/", "/tmp/", "T/l94-count",
                ".controller"):
        if pat in open(bf).read():
            fail(errors, "%s: battery references scratch path %s" % (u, pat))
            return None
    # Rule 4: battery header pins == ledger pins.
    for k in ("unit", "repo", "commit", "path", "blob_sha", "sha256"):
        if hdr["provenance"].get(k) != (u if k == "unit" else o.get(k)):
            fail(errors, "%s: battery header %s != ledger (%r)"
                 % (u, k, hdr["provenance"].get(k)))
    # Rule 5: WIRE declarations present, cited inside the original.
    # Every file:line cite in the whole battery file must land
    # inside the fetched original (bogus ranges fail).
    for cm in CITEPIECE_RE.finditer(open(bf).read()):
        if "=" in cm.group(1) or ("." not in cm.group(1)
                                  and "/" not in cm.group(1)):
            continue
        if os.path.basename(cm.group(1)) in (
                os.path.basename(bf), "contexts.py",
                "battery_lib_cardalog.py", "cardalog"):
            continue
        if cm.group(1).endswith((".json", ".uplc", ".params")):
            continue
        s, e = int(cm.group(2)), int(cm.group(3) or cm.group(2))
        if not (1 <= s <= e):
            fail(errors, "%s: cite %s:%d-%d malformed"
                 % (u, cm.group(1), s, e))
            continue
        if os.path.basename(cm.group(1)) == os.path.basename(
                o["path"]) and e > o["source_lines"]:
            fail(errors, "%s: cite %s:%d-%d outside source_lines=%d"
                 % (u, cm.group(1), s, e, o["source_lines"]))
    for w in ("DATUM", "REDEEMER"):
        if w not in hdr["wires"]:
            fail(errors, "%s: battery missing WIRE-%s" % (u, w))
    if not hdr["encoders"]:
        fail(errors, "%s: battery missing ENCODER cite" % u)
    for c in hdr["cites"]:
        if os.path.basename(c["file"]) == os.path.basename(
                o["path"]) and c["end"] > o["source_lines"]:
            fail(errors, "%s: cite %s:%d-%d outside source_lines=%d"
                 % (u, c["file"], c["start"], c["end"], o["source_lines"]))
    if len(hdr["rows"]) != rt:
        fail(errors, "%s: battery header rows=%d != rows_tested=%d"
             % (u, len(hdr["rows"]), rt))
    check_cite_content(errors, u, os.path.basename(o["path"]), bf, blob_lines)
    return hdr


def static_check(root, errors):
    corp = os.path.join(root, "examples/corpus-idiomatic/cardano-2026-08-29")
    bdir = os.path.join(root, "test/cardalog/corpus_batteries")
    pdir = os.path.join(root, "test/cardalog/corpus_capability_probes")
    ledger = load_jsonl(os.path.join(root, "test/cardalog/corpus_ledger_r29.jsonl"), errors)
    fetch = load_jsonl(os.path.join(root, "test/cardalog/corpus_fetch_r29.jsonl"), errors)
    if errors:
        return None
    fmap = {r.get("unit"): r for r in fetch}
    if len(fmap) != 155 or len(ledger) != 155:
        fail(errors, "ledger rows=%d fetch rows=%d (want 155 each)"
             % (len(ledger), len(fmap)))
    units = sorted(d for d in os.listdir(corp) if UNIT_RE.match(d))
    if sorted(r.get("unit") for r in ledger) != units:
        fail(errors, "ledger units != corpus dirs")
    if sorted(fmap) != units:
        fail(errors, "fetch units != corpus dirs")
    if len(set(units)) != 155:
        fail(errors, "corpus unit count %d != 155" % len(set(units)))

    pmanifest = os.path.join(pdir, "capability_probes.jsonl")
    probes = {}
    for r in load_jsonl(pmanifest, errors):
        tag = r.get("tag", r.get("capability"))
        if tag in probes:
            fail(errors, "duplicate probe tag %s" % tag)
        probes[tag] = r
    if errors:
        return None

    for r in ledger:
        u = r.get("unit", "<NOUNIT>")
        cls = r.get("class")
        if cls not in CLASSES:
            fail(errors, "%s: bad class %r" % (u, cls))
            continue
        allowed = {"unit", "original", "class", "rows_tested",
                   "accepts_matched", "rejects_matched", "dflt_o1_agree",
                   "battery", "sidecar", "note", "disclosure", "probes",
                   "refusal"}
        for k in r:
            if k not in allowed:
                fail(errors, "%s: unexpected ledger key %r" % (u, k))
        o = r.get("original") or {}
        for k in o:
            if k not in ("repo", "commit", "path", "sha256", "blob_sha",
                         "source_lines", "fetch"):
                fail(errors, "%s: unexpected original key %r" % (u, k))
        f = fmap.get(u) or {}
        # Rule 1: provenance pins form a verified chain
        # SOURCE.md (controller-verified) == fetch manifest == ledger.
        for k in ("repo", "commit", "path", "sha256", "blob_sha"):
            if o.get(k) != f.get(k) or not o.get(k):
                fail(errors, "%s: original.%s ledger!=manifest (%r vs %r)"
                     % (u, k, o.get(k), f.get(k)))
        if not COMMIT_RE.match(str(o.get("commit", ""))):
            fail(errors, "%s: bad commit pin" % u)
        if not SHA_RE.match(str(o.get("sha256", ""))):
            fail(errors, "%s: bad sha256 pin" % u)
        if not BLOB_RE.match(str(o.get("blob_sha", ""))):
            fail(errors, "%s: bad blob_sha pin" % u)
        if not isinstance(o.get("source_lines"), int) or o["source_lines"] < 1:
            fail(errors, "%s: bad source_lines" % u)
        if o.get("fetch") not in ("github", "software-heritage"):
            fail(errors, "%s: bad fetch channel" % u)
        src = parse_source_md(os.path.join(corp, u, "SOURCE.md"))
        if src is None:
            fail(errors, "%s: SOURCE.md missing" % u)
        else:
            for k, sk in (("repo", "repo"), ("commit", "commit"),
                          ("path", "upath"), ("sha256", "sha256")):
                if src.get(sk) != o.get(k):
                    fail(errors, "%s: SOURCE.md %s != ledger (%r vs %r)"
                         % (u, sk, src.get(sk), o.get(k)))
        clog = os.path.join(corp, u, u + ".clog")
        if not os.path.isfile(clog):
            fail(errors, "%s: repo .clog missing" % u)
        # Rule 2: tallies arithmetic, recomputed (B+D == rows_tested).
        rt = r.get("rows_tested")
        if not isinstance(rt, int) or rt < 0:
            fail(errors, "%s: bad rows_tested" % u)
            continue
        aa = check_tally(errors, u, "accepts_matched",
                         r.get("accepts_matched"))
        dd = check_tally(errors, u, "rejects_matched",
                         r.get("rejects_matched"))
        if aa[1] + dd[1] != rt:
            fail(errors, "%s: accepts_denom+rejects_denom=%d != rows_tested=%d"
                 % (u, aa[1] + dd[1], rt))
        if not isinstance(r.get("dflt_o1_agree"), bool):
            fail(errors, "%s: dflt_o1_agree not bool" % u)
        # K3 (static): disclosure tally claims must equal the ledger tallies.
        check_disclosure_counts(errors, u, r, aa[0], dd[0],
                                rt - aa[0] - dd[0], rt)
        # K4b (static): a disclosure that names disclosed rows must show a
        # disclosed row in the tallies (an oracle relabeling with consistent
        # tallies zeroes the disclosed count while the prose still names it).
        if named_disclosed_rows(r.get("disclosure")) \
                and aa[0] + dd[0] >= rt:
            fail(errors, "%s: disclosure names disclosed rows %s but "
                 "tallies show none disclosed" %
                 (u, named_disclosed_rows(r.get("disclosure"))))
        # K2 (static, best effort): original bytes from the reachable cache.
        blob_lines = static_orig_lines(root, o, u, errors)
        # Rule 3b: any sidecar (deployment binding) must exist and match
        # the pinned sha256 (SUB-PARAM-1: it configures checks, never
        # identity; keys enrolled as source facts stay in battery code).
        sc = r.get("sidecar")
        if sc is not None:
            if not isinstance(sc, dict) or set(sc) != {"file", "sha256"}:
                fail(errors, "%s: malformed sidecar" % u)
            else:
                sp = os.path.join(bdir, sc["file"])
                if not os.path.isfile(sp):
                    fail(errors, "%s: sidecar missing %s" % (u, sc["file"]))
                elif hashlib.sha256(open(sp, "rb").read()).hexdigest() \
                        != sc["sha256"]:
                    fail(errors, "%s: sidecar sha drift" % u)
        bat = r.get("battery")
        if cls in ("FAITHFUL", "PARTIAL"):
            # Rule 3: F/P rows carry a passing tracked battery.
            if not isinstance(bat, dict) or not bat.get("file"):
                fail(errors, "%s: %s without battery" % (u, cls))
                continue
            bf = os.path.join(bdir, bat["file"])
            if not os.path.isfile(bf):
                fail(errors, "%s: battery file missing: %s" % (u, bat["file"]))
                continue
            if bat.get("result") != "PASS":
                fail(errors, "%s: battery result != PASS" % u)
            if not bat["file"].endswith("_battery.py"):
                fail(errors, "%s: F/P battery misnamed %s" % (u, bat["file"]))
            for k in bat:
                if k not in ("file", "result"):
                    fail(errors, "%s: unexpected battery key %r" % (u, k))
            hdr = check_battery_header(errors, u, o, bdir, bf, rt,
                                         blob_lines)
            if hdr is None:
                continue
            check_k8_static(errors, u, o, bf)
            if "refusal" in r and r["refusal"] is not None:
                fail(errors, "%s: %s carries a refusal" % (u, cls))
            if cls == "FAITHFUL":
                if aa[0] != aa[1] or aa[1] == 0 or dd[0] != dd[1]:
                    fail(errors, "%s: FAITHFUL needs matched accepts>0 and "
                         "all rows matched (%r %r)" %
                         (u, r.get("accepts_matched"),
                          r.get("rejects_matched")))
                if (r.get("disclosure") or "").strip():
                    fail(errors, "%s: FAITHFUL with disclosure; move "
                         "faithfulness argument to note" % u)
            else:
                if not (r.get("disclosure") or "").strip():
                    fail(errors, "%s: PARTIAL without disclosure" % u)
        else:
            # Rule 6: gaps ship no accepting artifact.
            if not (r.get("disclosure") or "").strip():
                fail(errors, "%s: gap without disclosure" % u)
            if bat is not None:
                if not isinstance(bat, dict) or not bat.get("file"):
                    fail(errors, "%s: gap battery malformed" % u)
                elif not bat["file"].endswith("_gapdemo.py"):
                    fail(errors, "%s: gap battery misnamed %s"
                         % (u, bat["file"]))
                elif not os.path.isfile(os.path.join(bdir, bat["file"])):
                    fail(errors, "%s: gapdemo file missing" % u)
                elif bat.get("result") != "PASS":
                    fail(errors, "%s: gapdemo result != PASS" % u)
                else:
                    check_battery_header(errors, u, o, bdir,
                                         os.path.join(bdir, bat["file"]), rt,
                                         blob_lines)
                    check_k8_static(errors, u, o,
                                    os.path.join(bdir, bat["file"]))
            ref = r.get("refusal") or {}
            for k in ref:
                if k not in ("route", "code", "location", "detail"):
                    fail(errors, "%s: unexpected refusal key %r" % (u, k))
            code = str(ref.get("code", ""))
            route = str(ref.get("route", ""))
            if route not in ("check", "compile"):
                fail(errors, "%s: gap refusal route %r" % (u, route))
            if code not in ("REJECT-ALL", "ACCEPT-MORE") \
                    and not CLOG_CODE_RE.match(code):
                fail(errors, "%s: gap refusal code %r" % (u, code))
            loc = str(ref.get("location", ""))
            if not loc.startswith(u + "/") and not loc.startswith(u + ".clog"):
                fail(errors, "%s: gap refusal location %r" % (u, loc))
            if code in ("REJECT-ALL", "ACCEPT-MORE") and bat is None:
                fail(errors, "%s: %s gap without gapdemo battery" % (u, code))
            for art in (u + ".uplc",):
                if os.path.exists(os.path.join(corp, u, art)):
                    fail(errors, "%s: gap ships artifact %s" % (u, art))
            if bat is None and code not in ("REJECT-ALL", "ACCEPT-MORE"):
                static_gap_refusal(errors, root, bdir, u, r)
        for tag in r.get("probes") or []:
            if tag not in probes:
                fail(errors, "%s: probe %s not in manifest" % (u, tag))
    # Rule 7: every manifest probe tag is a tracked refusing probe.
    for tag, pr in probes.items():
        pf = os.path.join(pdir, pr.get("file", ""))
        if not os.path.isfile(pf):
            fail(errors, "probe file missing: %s" % pr.get("file"))
    return {"ledger": ledger, "fetch": fmap, "probes": probes}


ROW_RE = re.compile(
    r"^ROW\s+(\S+)\t.*?\tdatum=(\S+)\s+redeemer=(\S+)\s+"
    r"original_verdict=(accept|reject)\s+"
    r"artifact_verdict=(accept|reject)\s+"
    r"dflt=(accept|reject|UNKNOWN\S*|NO-ARTIFACT)\s+"
    r"o1=(accept|reject|UNKNOWN\S*|NO-ARTIFACT)(.*)$")
RESULT_RE = re.compile(
    r"^BATTERY-RESULT:\s+(\S+)\s+(PASS|FAIL)\s+rows=(\d+)\s+b=(\d+)\s+"
    r"d=(\d+)\s+disclosed=(\d+)\s+dflt_o1_agree=(\S+)\s*$")
SPEC_PART_RE = re.compile(r"^\d+(?:\.\.\d+)?$")


def spec_ok(spec):
    """A tags=/arity= spec is a |-separated list of points or N..M ranges.

    Anything else (empty parts, non-numeric text) is not in the wire-shape
    grammar: callers fail the unit with a finding instead of matching.
    """
    parts = [p.strip() for p in str(spec).split("|")]
    return bool(parts) and all(SPEC_PART_RE.match(p) for p in parts)


def in_range(v, spec):
    # K1b: the value participates. A range spec binds v (lo <= v <= hi); a
    # point spec binds v exactly. The old body ignored v for ranges, so a
    # forged Constr 9 sailed through a declared Constr 0..4. Specs may list
    # |-separated alternatives (tags=0|1|2); anything unparsable fails
    # closed (False, never a crash: malformed specs are grammar failures
    # upstream, and fail() records without stopping).
    for part in str(spec).split("|"):
        part = part.strip()
        try:
            if ".." in part:
                lo, hi = part.split("..")
                if int(lo) <= v <= int(hi):
                    return True
            elif v == int(part):
                return True
        except ValueError:
            return False
    return False


def split_top_level(s, sep=","):
    """Split s on sep at bracket depth 0."""
    parts, depth, cur = [], 0, ""
    for ch in s:
        if ch in "[(":
            depth += 1
        elif ch in "])":
            depth -= 1
        if ch == sep and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return parts


def parse_shape_alt(alt):
    """Parse one WIRE shape alternative to (kind, tags, arity).

    Accepts Constr(tags=T;arity=A) with N..M ranges, the descriptive
    Constr T [f1, f2] (nested brackets honored, [N fields] counts N),
    the computed Constr:T:A, and bare int bytes unit none list map
    tokens. Returns None when the alternative is not in the grammar.
    """
    alt = alt.strip()
    # The shape token is what rows are matched against (cites are
    # collected separately for range checks). Try the raw alternative
    # first; only strip trailing per-alternative cites and parenthetical
    # prose when it does not parse as-is.
    for _ in range(4):
        m = try_shape_alt(alt)
        if m is not None:
            return m
        # Parenthetical prose first: it is anchored at the end, so a
        # trailing "@ cite" shields a Constr(...) shape from this strip.
        # The cite strip then runs on the prose-free remainder, and the
        # bare shape parses on the next pass. (@-first would expose the
        # bare Constr(...) to the paren strip and destroy it.)
        new = re.sub(r"\s*\([^()]*\)\s*$", "", alt)
        new = re.sub(r"\s*\(?@\s*\S+\s*$", "", new)
        new = new.strip()
        if new == alt:
            return None
        alt = new
    return None


def try_shape_alt(alt):
    m = re.match(r"^Constr\(tags=(\S+?);arity=(\S+?)\)$", alt)
    if m:
        if not spec_ok(m.group(1)) or not spec_ok(m.group(2)):
            return None
        return ("constr", m.group(1), m.group(2))
    m = re.match(r"^Constr:(\d+):(\d+)$", alt)
    if m:
        return ("constr", m.group(1), m.group(2))
    m = re.match(r"^Constr\s+(\d+(?:\.\.\d+)?)\s*\[(.*)\]$", alt)
    if m:
        fields = m.group(2).strip()
        if re.match(r"^(\d+)\s+fields$", fields):
            return ("constr", m.group(1), fields.split()[0])
        if fields == "":
            return ("constr", m.group(1), "0")
        return ("constr", m.group(1),
                str(len(split_top_level(fields))))
    m = re.match(r"^Constr\s+(\d+(?:\.\.\d+)?)$", alt)
    if m:
        return ("constr-any-arity", m.group(1), None)
    if alt in ("int", "bytes", "unit", "none"):
        return ("token", alt, None)
    m = re.match(r"^(list|map)(?::(\d+|N))?$", alt)
    if m:
        return ("token", m.group(1), None)
    return None


def split_alternatives(shape):
    """Split a WIRE shape declaration into alternatives on | or ;."""
    alts = []
    for chunk in split_top_level(shape, "|"):
        alts.extend(split_top_level(chunk, ";"))
    return [a.strip() for a in alts if a.strip()]


def shape_matches(computed, declared):
    """Computed machine shape against a declared WIRE shape."""
    for alt in split_alternatives(declared):
        parsed = parse_shape_alt(alt)
        if parsed is None:
            return False
        kind, tags, arity = parsed
        if kind == "constr":
            cm = re.match(r"^Constr:(\d+):(\d+)$", computed)
            if cm and in_range(int(cm.group(1)), tags) \
                    and in_range(int(cm.group(2)), arity):
                return True
        elif kind == "constr-any-arity":
            cm = re.match(r"^Constr:(\d+):(\d+)$", computed)
            if cm and in_range(int(cm.group(1)), tags):
                return True
        elif kind == "token":
            if tags == "unit" and computed in ("Constr:0:0", "none"):
                return True
            elif tags in ("list", "map"):
                if computed == tags or computed.startswith(tags + ":"):
                    return True
            elif computed == tags:
                return True
    return False


def parse_wire_decl(line):
    """Split a WIRE-DATUM/WIRE-REDEEMER line into (shape, [(file,s,e)])."""
    m = re.match(r"^#\s+WIRE-(?:DATUM|REDEEMER):\s+(.*?)\s*$", line)
    if not m:
        return None
    body = m.group(1)
    cites = []
    if "@" in body:
        shape, at = body.split("@", 1)
        for cm in CITEPIECE_RE.finditer(at):
            cites.append((cm.group(1), int(cm.group(2)),
                          int(cm.group(3) or cm.group(2))))
    else:
        shape = body
    return shape.strip(), cites


def run_battery(root, bdir, rel, timeout_s, errors, tag):
    """K4b: run the battery in a real subprocess with the real CLI toolchain.
    The battery runs under `timeout` with a minimal environment (PATH only),
    so only the pinned absolute cardalog/pluc CLIs the battery invokes can
    produce its verdicts; the checker additionally verifies the battery
    really compiled (fresh artifacts) and re-evaluates every row itself."""
    bf = os.path.join(bdir, rel)
    if os.path.commonpath([os.path.abspath(bf),
                           os.path.abspath(root)]) != os.path.abspath(root):
        fail(errors, "%s: battery escapes root: %s" % (tag, rel))
        return None
    try:
        with open(bf) as f:
            src = f.read()
    except FileNotFoundError:
        fail(errors, "%s: battery gone: %s" % (tag, rel))
        return None
    # Rule 8: shipped batteries reference only tracked tree paths.
    for pat in ("/Users/", "/private/", "/tmp/", "T/l94-count", ".controller"):
        if pat in src:
            fail(errors, "%s: battery references scratch path %s" % (tag, pat))
    for m in re.finditer(r"SRC\s*=\s*(.+)", src):
        if "BATCH" in m.group(1) or "_artifacts" in m.group(1):
            fail(errors, "%s: battery SRC is a batch copy" % tag)
    t0 = time.time()
    clean_env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin")}
    p = subprocess.run(["timeout", str(timeout_s), sys.executable, "-B", bf],
                       capture_output=True, text=True,
                       timeout=timeout_s + 60, cwd=root, env=clean_env)
    return p.stdout + p.stderr, p.returncode, t0


def check_battery_output(errors, unit, dw, rw, text, rc, ledger_row):
    if rc != 0:
        fail(errors, "%s: battery exit %d" % (unit, rc))
    rows = []
    result = None
    for line in text.splitlines():
        m = ROW_RE.match(line)
        if m:
            rows.append({"tag": m.group(1), "datum": m.group(2),
                         "redeemer": m.group(3),
                         "orig": m.group(4), "art": m.group(5),
                         "dflt": m.group(6), "o1": m.group(7),
                         "flags": m.group(8).strip()})
            continue
        m = RESULT_RE.match(line)
        if m:
            result = {"unit": m.group(1), "pass": m.group(2),
                      "rows": int(m.group(3)), "b": int(m.group(4)),
                      "d": int(m.group(5)), "disclosed": int(m.group(6)),
                      "agree": m.group(7)}
    if result is None:
        fail(errors, "%s: no BATTERY-RESULT line" % unit)
        return None, []
    if result["unit"] != unit:
        fail(errors, "%s: result for %s" % (unit, result["unit"]))
    if result["pass"] != "PASS":
        fail(errors, "%s: battery FAIL rows=%d" % (unit, result["rows"]))
    rt = ledger_row["rows_tested"]
    if result["rows"] != rt or len(rows) != rt:
        fail(errors, "%s: rows=%d parsed=%d want=%d"
             % (unit, result["rows"], len(rows), rt))
    aa = ledger_row["accepts_matched"].split("/")
    dd = ledger_row["rejects_matched"].split("/")
    if (result["b"], result["d"]) != (int(aa[0]), int(dd[0])):
        fail(errors, "%s: tallies b=%d d=%d != ledger %s/%s"
             % (unit, result["b"], result["d"],
                ledger_row["accepts_matched"],
                ledger_row["rejects_matched"]))
    # N2 (lane 94 r34): denominators are pinned to the original-side
    # counts, recomputed live from the battery rows' orig verdicts (the
    # CU-031 mixed convention is closed: every unit, CU-031 included,
    # records original accepts/rejects as denominators).
    orig_a = sum(1 for row in rows if row["orig"] == "accept")
    orig_r = sum(1 for row in rows if row["orig"] == "reject")
    if (int(aa[1]), int(dd[1])) != (orig_a, orig_r):
        fail(errors, "%s: denominators accepts %s rejects %s != "
             "original-side %d/%d" % (unit, aa[1], dd[1], orig_a, orig_r))
    if result["disclosed"] != rt - result["b"] - result["d"]:
        fail(errors, "%s: disclosed arithmetic" % unit)
    if result["agree"] != "True":
        fail(errors, "%s: dflt/-O1 split" % unit)
    # Rule 9: every row honors its documented artifact verdict at both
    # levels; computed wire shapes match the WIRE declaration.
    for i, row in enumerate(rows, 1):
        if row["dflt"] != row["art"] or row["o1"] != row["art"]:
            fail(errors, "%s row %d: verdict drift dflt=%s o1=%s art=%s"
                 % (unit, i, row["dflt"], row["o1"], row["art"]))
        if row["flags"]:
            fail(errors, "%s row %d: flags%s" % (unit, i, row["flags"]))
        if row["dflt"] not in ("accept", "reject"):
            fail(errors, "%s row %d: dflt %s" % (unit, i, row["dflt"]))
        if not shape_matches(row["datum"], dw[0]):
            fail(errors, "%s row %d: datum shape %s vs %s"
                 % (unit, i, row["datum"], dw[0]))
        if not shape_matches(row["redeemer"], rw[0]):
            fail(errors, "%s row %d: redeemer shape %s vs %s"
                 % (unit, i, row["redeemer"], rw[0]))
    return result, rows


def first_clog_code(text):
    for line in text.splitlines():
        if "CLOG-" in line:
            m = re.search(r"(CLOG-[A-Z0-9-]+(?:-E-[A-Z]+)?)", line)
            if m:
                return m.group(1)
    return ""


def clog_run(exe, args, timeout_s, cwd):
    p = subprocess.run(["timeout", str(timeout_s), exe] + args,
                       capture_output=True, text=True, timeout=timeout_s + 60,
                       cwd=cwd)
    return p.returncode, first_clog_code(p.stdout + p.stderr)


def fetch_original_bytes(unit, o, cache_dir, errors):
    """K6b: original bytes ONLY from the sha-verified cache. There is no
    network fallback: without the cache the live rule refuses to run (the
    live_reverify gate fails before reaching any unit)."""
    dest = os.path.join(cache_dir, unit) if cache_dir else None
    if dest is None or not os.path.isfile(dest):
        fail(errors, "%s: original not in cache (no network fetch; refusing)"
             % unit)
        return None
    blob = open(dest, "rb").read()
    if hashlib.sha256(blob).hexdigest() != o["sha256"]:
        fail(errors, "%s: original bytes != pinned sha256" % unit)
        return None
    import subprocess as _sp
    g = _sp.run(["git", "hash-object", "--stdin"], input=blob,
                capture_output=True)
    if g.stdout.decode().strip() != o["blob_sha"]:
        fail(errors, "%s: original bytes != pinned blob_sha" % unit)
        return None
    lines = blob.split(b"\n")
    if len(lines) != o["source_lines"]:
        fail(errors, "%s: source_lines %d != %d"
             % (unit, len(lines), o["source_lines"]))
        return None
    return blob


def str_shape(s):
    """Machine wire shape of one fed shell-DATA string.

    Same grammar the batteries' own ROW print uses: Constr tag + arity,
    int bytes list map, None for no object. Implemented here (not imported
    from a battery helper) so the checker never depends on the code it
    audits for its own measuring stick.
    """
    if s is None:
        return "none"
    s = str(s).strip()
    if s.startswith("Constr"):
        parts = s.split(None, 2)
        tag = parts[1] if len(parts) > 1 else "?"
        try:
            inner = s[s.index("[") + 1:s.rindex("]")]
        except ValueError:
            return "unknown"
        if not inner.strip():
            return "Constr:%s:0" % tag
        depth = 0
        n = 1
        for ch in inner:
            if ch == "[":
                depth += 1
            elif ch == "]":
                depth -= 1
            elif ch == "," and depth == 0:
                n += 1
        return "Constr:%s:%d" % (tag, n)
    if s.startswith("I "):
        return "int"
    if s.startswith("B #"):
        return "bytes"
    if s.startswith("Map"):
        return "map"
    if s.startswith("List"):
        return "list"
    return "unknown"


def split_top(s):
    """Split a shell-DATA string on top-level commas."""
    parts, depth, cur = [], 0, ""
    for ch in s:
        if ch == "[":
            depth += 1
        elif ch == "]":
            depth -= 1
        if ch == "," and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return parts


def norm_data(s):
    return re.sub(r"\s+", " ", str(s)).strip()


PURPOSE_ARITY = {"0": 1, "1": 2, "2": 1, "3": 2, "4": 1, "5": 2}


def fed_shapes_from_str(ctxstr, datumstr, redstr):
    """K1 for shell-DATA (old-style rows) batteries: extract the shapes
    actually fed to pluc from the row's ScriptContext string and prove the
    reported datum/redeemer metadata names the same objects.

    Returns (maybe_shape, inner_shape, red_shape, is_spending), or None
    when the context is not a recognizable ScriptContext, the redeemer
    field differs from the reported redeemer object, or a spending
    purpose's datum slot differs from the reported datum object.
    """
    try:
        t = norm_data(ctxstr)
        if not (t.startswith("(con data (") and t.endswith("))")):
            return None
        body = t[len("(con data ("):-2].strip()
        m = re.match(r"^Constr\s+(\d+)\s*\[(.*)\]$", body, re.S)
        if not m or m.group(1) != "0":
            return None
        fields = split_top(m.group(2))
        if len(fields) != 3:
            return None
        _info, ctx_red, purpose = fields
        if norm_data(ctx_red) != norm_data(redstr):
            return None
        red_shape = str_shape(redstr)
        pm = re.match(r"^Constr\s+(\d+)\s*\[(.*)\]$", norm_data(purpose),
                      re.S)
        if not pm:
            return None
        ptag, pfields = pm.group(1), split_top(pm.group(2))
        if ptag not in PURPOSE_ARITY or len(pfields) != PURPOSE_ARITY[ptag]:
            return None
        if ptag != "1":
            return ("none", "none", red_shape, False)
        maybe = norm_data(pfields[1])
        mm = re.match(r"^Constr\s+(\d+)\s*\[(.*)\]$", maybe, re.S)
        if not mm:
            return None
        if mm.group(1) == "0":
            if datumstr is None or norm_data(mm.group(2)) != norm_data(
                    datumstr):
                return None
            return (str_shape(maybe), str_shape(datumstr), red_shape, True)
        if mm.group(1) == "1" and not mm.group(2).strip():
            if datumstr is not None:
                return None
            return (str_shape(maybe), "none", red_shape, True)
        return None
    except Exception:
        return None


def fed_shapes_from_data(C, B, data):
    """K1 for Data-object (new-style cases) batteries: extract the shapes
    actually fed to pluc from the row's ScriptContext Data object.

    Returns (maybe_shape, inner_shape, red_shape, is_spending), or None
    when the object is not a recognizable ScriptContext. Fail-closed: a
    forged slot returns None, never a matching shape.
    """
    try:
        if data.__class__.__name__ != "Constr" or data.tag != 0:
            return None
        if len(data.fields) != 3:
            return None
        _info, redeemer, si = data.fields
        try:
            red_shape = B.wire_shape(redeemer)
        except Exception:
            return None
        if si.__class__.__name__ != "Constr":
            return None
        tag, n = si.tag, len(si.fields)
        tag_names = {0: "minting", 1: "spending", 2: "rewarding",
                     3: "certifying", 4: "voting", 5: "proposing"}
        counts = getattr(C, "PURPOSE_FIELD_COUNTS", None)
        if isinstance(counts, dict):
            want = None
            for _name, (t, k) in counts.items():
                if t == tag:
                    want = k
            if want is None or n != want:
                return None
        elif tag not in tag_names or n < 1:
            return None
        if tag != 1:
            return ("none", "none", red_shape, False)
        maybe = si.fields[1]
        if maybe.__class__.__name__ != "Constr":
            return None
        if maybe.tag == 0 and len(maybe.fields) == 1:
            try:
                inner = B.wire_shape(maybe.fields[0])
            except Exception:
                return None
            return (B.wire_shape(maybe), inner, red_shape, True)
        if maybe.tag == 1 and len(maybe.fields) == 0:
            return (B.wire_shape(maybe), "none", red_shape, True)
        return None
    except Exception:
        return None


def data_contains(data, obj):
    """Whether the Data object obj occurs anywhere inside the fed
    ScriptContext data (field, list item, or map key/value, recursively).

    Some honest rows report a datum that rides elsewhere in the context
    (e.g. an output inline datum under test) rather than the purpose
    slot; the K1 occurrence fallback accepts those while still refusing
    reported shapes fed nowhere at all.
    """
    try:
        if data == obj:
            return True
        cls = data.__class__.__name__
        if cls == "Constr":
            return any(data_contains(f, obj) for f in data.fields)
        if cls == "List":
            return any(data_contains(x, obj) for x in data.items)
        if cls == "Map":
            return any(data_contains(k, obj) or data_contains(v, obj)
                       for k, v in data.pairs)
        return False
    except Exception:
        return False


def run_pluc_str(pluc, uplc, arg):
    """Re-evaluate one fed shell-DATA context with the real pluc.

    Same verdict rule the old-style battery runners use (accept on exit 0
    with unit; reject on exit 6), lowercased to the ROW vocabulary.
    """
    import subprocess
    p = subprocess.run([pluc, "--timeout", "120", str(uplc), "--arg", arg],
                       capture_output=True, text=True, timeout=300)
    if p.returncode == 0 and "(con unit ())" in p.stdout:
        return "accept"
    if p.returncode == 6:
        return "reject"
    return "ERR%d" % p.returncode


def load_battery_cases(root, bdir, rel, errors, u):
    """Import a battery module WITHOUT running it (all batteries guard
    execution under `if __name__ == "__main__"`) and return (mod, cases).
    A battery that exposes no importable cases (e.g. a captured-transcript
    stub) fails here: there is nothing the checker could re-evaluate.

    New-style batteries expose `cases` (Data objects); old shell-DATA
    batteries expose `rows` with the fed (ctx, datum, redeemer) strings,
    which are normalized to the same 6-tuple so both styles face the same
    live rules.
    """
    cost_dir = os.path.join(root, "scripts/cost")
    if cost_dir not in sys.path:
        sys.path.insert(0, cost_dir)
    here = os.path.dirname(os.path.abspath(__file__))
    if here not in sys.path:
        sys.path.insert(0, here)
    try:
        import contexts as C
        import battery_lib_cardalog as B
    except ImportError as e:
        fail(errors, "%s: cannot import toolchain modules: %s" % (u, e))
        return None, None
    import importlib.util
    import io
    import contextlib
    bf = os.path.join(bdir, rel)
    name = "checker_battery_" + re.sub(r"[^A-Za-z0-9_]", "_", u)
    try:
        spec = importlib.util.spec_from_file_location(name, bf)
        mod = importlib.util.module_from_spec(spec)
        with contextlib.redirect_stdout(io.StringIO()):
            spec.loader.exec_module(mod)
    except Exception as e:
        fail(errors, "%s: battery import failed: %r" % (u, e))
        return None, None
    cases = getattr(mod, "cases", None)
    if not isinstance(cases, list) or not cases:
        rows_attr = getattr(mod, "rows", None)
        if isinstance(rows_attr, list) and rows_attr:
            cases = []
            for r in rows_attr:
                if not (isinstance(r, tuple) and len(r) == 5):
                    fail(errors, "%s: battery row %d malformed "
                         "(want 5-tuple)" % (u, len(cases) + 1))
                    return None, None
                name, o, a, fed, _cite = r
                if not (isinstance(fed, tuple) and len(fed) == 3):
                    fail(errors, "%s: battery row %d fed malformed"
                         % (u, len(cases) + 1))
                    return None, None
                cases.append((name, fed[0], fed[1], fed[2],
                              str(o).lower(), str(a).lower()))
        if not cases:
            fail(errors, "%s: battery exposes no importable cases "
                 "(transcript stub?)" % u)
            return None, None
    norm = []
    for i, case in enumerate(cases, 1):
        if not (isinstance(case, tuple) and len(case) in (6, 7)
                and case[4] in ("accept", "reject")
                and case[5] in ("accept", "reject")
                and (len(case) == 6 or isinstance(case[6], str))):
            fail(errors, "%s: battery case %d malformed" % (u, i))
            return None, None
        # A 7th element is the row's own oracle cite (documentation, also
        # recorded in the header's row cites); the live rules use the
        # leading 6-tuple.
        norm.append(case[:6])
    return (mod, norm), (C, B)


def live_verify_battery(errors, root, exe, bdir, u, r, rel, out, bres,
                        rows, t0, cache_dir=None):
    """K1/K3-live/K4b/K5: bind the battery to the real toolchain.

    - K1: every ROW datum=/redeemer= shape must match the object actually
      fed to pluc inside the row's ScriptContext (Maybe-level or inner
      level for datum; exact for redeemer), never just the declared object.
    - K3-live: disclosure b/d/disclosed/rows claims must equal the live
      BATTERY-RESULT.
    - K4b-live: disclosure-named disclosed rows must actually differ.
    - K5/K4b/K6: the checker recompiles the unit from source with the real
      cardalog CLI (both levels, same sidecar) and re-evaluates every fed
      context with the real pluc; verdicts must equal the reported artifact
      verdicts. A transcript stub or a weakened unit cannot survive this.
      Multi-form batteries (SIDECARS dict, rows tagged TAG-form) recompile
      one artifact per form and route rows by tag suffix.
    - K4b/K6: the battery must have produced fresh artifacts during its own
      subprocess run (freshness vs the run start): proof the real CLI ran
      (per ART-<form> dir for multi-form batteries).
    """
    loaded = load_battery_cases(root, bdir, rel, errors, u)
    if loaded[0] is None:
        return
    (mod, cases), (C, B) = loaded
    if len(cases) != len(rows):
        fail(errors, "%s: importable cases=%d != reported rows=%d"
             % (u, len(cases), len(rows)))
        return
    for i, (case, row) in enumerate(zip(cases, rows), 1):
        name, data, datum_obj, red_obj, orig, art = case
        if row["orig"] != orig or row["art"] != art:
            fail(errors, "%s row %d: reported %s/%s != battery cases %s/%s"
                 % (u, i, row["orig"], row["art"], orig, art))
        if isinstance(data, str):
            fed = fed_shapes_from_str(data, datum_obj, red_obj)
        else:
            fed = fed_shapes_from_data(C, B, data)
        if fed is None:
            fail(errors, "%s row %d: fed context is not a recognizable "
                 "ScriptContext (forged datum slot?)" % (u, i))
            continue
        maybe_shape, inner_shape, red_shape, is_spending = fed
        if red_shape != row["redeemer"]:
            fail(errors, "%s row %d: fed redeemer %s != reported redeemer %s"
                 % (u, i, red_shape, row["redeemer"]))
        if is_spending and row["datum"] not in (maybe_shape, inner_shape):
            # Occurrence fallback (Data batteries only): a filled purpose
            # slot contradicting the report is forgery, full stop. An
            # EMPTY slot (Nothing) leaves room for a context-riding datum
            # (e.g. the output inline datum under test): accept the row
            # only if the reported object occurs in the fed context.
            if (isinstance(data, str) or maybe_shape != "Constr:1:0"
                    or not data_contains(data, datum_obj)):
                fail(errors, "%s row %d: fed datum %s/%s != reported "
                     "datum %s" % (u, i, maybe_shape, inner_shape,
                                   row["datum"]))
    check_k8_live(errors, u, r, cases, rows, bdir, rel, cache_dir)
    check_disclosure_counts(errors, u, r, bres["b"], bres["d"],
                            bres["disclosed"], bres["rows"])
    for n in named_disclosed_rows(r.get("disclosure")):
        if not (1 <= n <= len(rows)):
            fail(errors, "%s: disclosure names row %d beyond %d rows"
                 % (u, n, len(rows)))
        elif rows[n - 1]["orig"] == rows[n - 1]["art"]:
            fail(errors, "%s: disclosure names row %d as disclosed but it "
                 "agrees (%s)" % (u, n, rows[n - 1]["orig"]))
    corp_unit = os.path.join(root,
                             "examples/corpus-idiomatic/cardano-2026-08-29",
                             u, u + ".clog")
    src = getattr(mod, "SRC", None) or corp_unit
    if not (isinstance(src, str) and os.path.isfile(src)):
        fail(errors, "%s: battery SRC missing: %r" % (u, src))
        return
    if os.path.commonpath([os.path.abspath(src),
                           os.path.abspath(root)]) != os.path.abspath(root):
        fail(errors, "%s: battery SRC escapes root: %s" % (u, src))
        return
    extra = []
    sid = getattr(mod, "SIDECAR", None)
    sidecars = getattr(mod, "SIDECARS", None)
    sc = r.get("sidecar") or {}
    if isinstance(sidecars, dict) and len(sidecars) > 0:
        # Per-form deployment (e.g. CU-111): the battery compiles one
        # artifact per SIDECARS form and prints rows tagged TAG-form.
        # The ledger carries no single sidecar for such units.
        if isinstance(sid, str) \
                or (isinstance(sc, dict) and sc.get("file")):
            fail(errors, "%s: SIDECARS with single sidecar set" % u)
            return
        tag_prefix = getattr(mod, "TAG", None)
        if not isinstance(tag_prefix, str) or not tag_prefix:
            fail(errors, "%s: SIDECARS without battery TAG" % u)
            return
        for form, scfile in sidecars.items():
            if not isinstance(scfile, str) or not os.path.isfile(scfile):
                fail(errors, "%s: SIDECARS %r missing: %r"
                     % (u, form, scfile))
                return
            if os.path.commonpath([os.path.abspath(scfile),
                                   os.path.abspath(root)]) \
                    != os.path.abspath(root):
                fail(errors, "%s: SIDECARS %r escapes root" % (u, form))
                return
        import shutil
        tmpd = tempfile.mkdtemp(prefix="checker-reverify-")
        try:
            farts = {}
            for form, scfile in sidecars.items():
                try:
                    arts = B.compile_levels(exe, src,
                                            os.path.join(tmpd, form),
                                            u, u + "-checker", root,
                                            extra=("--params",
                                                   os.path.abspath(scfile)))
                except Exception as e:
                    fail(errors, "%s: checker recompile failed for "
                         "form %r: %r" % (u, form, e))
                    return
                for lvl in ("dflt", "o1"):
                    if not arts.get(lvl):
                        fail(errors, "%s: checker recompile produced no %s "
                             "artifact for form %r" % (u, lvl, form))
                        return
                farts[form] = arts
            for i, (case, row) in enumerate(zip(cases, rows), 1):
                rtag = row.get("tag", "")
                if not rtag.startswith(tag_prefix + "-"):
                    fail(errors, "%s row %d: tag %r is not TAG-form"
                         % (u, i, rtag))
                    continue
                form = rtag[len(tag_prefix) + 1:]
                if form not in farts:
                    fail(errors, "%s row %d: tag %r routes to unknown "
                         "form" % (u, i, rtag))
                    continue
                data, art = case[1], case[5]
                for lvl in ("dflt", "o1"):
                    try:
                        if isinstance(data, str):
                            got = run_pluc_str(B.PLUC, farts[form][lvl], data)
                        else:
                            got = B.run(farts[form][lvl], data)
                    except Exception as e:
                        fail(errors, "%s row %d: checker evaluation failed: "
                             "%r" % (u, i, e))
                        continue
                    if got != row["art"]:
                        fail(errors, "%s row %d: checker-evaluated %s=%s != "
                             "artifact %s" % (u, i, lvl, got, row["art"]))
        finally:
            shutil.rmtree(tmpd, ignore_errors=True)
        art_base = getattr(mod, "ART", None)
        unit_name = getattr(mod, "UNIT", None) \
            or getattr(mod, "UNIT_NAME", None) or u
        if not isinstance(art_base, str):
            fail(errors, "%s: battery exposes no ART dir" % u)
            return
        if os.path.commonpath([os.path.abspath(art_base),
                               os.path.abspath(root)]) \
                != os.path.abspath(root):
            fail(errors, "%s: battery ART escapes root" % u)
            return
        for form in sidecars:
            for lvl in ("dflt", "o1"):
                af = os.path.join(art_base + "-" + form,
                                  "%s.%s.uplc" % (unit_name, lvl))
                if not os.path.isfile(af):
                    fail(errors, "%s: battery produced no %s artifact for "
                         "form %r (transcript stub?)" % (u, lvl, form))
                elif os.path.getmtime(af) < t0 - 5:
                    fail(errors, "%s: battery %s artifact for form %r is "
                         "stale (predates this run)" % (u, lvl, form))
        return
    if isinstance(sc, dict) and sc.get("file"):
        # Same file, any spelling: the battery computes an absolute path
        # from its own location while the ledger records a repo-relative
        # one (and --root itself may be relative). Compare absolutized.
        want = os.path.abspath(os.path.join(bdir, sc["file"]))
        if not isinstance(sid, str) or os.path.abspath(sid) != want:
            fail(errors, "%s: battery SIDECAR %r != ledger sidecar %r"
                 % (u, sid, want))
            return
        extra = ["--params", want]
    elif isinstance(sid, str):
        if not os.path.isfile(sid):
            fail(errors, "%s: battery SIDECAR missing: %s" % (u, sid))
            return
        extra = ["--params", sid]
    import shutil
    tmpd = tempfile.mkdtemp(prefix="checker-reverify-")
    try:
        arts = B.compile_levels(exe, src, tmpd, u, u + "-checker", root,
                                extra=tuple(extra))
    except Exception as e:
        shutil.rmtree(tmpd, ignore_errors=True)
        fail(errors, "%s: checker recompile failed: %r" % (u, e))
        return
    try:
        for lvl in ("dflt", "o1"):
            if not arts.get(lvl):
                fail(errors, "%s: checker recompile produced no %s artifact"
                     % (u, lvl))
                return
        for i, (case, row) in enumerate(zip(cases, rows), 1):
            data, art = case[1], case[5]
            for lvl in ("dflt", "o1"):
                try:
                    if isinstance(data, str):
                        got = run_pluc_str(B.PLUC, arts[lvl], data)
                    else:
                        got = B.run(arts[lvl], data)
                except Exception as e:
                    fail(errors, "%s row %d: checker evaluation failed: %r"
                         % (u, i, e))
                    continue
                if got != row["art"]:
                    fail(errors, "%s row %d: checker-evaluated %s=%s != "
                         "artifact %s" % (u, i, lvl, got, row["art"]))
    finally:
        shutil.rmtree(tmpd, ignore_errors=True)
    art_base = getattr(mod, "ART", None)
    unit_name = getattr(mod, "UNIT", None) \
        or getattr(mod, "UNIT_NAME", None) or u
    if not isinstance(art_base, str):
        fail(errors, "%s: battery exposes no ART dir" % u)
        return
    if os.path.commonpath([os.path.abspath(art_base),
                           os.path.abspath(root)]) != os.path.abspath(root):
        fail(errors, "%s: battery ART escapes root" % u)
        return
    for lvl in ("dflt", "o1"):
        af = os.path.join(art_base, "%s.%s.uplc" % (unit_name, lvl))
        if not os.path.isfile(af):
            fail(errors, "%s: battery produced no %s artifact "
                 "(transcript stub?)" % (u, lvl))
        elif os.path.getmtime(af) < t0 - 5:
            fail(errors, "%s: battery %s artifact is stale "
                 "(predates this run)" % (u, lvl))


def live_reverify(root, ctx, errors, args):
    exe = os.path.join(root, "_build/install/default/bin/cardalog")
    if not os.path.isfile(exe):
        fail(errors, "cardalog exe missing: build first")
        return
    # K7b: refuse without the sha-verified originals cache. A silent
    # network fetch proves nothing about the pinned bytes.
    if not args.orig_dir or not os.path.isdir(args.orig_dir):
        fail(errors, "live reverify refuses without the sha-verified "
             "originals cache (set CARDALOG_ORIG_DIR to the r29 orig-cache "
             "dir; no network fetch)")
        return
    corp = os.path.join(root, "examples/corpus-idiomatic/cardano-2026-08-29")
    bdir = os.path.join(root, "test/cardalog/corpus_batteries")
    pdir = os.path.join(root, "test/cardalog/corpus_capability_probes")
    only = set(args.only.split(",")) if args.only else None
    for r in ctx["ledger"]:
        u = r["unit"]
        if only and u not in only:
            continue
        o = r["original"]
        bat = r.get("battery")
        if bat is not None:
            bf = os.path.join(bdir, bat["file"])
            hdr = battery_header(bf)
            if hdr is None:
                fail(errors, "%s: battery unreadable" % u)
                continue
            dw = (hdr["wires"].get("DATUM") or {}).get("shape", "")
            rw = (hdr["wires"].get("REDEEMER") or {}).get("shape", "")
            for tag, shape in (("DATUM", dw), ("REDEEMER", rw)):
                if shape and (not split_alternatives(shape) or any(
                        parse_shape_alt(a) is None
                        for a in split_alternatives(shape))):
                    fail(errors, "%s: WIRE-%s not in strict grammar: %r"
                         % (u, tag, shape))
            out = run_battery(root, bdir, bat["file"], args.battery_timeout,
                              errors, u)
            if out is None:
                continue
            bres, rows = check_battery_output(errors, u, (dw, []), (rw, []),
                                              out[0], out[1], r)
            if bres is None:
                continue
            result = bres
            live_verify_battery(errors, root, exe, bdir, u, r, bat["file"],
                                out, bres, rows, out[2], args.orig_dir)
            if r["class"] == "RECORDED-GAP":
                # Rule 10: REJECT-ALL rejects everything. ACCEPT-MORE
                # shows at least one artifact accept where the original
                # rejects (honored accepts are agreement, not gap, and
                # are allowed there). A REJECT-ALL gapdemo demonstrates
                # the gap either with a rejected original-shaped accept
                # row, or -- when the accept coupling is unbuildable with
                # locked helpers -- with the compiler's own CLG-17(b)
                # no-entry-clause certification at both levels (plus the
                # cited unhonored accept shape in the disclosure).
                code = (r.get("refusal") or {}).get("code")
                n_ora = n_ara = n_ra = 0
                warn_levels = 0
                for line in out[0].splitlines():
                    if "CLG-17(b)" in line and "no entry clauses" in line:
                        if line.startswith("compile dflt"):
                            warn_levels |= 1
                        elif line.startswith("compile o1"):
                            warn_levels |= 2
                    m = ROW_RE.match(line)
                    if not m:
                        continue
                    if m.group(4) == "accept":
                        n_ora += 1
                    if m.group(5) == "reject":
                        n_ara += 1
                    if m.group(4) == "reject" and m.group(5) == "accept":
                        n_ra += 1
                    if code == "REJECT-ALL" and m.group(4) == "accept" \
                            and m.group(5) == "accept":
                        fail(errors, "%s: REJECT-ALL gapdemo honors an "
                             "original accept" % u)
                        break
                else:
                    if code == "REJECT-ALL" and n_ara != result["rows"]:
                        fail(errors, "%s: REJECT-ALL gapdemo must reject all "
                             "rows" % u)
                    elif code == "REJECT-ALL" and n_ora == 0 \
                            and warn_levels != 3:
                        fail(errors, "%s: REJECT-ALL gapdemo shows no "
                             "rejected original accept and no CLG-17(b) "
                             "certification at both levels" % u)
                    if code == "ACCEPT-MORE" and n_ra == 0:
                        fail(errors, "%s: ACCEPT-MORE gapdemo shows no "
                             "artifact-accept/original-reject row" % u)
        else:
            ref = r.get("refusal") or {}
            code, route = ref.get("code"), ref.get("route")
            clog = os.path.join(corp, u, u + ".clog")
            if code == "REJECT-ALL":
                fail(errors, "%s: REJECT-ALL without battery (static)"
                     % u)
                continue
            if route == "check":
                rc, got = clog_run(exe, ["check", clog], 300, root)
                if rc == 0 or got != code:
                    fail(errors, "%s: check rc=%d code=%s want %s"
                         % (u, rc, got, code))
            elif route == "compile":
                rc, got = clog_run(exe, ["check", clog], 300, root)
                if rc != 0:
                    fail(errors, "%s: check refuses but route=compile" % u)
                for flag in ([], ["-O", "1"]):
                    rc, got = clog_run(exe, ["compile", clog] + flag, 300,
                                       root)
                    if rc == 0 or got != code:
                        fail(errors, "%s: compile%s rc=%d code=%s want %s"
                             % (u, flag, rc, got, code))
        # Rule 11: original bytes verify; cites land on real lines.
        # K5: the fetched bytes are verified against BOTH the source sha256
        # and the git blob sha (binary identity), plus the line count.
        blob = fetch_original_bytes(u, o, args.orig_dir, errors)
        if blob is not None and bat is not None:
            hdr = battery_header(os.path.join(bdir, bat["file"]))
            base = os.path.basename(o["path"])
            for c in hdr["cites"]:
                if os.path.basename(c["file"]) != base \
                        and c["file"] != base:
                    # cites may name build-adjacent files (lib/ak,
                    # offchain); only original-rooted cites are
                    # range-checked against the fetched bytes.
                    continue
                if not (1 <= c["start"] <= c["end"] <= o["source_lines"]):
                    fail(errors, "%s: cite out of range" % u)
            # K2 (live): cites must witness substance against the ORIGINAL.
            check_cite_content(errors, u, base,
                               os.path.join(bdir, bat["file"]),
                               blob.decode("utf-8", "replace").splitlines())
    # Rule 12: every capability probe still refuses as recorded.
    for tag, pr in sorted(ctx["probes"].items()):
        if only and tag not in only:
            continue
        pf = os.path.join(pdir, pr.get("file", ""))
        rc, got = clog_run(exe, ["check", pf], 120, root)
        if rc != pr.get("check_rc", 1):
            fail(errors, "probe %s: check rc=%d want %s"
                 % (tag, rc, pr.get("check_rc")))
        elif rc != 0 and pr.get("check_code") \
                and got != pr["check_code"]:
            fail(errors, "probe %s: check code %s want %s"
                 % (tag, got, pr.get("check_code")))
        for flag, krc, kcode in (([], "compile_rc", "compile_code"),
                                 (["-O", "1"], "compile_rc_o1",
                                  "compile_code_o1")):
            rc, got = clog_run(exe, ["compile", pf] + flag, 120, root)
            want_rc = pr.get(krc, pr.get("compile_rc", 1))
            want_code = pr.get(kcode, pr.get("compile_code"))
            if rc != want_rc:
                fail(errors, "probe %s: compile%s rc=%d want %s"
                     % (tag, flag, rc, want_rc))
            elif rc != 0 and want_code and got != want_code:
                fail(errors, "probe %s: compile%s code %s want %s"
                     % (tag, flag, got, want_code))


GENERATED_PATH = "test/cardalog/corpus_ledger_r29.release-notes.md"


def regen_text(ctx):
    led = ctx["ledger"]
    n = len(led)
    by = {c: [r for r in led if r["class"] == c] for c in CLASSES}
    acc = sum(int(r["accepts_matched"].split("/")[0]) for r in led)
    acc_t = sum(int(r["accepts_matched"].split("/")[1]) for r in led)
    rej = sum(int(r["rejects_matched"].split("/")[0]) for r in led)
    rej_t = sum(int(r["rejects_matched"].split("/")[1]) for r in led)
    rows = sum(r["rows_tested"] for r in led)
    lines = ["# CardaLog corpus ledger r29 (ADDENDUM 16) — generated",
             "",
             "<!-- GENERATED by check_cardalog_corpus_records.py --regen; "
             "do not hand-edit. -->",
             "",
             "## Tallies",
             "",
             "| class | units | rows | accepts | rejects |",
             "| --- | ---: | ---: | --- | --- |"]
    for c in CLASSES:
        rs = by[c]
        ra = sum(int(r["accepts_matched"].split("/")[0]) for r in rs)
        ra_t = sum(int(r["accepts_matched"].split("/")[1]) for r in rs)
        rd = sum(int(r["rejects_matched"].split("/")[0]) for r in rs)
        rd_t = sum(int(r["rejects_matched"].split("/")[1]) for r in rs)
        rr = sum(r["rows_tested"] for r in rs)
        lines.append("| %s | %d | %d | %d/%d | %d/%d |"
                     % (c, len(rs), rr, ra, ra_t, rd, rd_t))
    lines += ["| total | %d | %d | %d/%d | %d/%d |" % (n, rows, acc, acc_t,
                                                      rej, rej_t),
              "",
              "## RELEASE-NOTES table",
              "",
              "| unit | class | rows | accepts | rejects | probes |",
              "| --- | --- | ---: | --- | --- | --- |"]
    for r in sorted(led, key=lambda r: r["unit"]):
        lines.append("| %s | %s | %d | %s | %s | %s |"
                     % (r["unit"], r["class"], r["rows_tested"],
                        r["accepts_matched"], r["rejects_matched"],
                        ",".join(r.get("probes") or [])))
    lines += ["",
              "Measure: approved pluc "
              "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc "
              "default and -O1; every row dflt/-O1 agree.",
              ""]
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=None)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--reverify", action="store_true")
    ap.add_argument("--regen", action="store_true")
    ap.add_argument("--orig-dir", default=None)
    ap.add_argument("--only", default="")
    ap.add_argument("--battery-timeout", type=int, default=600)
    a = ap.parse_args()
    here = os.path.dirname(os.path.abspath(__file__))
    # scripts/test/family -> root
    root = a.root or os.path.dirname(os.path.dirname(os.path.dirname(here)))
    if a.orig_dir is None:
        a.orig_dir = os.environ.get("CARDALOG_ORIG_DIR", "")
    errors = []
    if a.regen:
        ctx = static_check(root, errors)
        if ctx is None:
            print("FAIL: static errors block regen")
            for e in errors:
                print("FAIL", e)
            return 2
        if errors:
            print("FAIL: static errors block regen")
            for e in errors:
                print("FAIL", e)
            return 1
        with open(os.path.join(root, GENERATED_PATH), "w") as f:
            f.write(regen_text(ctx))
        print("wrote %s" % GENERATED_PATH)
        return 0
    ctx = static_check(root, errors)
    if a.check or not (a.reverify or a.regen):
        if ctx is not None:
            gen = os.path.join(root, GENERATED_PATH)
            try:
                if open(gen).read() != regen_text(ctx):
                    fail(errors, "generated %s stale (run --regen)"
                         % GENERATED_PATH)
            except FileNotFoundError:
                fail(errors, "generated %s missing (run --regen)"
                     % GENERATED_PATH)
    if (a.reverify or not (a.check or a.regen)) and ctx is not None:
        live_reverify(root, ctx, errors, a)
    for e in errors:
        print("FAIL", e)
    if errors:
        print("FAIL: %d errors" % len(errors))
        return 1
    print("OK cardalog corpus records: %d units" % len(ctx["ledger"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())



