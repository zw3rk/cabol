(** Public FC05 CONTRACT command implementation used by [adabasic_main]. *)

type operation = Compile | Check | Eval | Cost | Format | Explain

val run : ?operation:operation -> string list -> int

(** [run] with an explicit optimization request for this call.

    [check_cli] is the raw command-line class selection. On [Compile] the
    gate merges it with the source file's own [PRAGMA SUPPRESS] directives
    (the same merge the positional route uses) so the refusal can cite a
    directive position; [check_policy] stays the fallback when the source
    contributes nothing. *)
val run_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?check_policy:Cabol_common.Check_policy.t ->
  ?check_cli:Cabol_common.Check_policy.cli ->
  ?operation:operation -> string list -> int
