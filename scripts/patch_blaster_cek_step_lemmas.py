#!/usr/bin/env python3
"""Patch CekMachine.lean with CABOL residual CEK step / runSteps lemmas."""
from pathlib import Path
import argparse
import sys

MARKER_STEP = "cabol_step_return_right_app_builtin_argv_more"
MARKER_EVAL_CONST = "cabol_step_eval_const"
MARKER_SUCC = "cabol_runSteps_return_succ"
MARKER_EIGHT = "cabol_runSteps_ifThenElse_cond_false_select"
MARKER_DATA_LIST = "cabol_evalBuiltin_headList_data_cons"
END = "end PlutusCore.UPLC.CekMachine"


# Older revisions of the step-lemmas fragment carried two consecutive
# docstrings before `cabol_step_eval_var`. Lean accepts only one docstring
# per declaration, so the second `/--` is rejected as
# `unexpected token '/--'`. This maps the broken pair to the canonical
# single merged docstring (matching the fixed fragment).
def normalize_double_docstrings(text: str) -> str:
    """Collapse any `/-- a -/\\n/-- b -/` pair into a single `/-- combined -/`.

    Only the known cabol step-lemma docstring pair is rewritten, to avoid
    touching unrelated docstring pairs elsewhere in CekMachine.lean.
    """
    broken = (
        "/-- Head env binding lookup (most common residual path). -/\n"
        "/-- Open `step (Eval \u2026 (Var x))` to residual "
        "`ifBoundOtherwiseError` (for crush). -/\n"
        "theorem cabol_step_eval_var"
    )
    fixed = (
        "/-- Open `step (Eval \u2026 (Var x))` to residual "
        "`ifBoundOtherwiseError` (most common residual path; for crush). -/\n"
        "theorem cabol_step_eval_var"
    )
    return text.replace(broken, fixed, 1)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("packages_root", type=Path)
    args = ap.parse_args()
    cek = args.packages_root / "PlutusCore/PlutusCore/UPLC/CekMachine.lean"
    if not cek.is_file():
        print(f"error: missing {cek}", file=sys.stderr)
        sys.exit(1)
    t = cek.read_text()
    here = Path(__file__).resolve().parent
    parts: list[str] = []
    if MARKER_STEP not in t:
        parts.append(here.joinpath("cabol_cek_step_lemmas.lean.fragment").read_text())
    elif MARKER_EVAL_CONST not in t:
        # Older step patch: append eval_const/builtin/var_head only.
        frag = here.joinpath("cabol_cek_step_lemmas.lean.fragment").read_text()
        key = "theorem cabol_step_eval_const"
        if key in frag:
            # From eval_const through end of fragment (includes var_head).
            parts.append(frag[frag.index(key):])
            print(f"appending eval_const/var_head onto existing step lemmas: {cek}")
        else:
            print("error: fragment missing eval_const", file=sys.stderr)
            sys.exit(1)
    else:
        print(f"already step lemmas: {cek}")
    # Full succ fragment includes IfThenElse eval + eight-step select.
    # If succ present but eight-step missing (older patch), append only the
    # eight-step tail from the fragment.
    if MARKER_SUCC not in t:
        parts.append(here.joinpath("cabol_cek_runsteps_succ.lean.fragment").read_text())
    elif MARKER_EIGHT not in t:
        frag = here.joinpath("cabol_cek_runsteps_succ.lean.fragment").read_text()
        # Tail starts at the eight-step section comment.
        key = "/-! ## Eight-step IfThenElse branch selection"
        if key in frag:
            parts.append(frag[frag.index(key):])
            print(f"appending eight-step select onto existing succ: {cek}")
        else:
            print(f"error: fragment missing eight-step section", file=sys.stderr)
            sys.exit(1)
    else:
        print(f"already runSteps succ + eight-step: {cek}")
    if MARKER_DATA_LIST not in t:
        parts.append(here.joinpath("cabol_cek_data_list_eval.lean.fragment").read_text())
    else:
        print(f"already data/list eval: {cek}")
    if not parts:
        # Even when all markers are present, the file may carry an older
        # fragment revision with a bug: two consecutive docstrings
        # (`/- … -/\n/- … -/`) before `cabol_step_eval_var`, which Lean
        # rejects as `unexpected token '/--'`. Normalize to a single
        # merged docstring so already-injected (e.g. cached) workspaces
        # are repaired without a full re-resolve.
        t2 = normalize_double_docstrings(t)
        if t2 != t:
            cek.write_text(t2)
            print(f"repaired double docstring in: {cek}")
        else:
            print(f"already complete: {cek}")
        return
    if END not in t:
        print("error: no end", file=sys.stderr)
        sys.exit(1)
    insert = "\n".join(parts) + "\n"
    out = t.replace(END, insert + END, 1)
    out = normalize_double_docstrings(out)
    cek.write_text(out)
    print(f"patched {cek} (+{len(parts)} fragment(s))")


if __name__ == "__main__":
    main()
