open Lamada_ast
module IR = Cabol_backend.Cardano_ir

type purpose = Cabol_kernel.Script_context.purpose

type fn_info = {
  fn_name : string;
  fn_params : (string * ty) list;
  fn_ret : ty;
  fn_body : sx list;
  fn_span : span;
  fn_value_lambda : sx option;
}

type loop_desc =
  | Range_loop of {
      index_name : string;
      acc_names : string list;
      acc_tys : ty list;
      lo : sx;
      hi : sx;
      hi_plus_one : bool;
      inits : sx list;
      updates : sx list;
      result_ty : ty;
    }
  | List_loop of {
      coll : sx;
      elem_name : string;
      tail_name : string;
      acc_names : string list;
      acc_tys : ty list;
      inits : sx list;
      updates : sx list;
      result_ty : ty;
    }

type validator_info = {
  v_name : string;
  v_purpose : purpose;
  v_purpose_name : string;
  v_datum_binder : string option;
  v_datum_ty : ty;
  v_redeemer_binder : string;
  v_redeemer_ty : ty;
  v_body : sx list;
  v_span : span;
}

type checked = {
  ck_name : string;
  ck_span : span;
  ck_records : (string * record_info) list;
  ck_variants : (string * variant_info) list;
  ck_params : (string * ty * span) list;
  ck_fns : fn_info list;
  ck_validator : validator_info;
  ck_invariants : (string * sx * span) list;
  ck_tys : (int, ty) Hashtbl.t;
  ck_loops : (int, loop_desc) Hashtbl.t;
  ck_decls : sx list;
}

val check_program : string -> sx list -> span -> checked
val purpose_of_name : string -> purpose option
val purpose_name : purpose -> string
val record_of : checked -> string -> record_info option
val variant_of : checked -> string -> variant_info option
val wire_ty : checked -> ty -> IR.ty
