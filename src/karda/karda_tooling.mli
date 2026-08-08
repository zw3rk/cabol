(** Additive K5a tooling for the live Karda flagships.

    This module deliberately consumes the live frontend plans and artifacts.
    It has no connection to [Surface.compile_auto] and never evaluates a live
    validator. *)

type command = Plan | Audit_normalize

val run : command -> string list -> int
