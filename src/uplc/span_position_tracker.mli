(** Enhanced position tracker with span support
    
    This module extends the basic position tracker with support for
    hierarchical span tracking during code generation.
*)

open Cabol_common
open Span_tree

type t

(** Create a new span-aware tracker *)
val create : unit -> t

(** Get current position *)
val current_position : t -> position

(** Advance position by string content *)
val advance : t -> string -> unit

(** Start a new span at current position *)
val start_span : t -> ?source_loc:Ast.loc -> ?name:string -> unit -> span

(** End a span at current position *)
val end_span : t -> span -> unit

(** Get the root span *)
val get_root_span : t -> span option

(** Add text with automatic span creation *)
val add_with_span : t -> ?source_loc:Ast.loc -> ?name:string -> string -> span