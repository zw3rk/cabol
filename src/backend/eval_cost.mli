(** Cost-attribution trace over the reference evaluator.

    Counts CEK steps by kind and records saturated builtin calls with
    argument sizes, grouped by innermost enclosing binding. Costing
    itself lives in [scripts/cost/costmodel.py]. *)

open Cabol_uplc

type measure =
  | MInt of string
  | MLen of int
  | MSize of int
  | MNull

type arg_ident = {
  oid : int option;
  hash : string option;
  spine : (int * int option) option;
}

type builtin_call = {
  name : string;
  sizes : measure list;
  scope : string list;
  ident : arg_ident list;
}

type trace = {
  outcome : string;
  steps : (string * int) list;
  steps_by_scope : (string * (string * int) list) list;
  scope_stacks : (string * string list) list;
  calls : builtin_call list;
  budget_used : int;
}

val run_program : Uplc_ast.program -> Uplc_ast.constant list -> trace

val yojson_of_trace : trace -> Yojson.Safe.t
