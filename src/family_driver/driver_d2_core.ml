module type D1 = sig
  type artifact_kind
  type exit_disposition = Success | Controlled_reject | Evidence_error
  type error

  module Entry : sig
    type t
    val route_id : t -> string
    val argv : t -> string array
    val artifact_directory : t -> string
    val outputs : t -> (artifact_kind * string) array
    val classify_exit : t -> int -> exit_disposition
  end

  module Plan : sig
    type t
    val entries : t -> Entry.t list
    val artifact_root : t -> string
    val invocation_directory : t -> string
    val revalidate : t -> (unit, error) result
  end

  val error_code : error -> string
  val error_message : error -> string
end

type child_fault =
  | Child_ok
  | Child_setsid_failure
  | Child_chdir_failure
  | Child_redirect_failure
  | Child_exec_failure
[@@warning "-37"]

type hooks = {
  before_claim : unit -> unit;
  after_claim : string -> unit;
  before_spawn : string -> unit;
  spawn_pipe_failure : string -> bool;
  spawn_fork_failure : string -> bool;
  child_fault : string -> child_fault;
  after_spawn : string -> int -> unit;
  select_failure : unit -> bool;
  read_failure : string -> [ `Stdout | `Stderr | `Setup ] -> bool;
  wait_failure : string -> bool;
  before_layout_capture : unit -> unit;
  before_snapshot_open : string -> unit;
  snapshot_open_failure : string -> bool;
  snapshot_stat_failure : string -> bool;
  snapshot_read_failure : string -> bool;
  before_snapshot_read : string -> unit;
  snapshot_close_failure : string -> bool;
  before_release : unit -> unit;
}

let no_hooks = {
  before_claim=(fun () -> ());
  after_claim=(fun _ -> ());
  before_spawn=(fun _ -> ());
  spawn_pipe_failure=(fun _ -> false);
  spawn_fork_failure=(fun _ -> false);
  child_fault=(fun _ -> Child_ok);
  after_spawn=(fun _ _ -> ());
  select_failure=(fun () -> false);
  read_failure=(fun _ _ -> false);
  wait_failure=(fun _ -> false);
  before_layout_capture=(fun () -> ());
  before_snapshot_open=(fun _ -> ());
  snapshot_open_failure=(fun _ -> false);
  snapshot_stat_failure=(fun _ -> false);
  snapshot_read_failure=(fun _ -> false);
  before_snapshot_read=(fun _ -> ());
  snapshot_close_failure=(fun _ -> false);
  before_release=(fun () -> ());
}

type policy = {
  wall_seconds : float;
  output_bytes : int;
  term_grace_seconds : float;
  group_settle_seconds : float;
  descendant_settle_seconds : float;
}

let production_policy = {
  wall_seconds=600.0;
  output_bytes=2_000_000;
  term_grace_seconds=2.0;
  group_settle_seconds=2.0;
  descendant_settle_seconds=0.05;
}

let monotonic_seconds () =
  Cabol_common.Secure_os.(or_raise (monotonic_seconds ()))

let spawn_session cwd argv environment descriptors =
  if Array.length argv = 0 then invalid_arg "Driver_d2 argv is empty";
  if Array.length descriptors <> 6 then
    invalid_arg "Driver_d2 descriptor vector has invalid length";
  Cabol_common.Secure_os.(or_raise
      (spawn_session
         { program=argv.(0); cwd; argv; environment;
           close_descriptors=descriptors;
           stdout_descriptor=descriptors.(1);
           stderr_descriptor=descriptors.(3);
           dev_null_stdin=true }))

let waitid_nohang pid =
  Cabol_common.Secure_os.(or_raise (waitid_nohang pid))

let group_other_count group excluded =
  Cabol_common.Secure_os.(or_raise (group_other_count group excluded))

let open_directory_nofollow path =
  Cabol_common.Secure_os.(or_raise (open_directory_nofollow path))

let open_regular_at_nofollow directory leaf =
  Cabol_common.Secure_os.(or_raise (open_entry_at_nofollow directory leaf))

let unlinkat directory leaf directory_flag =
  Cabol_common.Secure_os.(or_raise
      (unlinkat directory leaf ~directory:directory_flag))

let entry_matches_descriptor parent leaf descriptor =
  Cabol_common.Secure_os.(or_raise
      (entry_matches_descriptor parent leaf descriptor))

module Make (D1 : D1) = struct
  type disposition = D1.exit_disposition =
    | Success
    | Controlled_reject
    | Evidence_error

  type process_status = Exited of int | Signaled of int

  type identity = {
    dev : int;
    ino : int;
    uid : int;
    kind : Unix.file_kind;
    perm : int;
    nlink : int;
    size : int;
    mtime : float;
    ctime : float;
  }

  type output = {
    kind : D1.artifact_kind;
    path : string;
    identity : identity option;
  }

  type observation = {
    entry : D1.Entry.t;
    status : process_status;
    disposition : disposition;
    stdout : bytes;
    stderr : bytes;
    outputs : output array;
  }

  type error = {
    code : string;
    location : string;
    detail : string;
    normalized_exit : int option;
  }

  type route_layout = {
    entry : D1.Entry.t;
    directory : string;
    directory_identity : identity;
    expected_outputs : (D1.artifact_kind * string) array;
  }

  type layout = {
    root : string;
    root_identity : identity;
    marker : string;
    marker_identity : identity;
    routes : route_layout array;
  }

  type run = {
    observations : observation list;
    layout : layout;
    captured : output array array;
    mutable released : bool;
    hooks : hooks;
  }

  type snapshot_presence = Missing | Present

  type snapshot_output = {
    snapshot_kind : D1.artifact_kind;
    snapshot_path : string;
    snapshot_presence : snapshot_presence;
    snapshot_bytes : bytes option;
    snapshot_length : int option;
    snapshot_sha256 : Cabol_family_evidence.Sha256_hex.t option;
  }

  type snapshot_observation = {
    snapshot_entry : D1.Entry.t;
    snapshot_status : process_status;
    snapshot_disposition : disposition;
    snapshot_stdout : bytes;
    snapshot_stderr : bytes;
    snapshot_outputs : snapshot_output array;
  }

  type snapshot = {
    snapshot_observations : snapshot_observation list;
  }

  let error ?normalized_exit code location detail =
    Error { code; location; detail; normalized_exit }

  let error_code value = value.code
  let error_location value = value.location
  let error_message value =
    if String.equal value.location "" then value.detail
    else value.location ^ ": " ^ value.detail
  let normalized_exit value = value.normalized_exit

  let protect code location action =
    try Ok (action ()) with
    | Unix.Unix_error (kind, call, path) ->
        error code location
          (Printf.sprintf "%s(%s): %s" call path (Unix.error_message kind))
    | Sys_error message -> error code location message
    | exn -> error code location (Printexc.to_string exn)

  let ( let* ) value next =
    match value with Ok value -> next value | Error _ as value -> value

  let identity stats = {
    dev=stats.Unix.st_dev;
    ino=stats.Unix.st_ino;
    uid=stats.Unix.st_uid;
    kind=stats.Unix.st_kind;
    perm=stats.Unix.st_perm land 0o777;
    nlink=stats.Unix.st_nlink;
    size=stats.Unix.st_size;
    mtime=stats.Unix.st_mtime;
    ctime=stats.Unix.st_ctime;
  }

  let same_identity left right =
    left.dev = right.dev && left.ino = right.ino && left.uid = right.uid
    && left.kind = right.kind && left.perm = right.perm
    &&
    (left.kind = Unix.S_DIR
     || (left.nlink = right.nlink && left.size = right.size
         && left.mtime = right.mtime && left.ctime = right.ctime))

  let current_uid () = (Unix.geteuid () : int)

  let inspect_directory ~code ~location path =
    let* stats = protect code location (fun () -> Unix.lstat path) in
    if stats.Unix.st_kind <> Unix.S_DIR then
      error code location "expected a directory"
    else if stats.Unix.st_uid <> current_uid () then
      error code location "directory owner changed"
    else if stats.Unix.st_perm land 0o777 <> 0o700 then
      error code location "directory mode is not 0700"
    else Ok (identity stats)

  let inspect_regular ~code ~location ~mode path =
    let* stats = protect code location (fun () -> Unix.lstat path) in
    if stats.Unix.st_kind <> Unix.S_REG then
      error code location "expected a regular file"
    else if stats.Unix.st_uid <> current_uid () then
      error code location "file owner changed"
    else if stats.Unix.st_nlink <> 1 then
      error code location "file link count is not one"
    else if stats.Unix.st_perm land 0o777 <> mode then
      error code location (Printf.sprintf "file mode is not %04o" mode)
    else Ok (identity stats)

  let inspect_output path =
    try
      let stats = Unix.lstat path in
      if stats.Unix.st_kind <> Unix.S_REG then
        error "output-not-regular" path "typed output is not a regular file"
      else if stats.Unix.st_uid <> current_uid () then
        error "output-owner-changed" path "typed output owner changed"
      else if stats.Unix.st_nlink <> 1 then
        error "output-link-count" path "typed output link count is not one"
      else Ok (Some (identity stats))
    with
    | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok None
    | Unix.Unix_error (kind, call, argument) ->
        error "output-stat-failed" path
          (Printf.sprintf "%s(%s): %s" call argument (Unix.error_message kind))

  let read_directory path =
    let* directory = protect "layout-open-failed" path (fun () -> Unix.opendir path) in
    let result =
      protect "layout-read-failed" path (fun () ->
          let rec loop names =
            try
              let name = Unix.readdir directory in
              if String.equal name "." || String.equal name ".." then loop names
              else loop (name :: names)
            with End_of_file -> List.sort String.compare names
          in
          loop [])
    in
    let close_result = protect "layout-close-failed" path (fun () -> Unix.closedir directory) in
    match result, close_result with
    | Ok names, Ok () -> Ok names
    | (Error _ as value), _ -> value
    | Ok _, (Error _ as value) -> value

  let basename path = Filename.basename path

  let validate_route_shape root entry =
    let route_id = D1.Entry.route_id entry in
    let directory = D1.Entry.artifact_directory entry in
    if not (String.equal (Filename.dirname directory) root)
       || not (String.equal (basename directory) route_id) then
      error "route-directory-mismatch" route_id directory
    else
      let outputs = D1.Entry.outputs entry in
      let seen = Hashtbl.create (Array.length outputs) in
      let rec loop index =
        if index = Array.length outputs then Ok outputs
        else
          let _, path = outputs.(index) in
          let leaf = basename path in
          if not (String.equal (Filename.dirname path) directory)
             || String.equal leaf "." || String.equal leaf ".." then
            error "output-path-mismatch" route_id path
          else if Hashtbl.mem seen leaf then
            error "duplicate-output-path" route_id path
          else begin
            Hashtbl.add seen leaf ();
            loop (index + 1)
          end
      in
      let* outputs = loop 0 in
      let* directory_identity =
        inspect_directory ~code:"route-directory-invalid" ~location:route_id directory
      in
      Ok { entry; directory; directory_identity; expected_outputs=outputs }

  let write_all fd value =
    let rec loop offset =
      if offset < String.length value then
        try
          let count = Unix.write_substring fd value offset (String.length value - offset) in
          if count = 0 then raise End_of_file else loop (offset + count)
        with Unix.Unix_error (Unix.EINTR, _, _) -> loop offset
    in
    loop 0

  let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

  let claim_layout hooks plan =
    let* () = protect "before-claim-hook-failed" "artifact-root" hooks.before_claim in
    let root = D1.Plan.artifact_root plan in
    let marker = Filename.concat root ".cabol-driver-d2-claim" in
    let* () =
      try
        ignore (Unix.lstat marker);
        error "plan-already-claimed" "artifact-root" "D2 ownership marker exists"
      with
      | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ()
      | Unix.Unix_error (kind, call, argument) ->
          error "claim-stat-failed" "artifact-root"
            (Printf.sprintf "%s(%s): %s" call argument (Unix.error_message kind))
    in
    let* () =
      match D1.Plan.revalidate plan with
      | Ok () -> Ok ()
      | Error value ->
          error ("d1-" ^ D1.error_code value) "plan" (D1.error_message value)
    in
    let* root_identity =
      inspect_directory ~code:"artifact-root-invalid" ~location:"artifact-root" root
    in
    let entries = D1.Plan.entries plan |> Array.of_list in
    let routes = Array.make (Array.length entries) None in
    let rec inspect index =
      if index = Array.length entries then Ok ()
      else
        let* route = validate_route_shape root entries.(index) in
        routes.(index) <- Some route;
        inspect (index + 1)
    in
    let* () = inspect 0 in
    let routes = Array.map Option.get routes in
    let route_names =
      Array.to_list routes |> List.map (fun route -> basename route.directory)
      |> List.sort String.compare
    in
    let* root_names = read_directory root in
    if root_names <> route_names then
      error "artifact-root-unexpected-content" "artifact-root"
        "D1 root changed before D2 claim"
    else
      let flags = [Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL] in
      let marker_result =
        try Ok (Unix.openfile marker flags 0o600) with
        | Unix.Unix_error (Unix.EEXIST, _, _) ->
            error "plan-already-claimed" "artifact-root" "D2 ownership marker exists"
        | Unix.Unix_error (kind, call, argument) ->
            error "claim-create-failed" "artifact-root"
              (Printf.sprintf "%s(%s): %s" call argument (Unix.error_message kind))
      in
      let* marker_fd = marker_result in
      let marker_write =
        protect "claim-write-failed" "artifact-root" (fun () ->
            Unix.fchmod marker_fd 0o600;
            write_all marker_fd "cabol.family.driver.d2\0001\000";
            Unix.fsync marker_fd)
      in
      let marker_close = protect "claim-close-failed" "artifact-root" (fun () -> Unix.close marker_fd) in
      (match marker_write, marker_close with
       | (Error _ as primary), _ -> close_noerr marker_fd; (try Unix.unlink marker with _ -> ()); primary
       | Ok (), (Error _ as primary) -> (try Unix.unlink marker with _ -> ()); primary
       | Ok (), Ok () ->
           let* marker_identity =
             inspect_regular ~code:"claim-invalid" ~location:"artifact-root" ~mode:0o600 marker
           in
           Ok { root; root_identity; marker; marker_identity; routes })

  let verify_identity ~code ~location expected path =
    let* actual = protect code location (fun () -> Unix.lstat path |> identity) in
    if same_identity expected actual then Ok ()
    else error code location
        (Printf.sprintf
           "filesystem identity changed (dev=%d/%d ino=%d/%d uid=%d/%d kind=%s perm=%04o/%04o nlink=%d/%d)"
           expected.dev actual.dev expected.ino actual.ino expected.uid actual.uid
           (match expected.kind with Unix.S_REG -> "reg" | Unix.S_DIR -> "dir"
            | Unix.S_CHR -> "chr" | Unix.S_BLK -> "blk" | Unix.S_LNK -> "lnk"
            | Unix.S_FIFO -> "fifo" | Unix.S_SOCK -> "sock")
           expected.perm actual.perm expected.nlink actual.nlink)

  let capture_layout hooks layout =
    let* () = protect "before-layout-hook-failed" "artifact-root"
        hooks.before_layout_capture in
    let* () = verify_identity ~code:"artifact-root-changed" ~location:"artifact-root"
        layout.root_identity layout.root in
    let* () = verify_identity ~code:"claim-changed" ~location:"artifact-root"
        layout.marker_identity layout.marker in
    let captured = Array.make (Array.length layout.routes) [||] in
    let rec routes index =
      if index = Array.length layout.routes then Ok ()
      else
        let route = layout.routes.(index) in
        let route_id = D1.Entry.route_id route.entry in
        let* () = verify_identity ~code:"route-directory-changed" ~location:route_id
            route.directory_identity route.directory in
        let states = Array.make (Array.length route.expected_outputs) None in
        let rec outputs output_index =
          if output_index = Array.length route.expected_outputs then Ok ()
          else
            let kind, path = route.expected_outputs.(output_index) in
            let* found = inspect_output path in
            states.(output_index) <- Some { kind; path; identity=found };
            outputs (output_index + 1)
        in
        let* () = outputs 0 in
        let states = Array.map Option.get states in
        let expected_names =
          Array.to_list states
          |> List.filter_map (fun output ->
              match output.identity with None -> None | Some _ -> Some (basename output.path))
          |> List.sort String.compare
        in
        let* actual_names = read_directory route.directory in
        if actual_names <> expected_names then
          error "artifact-route-unexpected-content" route_id
            "route contains an undeclared or missing output"
        else begin
          captured.(index) <- states;
          routes (index + 1)
        end
    in
    let* () = routes 0 in
    let expected_root =
      basename layout.marker
      :: (Array.to_list layout.routes |> List.map (fun route -> basename route.directory))
      |> List.sort String.compare
    in
    let* actual_root = read_directory layout.root in
    if actual_root <> expected_root then
      error "artifact-root-unexpected-content" "artifact-root"
        "root contains an undeclared entry"
    else Ok captured

  let release_layout hooks layout captured =
    let* () = protect "before-release-hook-failed" "artifact-root"
        hooks.before_release in
    let* checked = capture_layout { hooks with before_layout_capture=(fun () -> ()) } layout in
    let same_optional left right =
      match left, right with
      | None, None -> true
      | Some left, Some right -> same_identity left right
      | _ -> false
    in
    let unchanged = ref true in
    Array.iteri (fun route_index outputs ->
        Array.iteri (fun output_index output ->
            if not (same_optional output.identity checked.(route_index).(output_index).identity)
            then unchanged := false) outputs) captured;
    if not !unchanged then
      error "output-changed-before-release" "artifact-root"
        "typed output identity changed"
    else
      let opened = ref [] in
      let open_tracked ~code ~location ?expected path =
        let* descriptor = protect code location (fun () ->
            open_directory_nofollow path) in
        opened := descriptor :: !opened;
        match expected with
        | None -> Ok descriptor
        | Some expected ->
            let* actual = protect code location (fun () -> Unix.fstat descriptor |> identity) in
            if same_identity expected actual then Ok descriptor
            else error code location "opened directory identity changed"
      in
      let result =
        let* root_fd =
          open_tracked ~code:"artifact-root-open-failed" ~location:"artifact-root"
            ~expected:layout.root_identity layout.root
        in
        let route_fds = Array.make (Array.length layout.routes) None in
        let rec open_routes index =
          if index = Array.length layout.routes then Ok ()
          else
            let route = layout.routes.(index) in
            let route_id = D1.Entry.route_id route.entry in
            let* descriptor =
              open_tracked ~code:"route-directory-open-failed" ~location:route_id
                ~expected:route.directory_identity route.directory
            in
            route_fds.(index) <- Some descriptor;
            open_routes (index + 1)
        in
        let* () = open_routes 0 in
        let route_fds = Array.map Option.get route_fds in
        let* parent_fd =
          open_tracked ~code:"artifact-parent-open-failed" ~location:"artifact-root"
            (Filename.dirname layout.root)
        in
        let* () =
          let rec verify_routes index =
            if index = Array.length layout.routes then Ok ()
            else
              let route = layout.routes.(index) in
              let route_id = D1.Entry.route_id route.entry in
              let* matches = protect "route-directory-changed" route_id (fun () ->
                  entry_matches_descriptor root_fd (basename route.directory)
                    route_fds.(index)) in
              if not matches then
                error "route-directory-changed" route_id
                  "root entry no longer names the verified route directory"
              else verify_routes (index + 1)
          in
          verify_routes 0
        in
        let* root_matches = protect "artifact-root-changed" "artifact-root" (fun () ->
            entry_matches_descriptor parent_fd (basename layout.root) root_fd) in
        let* () =
          if root_matches then Ok ()
          else error "artifact-root-changed" "artifact-root"
              "parent entry no longer names the verified artifact root"
        in
        let* () =
          protect "output-unlink-failed" "artifact-root" (fun () ->
              Array.iteri (fun route_index outputs ->
                  Array.iter (fun output ->
                      match output.identity with
                      | None -> ()
                      | Some _ ->
                          unlinkat route_fds.(route_index) (basename output.path) false)
                    outputs)
                captured)
        in
        let* () = protect "claim-unlink-failed" "artifact-root"
            (fun () -> unlinkat root_fd (basename layout.marker) false) in
        let* () = protect "route-remove-failed" "artifact-root" (fun () ->
            Array.iter (fun route ->
                unlinkat root_fd (basename route.directory) true) layout.routes) in
        protect "root-remove-failed" "artifact-root" (fun () ->
            unlinkat parent_fd (basename layout.root) true)
      in
      List.iter close_noerr !opened;
      result

  let same_captured left right =
    let same_optional left right =
      match left, right with
      | None, None -> true
      | Some left, Some right -> same_identity left right
      | _ -> false
    in
    Array.length left = Array.length right
    && Array.for_all2
         (fun left_outputs right_outputs ->
           Array.length left_outputs = Array.length right_outputs
           && Array.for_all2
                (fun left_output right_output ->
                  same_optional left_output.identity right_output.identity)
                left_outputs right_outputs)
         left right

  let snapshot_layout hooks ~file_bytes ~total_bytes layout captured observations =
    if file_bytes < 0 || total_bytes < 0 then
      error "snapshot-invalid-limit" "snapshot"
        "snapshot byte limits must be nonnegative"
    else
      let* checked = capture_layout no_hooks layout in
      if not (same_captured captured checked) then
        error "output-changed-before-snapshot" "artifact-root"
          "typed output identity changed before snapshot"
      else
        let opened = ref [] in
        let open_directory ~code ~location ~expected path =
          let* descriptor = protect code location (fun () ->
              open_directory_nofollow path) in
          opened := (descriptor, location) :: !opened;
          let* actual = protect code location (fun () ->
              Unix.fstat descriptor |> identity) in
          if same_identity expected actual then Ok descriptor
          else error code location "opened directory identity changed"
        in
        let result = try
          let* root_fd =
            open_directory ~code:"artifact-root-open-failed"
              ~location:"artifact-root" ~expected:layout.root_identity
              layout.root
          in
          let route_fds = Array.make (Array.length layout.routes) None in
          let rec open_routes index =
            if index = Array.length layout.routes then Ok ()
            else
              let route = layout.routes.(index) in
              let route_id = D1.Entry.route_id route.entry in
              let* descriptor =
                open_directory ~code:"route-directory-open-failed"
                  ~location:route_id ~expected:route.directory_identity
                  route.directory
              in
              let* matches =
                protect "route-directory-changed" route_id (fun () ->
                    entry_matches_descriptor root_fd
                      (basename route.directory) descriptor)
              in
              if not matches then
                error "route-directory-changed" route_id
                  "root entry no longer names the verified route directory"
              else begin
                route_fds.(index) <- Some descriptor;
                open_routes (index + 1)
              end
          in
          let* () = open_routes 0 in
          let route_fds = Array.map Option.get route_fds in
          let consumed = ref 0 in
          let read_present route_fd output expected =
            let path = output.path in
            let leaf = basename path in
            let* () =
              protect "before-snapshot-open-hook-failed" path (fun () ->
                  hooks.before_snapshot_open path)
            in
            let* fail_open =
              protect "snapshot-open-hook-failed" path (fun () ->
                  hooks.snapshot_open_failure path)
            in
            let* () =
              if fail_open then
                error "snapshot-open-failed" path
                  "injected snapshot open failure"
              else Ok ()
            in
            let* descriptor =
              protect "snapshot-open-failed" path (fun () ->
                  open_regular_at_nofollow route_fd leaf)
            in
            let stat_descriptor () =
              let* fail_stat =
                protect "snapshot-stat-hook-failed" path (fun () ->
                    hooks.snapshot_stat_failure path)
              in
              if fail_stat then
                error "snapshot-stat-failed" path
                  "injected snapshot stat failure"
              else
                protect "snapshot-stat-failed" path (fun () ->
                    Unix.fstat descriptor |> identity)
            in
            let read_descriptor bytes offset length =
              let* fail_read =
                protect "snapshot-read-hook-failed" path (fun () ->
                    hooks.snapshot_read_failure path)
              in
              if fail_read then
                error "snapshot-read-failed" path
                  "injected snapshot read failure"
              else
                protect "snapshot-read-failed" path (fun () ->
                    try Unix.read descriptor bytes offset length
                    with Unix.Unix_error (Unix.EINTR, _, _) -> -1)
            in
            let read_result = try
              let* before = stat_descriptor () in
              if not (same_identity expected before) then
                  error "output-changed-before-snapshot" path
                    "opened output identity differs from the accepted D2 output"
              else if before.kind <> Unix.S_REG then
                  error "snapshot-not-regular" path
                    "snapshot output is not a regular file"
              else if before.uid <> current_uid () then
                  error "snapshot-owner-changed" path
                    "snapshot output owner changed"
              else if before.nlink <> 1 then
                  error "snapshot-link-count" path
                    "snapshot output link count is not one"
              else if before.size > file_bytes then
                  error "snapshot-file-limit" path
                    "snapshot output exceeds the per-file byte limit"
              else if before.size > total_bytes - !consumed then
                  error "snapshot-total-limit" "artifact-root"
                    "snapshot outputs exceed the combined byte limit"
              else
                  let bytes = Bytes.create before.size in
                  let* () =
                    protect "before-snapshot-read-hook-failed" path (fun () ->
                        hooks.before_snapshot_read path)
                  in
                  let rec fill offset =
                    if offset = before.size then Ok ()
                    else
                      let* count = read_descriptor bytes offset
                          (before.size - offset) in
                      if count = -1 then fill offset
                      else if count = 0 then
                        error "output-changed-during-snapshot" path
                          "snapshot output reached EOF before its accepted length"
                      else fill (offset + count)
                  in
                  let* () = fill 0 in
                  let probe = Bytes.create 1 in
                  let rec read_probe () =
                    let* count = read_descriptor probe 0 1 in
                    if count = -1 then read_probe () else Ok count
                  in
                  let* extra = read_probe () in
                  if extra <> 0 then
                    error "output-changed-during-snapshot" path
                      "snapshot output grew while it was read"
                  else
                    let* after = stat_descriptor () in
                    if not (same_identity before after) then
                      error "output-changed-during-snapshot" path
                        "snapshot output identity changed while it was read"
                    else
                      let* matches =
                        protect "output-changed-during-snapshot" path (fun () ->
                            entry_matches_descriptor route_fd leaf descriptor)
                      in
                      if not matches then
                        error "output-changed-during-snapshot" path
                          "route output no longer names the opened snapshot"
                      else begin
                        consumed := !consumed + before.size;
                        let digest =
                          Option.get
                            (Cabol_family_evidence.Sha256_hex.of_string
                               (Cabol_common.Sha256.hex_bytes bytes))
                        in
                        Ok
                          { snapshot_kind = output.kind;
                            snapshot_path = path;
                            snapshot_presence = Present;
                            snapshot_bytes = Some bytes;
                            snapshot_length = Some before.size;
                            snapshot_sha256 = Some digest }
                      end
            with exn ->
              error "snapshot-failed" path (Printexc.to_string exn)
            in
            let close_injected =
              protect "snapshot-close-hook-failed" path (fun () ->
                  hooks.snapshot_close_failure path)
            in
            let close_result =
              protect "snapshot-close-failed" path (fun () -> Unix.close descriptor)
            in
            let close_result =
              match close_injected, close_result with
              | Error _ as failure, _ -> failure
              | _, (Error _ as failure) -> failure
              | Ok true, Ok () ->
                  error "snapshot-close-failed" path
                    "injected snapshot close failure"
              | Ok false, Ok () -> Ok ()
            in
            (match read_result, close_result with
             | _, (Error _ as failure) -> failure
             | result, Ok () -> result)
          in
          let snapshots = Array.make (Array.length captured) [||] in
          let rec read_routes route_index =
            if route_index = Array.length captured then Ok ()
            else
              let outputs = captured.(route_index) in
              let values = Array.make (Array.length outputs) None in
              let rec read_outputs output_index =
                if output_index = Array.length outputs then Ok ()
                else
                  let output = outputs.(output_index) in
                  let* value =
                    match output.identity with
                    | None ->
                        Ok
                          { snapshot_kind = output.kind;
                            snapshot_path = output.path;
                            snapshot_presence = Missing;
                            snapshot_bytes = None;
                            snapshot_length = None;
                            snapshot_sha256 = None }
                    | Some expected ->
                        read_present route_fds.(route_index) output expected
                  in
                  values.(output_index) <- Some value;
                  read_outputs (output_index + 1)
              in
              let* () = read_outputs 0 in
              snapshots.(route_index) <- Array.map Option.get values;
              read_routes (route_index + 1)
          in
          let* () = read_routes 0 in
          let* after = capture_layout no_hooks layout in
          if not (same_captured captured after) then
            error "output-changed-during-snapshot" "artifact-root"
              "typed output identity changed during snapshot"
          else
            let snapshot_observations =
              List.mapi
                (fun index (observation : observation) ->
                  { snapshot_entry = observation.entry;
                    snapshot_status = observation.status;
                    snapshot_disposition = observation.disposition;
                    snapshot_stdout = Bytes.copy observation.stdout;
                    snapshot_stderr = Bytes.copy observation.stderr;
                    snapshot_outputs = snapshots.(index) })
                observations
            in
            Ok { snapshot_observations }
        with exn ->
          error "snapshot-failed" "artifact-root" (Printexc.to_string exn)
        in
        let close_failure = ref None in
        List.iter
          (fun (descriptor, location) ->
            match
              protect "snapshot-directory-close-failed" location (fun () ->
                  Unix.close descriptor)
            with
            | Ok () -> ()
            | Error failure when !close_failure = None ->
                close_failure := Some failure
            | Error _ -> ())
          !opened;
        match !close_failure with
        | Some failure -> Error failure
        | None -> result

  type child = {
    index : int;
    entry : D1.Entry.t;
    pid : int;
    stdout_fd : Unix.file_descr;
    stderr_fd : Unix.file_descr;
    setup_fd : Unix.file_descr;
    stdout_buffer : Buffer.t;
    stderr_buffer : Buffer.t;
    setup_buffer : Buffer.t;
    deadline : float;
    mutable stdout_open : bool;
    mutable stderr_open : bool;
    mutable setup_open : bool;
    mutable group_ready : bool;
    mutable group_gone : bool;
    mutable exec_confirmed : bool;
    mutable status : Unix.process_status option;
    mutable reaped : bool;
    mutable exit_seen : float option;
  }

  let supervised_signals = [Sys.sighup; Sys.sigint; Sys.sigterm]
  let supervisor_busy = Atomic.make false

  let signal_name = function
    | signal when signal = Sys.sighup -> "SIGHUP"
    | signal when signal = Sys.sigint -> "SIGINT"
    | signal when signal = Sys.sigterm -> "SIGTERM"
    | signal -> string_of_int signal

  let signal_exit signal =
    if signal = Sys.sighup then 129
    else if signal = Sys.sigint then 130
    else if signal = Sys.sigterm then 143
    else 128

  let interruption_error signal =
    { code="supervisor-interrupted";
      location="signal:" ^ signal_name signal;
      detail="supervisor received a controlled signal";
      normalized_exit=Some (signal_exit signal) }

  let set_cloexec fd =
    Unix.set_close_on_exec fd

  let make_pipe () =
    let read_fd, write_fd = Unix.pipe () in
    try
      set_cloexec read_fd;
      set_cloexec write_fd;
      (read_fd, write_fd)
    with exn ->
      close_noerr read_fd;
      close_noerr write_fd;
      raise exn

  let kill_and_reap_group pid =
    (try Unix.kill (-pid) Sys.sigkill with Unix.Unix_error _ -> ());
    let rec reap () =
      try ignore (Unix.waitpid [] pid) with
      | Unix.Unix_error (Unix.EINTR, _, _) -> reap ()
      | Unix.Unix_error _ -> ()
    in
    reap ()

  let child_fault_detail = function
    | Child_ok -> None
    | Child_setsid_failure -> Some "setsid failed"
    | Child_chdir_failure -> Some "chdir failed"
    | Child_redirect_failure -> Some "stdio redirection failed"
    | Child_exec_failure -> Some "execve failed"

  let spawn hooks policy ~cwd ~environment index entry =
    let route_id = D1.Entry.route_id entry in
    let before_spawn = protect "before-spawn-hook-failed" route_id (fun () ->
        hooks.before_spawn route_id) in
    match before_spawn with
    | Error _ as failure -> failure
    | Ok () when hooks.spawn_pipe_failure route_id ->
      error "spawn-pipe-failed" route_id "injected pipe failure"
    | Ok () ->
      let descriptors = ref [] in
      let remember (left, right) =
        descriptors := left :: right :: !descriptors;
        (left, right)
      in
      let result =
        try
          let stdout_read, stdout_write = remember (make_pipe ()) in
          let stderr_read, stderr_write = remember (make_pipe ()) in
          let setup_read, setup_write = remember (make_pipe ()) in
          Unix.set_nonblock stdout_read;
          Unix.set_nonblock stderr_read;
          Unix.set_nonblock setup_read;
          let argv = D1.Entry.argv entry in
          let fault = hooks.child_fault route_id in
          let stdout_buffer = Buffer.create 256 in
          let stderr_buffer = Buffer.create 256 in
          let setup_buffer = Buffer.create 4 in
          Buffer.add_char setup_buffer 'R';
          let deadline = monotonic_seconds () +. policy.wall_seconds in
          match child_fault_detail fault with
          | Some detail -> error "child-setup-failed" route_id detail
          | None when hooks.spawn_fork_failure route_id ->
              error "spawn-fork-failed" route_id "injected fork failure"
          | None ->
              let previous_mask = Unix.sigprocmask Unix.SIG_BLOCK supervised_signals in
              let descriptor_vector =
                [| stdout_read; stdout_write; stderr_read; stderr_write;
                   setup_read; setup_write |]
              in
              let spawned =
                protect "spawn-process-failed" route_id (fun () ->
                    spawn_session cwd argv environment descriptor_vector)
              in
              let restored =
                protect "spawn-mask-restore-failed" route_id (fun () ->
                    ignore (Unix.sigprocmask Unix.SIG_SETMASK previous_mask))
              in
              (match spawned, restored with
               | (Error _ as failure), _ -> failure
               | Ok pid, (Error _ as failure) ->
                   close_noerr setup_write;
                   kill_and_reap_group pid;
                   failure
               | Ok pid, Ok () ->
                   close_noerr stdout_write;
                   close_noerr stderr_write;
                   close_noerr setup_write;
                   let hook_result =
                     protect "after-spawn-hook-failed" route_id
                       (fun () -> hooks.after_spawn route_id pid)
                   in
                   (match hook_result with
                    | Error _ as failure ->
                        kill_and_reap_group pid;
                        failure
                    | Ok () ->
                        descriptors := [stdout_read; stderr_read; setup_read];
                        Ok { index; entry; pid; stdout_fd=stdout_read; stderr_fd=stderr_read;
                             setup_fd=setup_read; stdout_buffer; stderr_buffer; setup_buffer;
                             deadline; stdout_open=true; stderr_open=true; setup_open=true;
                             group_ready=true; group_gone=false; exec_confirmed=false; status=None;
                             reaped=false; exit_seen=None }))
        with
        | Unix.Unix_error (kind, call, argument) ->
            error "spawn-pipe-failed" route_id
              (Printf.sprintf "%s(%s): %s" call argument (Unix.error_message kind))
        | exn -> error "spawn-failed" route_id (Printexc.to_string exn)
      in
      (match result with
       | Ok child -> Ok child
       | Error _ as failure -> List.iter close_noerr !descriptors; failure)

  let group_exists child =
    if child.group_gone then false
    else if not child.group_ready then child.exit_seen = None
    else match child.exit_seen with
      | Some _ ->
          (try group_other_count child.pid child.pid > 0 with _ -> true)
      | None ->
          (try Unix.kill (-child.pid) 0; true with
           | Unix.Unix_error (Unix.ESRCH, _, _) -> false
           | Unix.Unix_error _ -> true)

  let signal_child child signal =
    if child.group_ready then begin
      if group_exists child then
        try Unix.kill (-child.pid) signal with
        | Unix.Unix_error (Unix.ESRCH, _, _) -> child.group_gone <- true
        | Unix.Unix_error _ -> ()
    end else if child.exit_seen = None then
      try Unix.kill child.pid signal with Unix.Unix_error _ -> ()

  let poll_wait ?(inject=true) hooks child =
    let route_id = D1.Entry.route_id child.entry in
    if inject && hooks.wait_failure route_id then
      error "wait-failed" route_id "injected wait failure"
    else if child.exit_seen <> None then Ok ()
    else
      try
        match waitid_nohang child.pid with
        | 0 -> Ok ()
        | _ ->
            child.exit_seen <- Some (monotonic_seconds ());
            Ok ()
      with
      | Unix.Unix_error (Unix.EINTR, _, _) -> Ok ()
      | Unix.Unix_error (kind, call, argument) ->
          error "wait-failed" route_id
            (Printf.sprintf "%s(%s): %s" call argument (Unix.error_message kind))

  let reap_child child =
    let route_id = D1.Entry.route_id child.entry in
    if child.reaped then Ok ()
    else match child.exit_seen with
      | None -> error "wait-failed" route_id "direct child has not exited"
      | Some _ ->
          let* reaped = protect "wait-failed" route_id (fun () ->
              let rec wait () =
                try Unix.waitpid [] child.pid with
                | Unix.Unix_error (Unix.EINTR, _, _) -> wait ()
              in
              wait ())
          in
          let waited_pid, actual = reaped in
          if waited_pid <> child.pid then
            error "wait-status-changed" route_id
              (Printf.sprintf "reaped pid differs (pid=%d/%d)" child.pid waited_pid)
          else begin
            child.status <- Some actual;
            child.reaped <- true;
            child.group_gone <- true;
            Ok ()
          end

  let drain_fd hooks policy child stream fd buffer close =
    let route_id = D1.Entry.route_id child.entry in
    if hooks.read_failure route_id stream then
      error "output-read-failed" route_id "injected read failure"
    else
      let scratch = Bytes.create 16384 in
      let rec loop () =
        try
          match Unix.read fd scratch 0 (Bytes.length scratch) with
          | 0 -> close_noerr fd; close (); Ok ()
          | count ->
              let total = Buffer.length child.stdout_buffer
                          + Buffer.length child.stderr_buffer + count in
              if total > policy.output_bytes then
                error "output-limit" route_id
                  (Printf.sprintf "combined output exceeds %d bytes" policy.output_bytes)
              else begin
                Buffer.add_subbytes buffer scratch 0 count;
                loop ()
              end
        with
        | Unix.Unix_error ((Unix.EAGAIN | Unix.EWOULDBLOCK), _, _) -> Ok ()
        | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
        | Unix.Unix_error (kind, call, argument) ->
            error "output-read-failed" route_id
              (Printf.sprintf "%s(%s): %s" call argument (Unix.error_message kind))
      in
      loop ()

  let drain_setup hooks child =
    let route_id = D1.Entry.route_id child.entry in
    if hooks.read_failure route_id `Setup then
      error "setup-read-failed" route_id "injected setup read failure"
    else
      let scratch = Bytes.create 8 in
      let rec loop () =
        try
          match Unix.read child.setup_fd scratch 0 (Bytes.length scratch) with
          | 0 ->
              close_noerr child.setup_fd;
              child.setup_open <- false;
              let transcript = Buffer.contents child.setup_buffer in
              if String.equal transcript "R" then begin
                child.exec_confirmed <- true;
                Ok ()
              end else
                let detail = match transcript with
                  | "" -> "child died before session setup"
                  | "S" -> "setsid failed"
                  | "RL" -> "parent launch handshake failed"
                  | "RC" -> "chdir failed"
                  | "RN" -> "opening /dev/null failed"
                  | "RD" -> "stdio redirection failed"
                  | "RE" -> "execve failed"
                  | _ -> "invalid child setup transcript"
                in
                error "child-setup-failed" route_id detail
          | count ->
              Buffer.add_subbytes child.setup_buffer scratch 0 count;
              let transcript = Buffer.contents child.setup_buffer in
              if String.length transcript > 2 || transcript.[0] <> 'R' && transcript.[0] <> 'S' then
                error "child-setup-failed" route_id "invalid child setup transcript"
              else begin
                if transcript.[0] = 'R' then child.group_ready <- true;
                loop ()
              end
        with
        | Unix.Unix_error ((Unix.EAGAIN | Unix.EWOULDBLOCK), _, _) -> Ok ()
        | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
        | Unix.Unix_error (kind, call, argument) ->
            error "setup-read-failed" route_id
              (Printf.sprintf "%s(%s): %s" call argument (Unix.error_message kind))
      in
      loop ()

  let close_child_fds child =
    if child.stdout_open then close_noerr child.stdout_fd;
    if child.stderr_open then close_noerr child.stderr_fd;
    if child.setup_open then close_noerr child.setup_fd;
    child.stdout_open <- false;
    child.stderr_open <- false;
    child.setup_open <- false

  let sleep seconds =
    let rec loop remaining =
      if remaining > 0.0 then
        let started = monotonic_seconds () in
        try ignore (Unix.select [] [] [] remaining) with
        | Unix.Unix_error (Unix.EINTR, _, _) ->
            loop (remaining -. (monotonic_seconds () -. started))
    in
    loop seconds

  let cleanup_processes policy hooks children =
    List.iter (fun child -> signal_child child Sys.sigterm) children;
    let grace_deadline = monotonic_seconds () +. policy.term_grace_seconds in
    let rec grace () =
      List.iter (fun child -> ignore (poll_wait ~inject:false hooks child)) children;
      if monotonic_seconds () < grace_deadline
         && List.exists (fun child -> child.exit_seen = None || group_exists child) children
      then begin sleep 0.01; grace () end
    in
    grace ();
    List.iter (fun child ->
        if child.exit_seen = None || group_exists child then signal_child child Sys.sigkill) children;
    let settle_deadline = monotonic_seconds () +. policy.group_settle_seconds in
    let rec settle () =
      List.iter (fun child -> ignore (poll_wait ~inject:false hooks child)) children;
      if monotonic_seconds () < settle_deadline
         && List.exists (fun child -> child.exit_seen = None || group_exists child) children
      then begin sleep 0.01; settle () end
    in
    settle ();
    let reap_result =
      List.fold_left (fun result child ->
          match result with
          | Error _ -> result
          | Ok () when child.exit_seen <> None && not (group_exists child) -> reap_child child
          | Ok () -> Ok ())
        (Ok ()) children
    in
    let clean =
      List.for_all (fun child -> child.reaped && child.group_gone) children
    in
    List.iter close_child_fds children;
    match reap_result with
    | Error _ as failure -> failure
    | Ok () when not clean ->
      let states =
        List.map (fun child ->
            Printf.sprintf "%s(status=%b,reaped=%b,others=%b)"
              (D1.Entry.route_id child.entry) (child.exit_seen <> None) child.reaped
              (group_exists child)) children
        |> String.concat ","
      in
      error "process-cleanup-failed" "supervisor"
        ("direct child was not reaped or process group still exists: " ^ states)
    | Ok () -> Ok ()

  let status_of_unix = function
    | Unix.WEXITED status -> Exited status
    | Unix.WSIGNALED signal -> Signaled signal
    | Unix.WSTOPPED signal -> Signaled signal

  let observation_of_child child =
    let status = status_of_unix (Option.get child.status) in
    let disposition = match status with
      | Exited status -> D1.Entry.classify_exit child.entry status
      | Signaled _ -> Evidence_error
    in
    { entry=child.entry; status; disposition;
      stdout=Bytes.of_string (Buffer.contents child.stdout_buffer);
      stderr=Bytes.of_string (Buffer.contents child.stderr_buffer);
      outputs=[||] }

  exception Abort of error

  let raise_error = function Ok value -> value | Error value -> raise (Abort value)

  let execute_children hooks policy ~jobs ~interrupted plan =
    let entries = D1.Plan.entries plan |> Array.of_list in
    let observations = Array.make (Array.length entries) None in
    let cwd = D1.Plan.invocation_directory plan in
    let environment = Unix.environment () in
    let active = ref [] and next = ref 0 in
    let spawn_available () =
      while !next < Array.length entries && List.length !active < jobs do
        let child = raise_error (spawn hooks policy ~cwd ~environment !next entries.(!next)) in
        active := child :: !active;
        incr next
      done
    in
    let rec loop () =
      let signal = Atomic.get interrupted in
      if signal <> 0 then
        raise (Abort (interruption_error signal));
      spawn_available ();
      if !active = [] && !next = Array.length entries then
        Array.to_list observations |> List.map Option.get
      else begin
        let read_fds =
          List.fold_left (fun fds child ->
              let fds = if child.stdout_open then child.stdout_fd :: fds else fds in
              let fds = if child.stderr_open then child.stderr_fd :: fds else fds in
              if child.setup_open then child.setup_fd :: fds else fds)
            [] !active
        in
        if hooks.select_failure () then
          raise (Abort {code="select-failed"; location="supervisor";
                        detail="injected select failure"; normalized_exit=None});
        let ready =
          try let readable, _, _ = Unix.select read_fds [] [] 0.01 in readable with
          | Unix.Unix_error (Unix.EINTR, _, _) -> []
          | Unix.Unix_error (kind, call, argument) ->
              raise (Abort {code="select-failed"; location="supervisor";
                            detail=Printf.sprintf "%s(%s): %s" call argument
                                (Unix.error_message kind); normalized_exit=None})
        in
        let is_ready fd = List.exists (( = ) fd) ready in
        List.iter (fun child ->
            if child.setup_open && is_ready child.setup_fd then
              raise_error (drain_setup hooks child);
            if child.stdout_open && is_ready child.stdout_fd then
              raise_error (drain_fd hooks policy child `Stdout child.stdout_fd
                  child.stdout_buffer (fun () -> child.stdout_open <- false));
            if child.stderr_open && is_ready child.stderr_fd then
              raise_error (drain_fd hooks policy child `Stderr child.stderr_fd
                  child.stderr_buffer (fun () -> child.stderr_open <- false));
            raise_error (poll_wait hooks child)) !active;
        let now = monotonic_seconds () in
        List.iter (fun child ->
            if now >= child.deadline then
              raise (Abort {code="route-timeout"; location=D1.Entry.route_id child.entry;
                            detail=Printf.sprintf
                                "route exceeded %.3f seconds (reaped=%b setup=%b stdout-open=%b stderr-open=%b group=%b)"
                                policy.wall_seconds child.reaped child.exec_confirmed
                                child.stdout_open child.stderr_open (group_exists child);
                            normalized_exit=None});
            match child.exit_seen with
            | Some seen when group_exists child
                             && now -. seen >= policy.descendant_settle_seconds ->
                raise (Abort {code="descendant-outlived-child";
                              location=D1.Entry.route_id child.entry;
                              detail="owned process group remained after direct-child exit";
                              normalized_exit=None})
            | _ -> ()) !active;
        let completed, running =
          List.partition (fun child ->
              child.exit_seen <> None && child.exec_confirmed
              && not child.stdout_open && not child.stderr_open
              && not child.setup_open && not (group_exists child)) !active
        in
        List.iter (fun child ->
            raise_error (reap_child child);
            observations.(child.index) <- Some (observation_of_child child);
            close_child_fds child) completed;
        active := running;
        loop ()
      end
    in
    try Ok (loop (), !active) with
    | Abort failure -> Error (failure, !active)
    | exn ->
        Error ({code="supervisor-failed"; location="supervisor";
                detail=Printexc.to_string exn; normalized_exit=None}, !active)

  type signal_handlers = {
    previous_mask : int list;
    previous_handlers : (int * Sys.signal_behavior) list;
  }

  let restore_signal_handlers_blocked handlers =
    let first_failure = ref None in
    let attempt location action =
      match protect "signal-handler-restore-failed" location action with
      | Ok () -> ()
      | Error failure when !first_failure = None -> first_failure := Some failure
      | Error _ -> ()
    in
    List.iter (fun (signal, behavior) ->
        attempt ("signal:" ^ signal_name signal)
          (fun () -> Sys.set_signal signal behavior))
      handlers.previous_handlers;
    attempt "signal-mask"
      (fun () -> ignore (Unix.sigprocmask Unix.SIG_SETMASK handlers.previous_mask));
    match !first_failure with None -> Ok () | Some failure -> Error failure

  let block_for_signal_restore () =
    protect "signal-handler-restore-failed" "signal-mask" (fun () ->
        ignore (Unix.sigprocmask Unix.SIG_BLOCK supervised_signals))

  let restore_signal_handlers handlers =
    match block_for_signal_restore () with
    | Error _ as failure -> failure
    | Ok () -> restore_signal_handlers_blocked handlers

  let install_signal_handlers interrupted =
    let* previous_mask =
      protect "signal-handler-install-failed" "signal-mask" (fun () ->
          Unix.sigprocmask Unix.SIG_BLOCK supervised_signals)
    in
    let rec install installed = function
      | [] -> `Ok (List.rev installed)
      | signal :: remaining ->
          let installed_handler =
            protect "signal-handler-install-failed" ("signal:" ^ signal_name signal)
              (fun () ->
                Sys.signal signal
                  (Sys.Signal_handle (fun received ->
                       ignore (Atomic.compare_and_set interrupted 0 received))))
          in
          (match installed_handler with
           | Ok previous -> install ((signal, previous) :: installed) remaining
           | Error failure -> `Error (failure, List.rev installed))
    in
    let installed = install [] supervised_signals in
    let handlers previous_handlers = { previous_mask; previous_handlers } in
    match installed with
    | `Error (primary, partial) ->
        (match restore_signal_handlers_blocked (handlers partial) with
         | Error cleanup -> Error cleanup
         | Ok () -> Error primary)
    | `Ok previous_handlers ->
        let value = handlers previous_handlers in
        let active_mask =
          List.filter (fun signal -> not (List.mem signal supervised_signals))
            previous_mask
        in
        (match protect "signal-handler-install-failed" "signal-mask" (fun () ->
             ignore (Unix.sigprocmask Unix.SIG_SETMASK active_mask)) with
         | Ok () -> Ok value
         | Error primary ->
             (match restore_signal_handlers_blocked value with
              | Error cleanup -> Error cleanup
              | Ok () -> Error primary))

  let execute_with ?(hooks=no_hooks) ?(policy=production_policy) ?(jobs=1) plan =
    let finite value =
      match classify_float value with
      | FP_zero | FP_normal | FP_subnormal -> true
      | FP_nan | FP_infinite -> false
    in
    if jobs < 1 || jobs > 8 then
      error "invalid-jobs" "jobs" "jobs must be between 1 and 8"
    else if not (finite policy.wall_seconds)
            || not (finite policy.term_grace_seconds)
            || not (finite policy.group_settle_seconds)
            || not (finite policy.descendant_settle_seconds)
            || policy.wall_seconds <= 0.0 || policy.output_bytes < 0
            || policy.term_grace_seconds < 0.0
            || policy.group_settle_seconds <= 0.0
            || policy.descendant_settle_seconds < 0.0 then
      error "invalid-policy" "policy" "D2 policy contains an invalid bound"
    else if not (Atomic.compare_and_set supervisor_busy false true) then
      error "supervisor-busy" "supervisor" "another D2 batch owns the signal boundary"
    else
      Fun.protect ~finally:(fun () -> Atomic.set supervisor_busy false) (fun () ->
          let interrupted = Atomic.make 0 in
          match install_signal_handlers interrupted with
          | Error _ as failure -> failure
          | Ok handlers ->
              let result =
                try
                  if D1.Plan.entries plan = [] then
                    error "empty-plan" "plan" "D2 requires at least one accepted route"
                  else match claim_layout hooks plan with
                  | Error _ as failure -> failure
                  | Ok layout ->
                      let after_claim =
                        protect "after-claim-hook-failed" "artifact-root" (fun () ->
                            hooks.after_claim layout.marker)
                      in
                      (match after_claim with
                       | Error primary ->
                           (match capture_layout no_hooks layout with
                            | Error cleanup -> Error cleanup
                            | Ok captured ->
                                (match release_layout no_hooks layout captured with
                                 | Ok () -> Error primary
                                 | Error cleanup -> Error cleanup))
                       | Ok () ->
                      match execute_children hooks policy ~jobs ~interrupted plan with
                      | Ok (observations, _active) ->
                          let signal = Atomic.get interrupted in
                          if signal <> 0 then
                            (match capture_layout no_hooks layout with
                             | Error cleanup -> Error cleanup
                             | Ok captured ->
                                 (match release_layout no_hooks layout captured with
                                  | Error cleanup -> Error cleanup
                                  | Ok () -> Error (interruption_error signal)))
                          else (match capture_layout hooks layout with
                           | Error primary ->
                               (match capture_layout no_hooks layout with
                                | Error cleanup -> Error cleanup
                                | Ok captured ->
                                    (match release_layout no_hooks layout captured with
                                     | Ok () -> Error primary
                                     | Error cleanup -> Error cleanup))
                           | Ok captured ->
                               let signal = Atomic.get interrupted in
                               if signal <> 0 then
                                 (match release_layout no_hooks layout captured with
                                  | Error cleanup -> Error cleanup
                                  | Ok () -> Error (interruption_error signal))
                               else
                                 let observations =
                                   List.mapi (fun index observation ->
                                       { observation with outputs=captured.(index) }) observations
                                 in
                                 Ok { observations; layout; captured; released=false; hooks })
                      | Error (primary, active) ->
                          let process_cleanup = cleanup_processes policy hooks active in
                          let artifact_cleanup =
                            match capture_layout no_hooks layout with
                            | Error cleanup -> Error cleanup
                            | Ok captured -> release_layout no_hooks layout captured
                          in
                          (match process_cleanup, artifact_cleanup with
                           | Error cleanup, _ -> Error cleanup
                           | Ok (), Error cleanup -> Error cleanup
                           | Ok (), Ok () -> Error primary))
                with exn ->
                  error "supervisor-failed" "supervisor" (Printexc.to_string exn)
              in
              let release_success value failure =
                match value with
                | Error _ -> Error failure
                | Ok run ->
                    (match release_layout no_hooks run.layout run.captured with
                     | Ok () -> Error failure
                     | Error cleanup -> Error cleanup)
              in
              (match block_for_signal_restore () with
               | Error boundary ->
                   let result = release_success result boundary in
                   (match restore_signal_handlers handlers with
                    | Ok () -> result
                    | Error cleanup -> Error cleanup)
               | Ok () ->
                   let result =
                     match result with
                     | Ok run when Atomic.get interrupted <> 0 ->
                         let failure = interruption_error (Atomic.get interrupted) in
                         (match release_layout no_hooks run.layout run.captured with
                          | Ok () -> Error failure
                          | Error cleanup -> Error cleanup)
                     | value -> value
                   in
                   (match restore_signal_handlers_blocked handlers with
                    | Ok () -> result
                    | Error cleanup ->
                        (match result with
                         | Ok run ->
                             ignore (release_layout no_hooks run.layout run.captured)
                         | Error _ -> ());
                        Error cleanup)))

  let execute ?jobs plan = execute_with ?jobs plan

  module Output = struct
    type t = output
    let kind (value : output) = value.kind
    let path (value : output) = value.path
  end

  module Observation = struct
    type t = observation
    let entry (value : observation) = value.entry
    let status (value : observation) = value.status
    let disposition (value : observation) = value.disposition
    let stdout (value : observation) = Bytes.copy value.stdout
    let stderr (value : observation) = Bytes.copy value.stderr
    let outputs (value : observation) = Array.copy value.outputs
  end

  module Snapshot = struct
    type presence = snapshot_presence = Missing | Present

    module Output = struct
      type t = snapshot_output
      let kind (value : snapshot_output) = value.snapshot_kind
      let path (value : snapshot_output) = value.snapshot_path
      let presence (value : snapshot_output) = value.snapshot_presence
      let bytes (value : snapshot_output) =
        Option.map Bytes.copy value.snapshot_bytes
      let length (value : snapshot_output) = value.snapshot_length
      let sha256 (value : snapshot_output) = value.snapshot_sha256
    end

    module Observation = struct
      type t = snapshot_observation
      let entry (value : snapshot_observation) = value.snapshot_entry
      let status (value : snapshot_observation) = value.snapshot_status
      let disposition (value : snapshot_observation) = value.snapshot_disposition
      let stdout (value : snapshot_observation) = Bytes.copy value.snapshot_stdout
      let stderr (value : snapshot_observation) = Bytes.copy value.snapshot_stderr
      let outputs (value : snapshot_observation) =
        Array.copy value.snapshot_outputs
    end

    type t = snapshot
    let observations (value : snapshot) = value.snapshot_observations
  end

  module Run = struct
    type t = run
    let observations (value : run) = value.observations
    let release (value : run) =
      if value.released then
        error "run-already-released" "artifact-root" "D2 run was already released"
      else
        let* () = release_layout value.hooks value.layout value.captured in
        value.released <- true;
        Ok ()

    let snapshot_with ~file_bytes ~total_bytes (value : run) =
      if value.released then
        error "run-already-released" "artifact-root" "D2 run was already released"
      else
        snapshot_layout value.hooks ~file_bytes ~total_bytes value.layout
          value.captured value.observations

    let default_file_bytes = 16 * 1024 * 1024
    let default_total_bytes = 64 * 1024 * 1024

    let snapshot value =
      snapshot_with ~file_bytes:default_file_bytes
        ~total_bytes:default_total_bytes value

    let consume_with ~file_bytes ~total_bytes (value : run) =
      if value.released then
        error "run-already-released" "artifact-root" "D2 run was already released"
      else if file_bytes < 0 || total_bytes < 0 then
        error "snapshot-invalid-limit" "snapshot"
          "snapshot byte limits must be nonnegative"
      else
        match
          snapshot_with ~file_bytes ~total_bytes value
        with
        | Ok snapshot ->
            let* () = release_layout value.hooks value.layout value.captured in
            value.released <- true;
            Ok snapshot
        | Error primary ->
            (match release_layout value.hooks value.layout value.captured with
             | Error cleanup -> Error cleanup
             | Ok () ->
                 value.released <- true;
                 Error primary)

    let consume value =
      consume_with ~file_bytes:default_file_bytes
        ~total_bytes:default_total_bytes value
  end
end
