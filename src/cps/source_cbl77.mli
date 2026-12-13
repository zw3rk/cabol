(** CBL-77 candidacy/rendering core shared by source validation. *)

open Cabol_common.Ast
open Transform_context

val same_ident : string -> string -> bool
val cbl77_data_named : cbl77_decl list -> string -> cbl77_decl list
val cbl77_cond_named : cbl77_decl list -> string -> cbl77_decl list
val cbl77_cond_qualified : cbl77_decl list -> string -> string -> cbl77_decl list
val cbl77_qualified_multi :
  cbl77_decl list -> string -> string list -> cbl77_decl list
val cbl77_message : ?all:cbl77_decl list -> string -> cbl77_decl list -> string
val cbl84_decl_at : string -> loc -> string
val refuse_case_mismatch :
  loc -> string -> string -> string -> 'a
val refuse_case_mismatch_at : loc -> string -> cbl77_decl -> 'a
val refuse_ambiguous_at :
  ?all:cbl77_decl list -> loc -> string -> cbl77_decl list -> unit
val cbl77_scoped_replace_cands :
  cbl77_decl list -> string -> string -> cbl77_decl list
val find_exact_decl : cbl77_decl list -> string -> cbl77_decl option
val cbl84_consumed_indices : string list -> string list -> int list option
val cbl84_ancestor_decl : cbl77_decl list -> cbl77_decl -> int -> cbl77_decl

val cbl77_render_candidates : ?all:cbl77_decl list -> cbl77_decl list -> string list
