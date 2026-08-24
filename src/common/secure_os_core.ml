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
  | System_error of {
      operation : string;
      path : string;
      cause : Unix.error;
    }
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

type raw_info = int * int * int * int * int * int * int * int

type operations = {
  monotonic_seconds : unit -> float;
  process_group : unit -> int;
  session_id : unit -> int;
  spawn_session : spawn_request -> int;
  waitid_nohang : int -> int;
  group_other_count : int -> int -> int;
  open_directory_nofollow : string -> Unix.file_descr;
  open_directory_at_nofollow : Unix.file_descr -> string -> Unix.file_descr;
  open_regular_at_nofollow : Unix.file_descr -> string -> Unix.file_descr;
  open_entry_at_nofollow : Unix.file_descr -> string -> Unix.file_descr;
  open_exclusive_regular_at : Unix.file_descr -> string -> int -> Unix.file_descr;
  open_lock_at : Unix.file_descr -> string -> int -> Unix.file_descr;
  descriptor_info : Unix.file_descr -> raw_info;
  entry_info_at : Unix.file_descr -> string -> raw_info;
  entry_exists_at : Unix.file_descr -> string -> bool;
  list_directory : Unix.file_descr -> string array;
  entry_matches_descriptor : Unix.file_descr -> string -> Unix.file_descr -> bool;
  unlinkat : Unix.file_descr -> string -> bool -> unit;
  mkdirat : Unix.file_descr -> string -> int -> unit;
  chmod : Unix.file_descr -> int -> unit;
  fsync : Unix.file_descr -> unit;
  rename_replace_at :
    Unix.file_descr -> string -> Unix.file_descr -> string -> unit;
  rename_noreplace_at :
    Unix.file_descr -> string -> Unix.file_descr -> string -> unit;
  close : Unix.file_descr -> unit;
}

let error_message = function
  | Invalid_input { operation; detail }
  | Unexpected_error { operation; detail } -> operation ^ ": " ^ detail
  | System_error { operation; path; cause } ->
      let target = if String.equal path "" then operation else operation ^ "(" ^ path ^ ")" in
      target ^ ": " ^ Unix.error_message cause

let or_raise = function
  | Ok value -> value
  | Error (Invalid_input { operation; detail }) ->
      invalid_arg (operation ^ ": " ^ detail)
  | Error (System_error { operation; path; cause }) ->
      raise (Unix.Unix_error (cause, operation, path))
  | Error (Unexpected_error { operation; detail }) ->
      failwith (operation ^ ": " ^ detail)

let has_nul value = String.contains value '\000'

let array_has_nul values = Array.exists has_nul values

let raw_info (kind, dev, ino, uid, mode, nlink, size, gid) =
  let kind = match kind with 0 -> Regular | 1 -> Directory | _ -> Other in
  { kind; dev; ino; uid; mode; nlink; size; gid }

let protect operation ?(path="") action =
  try Ok (action ()) with
  | Unix.Unix_error (cause, call, argument) ->
      let operation = if String.equal call "" then operation else call in
      let path = if String.equal argument "" then path else argument in
      Error (System_error { operation; path; cause })
  | Invalid_argument detail -> Error (Invalid_input { operation; detail })
  | exn ->
      Error (Unexpected_error { operation; detail=Printexc.to_string exn })

module Make (O : sig val operations : operations end) = struct
  type nonrec kind = kind = Regular | Directory | Other
  type nonrec info = info = {
    kind : kind;
    dev : int;
    ino : int;
    uid : int;
    mode : int;
    nlink : int;
    size : int;
    gid : int;
  }
  type nonrec wait_observation = wait_observation =
    | Running | Exited of int | Signaled of int
  type nonrec error = error =
    | Invalid_input of { operation : string; detail : string }
    | System_error of { operation : string; path : string; cause : Unix.error }
    | Unexpected_error of { operation : string; detail : string }
  type nonrec spawn_request = spawn_request = {
    program : string;
    cwd : string;
    argv : string array;
    environment : string array;
    close_descriptors : Unix.file_descr array;
    stdout_descriptor : Unix.file_descr;
    stderr_descriptor : Unix.file_descr;
    dev_null_stdin : bool;
  }

  let error_message = error_message
  let or_raise = or_raise

  let reject_nul operation values =
    if List.exists has_nul values then
      Error (Invalid_input { operation; detail="input contains NUL" })
    else Ok ()

  let monotonic_seconds () = protect "clock_gettime" O.operations.monotonic_seconds
  let process_group () = protect "getpgrp" O.operations.process_group
  let session_id () = protect "getsid" O.operations.session_id

  let spawn_session request =
    if String.equal request.program "" then
      Error (Invalid_input { operation="spawn"; detail="program is empty" })
    else if Array.length request.argv = 0 || String.equal request.argv.(0) "" then
      Error (Invalid_input { operation="spawn"; detail="argv or argv[0] is empty" })
    else if has_nul request.program || has_nul request.cwd
            || array_has_nul request.argv || array_has_nul request.environment then
      Error (Invalid_input { operation="spawn"; detail="input contains NUL" })
    else protect "posix_spawn" ~path:request.program
        (fun () -> O.operations.spawn_session request)

  let wait_nohang_no_reap pid =
    match protect "waitid" (fun () -> O.operations.waitid_nohang pid) with
    | Error _ as failure -> failure
    | Ok 0 -> Ok Running
    | Ok encoded when encoded <= 256 -> Ok (Exited (encoded - 1))
    | Ok encoded -> Ok (Signaled (encoded - 257))

  let waitid_nohang pid = protect "waitid" (fun () -> O.operations.waitid_nohang pid)

  let group_other_count group excluded =
    protect "group-enumeration" (fun () -> O.operations.group_other_count group excluded)

  let path_call operation path raw =
    match reject_nul operation [path] with
    | Error _ as failure -> failure
    | Ok () -> protect operation ~path raw

  let leaf_call operation leaf raw = path_call operation leaf raw

  let open_directory_nofollow path =
    path_call "open-directory" path (fun () -> O.operations.open_directory_nofollow path)

  let open_directory_at_nofollow parent leaf =
    leaf_call "openat-directory" leaf
      (fun () -> O.operations.open_directory_at_nofollow parent leaf)

  let open_regular_at_nofollow parent leaf =
    leaf_call "openat" leaf (fun () -> O.operations.open_regular_at_nofollow parent leaf)

  let open_entry_at_nofollow parent leaf =
    leaf_call "openat" leaf (fun () -> O.operations.open_entry_at_nofollow parent leaf)

  let valid_mode mode = mode >= 0 && mode <= 0o7777

  let open_exclusive_regular_at parent leaf mode =
    if not (valid_mode mode) then
      Error (Invalid_input { operation="openat-create"; detail="invalid mode" })
    else leaf_call "openat-create" leaf
        (fun () -> O.operations.open_exclusive_regular_at parent leaf mode)

  let open_lock_at parent leaf mode =
    if not (valid_mode mode) then
      Error (Invalid_input { operation="openat-lock"; detail="invalid mode" })
    else leaf_call "openat-lock" leaf
        (fun () -> O.operations.open_lock_at parent leaf mode)

  let descriptor_info descriptor =
    match protect "fstat" (fun () -> O.operations.descriptor_info descriptor) with
    | Error _ as failure -> failure
    | Ok value -> Ok (raw_info value)

  let entry_info_at parent leaf =
    match leaf_call "fstatat" leaf (fun () -> O.operations.entry_info_at parent leaf) with
    | Error _ as failure -> failure
    | Ok value -> Ok (raw_info value)

  let entry_exists_at parent leaf =
    leaf_call "fstatat" leaf (fun () -> O.operations.entry_exists_at parent leaf)

  let list_directory descriptor =
    protect "readdir" (fun () -> O.operations.list_directory descriptor)

  let entry_matches_descriptor parent leaf descriptor =
    leaf_call "fstatat" leaf
      (fun () -> O.operations.entry_matches_descriptor parent leaf descriptor)

  let unlinkat parent leaf ~directory =
    leaf_call "unlinkat" leaf (fun () -> O.operations.unlinkat parent leaf directory)

  let mkdirat parent leaf mode =
    if not (valid_mode mode) then
      Error (Invalid_input { operation="mkdirat"; detail="invalid mode" })
    else leaf_call "mkdirat" leaf (fun () -> O.operations.mkdirat parent leaf mode)

  let chmod descriptor mode =
    if not (valid_mode mode) then
      Error (Invalid_input { operation="fchmod"; detail="invalid mode" })
    else protect "fchmod" (fun () -> O.operations.chmod descriptor mode)

  let fsync descriptor = protect "fsync" (fun () -> O.operations.fsync descriptor)

  let rename operation raw source_parent source destination_parent destination =
    match reject_nul operation [source; destination] with
    | Error _ as failure -> failure
    | Ok () -> protect operation ~path:destination
        (fun () -> raw source_parent source destination_parent destination)

  let rename_replace_at source_parent source destination_parent destination =
    rename "renameat" O.operations.rename_replace_at
      source_parent source destination_parent destination

  let rename_noreplace_at source_parent source destination_parent destination =
    rename "renameat-noreplace" O.operations.rename_noreplace_at
      source_parent source destination_parent destination

  let close descriptor = protect "close" (fun () -> O.operations.close descriptor)
end

(* This immutable factory exists only in source copies used by focused tests.
   The installed [Secure_os] signature does not expose it. *)
let testing_operations ?(on_call=(fun () -> ())) () =
  let call value = on_call (); value in
  { monotonic_seconds=(fun () -> call 0.0);
    process_group=(fun () -> call 1);
    session_id=(fun () -> call 1);
    spawn_session=(fun _ -> call 1);
    waitid_nohang=(fun _ -> call 0);
    group_other_count=(fun _ _ -> call 0);
    open_directory_nofollow=(fun _ -> call Unix.stdin);
    open_directory_at_nofollow=(fun _ _ -> call Unix.stdin);
    open_regular_at_nofollow=(fun _ _ -> call Unix.stdin);
    open_entry_at_nofollow=(fun _ _ -> call Unix.stdin);
    open_exclusive_regular_at=(fun _ _ _ -> call Unix.stdin);
    open_lock_at=(fun _ _ _ -> call Unix.stdin);
    descriptor_info=(fun _ -> call (0,0,0,0,0,0,0,0));
    entry_info_at=(fun _ _ -> call (0,0,0,0,0,0,0,0));
    entry_exists_at=(fun _ _ -> call false);
    list_directory=(fun _ -> call [||]);
    entry_matches_descriptor=(fun _ _ _ -> call false);
    unlinkat=(fun _ _ _ -> call ());
    mkdirat=(fun _ _ _ -> call ());
    chmod=(fun _ _ -> call ());
    fsync=(fun _ -> call ());
    rename_replace_at=(fun _ _ _ _ -> call ());
    rename_noreplace_at=(fun _ _ _ _ -> call ());
    close=(fun _ -> call ()) }
[@@warning "-32"]
