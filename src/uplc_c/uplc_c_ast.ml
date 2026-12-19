(* ISO C surface syntax. Locations survive preprocessing and lowering. *)
module Loc = struct type t = Cabol_backend.Diagnostic.loc end
type ty =
  | Const of ty
  | Named of string
  | Pointer of bool * ty
  | List of ty
  | Map of ty * ty
  | Record of int * (string * ty) list
  | Union of (string * ty) list
type expr = { node : expr_node; at : Loc.t }
and expr_node =
  | Int of Z.t | FloatLit of float | String of string | Bool of bool | Name of string
  | Member of expr * string | Index of expr * expr
  | Call of string * expr list
  | Unary of string * expr | Binary of string * expr * expr
  | Conditional of expr * expr * expr | Cast of ty * expr
  | Init of (string option * expr) list
type stmt = { stmt : stmt_node; at : Loc.t }
and stmt_node =
  | Block of stmt list
  | Decl of ty * bool * string * expr option
  | Assign of expr * string * expr
  | Expr of expr
  | If of expr * stmt * stmt option
  | Switch of expr * (expr option * stmt list) list
  | For of stmt * expr * stmt * stmt
  | Break | Continue | Return of expr option
type fn = {
  name : string; result : ty; params : (string * ty) list;
  body : stmt option; purpose : string option; library : string option;
  at : Loc.t;
}
type declaration =
  | Typedef of string * ty * Loc.t
  | Enum of string * (string * Z.t) list * Loc.t
  | Global of ty * string * expr * Loc.t
  | Function of fn
type pragma = { kind : string; text : string; at : Loc.t }
type program = { target : string; declarations : declaration list; pragmas : pragma list }
