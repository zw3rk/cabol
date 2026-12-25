(** Obj-uplC AST (.m): authentic Objective-C surface over Plutus V3.
    Spans are [Diagnostic.loc] (1-based lines, 0-based columns). *)
type span = Cabol_backend.Diagnostic.loc

exception Refuse of string * span * string * string option
  * Cabol_backend.Diagnostic.related_span list

let refuse ?help ?(related = []) code sp msg =
  raise (Refuse (code, sp, msg, help, related))

let language_id = "obj-uplc"

let lovelace_max = Z.of_string "45000000000000000"
let bps_max = Z.of_int 10000

let dummy_span filename =
  {
    Cabol_backend.Diagnostic.filename;
    line_start = 1;
    line_end = 1;
    col_start = 0;
    col_end = 0;
  }

let origin_of_code code =
  let has sub =
    let n = String.length sub and m = String.length code in
    let rec go i =
      if i + n > m then false
      else if String.sub code i n = sub then true
      else go (i + 1)
    in
    go 0
  in
  if has "LEX" || has "PARSE" then Cabol_backend.Diagnostic.Parser
  else if has "PARAM" || has "CODEC" || has "PURP" then
    Cabol_backend.Diagnostic.Domain
  else Cabol_backend.Diagnostic.Typing

type ty =
  | TNamed of string
  | TListOf of ty
  | TOptionOf of ty

let rec string_of_ty = function
  | TNamed n -> n
  | TListOf t -> "List<" ^ string_of_ty t ^ ">"
  | TOptionOf t -> "Option<" ^ string_of_ty t ^ ">"

let is_int_like_name = function
  | "Int" | "Lovelace" | "Bps" | "PosixTime" -> true
  | _ -> false

let is_bytes_like_name = function
  | "Bytes" | "Pkh" | "PolicyId" | "ScriptHash" | "Hash32" | "AssetName"
  | "TokenName" | "TxId" ->
      true
  | _ -> false

let is_int_like = function
  | TNamed n -> is_int_like_name n
  | _ -> false

let is_bytes_like = function
  | TNamed n -> is_bytes_like_name n
  | _ -> false

let is_bool = function TNamed "Bool" -> true | _ -> false
let is_void = function TNamed ("void" | "Void" | "Unit") -> true | _ -> false

type binop =
  | Add | Sub | Mul | Div | Mod | Eq | Neq | Lt | Lte | Gt | Gte | And | Or

type unop = Neg | Not

type expr_kind =
  | EInt of Z.t
  | EHex of string
  | EStr of string
  | EBool of bool
  | EVar of string
  | EField of expr * string
  | EMsgSend of expr * string list * expr list * span list
      (** receiver, selector keyword parts, args, spans aligned later *)
  | EEncode of expr
  | EDecode of ty * expr
  | ERecordLit of string * (string * expr) list
  | EVariantLit of string * int option * expr list
      (** arm name, explicit variant name option, payload args *)
  | EBinop of binop * expr * expr
  | EUnop of unop * expr

and expr = { e_span : span; e_kind : expr_kind }

and stmt_kind =
  | SDecl of ty * string * expr
  | SAssign of string * expr * span
  | SRequire of expr
  | SReturn of expr option
  | SExpr of expr
  | SIf of expr * stmt list * stmt list option
  | SSwitch of expr * switch_arm list * stmt list option
  | SForIn of ty * string * expr * stmt list
  | SBlock of stmt list
  | SBreak
  | SContinue

and stmt = { s_kind : stmt_kind; s_span : span }

and switch_binder = { sb_ty : ty option; sb_name : string; sb_span : span }

and switch_arm = {
  sa_name : string;
  sa_binders : switch_binder list;
  sa_body : stmt list;
  sa_span : span;
}

type field_decl = { f_name : string; f_ty : ty; f_span : span }

type arm_decl = {
  a_name : string;
  a_tag : int;
  a_fields : field_decl list;
  a_span : span;
}

type type_decl_kind =
  | DRecord of { tag : int; fields : field_decl list }
  | DVariant of { arms : arm_decl list }
  | DOpaque

type type_decl = {
  d_name : string;
  d_kind : type_decl_kind;
  d_span : span;
}

type method_decl = {
  m_ret : ty;
  m_parts : string list;
  m_params : (ty * string * span) list;
  m_body : stmt list;
  m_span : span;
  m_part_spans : span list;
}

let selector_of_method m =
  match m.m_parts with
  | [] -> ""
  | [ p ] when m.m_params = [] -> p
  | parts ->
      String.concat ":" parts ^ ":"

type validator_decl = {
  v_name : string;
  v_purpose : string option;
  v_methods : method_decl list;
  v_span : span;
}

type top_decl =
  | TType of type_decl
  | TParams of field_decl list * span
  | TValidator of validator_decl
  | TImpl of string * method_decl list * span

type program = { prog_decls : top_decl list; prog_span : span }

let mk_expr span e_kind = { e_span = span; e_kind }
let mk_stmt span s_kind = { s_kind; s_span = span }
