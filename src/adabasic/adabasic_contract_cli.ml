open Cabol_adabasic

module F = Basic_fc05_residual

let ( let* ) = Result.bind

type claim_policy = {
  beneficiary : bytes;
  deadline : Z.t;
  minimum : Z.t;
}

type cancel_policy = { custodian : bytes }

type policy = Claim_policy of claim_policy | Cancel_policy of cancel_policy

type contract_request = {
  contract_source : string;
  policy : policy;
  contract_output : string;
  destinations : string list;
  emit_flat : bool;
}

type pending_file = { path : string; contents : bytes }

type staged_file = {
  destination : string;
  stage : string;
  backup : string option;
}

let cli_error code message =
  Error (Printf.sprintf "[%s] %s" code message)

let read_binary path =
  try Ok (In_channel.with_open_bin path In_channel.input_all) with
  | Sys_error message ->
      Error
        (Printf.sprintf "[ABAS-CLI-CONTRACT-INPUT] cannot read %s: %s" path
           message)

let validator_of_string value =
  match String.lowercase_ascii value with
  | "claim" -> Ok `Claim
  | "cancel" -> Ok `Cancel
  | _ ->
      cli_error "ABAS-CLI-CONTRACT-VALIDATOR"
        "--validator must be exactly Claim or Cancel"

let max_decimal_digits = String.length (string_of_int max_int)

let decimal ~name value =
  let length = String.length value in
  if length = 0 || length > max_decimal_digits then
    cli_error "ABAS-CLI-CONTRACT-INTEGER"
      (Printf.sprintf "%s must be a bounded non-negative integer" name)
  else
    let invalid_digit = ref false in
    for index = 0 to length - 1 do
      let c = value.[index] in
      if c < '0' || c > '9' then invalid_digit := true
    done;
    if !invalid_digit then
      cli_error "ABAS-CLI-CONTRACT-INTEGER"
        (Printf.sprintf "%s must be a non-negative integer" name)
    else
      try
        let parsed = Z.of_string value in
        if Z.fits_int parsed then Ok parsed
        else
          cli_error "ABAS-CLI-CONTRACT-INTEGER"
            (Printf.sprintf "%s is outside the supported integer range" name)
      with
      | Z.Overflow | Invalid_argument _ | Failure _ ->
          cli_error "ABAS-CLI-CONTRACT-INTEGER"
            (Printf.sprintf "%s must be a non-negative integer" name)

let hex_nibble c =
  if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
  else if c >= 'a' && c <= 'f' then Some (10 + Char.code c - Char.code 'a')
  else if c >= 'A' && c <= 'F' then Some (10 + Char.code c - Char.code 'A')
  else None

let hash ~name value =
  if String.length value <> 56 then
    cli_error "ABAS-CLI-CONTRACT-HEX"
      (Printf.sprintf "%s must contain exactly 56 hexadecimal characters (28 bytes)" name)
  else
    let result = Bytes.create 28 in
    let rec loop index =
      if index = 28 then Ok result
      else
        match hex_nibble value.[2 * index],
              hex_nibble value.[(2 * index) + 1] with
        | Some high, Some low ->
            Bytes.set result index (Char.chr ((high lsl 4) lor low));
            loop (index + 1)
        | _ ->
            cli_error "ABAS-CLI-CONTRACT-HEX"
              (Printf.sprintf "%s must contain hexadecimal characters only" name)
    in
    loop 0

let absolute_future_path path =
  let path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  let directory = Filename.dirname path in
  let basename = Filename.basename path in
  try Unix.realpath path with Unix.Unix_error _ ->
    try Filename.concat (Unix.realpath directory) basename with
    | Unix.Unix_error _ -> path

let aliases left right = String.equal (absolute_future_path left) (absolute_future_path right)

let destination_paths output emit_flat =
  let stem = Filename.chop_suffix output ".uplc" in
  let base = [ output; stem ^ ".compact.uplc"; output ^ ".map" ] in
  if emit_flat then base @ [ stem ^ ".flat"; stem ^ ".double-cbor.hex" ] else base

let check_aliases source destinations =
  let rec loop = function
    | [] -> Ok ()
    | destination :: rest ->
        if aliases source destination then
          cli_error "ABAS-CLI-CONTRACT-INPUT-OUTPUT"
            (Printf.sprintf "input source aliases destination %s" destination)
        else loop rest
  in
  loop destinations

let parse_args args =
  let rec loop source validator beneficiary deadline minimum custodian output emit_flat =
    function
    | [] ->
        let missing code flag =
          cli_error code (Printf.sprintf "%s is required" flag)
        in
        let* source =
          match source with
          | Some path -> Ok path
          | None -> missing "ABAS-CLI-CONTRACT-SOURCE" "FILE.abas"
        in
        let* validator =
          match validator with
          | Some value -> validator_of_string value
          | None -> missing "ABAS-CLI-CONTRACT-VALIDATOR" "--validator"
        in
        let* output =
          match output with
          | Some path -> Ok path
          | None -> missing "ABAS-CLI-CONTRACT-OUTPUT" "-o OUT.uplc"
        in
        if output = "-" || not (Filename.check_suffix output ".uplc") then
          cli_error "ABAS-CLI-CONTRACT-OUTPUT"
            "-o must name a file whose path ends in .uplc"
        else
          let* policy =
            match validator with
            | `Claim ->
                if custodian <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "--custodian-hex is only valid with --validator Cancel"
                else
                  let* beneficiary =
                    match beneficiary with
                    | Some value -> hash ~name:"--beneficiary-hex" value
                    | None -> missing "ABAS-CLI-CONTRACT-MISSING" "--beneficiary-hex"
                  in
                  let* deadline =
                    match deadline with
                    | Some value -> decimal ~name:"--deadline" value
                    | None -> missing "ABAS-CLI-CONTRACT-MISSING" "--deadline"
                  in
                  let* minimum =
                    match minimum with
                    | Some value -> decimal ~name:"--minimum" value
                    | None -> missing "ABAS-CLI-CONTRACT-MISSING" "--minimum"
                  in
                  Ok (Claim_policy { beneficiary; deadline; minimum })
            | `Cancel ->
                if beneficiary <> None || deadline <> None || minimum <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "--beneficiary-hex, --deadline, and --minimum are only valid with --validator Claim"
                else
                  let* custodian =
                    match custodian with
                    | Some value -> hash ~name:"--custodian-hex" value
                    | None -> missing "ABAS-CLI-CONTRACT-MISSING" "--custodian-hex"
                  in
                  Ok (Cancel_policy { custodian })
          in
          let destinations = destination_paths output emit_flat in
          let* () = check_aliases source destinations in
          Ok { contract_source = source; policy; contract_output = output;
               destinations; emit_flat }
    | "--validator" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--validator requires Claim or Cancel"
    | "--validator" :: value :: rest ->
        if validator <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --validator"
        else loop source (Some value) beneficiary deadline minimum custodian output emit_flat rest
    | "--beneficiary-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--beneficiary-hex requires a value"
    | "--beneficiary-hex" :: value :: rest ->
        if beneficiary <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --beneficiary-hex"
        else loop source validator (Some value) deadline minimum custodian output emit_flat rest
    | "--deadline" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--deadline requires a value"
    | "--deadline" :: value :: rest ->
        if deadline <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --deadline"
        else loop source validator beneficiary (Some value) minimum custodian output emit_flat rest
    | "--minimum" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--minimum requires a value"
    | "--minimum" :: value :: rest ->
        if minimum <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --minimum"
        else loop source validator beneficiary deadline (Some value) custodian output emit_flat rest
    | "--custodian-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--custodian-hex requires a value"
    | "--custodian-hex" :: value :: rest ->
        if custodian <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --custodian-hex"
        else loop source validator beneficiary deadline minimum (Some value) output emit_flat rest
    | "-o" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "-o requires OUT.uplc"
    | "-o" :: value :: rest ->
        if output <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate -o"
        else loop source validator beneficiary deadline minimum custodian (Some value) emit_flat rest
    | "--emit-flat" :: rest ->
        if emit_flat then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --emit-flat"
        else loop source validator beneficiary deadline minimum custodian output true rest
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        cli_error "ABAS-CLI-CONTRACT-FLAG" (Printf.sprintf "unknown flag %S" flag)
    | value :: rest ->
        if source <> None then
          cli_error "ABAS-CLI-CONTRACT-POSITIONAL"
            "compile-contract accepts exactly one source FILE.abas"
        else loop (Some value) validator beneficiary deadline minimum custodian output emit_flat rest
  in
  loop None None None None None None None false args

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

let remove_noerr path =
  let rec loop () =
    try Sys.remove path with
    | Sys_error _ -> ()
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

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

let install_contract_files files =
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
      let cleanup_uninstalled () =
        cleanup_paths !stages;
        cleanup_paths !backups
      in
      (try
         List.iter
           (fun (file, existed) ->
             let directory = Filename.dirname file.path in
             let stage = Filename.temp_file ~temp_dir:directory ".adabasic-contract-" ".stage" in
             stages := stage :: !stages;
             write_bytes stage file.contents;
             let backup =
               if existed then
                 let path = Filename.temp_file ~temp_dir:directory ".adabasic-contract-" ".backup" in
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
                Unix.rename file.stage file.destination;
                installed := file.destination :: !installed)
              !staged;
            cleanup_paths !backups;
            cleanup_paths !stages;
            Ok ()
          with exn ->
            cleanup_paths !installed;
            List.iter
              (fun file ->
                match file.backup with
                | None -> ()
                | Some backup ->
                    (try Unix.rename backup file.destination with _ -> ()))
              !staged;
            cleanup_uninstalled ();
            Error (exception_message exn))
       with exn ->
         cleanup_uninstalled ();
         Error (exception_message exn))

let compile_request request source =
  match request.policy with
  | Claim_policy { beneficiary; deadline; minimum } ->
      F.compile_claim_source ~filename:request.contract_source ~source
        ~beneficiary ~deadline ~minimum
  | Cancel_policy { custodian } ->
      F.compile_cancel_source ~filename:request.contract_source ~source ~custodian

let size_string value = string_of_int (String.length value)

let write_request request artifacts =
  let stem = Filename.chop_suffix request.contract_output ".uplc" in
  let files =
    [ { path = request.contract_output;
        contents = Bytes.of_string artifacts.F.pretty_uplc };
      { path = stem ^ ".compact.uplc";
        contents = Bytes.of_string artifacts.F.compact_uplc };
      { path = request.contract_output ^ ".map";
        contents = Bytes.of_string artifacts.F.source_map } ]
  in
  let files =
    match artifacts.F.flat, artifacts.F.double_cbor_hex with
    | None, None -> files
    | Some flat, Some double_cbor_hex ->
        files @ [ { path = stem ^ ".flat"; contents = flat };
                  { path = stem ^ ".double-cbor.hex";
                    contents = Bytes.of_string double_cbor_hex } ]
    | _ -> []
  in
  if files = [] then Error "flat artifact pair is incomplete"
  else install_contract_files files

let summary request artifacts =
  let flat_size, double_size =
    match artifacts.F.flat, artifacts.F.double_cbor_hex with
    | Some flat, Some double_cbor_hex ->
        string_of_int (Bytes.length flat),
        string_of_int (String.length double_cbor_hex / 2)
    | _ -> "not-requested", "not-requested"
  in
  Printf.printf
    "validator=%s residual_stamp=%s pretty=%s compact=%s map=%s flat=%s double=%s build_fingerprint=%s policy_identity=%s output=%s\n"
    artifacts.F.validator_name artifacts.F.residual_stamp
    (size_string artifacts.F.pretty_uplc) (size_string artifacts.F.compact_uplc)
    (size_string artifacts.F.source_map) flat_size double_size
    artifacts.F.build_fingerprint artifacts.F.policy_identity request.contract_output

let run args =
  match parse_args args with
  | Error message -> prerr_endline message; 1
  | Ok request ->
      (match read_binary request.contract_source with
       | Error message -> prerr_endline message; 1
       | Ok source ->
           (match compile_request request source with
            | Error error -> prerr_endline (F.error_to_string error); 1
            | Ok compiled ->
                (match F.output_artifacts ~emit_flat:request.emit_flat compiled with
                 | Error message ->
                     prerr_endline (Printf.sprintf "[ABAS-CLI-CONTRACT-PLUC] %s" message);
                     1
                 | Ok artifacts ->
                     (match write_request request artifacts with
                      | Error message ->
                          prerr_endline
                            (Printf.sprintf "[ABAS-CLI-CONTRACT-WRITE] %s" message);
                          1
                      | Ok () -> summary request artifacts; 0))))
