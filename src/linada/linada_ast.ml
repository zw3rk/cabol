(** LinAda AST. Spans are [Diagnostic.loc] with 1-based lines and
    0-based columns, matching the sibling frontends. *)

type span = Cabol_backend.Diagnostic.loc

(* Wave P1: [Refuse (code, span, message, help, related)] — [help]
    and [related] thread into [Diagnostic.t] at the facade boundary. *)
exception Refuse of string * span * string * string option
  * Cabol_backend.Diagnostic.related_span list

let refuse ?help ?(related = []) code sp msg =
  raise (Refuse (code, sp, msg, help, related))

let language_id = "linada"
let lovelace_max = Z.of_string "45000000000000000"
let dummy_span filename =
  {
    Cabol_backend.Diagnostic.filename;
    line_start = 1;
    line_end = 1;
    col_start = 0;
    col_end = 0;
  }

type cap = CapCopy | CapAffine | CapLinear

type ty =
  | TInt
  | TBool
  | TBytes
  | TPkh
  | TPolicyId
  | TScriptHash
  | THash32
  | TAssetName
  | TTokenName
  | TPosix
  | TLovelace
  | TBps
  | TUnit
  | TOpaque
  | TBlsG1
  | TBlsG2
  | TBlsMl
  | TList of ty
  | TOption of ty
  | TMap of ty * ty
  | TTuple of ty list
  | TBorrow of ty
  | TNamed of string (** user record/variant/alias/opaque or capability *)

type binop =
  | Add
  | Sub
  | Mul
  | Div (** truncating; lowers to [IR.Quot] *)
  | Mod (** truncating remainder; lowers to [IR.Rem] *)
  | Eq
  | Neq
  | Lt
  | Lte
  | Gt
  | Gte
  | And
  | Or

type unop = Neg | Not | Borrow

type expr_kind =
  | EInt of Z.t
  | EHex of string (** raw hex digits; even length => bytes, odd => int *)
  | EStr of string
  | EBool of bool
  | EVar of string
  | EField of expr * string
  | ECall of expr * expr list
  | EDecode of ty * expr
  | EListLit of expr list
  | ETupleLit of expr list
  | ERecordLit of string * (string * expr) list
  | ESome of expr
  | ENone of ty option
  | EBinop of binop * expr * expr
  | EUnop of unop * expr
  | EIf of expr * stmt list * stmt list
  | ERange of expr * expr * bool (** lo, hi, inclusive *)

and expr = { e_span : span; e_kind : expr_kind }

and stmt_kind =
  | SLet of {
      name : string;
      annot : ty option;
      is_mut : bool;
      value : expr;
    }
  | SDestructure of {
      type_name : string;
      binders : (string * string) list; (** field, binder *)
      value : expr;
    }
  | SRequire of expr
  | SReturn of expr
  | SExpr of expr
  | SAssign of string * expr
  | SIf of expr * stmt list * stmt list option
  | SMatch of expr * match_arm list
  | SFor of string * expr * stmt list

and stmt = { s_span : span; s_kind : stmt_kind }

and match_arm = {
  ma_name : string;
  ma_binders : string list;
  ma_body : stmt list;
  ma_span : span;
}

type field_decl = { f_name : string; f_ty : ty; f_span : span }

type arm_decl = {
  a_name : string;
  a_tag : int;
  a_fields : field_decl list;
  a_span : span;
}

type type_decl_kind =
  | DRecord of {
      tag : int;
      fields : field_decl list;
      cap : cap option;
    }
  | DVariant of { arms : arm_decl list; cap : cap option }
  | DAlias of { aliased : ty; range : (Z.t * Z.t) option }
  | DOpaque

type type_decl = {
  d_name : string;
  d_kind : type_decl_kind;
  d_span : span;
}

type param_decl = {
  p_name : string;
  p_ty : ty;
  p_borrow : bool;
  p_span : span;
}

type fn_decl = {
  fn_name : string;
  fn_params : param_decl list;
  fn_return : ty option;
  fn_body : stmt list;
  fn_span : span;
}

type const_decl = {
  c_name : string;
  c_ty : ty option;
  c_value : expr;
  c_span : span;
}

type entry_decl = {
  e_purpose : string;
  e_name : string;
  e_params : param_decl list;
  e_body : stmt list;
  e_span : span;
}

type invariant_decl = {
  i_name : string;
  i_params : param_decl list;
  i_body : stmt list;
  i_span : span;
}

type validator_decl = {
  v_name : string;
  v_span : span;
  v_params : param_decl list;
  v_types : type_decl list;
  v_fns : fn_decl list;
  v_consts : const_decl list;
  v_entries : entry_decl list;
  v_invariants : invariant_decl list;
}

type top_decl =
  | TValidator of validator_decl
  | TType of type_decl
  | TFn of fn_decl
  | TConst of const_decl

type program = { prog_decls : top_decl list; prog_span : span }

(** M1: classify a diagnostic origin from its [LINA-E-*] code. *)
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
  if has "LINA-E-LEX" || has "LINA-E-PARSE" then
    Cabol_backend.Diagnostic.Parser
  else if has "CODEC" || has "PURP" || has "PARAM" then
    Cabol_backend.Diagnostic.Domain
  else Cabol_backend.Diagnostic.Typing

let mk_expr span e_kind = { e_span = span; e_kind }
let mk_stmt span s_kind = { s_span = span; s_kind }

let rec string_of_ty = function
  | TInt -> "Int"
  | TBool -> "Bool"
  | TBytes -> "Bytes"
  | TPkh -> "Pkh"
  | TPolicyId -> "PolicyId"
  | TScriptHash -> "ScriptHash"
  | THash32 -> "Hash32"
  | TAssetName -> "AssetName"
  | TTokenName -> "TokenName"
  | TPosix -> "PosixTime"
  | TLovelace -> "Lovelace"
  | TBps -> "Bps"
  | TUnit -> "Unit"
  | TOpaque -> "Data"
  | TBlsG1 -> "BlsG1"
  | TBlsG2 -> "BlsG2"
  | TBlsMl -> "BlsMlResult"
  | TList t -> "List<" ^ string_of_ty t ^ ">"
  | TOption t -> "Option<" ^ string_of_ty t ^ ">"
  | TMap (k, v) -> "Map<" ^ string_of_ty k ^ ", " ^ string_of_ty v ^ ">"
  | TTuple ts -> "(" ^ String.concat ", " (List.map string_of_ty ts) ^ ")"
  | TBorrow t -> "&" ^ string_of_ty t
  | TNamed n -> n

let is_int_like = function
  | TInt | TLovelace | TBps | TPosix -> true
  | _ -> false

let is_bytes_like = function
  | TBytes | TPkh | TPolicyId | TScriptHash | THash32 | TAssetName | TTokenName ->
      true
  | _ -> false

let is_bls = function TBlsG1 | TBlsG2 | TBlsMl -> true | _ -> false
