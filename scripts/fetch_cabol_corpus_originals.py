#!/usr/bin/env python3
"""Fetch sha-verified originals for the CABOL corpus ledger (ADDENDUM 16).

For every selected unit in corpus-idiomatic/cardano-2026-08-29/units.jsonl,
resolve the pinned original source file and verify its sha256:

  1. Local mirror first: <mirror>/repositories/<org>/<repo>/<commit[:11]>/
     <source_path> (the cardano-smart-contract-corpus-2026-08-29 snapshot
     tree; case-insensitive org/repo match).
  2. Network fallback: shallow `git fetch <url> <commit>` into the cache
     dir and read the pinned path at that commit.

Copies verified files into <cache>/<unit_id>/ and writes
<cache>/originals_manifest.jsonl with one row per unit.
Exit 0 when every selected unit resolves and every sha verifies.

The checker re-hashes the cache and fails on drift, so a stale or
hand-edited cache cannot pass.

Usage:
  python3 scripts/fetch_cabol_corpus_originals.py [--cache-dir DIR]
      [--mirror DIR] [--unit CU-...] [--no-network]
"""

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNITS = os.path.join(
    REPO, "corpus-idiomatic", "cardano-2026-08-29", "units.jsonl"
)
DEFAULT_MIRROR = (
    "/Users/angerman/Projects/zw3rk/cabol-sc-example-body"
    "/cardano-smart-contract-corpus-2026-08-29"
)


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def index_mirror(mirror):
    """Map lowercase 'org/repo' -> actual snapshot parent dir."""
    idx = {}
    repos = os.path.join(mirror, "repositories")
    if not os.path.isdir(repos):
        return idx
    for org in os.listdir(repos):
        orgdir = os.path.join(repos, org)
        if not os.path.isdir(orgdir):
            continue
        for repo in os.listdir(orgdir):
            repodir = os.path.join(orgdir, repo)
            if os.path.isdir(repodir):
                idx[org.lower() + "/" + repo.lower()] = repodir
    return idx


def norm_repo(repo):
    r = repo.strip()
    for pre in ("https://github.com/", "http://github.com/",
                "github.com/"):
        if r.lower().startswith(pre):
            r = r[len(pre):]
            break
    if r.endswith(".git"):
        r = r[:-4]
    return r.lower()


def resolve_mirror(idx, repo, commit, path):
    key = norm_repo(repo)
    if key not in idx:
        return None
    repodir = idx[key]
    for name in os.listdir(repodir):
        if name.lower().startswith(commit[:11].lower()) or \
                commit.lower().startswith(name.lower()):
            cand = os.path.join(repodir, name, path)
            if os.path.isfile(cand):
                return cand
    return None


def fetch_network(url, commit, path, dest):
    tmp = dest + ".gitcache"
    os.makedirs(tmp, exist_ok=True)
    if not os.path.isdir(os.path.join(tmp, ".git")):
        r = subprocess.run(["git", "init", "-q", tmp], capture_output=True,
                           text=True, timeout=120)
        if r.returncode != 0:
            return "git init failed: " + r.stderr.strip()
        r = subprocess.run(["git", "-C", tmp, "remote", "add", "origin", url],
                           capture_output=True, text=True, timeout=120)
        if r.returncode != 0:
            return "git remote add failed: " + r.stderr.strip()
    r = subprocess.run(["git", "-C", tmp, "fetch", "--depth", "1", "origin",
                        commit], capture_output=True, text=True, timeout=600)
    if r.returncode != 0:
        return "git fetch failed: " + r.stderr.strip()[-300:]
    r = subprocess.run(["git", "-C", tmp, "show", commit + ":" + path],
                       capture_output=True, timeout=120)
    if r.returncode != 0:
        return "git show failed: " + r.stderr.decode()[-300:]
    with open(dest, "wb") as f:
        f.write(r.stdout)
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache-dir",
                    default=os.path.join(REPO, "build", "corpus-originals"))
    ap.add_argument("--mirror", default=None)
    ap.add_argument("--unit", default=None)
    ap.add_argument("--no-network", action="store_true")
    args = ap.parse_args()

    mirror = args.mirror
    if mirror is None:
        alt = os.path.join(REPO, "..", "cabol-sc-example-body",
                           "cardano-smart-contract-corpus-2026-08-29")
        mirror = DEFAULT_MIRROR if os.path.isdir(DEFAULT_MIRROR) else alt
    idx = index_mirror(mirror)

    units = []
    with open(UNITS) as f:
        for line in f:
            line = line.strip()
            if line:
                units.append(json.loads(line))
    # Orphan unit dirs (translation exists, no units.jsonl row): resolve
    # pins from their SOURCE.md so the checker can verify them too.
    import re as _re
    have = set(u.get('unit_id') for u in units if u.get('unit_id'))
    cdir = os.path.join(REPO, 'examples', 'corpus-idiomatic',
                        'cardano-2026-08-29')
    for uid in sorted(os.listdir(cdir)):
        if not uid.startswith('CU-') or uid in have:
            continue
        if not os.path.isdir(os.path.join(cdir, uid)):
            continue
        smd = os.path.join(cdir, uid, 'SOURCE.md')
        if not os.path.isfile(smd):
            continue
        txt = open(smd, errors='replace').read()
        pins = {}
        for m in _re.finditer(r'^- \*\*(.+?):\*\*\s*(.*?)\s*$',
                              txt, _re.M):
            pins[m.group(1).strip().lower()] = m.group(2).strip()
        units.append({
            'unit_id': uid,
            'source': {
                'repo': pins.get('source repo (upstream)', ''),
                'commit': pins.get('pinned commit', ''),
                'path': pins.get('source path', ''),
            },
            'source_sha256': pins.get('source sha256', ''),
        })
    if args.unit:
        units = [u for u in units if u.get("unit_id") == args.unit]
        if not units:
            print("unknown unit " + args.unit, file=sys.stderr)
            return 2

    os.makedirs(args.cache_dir, exist_ok=True)
    manifest = []
    failures = []
    for u in units:
        uid = u.get("unit_id") or ("ROW-" + str(u.get("row_number")))
        src = u.get("source") or {}
        repo = src.get("repo", "")
        commit = src.get("commit", "")
        path = src.get("path", "")
        want = u.get("source_sha256", "")
        if not (repo and commit):
            failures.append(uid + ": incomplete pin in units.jsonl")
            continue
        if not (path and want):
            manifest.append({"commit": commit, "origin": "no-file-pin",
                             "path": path, "repo": repo, "sha256": want,
                             "unit_id": uid})
            continue
        destdir = os.path.join(args.cache_dir, uid)
        os.makedirs(destdir, exist_ok=True)
        dest = os.path.join(destdir, os.path.basename(path))
        origin = None
        cand = resolve_mirror(idx, repo, commit, path)
        if cand is not None:
            got = sha256_file(cand)
            if got != want:
                failures.append(uid + ": mirror sha mismatch for " + path +
                                " want " + want + " got " + got)
                continue
            shutil.copyfile(cand, dest)
            origin = "mirror"
        elif not args.no_network:
            url = repo if repo.startswith("http") else "https://github.com/" + repo + ".git"
            if not url.endswith(".git"):
                url += ".git"
            err = fetch_network(url, commit, path, dest)
            if err is not None:
                failures.append(uid + ": " + err)
                continue
            got = sha256_file(dest)
            if got != want:
                failures.append(uid + ": network sha mismatch for " + path +
                                " want " + want + " got " + got)
                try:
                    os.remove(dest)
                except OSError:
                    pass
                continue
            origin = "network"
        else:
            failures.append(uid + ": no mirror snapshot for " + repo + "@" +
                            commit[:11] + " (network disabled)")
            continue
        manifest.append({"commit": commit, "origin": origin, "path": path,
                         "repo": repo, "sha256": want, "unit_id": uid})

    man_path = os.path.join(args.cache_dir, "originals_manifest.jsonl")
    # Atomic write: unique temp in the same directory + fsync +
    # os.replace, so a crash mid-write never leaves a truncated
    # manifest the checker could mistake for complete evidence.
    man_dir = os.path.dirname(man_path) or "."
    fd, tmp_path = tempfile.mkstemp(dir=man_dir, prefix=".manifest-",
                                    suffix=".tmp")
    try:
        with os.fdopen(fd, "w") as f:
            for row in manifest:
                f.write(json.dumps(row, sort_keys=True) + "\n")
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp_path, man_path)
    except BaseException:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise

    print("resolved %d/%d units (cache %s)" %
          (len(manifest), len(units), args.cache_dir))
    for row in manifest:
        print("  %-55s %s" % (row["unit_id"], row["origin"]))
    if failures:
        print("FAILURES:")
        for msg in failures:
            print("  " + msg)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
