(** Caching module for the CABOL preprocessor *)

type t
(** The cache type *)

val create : unit -> t
(** Create a new empty cache *)

val get_mtime : string -> float option
(** File modification time, or [None] when the file cannot be statted.
    Exposed so tests can pin the no-sentinel contract. *)

val read_file_cached : t -> string -> string
(** Read a file with caching. The cache is invalidated if the file
    modification time changes. *)

val clear : t -> unit
(** Clear all caches *)

val stats : t -> string
(** Get cache statistics as a string *)
