#!/usr/bin/env python3
# Copyright 2026 Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# SPDX-License-Identifier: Apache-2.0
"""Contract review: character-range comments on contract sources.

A local web page lists every tracked contract (CABOL, PasCard, AdaBasic,
Karda, CardaLog). The reviewer selects text and attaches a comment to that
range. Comments are stored as one JSON object per line, so a person or an
agent can read them and act on them.

Offsets are Unicode code points into the UTF-8 decoded file, end exclusive.
Lines and columns are 1-based. Each comment also keeps the quoted text and
some context, so it follows its text when the file changes.

Usage:
  python3 scripts/contract_review/contract_review.py serve [--port 8765] [--no-open]
  python3 scripts/contract_review/contract_review.py list [--all] [--file PATH] [--json]
  python3 scripts/contract_review/contract_review.py resolve CR-0001 --note "what was done"
  python3 scripts/contract_review/contract_review.py reopen CR-0001

Store (default lode/contract-review/):
  comments.jsonl   one comment per line; status is open, resolved or deleted
  reviewed.jsonl   one line per file marked reviewed, with the file hash
"""

import argparse
import hashlib
import json
import os
import subprocess
import sys
import threading
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path, PurePosixPath
from urllib.parse import parse_qs, urlsplit

EXTENSIONS = {
    ".cabol": "cabol",
    ".pascard": "pascard",
    ".abas": "adabasic",
    ".karda": "karda",
    ".clog": "cardalog",
}
LANGUAGE_DIRS = set(EXTENSIONS.values())
CONTEXT = 40          # characters of context kept on each side of a quote
RELATED_LIMIT = 16    # a larger candidate set is a folder, not one contract
STATUSES = ("open", "resolved")
FIELDS = (
    "id", "status", "file", "language",
    "start_line", "start_col", "end_line", "end_col", "start", "end",
    "quote", "body", "resolution", "prefix", "suffix",
    "file_sha256", "created_at", "updated_at", "resolved_at",
)


def language_of(path):
    """Language id for a contract path, or None when it is not a contract."""
    return EXTENSIONS.get(PurePosixPath(path).suffix)


def utc_now():
    return time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())


def sha256_hex(data):
    return hashlib.sha256(data).hexdigest()


# --- Anchors -----------------------------------------------------------------

def line_col(text, offset):
    """1-based (line, column) of a code-point offset."""
    line_start = text.rfind("\n", 0, offset) + 1
    return text.count("\n", 0, offset) + 1, offset - line_start + 1


def make_anchor(text, start, end):
    """Describe text[start:end]: position, quote, and context on both sides."""
    if not 0 <= start < end <= len(text):
        raise ValueError(f"range {start}..{end} is empty or outside the file")
    start_line, start_col = line_col(text, start)
    end_line, end_col = line_col(text, end)
    return {
        "start": start, "end": end,
        "start_line": start_line, "start_col": start_col,
        "end_line": end_line, "end_col": end_col,
        "quote": text[start:end],
        "prefix": text[max(0, start - CONTEXT):start],
        "suffix": text[end:end + CONTEXT],
    }


def _common_suffix(a, b):
    n = 0
    while n < min(len(a), len(b)) and a[-1 - n] == b[-1 - n]:
        n += 1
    return n


def _common_prefix(a, b):
    n = 0
    while n < min(len(a), len(b)) and a[n] == b[n]:
        n += 1
    return n


def locate(text, comment):
    """Find a comment's quote in the current text.

    Of all occurrences the one with the best surrounding context wins, then
    the one nearest the recorded position. A repeated quote such as `require`
    therefore stays on its own occurrence when lines are added above it.

    exact: the winner is at the recorded offsets.
    moved: the winner is elsewhere.
    orphaned: the quote is gone.
    """
    quote, start = comment["quote"], comment["start"]
    best, at = None, text.find(quote)
    while at != -1:
        score = (
            _common_suffix(text[:at], comment["prefix"])
            + _common_prefix(text[at + len(quote):], comment["suffix"]),
            -abs(at - start),
        )
        if best is None or score > best[0]:
            best = (score, at)
        at = text.find(quote, at + 1)
    if best is None:
        return {"state": "orphaned"}
    state = "exact" if best[1] == start else "moved"
    return {"state": state, **make_anchor(text, best[1], best[1] + len(quote))}


def related(path, paths):
    """Other contracts that belong to the same unit as `path`.

    A unit is one directory, or sibling language directories under one parent
    (`FC05/pascard/…`, `FC05/karda/…`). Files with the same stem win; without
    such files a small unit is returned whole.
    """
    here = PurePosixPath(path)
    if here.parent.name in LANGUAGE_DIRS:
        unit = here.parent.parent
        in_unit = lambda p: p.parent.parent == unit and p.parent.name in LANGUAGE_DIRS
    else:
        in_unit = lambda p: p.parent == here.parent
    candidates = [p for p in map(PurePosixPath, paths) if p != here and in_unit(p)]
    same_stem = [p for p in candidates if p.stem == here.stem]
    chosen = same_stem or (candidates if len(candidates) <= RELATED_LIMIT else [])
    return sorted(str(p) for p in chosen)


# --- Store -------------------------------------------------------------------

class Store:
    """Comments and reviewed marks as JSON lines, rewritten atomically."""

    def __init__(self, directory):
        self.directory = Path(directory)
        self._comments = self.directory / "comments.jsonl"
        self._reviewed = self.directory / "reviewed.jsonl"

    @staticmethod
    def _read(path):
        if not path.exists():
            return []
        return [json.loads(line) for line in path.read_text("utf-8").splitlines() if line.strip()]

    def _write(self, path, rows):
        self.directory.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".jsonl.tmp")
        tmp.write_text("".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rows), "utf-8")
        os.replace(tmp, path)

    def _all(self):
        return self._read(self._comments)

    def _save(self, rows):
        rows = [{field: row.get(field) for field in FIELDS} for row in rows]
        self._write(self._comments, sorted(rows, key=lambda r: (r["file"], r["start"], r["id"])))

    def comments(self):
        """Live comments (open and resolved), ordered by file and position."""
        return [c for c in self._all() if c["status"] != "deleted"]

    def add(self, file, text, start, end, body):
        if not body.strip():
            raise ValueError("a comment needs text")
        rows = self._all()
        number = max((int(r["id"].split("-")[1]) for r in rows), default=0) + 1
        now = utc_now()
        comment = {
            "id": f"CR-{number:04d}", "status": "open", "file": file,
            "language": language_of(file), **make_anchor(text, start, end),
            "body": body.strip(), "resolution": None,
            "file_sha256": sha256_hex(text.encode("utf-8")),
            "created_at": now, "updated_at": now, "resolved_at": None,
        }
        self._save(rows + [comment])
        return comment

    def update(self, comment_id, body=None, status=None, resolution=None):
        rows = self._all()
        comment = next((r for r in rows if r["id"] == comment_id and r["status"] != "deleted"), None)
        if comment is None:
            raise KeyError(comment_id)
        if body is not None:
            if not body.strip():
                raise ValueError("a comment needs text")
            comment["body"] = body.strip()
        if status is not None:
            if status not in STATUSES:
                raise ValueError(f"status must be one of {', '.join(STATUSES)}")
            comment["status"] = status
            comment["resolved_at"] = utc_now() if status == "resolved" else None
        if resolution is not None:
            comment["resolution"] = resolution.strip() or None
        comment["updated_at"] = utc_now()
        self._save(rows)
        return comment

    def delete(self, comment_id):
        """Hide a comment. The line stays, so its id is never used again."""
        rows = self._all()
        comment = next((r for r in rows if r["id"] == comment_id and r["status"] != "deleted"), None)
        if comment is None:
            raise KeyError(comment_id)
        comment["status"], comment["updated_at"] = "deleted", utc_now()
        self._save(rows)

    def reviewed(self):
        return {r["file"]: r for r in self._read(self._reviewed)}

    def set_reviewed(self, file, sha256):
        """Mark `file` reviewed at `sha256`; None removes the mark."""
        marks = self.reviewed()
        marks.pop(file, None)
        if sha256 is not None:
            marks[file] = {"file": file, "sha256": sha256, "at": utc_now()}
        self._write(self._reviewed, [marks[f] for f in sorted(marks)])


# --- Repository --------------------------------------------------------------

def git_tracked(root):
    out = subprocess.run(["git", "ls-files", "-z"], cwd=root, check=True, capture_output=True)
    return [p for p in out.stdout.decode("utf-8").split("\0") if p]


class Repo:
    """The tracked contract files under `root`."""

    def __init__(self, root, lister=None):
        self.root = Path(root)
        self.lister = lister or (lambda: git_tracked(self.root))

    def contracts(self):
        return sorted(p for p in self.lister() if language_of(p) and (self.root / p).is_file())

    def read(self, path, listed=None):
        """(text, sha256) of a listed contract. KeyError for any other path.

        `listed` is an earlier `contracts()` result, to save a second listing.
        """
        if path not in (self.contracts() if listed is None else listed):
            raise KeyError(path)
        data = (self.root / path).read_bytes()
        return data.decode("utf-8", errors="replace"), sha256_hex(data)


def with_anchor(comment, text):
    return {**comment, "anchor": locate(text, comment)}


def anchored_comments(repo, store, include_resolved=True, only_file=None):
    """Comments with their current anchor; a missing file gives `orphaned`."""
    listed, texts, rows = repo.contracts(), {}, []
    for comment in store.comments():
        if only_file and comment["file"] != only_file:
            continue
        if comment["status"] == "resolved" and not include_resolved:
            continue
        if comment["file"] not in texts:
            try:
                texts[comment["file"]] = repo.read(comment["file"], listed)[0]
            except KeyError:
                texts[comment["file"]] = None
        text = texts[comment["file"]]
        rows.append(with_anchor(comment, text) if text is not None
                    else {**comment, "anchor": {"state": "orphaned"}})
    return rows


# --- HTTP --------------------------------------------------------------------

class HttpError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


def make_server(repo, store, port):
    """A localhost server for the review page and its JSON API."""
    lock = threading.Lock()
    page = Path(__file__).with_name("index.html")

    def files():
        marks, counts = store.reviewed(), {}
        for comment in store.comments():
            entry = counts.setdefault(comment["file"], {"open": 0, "resolved": 0})
            entry[comment["status"]] += 1
        rows = []
        for path in repo.contracts():
            review = "unreviewed"
            if path in marks:
                current = sha256_hex((repo.root / path).read_bytes())
                review = "reviewed" if current == marks[path]["sha256"] else "changed"
            rows.append({"path": path, "language": language_of(path), "review": review,
                         **counts.get(path, {"open": 0, "resolved": 0})})
        return {"files": rows}

    def file(path):
        listed = repo.contracts()
        text, digest = repo.read(path, listed)
        mark = store.reviewed().get(path)
        return {
            "path": path, "language": language_of(path), "text": text, "sha256": digest,
            "comments": [with_anchor(c, text) for c in store.comments() if c["file"] == path],
            "related": related(path, listed),
            "review": "unreviewed" if mark is None
                      else "reviewed" if mark["sha256"] == digest else "changed",
        }

    def add_comment(body):
        path = body.get("path", "")
        text, _ = repo.read(path)
        start, end = int(body.get("start")), int(body.get("end"))
        if text[start:end] != body.get("quote"):
            raise HttpError(409, "the file changed on disk; reload it and select again")
        return store.add(path, text, start, end, body.get("body") or "")

    def set_reviewed(body):
        path = body.get("path", "")
        _, digest = repo.read(path)
        store.set_reviewed(path, digest if body.get("reviewed") else None)
        return {"ok": True}

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *_):  # keep the terminal quiet
            pass

        def reply(self, status, payload, content_type="application/json; charset=utf-8"):
            data = payload if isinstance(payload, bytes) else json.dumps(payload).encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", content_type)
            self.send_header("Content-Length", str(len(data)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(data)

        def body(self):
            length = int(self.headers.get("Content-Length") or 0)
            if not 0 < length <= 1_000_000:
                raise HttpError(400, "a JSON body of at most 1 MB is required")
            return json.loads(self.rfile.read(length))

        def dispatch(self, method):
            url = urlsplit(self.path)
            parts = [p for p in url.path.split("/") if p]
            # Only this page may talk to the server: the Host check stops DNS
            # rebinding, and the custom header stops cross-site form posts.
            port_now = self.server.server_address[1]
            if self.headers.get("Host") not in (f"127.0.0.1:{port_now}", f"localhost:{port_now}"):
                raise HttpError(403, "unexpected Host header")
            if method != "GET" and self.headers.get("X-Contract-Review") != "1":
                raise HttpError(403, "missing X-Contract-Review header")
            if method == "GET" and not parts:
                return 200, page.read_bytes(), "text/html; charset=utf-8"
            if method == "GET" and parts == ["api", "files"]:
                return 200, files()
            if method == "GET" and parts == ["api", "file"]:
                return 200, file(parse_qs(url.query).get("path", [""])[0])
            if method == "POST" and parts == ["api", "comments"]:
                return 201, add_comment(self.body())
            if method == "POST" and parts[:2] == ["api", "comments"] and len(parts) == 3:
                body = self.body()
                return 200, store.update(parts[2], body.get("body"), body.get("status"),
                                         body.get("resolution"))
            if method == "DELETE" and parts[:2] == ["api", "comments"] and len(parts) == 3:
                store.delete(parts[2])
                return 200, {"ok": True}
            if method == "POST" and parts == ["api", "reviewed"]:
                return 200, set_reviewed(self.body())
            raise HttpError(404, "no such route")

        def handle_method(self, method):
            try:
                with lock:
                    result = self.dispatch(method)
            except HttpError as error:
                result = error.status, {"error": str(error)}
            except KeyError as error:
                result = 404, {"error": f"not found: {error.args[0]}"}
            except (ValueError, TypeError) as error:
                result = 400, {"error": str(error)}
            self.reply(*result)

        def do_GET(self):
            self.handle_method("GET")

        def do_POST(self):
            self.handle_method("POST")

        def do_DELETE(self):
            self.handle_method("DELETE")

    return ThreadingHTTPServer(("127.0.0.1", port), Handler)


# --- Command line ------------------------------------------------------------

def print_comment(row):
    anchor = row["anchor"]
    where = (f"{anchor['start_line']}:{anchor['start_col']}-{anchor['end_line']}:{anchor['end_col']}"
             if anchor["state"] != "orphaned"
             else f"{row['start_line']}:{row['start_col']}-{row['end_line']}:{row['end_col']}")
    print(f"{row['id']} [{row['status']}] {row['file']} {where} ({anchor['state']})")
    for line in row["quote"].splitlines() or [""]:
        print(f"  > {line}")
    for line in row["body"].splitlines():
        print(f"  {line}")
    if row.get("resolution"):
        print(f"  resolution: {row['resolution']}")
    print()


def main(argv=None, lister=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--root", default=Path(__file__).resolve().parents[2],
                        help="repository root (default: this checkout)")
    parser.add_argument("--store", help="store directory (default: ROOT/lode/contract-review)")
    commands = parser.add_subparsers(dest="command", required=True)
    serve = commands.add_parser("serve", help="start the review page on localhost")
    serve.add_argument("--port", type=int, default=8765)
    serve.add_argument("--no-open", action="store_true", help="do not open a browser")
    listing = commands.add_parser("list", help="print comments with their current position")
    listing.add_argument("--all", action="store_true", help="include resolved comments")
    listing.add_argument("--file", help="only comments on this path")
    listing.add_argument("--json", action="store_true", help="one JSON object per line")
    resolve = commands.add_parser("resolve", help="mark a comment resolved")
    resolve.add_argument("id")
    resolve.add_argument("--note", required=True, help="what was done about the comment")
    reopen = commands.add_parser("reopen", help="mark a comment open again")
    reopen.add_argument("id")
    args = parser.parse_args(argv)

    root = Path(args.root)
    repo = Repo(root, lister)
    store = Store(args.store or root / "lode" / "contract-review")

    if args.command == "serve":
        server = make_server(repo, store, args.port)
        url = f"http://127.0.0.1:{server.server_address[1]}/"
        print(f"Contract review: {url}  (comments in {store.directory}; Ctrl-C stops)")
        if not args.no_open:
            webbrowser.open(url)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            print()
        return 0
    if args.command == "list":
        for row in anchored_comments(repo, store, args.all, args.file):
            if args.json:
                print(json.dumps(row, ensure_ascii=False))
            else:
                print_comment(row)
        return 0
    try:
        if args.command == "resolve":
            store.update(args.id, status="resolved", resolution=args.note)
        else:
            store.update(args.id, status="open")
    except KeyError:
        print(f"no such comment: {args.id}", file=sys.stderr)
        return 1
    print(f"{args.id} is {'resolved' if args.command == 'resolve' else 'open'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
