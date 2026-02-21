(** Track statement locations for debugging support *)

open Cabol_common.Ast

(** Statement location info *)
type stmt_loc = {
  kind : string;  (* Statement type: "compute", "if", "move", etc. *)
  loc : loc;      (* Source location *)
  desc : string;  (* Human-readable description *)
}

(** Reset the statement counter for deterministic output *)
val reset_statement_counter : unit -> unit

(** Build a map of statement locations from AST *)
val collect_statement_locations : program -> stmt_loc list

(** Find all locations (both identifiers and statements) *)
val collect_all_locations : program -> (string * loc) list