type error_kind =
  | Invalid_input
  | Filesystem_error
  | Identity_error
  | Lock_timeout
  | Cleanup_error

type error = {
  kind : error_kind;
  operation : string;
  detail : string;
}

type operations = {
  open_directory : string -> (Unix.file_descr, string) result;
  open_directory_at : Unix.file_descr -> string -> (Unix.file_descr, string) result;
  open_regular_at : Unix.file_descr -> string -> (Unix.file_descr, string) result;
  create_exclusive : Unix.file_descr -> string -> int -> (Unix.file_descr, string) result;
  open_lock : Unix.file_descr -> string -> int -> (Unix.file_descr, string) result;
  descriptor_info : Unix.file_descr -> (Cabol_common.Secure_os.info, string) result;
  entry_info : Unix.file_descr -> string -> (Cabol_common.Secure_os.info, string) result;
  entry_exists : Unix.file_descr -> string -> (bool, string) result;
  entry_matches : Unix.file_descr -> string -> Unix.file_descr -> (bool, string) result;
  list : Unix.file_descr -> (string array, string) result;
  mkdir : Unix.file_descr -> string -> int -> (unit, string) result;
  unlink : Unix.file_descr -> string -> bool -> (unit, string) result;
  rename_replace : Unix.file_descr -> string -> Unix.file_descr -> string -> (unit, string) result;
  rename_noreplace : Unix.file_descr -> string -> Unix.file_descr -> string -> (unit, string) result;
  chmod : Unix.file_descr -> int -> (unit, string) result;
  fsync : Unix.file_descr -> (unit, string) result;
  close : Unix.file_descr -> (unit, string) result;
  read : Unix.file_descr -> bytes -> int -> int -> (int, string) result;
  write : Unix.file_descr -> bytes -> int -> int -> (int, string) result;
  seek_start : Unix.file_descr -> (unit, string) result;
  lock_try : Unix.file_descr -> (bool, string) result;
  unlock : Unix.file_descr -> (unit, string) result;
  monotonic_seconds : unit -> (float, string) result;
  sleep : float -> (unit, string) result;
  uid : unit -> int;
}

let make_error kind operation detail = Error { kind; operation; detail }

let error_kind value = value.kind
let error_message value = value.operation ^ ": " ^ value.detail

let finite_positive value =
  match classify_float value with
  | FP_normal | FP_subnormal -> value > 0.0
  | FP_zero | FP_infinite | FP_nan -> false

module Make (O : sig val operations : operations end) = struct
  type nonrec error_kind = error_kind =
    | Invalid_input | Filesystem_error | Identity_error | Lock_timeout
    | Cleanup_error
  type nonrec error = error

  type directory = { directory_fd : Unix.file_descr; mutable directory_closed : bool }
  type file = { file_fd : Unix.file_descr; mutable file_closed : bool }

  let error_kind = error_kind
  let error_message = error_message

  let invalid operation detail = make_error Invalid_input operation detail
  let filesystem operation = function
    | Ok value -> Ok value
    | Error detail -> make_error Filesystem_error operation detail

  let valid_leaf leaf =
    let length = String.length leaf in
    length > 0 && length <= 255 && not (String.contains leaf '\000')
    && not (String.contains leaf '/') && leaf <> "." && leaf <> ".."

  let with_leaf operation leaf action =
    if not (valid_leaf leaf) then invalid operation "leaf is not canonical"
    else action ()

  let live_directory operation directory action =
    if directory.directory_closed then invalid operation "directory is closed"
    else action directory.directory_fd

  let live_file operation file action =
    if file.file_closed then invalid operation "file is closed"
    else action file.file_fd

  let open_directory path =
    if String.equal path "" || String.contains path '\000' then
      invalid "open-directory" "path is empty or contains NUL"
    else match filesystem "open-directory" (O.operations.open_directory path) with
      | Error _ as failure -> failure
      | Ok directory_fd -> Ok { directory_fd; directory_closed=false }

  let open_directory_at directory leaf =
    with_leaf "openat-directory" leaf (fun () ->
        live_directory "openat-directory" directory (fun descriptor ->
            match filesystem "openat-directory"
                    (O.operations.open_directory_at descriptor leaf) with
            | Error _ as failure -> failure
            | Ok directory_fd -> Ok { directory_fd; directory_closed=false }))

  let close_directory directory =
    if directory.directory_closed then invalid "close-directory" "directory is already closed"
    else
      match O.operations.close directory.directory_fd with
      | Ok () -> directory.directory_closed <- true; Ok ()
      | Error detail -> make_error Cleanup_error "close-directory" detail

  let close_file file =
    if file.file_closed then invalid "close-file" "file is already closed"
    else
      match O.operations.close file.file_fd with
      | Ok () -> file.file_closed <- true; Ok ()
      | Error detail -> make_error Cleanup_error "close-file" detail

  let open_regular directory leaf =
    with_leaf "openat" leaf (fun () ->
        live_directory "openat" directory (fun descriptor ->
            match filesystem "openat" (O.operations.open_regular_at descriptor leaf) with
            | Error _ as failure -> failure
            | Ok file_fd -> Ok { file_fd; file_closed=false }))

  let create_exclusive directory leaf ~mode =
    if mode < 0 || mode > 0o7777 then invalid "openat-create" "invalid mode"
    else with_leaf "openat-create" leaf (fun () ->
        live_directory "openat-create" directory (fun descriptor ->
            match filesystem "openat-create"
                    (O.operations.create_exclusive descriptor leaf mode) with
            | Error _ as failure -> failure
            | Ok file_fd -> Ok { file_fd; file_closed=false }))

  let descriptor_info file =
    live_file "fstat" file (fun descriptor ->
        filesystem "fstat" (O.operations.descriptor_info descriptor))

  let directory_info directory =
    live_directory "fstat" directory (fun descriptor ->
        filesystem "fstat" (O.operations.descriptor_info descriptor))

  let entry_info directory leaf =
    with_leaf "fstatat" leaf (fun () ->
        live_directory "fstatat" directory (fun descriptor ->
            filesystem "fstatat" (O.operations.entry_info descriptor leaf)))

  let entry_exists directory leaf =
    with_leaf "fstatat" leaf (fun () ->
        live_directory "fstatat" directory (fun descriptor ->
            filesystem "fstatat" (O.operations.entry_exists descriptor leaf)))

  let entry_matches_file directory leaf file =
    with_leaf "fstatat" leaf (fun () ->
        live_directory "fstatat" directory (fun parent ->
            live_file "fstat" file (fun descriptor ->
                filesystem "entry-identity"
                  (O.operations.entry_matches parent leaf descriptor))))

  let entry_matches_directory directory leaf opened =
    with_leaf "fstatat" leaf (fun () ->
        live_directory "fstatat" directory (fun parent ->
            live_directory "fstat" opened (fun descriptor ->
                filesystem "entry-identity"
                  (O.operations.entry_matches parent leaf descriptor))))

  let list directory =
    live_directory "readdir" directory (fun descriptor ->
        filesystem "readdir" (O.operations.list descriptor))

  let mkdir directory leaf ~mode =
    if mode < 0 || mode > 0o7777 then invalid "mkdirat" "invalid mode"
    else with_leaf "mkdirat" leaf (fun () ->
        live_directory "mkdirat" directory (fun descriptor ->
            filesystem "mkdirat" (O.operations.mkdir descriptor leaf mode)))

  let unlink directory leaf ~directory:directory_flag =
    with_leaf "unlinkat" leaf (fun () ->
        live_directory "unlinkat" directory (fun descriptor ->
            filesystem "unlinkat" (O.operations.unlink descriptor leaf directory_flag)))

  let rename operation raw source_directory ~source destination_directory ~destination =
    with_leaf operation source (fun () ->
        with_leaf operation destination (fun () ->
            live_directory operation source_directory (fun source_parent ->
                live_directory operation destination_directory (fun destination_parent ->
                    filesystem operation
                      (raw source_parent source destination_parent destination)))))

  let rename_replace = rename "renameat" O.operations.rename_replace
  let rename_noreplace = rename "renameat-noreplace" O.operations.rename_noreplace

  let chmod file mode =
    if mode < 0 || mode > 0o7777 then invalid "fchmod" "invalid mode"
    else live_file "fchmod" file (fun descriptor ->
        filesystem "fchmod" (O.operations.chmod descriptor mode))

  let fsync_file file =
    live_file "fsync" file (fun descriptor ->
        filesystem "fsync" (O.operations.fsync descriptor))

  let fsync_directory directory =
    live_directory "fsync-directory" directory (fun descriptor ->
        filesystem "fsync-directory" (O.operations.fsync descriptor))

  let write_all file bytes =
    live_file "write" file (fun descriptor ->
        let rec loop offset =
          if offset = Bytes.length bytes then Ok ()
          else match O.operations.write descriptor bytes offset (Bytes.length bytes - offset) with
            | Error detail -> make_error Filesystem_error "write" detail
            | Ok 0 -> make_error Filesystem_error "write" "zero-length progress"
            | Ok count -> loop (offset + count)
        in loop 0)

  let read_capped file ~cap =
    if cap < 0 then invalid "read" "negative byte cap"
    else live_file "read" file (fun descriptor ->
        match filesystem "seek" (O.operations.seek_start descriptor) with
        | Error _ as failure -> failure
        | Ok () ->
            let buffer = Buffer.create (min cap 4096) in
            let scratch = Bytes.create 16384 in
            let rec loop used =
              let remaining = cap - used in
            let requested =
              if remaining >= Bytes.length scratch then Bytes.length scratch
              else remaining + 1
            in
              match O.operations.read descriptor scratch 0 requested with
              | Error detail -> make_error Filesystem_error "read" detail
              | Ok 0 -> Ok (Bytes.of_string (Buffer.contents buffer))
              | Ok count when count > remaining -> invalid "read" "byte cap exceeded"
              | Ok count -> Buffer.add_subbytes buffer scratch 0 count; loop (used + count)
            in loop 0)

  let validate_lock_info descriptor =
    match O.operations.descriptor_info descriptor with
    | Error detail -> make_error Filesystem_error "lock-fstat" detail
    | Ok information ->
        if information.Cabol_common.Secure_os.kind <> Cabol_common.Secure_os.Regular
           || information.uid <> O.operations.uid ()
           || information.mode <> 0o600 || information.nlink <> 1 then
          make_error Identity_error "lock-fstat"
            "lock must be an owner-only regular inode with one link"
        else Ok ()

  let with_lock directory ~leaf ~wait_seconds action =
    if not (finite_positive wait_seconds) then invalid "lock" "wait is not positive and finite"
    else with_leaf "lock" leaf (fun () ->
        live_directory "lock" directory (fun parent ->
            match filesystem "openat-lock" (O.operations.open_lock parent leaf 0o600) with
            | Error _ as failure -> failure
            | Ok descriptor ->
                let finish result =
                  let unlock = O.operations.unlock descriptor in
                  let close = O.operations.close descriptor in
                  match result, unlock, close with
                  | Ok value, Ok (), Ok () -> Ok value
                  | Error error, Ok (), Ok () -> Error error
                  | _, Error detail, _ -> make_error Cleanup_error "unlock" detail
                  | _, _, Error detail -> make_error Cleanup_error "close-lock" detail
                in
                let close_before_lock result =
                  match O.operations.close descriptor with
                  | Ok () -> result
                  | Error detail -> make_error Cleanup_error "close-lock" detail
                in
                let prepared =
                  match O.operations.chmod descriptor 0o600 with
                  | Ok () -> validate_lock_info descriptor
                  | Error detail -> make_error Filesystem_error "lock-fchmod" detail
                in
                match prepared with
                | Error error ->
                    (match O.operations.close descriptor with
                     | Ok () -> Error error
                     | Error detail -> make_error Cleanup_error "close-lock" detail)
                | Ok () ->
                    match O.operations.monotonic_seconds () with
                    | Error detail ->
                        close_before_lock (make_error Filesystem_error "clock" detail)
                    | Ok start ->
                        let deadline = start +. wait_seconds in
                        if classify_float deadline = FP_infinite then
                          close_before_lock
                            (invalid "lock" "wait deadline arithmetic overflows")
                        else
                        let rec acquire () =
                          match O.operations.lock_try descriptor with
                          | Error detail ->
                              close_before_lock
                                (make_error Filesystem_error "lock" detail)
                          | Ok true ->
                              let result =
                                try action () with exn ->
                                  make_error Filesystem_error "locked-action"
                                    (Printexc.to_string exn)
                              in
                              finish result
                          | Ok false ->
                              match O.operations.monotonic_seconds () with
                              | Error detail ->
                                  close_before_lock
                                    (make_error Filesystem_error "clock" detail)
                              | Ok now when now >= deadline ->
                                  (match O.operations.close descriptor with
                                   | Ok () -> make_error Lock_timeout "lock" "wait bound exceeded"
                                   | Error detail -> make_error Cleanup_error "close-lock" detail)
                              | Ok _ ->
                                  (match O.operations.sleep 0.01 with
                                   | Ok () -> acquire ()
                                   | Error detail ->
                                       close_before_lock
                                         (make_error Filesystem_error "lock-sleep" detail))
                        in acquire ()))

  let testing_directory descriptor =
    { directory_fd=descriptor; directory_closed=false }
  [@@warning "-32"]

  let testing_file descriptor =
    { file_fd=descriptor; file_closed=false }
  [@@warning "-32"]
end

let testing_info =
  Cabol_common.Secure_os.
    { kind=Regular; dev=0; ino=0; uid=0; mode=0o600; nlink=1; size=0; gid=0 }

let testing_operations ?(close=(fun _ -> Ok ())) () =
  { open_directory=(fun _ -> Ok Unix.stdin);
    open_directory_at=(fun _ _ -> Ok Unix.stdin);
    open_regular_at=(fun _ _ -> Ok Unix.stdin);
    create_exclusive=(fun _ _ _ -> Ok Unix.stdin);
    open_lock=(fun _ _ _ -> Ok Unix.stdin);
    descriptor_info=(fun _ -> Ok testing_info);
    entry_info=(fun _ _ -> Ok testing_info);
    entry_exists=(fun _ _ -> Ok false);
    entry_matches=(fun _ _ _ -> Ok true);
    list=(fun _ -> Ok [||]);
    mkdir=(fun _ _ _ -> Ok ());
    unlink=(fun _ _ _ -> Ok ());
    rename_replace=(fun _ _ _ _ -> Ok ());
    rename_noreplace=(fun _ _ _ _ -> Ok ());
    chmod=(fun _ _ -> Ok ());
    fsync=(fun _ -> Ok ()); close;
    read=(fun _ _ _ _ -> Ok 0);
    write=(fun _ _ _ length -> Ok length);
    seek_start=(fun _ -> Ok ());
    lock_try=(fun _ -> Ok true);
    unlock=(fun _ -> Ok ());
    monotonic_seconds=(fun () -> Ok 0.0);
    sleep=(fun _ -> Ok ()); uid=(fun () -> 0) }
[@@warning "-32"]
