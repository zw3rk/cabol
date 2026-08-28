module Operations = struct
  let map result = Result.map_error Cabol_common.Secure_os.error_message result

  let open_directory path = map (Cabol_common.Secure_os.open_directory_nofollow path)
  let open_directory_at parent leaf =
    map (Cabol_common.Secure_os.open_directory_at_nofollow parent leaf)
  let open_regular_at parent leaf =
    map (Cabol_common.Secure_os.open_regular_at_nofollow parent leaf)
  let create_exclusive parent leaf mode =
    map (Cabol_common.Secure_os.open_exclusive_regular_at parent leaf mode)
  let open_lock parent leaf mode =
    map (Cabol_common.Secure_os.open_lock_at parent leaf mode)
  let descriptor_info descriptor = map (Cabol_common.Secure_os.descriptor_info descriptor)
  let entry_info parent leaf = map (Cabol_common.Secure_os.entry_info_at parent leaf)
  let entry_exists parent leaf = map (Cabol_common.Secure_os.entry_exists_at parent leaf)
  let entry_matches parent leaf descriptor =
    map (Cabol_common.Secure_os.entry_matches_descriptor parent leaf descriptor)
  let list descriptor = map (Cabol_common.Secure_os.list_directory descriptor)
  let mkdir parent leaf mode = map (Cabol_common.Secure_os.mkdirat parent leaf mode)
  let unlink parent leaf directory =
    map (Cabol_common.Secure_os.unlinkat parent leaf ~directory)
  let rename_replace source_parent source destination_parent destination =
    map (Cabol_common.Secure_os.rename_replace_at
           source_parent source destination_parent destination)
  let rename_noreplace source_parent source destination_parent destination =
    map (Cabol_common.Secure_os.rename_noreplace_at
           source_parent source destination_parent destination)
  let chmod descriptor mode = map (Cabol_common.Secure_os.chmod descriptor mode)
  let fsync descriptor = map (Cabol_common.Secure_os.fsync descriptor)
  let close descriptor = map (Cabol_common.Secure_os.close descriptor)

  let rec read descriptor buffer offset length =
    try Ok (Unix.read descriptor buffer offset length) with
    | Unix.Unix_error (Unix.EINTR, _, _) -> read descriptor buffer offset length
    | Unix.Unix_error (error, call, path) ->
        Error (Printf.sprintf "%s(%s): %s" call path (Unix.error_message error))

  let rec write descriptor buffer offset length =
    try Ok (Unix.write descriptor buffer offset length) with
    | Unix.Unix_error (Unix.EINTR, _, _) -> write descriptor buffer offset length
    | Unix.Unix_error (error, call, path) ->
        Error (Printf.sprintf "%s(%s): %s" call path (Unix.error_message error))

  let seek_start descriptor =
    try ignore (Unix.lseek descriptor 0 Unix.SEEK_SET); Ok () with
    | Unix.Unix_error (error, call, path) ->
        Error (Printf.sprintf "%s(%s): %s" call path (Unix.error_message error))

  let lock_try descriptor =
    try Unix.lockf descriptor Unix.F_TLOCK 0; Ok true with
    | Unix.Unix_error ((Unix.EACCES | Unix.EAGAIN), _, _) -> Ok false
    | Unix.Unix_error (error, call, path) ->
        Error (Printf.sprintf "%s(%s): %s" call path (Unix.error_message error))

  let unlock descriptor =
    try Unix.lockf descriptor Unix.F_ULOCK 0; Ok () with
    | Unix.Unix_error (error, call, path) ->
        Error (Printf.sprintf "%s(%s): %s" call path (Unix.error_message error))

  let monotonic_seconds () =
    map (Cabol_common.Secure_os.monotonic_seconds ())

  let sleep seconds =
    try ignore (Unix.select [] [] [] seconds); Ok () with
    | Unix.Unix_error (Unix.EINTR, _, _) -> Ok ()
    | Unix.Unix_error (error, call, path) ->
        Error (Printf.sprintf "%s(%s): %s" call path (Unix.error_message error))

  let uid = Unix.getuid

  let operations : Publication_fs_core.operations =
    { open_directory; open_directory_at; open_regular_at; create_exclusive;
      open_lock; descriptor_info; entry_info; entry_exists; entry_matches;
      list; mkdir; unlink; rename_replace; rename_noreplace; chmod; fsync;
      close; read; write; seek_start; lock_try; unlock; monotonic_seconds;
      sleep; uid }
end

include Publication_fs_core.Make (Operations)
