(** ADDENDUM 13(6) (user decision 2026-11-23, lane 94 r23): the R1
    always-accept classifier. See [r1_warning.ml]. *)

(** Stable warning code for the R1 always-accept diagnostic. *)
val code : string

(** Exact warning sentence (pinned by OUnit). *)
val message : string

(** [true] exactly when the compiled artifact accepts every transaction:
    no outer-spine binder occurs free in the body and the program applied
    to unit argument(s) evaluates to unit. Never raises. *)
val accepts_everything : Cabol_backend.Backend_artifacts.t -> bool

(** [format ~command span] renders the full stderr line, e.g.
    [cardalog compile: warning: CLOG-W3105: f.clog:5:1: this script
    accepts every transaction (no purpose declared)]. *)
val format : command:string -> Syntax.span -> string
