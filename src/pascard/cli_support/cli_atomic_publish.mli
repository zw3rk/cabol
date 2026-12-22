(** Atomic UPLC + source-map pair publication for the PasCard CLI.

    Stages both artifacts under unique same-directory temps, backs up any
    existing destinations, then renames into place. After the first
    destination mutation, every failure path restores prior contents (or
    removes a newly created destination) and cleans temps — exactly once.

    Temp allocation is handled: a missing/unwritable directory yields [Error]
    (not an uncaught [Sys_error]) and releases any already-reserved temps.

    [fs_ops] is a private test seam on this non-public library
    ([pascard_cli_support]): production uses {!default_ops}; focused tests
    inject failures at allocation, backup-2, and publish-2. Not part of
    installed [cabol.pascard]. *)

type fs_ops = {
  rename : string -> string -> unit;
  remove : string -> unit;
  file_exists : string -> bool;
  is_directory : string -> bool;
  write_text : path:string -> string -> unit;
  unique_path : dir:string -> prefix:string -> string;
}

val default_ops : fs_ops

val write_text : path:string -> string -> unit

(** Exact binary write (no trailing newline added): raw Flat bytes. *)
val write_exact : path:string -> string -> unit

val unique_path : dir:string -> prefix:string -> string

(** Publish [uplc_text] to [uplc_path] and [map_json] to [uplc_path ^ ".map"].
    Returns [Error msg] on failure after cleaning staged temps and restoring
    destinations whenever a destination had already been mutated. *)
val publish_uplc_map_pair :
  ?ops:fs_ops ->
  ?exact_uplc:bool ->
  uplc_path:string ->
  uplc_text:string ->
  map_json:string ->
  unit ->
  (unit, string) result

(** Publish every [(path, contents)] entry as one filesystem transaction.
    All destinations must be distinct regular-file paths. The function stages
    every value before it mutates a destination. A later backup or publish
    failure restores every prior destination and removes all temporary files. *)
val publish_text_files_atomically :
  ?ops:fs_ops -> (string * string) list -> (unit, string) result
