open Cabol_adabasic

module F = Basic_fc05_residual
module F3 = Basic_fc03_residual
module F1 = Basic_fc01_residual
module Install = Adabasic_contract_install

let ( let* ) = Result.bind

type claim_policy = {
  beneficiary : bytes;
  deadline : Z.t;
  minimum : Z.t;
}

type cancel_policy = { custodian : bytes }
type authorize_policy = { signer_a : bytes; signer_b : bytes; signer_c : bytes }
type vesting_policy = { beneficiary : bytes; deadline : Z.t }

type policy =
  | Claim_policy of claim_policy
  | Cancel_policy of cancel_policy
  | Authorize_policy of authorize_policy
  | Vesting_policy of vesting_policy

type contract_request = {
  contract_source : string;
  policy : policy;
  contract_output : string;
  destinations : string list;
  emit_flat : bool;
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
  | "authorize" -> Ok `Authorize
  | "vesting" -> Ok `Vesting
  | _ ->
      cli_error "ABAS-CLI-CONTRACT-VALIDATOR"
        "--validator must be exactly Vesting, Claim, Cancel, or Authorize"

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
  let rec loop source validator beneficiary deadline minimum custodian signer_a signer_b
      signer_c output emit_flat =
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
                if custodian <> None || signer_a <> None || signer_b <> None
                   || signer_c <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "--custodian-hex and signer flags are not valid with --validator Claim"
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
                else if signer_a <> None || signer_b <> None || signer_c <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "--signer-a-hex, --signer-b-hex, and --signer-c-hex are only valid with --validator Authorize"
                else
                  let* custodian =
                    match custodian with
                    | Some value -> hash ~name:"--custodian-hex" value
                    | None -> missing "ABAS-CLI-CONTRACT-MISSING" "--custodian-hex"
                  in
                  Ok (Cancel_policy { custodian })
            | `Authorize ->
                if beneficiary <> None || deadline <> None || minimum <> None
                   || custodian <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "Claim and Cancel policy flags are not valid with --validator Authorize"
                else
                  let* signer_a =
                    match signer_a with
                    | Some value -> hash ~name:"--signer-a-hex" value
                    | None -> missing "ABAS-CLI-CONTRACT-MISSING" "--signer-a-hex"
                  in
                  let* signer_b =
                    match signer_b with
                    | Some value -> hash ~name:"--signer-b-hex" value
                    | None -> missing "ABAS-CLI-CONTRACT-MISSING" "--signer-b-hex"
                  in
                  let* signer_c =
                    match signer_c with
                    | Some value -> hash ~name:"--signer-c-hex" value
                    | None -> missing "ABAS-CLI-CONTRACT-MISSING" "--signer-c-hex"
                  in
                  Ok (Authorize_policy { signer_a; signer_b; signer_c })
            | `Vesting ->
                if minimum <> None || custodian <> None || signer_a <> None
                   || signer_b <> None || signer_c <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "--minimum, --custodian-hex, and signer flags are not valid with --validator Vesting"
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
                  Ok (Vesting_policy { beneficiary; deadline })
          in
          let destinations = destination_paths output emit_flat in
          let* () = check_aliases source destinations in
          Ok { contract_source = source; policy; contract_output = output;
               destinations; emit_flat }
    | "--validator" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING"
          "--validator requires Vesting, Claim, Cancel, or Authorize"
    | "--validator" :: value :: rest ->
        if validator <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --validator"
        else loop source (Some value) beneficiary deadline minimum custodian signer_a signer_b
          signer_c output emit_flat rest
    | "--beneficiary-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--beneficiary-hex requires a value"
    | "--beneficiary-hex" :: value :: rest ->
        if beneficiary <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --beneficiary-hex"
        else loop source validator (Some value) deadline minimum custodian signer_a signer_b
          signer_c output emit_flat rest
    | "--deadline" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--deadline requires a value"
    | "--deadline" :: value :: rest ->
        if deadline <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --deadline"
        else loop source validator beneficiary (Some value) minimum custodian signer_a signer_b
          signer_c output emit_flat rest
    | "--minimum" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--minimum requires a value"
    | "--minimum" :: value :: rest ->
        if minimum <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --minimum"
        else loop source validator beneficiary deadline (Some value) custodian signer_a signer_b
          signer_c output emit_flat rest
    | "--custodian-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--custodian-hex requires a value"
    | "--custodian-hex" :: value :: rest ->
        if custodian <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --custodian-hex"
        else loop source validator beneficiary deadline minimum (Some value) signer_a signer_b
          signer_c output emit_flat rest
    | "--signer-a-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--signer-a-hex requires a value"
    | "--signer-a-hex" :: value :: rest ->
        if signer_a <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --signer-a-hex"
        else loop source validator beneficiary deadline minimum custodian (Some value)
          signer_b signer_c output emit_flat rest
    | "--signer-b-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--signer-b-hex requires a value"
    | "--signer-b-hex" :: value :: rest ->
        if signer_b <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --signer-b-hex"
        else loop source validator beneficiary deadline minimum custodian signer_a (Some value)
          signer_c output emit_flat rest
    | "--signer-c-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--signer-c-hex requires a value"
    | "--signer-c-hex" :: value :: rest ->
        if signer_c <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --signer-c-hex"
        else loop source validator beneficiary deadline minimum custodian signer_a signer_b
          (Some value) output emit_flat rest
    | "-o" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "-o requires OUT.uplc"
    | "-o" :: value :: rest ->
        if output <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate -o"
        else loop source validator beneficiary deadline minimum custodian signer_a signer_b
          signer_c (Some value) emit_flat rest
    | "--emit-flat" :: rest ->
        if emit_flat then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --emit-flat"
        else loop source validator beneficiary deadline minimum custodian signer_a signer_b
          signer_c output true rest
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        cli_error "ABAS-CLI-CONTRACT-FLAG" (Printf.sprintf "unknown flag %S" flag)
    | value :: rest ->
        if source <> None then
          cli_error "ABAS-CLI-CONTRACT-POSITIONAL"
            "compile-contract accepts exactly one source FILE.abas"
        else loop (Some value) validator beneficiary deadline minimum custodian signer_a signer_b
          signer_c output emit_flat rest
  in
  loop None None None None None None None None None None false args

let install_contract_files files = Install.install files

type compiled_request =
  | Legacy_compiled of F.compiled
  | Authorize_compiled of F3.compiled
  | Vesting_compiled of F1.compiled

let compile_request request source =
  match request.policy with
  | Claim_policy { beneficiary; deadline; minimum } ->
      Result.map (fun value -> Legacy_compiled value)
        (F.compile_claim_source ~filename:request.contract_source ~source
           ~beneficiary ~deadline ~minimum)
  | Cancel_policy { custodian } ->
      Result.map (fun value -> Legacy_compiled value)
        (F.compile_cancel_source ~filename:request.contract_source ~source ~custodian)
  | Authorize_policy { signer_a; signer_b; signer_c } ->
      Result.map (fun value -> Authorize_compiled value)
        (F3.compile_source ~filename:request.contract_source ~source
           ~signer_a ~signer_b ~signer_c)
  | Vesting_policy { beneficiary; deadline } ->
      Result.map (fun value -> Vesting_compiled value)
        (F1.compile_source ~filename:request.contract_source ~source
           ~beneficiary ~deadline)

let size_string value = string_of_int (String.length value)

let write_authorize_request request (artifacts : F3.output_artifacts) =
  let stem = Filename.chop_suffix request.contract_output ".uplc" in
  let files =
    [ { Install.path = request.contract_output;
        contents = Bytes.of_string artifacts.F3.pretty_uplc };
      { Install.path = stem ^ ".compact.uplc";
        contents = Bytes.of_string artifacts.F3.compact_uplc };
      { Install.path = request.contract_output ^ ".map";
        contents = Bytes.of_string artifacts.F3.source_map } ]
  in
  let files =
    match artifacts.F3.flat, artifacts.F3.double_cbor_hex with
    | None, None -> files
    | Some flat, Some double_cbor_hex ->
        files @ [ { Install.path = stem ^ ".flat"; contents = flat };
                  { Install.path = stem ^ ".double-cbor.hex";
                    contents = Bytes.of_string double_cbor_hex } ]
    | _ -> []
  in
  if files = [] then Error "flat artifact pair is incomplete"
  else install_contract_files files

let write_request request artifacts =
  let stem = Filename.chop_suffix request.contract_output ".uplc" in
  let files =
    [ { Install.path = request.contract_output;
        contents = Bytes.of_string artifacts.F.pretty_uplc };
      { Install.path = stem ^ ".compact.uplc";
        contents = Bytes.of_string artifacts.F.compact_uplc };
      { Install.path = request.contract_output ^ ".map";
        contents = Bytes.of_string artifacts.F.source_map } ]
  in
  let files =
    match artifacts.F.flat, artifacts.F.double_cbor_hex with
    | None, None -> files
    | Some flat, Some double_cbor_hex ->
        files @ [ { Install.path = stem ^ ".flat"; contents = flat };
                  { Install.path = stem ^ ".double-cbor.hex";
                    contents = Bytes.of_string double_cbor_hex } ]
    | _ -> []
  in
  if files = [] then Error "flat artifact pair is incomplete"
  else install_contract_files files

let write_vesting_request request (artifacts : F1.output_artifacts) =
  let stem = Filename.chop_suffix request.contract_output ".uplc" in
  let files =
    [ { Install.path = request.contract_output;
        contents = Bytes.of_string artifacts.F1.pretty_uplc };
      { Install.path = stem ^ ".compact.uplc";
        contents = Bytes.of_string artifacts.F1.compact_uplc };
      { Install.path = request.contract_output ^ ".map";
        contents = Bytes.of_string artifacts.F1.source_map } ]
  in
  let files =
    match artifacts.F1.flat, artifacts.F1.double_cbor_hex with
    | None, None -> files
    | Some flat, Some double_cbor_hex ->
        files @ [ { Install.path = stem ^ ".flat"; contents = flat };
                  { Install.path = stem ^ ".double-cbor.hex";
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

let summary_authorize request (artifacts : F3.output_artifacts) =
  let flat_size, double_size =
    match artifacts.F3.flat, artifacts.F3.double_cbor_hex with
    | Some flat, Some double_cbor_hex ->
        string_of_int (Bytes.length flat),
        string_of_int (String.length double_cbor_hex / 2)
    | _ -> "not-requested", "not-requested"
  in
  Printf.printf
    "validator=%s residual_stamp=%s pretty=%s compact=%s map=%s flat=%s double=%s build_fingerprint=%s policy_identity=%s output=%s\n"
    artifacts.F3.validator_name artifacts.F3.residual_stamp
    (size_string artifacts.F3.pretty_uplc) (size_string artifacts.F3.compact_uplc)
    (size_string artifacts.F3.source_map) flat_size double_size
    artifacts.F3.build_fingerprint artifacts.F3.policy_identity request.contract_output

let summary_vesting request (artifacts : F1.output_artifacts) =
  let flat_size, double_size =
    match artifacts.F1.flat, artifacts.F1.double_cbor_hex with
    | Some flat, Some double_cbor_hex ->
        string_of_int (Bytes.length flat),
        string_of_int (String.length double_cbor_hex / 2)
    | _ -> "not-requested", "not-requested"
  in
  Printf.printf
    "validator=%s residual_stamp=%s pretty=%s compact=%s map=%s flat=%s double=%s build_fingerprint=%s policy_identity=%s output=%s\n"
    artifacts.F1.validator_name artifacts.F1.residual_stamp
    (size_string artifacts.F1.pretty_uplc) (size_string artifacts.F1.compact_uplc)
    (size_string artifacts.F1.source_map) flat_size double_size
    artifacts.F1.build_fingerprint artifacts.F1.policy_identity request.contract_output

let run args =
  match parse_args args with
  | Error message -> prerr_endline message; 1
  | Ok request ->
      (match read_binary request.contract_source with
       | Error message -> prerr_endline message; 1
       | Ok source ->
           (match compile_request request source with
            | Error error ->
                prerr_endline
                  (match request.policy with
                   | Authorize_policy _ -> F3.error_to_string error
                   | Vesting_policy _ -> F1.error_to_string error
                   | Claim_policy _ | Cancel_policy _ -> F.error_to_string error);
                1
            | Ok (Authorize_compiled compiled) ->
                (match F3.output_artifacts ~emit_flat:request.emit_flat compiled with
                 | Error message ->
                     prerr_endline (Printf.sprintf "[ABAS-CLI-CONTRACT-PLUC] %s" message);
                     1
                 | Ok artifacts ->
                     (match write_authorize_request request artifacts with
                      | Error message ->
                          prerr_endline
                            (Printf.sprintf "[ABAS-CLI-CONTRACT-WRITE] %s" message);
                          1
                      | Ok () -> summary_authorize request artifacts; 0))
            | Ok (Vesting_compiled compiled) ->
                (match F1.output_artifacts ~emit_flat:request.emit_flat compiled with
                 | Error message ->
                     prerr_endline (Printf.sprintf "[ABAS-CLI-CONTRACT-PLUC] %s" message);
                     1
                 | Ok artifacts ->
                     (match write_vesting_request request artifacts with
                      | Error message ->
                          prerr_endline
                            (Printf.sprintf "[ABAS-CLI-CONTRACT-WRITE] %s" message);
                          1
                      | Ok () -> summary_vesting request artifacts; 0))
            | Ok (Legacy_compiled compiled) ->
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
