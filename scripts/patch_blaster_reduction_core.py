#!/usr/bin/env python3
"""Land CEK residual reduction core (Opus C step 1).

  - tryCatchSome_ok / tryCatchSome_error / tryCatchSome_pure
  - PlutusCore.List headList/tailList/nullList cons/nil lemmas
  - runSteps_halt / runSteps_error / runSteps_zero

Idempotent.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path


def die(msg: str) -> None:
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def write_utils(p: Path) -> None:
    p.write_text(
        """namespace PlutusCore.UPLC.BuiltinFunctions.Utils

def tryCatchSome (f : Except String α) (k : α → β) : Option β :=
  match f with
  | Except.ok r => some (k r)
  | Except.error _ => none

/-! ## CABOL residual bridges (Phase 1 product): tryCatchSome reduction -/

@[simp] theorem tryCatchSome_ok (a : α) (k : α → β) :
    tryCatchSome (Except.ok a) k = some (k a) := rfl

@[simp] theorem tryCatchSome_error (e : String) (k : α → β) :
    tryCatchSome (Except.error e) k = none := rfl

@[simp] theorem tryCatchSome_pure (a : α) (k : α → β) :
    tryCatchSome (pure a) k = some (k a) := rfl

end PlutusCore.UPLC.BuiltinFunctions.Utils
"""
    )


def patch_list_lemmas(text: str) -> str:
    if "theorem headList_cons" in text and "headList (x :: xs)" in text:
        return text
    if not text.rstrip().endswith("end PlutusCore.List"):
        if "end PlutusCore.List" not in text:
            die("List/Lemmas.lean: missing end")
    idx = text.rfind("end PlutusCore.List")
    insert = """
/-! ## CABOL residual bridges: PLC headList/tailList/nullList (not List.head?) -/

@[simp] theorem headList_cons (x : α) (xs : List α) :
    headList (x :: xs) = pure x := rfl

@[simp] theorem headList_nil :
    headList ([] : List α) = throw "headList: empty list" := rfl

@[simp] theorem tailList_cons (x : α) (xs : List α) :
    tailList (x :: xs) = pure xs := rfl

@[simp] theorem tailList_nil :
    tailList ([] : List α) = throw "tailList: empty list" := rfl

@[simp] theorem nullList_nil : nullList ([] : List α) = true := rfl

@[simp] theorem nullList_cons (x : α) (xs : List α) :
    nullList (x :: xs) = false := rfl

"""
    return text[:idx] + insert + "end PlutusCore.List\n"


def patch_cek(text: str) -> str:
    if "runSteps_halt" in text:
        return text
    needle = """def runSteps (semanticsVariant : BuiltinSemanticsVariant) (Sigma : State) (n : Nat) : State :=
  match n, Sigma with
  | _, State.Halt V => Sigma
  | _, State.Error => Sigma
  | 0, _ => State.Error -- change to error when num steps exhausted
  | Nat.succ n, _ => runSteps semanticsVariant (step semanticsVariant Sigma) n
"""
    if needle not in text:
        die("CekMachine.lean: runSteps anchor not found")
    insert = needle + """
/-! ## CABOL residual bridges: runSteps reduction -/

@[simp] theorem runSteps_halt (sv : BuiltinSemanticsVariant) (V : CekValue) (n : Nat) :
    runSteps sv (State.Halt V) n = State.Halt V := by
  cases n <;> rfl

@[simp] theorem runSteps_error (sv : BuiltinSemanticsVariant) (n : Nat) :
    runSteps sv State.Error n = State.Error := by
  cases n <;> rfl

@[simp] theorem runSteps_zero (sv : BuiltinSemanticsVariant) (Sigma : State) :
    runSteps sv Sigma 0 =
      match Sigma with
      | State.Halt V => State.Halt V
      | State.Error => State.Error
      | _ => State.Error := by
  cases Sigma <;> rfl

"""
    return text.replace(needle, insert, 1)


def apply_to(packages_root: Path) -> None:
    plc = packages_root / "PlutusCore"
    utils = plc / "PlutusCore" / "UPLC" / "BuiltinFunctions" / "Utils.lean"
    lists = plc / "PlutusCore" / "List" / "Lemmas.lean"
    cek = plc / "PlutusCore" / "UPLC" / "CekMachine.lean"
    for p in (utils, lists, cek):
        if not p.is_file():
            die(f"missing {p}")

    if "tryCatchSome_ok" not in utils.read_text():
        write_utils(utils)
        print(f"patched {utils}")
    else:
        # ensure namespace placement correct
        t = utils.read_text()
        if t.find("tryCatchSome_ok") > t.find("end PlutusCore.UPLC.BuiltinFunctions.Utils"):
            write_utils(utils)
            print(f"repaired namespace {utils}")
        else:
            print(f"already: {utils}")

    lt = lists.read_text()
    if "headList (x :: xs) = pure x" not in lt:
        lists.write_text(patch_list_lemmas(lt))
        print(f"patched {lists}")
    else:
        print(f"already: {lists}")

    ct = cek.read_text()
    if "runSteps_halt" not in ct:
        cek.write_text(patch_cek(ct))
        print(f"patched {cek}")
    else:
        print(f"already: {cek}")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("packages_root", type=Path)
    args = ap.parse_args()
    apply_to(args.packages_root.resolve())


if __name__ == "__main__":
    main()
