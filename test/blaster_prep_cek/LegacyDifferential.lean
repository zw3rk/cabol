import PlutusCore.UPLC

namespace CabolBlaster.LegacyDifferential

open PlutusCore.Data (Data)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term

set_option maxHeartbeats 40000000

/-- Independent expansion of the pinned upstream CEK entry point. -/
def directRunSteps (p : PlutusScript) (params : List Term) (fuel : Nat) : State :=
  match p.script with
  | .Program _ body =>
      runSteps default (initialState (applyParams body params)) fuel

theorem directRunSteps_eq_cekExecuteProgram
    (p : PlutusScript) (params : List Term) (fuel : Nat) :
    directRunSteps p params fuel = cekExecuteProgram p.script params fuel := by
  rfl

def dataListInput (xs : List Data) : List Term :=
  [.Const (.ConstDataList xs)]

def pairDataListInput (xs : List (Data × Data)) : List Term :=
  [.Const (.ConstPairDataList xs)]

#import_uplc programDataListHead PlutusV3 textual "artifacts/prep_cek_legacy/legacy-datalist-head.uplc"
#prep_uplc appliedDataListHead programDataListHead dataListInput 128

theorem legacy_datalist_head_exec_eq_oracle (xs : List Data) :
    appliedDataListHead.exec xs =
      directRunSteps programDataListHead (dataListInput xs) 128 := by
  first | rfl | fail "legacy_datalist_head_exec_eq_oracle"

theorem legacy_datalist_head_prop_eq_oracle (xs : List Data) :
    appliedDataListHead.prop xs =
      directRunSteps programDataListHead (dataListInput xs) 128 := by
  first
  | (cases xs <;> rfl)
  | (unfold appliedDataListHead.prop
     cases xs <;>
       simp only [PlutusCore.UPLC.PreProcess.cabolDataListCaseState,
         PlutusCore.UPLC.PreProcess.cabolContinueValue] <;>
       rfl)
  | fail "legacy_datalist_head_prop_eq_oracle"

#import_uplc programDataListTail PlutusV3 textual "artifacts/prep_cek_legacy/legacy-datalist-tail.uplc"
#prep_uplc appliedDataListTail programDataListTail dataListInput 128

theorem legacy_datalist_tail_exec_eq_oracle (xs : List Data) :
    appliedDataListTail.exec xs =
      directRunSteps programDataListTail (dataListInput xs) 128 := by
  first | rfl | fail "legacy_datalist_tail_exec_eq_oracle"

theorem legacy_datalist_tail_prop_eq_oracle (xs : List Data) :
    appliedDataListTail.prop xs =
      directRunSteps programDataListTail (dataListInput xs) 128 := by
  first
  | (cases xs <;> rfl)
  | (unfold appliedDataListTail.prop
     cases xs <;>
       simp only [PlutusCore.UPLC.PreProcess.cabolDataListCaseState,
         PlutusCore.UPLC.PreProcess.cabolContinueValue] <;>
       rfl)
  | fail "legacy_datalist_tail_prop_eq_oracle"

#import_uplc programDataListNull PlutusV3 textual "artifacts/prep_cek_legacy/legacy-datalist-null.uplc"
#prep_uplc appliedDataListNull programDataListNull dataListInput 128

theorem legacy_datalist_null_exec_eq_oracle (xs : List Data) :
    appliedDataListNull.exec xs =
      directRunSteps programDataListNull (dataListInput xs) 128 := by
  first | rfl | fail "legacy_datalist_null_exec_eq_oracle"

theorem legacy_datalist_null_prop_eq_oracle (xs : List Data) :
    appliedDataListNull.prop xs =
      directRunSteps programDataListNull (dataListInput xs) 128 := by
  first
  | (cases xs <;> rfl)
  | (unfold appliedDataListNull.prop
     cases xs <;>
       simp only [PlutusCore.UPLC.PreProcess.cabolDataListCaseState,
         PlutusCore.UPLC.PreProcess.cabolContinueValue] <;>
       rfl)
  | fail "legacy_datalist_null_prop_eq_oracle"

theorem legacy_datalist_null_nil_prop_eq_oracle :
    appliedDataListNull.prop [] =
      directRunSteps programDataListNull (dataListInput []) 128 := by
  exact legacy_datalist_null_prop_eq_oracle []

theorem legacy_datalist_null_cons_prop_eq_oracle :
    appliedDataListNull.prop [.I 7] =
      directRunSteps programDataListNull (dataListInput [.I 7]) 128 := by
  exact legacy_datalist_null_prop_eq_oracle [.I 7]

#import_uplc programPairDataListHead PlutusV3 textual "artifacts/prep_cek_legacy/legacy-pairdatalist-head.uplc"
#prep_uplc appliedPairDataListHead programPairDataListHead pairDataListInput 128

theorem legacy_pairdatalist_head_exec_eq_oracle (xs : List (Data × Data)) :
    appliedPairDataListHead.exec xs =
      directRunSteps programPairDataListHead (pairDataListInput xs) 128 := by
  first | rfl | fail "legacy_pairdatalist_head_exec_eq_oracle"

theorem legacy_pairdatalist_head_prop_eq_oracle (xs : List (Data × Data)) :
    appliedPairDataListHead.prop xs =
      directRunSteps programPairDataListHead (pairDataListInput xs) 128 := by
  first
  | (cases xs <;> rfl)
  | (unfold appliedPairDataListHead.prop
     cases xs <;>
       simp only [PlutusCore.UPLC.PreProcess.cabolRunPairDataListOpResidual,
         PlutusCore.UPLC.PreProcess.cabolContinueValue] <;>
       rfl)
  | fail "legacy_pairdatalist_head_prop_eq_oracle"

#import_uplc programPairDataListTail PlutusV3 textual "artifacts/prep_cek_legacy/legacy-pairdatalist-tail.uplc"
#prep_uplc appliedPairDataListTail programPairDataListTail pairDataListInput 128

theorem legacy_pairdatalist_tail_exec_eq_oracle (xs : List (Data × Data)) :
    appliedPairDataListTail.exec xs =
      directRunSteps programPairDataListTail (pairDataListInput xs) 128 := by
  first | rfl | fail "legacy_pairdatalist_tail_exec_eq_oracle"

theorem legacy_pairdatalist_tail_prop_eq_oracle (xs : List (Data × Data)) :
    appliedPairDataListTail.prop xs =
      directRunSteps programPairDataListTail (pairDataListInput xs) 128 := by
  first
  | (cases xs <;> rfl)
  | (unfold appliedPairDataListTail.prop
     cases xs <;>
       simp only [PlutusCore.UPLC.PreProcess.cabolRunPairDataListOpResidual,
         PlutusCore.UPLC.PreProcess.cabolContinueValue] <;>
       rfl)
  | fail "legacy_pairdatalist_tail_prop_eq_oracle"

#import_uplc programPairDataListNull PlutusV3 textual "artifacts/prep_cek_legacy/legacy-pairdatalist-null.uplc"
#prep_uplc appliedPairDataListNull programPairDataListNull pairDataListInput 128

theorem legacy_pairdatalist_null_exec_eq_oracle (xs : List (Data × Data)) :
    appliedPairDataListNull.exec xs =
      directRunSteps programPairDataListNull (pairDataListInput xs) 128 := by
  first | rfl | fail "legacy_pairdatalist_null_exec_eq_oracle"

theorem legacy_pairdatalist_null_prop_eq_oracle (xs : List (Data × Data)) :
    appliedPairDataListNull.prop xs =
      directRunSteps programPairDataListNull (pairDataListInput xs) 128 := by
  first
  | (cases xs <;> rfl)
  | (unfold appliedPairDataListNull.prop
     cases xs <;>
       simp only [PlutusCore.UPLC.PreProcess.cabolRunPairDataListOpResidual,
         PlutusCore.UPLC.PreProcess.cabolContinueValue] <;>
       rfl)
  | fail "legacy_pairdatalist_null_prop_eq_oracle"

end CabolBlaster.LegacyDifferential
