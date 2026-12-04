(* EP-PASCARD — locked-surface syntax (M1).

   Plain data, no global state. The parser ([Ep_parse]) builds this; the
   checker ([Ep_check]) consumes it. Extended per milestone (M2 adds
   expressions, M3 functions/procedures). *)

type pos = { line : int; col : int }

type span = { file : string; start_p : pos; end_p : pos }

let pos line col = { line; col }

let span file start_p end_p = { file; start_p; end_p }

let dummy_span = { file = "<input>"; start_p = pos 1 1; end_p = pos 1 1 }

let to_loc (s : span) : Cabol_backend.Diagnostic.loc =
  {
    Cabol_backend.Diagnostic.filename = s.file;
    line_start = s.start_p.line;
    line_end = s.end_p.line;
    col_start = s.start_p.col;
    col_end = s.end_p.col;
  }

let to_ast_loc (s : span) : Cabol_common.Ast.loc =
  {
    Cabol_common.Ast.filename = s.file;
    line_start = s.start_p.line;
    line_end = s.end_p.line;
    col_start = s.start_p.col;
    col_end = s.end_p.col;
  }

type ident = { text : string; at : span }

type dotted = { segments : string list; at : span }
(** [PlutusV3.SpendingScript]: head unit, then member segments. *)

(* Sequential definitions, leaves first: nothing here is mutually
   recursive, and a single [and]-group would trip warning 30 (several
   types share the [at] label). Cross-group shadowing keeps every use
   site unambiguous. *)

type const_value =
  | C_int of { value : Z.t; at : span }
  | C_pkh of { bytes : string; at : span }

type const_decl = {
  const_name : ident;
  const_type : dotted;
  const_value : const_value;
  at : span;
}

type var_decl = { var_name : ident; var_type : dotted }

type type_expr =
  | Nominal of dotted
  | Inline_subrange of { lower : Z.t; upper : Z.t; at : span }
  | T_array of { index : ident; element : type_expr; at : span }
  | T_list of { element : type_expr; at : span }

(* M4 provisional: a variant case names its constructor tag and payload
   ([case Just: constr 0 (payload: Data);]). *)
type variant_case = {
  case_name : ident;
  constr_tag : int;
  payload : (ident * type_expr) list;
  at : span;
}

type type_decl =
  | Record of {
      name : ident;
      constr_tag : int;
      fields : (ident * type_expr) list;
    }
  | Variant of { name : ident; cases : variant_case list; at : span }
  | Subrange of { name : ident; lower : Z.t; upper : Z.t; at : span }
  | Array of {
      name : ident;
      index_type : ident;
      element_type : type_expr;
      at : span;
    }

type expr =
  | Path of { root : ident; selectors : ident list; at : span }
  | Int of { value : Z.t; at : span }
  | Str of { value : string; at : span }
  | Call of { name : ident; args : expr list; at : span }

type stmt =
  | Assign of {
      target : ident;
      subject : ident;
      selector : ident;
      as_type : dotted;
      at : span;
    }
  | Assign_output of {
      target : ident;
      output : Z.t;
      output_at : span;
      as_type : dotted;
      at : span;
    }
  | Require of { name : ident; args : expr list; at : span }
  | If of {
      cond : expr;
      then_branch : stmt;
      else_branch : stmt option;
      at : span;
    }
  | Reject of span
  | Accept of span
  | Case of { scrutinee : expr; arms : case_arm list; at : span }
  | CallStmt of { name : ident; args : expr list; at : span }
  | ResultAssign of { target : ident; value : expr; at : span }

and case_arm = {
  arm_tag : int;
  arm_kind : case_arm_kind;
  arm_fields : (ident * ident) list;
  arm_body : stmt list;
  at : span;
}

(* Capability 12: a [case] over the context redeemer dispatches either
   on Constr tags ([constr <tag>] arms, capabilities 1/10) or on bare
   integer tags ([<tag>] arms, exactly two, no fields). The parser
   records which form each arm used; the checker refuses mixed forms. *)
and case_arm_kind =
  | ConstrArm
  | IntArm

(* M3 routines: inlined at AST level before checking ([Ep_routine]).
   Procedures hold policy statements; functions hold exactly one
   result assignment ([name := <expr>;]). No calls in bodies. *)
type routine_decl =
  | Procedure of {
      name : ident;
      params : (ident * dotted) list;
      body : stmt list;
      at : span;
    }
  | Function of {
      name : ident;
      params : (ident * dotted) list;
      return_type : dotted;
      body : stmt list;
      at : span;
    }

(* PAS-26 script parameter: a typed binder after the context parameter
   on the params line ([fee: PaymentKeyHash;]). Its value comes from the
   deployment sidecar, never from source text. *)
type script_param = { sp_name : ident; sp_type : dotted; sp_at : span }

type program = {
  name : ident;
  uses : ident list;
  plutus_major : int;
  plutus_span : span;
  params : (ident * dotted) option;
  script_params : script_param list;
  consts : const_decl list;
  types : type_decl list;
  vars : var_decl list;
  routines : routine_decl list;
  body : stmt list;
  checks : Cabol_common.Check_policy.source_directive list;
  at : span;
}

(* M4 provisional: a unit routine is a signature with primitive
   linkage ([function F(...): Boolean; primitive name(args);]). The
   linkage arguments name fields or constructors of the unit's types;
   the checker resolves them (no bodies: the prim table implements). *)
type unit_routine = {
  routine_name : ident;
  routine_params : (ident * dotted) list;
  routine_return : dotted;
  prim_name : ident;
  prim_args : ident list;
  at : span;
}

(* Unit source (.pasunit): one LD-P2 type section plus M4 routine
   signatures under a provisional wrapper (see [Ep_units]). *)
type unit_source = {
  unit_name : ident;
  type_decls : type_decl list;
  routines : unit_routine list;
  at : span;
}
