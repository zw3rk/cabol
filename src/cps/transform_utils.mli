(** Name supply for shared CPS optimization and source occurrence helpers. *)
val with_compiler_state_lock : (unit -> 'a) -> 'a

(** Generate fresh variable names *)
val fresh_var : string -> Cps_ast.var

(** Exact 10^n by integer arithmetic. *)
val int_pow10 : int -> int

val fresh_cont : string -> Cps_ast.cont

val reset_var_counter : unit -> unit

val current_stmt_loc : Cabol_common.Ast.loc option ref

(** Source span of a token occurrence (matched by physical identity,
    [(string_object, id, loc)] triples as recorded by the parser). *)
val occ_loc_of :
  (string * int * Cabol_common.Ast.loc) list ->
  string ->
  Cabol_common.Ast.loc option

(** Run [body ()] with [current_stmt_loc] temporarily set to [loc].
    Restores the previous value (even on exception) so nested
    statement transforms compose correctly. *)
val with_stmt_loc : Cabol_common.Ast.loc -> (unit -> 'a) -> 'a
