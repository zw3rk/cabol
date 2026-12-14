(** Late O3 passes over closed, named UPLC. *)
open Uplc_ast

(** Reduce literal builtin calls in place, subject to a Flat budget. *)
val fold : term -> term

(** Share repeated payloads only if the complete script shrinks. *)
val share : term -> term
