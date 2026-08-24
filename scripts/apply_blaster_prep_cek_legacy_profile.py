#!/usr/bin/env python3
"""Apply one fixed production legacy-list preparation profile."""

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

from __future__ import annotations

from pathlib import Path
import sys


DATA_OLD = """  | .unknown xs =>
      let some opCode := cabolListOpCode? op
        | cabolSelectedError remaining s!"unsupported DataList op {op}" (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstDataList xs)))
      return .done (cabolMkResidualOp ``cabolRunDataListOpResidual remaining stack opCode xs)
"""

DATA_DEEP = """  | .unknown xs =>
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

DATA_SHALLOW = """  | .unknown xs =>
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

PAIR_OLD = """  | .unknown xs =>
      let some opCode := cabolListOpCode? op
        | cabolSelectedError remaining s!"unsupported PairDataList op {op}" (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstPairDataList xs)))
      return .done (cabolMkResidualOp ``cabolRunPairDataListOpResidual remaining stack opCode xs)
"""

PAIR_DEEP = """  | .unknown xs =>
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
        raise SystemExit(
            f"legacy profile expected one {label} anchor, found {count}"
        )
    return source.replace(old, new, 1)


def apply_profile(profile: str, path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    text = replace_exact(
        text,
        DATA_OLD,
        DATA_DEEP if profile == "full" else DATA_SHALLOW,
        "DataList unknown branch",
    )
    if profile == "full":
        text = replace_exact(
            text, PAIR_OLD, PAIR_DEEP, "PairDataList unknown branch"
        )
        if PAIR_OLD in text or PAIR_DEEP not in text:
            raise SystemExit(
                "full profile did not replace the PairDataList residual path"
            )
    else:
        if text.count(PAIR_OLD) != 1:
            raise SystemExit(
                "data-only profile did not preserve the PairDataList base path"
            )
        if PAIR_DEEP in text:
            raise SystemExit(
                "data-only profile unexpectedly enabled PairDataList case preparation"
            )
        if "cabolMkResidualOp ``cabolRunPairDataListOpResidual" not in text:
            raise SystemExit(
                "data-only profile lost PairDataList residual preparation"
            )
    path.write_text(text, encoding="utf-8")


def main(argv: list[str]) -> None:
    if len(argv) != 3 or argv[1] not in {"full", "data-only"}:
        raise SystemExit(
            "usage: apply_blaster_prep_cek_legacy_profile.py "
            "full|data-only PREPROCESS"
        )
    apply_profile(argv[1], Path(argv[2]))


if __name__ == "__main__":
    main(sys.argv)
