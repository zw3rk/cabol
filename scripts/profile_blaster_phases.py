#!/usr/bin/env python3
"""Time a generated Lean proof without changing the project or emitting a receipt.

Run after Prepared and Obligations. All probes live in a new scratch directory.
The TSV stays readable after a timeout. Its last interval is a lower bound.
Each complete 8192-transition window reports calls, distinct expressions,
maximum multiplicity, head and depth, separately for optimizeExprAux inputs
and normOpaqueAndRecFun application entries. The counts include cache hits.
Only the scratch optimizer retains expression keys. No equality is inferred
from hashes. Use --module PinSpec on a staged lift project.
"""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time

WRAPPER = Path(__file__).resolve().with_name("run_lake_timeout.sh")


def mono_ms():
    # Lean uses std::chrono::steady_clock. On Darwin Python's monotonic()
    # uses uptime instead and differs by time spent asleep.
    clock = time.CLOCK_MONOTONIC_RAW if sys.platform == "darwin" else time.CLOCK_MONOTONIC
    return time.clock_gettime_ns(clock) // 1_000_000


def instrument(source, events):
    """Mark tactic groups once, then every entry into the solver tactic."""
    out = []
    phases = 0
    for line_no, line in enumerate(source.splitlines(), 1):
        if re.match(r"^  (intro ctx|cases |all_goals$)", line):
            phase = f"lean:{line_no}"
        elif re.match(r"^ +blaster \(", line):
            phase = f"blaster:{line_no}"
            phases += 1
            phase += f":site{phases}"
        else:
            out.append(line)
            continue
        indent = line[:len(line) - len(line.lstrip())]
        out.append(f'{indent}run_tac do let gs ← Lean.Elab.Tactic.getGoals; let t ← IO.monoMsNow; IO.FS.withFile {events} .append fun h => '
                   f'h.putStrLn s!"{{t}}\\t{phase}\\t{{gs.length}}"')
        if phase.startswith("blaster:"):
            out.append(f'{indent}run_tac do let g ← Lean.Elab.Tactic.getMainGoal; let tag ← g.getTag; let ty ← g.getType; let t ← IO.monoMsNow; '
                       f'IO.FS.withFile {events} .append fun h => h.putStrLn s!"{{t}}\\tgoal:{{tag}}\\t{{hash ty}}"')
        out.append(line)
    if not phases:
        raise ValueError("no generated blaster tactic found")
    return "\n".join(out) + "\n"


def profile_optimizer(src, events):
    """Windowed expression counts. Keep the full Expr keys for equality."""
    anchor = "  cabolOptTickBudget stack"
    if src.count(anchor) != 1:
        raise ValueError("unexpected optimizeExprAux entry")
    tracer = r'''
private structure ProfileWindow where
  visits : Nat := 0
  calls : Std.HashMap Expr Nat := {}
  recs : Std.HashMap Expr Nat := {}
  deriving Inhabited

private initialize window : IO.Ref ProfileWindow ← IO.mkRef {}

private def measureTransition (stack : List OptimizeStack) : TranslateEnvT Unit := do
  window.modify fun w =>
    let w := { w with visits := w.visits + 1 }
    match stack with
    | .InitOptimizeExpr e :: _ =>
      { w with calls := w.calls.alter e (fun n => some (n.getD 0 + 1)) }
    | .InitOpaqueRecExpr f args :: _ =>
      { w with
               recs := w.recs.alter (mkAppN f args) (fun n => some (n.getD 0 + 1)) }
    | _ => w
  if (← window.get).visits >= 8192 then
    let w ← window.swap {}
    let t ← IO.monoMsNow
    IO.FS.withFile EVENTS .append fun h => do
      for (label, m) in [("expr", w.calls), ("opaque", w.recs)] do
        let mut top := 0
        let mut total := 0
        let mut head := Name.anonymous
        let mut depth := 0
        let mut peak := Lean.mkConst `unknown
        for (e,n) in m do
          total := total + n
          if n > top then
            peak := e
            top := n
            head := e.getAppFn.constName?.getD .anonymous
            depth := e.approxDepth
        if label == "opaque" && top > 24 then
          let names := stack.filterMap (fun s => match s with
            | .InitOptimizeReturn e _ => some ((e.getAppFn.constName?.getD .anonymous).toString)
            | _ => none)
          let summary := if depth < 9 then toString peak else head.toString
          h.putStrLn s!"{t}\tpath:{names.take 32}\t{summary.take 320}"
        h.putStrLn s!"{t}\twindow:{label}\t{total}\t{m.size}\t{top}\t{head}\t{depth}"

'''.replace("EVENTS", events)
    reset = "  -- reset product transition counter"
    if src.count(reset) != 1:
        raise ValueError("unexpected optimizer counter reset")
    src = src.replace(reset, "  window.set {}\n" + reset)
    pos = src.index("partial def optimizeExprAux ")
    return src[:pos] + tracer + src[pos:].replace(anchor, anchor + "\n  measureTransition stack")


def overlay(project, scratch, events, windows=False):
    """Trace the existing profileTask boundaries even if Lean buffers messages."""
    pkg = project / ".lake/packages/Blaster"
    root = pkg / ".lake/build/lib/lean"
    module = Path("Blaster/Smt/Translate.lean")
    basic = Path("Blaster/Optimize/Basic.lean")
    for obj in root.rglob("*.olean"):
        rel = obj.relative_to(root)
        if rel != module.with_suffix(".olean") and not (windows and rel == basic.with_suffix(".olean")):
            link = scratch / rel
            link.parent.mkdir(parents=True, exist_ok=True)
            link.symlink_to(obj)
    if windows:
        basic_path = scratch / basic
        basic_path.write_text(profile_optimizer((pkg / basic).read_text(), events))
        subprocess.run([WRAPPER, "120", "--", "lake", "env", "lean", "-R", scratch,
                        "-o", basic_path.with_suffix(".olean"), basic_path], cwd=project, check=True)
    src = (pkg / module).read_text()
    anchor = "def Translate.main "
    if src.count(anchor) != 1 or 'profileTask "Optimization"' not in src:
        raise ValueError("unexpected Translate.main implementation")
    pos = src.index(anchor)
    tracer = (
        'private def timePhase (msg : String) (p : TranslateEnvT α) : TranslateEnvT α := do\n'
        '  let t ← IO.monoMsNow\n'
        f'  IO.FS.withFile {events} .append fun h => h.putStrLn s!"{{t}}\\tblaster:{{msg}}"\n'
        '  let out ← profileTask msg p\n'
        '  let count := (← get).optEnv.optimizeTransitionCount\n'
        '  let stop ← IO.monoMsNow\n'
        f'  IO.FS.withFile {events} .append fun h => h.putStrLn s!"{{stop}}\\tend:{{msg}}\\t{{count}}"\n'
        '  return out\n\n'
    )
    src = src[:pos] + tracer + src[pos:].replace('profileTask "', 'timePhase "')
    # Scope depth to the recursive path. Record new maxima only, so an
    # aborted translation still leaves a bounded trail of expression heads.
    visit = "    withTranslateEnvCache e fun _ => do"
    if src.count(visit) != 1:
        raise ValueError("unexpected translateExpr visitor")
    depth = "  let depth ← IO.mkRef 0\n  let high ← IO.mkRef 0\n"
    anchor = "  let rec visit (e : Expr)"
    if src.count(anchor) != 1:
        raise ValueError("unexpected visitor declaration")
    src = src.replace(anchor, depth + anchor, 1)
    src = src.replace(visit, (
        '    let parent ← depth.get\n'
        '    depth.set (parent + 1)\n'
        '    if parent >= (← high.get) then\n'
        '      high.set (parent + 1)\n'
        '      if parent < 64 || parent % 32 == 0 then\n'
        f'        IO.FS.withFile {events} .append fun h => do\n'
        '          let t ← IO.monoMsNow\n'
        '          let head := e.getAppFn.constName?.getD .anonymous\n'
        '          h.putStrLn s!"{t}\\tdepth:{parent}\\t{head}\\t{e.approxDepth}"\n'
        '    try\n'
        '      withTranslateEnvCache e fun _ => do'
    ))
    start = src.index('    trace[Translate.expr]')
    end = src.index('  visit e topLevel', start)
    body = "".join("    " + line for line in src[start:end].splitlines(True))
    src = src[:start] + body + "    finally depth.set parent\n" + src[end:]
    target = scratch / module
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(src)
    subprocess.run([WRAPPER, "90", "--", "lake", "env", "lean", "-R", scratch,
                    "-o", target.with_suffix(".olean"), target], cwd=project, check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("scratch", type=Path)
    parser.add_argument("--windows", action="store_true", help="count repeated optimizer inputs (slower interpreted overlay)")
    parser.add_argument("--module", choices=("Theorems", "PinSpec"), default="Theorems")
    parser.add_argument("--seconds", type=int, default=175)
    args = parser.parse_args()
    project, scratch = args.project.resolve(), args.scratch.resolve()
    if args.seconds <= 0 or scratch.is_relative_to(project):
        parser.error("use a positive timeout and a fresh directory outside the project")
    scratch.mkdir(parents=True)
    log = scratch / "events.tsv"
    events = json.dumps(str(log), ensure_ascii=False)
    probe = scratch / "Profile.lean"
    source = (project / f"CabolBlaster/{args.module}.lean").read_text()
    # Window storage is module-local. Never mix concurrent theorem streams.
    if args.windows:
        source = re.sub(r"(?m)^(import [^\n]+\n)(?!import )",
                        r"\1\nset_option Elab.async false\n", source, count=1)
    probe.write_text(instrument(source, events))
    overlay(project, scratch, events, args.windows)
    env = dict(os.environ, CABOL_PROFILE_DIR=str(scratch))
    cmd = [WRAPPER, str(args.seconds), "--", "lake", "env", "bash", "-c",
           'export LEAN_PATH="$CABOL_PROFILE_DIR:$LEAN_PATH"; exec lean "$CABOL_PROFILE_DIR/Profile.lean"']
    start = mono_ms()
    log.write_text(f"{start}\tstart\n")
    with (scratch / "lean.log").open("w") as stream:
        run = subprocess.run(cmd, cwd=project, env=env, stdout=stream, stderr=subprocess.STDOUT)
    stop = mono_ms()
    with log.open("a") as stream:
        stream.write(f"{stop}\texit:{run.returncode}\n")
    print(f"exit={run.returncode} elapsed_ms={stop - start} events={log}")
    return run.returncode


if __name__ == "__main__":
    raise SystemExit(main())
