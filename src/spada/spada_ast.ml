(** SPADA source tree. Spans are 0-based [Diagnostic.loc] everywhere
    (matching CardaQL and [Cardano_ir.span]); identifiers preserve their
    original casing, lookups fold to lower case. *)

type span = Cabol_backend.Diagnostic.loc

exception Refuse of string * span * string

let lower = String.lowercase_ascii

type type_name = { tn_name : string; tn_span : span }

type field_decl = {
  f_names : string list;
  f_ty : type_name;
  f_default : expr option;
  f_span : span;
}

and variant_arm_decl = {
  va_choices : string list;
  va_is_others : bool;
  va_fields : field_decl list;
  va_span : span;
}

and aspect_value =
  | A_none
  | A_expr of expr
  | A_named of (string * aspect_value * span) list
  | A_list of expr list

and aspect = {
  asp_name : string;
  asp_name_lower : string;
  asp_value : aspect_value;
  asp_span : span;
}

and type_def =
  | Range_def of { lo : expr; hi : expr }
  | Enum_def of string list
  | Record_def of { fields : field_decl list; is_null : bool }
  | Discriminated_def of {
      disc_name : string;
      disc_ty : type_name;
      disc_span : span;
      common_fields : field_decl list;
      arms : variant_arm_decl list;
    }
  | Derived_def of { base : type_name; lo : expr option; hi : expr option }
  | Array_def of {
      index_ty : type_name;
      index_lo : expr option;
      index_hi : expr option;
      elem_ty : type_name;
    }

and decl =
  | Type_decl of {
      t_name : string;
      t_def : type_def;
      t_disc : (string * type_name * span) option;
      t_aspects : aspect list;
      t_span : span;
    }
  | Subtype_decl of {
      s_name : string;
      s_base : type_name;
      s_range : (expr * expr) option;
      s_aspects : aspect list;
      s_span : span;
    }
  | Enum_use_decl of {
      eu_ty : type_name;
      eu_map : (string * string * Z.t * span) list;
      eu_span : span;
    }
  | Const_decl of {
      c_names : string list;
      c_ty : type_name option;
      c_init : expr;
      c_span : span;
    }
  | Var_decl of {
      v_names : string list;
      v_ty : type_name;
      v_init : expr option;
      v_span : span;
    }
  | Subprogram of subprogram

and mode = In | Out | InOut

and param = {
  p_names : string list;
  p_mode : mode;
  p_ty : type_name;
  p_default : expr option;
  p_span : span;
}

and subprogram = {
  sp_kind : [ `Function | `Procedure ];
  sp_name : string;
  sp_params : param list;
  sp_return : type_name option;
  sp_aspects : aspect list;
  sp_span : span;
  sp_decls : decl list;
  sp_body : stmt list option;
  sp_end_name : string option;
}

and arg = { arg_name : string option; arg_expr : expr; arg_span : span }

and membership_choice =
  | M_range of expr * expr
  | M_expr of expr

and quantifier = {
  q_all : bool;
  q_var : string;
  q_range : (expr * expr) option;
  q_coll : expr option;
  q_body : expr;
}

and expr = { e_node : expr_node; e_span : span }

and expr_node =
  | E_int of Z.t
  | E_str of string
  | E_name of string
  | E_field of expr * string * span
  | E_apply of expr * arg list
  | E_qualified_agg of { q_ty : type_name; q_args : arg list }
  | E_aggregate of arg list
  | E_unary of string * expr
  | E_binary of string * expr * expr
  | E_if_expr of (expr * expr) list * expr
  | E_case_expr of {
      ce_scrut : expr;
      ce_arms : (membership_choice list * expr * span) list;
    }
  | E_quant of quantifier
  | E_membership of { m_expr : expr; m_neg : bool; m_choices : membership_choice list }
  | E_attr of { at_base : expr; at_attr : string; at_span : span }
  | E_hex of string

and case_choice =
  | C_lit of string * span
  | C_range of expr * expr
  | C_others of span

and case_arm = { ca_choices : case_choice list; ca_body : stmt list; ca_span : span }

and stmt = { s_node : stmt_node; s_span : span }

and stmt_node =
  | S_assign of { target : expr; value : expr }
  | S_return of expr option
  | S_if of { branches : (expr * stmt list) list; else_body : stmt list option }
  | S_case of { scrut : expr; arms : case_arm list }
  | S_for_range of {
      var : string;
      var_span : span;
      reverse : bool;
      lo : expr;
      hi : expr;
      body : stmt list;
    }
  | S_for_of of { var : string; var_span : span; coll : expr; body : stmt list }
  | S_call of expr
  | S_pragma of string * expr list * span
  | S_null

type package = {
  pkg_name : string;
  pkg_span : span;
  pkg_spec : decl list;
  pkg_body_decls : decl list;
  pkg_body_subs : subprogram list;
  pkg_has_body : bool;
}
