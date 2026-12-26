(* C++17 surface AST for the direct-to-UPLC uplC++ frontend.
   Lowered (uplc_cxx_lower) to Uplc_c_v2_ast.program via generated C99
   consumed by Uplc_c_v2_parse + Uplc_c_v2_backend.compile_program. *)
module Loc = Cabol_backend.Diagnostic

type loc = Loc.loc

type targ = ATy of ty | AInt of expr | AName of string
and ty =
  | TyVoid | TyBool | TyInt of int * bool | TyFloat of int | TyAuto | TyNullptr
  | TyNamed of qname
  | TyPtr of ty | TyRef of ty | TyArray of ty * expr option
  | TyFn of ty * (string option * ty) list
  | TyConst of ty
  | TyTParam of string (* unresolved template parameter, resolved at instantiation *)
and qname = (string * targ list) list

and expr = { e : exprk; at : loc }
and exprk =
  | EInt of Z.t * string
  | EFloat of string
  | EStr of string
  | ECharLit of int
  | EName of string
  | EQual of qname
  | EThis
  | EBoolLit of bool
  | EField of expr * string * bool (* base, name, is_arrow *)
  | EScopeField of expr * qname (* Class::member as callee/value; resolved at lower *)
  | EIndex of expr * expr
  | ECall of expr * expr list
  | EUnary of string * expr
  | EBinary of string * expr * expr
  | ETernary of expr * expr * expr
  | ECast of string * ty * expr (* "static" | "reinterpret" | "const" | "c" | "func" *)
  | EAssign of string * expr * expr
  | EIncDec of expr * int * bool
  | ESizeofTy of ty | ESizeof of expr | EAlignofTy of ty | EOffsetof of ty * string
  | EInitList of expr list
  | ENew of new_info
  | EDelete of expr * bool
  | ELambda of lambda_info
  | EConstruct of ty * expr list
  | EComma of expr list
  | ECppCast of string * ty * expr (* static_cast<T>(e) spelling kept *)

and new_info = {
  nw_ty : ty;
  nw_count : expr option; (* array form *)
  nw_args : expr list option; (* None = value-init (), Some = ctor/call args *)
  nw_brace : bool;
  nw_placement : expr option;
}

and lambda_info = {
  lam_captures : (string * bool * expr option) list; (* name, by_ref, init; name="" for [&]/[=] default *)
  lam_default_ref : bool option;
  lam_params : (string option * ty * expr option) list;
  lam_ret : ty option;
  lam_body : stmt;
  lam_mutable : bool;
}

and stmt = { s : stmtk; sat : loc }
and stmtk =
  | SBlock of stmt list
  | SDecl of decl list
  | SExpr of expr option
  | SIf of expr * stmt * stmt option
  | SIfConstexpr of expr * stmt * stmt option
  | SWhile of expr * stmt
  | SDoWhile of stmt * expr
  | SFor of stmt option * expr option * expr option * stmt
  | SForRange of decl * expr * stmt
  | SSwitch of expr * (expr option * stmt list) list
  | SBreak | SContinue
  | SReturn of expr option
  | SGoto of string
  | SLabel of string * stmt
  | SStaticAssert of expr * string option
  | STypedef of (string * ty) list (* block-scope typedef / using-alias *)
  | SEnumDecl of enumdef * decl list (* block-scope enum definition + declarators *)
  | SEmpty

and enumdef = {
  ename : string;
  equal : qname;
  escoped : bool;
  eunder : ty option;
  eitems : (string * expr option * loc) list;
  etu : int;
  eat : loc;
}

and decl = {
  dname : string;
  dty : ty;
  dinit : dinit;
  dstatic : bool;
  dconst : bool;
  dconstexpr : bool;
  dat : loc;
}
and dinit =
  | NoInit
  | InitExpr of expr
  | InitListE of expr list
  | InitCtor of expr list
  | InitStr of string

type param = { pname : string option; pty : ty; pdefault : expr option; pat : loc }

type init_item = { iname : string; iargs : expr list; ibrace : bool; ias_expr : bool; iat : loc }

type func_flags = {
  mutable fl_virtual : bool;
  mutable fl_static : bool;
  mutable fl_constexpr : bool;
  mutable fl_inline : bool;
  mutable fl_explicit : bool;
  mutable fl_pure : bool;
  mutable fl_deleted : bool;
  mutable fl_defaulted : bool;
  mutable fl_override : bool;
  mutable fl_final : bool;
  mutable fl_const_method : bool;
  mutable fl_c_linkage : bool;
  mutable fl_friend_of : string option; (* qual_string of enclosing class for friend fns *)
}

type funcdef = {
  fname : string; (* unqualified: plain name, operator symbol name, class name for ctor, "~Class" for dtor *)
  fclass : string option; (* owning class qualified mangled-ish path (segments joined ::) *)
  fqual : qname option; (* full qualified path for out-of-line definitions *)
  fret : ty option;
  fparams : param list;
  fbody : stmt option;
  finit : init_item list;
  fflags : func_flags;
  fat : loc;
  ftu : int;
  ftparams : tparam list;
  faccess : [ `Public | `Private | `Protected ];
}

and tparam = { tpname : string; tpdefault : targ option; tp_is_type : bool }

type field = {
  fld_name : string;
  fld_ty : ty;
  fld_init : expr option;
  fld_static : bool;
  fld_access : [ `Public | `Private | `Protected ];
  fld_at : loc;
  fld_const : bool;
  fld_bw : int option; (* bitfield width; None = ordinary member *)
}

type base_spec = { bname : qname; baccess : [ `Public | `Private | `Protected ]; bvirtual : bool }

type classdef = {
  cname : string;
  cqual : qname;
  cfields : field list;
  cmethods : funcdef list;
  cbases : base_spec list;
  cnested : tdecl list;
  c_is_struct : bool;
  c_is_union : bool;
  cfriends : qname list; (* friend class/struct/union qualified names *)
  ctu : int;
  cat : loc;
}

and tdecl =
  | TClass of classdef
  | TTemplateClass of tparam list * classdef
  | TFunc of funcdef
  | TTemplateFunc of tparam list * funcdef
  | TVar of qname * decl
  | TTypedef of qname * ty * loc
  | TEnum of enumdef
  | TUsingNamespace of qname
  | TUsingDecl of qname
  | TUsingAlias of qname * ty
  | TStaticAssert of expr * string option * loc
  | TEmpty

type tu = { tu_index : int; tu_file : string; tu_decls : tdecl list }
type program = { tus : tu list }

let mk_expr at e = { e; at }
let mk_stmt at s = { s; sat = at }
let qual_string (q : qname) =
  String.concat "::" (List.map (fun (n, a) ->
    if a = [] then n else n ^ "<" ^ String.concat "," (List.map (function
      ATy _ -> "?" | AInt _ -> "#" | AName s -> s) a) ^ ">") q)
let last_segment = function [] -> "" | q -> fst (List.nth q (List.length q - 1))
let default_flags () =
  { fl_virtual = false; fl_static = false; fl_constexpr = false; fl_inline = false;
    fl_explicit = false; fl_pure = false; fl_deleted = false; fl_defaulted = false;
    fl_override = false; fl_final = false; fl_const_method = false; fl_c_linkage = false;
    fl_friend_of = None }
