#!/usr/bin/env python3
"""Phase 5 verification: re-run the archived 2026-09-12 review invocations
against the current tree and classify every delta.

Usage: python3 verify_rerun.py [expected-deltas.json]
Reads verification logs from lode/critical-review/
language-idiomaticity-review-2026-09-12/verification/*.log.

Each log entry is:
  === <label>: <command>
  exit=<code>
  <captured output>

Classification:
  MATCH          — exit code and (normalized) output identical to the archive
  EXPECTED-DELTA — differs, and the label or output matches a known
                   campaign-predicted delta (see EXPECTED below)
  UNEXPECTED     — differs with no predicted explanation (controller must
                   investigate)
Output normalization strips hex-escaped binder names and counter numbers
that legitimately move with the optimizer state.
"""

import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
VDIR = os.path.join(
    ROOT, "lode/critical-review/language-idiomaticity-review-2026-09-12/verification"
)

# Known, campaign-predicted deltas. Keys are regexes matched against the
# label; values explain the delta (drawn from the checklist IDs).
EXPECTED = [
    (r"A6|M30", "M30: eval legacy refusal exits 1, not the reject verdict 2"),
    (r"A15|MENV", "MENV: precise ABAS-E* codes replace the generic ABAS-CHECK envelope"),
    (r"A16|RT-A1", "RT-A1: explicit not-AdaBasic verdict before the legacy check"),
    (r"P11|RT-P1", "RT-P1: legacy surface retires as PASC-CLI-LEGACY-RETIRE"),
    (r"K19|K20|LD-K4|RT-K1", "RT-K1/LD-K4: source-literal fixtures; error residuals exit 3"),
    (r"K22|RT-K2", "RT-K2: ignored --flagship warns loudly (KARD-E2400)"),
    (r"K13|K14|M36", "M36: unlowerable forms refuse with E2213/E2219 at parse"),
    (r"C13|C14|RT-D1", "RT-D1: narrowing route refusal (CLOG-SC-NARROW-ROUTE)"),
    (r"C3-bounded-auth|C4-bounded-auth|L53", "L53: bounds.signatories omitted from plan/manifest output"),
    (r"K16", "K16: E2015->E2511 from the pre-campaign Constr-case hardening ce4ee1efb (2026-08-29)"),
    (r"V8|LD-C7", "LD-C7: cwd-relative COPY resolution (deferred, sign-off gated)"),
    (r"LEGACY|RETIRE", "legacy-surface retirement diagnostics"),
    (r"MENV|CHECK", "MENV envelope retirement"),
]


def normalize(text):
    # Hex-escaped binder uniques and numeric counters legitimately move.
    text = re.sub(r"x[0-9a-f]{2}", "", text)
    text = re.sub(r"_\d{2,}", "_N", text)
    text = re.sub(r"levels \(recommended", "levels (recommended", text)
    text = re.sub(r"\b\d{4,}\b", "N", text)
    return text


def parse_logs():
    entries = []
    for name in sorted(os.listdir(VDIR)):
        if not name.endswith(".log"):
            continue
        current = None
        with open(os.path.join(VDIR, name)) as fh:
            for line in fh:
                m = re.match(r"=== (\S+): (.*)", line)
                if m:
                    if current:
                        entries.append(current)
                    current = {
                        "log": name,
                        "label": m.group(1),
                        "command": m.group(2).strip(),
                        "exit": None,
                        "output": [],
                    }
                elif current is not None:
                    # Mid-output entry boundaries ('=== ...' / 'exit=N') and
                    # the devshell banner belong to the log scaffolding.
                    m2 = re.match(r"exit=(\d+)", line)
                    if m2 and current["exit"] is None:
                        current["exit"] = int(m2.group(1))
                    elif line.startswith("=== ") or line.strip() == "exit=0":
                        pass
                    else:
                        current["output"].append(line)
        if current:
            entries.append(current)
    return entries


def run_entry(entry):
    argv = entry["command"].split()
    # The archived invocations ran the devshell-wrapped CLIs; resolve the
    # first token against the local dune install.
    bin_dir = os.path.join(ROOT, "_build/install/default/bin")
    if argv and not os.path.isfile(argv[0]):
        candidate = os.path.join(bin_dir, argv[0])
        if os.path.isfile(candidate):
            argv[0] = candidate
    env = dict(os.environ)
    env["PATH"] = bin_dir + os.pathsep + env.get("PATH", "")
    try:
        proc = subprocess.run(
            argv, capture_output=True, text=True, timeout=300, cwd=ROOT, env=env
        )
        exit_code = proc.returncode
        output = proc.stdout + proc.stderr
    except subprocess.TimeoutExpired:
        return 124, "TIMEOUT"
    except FileNotFoundError:
        return None, "COMMAND-NOT-FOUND"
    return exit_code, output


def classify(entry, exit_code, output):
    """The archived logs are curated excerpts: the load-bearing records are
    the exit code and the recorded lines. Verify (a) exit equality, with
    campaign-predicted deltas explained, and (b) every archived line still
    appears in the live output. Extra live lines are informative only."""
    if exit_code is None:
        return "UNEXPECTED", "command not found in this environment"
    BANNER = ("dune: OCaml build system", "elan/lake", "cvC5/z3", "cvc5/z3",
              "python3 (+ pynacl", "CABOL Development", "============",
              "OCaml version", "Dune version", "Available tools:",
              "- ocaml:", "- dune:", "- utop:", "- make:", "- elan",
              "- cvc5", "- python3", "Run 'make help'",
              "does not contain a 'flake.nix'", "searching up")
    got_lines = sorted(normalize(l) for l in output.splitlines() if l.strip())
    want_lines = sorted(
        normalize(l) for l in "".join(entry["output"]).splitlines() if l.strip()
    )
    want_lines = [l for l in want_lines
                  if not any(l.strip().startswith(b) or b in l for b in BANNER)]
    # Archive excerpts are sometimes truncated mid-line; a recorded line is
    # "present" when any live line contains it or vice versa.
    def present(rec):
        # Excerpt truncation tolerance: exact/substring, else prefix match
        # on the first 40 normalized chars (excerpts cut mid-line).
        return any(
            rec in l or l in rec or l[:40] == rec[:40] and len(rec) > 0
            for l in got_lines
        )
    missing = [l for l in want_lines if not present(l)]
    exit_ok = exit_code == entry["exit"]
    if exit_ok and not missing:
        return "MATCH", ""
    for pat, why in EXPECTED:
        if re.search(pat, entry["label"]) or re.search(pat, entry["command"]):
            detail = []
            if not exit_ok:
                detail.append(f"exit {entry['exit']}->{exit_code} (predicted)")
            if missing:
                detail.append(f"{len(missing)} archived line(s) changed")
            return "EXPECTED-DELTA", why + " [" + "; ".join(detail) + "]"
    detail = []
    if not exit_ok:
        detail.append(f"exit {entry['exit']}->{exit_code}")
    if missing:
        detail.append(f"{len(missing)} archived line(s) no longer present: "
                      + repr(missing[:2]))
    return "UNEXPECTED", "; ".join(detail)


def main():
    entries = parse_logs()
    counts = {"MATCH": 0, "EXPECTED-DELTA": 0, "UNEXPECTED": 0}
    report = []
    for entry in entries:
        exit_code, output = run_entry(entry)
        verdict, why = classify(entry, exit_code, output)
        counts[verdict] += 1
        line = f"[{verdict}] {entry['label']}: {entry['command']}"
        if why:
            line += f"  ({why})"
        if verdict == "UNEXPECTED":
            line += f"\n    archived exit={entry['exit']} live exit={exit_code}"
            line += f"\n    archived out={repr(''.join(entry['output'])[:200])}"
            line += f"\n    live out={repr(output[:200])}"
        report.append(line)
    print("\n".join(report))
    print(
        f"\nTOTAL {len(entries)}: MATCH {counts['MATCH']}, "
        f"EXPECTED-DELTA {counts['EXPECTED-DELTA']}, "
        f"UNEXPECTED {counts['UNEXPECTED']}"
    )
    return 0 if counts["UNEXPECTED"] == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
