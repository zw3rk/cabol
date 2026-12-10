#!/usr/bin/env python3
"""Wave 4a-2 gate: -O1 vs -O3 verdict parity on the v3-bench batteries.

For each Cardano_ir sibling (PasCard, AdaBasic, Karda, CardaLog) and
each v3-bench workload (auction, vesting, escrow, minting):

  * compile at -O1 --source-map and -O3 --source-map;
  * assert both compiles succeed with no BE-UPLC-DEPTH refusal (the
    depth-rescue ladder's failure signal; a rescue regression either
    refuses or leaves program_nesting_depth > 1024, both asserted);
  * assert program_nesting_depth (mirroring
    Cabol_uplc.Optimize.term_nesting_depth over the emitted UPLC text)
    is <= 1024 for every artifact;
  * assert the Source Map v3 sidecar validates against the emitted
    UPLC text (the Python mirror of
    Source_map_v3_reader.validate_generated_text);
  * evaluate every workload vector at both levels and assert
    -O3 == -O1 == expected (62 verdicts per sibling, 248 total).

Usage: python3 scripts/check_v3_bench_o1_parity.py [--workers N]
Exit code 0 iff every assertion holds.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "comparison" / "v3-bench"))
sys.path.insert(0, str(REPO / "scripts"))

import run_bench  # noqa: E402
import vectors  # noqa: E402
from cost import evaluate as ev  # noqa: E402

SIBLINGS = ["pascard", "adabasic", "karda", "cardalog"]
MAX_DEPTH = 1024


# ------------------------------------------------------------------ #
# UPLC textual nesting depth (mirror of Optimize.term_nesting_depth) #
# ------------------------------------------------------------------ #

def _tokens(text):
    toks, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c.isspace():
            i += 1
        elif c in "()[]":
            toks.append(c)
            i += 1
        elif c == '"':
            j = i + 1
            while j < n:
                if text[j] == "\\":
                    j += 2
                    continue
                if text[j] == '"':
                    break
                j += 1
            toks.append(text[i:j + 1])
            i = j + 1
        else:
            j = i
            while j < n and not text[j].isspace() and text[j] not in "()[]":
                j += 1
            toks.append(text[i:j])
            i = j
    return toks


class _Parser:
    def __init__(self, toks):
        self.toks = toks
        self.i = 0

    def peek(self):
        return self.toks[self.i] if self.i < len(self.toks) else None

    def next(self):
        t = self.toks[self.i]
        self.i += 1
        return t

    def expect(self, t):
        got = self.next()
        assert got == t, f"expected {t!r}, got {got!r}"

    def term(self):
        """Nesting depth of one UPLC term."""
        t = self.peek()
        if t == "[":
            # Application spine: [f a b ...] folds left over Apply nodes.
            self.next()
            depth = self.term()
            while self.peek() != "]":
                depth = 1 + max(depth, self.term())
            self.next()
            return depth
        if t == "(":
            self.next()
            head = self.peek()
            if head == "lam":
                self.next(); self.next()  # lam, var
                d = self.term(); self.expect(")")
                return 1 + d
            if head in ("force", "delay"):
                self.next()
                d = self.term(); self.expect(")")
                return 1 + d
            if head == "case":
                self.next()
                depth = self.term()
                while self.peek() != ")":
                    depth = max(depth, self.term())
                self.next()
                return 1 + depth
            if head == "constr":
                self.next(); self.next()  # constr, tag
                depth = 0
                while self.peek() != ")":
                    depth = max(depth, self.term())
                self.next()
                return 1 + depth
            if head == "con":
                return self.constant()
            if head == "builtin":
                self.next(); self.next(); self.expect(")")
                return 0
            if head == "error":
                self.next(); self.expect(")")
                return 0
            # Grouped single term.
            d = self.term()
            self.expect(")")
            return d
        # Bare variable / atom leaf.
        self.next()
        return 0

    def _skip_group(self, open_tok, close_tok):
        """Consume a balanced group; return its atom tokens."""
        self.expect(open_tok)
        atoms = []
        depth = 1
        other_open = "[" if open_tok == "(" else "("
        other_close = "]" if open_tok == "(" else ")"
        while depth > 0:
            t = self.next()
            if t == open_tok or t == other_open:
                depth += 1
            elif t == close_tok or t == other_close:
                depth -= 1
            else:
                atoms.append(t)
        return atoms

    def constant(self):
        # The enclosing "(" was already consumed by term().
        self.expect("con")
        if self.peek() == "(":
            type_atoms = self._skip_group("(", ")")
        else:
            type_atoms = [self.next()]
        payload_depth = self._data()
        self.expect(")")
        is_list_or_pair = bool(type_atoms) and type_atoms[0] in ("list", "pair")
        if is_list_or_pair:
            return max(len(type_atoms), 1) + payload_depth
        return 1

    def _data(self):
        t = self.peek()
        if t == "(":
            self.next()
            head = self.next()
            if head == ")":
                return 0
            if head in ("list", "map"):
                self.expect("[")
                d = 0
                while self.peek() != "]":
                    d = max(d, self._data())
                self.next(); self.expect(")")
                return 1 + d
            if head == "pair":
                d = max(self._data(), self._data())
                self.expect(")")
                return 1 + d
            # (i 5) (b "...") (constr ...) etc: consume to matching paren.
            d = 0
            while self.peek() != ")":
                d = max(d, self._data())
            self.next()
            return d
        if t == "[":
            self.next()
            d = 0
            while self.peek() != "]":
                d = max(d, self._data())
            self.next()
            return d
        self.next()
        return 0


def program_nesting_depth(uplc_text: str) -> int:
    p = _Parser(_tokens(uplc_text))
    p.expect("("); p.expect("program")
    p.next()  # version
    depth = p.term()
    p.expect(")")
    return 1 + depth


# ------------------------------------------------------------------ #
# Source Map v3 validation (mirror of validate_generated_text)       #
# ------------------------------------------------------------------ #

_B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"


def _decode_vlq_segment(seg):
    vals, shift, acc = [], 0, 0
    for ch in seg:
        digit = _B64.index(ch)
        acc |= (digit & 31) << shift
        if digit & 32:
            shift += 5
            continue
        vals.append(-(acc >> 1) if acc & 1 else acc >> 1)
        shift, acc = 0, 0
    assert shift == 0, "truncated VLQ"
    return vals


def validate_generated_text(generated_text: str, map_text: str) -> None:
    """Raise AssertionError unless [map_text] is a valid Source Map v3
    for [generated_text] (generated columns within their lines, source
    indices/lines/cols in range, names resolvable)."""
    doc = json.loads(map_text)
    assert doc.get("version") == 3, "source map version != 3"
    sources = doc.get("sources") or []
    names = doc.get("names") or []
    mappings = doc.get("mappings")
    assert isinstance(mappings, str), "missing mappings"
    gen_lines = generated_text.split("\n")
    src_lines = []
    contents = doc.get("sourcesContent")
    for i, _ in enumerate(sources):
        text = contents[i] if contents and i < len(contents) else None
        src_lines.append(text.split("\n") if isinstance(text, str) else None)
    prev_src = prev_sline = prev_scol = prev_name = 0
    for glineno, line in enumerate(mappings.split(";")):
        if glineno >= len(gen_lines):
            raise AssertionError("mapping for generated line out of range")
        gen_len = len(gen_lines[glineno])
        prev_gcol = 0
        if not line:
            continue
        for seg in line.split(","):
            if not seg:
                continue
            fields = _decode_vlq_segment(seg)
            assert len(fields) in (1, 4, 5), f"bad segment arity {len(fields)}"
            prev_gcol += fields[0]
            assert 0 <= prev_gcol <= gen_len, (
                f"generated column {prev_gcol} beyond line {glineno} "
                f"(len {gen_len})")
            if len(fields) >= 4:
                prev_src += fields[1]
                prev_sline += fields[2]
                prev_scol += fields[3]
                assert 0 <= prev_src < len(sources), "source index out of range"
                if src_lines[prev_src] is not None:
                    ok = 0 <= prev_sline < len(src_lines[prev_src]) and \
                        prev_scol <= len(src_lines[prev_src][prev_sline])
                    assert ok, "original position out of range"
                if len(fields) == 5:
                    prev_name += fields[4]
                    assert 0 <= prev_name < len(names), "name index out of range"


# ------------------------------------------------------------------ #
# Parity driver                                                      #
# ------------------------------------------------------------------ #

def compile_at(lang, workload, level, out_dir: Path):
    src = REPO / "comparison" / "v3-bench" / "contracts" / lang.key / \
        f"{workload}{lang.ext}"
    assert src.is_file(), f"missing source {src}"
    exe = run_bench.sibling_exe(lang, None)
    uplc = out_dir / f"{lang.key}-{workload}-O{level}.uplc"
    map_path = uplc.with_suffix(uplc.suffix + ".map")
    if lang.key == "karda":
        map_args = ["--map-output", str(map_path)]
    else:
        map_args = ["--source-map"]
    proc = subprocess.run(
        [str(exe), "compile", f"-O{level}", *map_args,
         str(src), "-o", str(uplc)],
        cwd=REPO, capture_output=True, timeout=300)
    stderr = proc.stderr.decode("utf-8", "replace")
    assert proc.returncode == 0 and uplc.is_file(), (
        f"{lang.key}/{workload} -O{level} compile failed: "
        f"{(stderr or proc.stdout.decode('utf-8', 'replace'))[-600:]}")
    assert "BE-UPLC-DEPTH" not in stderr, (
        f"{lang.key}/{workload} -O{level}: depth refusal (rescue ladder "
        f"exhausted): {stderr[-400:]}")
    text = uplc.read_text()
    depth = program_nesting_depth(text)
    assert depth <= MAX_DEPTH, (
        f"{lang.key}/{workload} -O{level}: program_nesting_depth "
        f"{depth} > {MAX_DEPTH}")
    smap = uplc.with_suffix(uplc.suffix + ".map")
    assert smap.is_file(), f"{lang.key}/{workload} -O{level}: no .map sidecar"
    validate_generated_text(text, smap.read_text())
    return uplc, depth


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--workers", type=int, default=4)
    args = ap.parse_args()
    pluc = ev.resolve_pluc() if hasattr(ev, "resolve_pluc") else "pluc"
    print(f"pluc: {pluc}")
    failures = []
    total = 0
    with tempfile.TemporaryDirectory(prefix="w4a2-parity-") as td:
        out_dir = Path(td)
        for key in SIBLINGS:
            lang = run_bench.LANG_BY_KEY[key]
            sibling_total = 0
            for workload in run_bench.WORKLOADS:
                compiled = {}
                for level in (1, 3):
                    uplc, depth = compile_at(lang, workload, level, out_dir)
                    compiled[level] = uplc
                    print(f"{key}/{workload} -O{level}: depth={depth} "
                          f"source-map=valid")
                vecs = vectors.WORKLOADS[workload]()

                def check(vec, level, uplc=compiled):
                    r = ev.evaluate_arg(
                        uplc[level], vectors.C.render_arg(vec.ctx),
                        pluc=pluc, timeout=120)
                    return r["verdict"]

                with ThreadPoolExecutor(max_workers=args.workers) as pool:
                    verdicts = {}
                    futs = {}
                    for level in (1, 3):
                        for vec in vecs:
                            futs[(level, vec.name)] = pool.submit(
                                check, vec, level)
                    for (level, name), fut in futs.items():
                        verdicts[(level, name)] = fut.result()
                for vec in vecs:
                    expected = "accept" if vec.accept else "reject"
                    v1 = verdicts[(1, vec.name)]
                    v3 = verdicts[(3, vec.name)]
                    sibling_total += 1
                    total += 1
                    if not (v1 == v3 == expected):
                        failures.append(
                            f"{key}/{workload}/{vec.name}: "
                            f"-O1={v1} -O3={v3} expected={expected}")
            print(f"{key}: {sibling_total}/{sibling_total} parity verdicts")
    per_sibling = 62
    if failures:
        print(f"\nPARITY FAILURES ({len(failures)}):")
        for f in failures:
            print(f"  {f}")
        return 1
    print(f"\n62/62 verdict parity per sibling "
          f"({4 * per_sibling} total): -O3 == -O1 == expected for every "
          f"vector; all depths <= {MAX_DEPTH}; no BE-UPLC-DEPTH refusals; "
          f"all Source Map v3 sidecars valid.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
