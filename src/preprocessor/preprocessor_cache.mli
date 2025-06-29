(** Caching module for the CABOL preprocessor *)

type t
(** The cache type *)

val create : unit -> t
(** Create a new empty cache *)

val read_file_cached : t -> string -> string
(** Read a file with caching. The cache is invalidated if the file
    modification time changes. *)

val get_processed : t -> string -> string list -> string option
(** Get cached processed content for given content and seen list *)

val store_processed : t -> string -> string list -> string -> unit
(** Store processed content in cache *)

val clear : t -> unit
(** Clear all caches *)

val stats : t -> string
(** Get cache statistics as a string *)