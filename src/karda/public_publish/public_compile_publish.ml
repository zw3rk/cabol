(** Transactional five-file publication for the installed public compile profile. *)

type pending = {
  destination : string;
  contents : string;
  stage : string;
  backup : string;
  mutable backup_taken : bool;
  had_original : bool;
  mutable published : bool;
}

let remove_file path = try Sys.remove path with _ -> ()

let publication_error exn =
  match exn with
  | Sys_error message -> Printf.sprintf "karda compile: %s" message
  | Unix.Unix_error (error, function_name, path) ->
      Printf.sprintf "karda compile: %s(%s): %s" function_name path
        (Unix.error_message error)
  | exn -> Printf.sprintf "karda compile: %s" (Printexc.to_string exn)

let lstat_kind path =
  match Unix.lstat path with
  | stats -> Ok (Some stats.Unix.st_kind)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok None
  | exception exn -> Error (publication_error exn)

let durable_parent path =
  let parent = Filename.dirname path in
  try Unix.realpath parent with Unix.Unix_error _ -> parent

let replaceable_file_presence ~label path =
  match lstat_kind path with
  | Error message -> Error message
  | Ok None -> Ok false
  | Ok (Some Unix.S_REG) | Ok (Some Unix.S_LNK) -> Ok true
  | Ok (Some Unix.S_DIR) ->
      Error
        (Printf.sprintf "karda compile: %s path is a directory: %s" label path)
  | Ok (Some _) ->
      Error
        (Printf.sprintf
           "karda compile: %s path is not a replaceable file: %s" label path)

let write_text ~path text =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc text)

let rename_completed ~source ~destination =
  (* Every caller establishes an absent destination before rename. *)
  match (lstat_kind source, lstat_kind destination) with
  | Ok None, Ok (Some _) -> true
  | _ -> false

let rename_and_record_effect rename ~source ~destination record_effect =
  match rename source destination with
  | () -> record_effect ()
  | exception exn ->
      if rename_completed ~source ~destination then record_effect ();
      raise exn

let restore_backup rename ~source ~destination =
  let rec attempt retries_left =
    match rename source destination with
    | () -> Ok ()
    | exception exn ->
        if rename_completed ~source ~destination then Ok ()
        else if retries_left > 0 then attempt (retries_left - 1)
        else Error (publication_error exn)
  in
  attempt 1

let publish_with_rename rename (files : (string * string) list) :
    (unit, string) result =
  let destinations = List.map fst files in
  let unique_destinations = List.sort_uniq String.compare destinations in
  if List.length destinations <> List.length unique_destinations then
    Error "karda compile: duplicate public-profile destination"
  else
    let cleanup entries =
      List.iter
        (fun entry ->
          remove_file entry.stage;
          remove_file entry.backup)
        entries
    in
    let rollback entries =
      let errors = ref [] in
      let record_error message = errors := message :: !errors in
      List.iter
        (fun entry ->
          if entry.backup_taken then (
            remove_file entry.destination;
            if entry.had_original then
              match
                restore_backup rename ~source:entry.backup
                  ~destination:entry.destination
              with
              | Ok () -> entry.backup_taken <- false
              | Error message -> record_error message)
          else if entry.published then remove_file entry.destination)
        entries;
      List.iter
        (fun entry ->
          remove_file entry.stage;
          if not entry.backup_taken then remove_file entry.backup)
        entries;
      List.iter
        (fun entry ->
          let verify_absent label path =
            match lstat_kind path with
            | Ok None -> ()
            | Ok (Some _) ->
                record_error
                  (Printf.sprintf "karda compile: rollback left %s: %s" label
                     path)
            | Error message -> record_error message
          in
          verify_absent "stage residue" entry.stage;
          verify_absent "backup residue" entry.backup;
          match (entry.had_original, lstat_kind entry.destination) with
          | true, Ok (Some _) | false, Ok None -> ()
          | true, Ok None ->
              record_error
                (Printf.sprintf
                   "karda compile: rollback did not restore destination: %s"
                   entry.destination)
          | false, Ok (Some _) ->
              record_error
                (Printf.sprintf
                   "karda compile: rollback left new destination: %s"
                   entry.destination)
          | _, Error message -> record_error message)
        entries;
      List.rev !errors
    in
    let rec acquire acquired = function
      | [] -> Ok (List.rev acquired)
      | (destination, contents) :: rest -> (
          match
            replaceable_file_presence ~label:"public-profile" destination
          with
          | Error message ->
              cleanup acquired;
              Error message
          | Ok had_original -> (
              let directory = durable_parent destination in
              try
                let stage =
                  Filename.temp_file ~temp_dir:directory ".karda-public-"
                    ".stage"
                in
                try
                  let backup =
                    Filename.temp_file ~temp_dir:directory ".karda-public-"
                      ".backup"
                  in
                  acquire
                    ({ destination;
                       contents;
                       stage;
                       backup;
                       backup_taken = false;
                       had_original;
                       published = false }
                    :: acquired)
                    rest
                with exn ->
                  remove_file stage;
                  raise exn
              with exn ->
                cleanup acquired;
                Error (publication_error exn)))
    in
    match acquire [] files with
    | Error _ as error -> error
    | Ok entries -> (
        try
          List.iter
            (fun entry -> write_text ~path:entry.stage entry.contents)
            entries;
          List.iter
            (fun entry ->
              if entry.had_original then (
                remove_file entry.backup;
                rename_and_record_effect rename ~source:entry.destination
                  ~destination:entry.backup (fun () ->
                    entry.backup_taken <- true)))
            entries;
          List.iter
            (fun entry ->
              rename_and_record_effect rename ~source:entry.stage
                ~destination:entry.destination (fun () ->
                  entry.published <- true))
            entries;
          cleanup entries;
          Ok ()
        with exn ->
          let message = publication_error exn in
          match rollback entries with
          | [] -> Error message
          | rollback_errors ->
              Error
                (Printf.sprintf "%s; rollback verification failed: %s" message
                   (String.concat "; " rollback_errors)))

let publish files = publish_with_rename Unix.rename files

module For_test = struct
  let publish ~rename files = publish_with_rename rename files
end
