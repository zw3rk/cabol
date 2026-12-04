#!/usr/bin/env python3
"""One-shot corpus converter: flat LINKAGE 01s → nested ScriptContext.

CABOL was not released; this is a breaking rewrite of the LINKAGE ABI.

A V3 script is one [lam ctx] over
  ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo].

Old corpus used three (or two) top-level 01s. New shape:

  01 SCRIPT-CONTEXT.
     05 <TxInfo>.
     05 <Redeemer>.
     05 SCRIPT-INFO.          (omitted when there is no purpose payload)
        10 <Datum/Certificate>.

Extra 01s that are not roles stay extra (SELECT REFERENCE-INPUT).

Midnight LINKAGE is a real parameter list and is left alone.
Already-nested SCRIPT-CONTEXT blocks are left alone.
"""

from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass
from pathlib import Path

LEVELS = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 49, 66, 77, 88]
FIXED_LEVELS = {66, 77, 88}

ROLE_01 = re.compile(
    r"^([ \t]*)(01)([ \t]+)([A-Z][A-Z0-9-]*|%s)([ \t]*\.[ \t]*.*)?$",
    re.MULTILINE,
)
STOP_RE = re.compile(
    r"^(?P<indent>[ \t]*)(?P<tok>PROCEDURE DIVISION|VERIFICATION DIVISION)\.",
    re.MULTILINE,
)
LINKAGE_RE = re.compile(r"LINKAGE SECTION\.", re.MULTILINE)
LEVEL_LINE = re.compile(r"^([ \t]*)(\d{2})([ \t]+)", re.MULTILINE)
PURPOSE_RE = re.compile(
    r"SCRIPT-PURPOSE\.\s*(SPENDING|MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING)",
    re.IGNORECASE,
)
MIDNIGHT_RE = re.compile(r"COMPILER-TARGET\.\s*MIDNIGHT-ZKIR-V1", re.IGNORECASE)


def bump_level(n: int, steps: int) -> int:
    if n in FIXED_LEVELS:
        return n
    try:
        i = LEVELS.index(n)
    except ValueError:
        new = n + 5 * steps
        while new in FIXED_LEVELS:
            new -= 5
        return new
    # DEF-G-11: never land ON a pinned level {66,77,88} — step over them and
    # leave the level unchanged when only pinned levels remain above.
    j = min(i + steps, len(LEVELS) - 1)
    while j > i and LEVELS[j] in FIXED_LEVELS:
        j -= 1
    if LEVELS[j] in FIXED_LEVELS:
        return n
    return LEVELS[j]


def bump_text(text: str, steps: int) -> str:
    def repl(m: re.Match[str]) -> str:
        n = int(m.group(2))
        return f"{m.group(1)}{bump_level(n, steps):02d}{m.group(3)}"

    return LEVEL_LINE.sub(repl, text)


def classify_name(name: str) -> str | None:
    n = name.upper().rstrip(".")
    if n in ("FILLER", "%S"):
        return None
    if n.endswith("-DATUM") or n == "DATUM":
        return "payload"
    if n.endswith("-CERTIFICATE") or n == "CERTIFICATE":
        return "payload"
    if n.endswith("-REDEEMER") or n == "REDEEMER":
        return "redeemer"
    if n.endswith("-TRANSACTION") or n == "TRANSACTION":
        return "txinfo"
    if n.endswith("-CONTEXT") or n == "CONTEXT":
        return "txinfo"
    if n in ("D",):
        return "payload"
    if n in ("R",):
        return "redeemer"
    if n in ("C",):
        return "txinfo"
    return None


@dataclass
class Group:
    name: str
    indent: str
    header: str
    body: str  # includes header line
    role: str | None  # payload/redeemer/txinfo/extra/None


def split_groups(block: str) -> tuple[str, list[Group], str]:
    """Split a LINKAGE body into prefix, 01 groups, suffix (%s / comments)."""
    lines = block.splitlines(keepends=True)
    starts: list[int] = []
    metas: list[tuple[str, str, str]] = []  # indent, name, headerline
    for i, line in enumerate(lines):
        m = ROLE_01.match(line.rstrip("\n"))
        if m:
            starts.append(i)
            metas.append((m.group(1), m.group(4), line))
    if not starts:
        return block, [], ""

    # Comments/blanks immediately before a 01 belong to that group.
    def group_start(idx: int, prev_end: int) -> int:
        j = starts[idx]
        if idx == 0:
            return j
        k = j
        while k > prev_end:
            prev = lines[k - 1]
            stripped = prev.strip()
            if stripped.startswith("*") or stripped.startswith("*>"):
                k -= 1
            else:
                break
        return k

    groups: list[Group] = []
    prefix_end = group_start(0, 0)
    prefix = "".join(lines[:prefix_end])
    for i, (indent, name, header) in enumerate(metas):
        prev_end = prefix_end if i == 0 else starts[i - 1] + 1
        # previous group's body ended at starts[i]; attach pre-comments
        g0 = group_start(i, prev_end if i else prefix_end)
        g1 = starts[i + 1] if i + 1 < len(starts) else len(lines)
        # If this is the last group, peel a suffix of %s / blank / comments
        # that sit after the group's own entries.
        body_lines = lines[g0:g1]
        suffix_from_last = []
        if i + 1 == len(starts):
            # Walk back trailing blank / %s / comments that are not indented
            # children of this 01.
            while body_lines:
                last = body_lines[-1]
                stripped = last.strip()
                if stripped == "":
                    suffix_from_last.append(body_lines.pop())
                    continue
                if stripped in ("%s", "%s\n") or stripped == "%s":
                    suffix_from_last.append(body_lines.pop())
                    continue
                # Don't steal PIC/level lines
                break
            suffix_from_last.reverse()
        body = "".join(body_lines)
        groups.append(
            Group(
                name=name,
                indent=indent,
                header=header,
                body=body,
                role=classify_name(name),
            )
        )
    suffix = "".join(suffix_from_last) if starts else ""
    return prefix, groups, suffix


def purpose_of(window: str) -> str | None:
    m = PURPOSE_RE.search(window)
    return m.group(1).upper() if m else None


def assign_roles(groups: list[Group], purpose: str | None) -> None:
    """Fill remaining roles. Suffix wins; leftover last-N by purpose."""
    taken = {g.role for g in groups if g.role in ("payload", "redeemer", "txinfo")}
    if purpose == "MINTING":
        slot_roles = ["redeemer", "txinfo"]
    else:
        slot_roles = ["payload", "redeemer", "txinfo"]
    missing = [r for r in slot_roles if r not in taken]

    interpolations = [g for g in groups if g.role is None and g.name == "%s"]
    for g, role in zip(interpolations, missing):
        g.role = role
        taken.add(role)

    leftover = [g for g in groups if g.role is None]
    need = [r for r in slot_roles if r not in taken]
    k = len(need)
    if k and leftover:
        extras, roles = leftover[:-k], leftover[-k:]
        for g in extras:
            g.role = "extra"
        for g, role in zip(roles, need):
            g.role = role
            taken.add(role)
    for g in groups:
        if g.role is None:
            g.role = "extra"


def already_nested(block: str) -> bool:
    ones = re.findall(r"^[ \t]*01[ \t]+([A-Z0-9%-]+)", block, re.MULTILINE)
    if not ones:
        return False
    if ones[0].upper().rstrip(".") != "SCRIPT-CONTEXT":
        return False
    return bool(re.search(r"^[ \t]*05[ \t]+", block, re.MULTILINE))


def child_body(group: Group, steps: int) -> str:
    """Drop the 01 header, bump remaining levels, keep comments."""
    lines = group.body.splitlines(keepends=True)
    # Remove the 01 header line (first ROLE_01 match)
    out: list[str] = []
    dropped = False
    for line in lines:
        if not dropped and ROLE_01.match(line.rstrip("\n")):
            dropped = True
            continue
        out.append(line)
    return bump_text("".join(out), steps)


def emit_slot(indent: str, name: str, group: Group | None, steps: int) -> str:
    pic = " PIC X(1)" if group is None else ""
    header = f"{indent}05 {name}{pic}.\n"
    if group is None:
        return header
    kids = child_body(group, steps)
    if kids.startswith("\n"):
        kids = kids.lstrip("\n")
    return header + kids


def convert_block(block: str, window: str) -> str | None:
    if already_nested(block):
        return None
    prefix, groups, suffix = split_groups(block)
    if not groups:
        return None
    # Don't wrap a lone already-correct SCRIPT-CONTEXT with no sibling 01s
    # and no role 01s — but do wrap a lone TRANSACTION 01.
    assign_roles(groups, purpose_of(window))
    by_role = {role: [] for role in ("payload", "redeemer", "txinfo", "extra")}
    for g in groups:
        by_role.setdefault(g.role or "extra", []).append(g)

    if not any(by_role[r] for r in ("payload", "redeemer", "txinfo")):
        return None

    indent = groups[0].indent
    tx = by_role["txinfo"][0] if by_role["txinfo"] else None
    rdr = by_role["redeemer"][0] if by_role["redeemer"] else None
    payload = by_role["payload"][0] if by_role["payload"] else None
    extras = by_role["extra"]

    tx_name = tx.name if tx else "FILLER"
    rdr_name = rdr.name if rdr else "FILLER"
    if tx_name.upper() == "SCRIPT-CONTEXT":
        tx_name = "SCRIPT-TRANSACTION"

    parts: list[str] = []
    if prefix:
        parts.append(prefix if prefix.endswith("\n") else prefix + "\n")
    parts.append(f"{indent}01 SCRIPT-CONTEXT.\n")
    parts.append(emit_slot(indent, tx_name, tx, 1))
    parts.append(emit_slot(indent, rdr_name, rdr, 1))
    if payload is not None:
        parts.append(f"{indent}05 SCRIPT-INFO.\n")
        payload_children = child_body(payload, 2)
        if payload_children.startswith("\n"):
            payload_children = payload_children.lstrip("\n")
        parts.append(f"{indent}10 {payload.name}.\n")
        parts.append(payload_children)
    for extra in extras:
        parts.append(extra.body if extra.body.endswith("\n") or extra.body == "" else extra.body + "\n")
    if suffix:
        parts.append(suffix)
    return "".join(parts)


def convert_text(text: str) -> tuple[str, int]:
    count = 0
    out: list[str] = []
    pos = 0
    for m in LINKAGE_RE.finditer(text):
        start = m.end()
        # Keep "LINKAGE SECTION."
        out.append(text[pos : start])
        prog_start = text.rfind("IDENTIFICATION DIVISION", 0, m.start())
        window = (
            text[prog_start : m.start()]
            if prog_start >= 0
            else text[max(0, m.start() - 800) : m.start()]
        )
        rest = text[start:]
        stop = STOP_RE.search(rest)
        if not stop:
            pos = start
            continue
        block = rest[: stop.start()]
        # Midnight: real parameters, not ScriptContext.
        if MIDNIGHT_RE.search(window):
            pos = start
            continue
        converted = convert_block(block, window)
        if converted is None:
            pos = start
            continue
        # Preserve a leading newline after LINKAGE SECTION.
        if block.startswith("\n") and not converted.startswith("\n"):
            converted = "\n" + converted
        out.append(converted)
        count += 1
        pos = start + stop.start()
    out.append(text[pos:])
    return "".join(out), count


QUOTED_ROLE = re.compile(
    r'^(\s*")(01 )([A-Z][A-Z0-9-]+)(\.[^"]*"\s*;?\s*)$'
)


def convert_quoted_linkage_lists(text: str) -> tuple[str, int]:
    """Convert consecutive `"01 FOO-DATUM.";` string-list embeddings."""
    lines = text.splitlines(keepends=True)
    i = 0
    count = 0
    out: list[str] = []
    while i < len(lines):
        if 'LINKAGE SECTION.' in lines[i] and '"' in lines[i]:
            # Gather subsequent quoted COBOL lines until PROCEDURE or blank code
            j = i + 1
            chunk = [lines[i]]
            while j < len(lines):
                if "PROCEDURE DIVISION" in lines[j]:
                    break
                chunk.append(lines[j])
                j += 1
            # Reconstruct COBOL from quoted strings
            cob_lines = []
            ok = True
            for raw in chunk[1:]:
                s = raw.strip()
                if not s.startswith('"'):
                    ok = False
                    break
                # "FOO"; or "FOO."
                inner = s
                if inner.endswith(";"):
                    inner = inner[:-1].rstrip()
                if not (inner.startswith('"') and inner.endswith('"')):
                    ok = False
                    break
                cob_lines.append(inner[1:-1])
            if ok and any(re.match(r"01\s+\S+", ln) for ln in cob_lines):
                block = "\n".join(cob_lines) + "\n"
                # Skip midnight / already nested
                window_start = max(0, i - 40)
                window = "".join(lines[window_start:i])
                if not MIDNIGHT_RE.search(window) and not already_nested(block):
                    converted = convert_block(block, window + "SCRIPT-PURPOSE. SPENDING.\n")
                    if converted is not None:
                        indent_m = re.match(r"(\s*)", chunk[1] if len(chunk) > 1 else "")
                        qindent = indent_m.group(1) if indent_m else "          "
                        new_quoted = []
                        for cl in converted.splitlines():
                            new_quoted.append(f'{qindent}"{cl}";\n')
                        out.append(lines[i])
                        out.extend(new_quoted)
                        count += 1
                        i = j
                        continue
        out.append(lines[i])
        i += 1
    return "".join(out), count


SKIP_PATH_PARTS = {
    "SCRATCH",
    "_build",
    "_build_final",
    "node_modules",
    "family-expose-2026-08-08",
}


def should_skip_path(path: Path) -> bool:
    parts = set(path.parts)
    if parts & SKIP_PATH_PARTS:
        return True
    # DEF-G-11: the _build_iso* variants are generated trees too.
    if any(p.startswith("_build_iso") for p in parts):
        return True
    if path.name == "test_validation.ml":
        return True  # keeps the intentional flat-three LINK004 fixture
    return False


def process_file(path: Path, dry_run: bool) -> int:
    try:
        text = path.read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError):
        return 0
    new, n = convert_text(text)
    n2 = 0
    if path.suffix == ".ml":
        new, n2 = convert_quoted_linkage_lists(new)
    if n + n2 == 0 or new == text:
        return 0
    if not dry_run:
        path.write_text(new, encoding="utf-8")
    print(f"{path}: {n + n2} LINKAGE block(s)")
    return n + n2


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("paths", nargs="+")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()
    total = 0
    files = 0
    for p in args.paths:
        path = Path(p)
        if path.is_dir():
            for child in path.rglob("*"):
                if child.suffix not in {".ml", ".cabol", ".md", ".cpy"}:
                    continue
                if should_skip_path(child):
                    continue
                c = process_file(child, args.dry_run)
                if c:
                    files += 1
                    total += c
        elif path.is_file() and not should_skip_path(path):
            c = process_file(path, args.dry_run)
            if c:
                files += 1
                total += c
    print(f"converted {total} blocks in {files} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
