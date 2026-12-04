#!/usr/bin/env python3
"""Create only the fixed semantic mutants used by the qualification gate."""

from pathlib import Path
import sys


PATCH_MUTANTS = {
    "app-order": (
        "+  | .cons h t => cabolMkApplyParams (mkApp2 (mkConst ``PlutusCore.UPLC.Term.Term.Apply) body h) t",
        "+  | .cons h t => cabolMkApplyParams (mkApp2 (mkConst ``PlutusCore.UPLC.Term.Term.Apply) h body) t",
    ),
    "if-branch": (
        "+        | some true => cabolCekNext remaining (cabolMkStateReturn stack args[1]!)",
        "+        | some true => cabolCekNext remaining (cabolMkStateReturn stack args[0]!)",
    ),
    "subtract-is-add": (
        "``PlutusCore.Integer.subtractInteger false",
        "``PlutusCore.Integer.addInteger false",
    ),
    "comparison-lt-is-lte": (
        "``PlutusCore.Integer.lessThanInteger true",
        "``PlutusCore.Integer.lessThanEqualsInteger true",
    ),
    "data-tag-map-is-list": (
        '+    | some d => cabolRunDataProject remaining stack d "map"',
        '+    | some d => cabolRunDataProject remaining stack d "list"',
    ),
    "fst-is-snd": (
        "+    cabolRunFstPair remaining stack args[0]!",
        "+    cabolRunSndPair remaining stack args[0]!",
    ),
    "datalist-head-is-tail": (
        "+partial def cabolRunDataListOp (remaining : Nat) (stack xs : Expr) (op : String) : TermElabM cabolCekAction := do\n"
        "+  match (← cabolListViewOf xs) with\n"
        "+  | .cons h t =>\n"
        "+      if op == \"head\" then",
        "+partial def cabolRunDataListOp (remaining : Nat) (stack xs : Expr) (op : String) : TermElabM cabolCekAction := do\n"
        "+  match (← cabolListViewOf xs) with\n"
        "+  | .cons h t =>\n"
        "+      if op == \"tail\" then",
    ),
    "pairdatalist-head-is-tail": (
        "+partial def cabolRunPairDataListOp (remaining : Nat) (stack xs : Expr) (op : String) : TermElabM cabolCekAction := do\n"
        "+  match (← cabolListViewOf xs) with\n"
        "+  | .cons h t =>\n"
        "+      if op == \"head\" then",
        "+partial def cabolRunPairDataListOp (remaining : Nat) (stack xs : Expr) (op : String) : TermElabM cabolCekAction := do\n"
        "+  match (← cabolListViewOf xs) with\n"
        "+  | .cons h t =>\n"
        "+      if op == \"tail\" then",
    ),
    "crypto-blake2b224-is-256": (
        "(UPLC.Term.Const.ByteString (PlutusCore.Crypto.Hash.blake2b_224 bytes))",
        "(UPLC.Term.Const.ByteString (PlutusCore.Crypto.Hash.blake2b_256 bytes))",
    ),
    "crypto-serialise-fixed-data": (
        "+  match PlutusCore.Cbor.encodeData d with",
        "+  match PlutusCore.Cbor.encodeData (PlutusCore.Data.Data.I 0) with",
    ),
    "crypto-ed25519-invert": (
        "+        (CekValue.CekValue.VCon (UPLC.Term.Const.Bool result))",
        "+        (CekValue.CekValue.VCon (UPLC.Term.Const.Bool (!result)))",
    ),
}

LEGACY_MUTANTS = {
    "legacy-full-cons-nil": (
        (
            """  | .unknown xs =>
      let onCons ← Meta.withLocalDeclD `h (mkConst ``PlutusCore.Data.Data) fun h =>
        Meta.withLocalDeclD `t (cabolMkListType (mkConst ``PlutusCore.Data.Data)) fun t => do
          let body ←
            if op == "head" then
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstData h)))
            else if op == "tail" then
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstDataList t)))
            else
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.false))))
          mkLambdaFVars #[h, t] body
      let onNil ←
        if op == "null" then
          cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.true))))
        else
          pure cabolMkStateError
      return .done (cabolMkDataListCaseState xs onCons onNil)
""",
            """  | .unknown xs =>
      let onCons ← Meta.withLocalDeclD `h (mkConst ``PlutusCore.Data.Data) fun h =>
        Meta.withLocalDeclD `t (cabolMkListType (mkConst ``PlutusCore.Data.Data)) fun t => do
          let body ←
            if op == "head" then
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstData h)))
            else if op == "tail" then
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstDataList t)))
            else
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.true))))
          mkLambdaFVars #[h, t] body
      let onNil ←
        if op == "null" then
          cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.false))))
        else
          pure cabolMkStateError
      return .done (cabolMkDataListCaseState xs onCons onNil)
""",
        ),
    ),
    "legacy-data-only-cons-nil": (
        (
            """  | .unknown xs =>
      let onCons ← Meta.withLocalDeclD `h (mkConst ``PlutusCore.Data.Data) fun h =>
        Meta.withLocalDeclD `t (cabolMkListType (mkConst ``PlutusCore.Data.Data)) fun t => do
          let body :=
            if op == "head" then
              cabolMkResidual3 ``cabolContinueValue remaining stack (cabolMkVCon (cabolMkConstData h))
            else if op == "tail" then
              cabolMkResidual3 ``cabolContinueValue remaining stack (cabolMkVCon (cabolMkConstDataList t))
            else
              cabolMkResidual3 ``cabolContinueValue remaining stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.false)))
          mkLambdaFVars #[h, t] body
      let onNil :=
        if op == "null" then
          cabolMkResidual3 ``cabolContinueValue remaining stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.true)))
        else
          cabolMkStateError
      return .done (cabolMkDataListCaseState xs onCons onNil)
""",
            """  | .unknown xs =>
      let onCons ← Meta.withLocalDeclD `h (mkConst ``PlutusCore.Data.Data) fun h =>
        Meta.withLocalDeclD `t (cabolMkListType (mkConst ``PlutusCore.Data.Data)) fun t => do
          let body :=
            if op == "head" then
              cabolMkResidual3 ``cabolContinueValue remaining stack (cabolMkVCon (cabolMkConstData h))
            else if op == "tail" then
              cabolMkResidual3 ``cabolContinueValue remaining stack (cabolMkVCon (cabolMkConstDataList t))
            else
              cabolMkResidual3 ``cabolContinueValue remaining stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.true)))
          mkLambdaFVars #[h, t] body
      let onNil :=
        if op == "null" then
          cabolMkResidual3 ``cabolContinueValue remaining stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.false)))
        else
          cabolMkStateError
      return .done (cabolMkDataListCaseState xs onCons onNil)
""",
        ),
    ),
}


def replace_once(text: str, old: str, new: str, label: str) -> str:
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected one mutation anchor, found {count}")
    return text.replace(old, new, 1)


if len(sys.argv) != 5 or sys.argv[1] not in {"patch", "legacy"}:
    raise SystemExit(
        "usage: mutate_prep.py patch|legacy MUTANT INPUT OUTPUT"
    )

mode, mutant, input_name, output_name = sys.argv[1:]
text = Path(input_name).read_text()
if mode == "patch":
    if mutant not in PATCH_MUTANTS:
        raise SystemExit(f"unknown base-patch mutant: {mutant}")
    old, new = PATCH_MUTANTS[mutant]
    text = replace_once(text, old, new, mutant)
else:
    if mutant not in LEGACY_MUTANTS:
        raise SystemExit(f"unknown legacy mutant: {mutant}")
    for old, new in LEGACY_MUTANTS[mutant]:
        text = replace_once(text, old, new, mutant)

Path(output_name).write_text(text)
