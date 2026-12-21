(** CardaQL's source tree. Identifiers are folded to lower case; literals and
    source positions retain their spelling. Queries preserve SQL bag semantics. *)
module Loc = struct type t = Cabol_backend.Diagnostic.loc end
type span = Loc.t
(* [Refuse (code, span, message, help)]; [help] is the Wave P1
    optional [help:] guidance threaded into [Diagnostic.t]. *)
exception Refuse of string * span * string * string option
let refuse ?help code span message = raise (Refuse (code, span, message, help))

type typ =
  | Named of string
  | BytesTy of int option
  | ListTy of typ
  | MapTy of typ * typ
  | OptionTy of typ

type type_decl = {
  type_name : string;
  type_body : type_body;
  type_span : span;
}
and type_body =
  | Record of (string * typ) list
  | Variant of variant_arm list
and variant_arm = {
  arm_name : string;
  arm_tag : int;
  arm_fields : (string * typ) list;
  arm_span : span;
}

type expr = { node : expr_node; span : span }
and expr_node =
  | Int of Z.t
  | Bool of bool
  | Bytes of bytes
  | String of string
  | Null
  | Name of string list
  | Star
  | Call of string * expr list
  | Unary of string * expr
  | Binary of string * expr * expr
  | IsNull of expr * bool (** [true] for IS NOT NULL. *)
  | IsArm of expr * string * string list
  | Case of (expr * expr) list * expr option
  | Exists of query
  | ScalarQuery of query
and query = {
  ctes : (string * query) list;
  select : (expr * string option) list;
  from : relation option;
  joins : join list;
  where : expr option;
  group_by : expr list;
  order_by : expr list;
  limit : expr option;
  offset : expr option;
  (* Wave P1: clause spans so GROUP BY / ORDER BY / LIMIT / OFFSET
      errors anchor at the offending clause, not the whole query. *)
  group_span : span option;
  order_span : span option;
  limit_span : span option;
  offset_span : span option;
  query_span : span;
}
and relation = { table : string; alias : string; relation_span : span }
and join = { relation : relation; on : expr option; join_span : span }

type assertion = { label : string; predicate : expr; assertion_span : span }
type validator = {
  validator_name : string;
  purpose : Cabol_kernel.Script_context.purpose;
  datum : (string * typ) option;
  redeemer : (string * typ) option;
  ctes : (string * query) list;
  assertions : assertion list;
  invariants : assertion list;
  validator_span : span;
}
type module_ = {
  path : string;
  types : type_decl list;
  validator : validator;
}
