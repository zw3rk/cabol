module Raw = struct
  external monotonic_seconds : unit -> float = "cabol_secure_os_monotonic_seconds"
  external process_group : unit -> int = "cabol_secure_os_process_group"
  external session_id : unit -> int = "cabol_secure_os_session_id"
  external spawn_session : Secure_os_core.spawn_request -> int =
    "cabol_secure_os_spawn_session"
  external waitid_nohang : int -> int = "cabol_secure_os_waitid_nohang"
  external group_other_count : int -> int -> int = "cabol_secure_os_group_other_count"
  external open_directory_nofollow : string -> Unix.file_descr =
    "cabol_secure_os_open_directory_nofollow"
  external open_directory_at_nofollow : Unix.file_descr -> string -> Unix.file_descr =
    "cabol_secure_os_open_directory_at_nofollow"
  external open_regular_at_nofollow : Unix.file_descr -> string -> Unix.file_descr =
    "cabol_secure_os_open_regular_at_nofollow"
  external open_entry_at_nofollow : Unix.file_descr -> string -> Unix.file_descr =
    "cabol_secure_os_open_entry_at_nofollow"
  external open_exclusive_regular_at : Unix.file_descr -> string -> int -> Unix.file_descr =
    "cabol_secure_os_open_exclusive_regular_at_mode"
  external open_lock_at : Unix.file_descr -> string -> int -> Unix.file_descr =
    "cabol_secure_os_open_lock_at"
  external descriptor_info : Unix.file_descr -> Secure_os_core.raw_info =
    "cabol_secure_os_descriptor_info"
  external entry_info_at : Unix.file_descr -> string -> Secure_os_core.raw_info =
    "cabol_secure_os_entry_info_at"
  external entry_exists_at : Unix.file_descr -> string -> bool =
    "cabol_secure_os_entry_exists_at"
  external list_directory : Unix.file_descr -> string array =
    "cabol_secure_os_list_directory"
  external entry_matches_descriptor : Unix.file_descr -> string -> Unix.file_descr -> bool =
    "cabol_secure_os_entry_matches_descriptor"
  external unlinkat : Unix.file_descr -> string -> bool -> unit =
    "cabol_secure_os_unlinkat"
  external mkdirat : Unix.file_descr -> string -> int -> unit =
    "cabol_secure_os_mkdirat_mode"
  external chmod : Unix.file_descr -> int -> unit = "cabol_secure_os_fchmod"
  external fsync : Unix.file_descr -> unit = "cabol_secure_os_fsync"
  external rename_replace_at :
    Unix.file_descr -> string -> Unix.file_descr -> string -> unit =
    "cabol_secure_os_renameat_replace"
  external rename_noreplace_at :
    Unix.file_descr -> string -> Unix.file_descr -> string -> unit =
    "cabol_secure_os_renameat_noreplace_between"

  let close = Unix.close

  let operations : Secure_os_core.operations =
    { monotonic_seconds; process_group; session_id; spawn_session;
      waitid_nohang; group_other_count;
      open_directory_nofollow; open_directory_at_nofollow;
      open_regular_at_nofollow; open_entry_at_nofollow;
      open_exclusive_regular_at; open_lock_at;
      descriptor_info; entry_info_at; entry_exists_at; list_directory;
      entry_matches_descriptor; unlinkat; mkdirat; chmod; fsync;
      rename_replace_at; rename_noreplace_at; close }
end

include Secure_os_core.Make (Raw)
