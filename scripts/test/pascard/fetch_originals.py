#!/usr/bin/env python3
"""Lane 88 r33 (B): fetch the sha-verified originals cache.

Reads every unit SOURCE.md under
examples/corpus-idiomatic/cardano-2026-08-29/ (repo, pinned commit,
source path, sha256) plus every ``path:lines`` cite in unit headers and
keeper-battery row whys, and materialises a content-verified cache:

  <cache>/<repo-slug>/<commit>/<repo-relative-path>  (file bytes)
  <cache>/manifest.json  (unit -> repo/commit/files/shas)

SOURCE-pinned files are sha256-verified against SOURCE.md (a mismatch
fails). Cross-file cites (e.g. ``types.ak:4`` next to an oracle path in
another file) resolve by basename against the repo tree at the pinned
commit (``git/trees`` recursive); an ambiguous or missing basename is
reported and fails the fetch. Bare ``:NNN`` cites need no extra file
(they resolve against the unit's SOURCE file).

Usage:
  python3 scripts/test/pascard/fetch_originals.py [--cache DIR] [--unit CU-029,...]
  PASCARD_ORIGINALS_CACHE overrides the default ~/.cache/cabol-pascard-originals.
"""
from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import re
import subprocess
import sys
import urllib.parse
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
UNITS = Path("examples/corpus-idiomatic/cardano-2026-08-29")
CORPUS = Path("corpus-idiomatic/cardano-2026-08-29")
BATTERY_DIRS = ("r27-batteries", "r28-batteries", "r30-batteries",
                "r31-batteries", "r32-batteries", "r37-batteries")

CITE_RX = re.compile(
    r"[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:py|hs|ak|scala|ts|js|cabal|md|yaml"
    # Lane 88 r33: comma-separated line lists (file:19,29) resolve every
    # listed line; the old tail matched only the first.
    r"|yml|json|toml|lock|sh|plutus|uplc|hl|pebble|pluto|purs|java):\d+(?:-\d+)?(?:,\d+(?:-\d+)?)*")

DEFAULT_CACHE = Path(os.environ.get(
    "PASCARD_ORIGINALS_CACHE",
    str(Path.home() / ".cache" / "cabol-pascard-originals")))


def gh_api(path):
    p = subprocess.run(["gh", "api", path],
                       capture_output=True, text=True, timeout=120)
    if p.returncode != 0:
        raise RuntimeError("gh api %s failed: %s" % (path, p.stderr.strip()[:300]))
    return json.loads(p.stdout)


def parse_source_md(unit_dir):
    s = (unit_dir / "SOURCE.md").read_text(encoding="utf-8")
    m_sha = re.search(r"Source sha256:\*\*\s*([0-9a-f]+)", s)
    m_com = re.search(r"Pinned commit:\*\*\s*([0-9a-f]+)", s)
    m_repo = re.search(r"Source repo.*?:\*\*\s*(\S+)", s)
    m_path = re.search(r"Source path:\*\*\s*(\S+)", s)
    return {
        "repo": m_repo.group(1) if m_repo else "",
        "commit": m_com.group(1) if m_com else "",
        "path": m_path.group(1) if m_path else "",
        "sha256": m_sha.group(1) if m_sha else "",
    }


def unit_cites(unit, root):
    """Return {cite: [contexts]}; a context is the header line or row why
    carrying the cite (used to find explicit repo pins)."""
    cites = {}
    heads = sorted((root / UNITS / unit).glob("*.pascard"))
    for f in heads:
        for ln in f.read_text(encoding="utf-8").split("*)")[0].splitlines():
            for c in CITE_RX.findall(ln):
                cites.setdefault(c, []).append(ln.strip()[:300])
    # Live batteries only: superseded batteries are frozen history (their
    # cites stay pin-guarded by the manifest but are not re-resolved).
    for d in BATTERY_DIRS:
        for b in sorted((root / CORPUS / d).glob("CU-*.json")):
            if b.name.endswith(".params.json"):
                continue
            try:
                j = json.loads(b.read_text(encoding="utf-8"))
            except json.JSONDecodeError:
                continue
            if j.get("unit") != unit:
                continue
            if j.get("superseded_by"):
                continue
            _art = j.get("artifact") or ""
            if _art and not _art.endswith(".pascard"):
                continue  # Wave 3A: other frontends' batteries
            for r in j.get("rows", []):
                why = r.get("why", "") or ""
                for c in CITE_RX.findall(why):
                    cites.setdefault(c, []).append(why[:300])
    return cites


REPO_PIN_RX = re.compile(r"\(([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)[/,]([0-9a-f]{7,40})\b")

# Reviewed cross-repo pins (originals_pins.json): (unit, basename) ->
# {repo, commit, path}. Consulted after an inline pin, before the unit
# tree. Loaded in main(); empty when the file is absent.
CROSS_PINS = {}


def cross_pin(unit, base):
    u = CROSS_PINS.get(unit, {})
    e = u.get(base)
    if e and e.get("repo") and e.get("commit") and e.get("path"):
        return e["repo"], e["commit"], e["path"]
    return None


def explicit_repo_pin(contexts):
    for ctx in contexts:
        m = REPO_PIN_RX.search(ctx or "")
        if m:
            return m.group(1), m.group(2)
    return None, None


def resolve_full_sha(repo, short):
    if len(short) == 40:
        return short
    j = gh_api("repos/%s/commits/%s" % (repo, short))
    if not j.get("sha"):
        raise RuntimeError("%s: cannot resolve %s" % (repo, short))
    return j["sha"]


def fetch_file(repo, commit, path):
    q = urllib.parse.quote(path, safe="")
    j = gh_api("repos/%s/contents/%s?ref=%s" % (repo, q, commit))
    if j.get("type") != "file" or "content" not in j:
        raise RuntimeError("%s@%s:%s is not a file" % (repo, commit[:12], path))
    raw = base64.b64decode(j["content"])
    # The API may serve a newer blob than the pin when ref moves; the
    # caller verifies the bytes against the pinned sha/commit.
    return raw


def repo_tree(repo, commit):
    j = gh_api("repos/%s/git/trees/%s?recursive=1" % (repo, commit))
    if j.get("truncated"):
        raise RuntimeError("%s@%s tree truncated" % (repo, commit[:12]))
    return [t["path"] for t in j.get("tree", []) if t.get("type") == "blob"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", type=Path, default=DEFAULT_CACHE)
    ap.add_argument("--root", type=Path, default=REPO)
    ap.add_argument("--unit", default="",
                    help="comma-separated unit shorts (CU-029,...) to (re)fetch")
    args = ap.parse_args()
    root = args.root
    cache = args.cache
    global CROSS_PINS
    pins_path = root / "scripts/test/pascard/originals_pins.json"
    if pins_path.is_file():
        CROSS_PINS = json.loads(pins_path.read_text(encoding="utf-8"))
        CROSS_PINS.pop("_note", None)
    only = set(u.strip() for u in args.unit.split(",") if u.strip()) if args.unit else None
    # Wave 3A: UNITS also holds non-unit dirs (cabol-ledger); only CU-* are units.
    unit_dirs = sorted(d for d in (root / UNITS).iterdir()
                       if d.name.startswith("CU-") and d.is_dir())
    manifest_path = cache / "manifest.json"
    manifest = json.loads(manifest_path.read_text()) if manifest_path.is_file() else {}
    trees = {}
    failures = []
    failed_units = set()
    processed_units = set()
    fetched = 0
    for ud in unit_dirs:
        if not ud.is_dir():
            continue
        unit = ud.name
        short = "-".join(unit.split("-")[:2])
        if only and short not in only and unit not in only:
            continue
        meta = parse_source_md(root / UNITS / unit)
        if not (meta["repo"] and meta["commit"] and meta["path"] and meta["sha256"]):
            failures.append("%s: SOURCE.md pin incomplete" % unit)
            processed_units.add(unit)
            continue
        entry = {"repo": meta["repo"], "commit": meta["commit"], "files": {}}
        # The SOURCE file itself.
        try:
            raw = fetch_file(meta["repo"], meta["commit"], meta["path"])
        except RuntimeError as e:
            failures.append("%s: %s" % (unit, e))
            failed_units.add(unit)
            processed_units.add(unit)
            continue
        if hashlib.sha256(raw).hexdigest() != meta["sha256"]:
            failures.append("%s: SOURCE sha256 mismatch for %s" % (unit, meta["path"]))
            failed_units.add(unit)
            processed_units.add(unit)
            continue
        dest = cache / meta["repo"] / meta["commit"] / meta["path"]
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)
        entry["files"][meta["path"]] = {"sha256": meta["sha256"], "via": "SOURCE"}
        fetched += 1
        # Cross-file cites resolve in three tiers: (1) cited relative
        # paths match by suffix; (2) bare basenames match in the unit's
        # pinned tree, disambiguated by cited-line coverage, same-dir
        # preference, then shortest/lexical path (recorded); (3) an
        # explicit (org/repo/hex) pin in the cite's context wins.
        src_base = meta["path"].rsplit("/", 1)[-1]
        src_dir = meta["path"].rsplit("/", 1)[0] if "/" in meta["path"] else ""
        cites = unit_cites(unit, root)

        def tree_for(repo, commit):
            key = (repo, commit)
            if key not in trees:
                try:
                    trees[key] = repo_tree(*key)
                except RuntimeError as e:
                    failures.append("%s: %s" % (unit, e))
                    trees[key] = []
            return trees[key]

        def disambiguate(cands, cite_lines):
            if len(cands) == 1:
                return cands[0], "unique"
            # Keep only candidates long enough to carry the cited lines.
            lo, hi = cite_lines
            long_enough = []
            for t in cands:
                p = cache / r_repo / r_commit / t
                if not p.is_file():
                    try:
                        rawx = fetch_file(r_repo, r_commit, t)
                    except RuntimeError:
                        continue
                    p.parent.mkdir(parents=True, exist_ok=True)
                    p.write_bytes(rawx)
                n = len(p.read_text(encoding="utf-8", errors="replace").splitlines())
                if n >= hi:
                    long_enough.append(t)
            if len(long_enough) == 1:
                return long_enough[0], "line-coverage"
            pool = long_enough or cands
            samedir = [t for t in pool
                       if t.rsplit("/", 1)[0] == src_dir] if src_dir else []
            if len(samedir) == 1:
                return samedir[0], "same-dir"
            pool = samedir or pool
            pool = sorted(pool, key=lambda t: (len(t), t))
            return pool[0], "shortest-lexical"

        for cite, contexts in sorted(cites.items()):
            fn = cite.split(":")[0]
            base = fn.rsplit("/", 1)[-1]
            # A pathed cite names its directory: it is the SOURCE file
            # only on a suffix match (types/peg-in.ak is NOT the SOURCE
            # validators/.../peg-in.ak). A bare basename matches SOURCE
            # by name.
            if ("/" in fn and (meta["path"] == fn
                               or meta["path"].endswith("/" + fn))
                    or ("/" not in fn and base == src_base)):
                continue
            nums = re.findall(r"(\d+)(?:-(\d+))?", cite.split(":", 1)[1])
            lohi = [(int(a), int(b or a)) for a, b in nums]
            hi = max(b for _, b in lohi) if lohi else 1
            lo = min(a for a, _ in lohi) if lohi else 1
            # Self-cites (USAGE.md, lode/...) resolve against the worktree.
            if fn in ("USAGE.md",) or fn.startswith("lode/"):
                sp = root / fn
                if not sp.is_file():
                    failures.append("%s: self-cite %s missing in worktree" % (unit, cite))
                    continue
                if len(sp.read_text(encoding="utf-8", errors="replace").splitlines()) < hi:
                    failures.append("%s: self-cite %s beyond EOF" % (unit, cite))
                    continue
                entry["files"]["SELF:" + fn] = {
                    "sha256": hashlib.sha256(sp.read_bytes()).hexdigest(),
                    "via": cite, "resolved": "self-cite"}
                fetched += 1
                continue
            # Reviewed cross-repo pins (originals_pins.json).
            xp = cross_pin(unit, base)
            if xp:
                r_repo, r_commit, full = xp
                try:
                    raw2 = fetch_file(r_repo, r_commit, full)
                except RuntimeError as e:
                    failures.append("%s: %s" % (unit, e))
                    continue
                dest2 = cache / r_repo / r_commit / full
                dest2.parent.mkdir(parents=True, exist_ok=True)
                dest2.write_bytes(raw2)
                entry["files"][full] = {"sha256": hashlib.sha256(raw2).hexdigest(),
                                        "via": cite, "resolved": "cross-pin",
                                        "pin_repo": r_repo, "pin_commit": r_commit}
                fetched += 1
                continue
            r_repo, r_commit = meta["repo"], meta["commit"]
            pin_repo, pin_short = explicit_repo_pin(contexts)
            if pin_repo:
                try:
                    r_commit = resolve_full_sha(pin_repo, pin_short)
                    r_repo = pin_repo
                except RuntimeError as e:
                    failures.append("%s: %s" % (unit, e))
                    continue
            tree = tree_for(r_repo, r_commit)
            cands = []
            if "/" in fn:
                # An explicit directory in the cite is authoritative:
                # BatchOrder/Types.hs never resolves to the
                # same-dir ConstantProductPool/Types.hs.
                cands = [t for t in tree if t == fn or t.endswith("/" + fn)]
            if not cands:
                # Suffix missed (e.g. PoolNFT/Utils.hs vs
                # ...ConstantProductPoolNFT/Utils.hs): fall back to the
                # basename with line-coverage disambiguation.
                cands = [t for t in tree if t.rsplit("/", 1)[-1] == base]
            if not cands:
                failures.append("%s: cite %s resolves to 0 tree paths in %s@%s"
                                % (unit, cite, r_repo, r_commit[:12]))
                continue
            full, how = disambiguate(cands, (lo, hi))
            if full in entry["files"]:
                continue
            try:
                raw2 = fetch_file(r_repo, r_commit, full)
            except RuntimeError as e:
                failures.append("%s: %s" % (unit, e))
                continue
            dest2 = cache / r_repo / r_commit / full
            dest2.parent.mkdir(parents=True, exist_ok=True)
            dest2.write_bytes(raw2)
            entry["files"][full] = {"sha256": hashlib.sha256(raw2).hexdigest(),
                                    "via": cite, "resolved": how}
            fetched += 1
        manifest[unit] = entry
        processed_units.add(unit)
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(json.dumps(manifest, indent=1) + "\n", encoding="utf-8")
    # Units whose SOURCE original is unfetchable (repo gone at the pin)
    # are recorded here; the checker exempts exactly these units (their
    # oracle notes independently record the fetch failure). Merge with
    # the existing record so a --unit run never wipes other units, and
    # drop units that fetch cleanly now.
    ff_path = cache / "fetch-failures.json"
    try:
        ff_old = json.loads(ff_path.read_text(encoding="utf-8"))
        if not isinstance(ff_old, dict):
            ff_old = {}
    except (OSError, json.JSONDecodeError):
        ff_old = {}
    for u in processed_units:
        ff_old.pop(u, None)
    for u in sorted(failed_units):
        ff_old[u] = {"reason": "SOURCE original unfetchable"}
    ff_path.write_text(json.dumps(ff_old, indent=1) + "\n", encoding="utf-8")
    print("fetched files: %d units: %d cache: %s" % (fetched, len(manifest), cache))
    if failures:
        print("FAIL %d:" % len(failures))
        for f in failures[:30]:
            print("  - " + f)
        return 1
    print("OK: every SOURCE pin verified, every cite resolved")
    return 0


if __name__ == "__main__":
    sys.exit(main())
