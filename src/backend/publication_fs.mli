(** Descriptor-pinned publication filesystem operations.  Final symlinks are
    never followed.  Directory and file handles are opaque and close-aware. *)

type error_kind =
  | Invalid_input
  | Filesystem_error
  | Identity_error
  | Lock_timeout
  | Cleanup_error

type error
type directory
type file

val error_kind : error -> error_kind
val error_message : error -> string
val open_directory : string -> (directory, error) result
val open_directory_at : directory -> string -> (directory, error) result
val close_directory : directory -> (unit, error) result
val open_regular : directory -> string -> (file, error) result
val create_exclusive : directory -> string -> mode:int -> (file, error) result
val close_file : file -> (unit, error) result
val descriptor_info : file -> (Cabol_common.Secure_os.info, error) result
val directory_info : directory -> (Cabol_common.Secure_os.info, error) result
val entry_info : directory -> string -> (Cabol_common.Secure_os.info, error) result
val entry_exists : directory -> string -> (bool, error) result
val entry_matches_file : directory -> string -> file -> (bool, error) result
val entry_matches_directory :
  directory -> string -> directory -> (bool, error) result
val list : directory -> (string array, error) result
val mkdir : directory -> string -> mode:int -> (unit, error) result
val unlink : directory -> string -> directory:bool -> (unit, error) result
val rename_replace :
  directory -> source:string -> directory -> destination:string ->
  (unit, error) result
val rename_noreplace :
  directory -> source:string -> directory -> destination:string ->
  (unit, error) result
val chmod : file -> int -> (unit, error) result
val fsync_file : file -> (unit, error) result
val fsync_directory : directory -> (unit, error) result
val write_all : file -> bytes -> (unit, error) result
val read_capped : file -> cap:int -> (bytes, error) result

(** Open or create a persistent mode-0600 regular lock inode, wait with a
    monotonic bound, run the callback while locked, then unlock and close. *)
val with_lock :
  directory -> leaf:string -> wait_seconds:float ->
  (unit -> ('a, error) result) -> ('a, error) result
