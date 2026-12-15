import PlutusCore.UPLC
import Lean

namespace CabolBlaster.PrepCekDifferential

open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)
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

def noInputs (_ : Unit) : List Term := []

def threeIntegerInputs (a b c : Integer) : List Term :=
  [.Const (.Integer a), .Const (.Integer b), .Const (.Integer c)]

def dataInput (d : Data) : List Term := [.Const (.Data d)]

def unconstrPositive : Data := .Constr 7 [.I 1]
def unconstrWrong : Data := .I 7
def unmapPositive : Data := .Map [(.I 1, .B "map")]
def unmapWrong : Data := .List []
def unlistPositive : Data := .List [.I 1]
def unlistWrong : Data := .Map []
def uniPositive : Data := .I 7
def uniWrong : Data := .B "integer"
def unbPositive : Data := .B "bytes"
def unbWrong : Data := .I 7

open Lean Elab Command

private def isClosedBoolIf (e : Expr) : Bool :=
  if e.getAppFn.constName? == some ``PlutusCore.Bool.ifThenElse then
    let args := e.getAppArgs
    if args.size == 4 then
      let cond := args[1]!
      !cond.hasFVar && !cond.hasMVar && !cond.hasLooseBVars
    else false
  else false

elab "#assert_no_closed_bool_if" n:ident : command => do
  let env ← getEnv
  let some ci := env.find? n.getId
    | throwError "unknown declaration {n.getId}"
  let some v := ci.value?
    | throwError "declaration has no value"
  let args := v.getAppArgs
  if args.size != 3 then
    throwError "expected applied structure constructor, got {args.size} arguments"
  let prop := args[1]!
  match prop.find? isClosedBoolIf with
  | some _ => throwError "prepared prop retains a closed Bool.ifThenElse"
  | none => pure ()

#import_uplc programCore PlutusV3 textual "artifacts/prep_cek/core-lam-app-var-const.uplc"
#prep_uplc appliedCore programCore noInputs 128

theorem cell_core_lam_app_var_const_exec_eq_oracle :
    appliedCore.exec () = directRunSteps programCore [] 128 := by
  first | rfl | fail "cell_core_lam_app_var_const_exec_eq_oracle"

theorem cell_core_lam_app_var_const_prop_eq_oracle :
    appliedCore.prop () = directRunSteps programCore [] 128 := by
  first | rfl | fail "cell_core_lam_app_var_const_prop_eq_oracle"

#import_uplc programDelayForce PlutusV3 textual "artifacts/prep_cek/delay-force.uplc"
#prep_uplc appliedDelayForce programDelayForce noInputs 128

theorem cell_delay_force_exec_eq_oracle :
    appliedDelayForce.exec () = directRunSteps programDelayForce [] 128 := by
  first | rfl | fail "cell_delay_force_exec_eq_oracle"

theorem cell_delay_force_prop_eq_oracle :
    appliedDelayForce.prop () = directRunSteps programDelayForce [] 128 := by
  first | rfl | fail "cell_delay_force_prop_eq_oracle"

#import_uplc programError PlutusV3 textual "artifacts/prep_cek/error.uplc"
#prep_uplc appliedError programError noInputs 128

theorem cell_error_exec_eq_oracle :
    appliedError.exec () = directRunSteps programError [] 128 := by
  first | rfl | fail "cell_error_exec_eq_oracle"

theorem cell_error_prop_eq_oracle :
    appliedError.prop () = directRunSteps programError [] 128 := by
  first | rfl | fail "cell_error_prop_eq_oracle"

#import_uplc programThreeParamOrder PlutusV3 textual "artifacts/prep_cek/three-param-order.uplc"
#prep_uplc appliedThreeParamOrder programThreeParamOrder threeIntegerInputs 128

theorem cell_three_param_order_exec_eq_oracle :
    appliedThreeParamOrder.exec 7 11 13 =
      directRunSteps programThreeParamOrder (threeIntegerInputs 7 11 13) 128 := by
  first | rfl | fail "cell_three_param_order_exec_eq_oracle"

theorem cell_three_param_order_prop_eq_oracle :
    appliedThreeParamOrder.prop 7 11 13 =
      directRunSteps programThreeParamOrder (threeIntegerInputs 7 11 13) 128 := by
  first | rfl | fail "cell_three_param_order_prop_eq_oracle"

#import_uplc programIfBoolean PlutusV3 textual "artifacts/prep_cek/if-boolean.uplc"
#prep_uplc appliedIfBoolean programIfBoolean noInputs 128
#assert_no_closed_bool_if appliedIfBoolean

theorem cell_if_boolean_exec_eq_oracle :
    appliedIfBoolean.exec () = directRunSteps programIfBoolean [] 128 := by
  first | rfl | fail "cell_if_boolean_exec_eq_oracle"

theorem cell_if_boolean_prop_eq_oracle :
    appliedIfBoolean.prop () = directRunSteps programIfBoolean [] 128 := by
  first | rfl | fail "cell_if_boolean_prop_eq_oracle"

#import_uplc programIntegerAdd PlutusV3 textual "artifacts/prep_cek/integer-add.uplc"
#prep_uplc appliedIntegerAdd programIntegerAdd noInputs 128

theorem cell_integer_add_exec_eq_oracle :
    appliedIntegerAdd.exec () = directRunSteps programIntegerAdd [] 128 := by
  first | rfl | fail "cell_integer_add_exec_eq_oracle"

theorem cell_integer_add_prop_eq_oracle :
    appliedIntegerAdd.prop () = directRunSteps programIntegerAdd [] 128 := by
  first | rfl | fail "cell_integer_add_prop_eq_oracle"

#import_uplc programIntegerSubtract PlutusV3 textual "artifacts/prep_cek/integer-subtract.uplc"
#prep_uplc appliedIntegerSubtract programIntegerSubtract noInputs 128

theorem cell_integer_subtract_exec_eq_oracle :
    appliedIntegerSubtract.exec () = directRunSteps programIntegerSubtract [] 128 := by
  first | rfl | fail "cell_integer_subtract_exec_eq_oracle"

theorem cell_integer_subtract_prop_eq_oracle :
    appliedIntegerSubtract.prop () = directRunSteps programIntegerSubtract [] 128 := by
  first | rfl | fail "cell_integer_subtract_prop_eq_oracle"

#import_uplc programIntegerEquals PlutusV3 textual "artifacts/prep_cek/integer-equals.uplc"
#prep_uplc appliedIntegerEquals programIntegerEquals noInputs 128

theorem cell_integer_equals_exec_eq_oracle :
    appliedIntegerEquals.exec () = directRunSteps programIntegerEquals [] 128 := by
  first | rfl | fail "cell_integer_equals_exec_eq_oracle"

theorem cell_integer_equals_prop_eq_oracle :
    appliedIntegerEquals.prop () = directRunSteps programIntegerEquals [] 128 := by
  first | rfl | fail "cell_integer_equals_prop_eq_oracle"

#import_uplc programIntegerLessThan PlutusV3 textual "artifacts/prep_cek/integer-less-than.uplc"
#prep_uplc appliedIntegerLessThan programIntegerLessThan noInputs 128

theorem cell_integer_less_than_exec_eq_oracle :
    appliedIntegerLessThan.exec () = directRunSteps programIntegerLessThan [] 128 := by
  first | rfl | fail "cell_integer_less_than_exec_eq_oracle"

theorem cell_integer_less_than_prop_eq_oracle :
    appliedIntegerLessThan.prop () = directRunSteps programIntegerLessThan [] 128 := by
  first | rfl | fail "cell_integer_less_than_prop_eq_oracle"

#import_uplc programIntegerLessThanEquals PlutusV3 textual "artifacts/prep_cek/integer-less-than-equals.uplc"
#prep_uplc appliedIntegerLessThanEquals programIntegerLessThanEquals noInputs 128

theorem cell_integer_less_than_equals_exec_eq_oracle :
    appliedIntegerLessThanEquals.exec () = directRunSteps programIntegerLessThanEquals [] 128 := by
  first | rfl | fail "cell_integer_less_than_equals_exec_eq_oracle"

theorem cell_integer_less_than_equals_prop_eq_oracle :
    appliedIntegerLessThanEquals.prop () = directRunSteps programIntegerLessThanEquals [] 128 := by
  first | rfl | fail "cell_integer_less_than_equals_prop_eq_oracle"

#import_uplc programBytesEquals PlutusV3 textual "artifacts/prep_cek/bytes-equals.uplc"
#prep_uplc appliedBytesEquals programBytesEquals noInputs 128

theorem cell_bytes_equals_exec_eq_oracle :
    appliedBytesEquals.exec () = directRunSteps programBytesEquals [] 128 := by
  first | rfl | fail "cell_bytes_equals_exec_eq_oracle"

theorem cell_bytes_equals_prop_eq_oracle :
    appliedBytesEquals.prop () = directRunSteps programBytesEquals [] 128 := by
  first | rfl | fail "cell_bytes_equals_prop_eq_oracle"

#import_uplc programDataEquals PlutusV3 textual "artifacts/prep_cek/data-equals.uplc"
#prep_uplc appliedDataEquals programDataEquals noInputs 128

theorem cell_data_equals_exec_eq_oracle :
    appliedDataEquals.exec () = directRunSteps programDataEquals [] 128 := by
  first | rfl | fail "cell_data_equals_exec_eq_oracle"

theorem cell_data_equals_prop_eq_oracle :
    appliedDataEquals.prop () = directRunSteps programDataEquals [] 128 := by
  first | rfl | fail "cell_data_equals_prop_eq_oracle"

#import_uplc programDataBData PlutusV3 textual "artifacts/prep_cek/data-bdata.uplc"
#prep_uplc appliedDataBData programDataBData noInputs 128

theorem cell_data_bdata_exec_eq_oracle :
    appliedDataBData.exec () = directRunSteps programDataBData [] 128 := by
  first | rfl | fail "cell_data_bdata_exec_eq_oracle"

theorem cell_data_bdata_prop_eq_oracle :
    appliedDataBData.prop () = directRunSteps programDataBData [] 128 := by
  first | rfl | fail "cell_data_bdata_prop_eq_oracle"

#import_uplc programDataConstr PlutusV3 textual "artifacts/prep_cek/data-constr.uplc"
#prep_uplc appliedDataConstr programDataConstr noInputs 128

theorem cell_data_constr_exec_eq_oracle :
    appliedDataConstr.exec () = directRunSteps programDataConstr [] 128 := by
  first | rfl | fail "cell_data_constr_exec_eq_oracle"

theorem cell_data_constr_prop_eq_oracle :
    appliedDataConstr.prop () = directRunSteps programDataConstr [] 128 := by
  first | rfl | fail "cell_data_constr_prop_eq_oracle"

#import_uplc programDataUnConstr PlutusV3 textual "artifacts/prep_cek/data-unconstr.uplc"
#prep_uplc appliedDataUnConstr programDataUnConstr dataInput 128

theorem cell_data_unconstr_exec_eq_oracle :
    appliedDataUnConstr.exec unconstrPositive = directRunSteps programDataUnConstr (dataInput unconstrPositive) 128 ∧
    appliedDataUnConstr.exec unconstrWrong = directRunSteps programDataUnConstr (dataInput unconstrWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_unconstr_exec_eq_oracle_positive"
  · first | rfl | fail "cell_data_unconstr_exec_eq_oracle_wrong_tag"

theorem cell_data_unconstr_prop_eq_oracle :
    appliedDataUnConstr.prop unconstrPositive = directRunSteps programDataUnConstr (dataInput unconstrPositive) 128 ∧
    appliedDataUnConstr.prop unconstrWrong = directRunSteps programDataUnConstr (dataInput unconstrWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_unconstr_prop_eq_oracle_positive"
  · first | rfl | fail "cell_data_unconstr_prop_eq_oracle_wrong_tag"

#import_uplc programDataUnMap PlutusV3 textual "artifacts/prep_cek/data-unmap.uplc"
#prep_uplc appliedDataUnMap programDataUnMap dataInput 128

theorem cell_data_unmap_exec_eq_oracle :
    appliedDataUnMap.exec unmapPositive = directRunSteps programDataUnMap (dataInput unmapPositive) 128 ∧
    appliedDataUnMap.exec unmapWrong = directRunSteps programDataUnMap (dataInput unmapWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_unmap_exec_eq_oracle_positive"
  · first | rfl | fail "cell_data_unmap_exec_eq_oracle_wrong_tag"

theorem cell_data_unmap_prop_eq_oracle :
    appliedDataUnMap.prop unmapPositive = directRunSteps programDataUnMap (dataInput unmapPositive) 128 ∧
    appliedDataUnMap.prop unmapWrong = directRunSteps programDataUnMap (dataInput unmapWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_unmap_prop_eq_oracle_positive"
  · first | rfl | fail "cell_data_unmap_prop_eq_oracle_wrong_tag"

#import_uplc programDataUnList PlutusV3 textual "artifacts/prep_cek/data-unlist.uplc"
#prep_uplc appliedDataUnList programDataUnList dataInput 128

theorem cell_data_unlist_exec_eq_oracle :
    appliedDataUnList.exec unlistPositive = directRunSteps programDataUnList (dataInput unlistPositive) 128 ∧
    appliedDataUnList.exec unlistWrong = directRunSteps programDataUnList (dataInput unlistWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_unlist_exec_eq_oracle_positive"
  · first | rfl | fail "cell_data_unlist_exec_eq_oracle_wrong_tag"

theorem cell_data_unlist_prop_eq_oracle :
    appliedDataUnList.prop unlistPositive = directRunSteps programDataUnList (dataInput unlistPositive) 128 ∧
    appliedDataUnList.prop unlistWrong = directRunSteps programDataUnList (dataInput unlistWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_unlist_prop_eq_oracle_positive"
  · first | rfl | fail "cell_data_unlist_prop_eq_oracle_wrong_tag"

#import_uplc programDataUnI PlutusV3 textual "artifacts/prep_cek/data-uni.uplc"
#prep_uplc appliedDataUnI programDataUnI dataInput 128

theorem cell_data_uni_exec_eq_oracle :
    appliedDataUnI.exec uniPositive = directRunSteps programDataUnI (dataInput uniPositive) 128 ∧
    appliedDataUnI.exec uniWrong = directRunSteps programDataUnI (dataInput uniWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_uni_exec_eq_oracle_positive"
  · first | rfl | fail "cell_data_uni_exec_eq_oracle_wrong_tag"

theorem cell_data_uni_prop_eq_oracle :
    appliedDataUnI.prop uniPositive = directRunSteps programDataUnI (dataInput uniPositive) 128 ∧
    appliedDataUnI.prop uniWrong = directRunSteps programDataUnI (dataInput uniWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_uni_prop_eq_oracle_positive"
  · first | rfl | fail "cell_data_uni_prop_eq_oracle_wrong_tag"

#import_uplc programDataUnB PlutusV3 textual "artifacts/prep_cek/data-unb.uplc"
#prep_uplc appliedDataUnB programDataUnB dataInput 128

theorem cell_data_unb_exec_eq_oracle :
    appliedDataUnB.exec unbPositive = directRunSteps programDataUnB (dataInput unbPositive) 128 ∧
    appliedDataUnB.exec unbWrong = directRunSteps programDataUnB (dataInput unbWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_unb_exec_eq_oracle_positive"
  · first | rfl | fail "cell_data_unb_exec_eq_oracle_wrong_tag"

theorem cell_data_unb_prop_eq_oracle :
    appliedDataUnB.prop unbPositive = directRunSteps programDataUnB (dataInput unbPositive) 128 ∧
    appliedDataUnB.prop unbWrong = directRunSteps programDataUnB (dataInput unbWrong) 128 := by
  constructor
  · first | rfl | fail "cell_data_unb_prop_eq_oracle_positive"
  · first | rfl | fail "cell_data_unb_prop_eq_oracle_wrong_tag"

#import_uplc programPairFst PlutusV3 textual "artifacts/prep_cek/pair-fst.uplc"
#prep_uplc appliedPairFst programPairFst noInputs 128

theorem cell_pair_fst_exec_eq_oracle :
    appliedPairFst.exec () = directRunSteps programPairFst [] 128 := by
  first | rfl | fail "cell_pair_fst_exec_eq_oracle"

theorem cell_pair_fst_prop_eq_oracle :
    appliedPairFst.prop () = directRunSteps programPairFst [] 128 := by
  first | rfl | fail "cell_pair_fst_prop_eq_oracle"

#import_uplc programPairSnd PlutusV3 textual "artifacts/prep_cek/pair-snd.uplc"
#prep_uplc appliedPairSnd programPairSnd noInputs 128

theorem cell_pair_snd_exec_eq_oracle :
    appliedPairSnd.exec () = directRunSteps programPairSnd [] 128 := by
  first | rfl | fail "cell_pair_snd_exec_eq_oracle"

theorem cell_pair_snd_prop_eq_oracle :
    appliedPairSnd.prop () = directRunSteps programPairSnd [] 128 := by
  first | rfl | fail "cell_pair_snd_prop_eq_oracle"

#import_uplc programPairDataFst PlutusV3 textual "artifacts/prep_cek/pair-data-fst.uplc"
#prep_uplc appliedPairDataFst programPairDataFst noInputs 128

theorem cell_pair_data_fst_exec_eq_oracle :
    appliedPairDataFst.exec () = directRunSteps programPairDataFst [] 128 := by
  first | rfl | fail "cell_pair_data_fst_exec_eq_oracle"

theorem cell_pair_data_fst_prop_eq_oracle :
    appliedPairDataFst.prop () = directRunSteps programPairDataFst [] 128 := by
  first | rfl | fail "cell_pair_data_fst_prop_eq_oracle"

#import_uplc programPairDataSnd PlutusV3 textual "artifacts/prep_cek/pair-data-snd.uplc"
#prep_uplc appliedPairDataSnd programPairDataSnd noInputs 128

theorem cell_pair_data_snd_exec_eq_oracle :
    appliedPairDataSnd.exec () = directRunSteps programPairDataSnd [] 128 := by
  first | rfl | fail "cell_pair_data_snd_exec_eq_oracle"

theorem cell_pair_data_snd_prop_eq_oracle :
    appliedPairDataSnd.prop () = directRunSteps programPairDataSnd [] 128 := by
  first | rfl | fail "cell_pair_data_snd_prop_eq_oracle"

#import_uplc programDataListNil PlutusV3 textual "artifacts/prep_cek/datalist-nil.uplc"
#prep_uplc appliedDataListNil programDataListNil noInputs 128

theorem cell_datalist_nil_exec_eq_oracle :
    appliedDataListNil.exec () = directRunSteps programDataListNil [] 128 := by
  first | rfl | fail "cell_datalist_nil_exec_eq_oracle"

theorem cell_datalist_nil_prop_eq_oracle :
    appliedDataListNil.prop () = directRunSteps programDataListNil [] 128 := by
  first | rfl | fail "cell_datalist_nil_prop_eq_oracle"

#import_uplc programDataListCons PlutusV3 textual "artifacts/prep_cek/datalist-cons.uplc"
#prep_uplc appliedDataListCons programDataListCons noInputs 128

theorem cell_datalist_cons_exec_eq_oracle :
    appliedDataListCons.exec () = directRunSteps programDataListCons [] 128 := by
  first | rfl | fail "cell_datalist_cons_exec_eq_oracle"

theorem cell_datalist_cons_prop_eq_oracle :
    appliedDataListCons.prop () = directRunSteps programDataListCons [] 128 := by
  first | rfl | fail "cell_datalist_cons_prop_eq_oracle"

#import_uplc programDataListHead PlutusV3 textual "artifacts/prep_cek/datalist-head.uplc"
#prep_uplc appliedDataListHead programDataListHead noInputs 128

theorem cell_datalist_head_exec_eq_oracle :
    appliedDataListHead.exec () = directRunSteps programDataListHead [] 128 := by
  first | rfl | fail "cell_datalist_head_exec_eq_oracle"

theorem cell_datalist_head_prop_eq_oracle :
    appliedDataListHead.prop () = directRunSteps programDataListHead [] 128 := by
  first | rfl | fail "cell_datalist_head_prop_eq_oracle"

#import_uplc programDataListTail PlutusV3 textual "artifacts/prep_cek/datalist-tail.uplc"
#prep_uplc appliedDataListTail programDataListTail noInputs 128

theorem cell_datalist_tail_exec_eq_oracle :
    appliedDataListTail.exec () = directRunSteps programDataListTail [] 128 := by
  first | rfl | fail "cell_datalist_tail_exec_eq_oracle"

theorem cell_datalist_tail_prop_eq_oracle :
    appliedDataListTail.prop () = directRunSteps programDataListTail [] 128 := by
  first | rfl | fail "cell_datalist_tail_prop_eq_oracle"

#import_uplc programDataListNull PlutusV3 textual "artifacts/prep_cek/datalist-null.uplc"
#prep_uplc appliedDataListNull programDataListNull noInputs 128

theorem cell_datalist_null_exec_eq_oracle :
    appliedDataListNull.exec () = directRunSteps programDataListNull [] 128 := by
  first | rfl | fail "cell_datalist_null_exec_eq_oracle"

theorem cell_datalist_null_prop_eq_oracle :
    appliedDataListNull.prop () = directRunSteps programDataListNull [] 128 := by
  first | rfl | fail "cell_datalist_null_prop_eq_oracle"

#import_uplc programPairDataListHead PlutusV3 textual "artifacts/prep_cek/pairdatalist-head.uplc"
#prep_uplc appliedPairDataListHead programPairDataListHead noInputs 128

theorem cell_pairdatalist_head_exec_eq_oracle :
    appliedPairDataListHead.exec () = directRunSteps programPairDataListHead [] 128 := by
  first | rfl | fail "cell_pairdatalist_head_exec_eq_oracle"

theorem cell_pairdatalist_head_prop_eq_oracle :
    appliedPairDataListHead.prop () = directRunSteps programPairDataListHead [] 128 := by
  first | rfl | fail "cell_pairdatalist_head_prop_eq_oracle"

#import_uplc programPairDataListTail PlutusV3 textual "artifacts/prep_cek/pairdatalist-tail.uplc"
#prep_uplc appliedPairDataListTail programPairDataListTail noInputs 128

theorem cell_pairdatalist_tail_exec_eq_oracle :
    appliedPairDataListTail.exec () = directRunSteps programPairDataListTail [] 128 := by
  first | rfl | fail "cell_pairdatalist_tail_exec_eq_oracle"

theorem cell_pairdatalist_tail_prop_eq_oracle :
    appliedPairDataListTail.prop () = directRunSteps programPairDataListTail [] 128 := by
  first | rfl | fail "cell_pairdatalist_tail_prop_eq_oracle"

#import_uplc programPairDataListNull PlutusV3 textual "artifacts/prep_cek/pairdatalist-null.uplc"
#prep_uplc appliedPairDataListNull programPairDataListNull noInputs 128

theorem cell_pairdatalist_null_exec_eq_oracle :
    appliedPairDataListNull.exec () = directRunSteps programPairDataListNull [] 128 := by
  first | rfl | fail "cell_pairdatalist_null_exec_eq_oracle"

theorem cell_pairdatalist_null_prop_eq_oracle :
    appliedPairDataListNull.prop () = directRunSteps programPairDataListNull [] 128 := by
  first | rfl | fail "cell_pairdatalist_null_prop_eq_oracle"

#import_uplc programCryptoBlake2b224 PlutusV3 textual "artifacts/prep_cek/crypto-blake2b224.uplc"
#prep_uplc appliedCryptoBlake2b224 programCryptoBlake2b224 noInputs 128

theorem cell_crypto_blake2b224_exec_eq_oracle :
    appliedCryptoBlake2b224.exec () = directRunSteps programCryptoBlake2b224 [] 128 := by
  first | rfl | fail "cell_crypto_blake2b224_exec_eq_oracle"

theorem cell_crypto_blake2b224_prop_eq_oracle :
    appliedCryptoBlake2b224.prop () = directRunSteps programCryptoBlake2b224 [] 128 := by
  unfold appliedCryptoBlake2b224.prop
  unfold PlutusCore.UPLC.PreProcess.cabolRunBlake2b224Residual
  unfold PlutusCore.UPLC.PreProcess.cabolContinueValue
  first | rfl | fail "cell_crypto_blake2b224_prop_eq_oracle"

def oracleCryptoSerialiseDataProgram : PlutusScript :=
  { lang := .PlutusV3
    script := .Program (.Version 1 1 0)
      (.Apply (.Builtin .SerializeData)
        (.Const (.Data (.Constr 7 [.I 1, .B { data := "ª" }])))) }

#import_uplc programCryptoSerialiseData PlutusV3 textual "artifacts/prep_cek/crypto-serialise-data.uplc"

theorem programCryptoSerialiseData_eq_oracle :
    programCryptoSerialiseData = oracleCryptoSerialiseDataProgram := by
  rfl

#prep_uplc appliedCryptoSerialiseData programCryptoSerialiseData noInputs 128

theorem cell_crypto_serialise_data_exec_eq_oracle :
    appliedCryptoSerialiseData.exec () = directRunSteps programCryptoSerialiseData [] 128 := by
  first | rfl | fail "cell_crypto_serialise_data_exec_eq_oracle"

theorem cell_crypto_serialise_data_prop_eq_oracle :
    appliedCryptoSerialiseData.prop () = directRunSteps programCryptoSerialiseData [] 128 := by
  unfold appliedCryptoSerialiseData.prop
  unfold PlutusCore.UPLC.PreProcess.cabolRunSerializeDataResidual
  unfold PlutusCore.UPLC.PreProcess.cabolContinueValue
  rw [programCryptoSerialiseData_eq_oracle]
  unfold directRunSteps oracleCryptoSerialiseDataProgram
  first
  | simp only [applyParams, initialState, runSteps, step,
      PlutusCore.UPLC.Builtins.expectedArgs, ifArgVOtherwiseError, evalBuiltin,
      PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
      PlutusCore.UPLC.BuiltinFunctions.Data.serializeData,
      Function.comp_def]
    generalize PlutusCore.Cbor.encodeData
      (.Constr 7 [.I 1, .B { data := "ª" }]) = encoded at *
    cases encoded <;>
      simp_all only [instFunctorOption, Option.map, runSteps, step] <;> done
  | fail "cell_crypto_serialise_data_prop_eq_oracle"

def oracleCryptoVerifyEd25519Program : PlutusScript :=
  { lang := .PlutusV3
    script := .Program (.Version 1 1 0)
      (.Apply
        (.Apply
          (.Apply (.Builtin .VerifyEd25519Signature)
            (.Const (.ByteString
              { data := "×Z\x01±\n·ÕKþÓÉd\x07:\x0eáróÚ¦#%¯\x02\x1ah÷\x07Q\x1a" })))
          (.Const (.ByteString { data := "" })))
        (.Const (.ByteString
          { data :=
              "åVC\x00Ã`¬râÌn\x7f\x1e¸åÙtØsàe\"I\x01U_¸\x15£;¬Æ\x1e9p\x1cù´kÒ[õðY[¾$eQACz\x10\x0b" }))) }

#import_uplc programCryptoVerifyEd25519 PlutusV3 textual "artifacts/prep_cek/crypto-verify-ed25519.uplc"

theorem programCryptoVerifyEd25519_eq_oracle :
    programCryptoVerifyEd25519 = oracleCryptoVerifyEd25519Program := by
  rfl

#prep_uplc appliedCryptoVerifyEd25519 programCryptoVerifyEd25519 noInputs 128

theorem cell_crypto_verify_ed25519_exec_eq_oracle :
    appliedCryptoVerifyEd25519.exec () = directRunSteps programCryptoVerifyEd25519 [] 128 := by
  first | rfl | fail "cell_crypto_verify_ed25519_exec_eq_oracle"

theorem cell_crypto_verify_ed25519_prop_eq_oracle :
    appliedCryptoVerifyEd25519.prop () = directRunSteps programCryptoVerifyEd25519 [] 128 := by
  unfold appliedCryptoVerifyEd25519.prop
  unfold PlutusCore.UPLC.PreProcess.cabolRunVerifyEd25519SignatureResidual
  unfold PlutusCore.UPLC.PreProcess.cabolContinueValue
  rw [programCryptoVerifyEd25519_eq_oracle]
  unfold directRunSteps oracleCryptoVerifyEd25519Program
  first
  | simp only [applyParams, initialState, runSteps, step,
      PlutusCore.UPLC.Builtins.expectedArgs, ifArgVOtherwiseError, evalBuiltin,
      PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction,
      PlutusCore.UPLC.BuiltinFunctions.Crypto.verifyEd25519Signature,
      PlutusCore.UPLC.BuiltinFunctions.Utils.tryCatchSome,
      Function.comp_def] <;> split <;> simp_all only [runSteps, step] <;> done
  | fail "cell_crypto_verify_ed25519_prop_eq_oracle"

#import_uplc programCaseOrder PlutusV3 textual "artifacts/prep_cek/case-order.uplc"
#prep_uplc appliedCaseOrder programCaseOrder noInputs 128

theorem cell_case_order_exec_eq_oracle :
    appliedCaseOrder.exec () = directRunSteps programCaseOrder [] 128 := by
  first | rfl | fail "cell_case_order_exec_eq_oracle"

theorem cell_case_order_prop_eq_oracle :
    appliedCaseOrder.prop () = directRunSteps programCaseOrder [] 128 := by
  first | rfl | fail "cell_case_order_prop_eq_oracle"

#import_uplc programCaseStrict PlutusV3 textual "artifacts/prep_cek/case-strict.uplc"
#prep_uplc appliedCaseStrict programCaseStrict noInputs 128

theorem cell_case_strict_exec_eq_oracle :
    appliedCaseStrict.exec () = directRunSteps programCaseStrict [] 128 := by
  first | rfl | fail "cell_case_strict_exec_eq_oracle"

theorem cell_case_strict_prop_eq_oracle :
    appliedCaseStrict.prop () = directRunSteps programCaseStrict [] 128 := by
  first | rfl | fail "cell_case_strict_prop_eq_oracle"

#import_uplc programCaseMissing PlutusV3 textual "artifacts/prep_cek/case-missing.uplc"
#prep_uplc appliedCaseMissing programCaseMissing noInputs 128

theorem cell_case_missing_exec_eq_oracle :
    appliedCaseMissing.exec () = directRunSteps programCaseMissing [] 128 := by
  first | rfl | fail "cell_case_missing_exec_eq_oracle"

theorem cell_case_missing_prop_eq_oracle :
    appliedCaseMissing.prop () = directRunSteps programCaseMissing [] 128 := by
  first | rfl | fail "cell_case_missing_prop_eq_oracle"

#import_uplc programCasePair PlutusV3 textual "artifacts/prep_cek/case-pair.uplc"
#prep_uplc appliedCasePair programCasePair noInputs 128

theorem cell_case_pair_exec_eq_oracle :
    appliedCasePair.exec () = directRunSteps programCasePair [] 128 := by
  first | rfl | fail "cell_case_pair_exec_eq_oracle"

theorem cell_case_pair_prop_eq_oracle :
    appliedCasePair.prop () = directRunSteps programCasePair [] 128 := by
  first | rfl | fail "cell_case_pair_prop_eq_oracle"

#import_uplc programCasePairArity PlutusV3 textual "artifacts/prep_cek/case-pair-arity.uplc"
#prep_uplc appliedCasePairArity programCasePairArity noInputs 128

theorem cell_case_pair_arity_exec_eq_oracle :
    appliedCasePairArity.exec () = directRunSteps programCasePairArity [] 128 := by
  first | rfl | fail "cell_case_pair_arity_exec_eq_oracle"

theorem cell_case_pair_arity_prop_eq_oracle :
    appliedCasePairArity.prop () = directRunSteps programCasePairArity [] 128 := by
  first | rfl | fail "cell_case_pair_arity_prop_eq_oracle"

#import_uplc programCaseDataPair PlutusV3 textual "artifacts/prep_cek/case-data-pair.uplc"
#prep_uplc appliedCaseDataPair programCaseDataPair noInputs 128

theorem cell_case_data_pair_exec_eq_oracle :
    appliedCaseDataPair.exec () = directRunSteps programCaseDataPair [] 128 := by
  first | rfl | fail "cell_case_data_pair_exec_eq_oracle"

theorem cell_case_data_pair_prop_eq_oracle :
    appliedCaseDataPair.prop () = directRunSteps programCaseDataPair [] 128 := by
  first | rfl | fail "cell_case_data_pair_prop_eq_oracle"

#import_uplc programCaseList PlutusV3 textual "artifacts/prep_cek/case-list.uplc"
#prep_uplc appliedCaseList programCaseList noInputs 128

theorem cell_case_list_exec_eq_oracle :
    appliedCaseList.exec () = directRunSteps programCaseList [] 128 := by
  first | rfl | fail "cell_case_list_exec_eq_oracle"

theorem cell_case_list_prop_eq_oracle :
    appliedCaseList.prop () = directRunSteps programCaseList [] 128 := by
  first | rfl | fail "cell_case_list_prop_eq_oracle"

#import_uplc programCaseListEmpty PlutusV3 textual "artifacts/prep_cek/case-list-empty.uplc"
#prep_uplc appliedCaseListEmpty programCaseListEmpty noInputs 128

theorem cell_case_list_empty_exec_eq_oracle :
    appliedCaseListEmpty.exec () = directRunSteps programCaseListEmpty [] 128 := by
  first | rfl | fail "cell_case_list_empty_exec_eq_oracle"

theorem cell_case_list_empty_prop_eq_oracle :
    appliedCaseListEmpty.prop () = directRunSteps programCaseListEmpty [] 128 := by
  first | rfl | fail "cell_case_list_empty_prop_eq_oracle"

#import_uplc programCaseListMissing PlutusV3 textual "artifacts/prep_cek/case-list-missing.uplc"
#prep_uplc appliedCaseListMissing programCaseListMissing noInputs 128

theorem cell_case_list_missing_exec_eq_oracle :
    appliedCaseListMissing.exec () = directRunSteps programCaseListMissing [] 128 := by
  first | rfl | fail "cell_case_list_missing_exec_eq_oracle"

theorem cell_case_list_missing_prop_eq_oracle :
    appliedCaseListMissing.prop () = directRunSteps programCaseListMissing [] 128 := by
  first | rfl | fail "cell_case_list_missing_prop_eq_oracle"

#import_uplc programCaseListArity PlutusV3 textual "artifacts/prep_cek/case-list-arity.uplc"
#prep_uplc appliedCaseListArity programCaseListArity noInputs 128

theorem cell_case_list_arity_exec_eq_oracle :
    appliedCaseListArity.exec () = directRunSteps programCaseListArity [] 128 := by
  first | rfl | fail "cell_case_list_arity_exec_eq_oracle"

theorem cell_case_list_arity_prop_eq_oracle :
    appliedCaseListArity.prop () = directRunSteps programCaseListArity [] 128 := by
  first | rfl | fail "cell_case_list_arity_prop_eq_oracle"

#import_uplc programCaseDataList PlutusV3 textual "artifacts/prep_cek/case-data-list.uplc"
#prep_uplc appliedCaseDataList programCaseDataList noInputs 128

theorem cell_case_data_list_exec_eq_oracle :
    appliedCaseDataList.exec () = directRunSteps programCaseDataList [] 128 := by
  first | rfl | fail "cell_case_data_list_exec_eq_oracle"

theorem cell_case_data_list_prop_eq_oracle :
    appliedCaseDataList.prop () = directRunSteps programCaseDataList [] 128 := by
  first | rfl | fail "cell_case_data_list_prop_eq_oracle"

#import_uplc programCaseMapList PlutusV3 textual "artifacts/prep_cek/case-map-list.uplc"
#prep_uplc appliedCaseMapList programCaseMapList noInputs 128

theorem cell_case_map_list_exec_eq_oracle :
    appliedCaseMapList.exec () = directRunSteps programCaseMapList [] 128 := by
  first | rfl | fail "cell_case_map_list_exec_eq_oracle"

theorem cell_case_map_list_prop_eq_oracle :
    appliedCaseMapList.prop () = directRunSteps programCaseMapList [] 128 := by
  first | rfl | fail "cell_case_map_list_prop_eq_oracle"

#import_uplc programCaseDrop PlutusV3 textual "artifacts/prep_cek/case-drop.uplc"
#prep_uplc appliedCaseDrop programCaseDrop noInputs 128

theorem cell_case_drop_exec_eq_oracle :
    appliedCaseDrop.exec () = directRunSteps programCaseDrop [] 128 := by
  first | rfl | fail "cell_case_drop_exec_eq_oracle"

theorem cell_case_drop_prop_eq_oracle :
    appliedCaseDrop.prop () = directRunSteps programCaseDrop [] 128 := by
  first | rfl | fail "cell_case_drop_prop_eq_oracle"

#import_uplc programCaseLength PlutusV3 textual "artifacts/prep_cek/case-length.uplc"
#prep_uplc appliedCaseLength programCaseLength noInputs 128

theorem cell_case_length_exec_eq_oracle :
    appliedCaseLength.exec () = directRunSteps programCaseLength [] 128 := by
  first | rfl | fail "cell_case_length_exec_eq_oracle"

theorem cell_case_length_prop_eq_oracle :
    appliedCaseLength.prop () = directRunSteps programCaseLength [] 128 := by
  first | rfl | fail "cell_case_length_prop_eq_oracle"

#import_uplc programCaseValue PlutusV3 textual "artifacts/prep_cek/case-value.uplc"
#prep_uplc appliedCaseValue programCaseValue noInputs 128

theorem cell_case_value_exec_eq_oracle :
    appliedCaseValue.exec () = directRunSteps programCaseValue [] 128 := by
  first | rfl | fail "cell_case_value_exec_eq_oracle"

theorem cell_case_value_prop_eq_oracle :
    appliedCaseValue.prop () = directRunSteps programCaseValue [] 128 := by
  first | rfl | fail "cell_case_value_prop_eq_oracle"

#import_uplc programCaseValueZero PlutusV3 textual "artifacts/prep_cek/case-value-zero.uplc"
#prep_uplc appliedCaseValueZero programCaseValueZero noInputs 128

theorem cell_case_value_zero_exec_eq_oracle :
    appliedCaseValueZero.exec () = directRunSteps programCaseValueZero [] 128 := by
  first | rfl | fail "cell_case_value_zero_exec_eq_oracle"

theorem cell_case_value_zero_prop_eq_oracle :
    appliedCaseValueZero.prop () = directRunSteps programCaseValueZero [] 128 := by
  first | rfl | fail "cell_case_value_zero_prop_eq_oracle"

#import_uplc programCaseChoose PlutusV3 textual "artifacts/prep_cek/case-choose.uplc"
#prep_uplc appliedCaseChoose programCaseChoose noInputs 128

theorem cell_case_choose_exec_eq_oracle :
    appliedCaseChoose.exec () = directRunSteps programCaseChoose [] 128 := by
  first | rfl | fail "cell_case_choose_exec_eq_oracle"

theorem cell_case_choose_prop_eq_oracle :
    appliedCaseChoose.prop () = directRunSteps programCaseChoose [] 128 := by
  first | rfl | fail "cell_case_choose_prop_eq_oracle"

end CabolBlaster.PrepCekDifferential
