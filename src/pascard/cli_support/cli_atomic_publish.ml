(** Atomic UPLC + source-map pair publication for the PasCard CLI.

    Lives in the non-public [pascard_cli_support] library (not installed with
    [cabol.pascard]). Stages both artifacts under unique same-directory temps,
    backs up any existing destinations, then renames into place. After the
    first destination mutation, every failure path restores prior contents (or
    removes a newly created destination) and cleans temps — exactly once.

    Temp-path allocation is itself part of the handled acquisition flow: a
    missing or unwritable output directory yields [Error], never an uncaught
    [Sys_error], and any already-reserved temps are removed. *)

type fs_ops = {
  rename : string -> string -> unit;
  remove : string -> unit;
  file_exists : string -> bool;
  is_directory : string -> bool;
  write_text : path:string -> string -> unit;
  unique_path : dir:string -> prefix:string -> string;
}

(** Reserve a unique same-directory file and restore owner access through
    its owned descriptor. The inherited umask must not prevent later staging. *)
let unique_path ~dir ~prefix =
  let path, channel = Filename.open_temp_file ~temp_dir:dir (prefix ^ "-") "" in
  try
    Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
        Unix.fchmod (Unix.descr_of_out_channel channel) 0o600;
        path)
  with exn ->
    (try Sys.remove path with Sys_error _ -> ());
    (match exn with
    | Unix.Unix_error (error, operation, accessed_path) ->
        raise (Sys_error (Printf.sprintf "%s(%s): %s" operation accessed_path (Unix.error_message error)))
    | _ -> raise exn)

let write_text ~path text =
  Out_channel.with_open_text path (fun oc ->
      output_string oc text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        output_char oc '\n')

(** Exact binary write (no trailing newline): for raw Flat bytes. *)
let write_exact ~path text =
  Out_channel.with_open_bin path (fun oc -> output_string oc text)

let default_ops : fs_ops =
  {
    rename = Sys.rename;
    remove = (fun path -> try Sys.remove path with Sys_error _ -> ());
    file_exists = Sys.file_exists;
    is_directory = Sys.is_directory;
    write_text;
    unique_path;
  }

type backup = { path : string; had : bool }

(** Publication progress after destination mutations begin. *)
type progress = {
  uplc_bak : backup option;
  map_bak : backup option;
  uplc_published : bool;
}

type temps = {
  stage_uplc : string;
  stage_map : string;
  backup_uplc : string;
  backup_map : string;
}

let publish_uplc_map_pair ?(ops = default_ops) ?(exact_uplc = false)
    ~uplc_path ~uplc_text ~map_json () : (unit, string) result =
  let map_path = uplc_path ^ ".map" in
  let dir =
    let d = Filename.dirname uplc_path in
    if d = "" || d = "." then Filename.current_dir_name else d
  in
  let rm path = ops.remove path in
  let refuse_if_directory path =
    if ops.file_exists path && ops.is_directory path then
      Error (path ^ ": is a directory (cannot publish UPLC/map pair here)")
    else Ok ()
  in
  (* Allocate four reserved paths; on any failure remove those already taken. *)
  let acquire_temps () : (temps, string) result =
    let release paths = List.iter rm paths in
    let step ~prefix acc =
      try
        let p = ops.unique_path ~dir ~prefix in
        Ok (p :: acc)
      with Sys_error msg ->
        release acc;
        Error msg
    in
    match step ~prefix:"pascard-stage-uplc" [] with
    | Error _ as e -> e
    | Ok acc -> (
        match step ~prefix:"pascard-stage-map" acc with
        | Error _ as e -> e
        | Ok acc -> (
            match step ~prefix:"pascard-bak-uplc" acc with
            | Error _ as e -> e
            | Ok acc -> (
                match step ~prefix:"pascard-bak-map" acc with
                | Error _ as e -> e
                | Ok [ backup_map; backup_uplc; stage_map; stage_uplc ] ->
                    Ok { stage_uplc; stage_map; backup_uplc; backup_map }
                | Ok _ ->
                    release acc;
                    Error "pascard publish: internal temp acquisition order")))
  in
  match refuse_if_directory uplc_path with
  | Error _ as e -> e
  | Ok () -> (
      match refuse_if_directory map_path with
      | Error _ as e -> e
      | Ok () -> (
          match acquire_temps () with
          | Error msg -> Error msg
          | Ok temps ->
              let cleanup_stages () =
                rm temps.stage_uplc;
                rm temps.stage_map
              in
              let cleanup_backups () =
                rm temps.backup_uplc;
                rm temps.backup_map
              in
              let take_backup ~src ~dst =
                if ops.file_exists src && not (ops.is_directory src) then (
                  rm dst;
                  ops.rename src dst;
                  { path = dst; had = true })
                else { path = dst; had = false }
              in
              let restore_one ~original (b : backup) =
                rm original;
                if b.had then ops.rename b.path original else ()
              in
              (* Single rollback owner — invoke at most once per attempt. *)
              let rollback (p : progress) =
                (match p.uplc_bak with
                | None -> ()
                | Some b -> restore_one ~original:uplc_path b);
                (match p.map_bak with
                | None -> ()
                | Some b -> restore_one ~original:map_path b);
                cleanup_stages ();
                cleanup_backups ()
              in
              let abort progress msg =
                rollback progress;
                Error msg
              in
              let preflight_fail msg =
                cleanup_stages ();
                cleanup_backups ();
                Error msg
              in
              (match
                 try
                   (if exact_uplc then
                      write_exact ~path:temps.stage_uplc uplc_text
                    else ops.write_text ~path:temps.stage_uplc uplc_text);
                   ops.write_text ~path:temps.stage_map map_json;
                   Ok ()
                 with Sys_error msg -> Error msg
               with
              | Error msg -> preflight_fail msg
              | Ok () -> (
                  (* —— Destination mutations begin —— *)
                  match
                    try
                      Ok
                        (take_backup ~src:uplc_path ~dst:temps.backup_uplc)
                    with Sys_error msg -> Error msg
                  with
                  | Error msg -> preflight_fail msg
                  | Ok uplc_bak -> (
                      let after_uplc_bak =
                        {
                          uplc_bak = Some uplc_bak;
                          map_bak = None;
                          uplc_published = false;
                        }
                      in
                      match
                        try
                          Ok
                            (take_backup ~src:map_path ~dst:temps.backup_map)
                        with Sys_error msg -> Error msg
                      with
                      | Error msg -> abort after_uplc_bak msg
                      | Ok map_bak -> (
                          let backed =
                            {
                              uplc_bak = Some uplc_bak;
                              map_bak = Some map_bak;
                              uplc_published = false;
                            }
                          in
                          match
                            try
                              ops.rename temps.stage_uplc uplc_path;
                              Ok ()
                            with Sys_error msg -> Error msg
                          with
                          | Error msg -> abort backed msg
                          | Ok () -> (
                              let uplc_published =
                                { backed with uplc_published = true }
                              in
                              match
                                try
                                  ops.rename temps.stage_map map_path;
                                  Ok ()
                                with Sys_error msg -> Error msg
                              with
                              | Error msg -> abort uplc_published msg
                              | Ok () ->
                                  cleanup_backups ();
                                  Ok ())))))))

type transaction_entry = {
  destination : string;
  contents : string;
  stage : string;
  backup : string;
  mutable backup_taken : bool;
  mutable had_original : bool;
}

let publish_text_files_atomically ?(ops = default_ops)
    (files : (string * string) list) :
    (unit, string) result =
  let destinations = List.map fst files in
  let unique_destinations = List.sort_uniq String.compare destinations in
  if List.length destinations <> List.length unique_destinations then
    Error "pascard publish: duplicate artifact destination"
  else
    let remove = ops.remove in
    let cleanup entries =
      List.iter
        (fun entry ->
          remove entry.stage;
          remove entry.backup)
        entries
    in
    let rollback entries =
      List.iter
        (fun entry ->
          if entry.backup_taken then (
            remove entry.destination;
            if entry.had_original then
              ops.rename entry.backup entry.destination))
        entries;
      cleanup entries
    in
    let protect entries action =
      try action () with
      | Sys_error message ->
          rollback entries;
          raise (Sys_error message)
      | Unix.Unix_error (error, operation, path) ->
          rollback entries;
          raise
            (Sys_error
               (Printf.sprintf "%s: %s: %s" operation path
                  (Unix.error_message error)))
    in
    let rec acquire acquired = function
      | [] -> Ok (List.rev acquired)
      | (destination, contents) :: rest ->
          if ops.file_exists destination && ops.is_directory destination then (
            cleanup acquired;
            Error
              (destination
              ^ ": is a directory (cannot publish artifact here)"))
          else
            let directory =
              let value = Filename.dirname destination in
              if value = "" || value = "." then Filename.current_dir_name
              else value
            in
            (try
               let stage = ops.unique_path ~dir:directory ~prefix:"pascard-stage" in
               (try
                  let backup =
                    ops.unique_path ~dir:directory ~prefix:"pascard-backup"
                  in
                  acquire
                    ({ destination;
                       contents;
                       stage;
                       backup;
                       backup_taken = false;
                       had_original = false }
                    :: acquired)
                    rest
                with exn ->
                  remove stage;
                  raise exn)
             with
            | Sys_error message ->
                cleanup acquired;
                Error message
            | Unix.Unix_error (error, operation, path) ->
                cleanup acquired;
                Error
                  (Printf.sprintf "%s: %s: %s" operation path
                     (Unix.error_message error)))
    in
    match acquire [] files with
    | Error _ as error -> error
    | Ok entries -> (
        try
          List.iter
            (fun entry -> ops.write_text ~path:entry.stage entry.contents)
            entries;
          protect entries (fun () ->
              List.iter
                (fun entry ->
                  entry.had_original <- ops.file_exists entry.destination;
                  if entry.had_original then (
                    remove entry.backup;
                    ops.rename entry.destination entry.backup);
                  entry.backup_taken <- true)
                entries;
              List.iter
                (fun entry -> ops.rename entry.stage entry.destination)
                entries);
          cleanup entries;
          Ok ()
        with Sys_error message ->
          cleanup entries;
          Error message)
