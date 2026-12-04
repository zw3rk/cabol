#!/usr/bin/env python3
"""Fetch Karda corpus originals into a sha-verified local cache (lane 90 r38).

Reads the fetch manifest (corpus-idiomatic/.../karda-r34-fetch.jsonl:
repo/commit/path/sha256 per unit, `ok: true` rows only), downloads each
distinct repo@commit tree ONCE from codeload.github.com, extracts it,
and verifies every pinned file's sha256 against the manifest (which the
records checker already pins against SOURCE.md). Layout:

  .karda-originals/<repo-slug>/<commit>/<path...>

plus a PIN file per tree recording repo/commit. Units whose origin is
not github are reported and skipped. Re-runs are incremental: a tree
whose PIN file matches is not re-downloaded; every pinned file is
re-verified on each run (a mismatch fails the run).

The cache dir is gitignored (see .gitignore); the records checker
reads it via --originals-cache (default <repo-root>/.karda-originals)
and refuses the D2 rule without it.
"""
import hashlib
import io
import json
import os
import sys
import tarfile
import urllib.request

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
FETCH_REL = ("corpus-idiomatic/cardano-2026-08-29/karda-r34-fetch.jsonl")
CACHE_ENV = "KARDA_ORIGINALS_CACHE"
CACHE_DIRNAME = ".karda-originals"


def cache_root():
    return os.environ.get(CACHE_ENV, os.path.join(REPO, CACHE_DIRNAME))


def slug(repo):
    return repo.replace("/", "__")


def tree_dir(root, repo, commit):
    return os.path.join(root, slug(repo), commit)


def fetch_tree(repo, commit, dest):
    url = "https://codeload.github.com/%s/tar.gz/%s" % (repo, commit)
    req = urllib.request.Request(url, headers={"User-Agent": "cabol-lane90-r38"})
    with urllib.request.urlopen(req, timeout=120) as r:
        blob = r.read()
    top = None
    with tarfile.open(fileobj=io.BytesIO(blob), mode="r:gz") as tf:
        members = tf.getmembers()
        if not members:
            raise ValueError("empty tarball for %s@%s" % (repo, commit))
        top = members[0].name.split("/")[0]
        for m in members:
            parts = m.name.split("/")
            if parts[0] != top:
                raise ValueError("multi-top tarball for %s@%s" % (repo, commit))
            m.name = "/".join(parts[1:])
            if m.name:
                tf.extract(m, dest)
    with open(os.path.join(dest, "PIN"), "w") as f:
        f.write("repo: %s\ncommit: %s\nurl: %s\n" % (repo, commit, url))


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def fetch_swh_file(sha256, dest):
    """Single-file fallback via Software Heritage (for origins whose
    git host is gone): download the raw content by sha256 and verify."""
    import json as _json
    meta_u = ("https://archive.softwareheritage.org/api/1/content/sha256:%s/"
              % sha256)
    req = urllib.request.Request(meta_u, headers={"User-Agent": "cabol-lane90-r38"})
    meta = _json.loads(urllib.request.urlopen(req, timeout=60).read())
    if meta.get("checksums", {}).get("sha256") != sha256:
        raise ValueError("swh metadata mismatch for %s" % sha256)
    req = urllib.request.Request(meta["data_url"],
                                 headers={"User-Agent": "cabol-lane90-r38"})
    blob = urllib.request.urlopen(req, timeout=120).read()
    if hashlib.sha256(blob).hexdigest() != sha256:
        raise ValueError("swh content mismatch for %s" % sha256)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "wb") as f:
        f.write(blob)


def main(argv):
    root = cache_root()
    units = [u for u in argv[1:] if u]
    manifest = os.path.join(REPO, FETCH_REL)
    recs = [json.loads(l) for l in open(manifest) if l.strip()]
    if units:
        recs = [r for r in recs if r.get("unit") in units]
    trees = {}
    for r in recs:
        if not r.get("ok"):
            continue
        if r.get("origin") not in ("github", "swh"):
            print("SKIP unknown origin %r: %s" % (r.get("origin"), r.get("unit")))
            continue
        trees.setdefault((r["repo"], r["commit"]), []).append(r)
    failures = 0
    for (repo, commit), members in sorted(trees.items()):
        if all(m.get("origin") == "swh" for m in members):
            dest = tree_dir(root, repo, commit)
            for r in members:
                fp = os.path.join(dest, r["path"])
                if os.path.exists(fp) and sha256_file(fp) == r["sha256"]:
                    print("ok %s %s" % (r["unit"], r["path"]))
                    continue
                print("fetch swh %s ..." % r["unit"])
                try:
                    fetch_swh_file(r["sha256"], fp)
                    print("ok %s %s" % (r["unit"], r["path"]))
                except Exception as e:
                    print("FAIL swh %s: %s" % (r["unit"], e))
                    failures += 1
            with open(os.path.join(dest, "PIN"), "w") as f:
                f.write("repo: %s\ncommit: %s\nurl: swh-single-file\n"
                        % (repo, commit))
            continue
        dest = tree_dir(root, repo, commit)
        pin = os.path.join(dest, "PIN")
        ok_pin = (os.path.exists(pin) and
                  ("commit: %s\n" % commit) in open(pin).read())
        if not ok_pin:
            print("fetch %s@%s ..." % (repo, commit))
            try:
                if os.path.isdir(dest):
                    import shutil
                    shutil.rmtree(dest)
                os.makedirs(dest, exist_ok=True)
                fetch_tree(repo, commit, dest)
            except Exception as e:
                print("FAIL fetch %s@%s: %s" % (repo, commit, e))
                failures += 1
                continue
        for r in members:
            p = os.path.join(dest, r["path"])
            if not os.path.exists(p):
                print("FAIL missing %s in %s@%s (unit %s)"
                      % (r["path"], repo, commit, r["unit"]))
                failures += 1
                continue
            got = sha256_file(p)
            if got != r["sha256"]:
                print("FAIL sha256 %s:\n  got  %s\n  want %s"
                      % (p, got, r["sha256"]))
                failures += 1
            else:
                print("ok %s %s" % (r["unit"], r["path"]))
    if failures:
        print("%d FAILURES" % failures)
        return 1
    print("CACHE OK: %d trees under %s" % (len(trees), root))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
