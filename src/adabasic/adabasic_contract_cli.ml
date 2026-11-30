open Cabol_adabasic

module Canonical = Adabasic_canonical_cli
module Core = Basic_core
module F = Basic_fc05_residual
module F3 = Basic_fc03_residual
module F1 = Basic_fc01_residual
module Install = Adabasic_contract_install
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Eval_reference = Cabol_backend.Eval_reference

let ( let* ) = Result.bind

type claim_policy = {
  beneficiary : bytes;
  deadline : Z.t;
  minimum : Z.t;
}

type cancel_policy = { custodian : bytes }
type authorize_policy = { signer_a : bytes; signer_b : bytes; signer_c : bytes }
type vesting_policy = { beneficiary : bytes; deadline : Z.t }

type source_validator_policy = {
  validator_name : string;
  beneficiary : bytes option;
  deadline : Z.t option;
  minimum : Z.t option;
  custodian : bytes option;
  signer_a : bytes option;
  signer_b : bytes option;
  signer_c : bytes option;
}

type policy =
  | Claim_policy of claim_policy
  | Cancel_policy of cancel_policy
  | Authorize_policy of authorize_policy
  | Vesting_policy of vesting_policy
  | Source_validator of source_validator_policy
  (* Incomplete Claim/Cancel/Authorize factory flags: look at the source
     before lecturing. Payload is (source validator spelling, missing
     factory flag). A missing Claim validator is a missing validator
     (GEN-1 / GEN-8), not a factory-enum lecture. *)
  | Pending_catalog of (string * string)

type operation = Compile | Check | Eval | Cost | Format | Explain

type live_context = {
  tx_signers : bytes list;
  tx_validity_lower : Z.t option;
  tx_outputs : (string * int) list;
}

type contract_request = {
  contract_source : string;
  policy : policy;
  contract_output : string option;
  destinations : string list;
  emit_flat : bool;
  live_context : live_context;
}

let cli_error code message =
  Error (Printf.sprintf "[%s] %s" code message)

let read_binary path =
  try Ok (In_channel.with_open_bin path In_channel.input_all) with
  | Sys_error message ->
      Error
        (Printf.sprintf "[ABAS-CLI-CONTRACT-INPUT] cannot read %s: %s" path
           message)

(* FAM-1 (lane 99 r19): older-route retirement is unconditional (no
   switch); the contract route parses only CONTRACT sources as on main,
   so no narrowing guard is installed here. *)

(* Catalog identity names still select the factory overlay when the caller
   supplies complete factory flags. Incomplete Claim/Cancel/Authorize flags
   stay pending until the source is read: a missing Claim validator is a
   missing validator (GEN-1 / GEN-8), not a factory-enum lecture. Vesting
   keeps parse-time factory flags because FC01's overlay name is not the
   source validator spelling. Any other --validator value is a source
   identifier (GEN-1 / GEN-4). *)
let product_validator_of_string value =
  match String.lowercase_ascii value with
  | "claim" -> Some `Claim
  | "cancel" -> Some `Cancel
  | "authorize" -> Some `Authorize
  | "vesting" -> Some `Vesting
  | _ -> None

let max_decimal_digits = String.length (string_of_int max_int)

let max_fixture_validity_lower =
  Z.sub (Z.of_int max_int) (Z.of_int 1_000_000)

let fixture_validity_lower value =
  if Z.compare value max_fixture_validity_lower > 0 then
    cli_error "ABAS-CLI-CONTRACT-LIVE-RANGE"
      "--tx-validity-lower is too large for the teaching validity upper bound"
  else Ok value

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

let optional_hash ~name = function
  | None -> Ok None
  | Some value -> Result.map Option.some (hash ~name value)

let optional_decimal ~name = function
  | None -> Ok None
  | Some value -> Result.map Option.some (decimal ~name value)

let bytes_hex ~name value =
  if value = "" || String.length value mod 2 <> 0 then
    cli_error "ABAS-CLI-CONTRACT-LIVE-HEX"
      (Printf.sprintf "%s must contain a non-empty even number of hexadecimal characters" name)
  else
    let result = Bytes.create (String.length value / 2) in
    let rec loop index =
      if index = Bytes.length result then Ok result
      else
        match hex_nibble value.[2 * index], hex_nibble value.[(2 * index) + 1] with
        | Some high, Some low ->
            Bytes.set result index (Char.chr ((high lsl 4) lor low));
            loop (index + 1)
        | _ ->
            cli_error "ABAS-CLI-CONTRACT-LIVE-HEX"
              (Printf.sprintf "%s must contain hexadecimal characters only" name)
    in
    loop 0

let live_hash ~name value =
  if String.length value <> 56 then
    cli_error "ABAS-CLI-CONTRACT-LIVE-HEX"
      (Printf.sprintf "%s must contain exactly 56 hexadecimal characters (28 bytes)" name)
  else bytes_hex ~name value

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

let parse_format_args args =
  let rec loop source = function
    | [] ->
        (match source with
         | Some path -> Ok path
         | None -> cli_error "ABAS-CLI-CONTRACT-SOURCE" "FILE.abas is required")
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
        cli_error "ABAS-CLI-CONTRACT-FLAG" (Printf.sprintf "unknown flag %S" flag)
    | value :: rest ->
        (match source with
         | Some _ ->
             cli_error "ABAS-CLI-CONTRACT-POSITIONAL"
               "contract format accepts exactly one source FILE.abas"
         | None -> loop (Some value) rest)
  in
  loop None args

let parse_args operation args =
  let rec loop source validator beneficiary deadline minimum custodian signer_a signer_b
      signer_c output emit_flat tx_signers tx_validity_lower tx_outputs =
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
        let* validator_name =
          match validator with
          | Some value when String.trim value = "" ->
              cli_error "ABAS-CLI-CONTRACT-MISSING"
                "--validator requires a source validator name"
          | Some value -> Ok value
          | None -> missing "ABAS-CLI-CONTRACT-VALIDATOR" "--validator"
        in
        let* output =
          match operation, output with
          | Compile, Some path ->
              if path = "-" || not (Filename.check_suffix path ".uplc") then
                cli_error "ABAS-CLI-CONTRACT-OUTPUT"
                  "-o must name a file whose path ends in .uplc"
              else Ok (Some path)
          | Compile, None -> missing "ABAS-CLI-CONTRACT-OUTPUT" "-o OUT.uplc" |> Result.map Option.some
          | (Check | Eval | Cost | Explain), Some _ ->
              cli_error "ABAS-CLI-CONTRACT-OUTPUT"
                "-o is only valid with contract compile"
          | (Check | Eval | Cost | Explain), None -> Ok None
          | Format, _ ->
              cli_error "ABAS-CLI-CONTRACT-FLAG"
                "contract format does not accept contract policy flags"
        in
        let* () =
          match operation, emit_flat with
          | Compile, _ | (Check | Eval | Cost | Explain), false -> Ok ()
          | (Check | Eval | Cost | Explain), true ->
              cli_error "ABAS-CLI-CONTRACT-FLAG"
                "--emit-flat is only valid with contract compile"
          | Format, _ ->
              cli_error "ABAS-CLI-CONTRACT-FLAG"
                "contract format does not accept flags"
        in
        let* () =
          match operation, tx_signers, tx_validity_lower, tx_outputs with
          | Compile, [], None, [] -> Ok ()
          | Check, [], None, [] -> Ok ()
          | Cost, _, _, _ -> Ok ()
          | Explain, [], None, [] -> Ok ()
          | (Compile | Check | Explain), _, _, _ ->
              cli_error
                (if operation = Check || operation = Explain then
                   "ABAS-CLI-CONTRACT-LIVE-FLAG"
                 else "ABAS-CLI-CONTRACT-FLAG")
                "live-context flags are only valid with contract eval"
          | Eval, _, _, _ -> Ok ()
          | Format, _, _, _ ->
              cli_error "ABAS-CLI-CONTRACT-FLAG"
                "contract format does not accept flags"
        in
        let pending_catalog missing_flag =
          Ok (Pending_catalog (validator_name, missing_flag))
        in
        let* policy =
            match product_validator_of_string validator_name with
            | Some `Claim ->
                if custodian <> None || signer_a <> None || signer_b <> None
                   || signer_c <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "--custodian-hex and signer flags are not valid with --validator Claim"
                else (
                  match beneficiary with
                  | None -> pending_catalog "--beneficiary-hex"
                  | Some beneficiary_hex ->
                      let* beneficiary = hash ~name:"--beneficiary-hex" beneficiary_hex in
                      match deadline with
                      | None -> pending_catalog "--deadline"
                      | Some deadline_text ->
                          let* deadline = decimal ~name:"--deadline" deadline_text in
                          match minimum with
                          | None -> pending_catalog "--minimum"
                          | Some minimum_text ->
                              let* minimum = decimal ~name:"--minimum" minimum_text in
                              Ok (Claim_policy { beneficiary; deadline; minimum }))
            | Some `Cancel ->
                if beneficiary <> None || deadline <> None || minimum <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "--beneficiary-hex, --deadline, and --minimum are only valid with --validator Claim"
                else if signer_a <> None || signer_b <> None || signer_c <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "--signer-a-hex, --signer-b-hex, and --signer-c-hex are only valid with --validator Authorize"
                else (
                  match custodian with
                  | None -> pending_catalog "--custodian-hex"
                  | Some custodian_hex ->
                      let* custodian = hash ~name:"--custodian-hex" custodian_hex in
                      Ok (Cancel_policy { custodian }))
            | Some `Authorize ->
                if beneficiary <> None || deadline <> None || minimum <> None
                   || custodian <> None then
                  cli_error "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
                    "Claim and Cancel policy flags are not valid with --validator Authorize"
                else (
                  match signer_a with
                  | None -> pending_catalog "--signer-a-hex"
                  | Some signer_a_hex ->
                      let* signer_a = hash ~name:"--signer-a-hex" signer_a_hex in
                      match signer_b with
                      | None -> pending_catalog "--signer-b-hex"
                      | Some signer_b_hex ->
                          let* signer_b = hash ~name:"--signer-b-hex" signer_b_hex in
                          match signer_c with
                          | None -> pending_catalog "--signer-c-hex"
                          | Some signer_c_hex ->
                              let* signer_c = hash ~name:"--signer-c-hex" signer_c_hex in
                              Ok (Authorize_policy { signer_a; signer_b; signer_c }))
            | Some `Vesting ->
                (* FC01 identity uses --validator Vesting as a factory overlay
                   while the source validator is named Claim. Incomplete flags
                   stay a parse-time factory requirement; they must not be
                   rewritten as "source has no Vesting validator". *)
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
            | None ->
                let* beneficiary =
                  optional_hash ~name:"--beneficiary-hex" beneficiary
                in
                let* deadline = optional_decimal ~name:"--deadline" deadline in
                let* minimum = optional_decimal ~name:"--minimum" minimum in
                let* custodian = optional_hash ~name:"--custodian-hex" custodian in
                let* signer_a = optional_hash ~name:"--signer-a-hex" signer_a in
                let* signer_b = optional_hash ~name:"--signer-b-hex" signer_b in
                let* signer_c = optional_hash ~name:"--signer-c-hex" signer_c in
                Ok
                  (Source_validator
                     { validator_name; beneficiary; deadline; minimum;
                       custodian; signer_a; signer_b; signer_c })
        in
        let* () =
            match operation with
            | Compile | Check | Explain -> Ok ()
            | Eval | Cost ->
                (match policy with
                 | Claim_policy _ ->
                     let* () =
                       match tx_validity_lower with
                       | Some _ -> Ok ()
                       | None -> missing "ABAS-CLI-CONTRACT-LIVE-MISSING" "--tx-validity-lower"
                     in
                     if tx_outputs = [] then
                       missing "ABAS-CLI-CONTRACT-LIVE-MISSING" "--tx-output"
                     else Ok ()
                 | Vesting_policy _ ->
                     (match tx_validity_lower with
                      | Some _ -> Ok ()
                      | None -> missing "ABAS-CLI-CONTRACT-LIVE-MISSING" "--tx-validity-lower")
                 | Authorize_policy _ | Cancel_policy _ | Source_validator _
                 | Pending_catalog _ ->
                     Ok ())
            | Format ->
                cli_error "ABAS-CLI-CONTRACT-FLAG"
                  "contract format does not accept flags"
        in
        let* () =
            match operation, policy with
            | (Eval | Cost),
              (Authorize_policy _ | Cancel_policy _ | Source_validator _
              | Pending_catalog _)
              when tx_validity_lower <> None || tx_outputs <> [] ->
                cli_error "ABAS-CLI-CONTRACT-LIVE-CROSS-VALIDATOR"
                  "--tx-validity-lower and --tx-output are not used by this validator"
            | (Eval | Cost), Vesting_policy _ when tx_outputs <> [] ->
                cli_error "ABAS-CLI-CONTRACT-LIVE-CROSS-VALIDATOR"
                  "--tx-output is not used by the Vesting validator"
            | _ -> Ok ()
        in
        let destinations =
            match output with
            | Some output -> destination_paths output emit_flat
            | None -> []
        in
        let* () =
            match output with
            | Some _ -> check_aliases source destinations
            | None -> Ok ()
        in
        Ok { contract_source = source; policy; contract_output = output;
             destinations; emit_flat;
             live_context = { tx_signers; tx_validity_lower; tx_outputs } }
    | "--validator" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING"
          "--validator requires a source validator name"
    | "--validator" :: value :: rest ->
        if validator <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --validator"
        else loop source (Some value) beneficiary deadline minimum custodian signer_a signer_b
          signer_c output emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "--beneficiary-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--beneficiary-hex requires a value"
    | "--beneficiary-hex" :: value :: rest ->
        if beneficiary <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --beneficiary-hex"
        else loop source validator (Some value) deadline minimum custodian signer_a signer_b
          signer_c output emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "--deadline" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--deadline requires a value"
    | "--deadline" :: value :: rest ->
        if deadline <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --deadline"
        else loop source validator beneficiary (Some value) minimum custodian signer_a signer_b
          signer_c output emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "--minimum" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--minimum requires a value"
    | "--minimum" :: value :: rest ->
        if minimum <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --minimum"
        else loop source validator beneficiary deadline (Some value) custodian signer_a signer_b
          signer_c output emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "--custodian-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--custodian-hex requires a value"
    | "--custodian-hex" :: value :: rest ->
        if custodian <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --custodian-hex"
        else loop source validator beneficiary deadline minimum (Some value) signer_a signer_b
          signer_c output emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "--signer-a-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--signer-a-hex requires a value"
    | "--signer-a-hex" :: value :: rest ->
        if signer_a <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --signer-a-hex"
        else loop source validator beneficiary deadline minimum custodian (Some value)
          signer_b signer_c output emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "--signer-b-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--signer-b-hex requires a value"
    | "--signer-b-hex" :: value :: rest ->
        if signer_b <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --signer-b-hex"
        else loop source validator beneficiary deadline minimum custodian signer_a (Some value)
          signer_c output emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "--signer-c-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--signer-c-hex requires a value"
    | "--signer-c-hex" :: value :: rest ->
        if signer_c <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --signer-c-hex"
        else loop source validator beneficiary deadline minimum custodian signer_a signer_b
          (Some value) output emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "-o" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "-o requires OUT.uplc"
    | "-o" :: value :: rest ->
        if output <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate -o"
        else loop source validator beneficiary deadline minimum custodian signer_a signer_b
          signer_c (Some value) emit_flat tx_signers tx_validity_lower tx_outputs rest
    | "--emit-flat" :: rest ->
        if emit_flat then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --emit-flat"
        else loop source validator beneficiary deadline minimum custodian signer_a signer_b
          signer_c output true tx_signers tx_validity_lower tx_outputs rest
    | "--tx-signer-hex" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--tx-signer-hex requires a value"
    | "--tx-signer-hex" :: value :: rest ->
        let* signer = live_hash ~name:"--tx-signer-hex" value in
        loop source validator beneficiary deadline minimum custodian signer_a signer_b
          signer_c output emit_flat (tx_signers @ [signer]) tx_validity_lower tx_outputs rest
    | "--tx-validity-lower" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--tx-validity-lower requires a value"
    | "--tx-validity-lower" :: value :: rest ->
        if tx_validity_lower <> None then
          cli_error "ABAS-CLI-CONTRACT-DUPLICATE" "duplicate --tx-validity-lower"
        else
          let* lower = decimal ~name:"--tx-validity-lower" value in
          let* lower = fixture_validity_lower lower in
          loop source validator beneficiary deadline minimum custodian signer_a signer_b
            signer_c output emit_flat tx_signers (Some lower) tx_outputs rest
    | "--tx-output" :: [] ->
        cli_error "ABAS-CLI-CONTRACT-MISSING" "--tx-output requires HEX:LOVELACE"
    | "--tx-output" :: value :: rest ->
        (match String.index_opt value ':' with
           | None ->
               cli_error "ABAS-CLI-CONTRACT-LIVE-OUTPUT"
                 "--tx-output must have the form HEX:LOVELACE"
           | Some separator ->
               if String.index_from_opt value (separator + 1) ':' <> None then
                 cli_error "ABAS-CLI-CONTRACT-LIVE-OUTPUT"
                   "--tx-output must have the form HEX:LOVELACE"
               else
                 let address = String.sub value 0 separator in
                 let amount =
                   String.sub value (separator + 1)
                     (String.length value - separator - 1)
                 in
                 if address = "" then
                   cli_error "ABAS-CLI-CONTRACT-LIVE-OUTPUT"
                     "--tx-output address must not be empty"
                 else
                 let* address = live_hash ~name:"--tx-output address" address in
                 let* amount =
                   match decimal ~name:"--tx-output lovelace" amount with
                   | Ok value -> Ok value
                   | Error _ ->
                       cli_error "ABAS-CLI-CONTRACT-LIVE-OUTPUT"
                         "--tx-output lovelace must be a non-negative integer"
                 in
                 let* amount =
                   try Ok (Z.to_int amount) with Z.Overflow ->
                     cli_error "ABAS-CLI-CONTRACT-LIVE-OUTPUT"
                       "--tx-output lovelace is outside the supported integer range"
                 in
                 loop source validator beneficiary deadline minimum custodian signer_a signer_b
                   signer_c output emit_flat tx_signers tx_validity_lower
                   (tx_outputs @ [(Bytes.to_string address, amount)]) rest)
    | flag :: _ when String.length flag > 0 && flag.[0] = '-' ->
          cli_error "ABAS-CLI-CONTRACT-FLAG" (Printf.sprintf "unknown flag %S" flag)
    | value :: rest ->
        if source <> None then
          cli_error "ABAS-CLI-CONTRACT-POSITIONAL"
            (match operation with
             | Compile -> "compile-contract accepts exactly one source FILE.abas"
             | Check -> "contract check accepts exactly one source FILE.abas"
             | Eval -> "contract eval accepts exactly one source FILE.abas"
             | Cost -> "contract cost accepts exactly one source FILE.abas"
             | Format -> "contract format accepts exactly one source FILE.abas"
             | Explain -> "contract explain accepts exactly one source FILE.abas")
        else loop (Some value) validator beneficiary deadline minimum custodian signer_a signer_b
          signer_c output emit_flat tx_signers tx_validity_lower tx_outputs rest
  in
  loop None None None None None None None None None None false [] None [] args

let install_contract_files files = Install.install files

let output_path request =
  match request.contract_output with
  | Some path -> path
  | None -> invalid_arg "contract compile requires an output path"

type compiled_request =
  | Legacy_compiled of F.compiled
  | Authorize_compiled of F3.compiled
  | Vesting_compiled of F1.compiled

let compile_request ?requested_optimization request source =
  match request.policy with
  (* L35: unreachable through [prepare_request] (source-named validators
     are prepared separately). The old arm escaped as an invalid_arg; it is
     now the same typed error channel every other arm uses. *)
  | Source_validator _ | Pending_catalog _ ->
      Error
        { Syntax.code = "ABAS-E2101";
          message = "source-named validators are prepared separately";
          span =
            { start =
                { filename = request.contract_source; line = 1; column = 1 };
              stop =
                { filename = request.contract_source; line = 1; column = 1 } };
        }
  | Claim_policy { beneficiary; deadline; minimum } ->
      Result.map (fun value -> Legacy_compiled value)
        (F.compile_claim_source_with ~requested_optimization ~filename:request.contract_source ~source
           ~beneficiary ~deadline ~minimum)
  | Cancel_policy { custodian } ->
      Result.map (fun value -> Legacy_compiled value)
        (F.compile_cancel_source_with ~requested_optimization ~filename:request.contract_source ~source ~custodian)
  | Authorize_policy { signer_a; signer_b; signer_c } ->
      Result.map (fun value -> Authorize_compiled value)
        (F3.compile_source_with ~requested_optimization ~filename:request.contract_source ~source
           ~signer_a ~signer_b ~signer_c)
  | Vesting_policy { beneficiary; deadline } ->
      Result.map (fun value -> Vesting_compiled value)
        (F1.compile_source_with ~requested_optimization ~filename:request.contract_source ~source
           ~beneficiary ~deadline)

let rec strip_expr (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> strip_expr inner
  | _ -> expression

let binding_key (binding : Core.binding) =
  String.lowercase_ascii binding.declared_name

let stated_signer_keyhashes (validator : Core.validator) =
  let rec walk constants = function
    | [] -> []
    | stmt :: rest -> (
        match stmt.Core.node with
        | Core.Bind (binding, value) when binding.kind = Core.Const ->
            walk ((binding, value) :: constants) rest
        | Core.Require expr ->
            let add_signer signer =
              let signer = strip_expr signer in
              match signer.Core.node with
              | Core.Keyhash bytes -> (bytes, signer.span) :: walk constants rest
              | Core.Name binding -> (
                  match
                    List.find_opt
                      (fun (candidate, _) ->
                        String.equal (binding_key candidate) (binding_key binding))
                      constants
                  with
                  | Some (_, value) -> (
                      match (strip_expr value).Core.node with
                      | Core.Keyhash bytes ->
                          (bytes, value.span) :: walk constants rest
                      | _ -> walk constants rest)
                  | None -> walk constants rest)
              | _ -> walk constants rest
            in
            (match (strip_expr expr).Core.node with
             | Core.Transaction_signed_by { signer } -> add_signer signer
             | Core.Signer_present { signer; _ } -> add_signer signer
             | _ -> walk constants rest)
        | _ -> walk constants rest)
  in
  walk [] validator.body

let missing_validator_message name found =
  match found with
  | [] ->
      Printf.sprintf "[ABAS-CLI-CONTRACT-VALIDATOR] source has no %s validator"
        name
  | names ->
      Printf.sprintf
        "[ABAS-CLI-CONTRACT-VALIDATOR] source has no %s validator (found %s)"
        name (String.concat ", " names)

(* Lane 99 r32 B4: every [ABAS-CLI-CONTRACT-POLICY] refusal carries the
   validator's file:line:col (review r31 N2). *)
let policy_refusal (validator : Core.validator) message =
  let at = validator.Core.span.Syntax.start in
  Printf.sprintf "%s:%d:%d: [ABAS-CLI-CONTRACT-POLICY] %s" at.Syntax.filename
    at.Syntax.line at.Syntax.column message

(* Lane 99 r32 B4: the source-agreement refusal is located like every
   other [ABAS-CLI-CONTRACT-POLICY] refusal (review r31 N2). *)
let agree_beneficiary beneficiary (validator : Core.validator) =
  match beneficiary, stated_signer_keyhashes validator with
  | Some cli, (src, _) :: _ when not (Bytes.equal cli src) ->
      Error
        (policy_refusal validator
           "--beneficiary-hex does not match the source CONST/literal signer")
  | _ -> Ok ()

let compile_output_file request =
  match request.contract_output with
  | Some path -> path
  | None -> request.contract_source ^ ".uplc"

let selected_validator name (contract : Core.contract) =
  let key value = String.lowercase_ascii value in
  List.find_opt
    (fun (validator : Core.validator) ->
      key validator.name = key name)
    contract.validators

let size_string value = string_of_int (String.length value)

let hex_encode value =
  let digits = "0123456789abcdef" in
  let result = Bytes.create (2 * String.length value) in
  String.iteri
    (fun index c ->
      let code = Char.code c in
      Bytes.set result (2 * index) digits.[code lsr 4];
      Bytes.set result ((2 * index) + 1) digits.[code land 0xf])
    value;
  Bytes.to_string result

let published_map check_policy map =
  Cabol_common.Check_policy.annotate_json map check_policy

let write_authorize_request ?(check_policy = Cabol_common.Check_policy.all_on)
    request (artifacts : F3.output_artifacts) =
  let output = output_path request in
  let stem = Filename.chop_suffix output ".uplc" in
  let files =
    [ { Install.path = output;
        contents = Bytes.of_string artifacts.F3.pretty_uplc };
      { Install.path = stem ^ ".compact.uplc";
        contents = Bytes.of_string artifacts.F3.compact_uplc };
      { Install.path = output ^ ".map";
        contents = Bytes.of_string (published_map check_policy artifacts.F3.source_map) } ]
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

let write_request ?(check_policy = Cabol_common.Check_policy.all_on) request
    artifacts =
  let output = output_path request in
  let stem = Filename.chop_suffix output ".uplc" in
  let files =
    [ { Install.path = output;
        contents = Bytes.of_string artifacts.F.pretty_uplc };
      { Install.path = stem ^ ".compact.uplc";
        contents = Bytes.of_string artifacts.F.compact_uplc };
      { Install.path = output ^ ".map";
        contents = Bytes.of_string (published_map check_policy artifacts.F.source_map) } ]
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

let write_vesting_request ?(check_policy = Cabol_common.Check_policy.all_on)
    request (artifacts : F1.output_artifacts) =
  let output = output_path request in
  let stem = Filename.chop_suffix output ".uplc" in
  let files =
    [ { Install.path = output;
        contents = Bytes.of_string artifacts.F1.pretty_uplc };
      { Install.path = stem ^ ".compact.uplc";
        contents = Bytes.of_string artifacts.F1.compact_uplc };
      { Install.path = output ^ ".map";
        contents = Bytes.of_string (published_map check_policy artifacts.F1.source_map) } ]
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
  let output = output_path request in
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
    artifacts.F.build_fingerprint artifacts.F.policy_identity output

let summary_authorize request (artifacts : F3.output_artifacts) =
  let output = output_path request in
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
    artifacts.F3.build_fingerprint artifacts.F3.policy_identity output

let summary_vesting request (artifacts : F1.output_artifacts) =
  let output = output_path request in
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
    artifacts.F1.build_fingerprint artifacts.F1.policy_identity output

type prepared_request =
  | Prepared_legacy of contract_request * F.compiled * F.output_artifacts
  | Prepared_authorize of contract_request * F3.compiled * F3.output_artifacts
  | Prepared_vesting of contract_request * F1.compiled * F1.output_artifacts
  | Prepared_source of contract_request * string * Arts.t * string

(** Lane 50 (A1): [--validator Claim] selects the FC05 factory overlay, but a
    source whose only validator is Claim can never satisfy the Claim-then-
    Cancel envelope. Those files take the FC01 Vesting overlay instead, whose
    true requirements are [--beneficiary-hex] and [--deadline] (TxSigners
    binds from the script context). The frozen [FamilyVaultClaim]
    single-Claim envelope keeps the factory route. *)
let single_nonfrozen_claim filename source =
  match Canonical.check_source ~skip_single_validator_rule:true ~filename source with
  | Error _ -> false
  | Ok contract -> (
      match contract.Core.validators with
      | [ only ]
        when String.equal (String.lowercase_ascii only.Core.name) "claim"
             && not
                  (String.equal (String.lowercase_ascii contract.Core.name)
                     "familyvaultclaim") ->
          true
      | _ -> false)

let vesting_redirect_message ~filename =
  (* Lane 50 (r2 R2): the hinted -o names [Vesting.uplc] in the working
     directory, never a repo-relative artifact path. *)
  Printf.sprintf
    "[ABAS-CLI-CONTRACT-VALIDATOR] source validator 'Claim' is a \
     single-validator file, not the FC05 factory envelope (Claim then \
     Cancel); compile it with: adabasic contract compile --validator Vesting \
     %s -o %s --beneficiary-hex <56-hex> --deadline <n> \
     (TxSigners binds from the script context)"
    (Filename.quote filename)
    (Filename.quote "Vesting.uplc")

let resolve_pending_catalog request (validator_name, missing_flag) source =
  match Canonical.check_source ~skip_single_validator_rule:true ~filename:request.contract_source source with
  | Error error -> Error (Syntax.error_to_string error)
  | Ok contract -> (
      match selected_validator validator_name contract with
      | None ->
          Error
            (missing_validator_message validator_name
               (List.map
                  (fun (validator : Core.validator) -> validator.name)
                  contract.validators))
      | Some _
        when String.equal (String.lowercase_ascii validator_name) "claim"
             && single_nonfrozen_claim request.contract_source source ->
          Error (vesting_redirect_message ~filename:request.contract_source)
      | Some _ ->
          cli_error "ABAS-CLI-CONTRACT-MISSING"
            (missing_flag ^ " is required"))

(** Lane 99 r27 N1: contract routes surface language warnings (ABAS-W
    codes) on success — today exactly the R1/R2 always-accept warning
    [ABAS-W2406] — exactly as [compile] and [check] do. Backend
    structural notes stay silent here; a Warning never changes the exit
    status. *)
let print_contract_warnings (diags : Diagnostic.t list) =
  List.iter
    (fun (d : Diagnostic.t) ->
      if d.Diagnostic.severity = Diagnostic.Warning
         && String.length d.Diagnostic.code >= 6
         && String.sub d.Diagnostic.code 0 6 = "ABAS-W"
      then prerr_endline (Diagnostic.to_string d))
    diags

(* Lane 99 r31 C2: bind Source_validator policy flags to a factory
   (no-CONTEXT) validator's declared PARAMETERs as Plutus Data — the
   originals' applyCode encoding. Hex flags bind PaymentKeyHash
   parameters, [--deadline] binds PosixTime, [--minimum] binds Integer
   or Lovelace, all in declaration order with the flag priority
   beneficiary, custodian, signer_a, signer_b, signer_c. Returns [None]
   when no flags are given (the template path, unchanged) and
   [Some values] on full declaration-order coverage. Anything else is a
   located refusal — a flag that binds no PARAMETER, an unbound
   PARAMETER, or a type no flag covers — so no flag is silently ignored.
   Lane 99 r32 B4: CONTEXT validators and validators with no PARAMETER
   never reach this mapping either — a given flag there is a located
   refusal, never a silent template (ADDENDUM 12(1): a silently ignored
   input compiles something wrong). Every refusal below carries the
   validator's file:line:col (review r31 N2). *)
let source_validator_params (named : source_validator_policy)
    (validator : Core.validator) :
    ((string * Cabol_uplc.Uplc_ast.data) list option, string) result =
  let hex_flags =
    [ ("--beneficiary-hex", named.beneficiary);
      ("--custodian-hex", named.custodian);
      ("--signer-a-hex", named.signer_a);
      ("--signer-b-hex", named.signer_b);
      ("--signer-c-hex", named.signer_c) ]
  in
  let given =
    List.filter_map
      (fun (flag, is_given) -> if is_given then Some flag else None)
      ([ ("--deadline", named.deadline <> None);
         ("--minimum", named.minimum <> None) ]
      @ List.map (fun (flag, value) -> (flag, value <> None)) hex_flags)
  in
  (* CONTEXT and PARAMETER are mutually exclusive on the surface, so a
     CONTEXT validator always has no PARAMETERs: the CONTEXT refusal is
     checked first so it names the real reason. *)
  if given = [] then Ok None
  else if validator.Core.context <> None then
    Error
      (policy_refusal validator
         (Printf.sprintf
            "CONTEXT validator %s takes no contract policy flags (%s); the \
             policy it checks is written in the source"
            validator.Core.name (String.concat ", " given)))
  else if validator.Core.parameters = [] then
    (* Lane 99 r32 B8 (gen1 contract): a key-hex flag that agrees with a
       stated source signer (source CONST or key literal) is redundant but
       consistent — the template already bakes that key, so the flag takes
       effect trivially. Anything else binds nothing: located refusal. *)
    let stated =
      List.map fst (stated_signer_keyhashes validator)
    in
    let hex_unmatched =
      List.filter_map
        (fun (flag, value) ->
          match value with
          | None -> None
          | Some bytes ->
              if List.exists (Bytes.equal bytes) stated then None
              else Some flag)
        hex_flags
    in
    let other_given =
      List.filter_map
        (fun (flag, is_given) -> if is_given then Some flag else None)
        [ ("--deadline", named.deadline <> None);
          ("--minimum", named.minimum <> None) ]
    in
    (match hex_unmatched @ other_given with
    | [] -> Ok None
    | unmatched ->
        Error
          (policy_refusal validator
             (Printf.sprintf
                "%s binds no PARAMETER of validator %s, which declares \
                 none; pass no policy flags for the template"
                (String.concat ", " unmatched) validator.Core.name)))
  else
    let take_hex used =
      List.find_opt
        (fun (flag, _) -> not (List.mem flag used))
        (List.filter_map
           (fun (flag, value) ->
             match value with None -> None | Some bytes -> Some (flag, bytes))
           hex_flags)
    in
    let rec bind used acc = function
      | [] -> Ok (List.rev acc, used)
      | (binding : Core.binding) :: rest -> (
          match binding.Core.typ with
          | Core.PaymentKeyHash -> (
              match take_hex used with
              | None ->
                  Error
                    (policy_refusal validator
                       (Printf.sprintf
                          "validator %s declares PARAMETER %s AS \
                           PaymentKeyHash but no key-hex policy flag \
                           (--beneficiary-hex, --custodian-hex, \
                           --signer-a/b/c-hex) is left to bind it"
                          validator.Core.name binding.Core.declared_name))
              | Some (flag, bytes) ->
                  bind (flag :: used)
                    ((binding.Core.declared_name, Cabol_uplc.Uplc_ast.B bytes)
                    :: acc)
                    rest)
          | Core.PosixTime -> (
              match named.deadline with
              | None ->
                  Error
                    (policy_refusal validator
                       (Printf.sprintf
                          "validator %s declares PARAMETER %s AS PosixTime \
                           but --deadline is not given"
                          validator.Core.name binding.Core.declared_name))
              | Some _ when List.mem "--deadline" used ->
                  Error
                    (policy_refusal validator
                       (Printf.sprintf
                          "--deadline is already bound and cannot also bind \
                           PARAMETER %s of validator %s"
                          binding.Core.declared_name validator.Core.name))
              | Some z ->
                  bind ("--deadline" :: used)
                    ((binding.Core.declared_name, Cabol_uplc.Uplc_ast.I z)
                    :: acc)
                    rest)
          | Core.Integer | Core.Lovelace -> (
              match named.minimum with
              | None ->
                  Error
                    (policy_refusal validator
                       (Printf.sprintf
                          "validator %s declares PARAMETER %s AS %s but \
                           --minimum is not given"
                          validator.Core.name binding.Core.declared_name
                          (if binding.Core.typ = Core.Integer then "Integer"
                           else "Lovelace")))
              | Some _ when List.mem "--minimum" used ->
                  Error
                    (policy_refusal validator
                       (Printf.sprintf
                          "--minimum is already bound and cannot also bind \
                           PARAMETER %s of validator %s"
                          binding.Core.declared_name validator.Core.name))
              | Some z ->
                  bind ("--minimum" :: used)
                    ((binding.Core.declared_name, Cabol_uplc.Uplc_ast.I z)
                    :: acc)
                    rest)
          | _ ->
              Error
                (policy_refusal validator
                   (Printf.sprintf
                      "validator %s declares PARAMETER %s of a type no \
                       contract policy flag binds; pass no flags for the \
                       template"
                      validator.Core.name binding.Core.declared_name)))
    in
    match bind [] [] validator.Core.parameters with
    | Error _ as failure -> failure
    | Ok (values, used) -> (
        match List.find_opt (fun flag -> not (List.mem flag used)) given with
        | Some flag ->
            Error
              (policy_refusal validator
                 (Printf.sprintf "%s binds no PARAMETER of validator %s" flag
                    validator.Core.name))
        | None -> Ok (Some values))

let prepare_source_validator ?requested_optimization request named source =
  match Canonical.check_source ~skip_single_validator_rule:true ~filename:request.contract_source source with
  | Error error -> Error (Syntax.error_to_string error)
  | Ok contract -> (
      match selected_validator named.validator_name contract with
      | None ->
          Error
            (missing_validator_message named.validator_name
               (List.map
                  (fun (validator : Core.validator) -> validator.name)
                  contract.validators))
      | Some selected -> (
          let artifacts_of (outcome : Cabol_backend.Compile.compile_outcome) =
            match outcome.artifacts with
            | Some artifacts
              when not (Diagnostic.has_error outcome.diagnostics) ->
                print_contract_warnings outcome.diagnostics;
                Ok
                  (Prepared_source
                     (request, selected.name, artifacts, source))
            | _ ->
                Error
                  (let text =
                     String.concat "\n"
                       (List.map Diagnostic.to_string outcome.diagnostics)
                   in
                   if text = "" then
                     "adabasic compile-contract: source validator did not \
                      compile"
                   else text)
          in
          match agree_beneficiary named.beneficiary selected with
          | Error message -> Error message
          | Ok () -> (
              match source_validator_params named selected with
              | Error message -> Error message
              | Ok None ->
                  artifacts_of
                    (Canonical.compile_source_for_output_with
                       ?requested_optimization
                       ~output_file:(compile_output_file request)
                       ~filename:request.contract_source source)
              | Ok (Some applied) -> (
                  match
                    Canonical.compile_contract_parameterized
                      ?requested_optimization
                      ~output_file:(compile_output_file request)
                      ~filename:request.contract_source source contract
                      selected applied
                  with
                  | Error message -> Error message
                  | Ok outcome -> artifacts_of outcome))))

let prepare_request ?requested_optimization request source =
  match request.policy with
  | Pending_catalog pending -> resolve_pending_catalog request pending source
  | Source_validator named -> prepare_source_validator ?requested_optimization request named source
  | Claim_policy _ | Cancel_policy _ | Authorize_policy _ | Vesting_policy _ ->
      (match request.policy with
       | Claim_policy _
         when single_nonfrozen_claim request.contract_source source ->
           (* Lane 50 (A1): complete factory flags on a single-Claim file
              can never satisfy the FC05 envelope — redirect before the
              factory runs so the misfire never surfaces. *)
           Error (vesting_redirect_message ~filename:request.contract_source)
       | _ -> (
           match compile_request ?requested_optimization request source with
       | Error error ->
           Error
             (match request.policy with
              | Authorize_policy _ -> F3.error_to_string error
              | Vesting_policy _ -> F1.error_to_string error
              | Claim_policy _ | Cancel_policy _ -> F.error_to_string error
              | Source_validator _ | Pending_catalog _ ->
                  "source-named validators are prepared separately")
       | Ok (Authorize_compiled compiled) ->
           Result.map_error
             (fun message -> Printf.sprintf "[ABAS-CLI-CONTRACT-PLUC] %s" message)
             (Result.map
                (fun artifacts -> Prepared_authorize (request, compiled, artifacts))
                (F3.output_artifacts ~emit_flat:request.emit_flat compiled))
       | Ok (Vesting_compiled compiled) ->
           Result.map_error
             (fun message -> Printf.sprintf "[ABAS-CLI-CONTRACT-PLUC] %s" message)
             (Result.map
                (fun artifacts -> Prepared_vesting (request, compiled, artifacts))
                (F1.output_artifacts ~emit_flat:request.emit_flat compiled))
       | Ok (Legacy_compiled compiled) ->
           Result.map_error
             (fun message -> Printf.sprintf "[ABAS-CLI-CONTRACT-PLUC] %s" message)
             (Result.map
                (fun artifacts -> Prepared_legacy (request, compiled, artifacts))
                (F.output_artifacts ~emit_flat:request.emit_flat compiled))))

let check_summary ~validator ~fingerprint ~policy_identity ~source_filename
    ~source_content ~map_size =
  Printf.printf
    "validator=%s build_fingerprint=%s policy_identity=%s source_filename_hex=%s source_content=%d map=%d result=Checked\n"
    validator fingerprint policy_identity (hex_encode source_filename)
    (String.length source_content) map_size

let check_prepared = function
  | Prepared_legacy (_, compiled, artifacts) ->
      let evidence = F.artifact_evidence compiled in
      check_summary ~validator:artifacts.F.validator_name
        ~fingerprint:artifacts.F.build_fingerprint
        ~policy_identity:artifacts.F.policy_identity
        ~source_filename:evidence.F.source_filename
        ~source_content:evidence.F.source_content
        ~map_size:(String.length artifacts.F.source_map);
      0
  | Prepared_authorize (_, compiled, artifacts) ->
      let evidence = F3.artifact_evidence compiled in
      check_summary ~validator:artifacts.F3.validator_name
        ~fingerprint:artifacts.F3.build_fingerprint
        ~policy_identity:artifacts.F3.policy_identity
        ~source_filename:evidence.F3.source_filename
        ~source_content:evidence.F3.source_content
        ~map_size:(String.length artifacts.F3.source_map);
      0
  | Prepared_vesting (_, compiled, artifacts) ->
      let evidence = F1.artifact_evidence compiled in
      check_summary ~validator:artifacts.F1.validator_name
        ~fingerprint:artifacts.F1.build_fingerprint
        ~policy_identity:artifacts.F1.policy_identity
        ~source_filename:evidence.F1.source_filename
        ~source_content:evidence.F1.source_content
        ~map_size:(String.length artifacts.F1.source_map);
      0
  | Prepared_source (request, validator, artifacts, source) ->
      let map_size =
        match artifacts.Arts.source_map_v3 with
        | Some text -> String.length text
        | None -> 0
      in
      check_summary ~validator ~fingerprint:artifacts.Arts.build_fingerprint
        ~policy_identity:"source" ~source_filename:request.contract_source
        ~source_content:source ~map_size;
      0

let explain_metadata ~validator ~purpose ~residual_mode ~fingerprint
    ~policy_identity ~source_filename ~source_content =
  Printf.printf
    "validator=%s purpose=%s residual_mode=%s build_fingerprint=%s policy_identity=%s source_filename_hex=%s source_content=%d source_content_digest=%s result=Explained\n"
    validator purpose residual_mode fingerprint policy_identity
    (hex_encode source_filename) (String.length source_content)
    (Digest.to_hex (Digest.string source_content))

let explain_checked contract ~validator ~purpose ~residual_mode ~fingerprint
    ~policy_identity ~source_filename ~source_content =
  match selected_validator validator contract with
  | Some selected ->
      explain_metadata ~validator ~purpose ~residual_mode ~fingerprint
        ~policy_identity ~source_filename ~source_content;
      print_string (Basic_core_explain.render_validator selected);
      0
  | None ->
      prerr_endline
        (Printf.sprintf
           "[ABAS-CLI-CONTRACT-EXPLAIN] retained validator %S is absent from checked Core"
           validator);
      1

let explain_prepared contract = function
  | Prepared_legacy (_, compiled, artifacts) ->
      let evidence = F.artifact_evidence compiled in
      explain_checked contract ~validator:artifacts.F.validator_name
        ~purpose:evidence.F.purpose ~residual_mode:evidence.F.residual_mode
        ~fingerprint:artifacts.F.build_fingerprint
        ~policy_identity:artifacts.F.policy_identity
        ~source_filename:evidence.F.source_filename
        ~source_content:evidence.F.source_content
  | Prepared_authorize (_, compiled, artifacts) ->
      let evidence = F3.artifact_evidence compiled in
      explain_checked contract ~validator:artifacts.F3.validator_name
        ~purpose:evidence.F3.purpose ~residual_mode:evidence.F3.residual_mode
        ~fingerprint:artifacts.F3.build_fingerprint
        ~policy_identity:artifacts.F3.policy_identity
        ~source_filename:evidence.F3.source_filename
        ~source_content:evidence.F3.source_content
  | Prepared_vesting (_, compiled, artifacts) ->
      let evidence = F1.artifact_evidence compiled in
      explain_checked contract ~validator:artifacts.F1.validator_name
        ~purpose:evidence.F1.purpose ~residual_mode:evidence.F1.residual_mode
        ~fingerprint:artifacts.F1.build_fingerprint
        ~policy_identity:artifacts.F1.policy_identity
        ~source_filename:evidence.F1.source_filename
        ~source_content:evidence.F1.source_content
  | Prepared_source (request, validator, artifacts, source) ->
      let residual_mode =
        Arts.string_of_residual_mode
          (Option.value ~default:Arts.Residual artifacts.Arts.residual_mode)
      in
      (* Lane 99 r27 N1: never report a purpose the script does not
         declare — the old hard-coded "Spending" lied on purpose-free
         (R1) and purpose-agnostic (R2) validators. *)
      let purpose =
        match selected_validator validator contract with
        | Some selected -> (
            match selected.Core.purpose with
            | None -> "NONE"
            | Some declared -> Basic_core.purpose_name declared)
        | None -> "UNKNOWN"
      in
      explain_checked contract ~validator ~purpose ~residual_mode
        ~fingerprint:artifacts.Arts.build_fingerprint
        ~policy_identity:"source" ~source_filename:request.contract_source
        ~source_content:source

let run_format args =
  match parse_format_args args with
  | Error message -> prerr_endline message; 1
  | Ok path ->
      (match read_binary path with
       | Error message -> prerr_endline message; 1
       | Ok source ->
           (match Syntax_parser.parse ~filename:path source with
            | Error error ->
                prerr_endline (Syntax_parser.error_to_string error);
                1
            | Ok program ->
                (match program.Syntax_ast.envelope.Syntax_ast.kind,
                       program.Syntax_ast.target,
                       program.Syntax_ast.validators with
                 | Syntax_ast.Contract, Some _, _ :: _ ->
                     let formatted = Syntax_format.format program in
                     print_string formatted;
                     if formatted = ""
                        || formatted.[String.length formatted - 1] <> '\n' then
                       print_newline ();
                     0
                 | _ ->
                     prerr_endline
                       ("[ABAS-CLI-LEGACY-RETIRE] adabasic contract format requires "
                        ^ "canonical CONTRACT input; legacy PROGRAM is archived under "
                        ^ "examples/adabasic/legacy/");
                     1)))

let run_explain ?requested_optimization args =
  match parse_args Explain args with
  | Error message -> prerr_endline message; 1
  | Ok request ->
      (match read_binary request.contract_source with
       | Error message -> prerr_endline message; 1
       | Ok source ->
           (match Syntax_parser.parse ~filename:request.contract_source source with
            | Error error ->
                prerr_endline (Syntax_parser.error_to_string error);
                1
            | Ok program ->
                (* Lane 96: the contract route elaborates factory-owned
                   bodies through the enrolled route — like the factories
                   and [prepare_request], explain checks with the
                   single-validator refusal skipped and lets the envelope
                   decide. A bare check here would refuse every
                   parameterized no-CONTEXT body the contract route owns. *)
                (match Basic_check.check ~skip_single_validator_rule:true program with
                 | Error error ->
                     prerr_endline (Syntax.error_to_string error);
                     1
                 | Ok contract ->
                     (match prepare_request ?requested_optimization request source with
                      | Error message -> prerr_endline message; 1
                      | Ok prepared -> explain_prepared contract prepared))))

let live_context_data request =
  let live = request.live_context in
  let signatories = List.map Bytes.to_string live.tx_signers in
  let validity_lower =
    match live.tx_validity_lower with Some value -> Z.to_int value | None -> 0
  in
  let output_addrs =
    match live.tx_outputs with [] -> None | values -> Some values
  in
  (* When explicit outputs are present, the checked FC05 residual projects
     their Lovelace values directly.  The fixture fee field is semantically
     unused on that path, so keep it at a safe constant instead of summing up
     to eight host [int] amounts and risking wraparound. *)
  let lovelace_have = 0
  in
  let spending =
    Cabol_kernel.Sc_fixture.Spending
      { tx_id = "adabasic-contract-eval"; out_index = 0; redeemer_int = 0;
        deadline_posix_ms = 0; lovelace_have;
        lovelace_need = 0; datum_beneficiary = "" }
  in
  Cabol_kernel.Sc_fixture.to_script_context_data ?output_addrs ~signatories
    ~validity_lower spending

type runtime = Accept | Reject of string | Unsupported of string

let classify evaluation =
  match evaluation with
  | Ok (Cabol_backend.Eval_reference.Success
         (Cabol_backend.Eval_reference.VConst Cabol_uplc.Uplc_ast.Unit)) -> Accept
  | Ok (Cabol_backend.Eval_reference.Failure message) -> Reject message
  | Ok (Cabol_backend.Eval_reference.Unsupported message) -> Unsupported message
  | Ok (Cabol_backend.Eval_reference.Success _) ->
      Unsupported "reference evaluator returned non-unit success"
  | Error error -> Unsupported error

let eval_summary ~validator ~fingerprint ~policy_identity ~source_filename
    ~source_content ~map_size runtime =
  let label, detail, status =
    match runtime with
    | Accept -> "Accept", "", 0
    | Reject message -> "Reject", message, 2
    | Unsupported message -> "Unsupported", message, 3
  in
  Printf.printf
    "validator=%s build_fingerprint=%s policy_identity=%s source_filename_hex=%s source_content=%d map=%d runtime=%s"
    validator fingerprint policy_identity (hex_encode source_filename)
    (String.length source_content) map_size label;
  if detail <> "" then Printf.printf " detail=%S" detail;
  print_newline ();
  status

let eval_prepared = function
  | Prepared_legacy (request, compiled, artifacts) ->
      let evidence = F.artifact_evidence compiled in
      let runtime =
        classify
          (match F.evaluate_data compiled (live_context_data request) with
           | Ok value -> Ok value
           | Error error -> Error (F.error_to_string error))
      in
      eval_summary ~validator:artifacts.F.validator_name
        ~fingerprint:artifacts.F.build_fingerprint
        ~policy_identity:artifacts.F.policy_identity
        ~source_filename:evidence.F.source_filename
        ~source_content:evidence.F.source_content
        ~map_size:(String.length artifacts.F.source_map) runtime
  | Prepared_authorize (request, compiled, artifacts) ->
      let evidence = F3.artifact_evidence compiled in
      let runtime =
        classify
          (match F3.evaluate_data compiled (live_context_data request) with
           | Ok value -> Ok value
           | Error error -> Error (F3.error_to_string error))
      in
      eval_summary ~validator:artifacts.F3.validator_name
        ~fingerprint:artifacts.F3.build_fingerprint
        ~policy_identity:artifacts.F3.policy_identity
        ~source_filename:evidence.F3.source_filename
        ~source_content:evidence.F3.source_content
        ~map_size:(String.length artifacts.F3.source_map) runtime
  | Prepared_vesting (request, compiled, artifacts) ->
      let evidence = F1.artifact_evidence compiled in
      let runtime =
        classify
          (match F1.evaluate_data compiled (live_context_data request) with
           | Ok value -> Ok value
           | Error error -> Error (F1.error_to_string error))
      in
      eval_summary ~validator:artifacts.F1.validator_name
        ~fingerprint:artifacts.F1.build_fingerprint
        ~policy_identity:artifacts.F1.policy_identity
        ~source_filename:evidence.F1.source_filename
        ~source_content:evidence.F1.source_content
        ~map_size:(String.length artifacts.F1.source_map) runtime
  | Prepared_source (request, validator, artifacts, source) ->
      let map_size =
        match artifacts.Arts.source_map_v3 with
        | Some text -> String.length text
        | None -> 0
      in
      let runtime =
        classify
          (Ok
             (Eval_reference.evaluate_validator_with_data artifacts
                (live_context_data request)))
      in
      eval_summary ~validator ~fingerprint:artifacts.Arts.build_fingerprint
        ~policy_identity:"source" ~source_filename:request.contract_source
        ~source_content:source ~map_size runtime

let availability_f5 = function
  | F.Available value -> "available:" ^ string_of_int value
  | F.Unavailable _ -> "unavailable"

let availability_f3 = function
  | F3.Available value -> "available:" ^ string_of_int value
  | F3.Unavailable _ -> "unavailable"

let availability_f1 = function
  | F1.Available value -> "available:" ^ string_of_int value
  | F1.Unavailable _ -> "unavailable"

let required_cost_size label = function
  | F.Available value -> Ok (string_of_int value)
  | F.Unavailable reason ->
      Error
        (Printf.sprintf
           "[ABAS-CLI-CONTRACT-COST] required artifact %s unavailable: reason=%S"
           label reason)

let required_cost_size_f3 label = function
  | F3.Available value -> Ok (string_of_int value)
  | F3.Unavailable reason ->
      Error
        (Printf.sprintf
           "[ABAS-CLI-CONTRACT-COST] required artifact %s unavailable: reason=%S"
           label reason)

let required_cost_size_f1 label = function
  | F1.Available value -> Ok (string_of_int value)
  | F1.Unavailable reason ->
      Error
        (Printf.sprintf
           "[ABAS-CLI-CONTRACT-COST] required artifact %s unavailable: reason=%S"
           label reason)

let render_cost_summary ~validator ~fingerprint ~policy_identity ~source_filename
    ~source_content ~residual_mode ~runtime ~runtime_detail ~pretty ~compact ~map
    ~flat ~double ~cost_status ~cost_cpu ~cost_memory ~cost_reason =
  Printf.printf
    "validator=%s build_fingerprint=%s policy_identity=%s source_filename_hex=%s source_content=%d source_content_bytes=%d source_content_digest=%s residual_mode=%s runtime=%s runtime_detail_hex=%s pretty=%d compact=%s map=%s flat=%s double=%s cost_status=%s cost_cpu=%s cost_memory=%s cost_reason_hex=%s\n"
    validator fingerprint policy_identity (hex_encode source_filename)
    (String.length source_content) (String.length source_content)
    (Digest.to_hex (Digest.string source_content))
    residual_mode runtime (hex_encode runtime_detail) pretty compact map flat double
    cost_status cost_cpu cost_memory (hex_encode cost_reason)

let cost_f5 = function
  | F.Unit_success -> "Accept", ""
  | F.Real_failure message -> "Reject", message
  | F.Unsupported message -> "Unsupported", message

let cost_f3 = function
  | F3.Unit_success -> "Accept", ""
  | F3.Real_failure message -> "Reject", message
  | F3.Unsupported message -> "Unsupported", message

let cost_f1 = function
  | F1.Unit_success -> "Accept", ""
  | F1.Real_failure message -> "Reject", message
  | F1.Unsupported message -> "Unsupported", message

let execution_f5 = function
  | F.Measured { cpu; memory } -> "Measured", string_of_int cpu, string_of_int memory, ""
  | F.Cost_unavailable reason -> "Uncosted", "unavailable", "unavailable", reason

let execution_f3 = function
  | F3.Measured { cpu; memory } -> "Measured", string_of_int cpu, string_of_int memory, ""
  | F3.Cost_unavailable reason -> "Uncosted", "unavailable", "unavailable", reason

let execution_f1 = function
  | F1.Measured { cpu; memory } -> "Measured", string_of_int cpu, string_of_int memory, ""
  | F1.Cost_unavailable reason -> "Uncosted", "unavailable", "unavailable", reason

let cost_prepared = function
  | Prepared_legacy (request, compiled, _) ->
      (match F.measure_data compiled (live_context_data request) with
       | Error error -> prerr_endline (F.error_to_string error); 1
       | Ok measurement ->
           let evidence = measurement.F.evidence in
           let runtime, runtime_detail = cost_f5 measurement.F.runtime_verdict in
           let cost_status, cost_cpu, cost_memory, cost_reason =
             execution_f5 measurement.F.execution_cost
           in
           let sizes = measurement.F.sizes in
           (match required_cost_size "compact" sizes.F.compact_uplc_bytes,
                  required_cost_size "map" sizes.F.source_map_bytes with
            | Ok compact, Ok map ->
                render_cost_summary ~validator:evidence.F.validator_name
                  ~fingerprint:evidence.F.fingerprint
                  ~policy_identity:evidence.F.policy_identity
                  ~source_filename:evidence.F.source_filename
                  ~source_content:evidence.F.source_content
                  ~residual_mode:evidence.F.residual_mode ~runtime ~runtime_detail
                  ~pretty:sizes.F.pretty_uplc_bytes ~compact ~map
                  ~flat:(availability_f5 sizes.F.flat_uplc_bytes)
                  ~double:(availability_f5 sizes.F.double_cbor_bytes)
                  ~cost_status ~cost_cpu ~cost_memory ~cost_reason;
                0
            | Error message, _ | _, Error message ->
                prerr_endline message;
                1))
  | Prepared_authorize (request, compiled, _) ->
      (match F3.measure_data compiled (live_context_data request) with
       | Error error -> prerr_endline (F3.error_to_string error); 1
       | Ok measurement ->
           let evidence = measurement.F3.evidence in
           let runtime, runtime_detail = cost_f3 measurement.F3.runtime_verdict in
           let cost_status, cost_cpu, cost_memory, cost_reason =
             execution_f3 measurement.F3.execution_cost
           in
           let sizes = measurement.F3.sizes in
           (match required_cost_size_f3 "compact" sizes.F3.compact_uplc_bytes,
                  required_cost_size_f3 "map" sizes.F3.source_map_bytes with
            | Ok compact, Ok map ->
                render_cost_summary ~validator:evidence.F3.validator_name
                  ~fingerprint:evidence.F3.fingerprint
                  ~policy_identity:evidence.F3.policy_identity
                  ~source_filename:evidence.F3.source_filename
                  ~source_content:evidence.F3.source_content
                  ~residual_mode:evidence.F3.residual_mode ~runtime ~runtime_detail
                  ~pretty:sizes.F3.pretty_uplc_bytes ~compact ~map
                  ~flat:(availability_f3 sizes.F3.flat_uplc_bytes)
                  ~double:(availability_f3 sizes.F3.double_cbor_bytes)
                  ~cost_status ~cost_cpu ~cost_memory ~cost_reason;
                0
            | Error message, _ | _, Error message ->
                prerr_endline message;
                1))
  | Prepared_vesting (request, compiled, _) ->
      (match F1.measure_data compiled (live_context_data request) with
       | Error error -> prerr_endline (F1.error_to_string error); 1
       | Ok measurement ->
           let evidence = measurement.F1.evidence in
           let runtime, runtime_detail = cost_f1 measurement.F1.runtime_verdict in
           let cost_status, cost_cpu, cost_memory, cost_reason =
             execution_f1 measurement.F1.execution_cost
           in
           let sizes = measurement.F1.sizes in
           (match required_cost_size_f1 "compact" sizes.F1.compact_uplc_bytes,
                  required_cost_size_f1 "map" sizes.F1.source_map_bytes with
            | Ok compact, Ok map ->
                render_cost_summary ~validator:evidence.F1.validator_name
                  ~fingerprint:evidence.F1.fingerprint
                  ~policy_identity:evidence.F1.policy_identity
                  ~source_filename:evidence.F1.source_filename
                  ~source_content:evidence.F1.source_content
                  ~residual_mode:evidence.F1.residual_mode ~runtime ~runtime_detail
                  ~pretty:sizes.F1.pretty_uplc_bytes ~compact ~map
                  ~flat:(availability_f1 sizes.F1.flat_uplc_bytes)
                  ~double:(availability_f1 sizes.F1.double_cbor_bytes)
                  ~cost_status ~cost_cpu ~cost_memory ~cost_reason;
                0
            | Error message, _ | _, Error message ->
                prerr_endline message;
                1))
  | Prepared_source (request, validator, artifacts, source) ->
      let compact =
        match artifacts.Arts.uplc_compact_text with
        | Some text -> text
        | None -> artifacts.Arts.uplc_text
      in
      let map =
        match artifacts.Arts.source_map_v3 with
        | Some text -> text
        | None -> ""
      in
      let residual_mode =
        Arts.string_of_residual_mode
          (Option.value ~default:Arts.Residual artifacts.Arts.residual_mode)
      in
      render_cost_summary ~validator
        ~fingerprint:artifacts.Arts.build_fingerprint ~policy_identity:"source"
        ~source_filename:request.contract_source ~source_content:source
        ~residual_mode ~runtime:"Unchecked" ~runtime_detail:""
        ~pretty:(String.length artifacts.Arts.uplc_text)
        ~compact:(string_of_int (String.length compact))
        ~map:(string_of_int (String.length map)) ~flat:"unavailable"
        ~double:"unavailable" ~cost_status:"Uncosted" ~cost_cpu:"unavailable"
        ~cost_memory:"unavailable" ~cost_reason:"source-named validator";
      0

let write_source_request ?(check_policy = Cabol_common.Check_policy.all_on)
    request (artifacts : Arts.t) =
  if request.emit_flat then
    Error "source-named compile-contract does not emit flat artifacts"
  else
    match artifacts.Arts.source_map_v3 with
    | None ->
        (* L35: the old fallback installed an empty, lying [.map]. A compile
           without a source map is a typed refusal — nothing is written. *)
        Error "compiled artifact carries no source map; nothing written"
    | Some map ->
        let map = published_map check_policy map in
        let output = output_path request in
        let stem = Filename.chop_suffix output ".uplc" in
        let compact =
          match artifacts.Arts.uplc_compact_text with
          | Some text -> text
          | None -> artifacts.Arts.uplc_text
        in
        install_contract_files
          [ { Install.path = output;
              contents = Bytes.of_string artifacts.Arts.uplc_text };
            { Install.path = stem ^ ".compact.uplc";
              contents = Bytes.of_string compact };
            { Install.path = output ^ ".map";
              contents = Bytes.of_string map } ]

let summary_source request validator (artifacts : Arts.t) =
  let output = output_path request in
  let compact =
    match artifacts.Arts.uplc_compact_text with
    | Some text -> text
    | None -> artifacts.Arts.uplc_text
  in
  (* L35: a missing source map is reported as unavailable, never as a
     lying "0 bytes". *)
  let map_size =
    match artifacts.Arts.source_map_v3 with
    | Some text -> size_string text
    | None -> "unavailable"
  in
  Printf.printf
    "validator=%s residual_stamp=%s pretty=%s compact=%s map=%s flat=not-requested double=not-requested build_fingerprint=%s policy_identity=source output=%s\n"
    validator
    (Arts.cli_stamp_of_option artifacts.Arts.residual_mode)
    (size_string artifacts.Arts.uplc_text) (size_string compact)
    map_size artifacts.Arts.build_fingerprint output

(** Lane 83 item 3: the [contract compile]/[compile-contract] gate sees the
    same in-source [PRAGMA SUPPRESS] directives as the positional route, so
    the refusal below can cite a directive position. A file that cannot be
    read or parsed contributes no directives (the later stages report the
    real input error). *)
let gate_directives filename =
  match read_binary filename with
  | Error _ -> None
  | Ok source -> (
      match Syntax_parser.parse ~filename source with
      | Error _ -> None
      | Ok program -> Some program.checks)

(** Lane 83 item 3 (r2 fix for review B4): position lookup for the
    [contract compile]/[compile-contract] gate refusal. The raw CLI
    selection merged with the source file's own directives (exactly the
    merge the positional route uses), keyed to the compilation level like
    the caller-provided policy. Falls back to the caller-provided policy
    when the source contributes nothing. This merged policy is ONLY a
    position source for the located diagnostic — the refusal DECISION and
    message stay on the caller-provided (CLI-only) policy, so the refused
    set equals BASE's exactly (r1 ruling: every program BASE compiled
    still compiles, including source-directive-only suppressions). *)
let gate_policy ~check_cli ~fallback ~requested_optimization request =
  match gate_directives request.contract_source with
  | None -> fallback
  | Some directives ->
      let level =
        Option.value requested_optimization
          ~default:Cabol_common.Optimization_level.default
      in
      Cabol_common.Check_policy.with_d2_for_level level
        (Cabol_common.Check_policy.merge ~cli:check_cli ~source:directives)

(** Lane 83 item 3 (r2 fix for review B4): the gate refusal as a located
    diagnostic in the route's existing [ABAS-CHECK-ROUTE] style.
    [cli_policy] is the caller-provided (CLI-only) policy the refusal was
    decided on; [merged] additionally carries the source directives for
    position lookup. A refused class that is also suppressed by an
    in-source directive is cited at that directive's position; otherwise
    the input file (1:1). The message text, the refused set, and the exit
    status are BASE's unchanged. *)
let gate_diagnostic request cli_policy merged message =
  let primary =
    match
      List.find_opt
        (fun (klass, origin) ->
          (match origin with
          | Cabol_common.Check_policy.Source _ -> true
          | Cabol_common.Check_policy.Command_line -> false)
          && not (Cabol_common.Check_policy.class_on cli_policy klass))
        merged.Cabol_common.Check_policy.suppressed
    with
    | Some (_, Cabol_common.Check_policy.Source { file; line; column }) ->
        {
          Diagnostic.filename = file;
          line_start = line;
          line_end = line;
          col_start = column + 1;
          col_end = column + 1;
        }
    | _ ->
        {
          Diagnostic.filename = request.contract_source;
          line_start = 1;
          line_end = 1;
          col_start = 1;
          col_end = 1;
        }
  in
  Diagnostic.error ~code:"ABAS-LOWER"
    ~message:(Printf.sprintf "[ABAS-CHECK-ROUTE] %s" message)
    ~primary ~origin:Diagnostic.Lowering ~language_id:"adabasic" ()

let run_with ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on)
    ?(check_cli = Cabol_common.Check_policy.empty_cli) ?(operation = Compile)
    args =
  if operation = Compile then
    match parse_args operation args with
    | Error message -> prerr_endline message; 1
    | Ok request -> (
        (* r2 fix for review B4: the refusal decision and message use
           the caller-provided (CLI-only) policy, exactly as BASE did —
           source-directive-only suppressions compile. The merged policy
           only positions the located diagnostic. *)
        let policy =
          gate_policy ~check_cli ~fallback:check_policy ~requested_optimization
            request
        in
        Cabol_common.Check_policy.report check_policy;
        match Cabol_common.Check_policy.refusal ~route:"contract" check_policy with
        | Some message ->
            prerr_endline
              (Diagnostic.to_string
                 (gate_diagnostic request check_policy policy message));
            1
        | None -> (
            match read_binary request.contract_source with
            | Error message -> prerr_endline message; 1
            | Ok source -> (
                match prepare_request ?requested_optimization request source with
                | Error message -> prerr_endline message; 1
                | Ok prepared -> (
                    match operation, prepared with
                    | Check, prepared -> check_prepared prepared
                    | Eval, prepared -> eval_prepared prepared
                    | Cost, prepared -> cost_prepared prepared
                    | Compile, Prepared_authorize (request, _, artifacts) -> (
                        match
                          write_authorize_request ~check_policy request artifacts
                        with
                        | Error message ->
                            prerr_endline
                              (Printf.sprintf "[ABAS-CLI-CONTRACT-WRITE] %s"
                                 message);
                            1
                        | Ok () -> summary_authorize request artifacts; 0)
                    | Compile, Prepared_vesting (request, _, artifacts) -> (
                        match
                          write_vesting_request ~check_policy request artifacts
                        with
                        | Error message ->
                            prerr_endline
                              (Printf.sprintf "[ABAS-CLI-CONTRACT-WRITE] %s"
                                 message);
                            1
                        | Ok () -> summary_vesting request artifacts; 0)
                    | Compile, Prepared_legacy (request, _, artifacts) -> (
                        match write_request ~check_policy request artifacts with
                        | Error message ->
                            prerr_endline
                              (Printf.sprintf "[ABAS-CLI-CONTRACT-WRITE] %s"
                                 message);
                            1
                        | Ok () -> summary request artifacts; 0)
                    | Compile, Prepared_source (request, validator, artifacts, _)
                      -> (
                        match
                          write_source_request ~check_policy request artifacts
                        with
                        | Error message ->
                            prerr_endline
                              (Printf.sprintf "[ABAS-CLI-CONTRACT-WRITE] %s"
                                 message);
                            1
                        | Ok () ->
                            summary_source request validator artifacts; 0)
                    (* L35: unreachable (format/explain use their dedicated
                       routes before this match); a controlled refusal, not an
                       escaping exception. *)
                    | (Format | Explain), _ ->
                        prerr_endline
                          "format and explain use their dedicated routes";
                        1))))
  else (
    if Cabol_common.Check_policy.any_off check_policy then
      Cabol_common.Check_policy.report check_policy;
    if Cabol_common.Check_policy.any_off check_policy then (
      (match Cabol_common.Check_policy.refusal ~route:"contract" check_policy with
       | Some message -> prerr_endline ("error: " ^ message)
       | None -> ());
      1)
    else if operation = Format then run_format args
    else if operation = Explain then run_explain ?requested_optimization args
    else
      match parse_args operation args with
      | Error message -> prerr_endline message; 1
      | Ok request -> (
          match read_binary request.contract_source with
          | Error message -> prerr_endline message; 1
          | Ok source -> (
              match prepare_request ?requested_optimization request source with
              | Error message -> prerr_endline message; 1
              | Ok prepared -> (
                  match operation, prepared with
                  | Check, prepared -> check_prepared prepared
                  | Eval, prepared -> eval_prepared prepared
                  | Cost, prepared -> cost_prepared prepared
                  (* L35: unreachable (compile uses the dedicated route above);
                     a controlled refusal, not an escaping exception. *)
                  | (Compile | Format | Explain), _ ->
                      prerr_endline
                        "format and explain use their dedicated routes";
                      1))))
let run ?operation __p1 =
  run_with ?operation __p1

