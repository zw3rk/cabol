(* PasCard surface syntax — authentic Wirthian Pascal over Plutus V3.

   Plain data, no global state. [Pascard_parse] builds it; [Pascard_check]
   and [Pascard_lower] consume it. Positions use the family-canonical
   convention (Wave P0): 1-based lines, 0-based columns — the same
   convention [Cabol_backend.Diagnostic.loc] stores, so diagnostics and
   source maps agree without conversion. *)

type pos = { line : int; col : int }

type span = { file : string; start_p : pos; end_p : pos }

let pos line col = { line; col }

let span file start_p end_p = { file; start_p; end_p }

let dummy_span = { file = "<input>"; start_p = pos 1 0; end_p = pos 1 0 }

(** Smallest span covering [a] then [b]. *)
let join a b = { a with end_p = b.end_p }

(** Diagnostic location. Columns are stored 0-based, exactly like
    every sibling frontend; [Diagnostic.to_string] prints
    [col_start + 1]. *)
let to_loc (s : span) : Cabol_backend.Diagnostic.loc =
  {
    Cabol_backend.Diagnostic.filename = s.file;
    line_start = s.start_p.line;
    line_end = s.end_p.line;
    col_start = s.start_p.col;
    col_end = s.end_p.col;
  }

(** Source-map location, carried by every IR node. Identical to
    [to_loc] now that stored columns are canonically 0-based (Wave
    P0); kept as the named source-map conversion seam. *)
let to_ir_loc (s : span) : Cabol_backend.Diagnostic.loc = to_loc s

type ident = { text : string; at : span }

(** Case-insensitive identity (Pascal). *)
let key (s : string) = String.lowercase_ascii s

type ty_expr =
  | T_name of ident list * span  (** [Name] or [Unit.Name]. *)
  | T_list of ty_expr * span  (** [list of T] *)
  | T_option of ty_expr * span  (** [option of T] *)
  | T_map of ty_expr * ty_expr * span  (** [map of K to V] *)
  | T_fn of (ident * ty_expr) list * ty_expr option * span
      (** Callback type [fn(x: T; ...): R] (return optional for a
          procedure-shaped callback). First-order only in the IR:
          elaboration specialises every call site (Wave 4b-2a). *)

type field = { f_name : ident; f_ty : ty_expr }

type arm_decl = {
  a_name : ident;
  a_tag : int option;  (** [[constr N]]; default: declaration order. *)
  a_fields : field list;
}

type type_def =
  | D_record of { tag : int option; fields : field list }
  | D_variant of arm_decl list  (** sum type / enumeration *)
  | D_alias of ty_expr

type type_decl = { t_name : ident; t_def : type_def }

type unop = U_not | U_neg

type binop =
  | B_add | B_sub | B_mul | B_div | B_mod
  | B_eq | B_ne | B_lt | B_le | B_gt | B_ge
  | B_and | B_or | B_in

type fold_field_kind = F_leaf of ty_expr option | F_child | F_childlist | F_auto
(** One [fold case] binder: [x: T] leaf, [child x] recursive child,
    [children xs] recursive children, bare [x] inferred from the
    constructor arm (Data -> child, list of Data -> children, else
    leaf of the declared field type). *)

and fold_field = { ff_name : ident; ff_kind : fold_field_kind; ff_at : span }

and fold_arm = {
  fa_ctor : ident option;  (** Arm name ([constr N] alternatives below). *)
  fa_tag : int option;  (** [constr N]. *)
  fa_fields : fold_field list;
  fa_body : expr;
  fa_at : span;
}

and lambda = {
  la_params : (ident * ty_expr) list;
  la_ret : ty_expr;
  la_vars : (ident * ty_expr) list;
  la_body : stmt list;
  la_at : span;
}
(** Anonymous [function(...): R begin ... end] expression. The body
    assigns the Pascal [Result] variable. *)

and expr =
  | E_int of Z.t * span
  | E_str of string * span
  | E_name of ident
  | E_field of expr * ident * span
  | E_call of expr * expr list * span
  | E_cast of expr * ty_expr * span  (** [e as T] *)
  | E_unop of unop * expr * span
  | E_binop of binop * expr * expr * span
  | E_foldcase of expr * ty_expr * fold_arm list * span
      (** [fold case e: R of Arm(...): body; ... end] — structural
          Data catamorphism; no recursion binder reaches arm bodies. *)
  | E_lambda of lambda

and pattern =
  | P_ctor of ident * ident list  (** [Ctor] / [Ctor(a, b)] *)
  | P_constr of int * field list * span  (** [constr N (x: T; ...)] *)
  | P_int of Z.t * span

and stmt =
  | S_empty
  | S_assign of expr * expr * span
  | S_call of expr * span
  | S_block of stmt list * span
  | S_if of expr * stmt * stmt option * span
  | S_case of expr * case_arm list * stmt list option * span
  | S_for of ident * expr * stmt * span
  | S_for_range of ident * expr * expr * stmt * span
      (** [for i := lo to hi do body]: bounded index loop over
          [[lo], [hi]) with [i] read-only inside [body]. Lowers to
          [Cardano_ir.EForRange]; statically terminating. *)
  | S_require of expr * span
  | S_accept of span
  | S_reject of string option * span

and case_arm = { pat : pattern; body : stmt list; arm_at : span }

let span_of_expr = function
  | E_int (_, s) | E_str (_, s) | E_field (_, _, s) | E_call (_, _, s)
  | E_cast (_, _, s) | E_unop (_, _, s) | E_binop (_, _, _, s)
  | E_foldcase (_, _, _, s) ->
      s
  | E_lambda l -> l.la_at
  | E_name i -> i.at

type var_decl = { v_name : ident; v_ty : ty_expr }
type param_decl = { p_name : ident; p_ty : ty_expr }

type const_decl = { c_name : ident; c_ty : ty_expr option; c_val : expr }

type routine = {
  r_name : ident;
  r_params : param_decl list;
  r_ret : ty_expr option;  (** [None]: a procedure. *)
  r_vars : var_decl list;
  r_body : stmt list;
  r_at : span;
}

type decl =
  | D_type of type_decl
  | D_const of const_decl
  | D_var of var_decl
  | D_routine of routine
  | D_params of param_decl list

type program = {
  name : ident;
  uses : ident list;
  plutus : bool;  (** [plutus v3;] present *)
  decls : decl list;
  body : stmt list;
  at : span;
}

(** A library unit: declarations only. *)
type unit_ = { u_name : ident; u_decls : decl list }

type compilation = Program of program | Unit of unit_
