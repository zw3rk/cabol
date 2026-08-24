#!/usr/bin/env python3
"""Apply one fixed product legacy-list preparation profile to PreProcess.lean."""

from pathlib import Path
import sys


if len(sys.argv) != 3 or sys.argv[1] not in {"full", "data-only"}:
    raise SystemExit("usage: apply_legacy_profile.py full|data-only PREPROCESS")

profile = sys.argv[1]
path = Path(sys.argv[2])
text = path.read_text()

data_old = """  | .unknown xs =>
      let some opCode := cabolListOpCode? op
        | cabolSelectedError remaining s!"unsupported DataList op {op}" (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstDataList xs)))
      return .done (cabolMkResidualOp ``cabolRunDataListOpResidual remaining stack opCode xs)
"""
data_deep = """  | .unknown xs =>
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
"""
data_shallow = """  | .unknown xs =>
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
"""
pair_old = """  | .unknown xs =>
      let some opCode := cabolListOpCode? op
        | cabolSelectedError remaining s!"unsupported PairDataList op {op}" (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstPairDataList xs)))
      return .done (cabolMkResidualOp ``cabolRunPairDataListOpResidual remaining stack opCode xs)
"""
pair_deep = """  | .unknown xs =>
      let pairType := cabolDataPairType
      let onCons ← Meta.withLocalDeclD `h pairType fun h =>
        Meta.withLocalDeclD `t (cabolMkListType pairType) fun t => do
          let body ←
            if op == "head" then
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstPairData h)))
            else if op == "tail" then
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstPairDataList t)))
            else
              cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.false))))
          mkLambdaFVars #[h, t] body
      let onNil ←
        if op == "null" then
          cabolRunCek remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.true))))
        else
          pure cabolMkStateError
      return .done (cabolMkPairDataListCaseState xs onCons onNil)
"""


def replace_exact(source: str, old: str, new: str, label: str) -> str:
    count = source.count(old)
    if count != 1:
        raise SystemExit(f"legacy profile expected one {label} anchor, found {count}")
    return source.replace(old, new, 1)


text = replace_exact(
    text, data_old, data_deep if profile == "full" else data_shallow,
    "DataList unknown branch",
)
if profile == "full":
    text = replace_exact(text, pair_old, pair_deep, "PairDataList unknown branch")
    if pair_old in text or "cabolMkPairDataListCaseState xs onCons onNil" not in text:
        raise SystemExit("full profile did not replace the PairDataList residual path")
else:
    if text.count(pair_old) != 1:
        raise SystemExit("data-only profile did not preserve the PairDataList base path")
    if "cabolMkPairDataListCaseState xs onCons onNil" in text:
        raise SystemExit("data-only profile unexpectedly enabled PairDataList case preparation")
    if "cabolMkResidualOp ``cabolRunPairDataListOpResidual" not in text:
        raise SystemExit("data-only profile lost PairDataList residual preparation")

path.write_text(text)
