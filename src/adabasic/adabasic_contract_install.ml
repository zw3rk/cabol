type pending_file = { path : string; contents : bytes }

type staged_file = {
  destination : string;
  stage : string;
  backup : string option;
}

let ( let* ) = Result.bind

let remove_noerr path =
  let rec loop () =
    try Sys.remove path with
    | Sys_error _ -> ()
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let close_noerr channel = try close_out_noerr channel with Sys_error _ -> ()

let write_bytes path bytes =
  let output = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_noerr output)
    (fun () -> output_bytes output bytes; flush output)

let copy_binary source destination =
  let input_channel = open_in_bin source in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input_channel)
    (fun () ->
      let output_channel = open_out_bin destination in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output_channel)
        (fun () ->
          let buffer = Bytes.create 65536 in
          let rec loop () =
            let count = input input_channel buffer 0 (Bytes.length buffer) in
            if count > 0 then
              (output_bytes output_channel (Bytes.sub buffer 0 count); loop ())
          in
          loop ();
          flush output_channel))

let destination_state path =
  let directory = Filename.dirname path in
  let check_parent () =
    try Unix.access directory [Unix.W_OK]; Ok () with
    | Unix.Unix_error (error, function_name, accessed_path) ->
        Error
          (Printf.sprintf "%s(%s): %s" function_name accessed_path
             (Unix.error_message error))
  in
  try
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_REG -> let* () = check_parent () in Ok true
    | _ -> Error (Printf.sprintf "destination is not a regular file: %s" path)
  with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> let* () = check_parent () in Ok false
  | Unix.Unix_error (error, function_name, accessed_path) ->
      Error
        (Printf.sprintf "%s(%s): %s" function_name accessed_path
           (Unix.error_message error))

let exception_message exn =
  match exn with
  | Sys_error message -> message
  | Unix.Unix_error (error, function_name, path) ->
      Printf.sprintf "%s(%s): %s" function_name path (Unix.error_message error)
  | _ -> Printexc.to_string exn

let install_with_rename rename files =
  let rec preflight = function
    | [] -> Ok []
    | file :: rest ->
        let* existed = destination_state file.path in
        let* states = preflight rest in
        Ok ((file, existed) :: states)
  in
  let cleanup_paths paths = List.iter remove_noerr paths in
  match preflight files with
  | Error message -> Error message
  | Ok states ->
      let stages = ref [] in
      let backups = ref [] in
      let staged = ref [] in
      let cleanup_uninstalled ~keep_backups =
        cleanup_paths !stages;
        cleanup_paths
          (List.filter
             (fun path -> not (List.mem path keep_backups)) !backups)
      in
      (try
         List.iter
           (fun (file, existed) ->
             let directory = Filename.dirname file.path in
             let stage =
               Filename.temp_file ~temp_dir:directory ".adabasic-contract-" ".stage"
             in
             stages := stage :: !stages;
             write_bytes stage file.contents;
             let backup =
               if existed then
                 let path =
                   Filename.temp_file ~temp_dir:directory ".adabasic-contract-"
                     ".backup"
                 in
                 backups := path :: !backups;
                 copy_binary file.path path;
                 Some path
               else None
             in
             staged := { destination = file.path; stage; backup } :: !staged)
           states;
         let installed = ref [] in
         (try
            List.iter
              (fun file ->
                rename file.stage file.destination;
                installed := file.destination :: !installed)
              !staged;
            cleanup_uninstalled ~keep_backups:[];
            Ok ()
          with install_exn ->
            cleanup_paths !installed;
            let restore_failures = ref [] in
            let retained_backups = ref [] in
            List.iter
              (fun file ->
                match file.backup with
                | None -> ()
                | Some backup ->
                    (try rename backup file.destination with restore_exn ->
                       retained_backups := backup :: !retained_backups;
                       restore_failures :=
                         (file.destination, backup, exception_message restore_exn)
                         :: !restore_failures))
              !staged;
            cleanup_uninstalled ~keep_backups:!retained_backups;
            (match List.rev !restore_failures with
             | [] -> Error (exception_message install_exn)
             | failures ->
                 let details =
                   List.map
                     (fun (destination, backup, message) ->
                       Printf.sprintf
                         "restore of destination %s from retained backup %s failed: %s"
                         destination backup message)
                     failures
                 in
                 Error
                   (Printf.sprintf "%s; rollback incomplete: %s"
                      (exception_message install_exn)
                      (String.concat "; " details))))
       with exn ->
         cleanup_uninstalled ~keep_backups:[];
         Error (exception_message exn))

let install files = install_with_rename Unix.rename files

module For_test = struct
  let install ~rename files = install_with_rename rename files
end
