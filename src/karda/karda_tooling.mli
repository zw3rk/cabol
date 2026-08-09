(** Additive K5a tooling for the live Karda flagships.

    This module deliberately consumes the live frontend plans and artifacts.
    It has no connection to [Surface.compile_auto] and never evaluates a live
    validator. *)

type command = Plan | Audit_normalize

(** Join retained source locations with exact evidence from an emitted Source
    Map v3.  The result preserves retained-site order; decoder failures are
    returned as stable [SMAP-E...] evidence. *)
val join_source_map_sites :
  loc_map:(string * Cabol_common.Ast.loc) list ->
  source_map:string option ->
  ((string * Cabol_common.Ast.loc) list, string) result

val run : command -> string list -> int
