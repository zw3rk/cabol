#!/usr/bin/env python3
"""Append residual equation lemmas to PlutusCore UPLC PreProcess.lean."""
from __future__ import annotations
import argparse, sys
from pathlib import Path

MARKER = "cabolRunDataListOpResidual_head"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("packages_root", type=Path)
    args = ap.parse_args()
    prep = args.packages_root / "PlutusCore/PlutusCore/UPLC/PreProcess.lean"
    if not prep.is_file():
        print(f"error: missing {prep}", file=sys.stderr); sys.exit(1)
    t = prep.read_text()
    if MARKER in t:
        print(f"already: {prep}"); return
    frag_path = Path(__file__).with_name("cabol_residual_eq_lemmas.lean.fragment")
    if not frag_path.is_file():
        print(f"error: missing {frag_path}", file=sys.stderr); sys.exit(1)
    frag = frag_path.read_text()
    # Ensure we stay inside the PreProcess namespace: insert before final end
    end = "end PlutusCore.UPLC.PreProcess"
    if end in t:
        # strip any namespace open from fragment
        frag2 = frag.replace("namespace PlutusCore.UPLC.PreProcess\n", "").replace(
            "end PlutusCore.UPLC.PreProcess\n", ""
        )
        t = t.replace(end, frag2 + "\n" + end, 1)
    else:
        t = t.rstrip() + "\n" + frag
    prep.write_text(t)
    print(f"patched {prep}")

if __name__ == "__main__":
    main()
