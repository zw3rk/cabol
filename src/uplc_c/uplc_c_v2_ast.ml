(* Dedicated C99 surface for the uplcrane-v2 direct-to-UPLC backend.
   Separate from [Uplc_c_ast] so the Cardano V3 frontend keeps its exact
   closed-world surface (no while/goto/arrays/fn-pointers) untouched. *)
module Loc = struct type t = Cabol_backend.Diagnostic.loc end

type ty =
  | Void
  | Int of { bits : int; signed : bool; is_bool : bool }
  | FloatTy of int (* bits: 32 or 64; storage only *)
  | Ptr of ty
  | Array of ty * int (* length; -1 = incomplete, resolved at decl *)
  | Struct of string * (string * ty) list * int (* tag, fields, pack limit *)
  | Union of string * (string * ty) list * int
  | Named of string (* struct/union/enum tag, resolved via registries *)
  | Fn of ty * (string * ty) list (* return type, named parameter types *)

let int_ty bits signed = Int { bits; signed; is_bool = false }
let bool_ty = Int { bits = 8; signed = false; is_bool = true }
let i32_ty = int_ty 32 true
let u32_ty = int_ty 32 false
let i64_ty = int_ty 64 true
let u64_ty = int_ty 64 false
let ptrdiff_ty = i64_ty

type int_base = Dec | Hex | Oct | Bin
type int_suffix = No_suffix | U_suffix | L_suffix | UL_suffix | LL_suffix | ULL_suffix

type expr = { node : expr_node; at : Loc.t }
and expr_node =
  | IntLit of Z.t * int_base * int_suffix
  | FloatLit of float
  | StringLit of string
  | Name of string
  | Member of expr * string
  | Arrow of expr * string
  | Index of expr * expr
  | Call of expr * expr list
  | Unary of string * expr
  | Binary of string * expr * expr
  | Ternary of expr * expr * expr
  | Cast of ty * expr
  | Assign of string * expr * expr (* op: "=", "+=", ... *)
  | IncDec of expr * int * bool (* target, delta (+1/-1), is_postfix *)
  | SizeofTy of ty
  | SizeofExpr of expr
  | InitList of (string option * expr) list
  | CompoundLit of int * ty * (string option * expr) list
  | Comma of expr * expr

type decl_info = {
  dty : ty;
  dname : string;
  did : int; (* unique per declaration node, assigned by the parser *)
  dinit : expr option;
  dis_static : bool;
  dis_const : bool;
  dis_extern : bool; (* block-scope extern: binds the file-scope global *)
  dat : Loc.t;
}

type stmt = { stmt : stmt_node; at : Loc.t }
and stmt_node =
  | Block of stmt list
  | Decl of decl_info
  | ExprStmt of expr option
  | If of expr * stmt * stmt option
  | While of expr * stmt
  | DoWhile of stmt * expr
  | For of stmt option * expr option * expr option * stmt
  | Switch of expr * (expr option * stmt list) list
  | Break
  | Continue
  | Return of expr option
  | Goto of string
  | Label of string * stmt

type fn_def = {
  fname : string;
  fret : ty;
  fparams : (string * ty) list;
  fbody : stmt option;
  fexport_loop : bool; (* [[uplcrane::export_loop]] *)
  fat : Loc.t;
}

type global_def = { gty : ty; gname : string; ginit : expr option; gconst : bool; gextern : bool; gat : Loc.t }

type declaration =
  | TypedefDecl of string * ty * Loc.t
  | EnumDecl of string * (string * Z.t) list * Loc.t
  | GlobalDecl of global_def
  | FunctionDecl of fn_def

type struct_def = { stag : string; skind : [ `Struct | `Union ]; sfields : (string * ty) list; spack : int; sat : Loc.t }

type program = {
  declarations : declaration list;
  structs : struct_def list;
  enums : (string * (string * Z.t) list) list;
  pack_pragmas : (Loc.t * string) list; (* location, raw body *)
  target : string;
}
