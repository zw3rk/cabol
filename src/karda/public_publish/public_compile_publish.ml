(** Transactional five-file publication for the installed public compile profile. *)

type pending = {
  destination : string;
  contents : string;
  stage : string;
  backup : string;
  mutable backup_taken : bool;
  mutable had_original : bool;
  mutable published : bool;
}

exception Publication_failure of string

let remove_file path = try Sys.remove path with _ -> ()

let publication_error exn =
  match exn with
  | Publication_failure message -> message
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

let ensure_replaceable_file ~label path =
  match lstat_kind path with
  | Error message -> Error message
  | Ok None -> Ok ()
  | Ok (Some Unix.S_REG) | Ok (Some Unix.S_LNK) -> Ok ()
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
      List.iter
        (fun entry ->
          if entry.backup_taken then (
            remove_file entry.destination;
            if entry.had_original then rename entry.backup entry.destination)
          else if entry.published then remove_file entry.destination)
        entries;
      cleanup entries
    in
    let rec acquire acquired = function
      | [] -> Ok (List.rev acquired)
      | (destination, contents) :: rest -> (
          match ensure_replaceable_file ~label:"public-profile" destination with
          | Error message ->
              cleanup acquired;
              Error message
          | Ok () -> (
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
                       had_original = false;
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
              match lstat_kind entry.destination with
              | Error message -> raise (Publication_failure message)
              | Ok None -> entry.had_original <- false
              | Ok (Some _) ->
                  entry.had_original <- true;
                  remove_file entry.backup;
                  rename entry.destination entry.backup;
                  entry.backup_taken <- true)
            entries;
          List.iter
            (fun entry ->
              rename entry.stage entry.destination;
              entry.published <- true)
            entries;
          cleanup entries;
          Ok ()
        with exn ->
          rollback entries;
          Error (publication_error exn))

let publish files = publish_with_rename Unix.rename files

module For_test = struct
  let publish ~rename files = publish_with_rename rename files
end
