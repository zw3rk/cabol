#!/usr/bin/env python3
"""Re-baseline the mechanical sections of the corpus VERIFICATION.md files (RC N-1).

Each corpus unit's VERIFICATION.md carries one block per language
(`## cabol|pascard|adabasic|karda|cardalog`) whose first four bullets are
script-owned: `command`, `exit`, `mechanical state`, `diagnostic`. Those were
written by early ad-hoc gates and are stale. This tool runs the real route on
every artifact listed in coverage.jsonl (same route table as route_sweep.py),
recomputes the four bullets, and reports or rewrites them.

Conventions written (see also the RC report):
  command    `dune exec <lang> -- <parse|check> <artifact>` (executed via
             _build/install/default/bin/<lang>)
  exit       the route exit code
  state      exit 0 -> parsed-clean, else parse-rejected-route-prelock. An
             existing state line whose base value (text before " (") already
             matches is kept byte-for-byte, suffix included; a changed value is
             written bare (the old dated suffix described the old result).
             accepted-locked-check with route exit 0 is a reviewer-conferred
             refinement of parsed-clean: that block (with its `manifest:`
             bullet) is left untouched.
  diagnostic exit != 0: first non-empty stderr line (stdout line if stderr is
             empty). exit 0: non-empty stdout lines joined with " | " (a
             cardalog JSON manifest is summarised). Paths are repo-relative
             (the route is run with cwd = repo root and a relative artifact
             path; any absolute prefix before `examples/corpus-idiomatic/` is
             also stripped). Never truncated.

Safety: only those four bullets inside the five language blocks change; a
block with an unexpected shape (or only inside a code fence) is reported and
skipped; a block whose route
result disagrees with the ledger row's parse_state/parse_exit is reported as a
ledger mismatch and not rewritten. `--apply` (needs `--yes`) also appends a
`## RC N-1 provenance` bullet to each touched VERIFICATION.md. It is
idempotent: a second run changes nothing.
The batch is planned and validated first (ledger paths must be normalized relative
paths under examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/, no symlinks), then
installed all-or-nothing through exclusive temp files with rollback.

Usage:
  python3 scripts/test/family/verification_rebaseline.py                # check
  python3 scripts/test/family/verification_rebaseline.py --apply --yes
  Options: --root DIR  --bindir DIR  --langs a,b  --units CU-045,CU-057
           --date YYYY-MM-DD  --ledger FILE

Exit codes: 0 nothing to do; 1 would change / changed, or skipped or mismatched
blocks; 2 operational error (missing binary or artifact, route timeout).
"""

import argparse
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import OrderedDict, defaultdict
from pathlib import Path, PurePosixPath

sys.path.insert(0, str(Path(__file__).resolve().parent))
from route_sweep import DIRENV_STRIP, ROUTE_SUBCOMMAND  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[3]
LEDGER_REL = "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl"
LANGS = ["cabol", "pascard", "adabasic", "karda", "cardalog"]
CLEAN, PRELOCK, LOCKED = "parsed-clean", "parse-rejected-route-prelock", "accepted-locked-check"
FIELDS = ("command", "exit", "state", "diagnostic")
CORPUS_REL = "examples/corpus-idiomatic/cardano-2026-08-29"
UNIT_DIR_RE = re.compile(r"CU-\d{3}-[A-Za-z0-9._-]+$")
PROV_HEADING = "## RC N-1 provenance"
ABS_PREFIX = re.compile(r"/[^\s|]*?/(?=examples/corpus-idiomatic/)")
BULLET_KEYS = ("command", "exit", "mechanical state", "diagnostic")


class RouteError(Exception):
    """Operational failure of the route (missing binary, launch failure, timeout)."""


class InputError(Exception):
    """Invalid or unreadable input (bad ledger path, missing file, bad encoding)."""


class InstallError(Exception):
    """A batch install failed; the message says whether the rollback was complete."""


def check_artifact_path(root, rel):
    """Validate a ledger artifact path and return the absolute path under `root`.

    Only normalized relative `examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/<file>`
    paths are accepted: no absolute path, `..`, `.`, empty component or backslash, and no
    symlink anywhere in the path (so a link can never lead out of the corpus, and the
    locked fixtures outside the corpus tree are unreachable).
    """
    if not isinstance(rel, str) or not rel or "\\" in rel or "\x00" in rel:
        raise InputError(f"invalid artifact path {rel!r}")
    p = PurePosixPath(rel)
    base = PurePosixPath(CORPUS_REL).parts
    ok = (not p.is_absolute() and str(p) == rel and ".." not in p.parts
          and len(p.parts) == len(base) + 2 and p.parts[:len(base)] == base
          and UNIT_DIR_RE.match(p.parts[len(base)]))
    if not ok:
        raise InputError(f"artifact path outside {CORPUS_REL}/CU-NNN-*/: {rel!r}")
    root = Path(root).resolve()
    full = root / rel
    if full.resolve() != full:
        raise InputError(f"artifact path {rel!r} goes through a symlink")
    return full


def read_text_exact(path):
    """Read a file byte-exact (no newline translation) as UTF-8."""
    try:
        return Path(path).read_bytes().decode("utf-8")
    except (OSError, UnicodeDecodeError) as e:
        raise InputError(f"cannot read {path}: {e}")


def _replace_bytes(dest, data):
    """Install `data` over `dest` through an exclusively created temp file next to it."""
    fd, tmp = tempfile.mkstemp(dir=dest.parent, prefix=f".{dest.name}.", suffix=".stage")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(data)
        shutil.copymode(dest, tmp)
        os.replace(tmp, dest)
    except BaseException:
        if os.path.lexists(tmp):
            os.unlink(tmp)
        raise


def install_batch(writes, verify=None):
    """All-or-nothing install of [(dest Path, bytes)] over existing regular files.

    Every output is first staged in an exclusively created temp file next to its
    destination; the originals are then replaced one by one. `verify()` runs after
    the last replace; any exception (staging, replace, verify) restores every
    already-installed file and removes all temp files, then raises InstallError.
    """
    staged, installed = [], []
    try:
        for dest, data in writes:
            if dest.is_symlink() or not dest.is_file():
                raise InstallError(f"refusing to write {dest}: not a regular file")
            fd, tmp = tempfile.mkstemp(dir=dest.parent, prefix=f".{dest.name}.", suffix=".stage")
            staged.append((tmp, dest))
            with os.fdopen(fd, "wb") as f:
                f.write(data)
            shutil.copymode(dest, tmp)
        for tmp, dest in staged:
            orig = dest.read_bytes()
            os.replace(tmp, dest)
            installed.append((dest, orig))
        if verify is not None:
            verify()
    except BaseException as e:
        failed = []
        for dest, orig in reversed(installed):
            try:
                _replace_bytes(dest, orig)
            except BaseException as e2:
                failed.append(f"{dest}: {e2}")
        for tmp, _dest in staged:
            if os.path.lexists(tmp):
                try:
                    os.unlink(tmp)
                except OSError:
                    pass
        state = "all installed files restored" if not failed else "ROLLBACK INCOMPLETE: " + "; ".join(failed)
        if isinstance(e, (KeyboardInterrupt, SystemExit)):
            raise
        raise InstallError(f"{e}; {state}") from e


class Outcome:
    def __init__(self, exit_code, diagnostic):
        self.exit = exit_code
        self.diagnostic = diagnostic


# ---------------------------------------------------------------- route ----

def make_route(root, bindir):
    """Return route(lang, artifact_rel) -> (exit, stdout, stderr)."""
    bindir = Path(bindir).resolve()  # relative --bindir means relative to the caller's cwd

    def route(lang, artifact_rel):
        exe = bindir / lang
        if not exe.exists():
            raise RouteError(f"missing binary {exe}")
        try:
            p = subprocess.run([str(exe), ROUTE_SUBCOMMAND[lang], artifact_rel], cwd=root,
                               capture_output=True, text=True, timeout=60)
        except subprocess.TimeoutExpired:
            raise RouteError(f"route timeout {artifact_rel}")
        except OSError as e:
            raise RouteError(f"cannot launch {exe}: {e}")
        return p.returncode, p.stdout, p.stderr
    return route


def _lines(text):
    out = [DIRENV_STRIP.sub("", l).strip() for l in (text or "").splitlines()]
    return [l for l in out if l]


def diagnostic_text(code, stdout, stderr):
    """The single-line diagnostic recorded for a route result."""
    out, err = _lines(stdout), _lines(stderr)
    if code != 0:
        s = err[0] if err else (out[0] if out else "")
    else:
        s = ""
        try:
            m = json.loads(stdout)
            if isinstance(m, dict) and "schema" in m:
                s = (f"{m['schema']} | route: {m.get('route')} | entry: {m.get('entry')}"
                     f" | clauses: {m.get('clauses')}")
        except ValueError:
            pass
        s = s or " | ".join(out)
    return ABS_PREFIX.sub("", s)


def run_outcome(route, lang, artifact_rel):
    code, so, se = route(lang, artifact_rel)
    return Outcome(code, diagnostic_text(code, so, se))


# ------------------------------------------------------------ file model ---

def wanted(lang, outcome):
    state = CLEAN if outcome.exit == 0 else PRELOCK
    sub = ROUTE_SUBCOMMAND[lang]
    return {
        "command": f"`dune exec {lang} -- {sub} <artifact>` (executed via _build/install/default/bin/{lang})",
        "exit": str(outcome.exit),
        "state": state,
        "diagnostic": outcome.diagnostic,
    }


def _split(line):
    """(content, ending) of one line."""
    c = line.rstrip("\r\n")
    return c, line[len(c):]


def fenced_flags(lines):
    """flags[i] is True when line i is inside (or is a delimiter of) a fenced code block."""
    flags, fence = [], None
    for l in lines:
        t = _split(l)[0].lstrip()
        mark = t[:3] if t[:3] in ("```", "~~~") else None
        if fence is None and mark:
            fence = mark
            flags.append(True)
        elif fence is not None:
            flags.append(True)
            if mark == fence:
                fence = None
        else:
            flags.append(False)
    return flags


def find_block(lines, lang):
    """Locate `## lang`. Returns (start, end, None) or (None, None, reason).

    start is the index of the first of the four bullets; end is the index
    after the fourth. Shape: heading, blank line(s), the four bullets in order
    on single lines, then a blank line, EOF, the next section, or a further bullet (a
    controller note placed directly after the block).
    """
    fenced = fenced_flags(lines)
    heads = [i for i, l in enumerate(lines) if not fenced[i] and _split(l)[0] == f"## {lang}"]
    if len(heads) != 1:
        return None, None, f"{len(heads)} '## {lang}' headings"
    i = heads[0] + 1
    while i < len(lines) and not _split(lines[i])[0].strip():
        i += 1
    keys = []
    for j in range(i, min(i + 4, len(lines))):
        m = re.match(r"- (command|exit|mechanical state|diagnostic|manifest): ", lines[j])
        keys.append(m.group(1) if m else None)
    if keys == list(BULLET_KEYS):
        nxt = i + 4
    elif keys == ["command", "exit", "mechanical state", "manifest"]:
        nxt = i + 4
    else:
        return None, None, f"bullets are {keys}, expected command/exit/mechanical state/diagnostic"
    if nxt < len(lines):
        c = _split(lines[nxt])[0]
        if c.strip() and not (c.startswith("## ") and not fenced[nxt]) and not c.startswith("- "):
            return None, None, "bullet continues on the next line"
    return i, nxt, None


def _value(line, key):
    return _split(line)[0][len(f"- {key}: "):]


def rebaseline_text(text, outcomes):
    """Rewrite the four bullets of each block in `outcomes` ({lang: Outcome}).

    Returns (new_text, changed {lang: [fields]}, skipped {lang: reason},
    kept [lang]). Lines outside the four bullets are never touched.
    """
    lines = text.splitlines(keepends=True)
    changed, skipped, kept = OrderedDict(), OrderedDict(), []
    for lang, outcome in outcomes.items():
        i, _end, why = find_block(lines, lang)
        if why:
            skipped[lang] = why
            continue
        cur = {
            "command": _value(lines[i], "command"),
            "exit": _value(lines[i + 1], "exit"),
            "state": _value(lines[i + 2], "mechanical state"),
        }
        base = cur["state"].split(" (")[0]
        if base == LOCKED:
            if outcome.exit == 0 and cur["exit"] == "0":
                kept.append(lang)
            else:
                skipped[lang] = "accepted-locked-check block does not match the route result"
            continue
        if lines[i + 3].startswith("- manifest: "):
            skipped[lang] = "manifest bullet on a non-locked block"
            continue
        cur["diagnostic"] = _value(lines[i + 3], "diagnostic")
        want = wanted(lang, outcome)
        new = dict(want)
        if base == want["state"]:
            new["state"] = cur["state"]  # keep a matching state line, suffix included
        diff = [f for f in FIELDS if cur[f] != new[f]]
        if not diff:
            continue
        labels = {"command": "command", "exit": "exit", "state": "mechanical state",
                  "diagnostic": "diagnostic"}
        for off, f in enumerate(FIELDS):
            if f in diff:
                _c, eol = _split(lines[i + off])
                lines[i + off] = f"- {labels[f]}: {new[f]}{eol}"
        changed[lang] = diff
    return "".join(lines), changed, skipped, kept


def add_provenance(text, langs, date):
    """Append (or extend) the `## RC N-1 provenance` section."""
    names = ", ".join(langs)
    bullet = (f"- {date} (lane RC, residual-closure RC N-1): re-baselined the mechanical "
              f"command/exit/mechanical state/diagnostic bullets of the {names} "
              f"block{'s' if len(langs) > 1 else ''} from the route result "
              f"(scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit "
              f"agree); artifact bytes and all other sections untouched.\n")
    return append_section(text, PROV_HEADING, bullet)


def append_section(text, heading, bullet):
    """Add `bullet` under `heading` at the end of `text` (extend the section if present).

    Shared with convention_normalize.py (RC H-3 provenance).
    """
    eol = "\r\n" if "\r\n" in text else "\n"  # appended lines follow the file's own ending
    bullet = bullet.rstrip("\n") + eol
    lines = text.splitlines(keepends=True)
    fenced = fenced_flags(lines)
    idx = [i for i, l in enumerate(lines) if not fenced[i] and _split(l)[0] == heading]
    if idx:
        end = idx[0] + 1
        while end < len(lines) and (fenced[end] or not lines[end].startswith("## ")):
            end += 1
        while end > idx[0] + 1 and not lines[end - 1].strip():
            end -= 1
        if not lines[end - 1].endswith(("\n", "\r")):
            lines[end - 1] += eol
        lines.insert(end, bullet)
        return "".join(lines)
    if text and not text.endswith(("\n", "\r")):
        text += eol
    if text and not text.endswith(eol + eol):
        text += eol
    return text + heading + eol + eol + bullet


# ----------------------------------------------------------------- plan ----

def load_units(root, ledger_path, langs, unit_filter):
    """{unit_dir: {lang: ledger row}} in ledger order."""
    units = OrderedDict()
    for l in read_text_exact(ledger_path).splitlines():
        if not l.strip():
            continue
        r = json.loads(l)
        check_artifact_path(root, r["artifact"])  # reject before anything is routed
        if r["language"] not in langs:
            continue
        d = os.path.dirname(r["artifact"])
        if unit_filter and not any(os.path.basename(d).startswith(u) for u in unit_filter):
            continue
        units.setdefault(d, OrderedDict())[r["language"]] = r
    return units


def ledger_agrees(row, outcome):
    state = CLEAN if outcome.exit == 0 else PRELOCK
    return row["parse_exit"] == outcome.exit and row["parse_state"] == state


def plan_unit(root, unit_dir, rows, route):
    """Plan one unit. Returns dict with new_text/changed/skipped/kept/mismatch/error."""
    res = {"unit": os.path.basename(unit_dir), "changed": OrderedDict(), "skipped": OrderedDict(),
           "kept": [], "mismatch": OrderedDict(), "new_text": None, "old_text": None}
    vpath = check_artifact_path(root, f"{unit_dir}/VERIFICATION.md")
    if not vpath.exists():
        res["skipped"]["*"] = "VERIFICATION.md missing"
        return res
    res["path"] = vpath
    outcomes = OrderedDict()
    for lang, row in rows.items():
        if not check_artifact_path(root, row["artifact"]).is_file():
            raise InputError(f"missing artifact {row['artifact']}")
        o = run_outcome(route, lang, row["artifact"])
        if not ledger_agrees(row, o):
            res["mismatch"][lang] = (f"route exit {o.exit}, ledger {row['parse_state']}/"
                                     f"exit {row['parse_exit']}")
            continue
        outcomes[lang] = o
    text = read_text_exact(vpath)
    res["old_text"] = text
    new, res["changed"], res["skipped"], res["kept"] = rebaseline_text(text, outcomes)
    res["new_text"] = new
    return res


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", type=Path, default=REPO_ROOT, help="repo root (default: this checkout)")
    ap.add_argument("--ledger", type=Path, default=None, help="coverage.jsonl (default: <root>/" + LEDGER_REL + ")")
    ap.add_argument("--bindir", type=Path, default=None,
                    help="directory with the cabol/pascard/adabasic/karda/cardalog binaries "
                         "(default: <root>/_build/install/default/bin)")
    ap.add_argument("--langs", default="all", help="comma list or 'all'")
    ap.add_argument("--units", default="", help="comma list of unit-id prefixes, e.g. CU-045,CU-057")
    ap.add_argument("--date", default=datetime.date.today().isoformat(), help="provenance date")
    ap.add_argument("--apply", action="store_true", help="rewrite the blocks (needs --yes)")
    ap.add_argument("--yes", action="store_true")
    args = ap.parse_args(argv)
    if args.apply and not args.yes:
        print("--apply requires --yes (inspect the check output first)", file=sys.stderr)
        return 2

    root = args.root.resolve()
    ledger = args.ledger or root / LEDGER_REL
    bindir = (args.bindir or root / "_build/install/default/bin").resolve()
    langs = LANGS if args.langs == "all" else args.langs.split(",")
    unit_filter = [u for u in args.units.split(",") if u]
    try:
        units = load_units(root, ledger, langs, unit_filter)
    except (InputError, ValueError, KeyError) as e:
        print(f"OPERATIONAL-ERROR {e}", file=sys.stderr)
        return 2
    route = make_route(root, bindir)

    by_class = defaultdict(list)       # field -> ["CU-045 cabol", ...]
    touched_units, n_blocks = [], 0
    skipped, mismatches, kept = [], [], []
    writes = []  # staged until the whole batch is planned
    for n, (unit_dir, rows) in enumerate(units.items(), 1):
        try:
            res = plan_unit(root, unit_dir, rows, route)
        except (RouteError, InputError) as e:
            print(f"OPERATIONAL-ERROR {e}", file=sys.stderr)
            return 2
        for lang, fields in res["changed"].items():
            n_blocks += 1
            for f in fields:
                by_class[f].append(f"{res['unit']}:{lang}")
        skipped += [f"{res['unit']}:{lang}: {why}" for lang, why in res["skipped"].items()]
        mismatches += [f"{res['unit']}:{lang}: {why}" for lang, why in res["mismatch"].items()]
        kept += [f"{res['unit']}:{lang}" for lang in res["kept"]]
        if res["changed"]:
            touched_units.append(res["unit"])
            text = add_provenance(res["new_text"], list(res["changed"]), args.date)
            writes.append((res["path"], text.encode("utf-8")))
        if n % 25 == 0:
            print(f"  ... {n}/{len(units)} units", file=sys.stderr)

    if args.apply and writes:
        try:
            install_batch(writes)
        except (InstallError, OSError) as e:
            print(f"OPERATIONAL-ERROR install failed: {e}", file=sys.stderr)
            return 2
    verb = "changed" if args.apply else "would change"
    print(f"units checked: {len(units)}")
    print(f"blocks that {verb}: {n_blocks} in {len(touched_units)} units")
    for f in FIELDS:
        names = by_class[f]
        print(f"  {f:<11} {len(names):>4}")
        if names:
            print("    " + " ".join(names))
    print(f"kept (accepted-locked-check, route exit 0): {len(kept)}")
    for k in kept:
        print(f"    {k}")
    print(f"skipped (unexpected shape): {len(skipped)}")
    for s in skipped:
        print(f"    {s}")
    print(f"ledger mismatches (not rewritten): {len(mismatches)}")
    for m in mismatches:
        print(f"    {m}")
    if args.apply:
        return 1 if (skipped or mismatches) else 0
    return 1 if (n_blocks or skipped or mismatches) else 0


if __name__ == "__main__":
    sys.exit(main())
