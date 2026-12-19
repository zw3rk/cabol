(** Shared [run]/[eval]/[cost] evaluation plumbing for all five uniform
    CLIs: datum/redeemer/context parsing, in-tree [Eval_reference]
    evaluation, optional external [pluc] evaluation, and the uniform
    cost report (Flat bytes, AST size, ExBudget). *)

open Cabol_uplc

(** The three evaluation inputs of the uniform CLI. All optional:
    absent everything evaluates against the default unit context. *)
type inputs = {
  datum : Uplc_ast.data option;
  redeemer : Uplc_ast.data option;
  context : Uplc_ast.data option;
}

val no_inputs : inputs

val parse_data : string -> (Uplc_ast.data, string) result
(** Parse one datum/redeemer/context value: Plutus Data CBOR hex
    (optional [0x] prefix), [@FILE] (file contents, trimmed), or a path
    to an existing file whose trimmed contents are CBOR hex. *)

val ast_size : Uplc_ast.program -> int
(** Number of UPLC term nodes (located wrappers transparent). *)

val flat_bytes_gated :
  target:Backend_config.target -> Backend_artifacts.t -> bytes option
(** Direct flat emission through the gated [Flat_encode] encoder for
    [target] (never [pluc --output-format flat]); [None] fail-closed. *)

val flat_bytes : Backend_artifacts.t -> int option
(** Byte length of the in-tree Flat encoding of the artifact program,
    [None] when the term is not flat-encodable in-tree (e.g. open). *)

val spending_context_data :
  datum:Uplc_ast.data option -> redeemer:Uplc_ast.data option -> Uplc_ast.data
(** Minimal Plutus V3 [ScriptContext] Data for a Spending ScriptInfo
    carrying the given datum ([Nothing] when absent) and redeemer
    (integer [0] when absent). TxInfo fields are the empty teaching
    fixture shape from [Cabol_kernel.Sc_fixture]. *)

val evaluate : Backend_artifacts.t -> inputs -> Eval_reference.t
(** Evaluate through the in-tree reference evaluator: the supplied
    context when present, else a Spending context built from
    datum/redeemer, else the default unit argument. *)

val pluc_evaluate :
  Backend_artifacts.t -> inputs -> (Pluc_process.contained_result, string) result
(** Evaluate through external [pluc] with the same argument selection
    as {!evaluate} ([--arg] flags). [Error] when pluc is unavailable or
    the contained run fails before producing a result. *)

val cost_lines :
  ?cpu_mem:(int * int) -> Backend_artifacts.t -> string list
(** Uniform cost report lines: [flat_bytes=], [ast_size=], and
    [cpu= mem=] (or [cpu=none mem=none] with an explanatory final line
    when no ExBudget measurement is available). *)

val run_outcome_lines : string -> Eval_reference.t -> string list
(** [<cmd>: <outcome>] line plus, for failures, the outcome detail. *)
