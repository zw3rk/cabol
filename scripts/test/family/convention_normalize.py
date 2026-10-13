#!/usr/bin/env python3
"""H-3 convention normalization: census, plan and (guarded) apply (gap-closure 2026-10-03, RC 2026-10-13).

Censuses the reviewer-flagged convention drift classes across the campaign
records (GAP-ANALYSIS-2026-10-02 section 6): lane-id header/coverage
mismatches (zero-padding + form drift: pilot-/wN-/wave-), purpose-token
separator drift (+ vs /), authoring-date vs revise-date header drift, and
catalogue-map.jsonl staleness for the rows dispositions.jsonl supersedes.

Default mode is a dry run: it prints the census and the full plan (every
header rewrite, every ledger digest update, every provenance note, every
catalogue-map change) and writes nothing. It also checks, on temporary copies,
that each rewritten artifact gives the same route result as before (needs the
route binaries; skipped with a note when they are missing).

`--apply --yes` performs, as one scripted change:
  1. the header rewrites: `lane:` zero-padding to the ledger form and the
     `purpose:` separators of the leading token list `+` -> `/` (descriptive text
     after the list is never touched). The header is the leading provenance
     comment of the artifact (PasCard: the whole leading `(* ... *)` comment;
     other languages: the leading comment/blank run), not a line window; an
     ambiguous header is reported and skipped. Artifact bytes change in those
     header lines only;
  2. the `artifact_sha256` update in coverage.jsonl for exactly the touched
     artifacts (the new pin is the sha256 of the rewritten bytes; only that
     value changes, untouched rows stay byte-identical; atomic write);
  3. a `## RC H-3 provenance` bullet in each touched unit's VERIFICATION.md;
  4. the three stale catalogue-map.jsonl rows (CC-0165/0181/0237): `wave` is set
     to the dispositions.jsonl value when dispositions carries one; a row
     without a dispositions wave (CC-0237) is reported and left alone.
Safety: ledger artifact paths must be normalized relative paths under
examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/ without symlinks; a missing,
unreadable or non-UTF-8 artifact is an operational error (exit 2, nothing written,
also in the dry run). The whole batch (artifacts, ledger, catalogue, notes) is staged
through exclusive temp files and installed all-or-nothing; the route (full exit,
stdout and stderr, untruncated; Cardalog source_bytes/source_fingerprint excluded) is
compared before and after, and any change or failure restores every file. A second
apply changes nothing.

The date class (header `date:` older than the first `revision` date) is only
censused: no source states a rewrite rule (see the RC H-3 report).

Usage:
  python3 scripts/test/family/convention_normalize.py                 # census + plan
  python3 scripts/test/family/convention_normalize.py --apply --yes
  Options: --root DIR  --bindir DIR (relative to the caller)  --date YYYY-MM-DD
"""

import argparse
import collections
import datetime
import hashlib
import json
import os
import re
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import verification_rebaseline as vr  # noqa: E402  (route runner, provenance section writer)

REPO = Path(__file__).resolve().parents[3]
LEDGERS_REL = "corpus-idiomatic/cardano-2026-08-29"
PROV_HEADING = "## RC H-3 provenance"

KV_RE = re.compile(r"^\s*(?:\(\*+|[*'/%]+)?\s*([a-z][a-z0-9-]*)\s*:\s*(.+?)\s*$")
KEYS = ("unit-id", "corpus-row", "purpose", "date", "lane", "reviewer")

# catalogue-map rows dispositions.jsonl superseded (GAP §6; verified T-25/T-27).
STALE_CC = {"CC-0165", "CC-0181", "CC-0237"}


LINE_COMMENT = {"cabol": "*", "adabasic": "'", "karda": "/", "cardalog": "%"}
PURPOSE_WORDS = ("spending", "minting", "rewarding", "certifying", "voting", "proposing",
                 "staking", "withdrawal", "withdrawing")
_PW = "(?:" + "|".join(PURPOSE_WORDS) + ")"
PURPOSE_LIST_RE = re.compile(rf"{_PW}(?:[+/]{_PW})*(?=\s|$)")


def _kv_lines(lines, lang):
    """One item per line of the leading comment: a `(key, value, line_index0, span)` tuple
    for a `key: value` line, else "blank" (empty or a bare comment marker) or "text".

    The leading comment is PasCard's `(* ... *)` (through its closing delimiter, which
    may share the last line) or, for the other languages, the leading run of
    comment/blank lines. Returns (items, problem).
    """
    def item(j, content):
        m = KV_RE.match(content)
        if m:
            return (m.group(1), m.group(2), j, m.span(2))
        return "blank" if re.fullmatch(r"\s*(?:\(\*+|[*'/%]+)?\s*", content) else "text"

    items = []
    if lang == "pascard":
        i = 0
        while i < len(lines) and not lines[i].strip():
            i += 1
        if i >= len(lines) or not lines[i].lstrip().startswith("(*"):
            return [], None  # no leading comment: no header to normalize
        for j in range(i, len(lines)):
            start = lines[j].index("(*") + 2 if j == i else 0
            k = lines[j].find("*)", start)
            items.append(item(j, lines[j] if k < 0 else lines[j][:k]))
            if k >= 0:
                return items, None
        return [], "leading (* comment is not terminated"
    prefix = LINE_COMMENT[lang]
    for j, line in enumerate(lines):
        if not line.strip():
            items.append("blank")
            continue
        if not line.lstrip().startswith(prefix):
            break
        items.append(item(j, line))
    return items, None


def find_header(lines, lang):
    """Locate the provenance metadata fields and return (fields, problem).

    `lines` are line contents without line endings. fields is
    [(key, value, line_index0, (start, end))] for the keys in KEYS, (start, end) being
    the span of the value inside its line. The metadata is
      - the key block: from the `unit-id:` line of the leading comment through the
        `reviewer:` line (or up to the first blank line when there is none). Lines
        in between that are not `key: value` (a wrapped `source-sha256` or `purpose`
        value) are continuations and do not end the block; a blank line does;
      - optionally a repeated trailer stanza later in the same leading comment: a run
        of consecutive `date:`/`lane:`/`reviewer:` lines ending in `reviewer:` (the
        CU-162 shape). Its fields are returned too and must carry the same values as
        the primary ones, so a rewrite treats them consistently; differing values are
        an ambiguity problem. Explanatory paragraphs that merely contain `purpose:` or
        `lane:` are neither.
    No line-count window is used and nothing after the leading comment is looked at.
    problem is a string for a missing or ambiguous block (then fields is []); a file
    without any leading comment has no header and no problem.
    """
    items, problem = _kv_lines(lines, lang)
    if problem or not items:
        return [], problem
    starts = [n for n, it in enumerate(items) if isinstance(it, tuple) and it[0] == "unit-id"]
    if len(starts) != 1:
        return [], (f"{len(starts)} 'unit-id:' lines in the leading comment" if starts
                    else "no provenance key block (no 'unit-id:' line) in the leading comment")
    block, n = [], starts[0]
    while n < len(items) and items[n] != "blank":
        if isinstance(items[n], tuple):
            block.append(items[n])
            if items[n][0] == "reviewer":
                n += 1
                break
        n += 1
    run = []
    for it in items[n:] + ["blank"]:
        if isinstance(it, tuple) and it[0] in ("date", "lane", "reviewer"):
            run.append(it)
            continue
        if run and run[-1][0] == "reviewer" and len(run) > 1:
            block += run  # repeated trailer stanza
        run = []
    fields = [f for f in block if f[0] in KEYS]
    for key in ("lane", "purpose"):
        vals = {f[1] for f in fields if f[0] == key}
        if len(vals) > 1:
            return [], f"ambiguous header: differing '{key}:' fields in the key block / trailer stanza"
    return fields, None


def normalize_purpose(value):
    """Normalize the separators of the leading purpose-token list; None if nothing to do.

    `minting+spending (note)` -> `minting/spending (note)`. Descriptive text after
    the token list is never touched; a value that does not start with a token list
    is left alone.
    """
    m = PURPOSE_LIST_RE.match(value)
    if not m or "+" not in m.group(0):
        return None
    return m.group(0).replace("+", "/") + value[m.end():]


def lane_forms_match(header_lane, ledger_lane):
    """Do two lane ids agree modulo the recorded convention drift?"""
    h, l = header_lane.strip(), ledger_lane.strip()
    if h == l:
        return True
    hz = re.sub(r"cu-0*(\d+)", lambda m: f"cu-{int(m.group(1)):03d}", h)
    lz = re.sub(r"cu-0*(\d+)", lambda m: f"cu-{int(m.group(1)):03d}", l)
    if hz == lz:
        return True  # zero-padding only
    return False


# ------------------------------------------------------------ rewrites ----

def rewrite_header(text, lang, ledger_lane):
    """Return (new_text, changes, problem, left_alone) for one artifact.

    changes is a list of (field, old, new): `lane` (zero-padding only, to the
    ledger form) and `purpose` (separators of the leading token list, `+` -> `/`).
    Only the value span inside the header line is replaced; every other byte, line
    endings included, is kept. `problem` is an ambiguous-header message (no change
    is made then); `left_alone` lists purpose values with a `+` outside a token list.
    """
    lines = text.splitlines(keepends=True)
    bare = [l.rstrip("\r\n") for l in lines]
    fields, problem = find_header(bare, lang)
    if problem:
        return text, [], problem, []
    changes, left = [], []
    for key, val, i, (a, b) in fields:
        new = None
        if key == "lane" and ledger_lane and val != ledger_lane and lane_forms_match(val, ledger_lane):
            new = ledger_lane
        elif key == "purpose":
            new = normalize_purpose(val)
            if "+" in (new if new is not None else val):
                left.append(new if new is not None else val)  # '+' outside the token list
        if new is not None:
            lines[i] = bare[i][:a] + new + bare[i][b:] + lines[i][len(bare[i]):]
            changes.append((key, val, new))
    return "".join(lines), changes, None, left


def sha256_bytes(b):
    return hashlib.sha256(b).hexdigest()


def update_ledger_text(text, updates):
    """Replace artifact_sha256 for {artifact: (old_sha, new_sha)}; nothing else changes."""
    lines = text.splitlines(keepends=True)
    seen = set()
    for n, line in enumerate(lines):
        if not line.strip():
            continue
        row = json.loads(line)
        if row["artifact"] not in updates:
            continue
        old, new = updates[row["artifact"]]
        if row["artifact_sha256"] != old:
            raise ValueError(f"ledger pin for {row['artifact']} is not the expected digest")
        needle = f'"artifact_sha256": "{old}"'
        if line.count(needle) != 1:
            raise ValueError(f"cannot locate the digest in the ledger line of {row['artifact']}")
        lines[n] = line.replace(needle, f'"artifact_sha256": "{new}"')
        row["artifact_sha256"] = new
        if json.loads(lines[n]) != row:
            raise ValueError(f"ledger line of {row['artifact']} changed beyond the digest")
        seen.add(row["artifact"])
    missing = set(updates) - seen
    if missing:
        raise ValueError(f"no ledger row for {sorted(missing)}")
    return "".join(lines)


def plan_catalogue(map_text, disp_text):
    """Plan the stale catalogue-map rows: [(cc, old_wave, new_wave or None)].

    new_wave is the dispositions.jsonl wave; None when dispositions carries no
    (different) wave, in which case the row is reported and left alone.
    """
    disp = {}
    for l in disp_text.splitlines():
        if l.strip():
            d = json.loads(l)
            disp[str(d.get("contract_id"))] = d
    out = []
    for l in map_text.splitlines():
        if not l.strip():
            continue
        c = json.loads(l)
        cc = str(c.get("contract_id"))
        if cc in STALE_CC:
            dw = disp.get(cc, {}).get("wave")
            out.append((cc, c.get("wave"), dw if dw and dw != c.get("wave") else None))
    return out


def update_catalogue_text(map_text, changes):
    """Apply {cc: (old_wave, new_wave)} to the `wave` value of those rows only."""
    lines = map_text.splitlines(keepends=True)
    done = set()
    for n, line in enumerate(lines):
        if not line.strip():
            continue
        c = json.loads(line)
        cc = str(c.get("contract_id"))
        if cc not in changes:
            continue
        old, new = changes[cc]
        needle = f'"wave": "{old}"'
        if c.get("wave") != old or line.count(needle) != 1:
            raise ValueError(f"cannot locate wave of {cc} in catalogue-map.jsonl")
        lines[n] = line.replace(needle, f'"wave": "{new}"')
        c["wave"] = new
        if json.loads(lines[n]) != c:
            raise ValueError(f"catalogue-map row {cc} changed beyond wave")
        done.add(cc)
    if done != set(changes):
        raise ValueError(f"catalogue-map rows missing: {sorted(set(changes) - done)}")
    return "".join(lines)


def provenance_bullet(date, entries):
    """One dated bullet for a unit. entries: [(artifact basename, [(field, old, new)])]."""
    parts = []
    for name, changes in entries:
        parts.append(f"{name}: " + ", ".join(f"{f} `{o}` -> `{n}`" for f, o, n in changes))
    return (f"- {date} (lane RC, residual-closure RC H-3): artifact header convention rewrite "
            f"({'; '.join(parts)}); coverage.jsonl artifact_sha256 updated for the touched "
            f"artifact{'s' if len(entries) > 1 else ''}; route result (exit, diagnostic) checked "
            f"unchanged; only the named header lines changed "
            f"(scripts/test/family/convention_normalize.py).\n")


def load_artifacts(root, coverage):
    """Read every ledger-listed artifact. Returns ({art: text}, [input error messages]).

    Missing, unreadable, invalid-UTF-8 and badly named artifacts are input errors.
    """
    texts, errors = {}, []
    for art in sorted(coverage):
        try:
            path = vr.check_artifact_path(root, art)
            if not path.is_file():
                raise vr.InputError(f"missing artifact {art}")
            texts[art] = vr.read_text_exact(path)
        except vr.InputError as e:
            errors.append(str(e))
    return texts, errors


def build_plan(coverage, texts):
    """Plan the header rewrites. Returns (plan [dict], problems [(art, msg)], left [(art, value)])."""
    plan, problems, left = [], [], []
    for art, rec in sorted(coverage.items()):
        text = texts.get(art)
        if text is None:
            continue
        new, changes, problem, lf = rewrite_header(text, rec["language"], rec.get("lane", ""))
        if problem:
            problems.append((art, problem))
        left += [(art, v) for v in lf]
        if changes:
            plan.append({"artifact": art, "language": rec["language"], "old": text.encode("utf-8"),
                         "new": new.encode("utf-8"), "changes": changes,
                         "old_sha": rec["artifact_sha256"]})
    return plan, problems, left


def route_signature(route, lang, rel):
    """Full route evidence (exit, stdout, stderr), never truncated.

    A header rewrite necessarily changes a Cardalog manifest's source_bytes and
    source_fingerprint; those two fields are dropped, every other field is compared.
    """
    code, so, se = route(lang, rel)
    try:
        m = json.loads(so)
        if isinstance(m, dict) and "source_fingerprint" in m:
            m.pop("source_bytes", None)
            m.pop("source_fingerprint", None)
            so = json.dumps(m, sort_keys=True)
    except ValueError:
        pass
    return code, vr.ABS_PREFIX.sub("", so), vr.ABS_PREFIX.sub("", se)


def preflight_route(route_real, route_tmp_factory, plan):
    """Route result before vs after on temporary copies: [(rel, before, after)] that differ."""
    bad = []
    with tempfile.TemporaryDirectory() as td:
        route_tmp = route_tmp_factory(Path(td))
        for p in plan:
            rel = p["artifact"]
            before = route_signature(route_real, p["language"], rel)
            dst = vr.check_artifact_path(td, rel)  # rel was validated; stays inside td
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_bytes(p["new"])
            after = route_signature(route_tmp, p["language"], rel)
            if before != after:
                bad.append((rel, before, after))
    return bad


def apply_plan(root, route, plan, cat_changes, date):
    """Install the whole batch (artifacts, ledger, catalogue, notes) all-or-nothing.

    Everything is computed before the first write; the in-place route guard runs
    after installation and any failure restores every installed file.
    """
    ledger_path = root / LEDGERS_REL / "coverage.jsonl"
    updates = {p["artifact"]: (p["old_sha"], sha256_bytes(p["new"])) for p in plan}
    writes = [(vr.check_artifact_path(root, p["artifact"]), p["new"]) for p in plan]
    if plan:
        writes.append((ledger_path, update_ledger_text(vr.read_text_exact(ledger_path), updates).encode("utf-8")))
    map_path = root / LEDGERS_REL / "catalogue-map.jsonl"
    if cat_changes:
        writes.append((map_path, update_catalogue_text(vr.read_text_exact(map_path), cat_changes).encode("utf-8")))
    by_unit = collections.OrderedDict()
    for p in plan:
        by_unit.setdefault(os.path.dirname(p["artifact"]), []).append(p)
    for unit_dir, ps in by_unit.items():
        vpath = vr.check_artifact_path(root, f"{unit_dir}/VERIFICATION.md")
        entries = [(os.path.basename(p["artifact"]), p["changes"]) for p in ps]
        writes.append((vpath, vr.append_section(vr.read_text_exact(vpath), PROV_HEADING,
                                                provenance_bullet(date, entries)).encode("utf-8")))

    before = {p["artifact"]: route_signature(route, p["language"], p["artifact"]) for p in plan}

    def guard():
        for p in plan:
            after = route_signature(route, p["language"], p["artifact"])
            if after != before[p["artifact"]]:
                raise RuntimeError(f"route result changed for {p['artifact']}")
    vr.install_batch(writes, verify=guard)


def load_coverage(root):
    coverage = {}
    for line in vr.read_text_exact(root / LEDGERS_REL / "coverage.jsonl").splitlines():
        if line.strip():
            r = json.loads(line)
            coverage[r["artifact"]] = r
    return coverage


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--apply", action="store_true", help="perform the rewrites (else census + plan only)")
    ap.add_argument("--yes", action="store_true", help="required with --apply")
    ap.add_argument("--root", type=Path, default=REPO, help="repo root (default: this checkout)")
    ap.add_argument("--bindir", type=Path, default=None,
                    help="route binaries (default: <root>/_build/install/default/bin)")
    ap.add_argument("--date", default=datetime.date.today().isoformat(), help="provenance date")
    args = ap.parse_args(argv)
    if args.apply and not args.yes:
        print("--apply requires --yes (inspect the census first)", file=sys.stderr)
        return 2
    root = args.root.resolve()
    bindir = (args.bindir or root / "_build/install/default/bin").resolve()
    ledgers = root / LEDGERS_REL
    try:
        return _run(args, root, bindir, ledgers)
    except (vr.InputError, vr.RouteError, vr.InstallError, OSError, ValueError, KeyError) as e:
        print(f"OPERATIONAL-ERROR {e}", file=sys.stderr)
        return 2


def _run(args, root, bindir, ledgers):
    coverage = load_coverage(root)
    texts, input_errors = load_artifacts(root, coverage)
    if input_errors:
        for e in input_errors:
            print(f"OPERATIONAL-ERROR {e}", file=sys.stderr)
        print(f"{len(input_errors)} input error(s); nothing written", file=sys.stderr)
        return 2

    mismatches, padding_only, form_drift = [], [], []
    purpose_sep = []
    date_drift = []
    seen = collections.Counter()

    for art, rec in sorted(coverage.items()):
        keys = {}
        fields, _problem = find_header(texts[art].splitlines(), rec["language"])
        for k, v, i, _ in fields:
            keys[k] = (v, i + 1)
        seen["artifacts_scanned"] += 1

        hl = keys.get("lane", ("", 0))[0]
        ll = rec.get("lane", "")
        if hl and ll and hl != ll:
            if lane_forms_match(hl, ll):
                padding_only.append((art, hl, ll))
            else:
                form_drift.append((art, hl, ll))
                mismatches.append((art, hl, ll))

        hp = keys.get("purpose", ("", 0))[0]
        if normalize_purpose(hp) is not None:
            purpose_sep.append((art, hp, normalize_purpose(hp)))

        hd = keys.get("date", ("", 0))[0]
        rev = rec.get("revision") or ""
        rd = re.match(r".*?(\d{4}-\d{2}-\d{2})", rev)
        if hd and rd and rd.group(1) > hd:
            date_drift.append((art, hd, rd.group(1)))

    map_text = vr.read_text_exact(ledgers / "catalogue-map.jsonl")
    disp_text = vr.read_text_exact(ledgers / "dispositions.jsonl")
    dispositions = {}
    for line in disp_text.splitlines():
        if line.strip():
            d = json.loads(line)
            dispositions[d.get("contract_id") or d.get("row_id") or ""] = d
    stale_map = []
    for line in map_text.splitlines():
        if not line.strip():
            continue
        c = json.loads(line)
        cc = c.get("contract_id") or c.get("row") or ""
        if str(cc) in STALE_CC:
            stale_map.append((cc, c.get("wave", "?"), dispositions.get(str(cc), {}).get("wave", "?")))

    print(f"artifacts scanned: {seen['artifacts_scanned']}")
    print(f"lane-id zero-padding mismatches (header vs coverage): {len(padding_only)}")
    print(f"lane-id form drift (pilot-/wave-/wN- or worse):        {len(form_drift)}")
    for art, h, l in form_drift[:10]:
        print(f"    {Path(art).name}: header '{h}' vs ledger '{l}'")
    print(f"purpose-token '+' separators (canonical '/'):          {len(purpose_sep)}")
    print(f"date headers older than revision date:                 {len(date_drift)}")
    print(f"stale catalogue-map rows (vs dispositions.jsonl):      {len(stale_map)}")
    for cc, mw, dw in stale_map:
        print(f"    {cc}: map wave '{mw}' vs dispositions wave '{dw}'")

    # ---- plan ----
    plan, problems, left = build_plan(coverage, texts)
    units = collections.OrderedDict()
    for p in plan:
        units.setdefault(os.path.dirname(p["artifact"]), []).append(p)
    cat = plan_catalogue(map_text, disp_text)
    cat_changes = {cc: (old, new) for cc, old, new in cat if new}
    print()
    print(f"PLAN ({'apply' if args.apply else 'dry run, nothing is written'})")
    print(f"  header rewrites: {len(plan)} artifacts in {len(units)} units")
    for p in plan:
        pin = "ok" if sha256_bytes(p["old"]) == p["old_sha"] else "was already stale"
        print(f"    {p['artifact']}  [old pin {pin}]")
        for f, o, n in p["changes"]:
            print(f"        {f}: {o!r} -> {n!r}")
    print(f"  ambiguous header shapes (skipped, reported): {len(problems)}")
    for art, msg in problems:
        print(f"    {art}: {msg}")
    repeated = [art for art in sorted(texts) if any(
        sum(1 for f in find_header(texts[art].splitlines(), coverage[art]["language"])[0] if f[0] == k) > 1
        for k in ("lane", "purpose"))]
    print(f"  repeated metadata fields identical to the primary (rewritten together): {len(repeated)}")
    for art in repeated:
        print(f"    {Path(art).name}")
    print(f"  purpose values with '+' outside the token list (left alone): {len(left)}")
    for art, v in left:
        print(f"    {Path(art).name}: {v[:100]!r}")
    stale = sum(1 for p in plan if sha256_bytes(p["old"]) != p["old_sha"])
    print(f"  coverage.jsonl: {len(plan)} artifact_sha256 values updated (no other field); "
          f"{stale} of them replace a pin that already lagged the artifact bytes")
    print(f"  VERIFICATION.md: '{PROV_HEADING}' bullet added to {len(units)} units")
    print(f"  catalogue-map.jsonl: {len(cat)} stale rows")
    for cc, old, new in cat:
        print(f"    {cc}: wave {old!r} -> {new!r}" if new else
              f"    {cc}: wave {old!r}: dispositions carries no (different) wave; NOT rewritten")
    print("  dates: not rewritten (no stated rule); census only")

    # ---- route guard (pre-flight on temporary copies) ----
    have_bins = all((bindir / l).exists() for l in {p["language"] for p in plan})
    if not have_bins:
        print(f"  route check: binaries missing in {bindir}: skipped")
    else:
        route = vr.make_route(root, bindir)
        bad = preflight_route(route, lambda r: vr.make_route(r, bindir), plan)
        print(f"  route check (before vs after, temp copies): {len(plan) - len(bad)} unchanged, {len(bad)} differ")
        for rel, b, a in bad:
            print(f"    DIFFERS {rel}")
        if bad:
            print("ABORT: route results would change; nothing written", file=sys.stderr)
            return 2

    if not args.apply:
        return 1 if problems else 0
    if plan and not have_bins:
        print("ABORT: --apply needs the route binaries (--bindir)", file=sys.stderr)
        return 2
    try:
        apply_plan(root, vr.make_route(root, bindir) if plan else None, plan, cat_changes, args.date)
    except (vr.InstallError, vr.RouteError, OSError) as e:
        print(f"ABORT: {e}", file=sys.stderr)
        return 2
    print(f"applied: {len(plan)} artifact headers rewritten, {len(plan)} ledger digests updated, "
          f"{len(units)} provenance notes, {len(cat_changes)} catalogue-map rows")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
