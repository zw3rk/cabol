#!/usr/bin/env python3
"""Add residual equation lemmas only when their CEK definitions exist."""
from __future__ import annotations
import argparse, sys
from pathlib import Path

MARKER = "cabolRunDataListOpResidual_head"
DEFINITION_MARKER = "@[irreducible] def cabolContinueValue"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("packages_root", type=Path)
    args = ap.parse_args()
    prep = args.packages_root / "PlutusCore/PlutusCore/UPLC/PreProcess.lean"
    if not prep.is_file():
        print(f"error: missing {prep}", file=sys.stderr); sys.exit(1)
    frag_path = Path(__file__).with_name("cabol_residual_eq_lemmas.lean.fragment")
    if not frag_path.is_file():
        print(f"error: missing {frag_path}", file=sys.stderr); sys.exit(1)
    frag = frag_path.read_text()
    frag2 = frag.replace("namespace PlutusCore.UPLC.PreProcess\n", "").replace(
        "end PlutusCore.UPLC.PreProcess\n", ""
    )
    t = prep.read_text()
    if DEFINITION_MARKER not in t:
        if MARKER not in t:
            print(f"skip: residual CEK definitions absent: {prep}")
            return
        orphan = frag2 + "\n"
        if orphan in t:
            t = t.replace(orphan, "", 1)
        elif frag2 in t:
            t = t.replace(frag2, "", 1)
        else:
            print(
                f"error: orphan equation-lemma block has unknown shape: {prep}",
                file=sys.stderr,
            )
            sys.exit(1)
        prep.write_text(t)
        print(f"removed orphan equation lemmas: {prep}")
        return
    if MARKER in t:
        print(f"already: {prep}"); return
    # Ensure we stay inside the PreProcess namespace: insert before final end
    end = "end PlutusCore.UPLC.PreProcess"
    if end in t:
        t = t.replace(end, frag2 + "\n" + end, 1)
    else:
        t = t.rstrip() + "\n" + frag
    prep.write_text(t)
    print(f"patched {prep}")

if __name__ == "__main__":
    main()
