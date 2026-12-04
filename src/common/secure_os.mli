(** Shared contained-process and descriptor-relative filesystem primitives.
    All paths are Unix byte strings.  Embedded NUL is always rejected. *)

type kind = Regular | Directory | Other

type info = {
  kind : kind;
  dev : int;
  ino : int;
  uid : int;
  mode : int;
  nlink : int;
  size : int;
  gid : int;
}

type wait_observation = Running | Exited of int | Signaled of int

type error =
  | Invalid_input of { operation : string; detail : string }
  | System_error of { operation : string; path : string; cause : Unix.error }
  | Unexpected_error of { operation : string; detail : string }

type spawn_request = {
  program : string;
  cwd : string;
  argv : string array;
  environment : string array;
  close_descriptors : Unix.file_descr array;
  stdout_descriptor : Unix.file_descr;
  stderr_descriptor : Unix.file_descr;
  dev_null_stdin : bool;
}

val error_message : error -> string
val or_raise : ('a, error) result -> 'a
val monotonic_seconds : unit -> (float, error) result
val process_group : unit -> (int, error) result
val session_id : unit -> (int, error) result
val spawn_session : spawn_request -> (int, error) result

val wait_nohang_no_reap : int -> (wait_observation, error) result
val waitid_nohang : int -> (int, error) result
val group_other_count : int -> int -> (int, error) result
val open_directory_nofollow : string -> (Unix.file_descr, error) result
val open_directory_at_nofollow :
  Unix.file_descr -> string -> (Unix.file_descr, error) result
val open_regular_at_nofollow :
  Unix.file_descr -> string -> (Unix.file_descr, error) result
(* D2 compatibility opener.  It is nonblocking and no-follow, but permits a
   special entry so D2 can report its established post-open identity error. *)
val open_entry_at_nofollow :
  Unix.file_descr -> string -> (Unix.file_descr, error) result
val open_exclusive_regular_at :
  Unix.file_descr -> string -> int -> (Unix.file_descr, error) result
val open_lock_at :
  Unix.file_descr -> string -> int -> (Unix.file_descr, error) result
val descriptor_info : Unix.file_descr -> (info, error) result
val entry_info_at : Unix.file_descr -> string -> (info, error) result
val entry_exists_at : Unix.file_descr -> string -> (bool, error) result
val list_directory : Unix.file_descr -> (string array, error) result
val entry_matches_descriptor :
  Unix.file_descr -> string -> Unix.file_descr -> (bool, error) result
val unlinkat : Unix.file_descr -> string -> directory:bool -> (unit, error) result
val mkdirat : Unix.file_descr -> string -> int -> (unit, error) result
val chmod : Unix.file_descr -> int -> (unit, error) result
val fsync : Unix.file_descr -> (unit, error) result
val rename_replace_at :
  Unix.file_descr -> string -> Unix.file_descr -> string -> (unit, error) result
val rename_noreplace_at :
  Unix.file_descr -> string -> Unix.file_descr -> string -> (unit, error) result
val close : Unix.file_descr -> (unit, error) result
