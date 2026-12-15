(** Steppable CEK debugger engine for [cabol-dap].

    An explicit control/environment/continuation machine over
    [Cabol_backend.Eval_reference] values and primitives (environment
    extension/lookup and saturated-builtin reduction are shared with the
    recursive reference evaluator, so semantics match it exactly).
    Cumulative ExBudget is charged per entered UPLC node at the Plutus
    CEK step price (16,000 CPU / 100 memory per step, startup 100/100),
    plus one step charge per saturated builtin application; this is the
    CEK-step estimate, not a full [pluc] builtin pricing. *)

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
  cpu : int;
  mem : int;
  delta_cpu : int;
  delta_mem : int;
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
