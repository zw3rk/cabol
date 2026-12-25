(** Steppable CEK debugger engine for [cabol-dap].

    An explicit control/environment/continuation machine over
    [Cabol_backend.Eval_reference] values and primitives (environment
    extension/lookup and saturated-builtin reduction are shared with the
    recursive reference evaluator, so semantics match it exactly).
    Cumulative ExBudget is Cardano-exact Plutus V3 pricing (see
    [Cabol_backend.Plutus_v3_cost_model]): startup 100/100, each entered
    UPLC node its CEK step (16,000 CPU / 100 memory), and each saturated
    builtin application its pinned per-builtin @(cpu, mem)@ at the
    argument machine sizes — matching [pluc --costs-stdout] exactly on
    terminating runs. Budget counters are saturating [Int64.t] so
    native and browser builds agree (no 32-bit [int] overflow under
    js_of_ocaml); [steps] counts entered CEK nodes only. *)

type loc = { file : string; line : int; column : int }
(** 1-based DAP source position. *)

type frame = {
  frame_id : int;
  frame_name : string;
  frame_loc : loc option;
  frame_env : Cabol_backend.Eval_reference.env;
}
(** A stack frame snapshot. [frame_env] is internal and not rendered. *)

type budget = {
  cpu : Int64.t;
  mem : Int64.t;
  delta_cpu : Int64.t;
  delta_mem : Int64.t;
  steps : int;
  last_kind : string;
}
(** Cumulative and last-resume-window ExBudget counters. *)

type outcome =
  | Stopped of string (** Stop reason: breakpoint/step/entry *)
  | Finished of Cabol_backend.Eval_reference.t
      (** [Success]/[Failure]/[Unsupported] terminal outcome. *)

type t
(** Debugger session: compiled program + machine state + breakpoints. *)

val create :
  Dap_compile.compiled -> arg:Cabol_uplc.Uplc_ast.constant -> t
(** Start a machine evaluating [program] applied to [arg] (the validator
    entry convention: one Data argument, as in [Eval_reference]). *)

val set_no_debug : t -> bool -> unit
(** [noDebug] launch mode: breakpoints never stop execution. *)

val normalize_path : string -> string
(** Textual path normalization ([.]/empty/[..] collapse) used for
    exact breakpoint file matching (no basename fallback). *)

val file_matches : string -> string -> bool

val set_breakpoints : t -> file:string -> int list -> (int * int option) list
(** Set breakpoints for [file]; returns [(requested, resolved)] pairs
    (resolved is the exact mappable line snapped to, [None] when the
    file has no mappable lines). Replaces any previous set for [file]. *)

val run_to_entry : t -> outcome
(** Advance to the first source-mapped location (for [stopOnEntry]). *)

val continue_run : t -> outcome
(** Run to the next breakpoint, termination, or failure. *)

val step_in : t -> outcome
(** Advance to the next distinct source location (entering calls). *)

val step_over : t -> outcome
(** Advance to the next distinct source location at no greater depth. *)

val step_out : t -> outcome
(** Advance until the current call frame returns. *)

val current_loc : t -> loc option
val frames : t -> frame list
(** Innermost frame first. *)

val locals_of_frame : frame -> (string * Cabol_backend.Eval_reference.value) list
(** Readable lexical bindings for a frame: named environment bindings
    plus de Bruijn stack entries as [$arg<i>]. *)

val budget : t -> budget
val is_finished : t -> bool
val depth : t -> int

val format_value : Cabol_backend.Eval_reference.value -> string
(** Readable rendering of a Plutus value (Data/Int/Bytes/Bool/Constr/
    Value/closure/builtin/delay). *)

val evaluate : t -> frame_id:int -> string -> (string, string) result
(** Evaluate [$cpu]/[$mem]/[$delta_cpu]/[$delta_mem]/[$step] or a
    variable name in the frame's environment; renders the value. *)
