(** Private controller/test seam for live D1→D2→D3 evidence composition.

    Not installed. Composes the existing public [Driver_d1]/[Driver_d2]/
    [Driver_d3] and [Cabol_family_evidence] APIs. GREEN seals R2 from the
    non-consuming D2 snapshot bytes and binds every census-required retained
    observation (exact tagged JSON + PluC argv bytes, observed tool identity,
    observed outcome) into R3/R4 before [Publication_input_d3.seal] and
    [Driver_d3.publish] on the same live run. *)

module Evidence = Cabol_family_evidence
module D1 = Cabol_family_driver.Driver_d1
module D2 = Cabol_family_driver.Driver_d2
module D3 = Cabol_family_driver.Driver_d3
module R1 = Evidence.Receipt_r1
module R2 = Evidence.Artifact_receipt_r2
module R3 = Evidence.Retained_vector_r3
module R4 = Evidence.Cost_serialization_r4
module D3_input = Evidence.Publication_input_d3
module Pluc = Cabol_backend.Pluc_process

type error = {
  code : string;
  location : string;
  message : string;
}

let error_code error = error.code
let error_location error = error.location
let error_message error = error.message

let fail code location message = Error { code; location; message }

let ( let* ) = Result.bind

type actual_outcome =
  | Actual_accept
  | Actual_reject
  | Actual_unsupported
  | Actual_tool_unavailable
  | Actual_execution_error
  | Actual_infrastructure_error

(** One census-required retained vector observation. Callers must supply the
    exact frozen tagged-JSON input bytes, the exact PluC script-context argv
    bytes, the independently observed evaluator outcome, and the observed tool
    identity. [expected_input_sha256] is the census [input_sha256] (C32 domain
    digest of the input tree), not a hash of the observed payload.
    [expected_context_bytes] is the frozen PluC argv. Expected verdicts stay
    in the census table and are joined only after observation — never copied
    into [actual]. *)
type retained_observation = {
  vector_id : string;
  input_bytes : bytes;
  context_bytes : bytes;
  expected_input_sha256 : string;
  expected_context_bytes : bytes;
  actual : actual_outcome;
  tool_name : string;
  tool_version : string option;
}

let c32_input_digest bytes =
  let encoded = Bytes.to_string bytes in
  let domain = "c32.input" in
  let length = String.length encoded in
  let buffer = Buffer.create (String.length domain + 8 + length) in
  Buffer.add_string buffer domain;
  let rec write_be value remaining =
    if remaining = 0 then ()
    else (
      write_be (value lsr 8) (remaining - 1);
      Buffer.add_char buffer (Char.chr (value land 0xff)))
  in
  write_be length 8;
  Buffer.add_string buffer encoded;
  Cabol_common.Sha256.hex_string (Buffer.contents buffer)

type route_bundle = {
  route_profile_id : Evidence.Route_profile_id.t;
  artifact_receipt : Evidence.Artifact_receipt_r2.Accepted.t;
  publication_input : Evidence.Publication_input_d3.Accepted.t;
}

type compose_mutant =
  | No_mutant
  | Borrow_pretty of bytes
  | Empty_pretty
  | Missing_pretty
  | Stub_blueprint
  | Mutate_source_bytes
  | Mutate_source_path
  | Mutate_diagnostic_code
  | Mutate_diagnostic_span
  | Drop_diagnostic_lf
  | Invalid_stdout_nonempty

let required_vector_table =
  [|
    ( "fc00",
      "always-accept",
      [|
        ("fc00-accept", R3.Accept);
        ("fc00-datum-arbitrary", R3.Accept);
        ("fc00-redeemer-arbitrary", R3.Accept);
        ("abi-always-accept-wrong-known-purpose", R3.Reject);
        ("abi-always-accept-unknown-scriptinfo-tag", R3.Reject);
        ("abi-always-accept-short-scriptinfo-fields", R3.Reject);
        ("abi-always-accept-long-scriptinfo-fields", R3.Reject);
        ("abi-always-accept-malformed-outer-scriptcontext", R3.Reject);
        ("abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc01",
      "claim",
      [|
        ("fc01-claim-accept", R3.Accept);
        ("fc01-claim-early", R3.Reject);
        ("fc01-claim-missing-beneficiary", R3.Reject);
        ("fc01-claim-wrong-signer", R3.Reject);
        ("fc01-claim-payment-noninterference", R3.Accept);
        ("abi-vesting-claim-wrong-known-purpose", R3.Reject);
        ("abi-vesting-claim-unknown-scriptinfo-tag", R3.Reject);
        ("abi-vesting-claim-short-scriptinfo-fields", R3.Reject);
        ("abi-vesting-claim-long-scriptinfo-fields", R3.Reject);
        ("abi-vesting-claim-malformed-outer-scriptcontext", R3.Reject);
        ("abi-vesting-claim-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc01",
      "port",
      [|
        ("fc01-claim-accept", R3.Accept);
        ("fc01-claim-early", R3.Reject);
        ("fc01-claim-missing-beneficiary", R3.Reject);
        ("fc01-claim-wrong-signer", R3.Reject);
        ("fc01-claim-payment-noninterference", R3.Accept);
        ("abi-vesting-claim-wrong-known-purpose", R3.Reject);
        ("abi-vesting-claim-unknown-scriptinfo-tag", R3.Reject);
        ("abi-vesting-claim-short-scriptinfo-fields", R3.Reject);
        ("abi-vesting-claim-long-scriptinfo-fields", R3.Reject);
        ("abi-vesting-claim-malformed-outer-scriptcontext", R3.Reject);
        ("abi-vesting-claim-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc01",
      "refund",
      [|
        ("fc01-refund-accept", R3.Accept);
        ("fc01-refund-wrong-custodian", R3.Reject);
        ("fc01-refund-missing-custodian", R3.Reject);
        ("fc01-refund-time-noninterference", R3.Accept);
        ("fc01-refund-payment-noninterference", R3.Accept);
        ("abi-vesting-refund-wrong-known-purpose", R3.Reject);
        ("abi-vesting-refund-unknown-scriptinfo-tag", R3.Reject);
        ("abi-vesting-refund-short-scriptinfo-fields", R3.Reject);
        ("abi-vesting-refund-long-scriptinfo-fields", R3.Reject);
        ("abi-vesting-refund-malformed-outer-scriptcontext", R3.Reject);
        ("abi-vesting-refund-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc02",
      "hello-owner",
      [|
        ("fc02-accept", R3.Accept);
        ("fc02-message-missing-bang", R3.Reject);
        ("fc02-message-extra-nul", R3.Reject);
        ("fc02-message-wrong", R3.Reject);
        ("fc02-redeemer-wrong-data-shape", R3.Reject);
        ("fc02-owner-signer", R3.Reject);
        ("fc02-output-noninterference", R3.Accept);
        ("fc02-unused-context-noninterference", R3.Accept);
        ("abi-hello-owner-wrong-known-purpose", R3.Reject);
        ("abi-hello-owner-unknown-scriptinfo-tag", R3.Reject);
        ("abi-hello-owner-short-scriptinfo-fields", R3.Reject);
        ("abi-hello-owner-long-scriptinfo-fields", R3.Reject);
        ("abi-hello-owner-malformed-outer-scriptcontext", R3.Reject);
        ("abi-hello-owner-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc03",
      "multisig-threshold",
      [|
        ("fc03-accept", R3.Accept);
        ("fc03-a1-a1-a2-accept", R3.Accept);
        ("fc03-a1-a2-other-accept", R3.Accept);
        ("fc03-a1-a1-reject", R3.Reject);
        ("fc03-a1-other-reject", R3.Reject);
        ("fc03-one-reject", R3.Reject);
        ("fc03-none-reject", R3.Reject);
        ("fc03-more-than-eight-reject", R3.Reject);
        ("abi-multisig-threshold-wrong-known-purpose", R3.Reject);
        ("abi-multisig-threshold-unknown-scriptinfo-tag", R3.Reject);
        ("abi-multisig-threshold-short-scriptinfo-fields", R3.Reject);
        ("abi-multisig-threshold-long-scriptinfo-fields", R3.Reject);
        ("abi-multisig-threshold-malformed-outer-scriptcontext", R3.Reject);
        ("abi-multisig-threshold-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc04",
      "nft-mint-one-shot",
      [|
        ("fc04-accept", R3.Accept);
        ("fc04-missing-authority", R3.Reject);
        ("fc04-duplicate-authority", R3.Reject);
        ("fc04-wrong-authority", R3.Reject);
        ("fc04-mint-missing", R3.Reject);
        ("fc04-mint-current-zero", R3.Reject);
        ("fc04-mint-current-extra-zero", R3.Reject);
        ("fc04-mint-alternate-token-accept", R3.Accept);
        ("fc04-mint-unrelated-policy-accept", R3.Accept);
        ("fc04-mint-wrong-policy", R3.Reject);
        ("fc04-mint-negative", R3.Reject);
        ("fc04-input-noninterference", R3.Accept);
        ("abi-nft-mint-one-shot-wrong-known-purpose", R3.Reject);
        ("abi-nft-mint-one-shot-unknown-scriptinfo-tag", R3.Reject);
        ("abi-nft-mint-one-shot-short-scriptinfo-fields", R3.Reject);
        ("abi-nft-mint-one-shot-long-scriptinfo-fields", R3.Reject);
        ("abi-nft-mint-one-shot-malformed-outer-scriptcontext", R3.Reject);
        ("abi-nft-mint-one-shot-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc05",
      "vault-claim-cancel",
      [|
        ("fc05-claim-accept", R3.Accept);
        ("fc05-claim-wrong-signer", R3.Reject);
        ("fc05-claim-early", R3.Reject);
        ("fc05-claim-underpayment", R3.Reject);
        ("fc05-cancel-accept", R3.Accept);
        ("fc05-cancel-wrong-custodian", R3.Reject);
        ("fc05-unknown", R3.Reject);
        ("fc05-claim-wrong-arity", R3.Reject);
        ("fc05-cancel-wrong-arity", R3.Reject);
        ("fc05-claim-fee-noninterference", R3.Accept);
        ("fc05-cancel-fee-noninterference", R3.Accept);
        ("fc05-cancel-payment-noninterference", R3.Accept);
        ("fc05-cancel-time-noninterference", R3.Accept);
        ("abi-vault-claim-cancel-wrong-known-purpose", R3.Reject);
        ("abi-vault-claim-cancel-unknown-scriptinfo-tag", R3.Reject);
        ("abi-vault-claim-cancel-short-scriptinfo-fields", R3.Reject);
        ("abi-vault-claim-cancel-long-scriptinfo-fields", R3.Reject);
        ("abi-vault-claim-cancel-malformed-outer-scriptcontext", R3.Reject);
        ("abi-vault-claim-cancel-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc06",
      "htlc-hashlock",
      [|
        ("fc06-claim-accept", R3.Accept);
        ("fc06-unknown-action", R3.Reject);
        ("fc06-wrong-preimage", R3.Reject);
        ("fc06-empty-preimage", R3.Reject);
        ("fc06-wrong-hash", R3.Reject);
        ("fc06-missing-buyer", R3.Reject);
        ("fc06-wrong-buyer", R3.Reject);
        ("fc06-datum-wrong-arity", R3.Reject);
        ("fc06-claim-redeemer-wrong-arity", R3.Reject);
        ("fc06-refund-accept", R3.Accept);
        ("fc06-refund-lower-equal", R3.Reject);
        ("fc06-refund-lower-minus-one", R3.Reject);
        ("fc06-refund-missing-seller", R3.Reject);
        ("fc06-refund-wrong-seller", R3.Reject);
        ("fc06-refund-buyer-noninterference", R3.Accept);
        ("fc06-refund-hashlock-noninterference", R3.Accept);
        ("fc06-refund-redeemer-wrong-arity", R3.Reject);
        ("abi-htlc-hashlock-wrong-known-purpose", R3.Reject);
        ("abi-htlc-hashlock-unknown-scriptinfo-tag", R3.Reject);
        ("abi-htlc-hashlock-short-scriptinfo-fields", R3.Reject);
        ("abi-htlc-hashlock-long-scriptinfo-fields", R3.Reject);
        ("abi-htlc-hashlock-malformed-outer-scriptcontext", R3.Reject);
        ("abi-htlc-hashlock-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
    ( "fc07",
      "gift-simple",
      [|
        ("fc07-accept", R3.Accept);
        ("fc07-wrong-beneficiary", R3.Reject);
        ("fc07-wrong-signer", R3.Reject);
        ("fc07-missing-signer", R3.Reject);
        ("fc07-wrong-redeemer", R3.Accept);
        ("fc07-unrelated-txid-noninterference", R3.Accept);
        ("abi-gift-simple-wrong-known-purpose", R3.Reject);
        ("abi-gift-simple-unknown-scriptinfo-tag", R3.Reject);
        ("abi-gift-simple-short-scriptinfo-fields", R3.Reject);
        ("abi-gift-simple-long-scriptinfo-fields", R3.Reject);
        ("abi-gift-simple-malformed-outer-scriptcontext", R3.Reject);
        ("abi-gift-simple-malformed-consumed-txinfo-or-scriptinfo-field", R3.Reject);
      |] );
  |]

let split_route_profile profile =
  match String.split_on_char '.' (Evidence.Route_profile_id.to_string profile) with
  | [ _language; cell; variant; "compile" ] -> Some (cell, variant)
  | [ _language; cell; variant_a; variant_b; "compile" ] ->
      Some (cell, String.concat "." [ variant_a; variant_b ])
  | parts when List.length parts >= 4 ->
      (match List.rev parts with
      | "compile" :: rest ->
          (match List.rev rest with
          | _language :: cell :: variant_parts ->
              Some (cell, String.concat "." variant_parts)
          | _ -> None)
      | _ -> None)
  | _ -> None

let required_vectors profile =
  match split_route_profile profile with
  | None -> None
  | Some (cell, variant) ->
      Array.find_opt
        (fun (table_cell, table_variant, _) ->
          String.equal table_cell cell && String.equal table_variant variant)
        required_vector_table
      |> Option.map (fun (_, _, vectors) -> vectors)

let required_vector_ids profile =
  Option.map
    (fun vectors -> Array.to_list vectors |> List.map fst)
    (required_vectors profile)

let required_vector_count profile =
  match required_vectors profile with
  | Some vectors -> Array.length vectors
  | None -> 0

let digest bytes =
  Option.get
    (Evidence.Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes bytes))

let read_exact path =
  try
    In_channel.with_open_bin path (fun channel ->
        Ok (Bytes.of_string (In_channel.input_all channel)))
  with Sys_error message -> fail "source-read" path message

let same_executable expected actual =
  try String.equal (Unix.realpath expected) (Unix.realpath actual)
  with Unix.Unix_error _ -> false

let executable_on_path name =
  let directories =
    Option.value ~default:"" (Sys.getenv_opt "PATH")
    |> String.split_on_char ':'
    |> List.filter (fun directory -> directory <> "")
  in
  let rec find = function
    | [] -> None
    | directory :: rest ->
        let candidate = Filename.concat directory name in
        (try
           let stats = Unix.lstat candidate in
           if stats.Unix.st_kind = Unix.S_REG || stats.Unix.st_kind = Unix.S_LNK
           then (
             Unix.access candidate [ Unix.X_OK ];
             Some (Unix.realpath candidate))
           else find rest
         with Unix.Unix_error _ -> find rest)
  in
  find directories

let trim_ascii value =
  let length = String.length value in
  let rec leading index =
    if index >= length then length
    else
      match value.[index] with
      | ' ' | '\t' | '\n' | '\r' -> leading (index + 1)
      | _ -> index
  in
  let rec trailing index =
    if index < 0 then -1
    else
      match value.[index] with
      | ' ' | '\t' | '\n' | '\r' -> trailing (index - 1)
      | _ -> index
  in
  let start = leading 0 in
  let finish = trailing (length - 1) in
  if finish < start then "" else String.sub value start (finish - start + 1)

let first_line value =
  match String.split_on_char '\n' value with
  | line :: _ -> trim_ascii line
  | [] -> ""

let run_pluc ~program argv =
  Pluc.run_contained ~program ~argv
    ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
    ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0 ~term_grace_seconds:0.25
    ~kill_grace_seconds:0.5 ~output_bytes:Pluc.max_output_bytes

let resolve_pluc () =
  match executable_on_path "pluc" with
  | None -> fail "pluc-missing" "PATH" "pluc is not an executable on PATH"
  | Some program ->
      (match run_pluc ~program [| program; "--version" |] with
      | Error failure ->
          fail "pluc-version" program (Pluc.contained_failure_message failure)
      | Ok result ->
          (match result.status with
          | Pluc.Exited 0 ->
              let version = first_line (Bytes.to_string result.stdout) in
              if version = "" then
                let fallback = first_line (Bytes.to_string result.stderr) in
                if fallback = "" then
                  fail "pluc-version" program "pluc --version produced no text"
                else Ok (program, fallback)
              else Ok (program, version)
          | _ ->
              fail "pluc-version" program "pluc --version did not exit 0"))

let contains_unit stdout =
  let text = Bytes.to_string stdout in
  let needle = "(con unit ())" in
  let needle_length = String.length needle in
  let text_length = String.length text in
  let rec loop index =
    index + needle_length <= text_length
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

(* Diagnostic files are outside the temporary input pair. Retain the exact
   invocation before cleanup, including failed spawns and captured bytes. *)
let qualification_measure phase action =
  if Sys.getenv_opt "CABOL_QUALIFICATION_TIMING" <> Some "1" then action ()
  else
    let started = Unix.gettimeofday () in
    Fun.protect ~finally:(fun () -> Printf.eprintf
        "qualification-timing phase=%s seconds=%.6f\n%!" phase
        (Unix.gettimeofday () -. started)) action

let executable_sha256 path =
  qualification_measure "executable-sha256" @@ fun () ->
  try Some (In_channel.with_open_bin path In_channel.input_all
            |> Cabol_common.Sha256.hex_string)
  with Sys_error _ | Unix.Unix_error _ -> None

let retain_vector_process ?program_sha256_before directory ~uplc_bytes ~cwd ~argv result =
  Unix.mkdir directory 0o700;
  let write leaf bytes =
    Out_channel.with_open_bin (Filename.concat directory leaf)
      (fun channel -> output_bytes channel bytes)
  in
  let status, message, stdout, stderr =
    match result with
    | Ok (result : Pluc.contained_result) ->
        ((match result.status with
          | Pluc.Exited code -> "exit:" ^ string_of_int code
          | Pluc.Signaled signal -> "signal:" ^ string_of_int signal),
         `Null, result.stdout, result.stderr)
    | Error failure ->
        let kind = match Pluc.contained_failure_kind failure with
          | Pluc.Invalid_request -> "invalid-request"
          | Pluc.Program_missing -> "program-missing"
          | Pluc.Program_not_executable -> "program-not-executable"
          | Pluc.Program_format -> "program-format"
          | Pluc.Spawn_failed -> "spawn-failed"
          | Pluc.Timed_out -> "timed-out"
          | Pluc.Output_limit -> "output-limit"
          | Pluc.Supervision_failed -> "supervision-failed"
          | Pluc.Cleanup_failed -> "cleanup-failed"
        in
        ("failure:" ^ kind, `String (Pluc.contained_failure_message failure),
         Pluc.contained_failure_stdout failure,
         Pluc.contained_failure_stderr failure)
  in
  write "input.uplc" uplc_bytes;
  write "stdout" stdout;
  write "stderr" stderr;
  let json = `Assoc [
      "cwd", `String cwd;
      "argv", `List (Array.to_list argv |> List.map (fun s -> `String s));
      "status", `String status; "message", message;
      "program_sha256_before", (match program_sha256_before with
        | None -> `Null | Some value -> `String value);
      "program_sha256_after", (match executable_sha256 argv.(0) with
        | None -> `Null | Some value -> `String value);
      "wall_seconds", `Int 20;
      "retained_input", `String "input.uplc" ] in
  write "observation.json"
    (Bytes.of_string (Yojson.Safe.pretty_to_string json ^ "\n"))

let observe_vector ?retain_directory ~pluc ~uplc_bytes ~argument () =
  match
    Pluc.with_temp_files ~prefix:"live-d123-pluc-" (fun input _output ->
        match Pluc.try_write_text input (Bytes.to_string uplc_bytes) with
        | Error message -> Error message
        | Ok () ->
            (let argv = [| pluc; "--timeout"; "15"; "--arg"; argument; input |] in
             let cwd = Sys.getcwd () in
             let program_sha256_before = match retain_directory with
               | None -> None | Some _ -> executable_sha256 pluc in
             let result = run_pluc ~program:pluc argv in
             Option.iter (fun directory ->
                 retain_vector_process ?program_sha256_before directory ~uplc_bytes ~cwd ~argv result)
               retain_directory;
             match result with
            | Error failure ->
                (match Pluc.contained_failure_kind failure with
                | Pluc.Program_missing | Pluc.Program_not_executable
                | Pluc.Program_format ->
                    Ok Actual_tool_unavailable
                | Pluc.Timed_out | Pluc.Output_limit | Pluc.Spawn_failed
                | Pluc.Supervision_failed | Pluc.Cleanup_failed
                | Pluc.Invalid_request ->
                    Ok Actual_execution_error)
            | Ok result ->
                (match result.status with
                | Pluc.Exited 0 when contains_unit result.stdout ->
                    Ok Actual_accept
                | Pluc.Exited _ -> Ok Actual_reject
                | Pluc.Signaled _ -> Ok Actual_execution_error)))
  with
  | Error message ->
      fail "pluc-observe" "pluc" message
  | Ok outcome -> Ok outcome

let observe_flat ~pluc ~uplc_bytes =
  match
    Pluc.with_temp_files ~prefix:"live-d123-flat-" (fun input _output ->
        match Pluc.try_write_text input (Bytes.to_string uplc_bytes) with
        | Error message -> Error message
        | Ok () ->
            (match
               run_pluc ~program:pluc
                 [| pluc; "--echo"; "--output-format"; "flat"; input |]
             with
            | Error failure ->
                Error (Pluc.contained_failure_message failure)
            | Ok result ->
                (match result.status with
                | Pluc.Exited 0 when Bytes.length result.stdout > 0 ->
                    Ok result.stdout
                | Pluc.Exited 0 -> Error "pluc flat encode produced empty output"
                | Pluc.Exited code ->
                    Error (Printf.sprintf "pluc flat encode exited %d" code)
                | Pluc.Signaled signal ->
                    Error
                      (Printf.sprintf "pluc flat encode signaled %d" signal))))
  with
  | Ok bytes -> Ok bytes
  | Error message -> Error message

let validate_flat ~pluc ~flat_bytes =
  match
    Pluc.with_temp_files ~prefix:"live-d123-flat-parse-" (fun input _output ->
        match Pluc.try_write_text input (Bytes.to_string flat_bytes) with
        | Error message -> Error message
        | Ok () ->
            (match
               run_pluc ~program:pluc
                 [| pluc; "--input-format"; "flat"; "--parse-only"; input |]
             with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result ->
                (match result.status with
                | Pluc.Exited 0 -> Ok ()
                | Pluc.Exited code ->
                    Error (Printf.sprintf "pluc flat parse-only exited %d" code)
                | Pluc.Signaled signal ->
                    Error
                      (Printf.sprintf "pluc flat parse-only signaled %d" signal))))
  with
  | Ok () -> Ok ()
  | Error message -> Error message

let logical_to_r2_path logical =
  match String.index_opt logical ':' with
  | None -> None
  | Some index ->
      let root = String.sub logical 0 index in
      let relative =
        String.sub logical (index + 1) (String.length logical - index - 1)
      in
      if root = "" || relative = "" then None else Some (root ^ "/" ^ relative)

let r1_bytes identity =
  let json : Yojson.Safe.t =
    `Assoc
      [ ("schema", `String "cabol.family.receipt-identity");
        ("format_version", `Int 1);
        ( "language_id",
          `String
            (Evidence.Language_id.to_string
               (Evidence.Identity.language_id identity)) );
        ( "language_version",
          `String
            (Evidence.Language_version.to_string
               (Evidence.Identity.language_version identity)) );
        ( "route_profile_id",
          `String
            (Evidence.Route_profile_id.to_string
               (Evidence.Identity.route_profile_id identity)) );
        ( "cell_id",
          `String (Evidence.Cell_id.to_string (Evidence.Identity.cell_id identity))
        );
        ( "purpose",
          `String (Evidence.Purpose.to_string (Evidence.Identity.purpose identity))
        );
        ( "operation",
          `String
            (Evidence.Operation.to_string (Evidence.Identity.operation identity))
        );
        ("specialization_id", `Null);
        ( "route_profile_sha256",
          `String
            (Evidence.Sha256_hex.to_string
               (Evidence.Identity.route_profile_sha256 identity)) ) ]
  in
  Bytes.of_string (Yojson.Safe.to_string json)

let capture_file generation path bytes =
  match
    R2.File_fact.capture ~generation ~path ~bytes
      ~declared_length:(Bytes.length bytes) ~declared_sha256:(digest bytes)
  with
  | Ok value -> Ok value
  | Error error ->
      fail
        (R2.string_of_error_code (R2.error_code error))
        path (R2.error_message error)

let output_by_kind observation kind =
  let outputs = D2.Snapshot.Observation.outputs observation in
  let rec find index =
    if index = Array.length outputs then None
    else
      let output = outputs.(index) in
      if D2.Snapshot.Output.kind output = kind then Some output
      else find (index + 1)
  in
  find 0

let present_bytes output =
  match
    ( D2.Snapshot.Output.presence output,
      D2.Snapshot.Output.bytes output,
      D2.Snapshot.Output.length output )
  with
  | D2.Snapshot.Present, Some bytes, Some length
    when length = Bytes.length bytes && Bytes.length bytes > 0 ->
      Ok bytes
  | D2.Snapshot.Missing, _, _ ->
      fail "missing-artifact" (D2.Snapshot.Output.path output)
        "positive route is missing a required artifact"
  | _ ->
      fail "empty-artifact" (D2.Snapshot.Output.path output)
        "positive artifact bytes are missing, empty, or length-mismatched"

let capture_artifact generation observation kind leaf =
  match output_by_kind observation kind with
  | None -> fail "missing-artifact" leaf "positive route did not declare this output"
  | Some output ->
      if Filename.basename (D2.Snapshot.Output.path output) <> leaf then
        fail "artifact-leaf-mismatch" (D2.Snapshot.Output.path output) leaf
      else
        let* bytes = present_bytes output in
        capture_file generation ("artifacts/" ^ leaf) bytes

let strip_trailing_newline text =
  let length = String.length text in
  if length > 0 && text.[length - 1] = '\n' then
    String.sub text 0 (length - 1)
  else text

let blueprint_is_stub json =
  match json with
  | `Assoc fields ->
      List.exists
        (fun (key, value) ->
          Filename.check_suffix key "Stub" && value = `Bool true)
        fields
  | _ -> false

let validate_blueprint ~fingerprint blueprint_bytes =
  let text = Bytes.to_string blueprint_bytes in
  match Yojson.Safe.from_string text with
  | exception Yojson.Json_error message ->
      fail "invalid-blueprint" "artifacts/out.blueprint" message
  | json ->
      if blueprint_is_stub json then
        fail "stub-artifact" "artifacts/out.blueprint"
          "blueprint contains a Stub:true marker"
      else
        (match json with
        | `Assoc fields ->
            let compiled =
              match List.assoc_opt "validators" fields with
              | Some (`List [ `Assoc validator ]) ->
                  (match List.assoc_opt "compiledCode" validator with
                  | Some (`String code) when String.length code > 0 -> Ok code
                  | Some (`String _) ->
                      fail "empty-compiled-code" "artifacts/out.blueprint"
                        "blueprint compiledCode is empty"
                  | _ ->
                      fail "missing-compiled-code" "artifacts/out.blueprint"
                        "blueprint compiledCode is absent")
              | _ ->
                  fail "invalid-blueprint" "artifacts/out.blueprint"
                    "blueprint must contain exactly one validator"
            in
            let* _ = compiled in
            let expected = strip_trailing_newline (Bytes.to_string fingerprint) in
            (match List.assoc_opt "buildFingerprint" fields with
            | Some (`String actual) when String.equal actual expected -> Ok ()
            | Some (`String _) ->
                fail "blueprint-fingerprint-mismatch" "artifacts/out.blueprint"
                  "blueprint buildFingerprint is not the published fingerprint"
            | _ ->
                fail "blueprint-fingerprint-mismatch" "artifacts/out.blueprint"
                  "blueprint buildFingerprint is absent")
        | _ ->
            fail "invalid-blueprint" "artifacts/out.blueprint"
              "blueprint root is not an object")

let parse_diagnostic stderr =
  let text = Bytes.to_string stderr in
  let body, terminated =
    if String.length text > 0 && text.[String.length text - 1] = '\n' then
      (String.sub text 0 (String.length text - 1), true)
    else (text, false)
  in
  if not terminated then
    fail "invalid-route-diagnostic-termination" "invalid"
      "invalid route stderr must end with LF"
  else if body = "" then
    fail "invalid-route-diagnostic-missing" "invalid" "invalid route stderr is empty"
  else if String.contains body '\n' then
    fail "invalid-route-diagnostic-multiline" "invalid"
      "invalid route stderr must contain exactly one JSON line"
  else
    match
      Evidence.Family_diagnostic_v1.of_json (Yojson.Basic.from_string body)
    with
    | exception Yojson.Json_error message ->
        fail "invalid-route-diagnostic-json" "invalid" message
    | Error error ->
        fail
          (Evidence.Family_diagnostic_v1.string_of_error_code
             (Evidence.Family_diagnostic_v1.error_code error))
          "invalid"
          (Evidence.Family_diagnostic_v1.error_message error)
    | Ok diagnostic -> Ok diagnostic

let classify_observations snapshot profile =
  let observations = D2.Snapshot.observations snapshot in
  let positive = ref None and invalid = ref None in
  let rec loop = function
    | [] -> Ok ()
    | observation :: rest ->
        let entry = D2.Snapshot.Observation.entry observation in
        if
          not
            (Evidence.Route_profile_id.equal
               (D1.Entry.route_profile_id entry) profile)
        then
          fail "route-profile-mismatch" (D1.Entry.route_id entry)
            "snapshot observation is not this route"
        else
          (match D1.Entry.case_class entry with
          | `Negative ->
              fail "unexpected-route-class" (D1.Entry.route_id entry)
                "negative observations cannot enter D3"
          | `Positive ->
              if !positive <> None then
                fail "duplicate-route-class" (D1.Entry.route_id entry)
                  "one positive observation is required"
              else (
                positive := Some observation;
                loop rest)
          | `Invalid ->
              if !invalid <> None then
                fail "duplicate-route-class" (D1.Entry.route_id entry)
                  "one invalid observation is required"
              else (
                invalid := Some observation;
                loop rest))
  in
  let* () = loop observations in
  if List.length observations <> 2 then
    fail "route-count-mismatch" "snapshot"
      "a live D3 run must contain exactly one positive and one invalid observation"
  else
    match (!positive, !invalid) with
    | Some positive, Some invalid -> Ok (positive, invalid)
    | None, _ ->
        fail "missing-positive-route" "snapshot" "positive observation is absent"
    | _, None ->
        fail "missing-invalid-route" "snapshot" "invalid observation is absent"

let require_exited_zero observation =
  let entry = D2.Snapshot.Observation.entry observation in
  match
    ( D2.Snapshot.Observation.status observation,
      D2.Snapshot.Observation.disposition observation )
  with
  | D2.Exited 0, D2.Success -> Ok ()
  | status, _ ->
      let rendered =
        match status with
        | D2.Exited code -> "exited:" ^ string_of_int code
        | D2.Signaled signal -> "signaled:" ^ string_of_int signal
      in
      fail "positive-route-outcome" (D1.Entry.route_id entry) rendered

let invalid_exit_accepted status disposition =
  match status, disposition with
  | D2.Exited 2, D2.Evidence_error -> true
  | _ -> false

let require_invalid_exit observation =
  let entry = D2.Snapshot.Observation.entry observation in
  let status = D2.Snapshot.Observation.status observation in
  let disposition = D2.Snapshot.Observation.disposition observation in
  if invalid_exit_accepted status disposition then Ok ()
  else
    let rendered =
      match status with
      | D2.Exited code -> "exited:" ^ string_of_int code
      | D2.Signaled signal -> "signaled:" ^ string_of_int signal
    in
    fail "invalid-route-outcome" (D1.Entry.route_id entry) rendered

(** Positive-route stderr may carry compiler warnings. The locked contract
    (ADDENDUM 13(6), user decision 2026-11-23; USAGE "R1 always-accept
    warning"; the language-sample parity audit pins warnings on success
    stderr with exit 0) specifies that warnings go to stderr while the exit
    stays 0 and the artifact is unchanged. Both emitted shapes carry a
    [warning:] tag: [warning: [BE-UPLC-STRUCT-W] summary: ...] and the
    located [<path>:<line>:<col>: warning: [PASC-W00N] ...] form. Anything
    else on positive stderr is still a failure (lane 88 r34 B4: warnings on
    success stderr are expected, decided by the locked contract). *)
let stderr_is_warnings_only stderr =
  let text = Bytes.to_string stderr in
  let lines = String.split_on_char '\n' text in
  let has_prefix prefix s =
    let n = String.length s and m = String.length prefix in
    n >= m && String.sub s 0 m = prefix
  in
  let rec all_digits s i =
    if i >= String.length s then true
    else
      let c = String.get s i in
      (c >= '0' && c <= '9') && all_digits s (i + 1)
  in
  let is_digits s =
    let s = String.trim s in
    String.length s > 0 && all_digits s 0
  in
  (* A diagnostic line prefix: either the summary [warning: ...] line
     shape or the located [<path>:<line>:<col>: warning: ...] shape
     (lane 88 r35 B1: "warning:" anywhere in a line is not enough). *)
  let is_warning_line line =
    if has_prefix "warning:" line then true
    else
      match String.split_on_char ':' line with
      | _ :: ln :: col :: rest ->
          is_digits ln && is_digits col
          && (match rest with
             | w :: _ -> has_prefix " warning:" w
             | [] -> false)
      | _ -> false
  in
  List.for_all (fun line -> String.length line = 0 || is_warning_line line) lines

let require_silence observation label =
  if Bytes.length (D2.Snapshot.Observation.stdout observation) <> 0 then
    fail (label ^ "-stdout-not-empty") label "stdout must be empty"
  else if
    String.equal label "positive"
    && Bytes.length (D2.Snapshot.Observation.stderr observation) <> 0
    && not
         (stderr_is_warnings_only
            (D2.Snapshot.Observation.stderr observation))
  then fail "positive-stderr-not-empty" label "positive stderr must be empty"
  else Ok ()

let require_no_invalid_artifacts observation =
  let outputs = D2.Snapshot.Observation.outputs observation in
  let rec loop index =
    if index = Array.length outputs then Ok ()
    else
      match D2.Snapshot.Output.presence outputs.(index) with
      | D2.Snapshot.Present ->
          fail "invalid-route-produced-artifact"
            (D2.Snapshot.Output.path outputs.(index))
            "invalid route must not publish artifacts"
      | D2.Snapshot.Missing -> loop (index + 1)
  in
  loop 0

let r3_actual = function
  | Actual_accept -> R3.Actual_accept
  | Actual_reject -> R3.Actual_reject
  | Actual_unsupported -> R3.Actual_unsupported
  | Actual_tool_unavailable -> R3.Actual_tool_unavailable
  | Actual_execution_error -> R3.Actual_execution_error
  | Actual_infrastructure_error -> R3.Actual_infrastructure_error

let exact generation vector_id role bytes =
  match R3.Vector_id.of_string vector_id with
  | None -> fail "invalid-vector-id" vector_id "vector id is not a valid nominal"
  | Some id ->
      (match
         R3.Exact_bytes.capture ~generation ~vector_id:id ~role ~bytes
           ~declared_length:(Bytes.length bytes) ~declared_sha256:(digest bytes)
       with
      | Ok value -> Ok value
      | Error error ->
          fail
            (R3.string_of_error_code (R3.error_code error))
            vector_id (R3.error_message error))

let capture_tool generation vector_id name version =
  match R3.Vector_id.of_string vector_id with
  | None -> fail "invalid-vector-id" vector_id "vector id is not a valid nominal"
  | Some id ->
      (match R3.Tool_name.of_string name with
      | None -> fail "invalid-tool-name" vector_id name
      | Some tool_name ->
          let version =
            match version with
            | None -> Ok None
            | Some text ->
                (match R3.Tool_version.of_string text with
                | Some value -> Ok (Some value)
                | None -> fail "invalid-tool-version" vector_id text)
          in
          let* version = version in
          (match
             R3.Tool.capture ~generation ~vector_id:id ~name:tool_name ~version
               ~support:R3.Supported
           with
          | Ok value -> Ok value
          | Error error ->
              fail
                (R3.string_of_error_code (R3.error_code error))
                vector_id (R3.error_message error)))

let uncosted_reason () =
  Option.get
    (R4.Reason.of_string
       "pluc does not publish ledger-era or cost-model digest")

let double_cbor_reason () =
  Option.get
    (R4.Reason.of_string
       "pluc has no argv that emits CIP-57 double-CBOR bytes")

let unavailable_reason message =
  match R4.Reason.of_string message with
  | Some value -> value
  | None -> uncosted_reason ()

let serialization generation_unused vector tool role state bytes_opt reason =
  ignore generation_unused;
  match
    R4.Serialization.capture vector ~role ~state
      ~bytes:bytes_opt
      ~declared_length:(Option.map Bytes.length bytes_opt)
      ~declared_sha256:(Option.map digest bytes_opt) ~reason ~tool
  with
  | Ok value -> Ok value
  | Error error ->
      fail
        (R4.string_of_error_code (R4.error_code error))
        (R3.Vector_id.to_string (R3.Vector.id vector))
        (R4.error_message error)

let xor_first bytes =
  if Bytes.length bytes = 0 then bytes
  else
    let copied = Bytes.copy bytes in
    Bytes.set copied 0 (Char.chr (Char.code (Bytes.get copied 0) lxor 1));
    copied

let newline_count bytes =
  let rec loop index count =
    if index = Bytes.length bytes then count
    else if Bytes.get bytes index = '\n' then loop (index + 1) (count + 1)
    else loop (index + 1) count
  in
  loop 0 0

(** Line of the appended [@@@] token after [positive ^ "\n@@@\n"]. *)
let mutation_line positive_source = newline_count positive_source + 2

let expected_invalid_diagnostic ~language ~cell ~variant ~positive_source =
  let line = mutation_line positive_source in
  match language, cell, variant with
  (* Controller ruling 2026-11-26 (lane 88 r34 B4): the older PasCard seam
     diagnostics (PASC-E1001 / PASC-P5-E010) are retired with the older
     routes (ADDENDUM 12). Every invalid entry is [positive ^ "\n@@@\n"],
     so the mutant dies in the locked lexer, whose every error is the
     located PASC-EP-E001 with span (line, col)-(line, col+1); "@" at
     column 1 gives (line,1,line,2). Observed at HEAD on
     pascard.fc07.gift-simple: PASC-EP-E001 26,1,26,2. *)
  | "pascard", "fc07", "gift-simple" -> Ok ("PASC-EP-E001", line, 1, line, 2)
  | "pascard", _, _ -> Ok ("PASC-EP-E001", line, 1, line, 2)
  (* FAM-1 retirement (lane 90 r2 item 5): every karda census source is
     the locked rewrite, so the stranded-invalid mutant stays
     locked-owned and dies in the locked lexer (KARD-E2800 at the
     mutant line, col 1) — the retired array codes KARD-E2001/E2626
     no longer occur. Probed on all 10 karda routes. *)
  | "karda", _, _ -> Ok ("KARD-E2800", line, 1, line, 1)
  | "adabasic", _, _ -> Ok ("ABAS-E-UNSUPPORTED-CHAR", line, 1, line, 2)
  (* Lane 94 r29: the fc00/fc04 CLOG-RESIDUAL-SC arm predates lane 91's
     locked-module rewrites of both ports (on main 53da77f9c). A locked
     module's trailing "@@@" mutant dies in the locked lexer, exactly like
     every other locked cardalog port: probed CLOG-LC2-E-PARSE at the
     mutant line, cols 1-1 for fc00, fc04 and fc01 alike. The stale arm is
     removed so both fall through to the locked diagnostic. *)
  | "cardalog", _, _ ->
      Ok ("CLOG-LC2-E-PARSE", line, 1, line, 1)
  | _ ->
      fail "unknown-invalid-expectation" (language ^ "." ^ cell ^ "." ^ variant)
        "no verified native invalid diagnostic for this enrolled route"

let compose_route ~generation_label ~snapshot ~route_profile_id
    ~expected_executable ~retained_observations ?(mutant = No_mutant) ()
    : (route_bundle, error) result =
  match Evidence.Route_authority.lookup route_profile_id with
  | None ->
      fail "unknown-route-profile" "$route"
        (Evidence.Route_profile_id.to_string route_profile_id)
  | Some authority ->
      let identity = Evidence.Route_authority.identity authority in
      let language =
        Evidence.Language_id.to_string (Evidence.Identity.language_id identity)
      in
      let* generation =
        match R2.Generation.capture (Bytes.of_string generation_label) with
        | Ok value -> Ok value
        | Error error ->
            fail
              (R2.string_of_error_code (R2.error_code error))
              "$generation" (R2.error_message error)
      in
      let* positive, invalid = classify_observations snapshot route_profile_id in
      let positive_entry = D2.Snapshot.Observation.entry positive in
      let invalid_entry = D2.Snapshot.Observation.entry invalid in
      let positive_argv = D1.Entry.argv positive_entry in
      let invalid_argv = D1.Entry.argv invalid_entry in
      if Array.length positive_argv = 0 || Array.length invalid_argv = 0 then
        fail "missing-executable" "$argv" "resolved argv is empty"
      else if
        not
          (same_executable expected_executable positive_argv.(0)
          && same_executable expected_executable invalid_argv.(0))
      then
        fail "wrong-executable" language
          "resolved argv is not the installed enrolled command"
      else
        let* () = require_exited_zero positive in
        let* () = require_silence positive "positive" in
        let* () = require_invalid_exit invalid in
        let* () = require_silence invalid "invalid" in
        let* () = require_no_invalid_artifacts invalid in
        let invalid_stdout =
          match mutant with
          | Invalid_stdout_nonempty -> Bytes.of_string "mutant-stdout\n"
          | _ -> D2.Snapshot.Observation.stdout invalid
        in
        if Bytes.length invalid_stdout <> 0 then
          fail "invalid-route-stdout-not-empty" (D1.Entry.route_id invalid_entry)
            "invalid route stdout must be empty"
        else
          let stderr =
            match mutant with
            | Drop_diagnostic_lf ->
                let raw = D2.Snapshot.Observation.stderr invalid in
                let text = Bytes.to_string raw in
                let trimmed =
                  if String.length text > 0 && text.[String.length text - 1] = '\n'
                  then String.sub text 0 (String.length text - 1)
                  else text
                in
                Bytes.of_string trimmed
            | _ -> D2.Snapshot.Observation.stderr invalid
          in
          let* diagnostic = parse_diagnostic stderr in
          let* accepted_r1 =
            match R1.parse_accepted (r1_bytes identity) with
            | Ok value -> Ok value
            | Error error ->
                fail "r1-rejected" (R1.error_path error) (R1.error_message error)
          in
          let* raw_positive_source = read_exact (D1.Entry.source_path positive_entry) in
          let* invalid_source_bytes = read_exact (D1.Entry.source_path invalid_entry) in
          let* cell, variant =
            match split_route_profile route_profile_id with
            | Some value -> Ok value
            | None ->
                fail "unknown-route-profile"
                  (Evidence.Route_profile_id.to_string route_profile_id)
                  "cannot derive cell and variant"
          in
          let* expected_code_text, line_start, column_start, line_end, column_end
              =
            expected_invalid_diagnostic ~language ~cell ~variant
              ~positive_source:raw_positive_source
          in
          let* expected_code =
            match R2.Diagnostic_code.of_string expected_code_text with
            | Some value -> Ok value
            | None ->
                fail "invalid-expected-code" expected_code_text
                  "verified native diagnostic code is not a valid R2 code"
          in
          let* expected_span =
            match
              R2.Span.make ~line_start ~column_start ~line_end ~column_end
            with
            | Some value -> Ok value
            | None ->
                fail "invalid-expected-span" language
                  "verified native diagnostic span is out of range"
          in
          let positive_source_bytes =
            match mutant with
            | Mutate_source_bytes -> xor_first raw_positive_source
            | _ -> raw_positive_source
          in
          let* positive_path =
            match logical_to_r2_path (D1.Entry.logical_source positive_entry) with
            | Some path ->
                (match mutant with
                | Mutate_source_path -> Ok (path ^ ".mutant.pascard")
                | _ -> Ok path)
            | None ->
                fail "invalid-evidence-path" (D1.Entry.logical_source positive_entry)
                  "logical source is not root-id:relative-path"
          in
          let* invalid_path =
            match logical_to_r2_path (D1.Entry.logical_source invalid_entry) with
            | Some path -> Ok path
            | None ->
                fail "invalid-evidence-path" (D1.Entry.logical_source invalid_entry)
                  "logical source is not root-id:relative-path"
          in
          let* source = capture_file generation positive_path positive_source_bytes in
          let* invalid_file =
            capture_file generation invalid_path invalid_source_bytes
          in
          let observed_code, observed_span =
            let code = Evidence.Family_diagnostic_v1.code diagnostic in
            let span = Evidence.Family_diagnostic_v1.span diagnostic in
            match mutant with
            | Mutate_diagnostic_code ->
                ( Option.get (R2.Diagnostic_code.of_string "MUTANT-E0001"),
                  span )
            | Mutate_diagnostic_span ->
                ( code,
                  Option.get
                    (R2.Span.make ~line_start:1 ~column_start:1 ~line_end:1
                       ~column_end:2) )
            | _ -> (code, span)
          in
          let* invalid_source =
            match
              R2.Invalid_source.capture ~file:invalid_file
                ~expected_code ~expected_span ~observed_code ~observed_span
            with
            | Ok value -> Ok value
            | Error error ->
                fail
                  (R2.string_of_error_code (R2.error_code error))
                  invalid_path (R2.error_message error)
          in
          let* pretty_uplc =
            match mutant with
            | Missing_pretty ->
                fail "missing-artifact" "out.uplc"
                  "positive route is missing a required artifact"
            | Empty_pretty ->
                capture_file generation "artifacts/out.uplc" (Bytes.create 0)
            | Borrow_pretty bytes ->
                capture_file generation "artifacts/out.uplc" bytes
            | _ -> capture_artifact generation positive D1.Uplc "out.uplc"
          in
          let* compact_uplc =
            capture_artifact generation positive D1.Compact_uplc "out.compact.uplc"
          in
          let* source_map =
            capture_artifact generation positive D1.Source_map "out.uplc.map"
          in
          let* fingerprint =
            capture_artifact generation positive D1.Fingerprint "out.fingerprint"
          in
          let* blueprint_file =
            match mutant with
            | Stub_blueprint ->
                let stub =
                  Bytes.of_string
                    {|{"validators":[{"compiledCode":"00"}],"compiledCodeStub":true,"buildFingerprint":"stub"}|}
                in
                capture_file generation "artifacts/out.blueprint" stub
            | _ -> capture_artifact generation positive D1.Blueprint "out.blueprint"
          in
          let* () =
            validate_blueprint
              ~fingerprint:(R2.File_fact.bytes fingerprint)
              (R2.File_fact.bytes blueprint_file)
          in
          let* candidate =
            match
              R2.Candidate.create ~generation ~source ~invalid_source ~pretty_uplc
                ~compact_uplc ~source_map ~fingerprint
                ~blueprint:(R2.Optional_file.present blueprint_file)
            with
            | Ok value -> Ok value
            | Error error ->
                fail
                  (R2.string_of_error_code (R2.error_code error))
                  "$candidate" (R2.error_message error)
          in
          let* artifact_receipt =
            match R2.accept accepted_r1 candidate with
            | Ok value -> Ok value
            | Error error ->
                fail
                  (R2.string_of_error_code (R2.error_code error))
                  "$r2" (R2.error_message error)
          in
          let* required =
            match required_vectors route_profile_id with
            | Some value -> Ok value
            | None ->
                fail "cardinality-unfrozen"
                  (Evidence.Route_profile_id.to_string route_profile_id)
                  "this route has no frozen exact runtime-vector authority"
          in
          let expected_by_id = Hashtbl.create (Array.length required) in
          Array.iter
            (fun (id, expected) -> Hashtbl.replace expected_by_id id expected)
            required;
          let live_pluc_version =
            match resolve_pluc () with
            | Ok (_, version) -> Some version
            | Error _ -> None
          in
          let seen = Hashtbl.create (Array.length retained_observations) in
          let rec seal_vectors index acc =
            if index = Array.length retained_observations then Ok (List.rev acc)
            else
              let observation = retained_observations.(index) in
              if Hashtbl.mem seen observation.vector_id then
                fail "duplicate-vector" observation.vector_id
                  "retained observations repeat a vector id"
              else if not (Hashtbl.mem expected_by_id observation.vector_id) then
                fail "unexpected-vector" observation.vector_id
                  "observation is not in the census-required set"
              else if not (String.equal observation.tool_name "pluc") then
                fail "tool-name-mismatch" observation.vector_id observation.tool_name
              else if
                match observation.tool_version, live_pluc_version with
                | Some observed, Some live -> not (String.equal observed live)
                | _ -> true
              then
                fail "tool-version-mismatch" observation.vector_id
                  "observed tool version is not the live PluC version"
              else
                let expected = Hashtbl.find expected_by_id observation.vector_id in
                Hashtbl.add seen observation.vector_id ();
                let observed_input_digest =
                  c32_input_digest observation.input_bytes
                in
                if
                  not
                    (String.equal observed_input_digest
                       observation.expected_input_sha256)
                then
                  fail "retained-input-digest-mismatch" observation.vector_id
                    "observed C32 input digest does not match the frozen input_sha256"
                else if
                  not
                    (Bytes.equal observation.context_bytes
                       observation.expected_context_bytes)
                then
                  fail "retained-context-bytes-mismatch" observation.vector_id
                    "observed PluC context bytes do not match the frozen argv"
                else
                let* input =
                  exact generation observation.vector_id R3.Retained_input
                    observation.input_bytes
                in
                let* context =
                  exact generation observation.vector_id R3.Script_context
                    observation.context_bytes
                in
                let* tool =
                  capture_tool generation observation.vector_id
                    observation.tool_name observation.tool_version
                in
                match R3.Vector_id.of_string observation.vector_id with
                | None ->
                    fail "invalid-vector-id" observation.vector_id
                      "vector id is not a valid nominal"
                | Some id ->
                    (match
                       R3.Vector.seal artifact_receipt ~id
                         ~purpose:(Evidence.Identity.purpose identity)
                         ~route_profile_id ~input ~context ~expected
                         ~actual:(r3_actual observation.actual) ~tool
                     with
                    | Ok vector -> seal_vectors (index + 1) (vector :: acc)
                    | Error error ->
                        fail
                          (R3.string_of_error_code (R3.error_code error))
                          observation.vector_id (R3.error_message error))
          in
          let* vectors = seal_vectors 0 [] in
          if Hashtbl.length seen <> Array.length required then
            fail "missing-vector" "$vectors"
              "retained observations omit a census-required vector"
          else
            let ordered =
              List.sort
                (fun left right ->
                  String.compare
                    (R3.Vector_id.to_string (R3.Vector.id left))
                    (R3.Vector_id.to_string (R3.Vector.id right)))
                vectors
              |> Array.of_list
            in
            let* complete =
              match R3.Complete_set.seal artifact_receipt ordered with
              | Ok value -> Ok value
              | Error error ->
                  fail
                    (R3.string_of_error_code (R3.error_code error))
                    "$complete-set" (R3.error_message error)
            in
            let pretty_bytes = R2.File_fact.bytes pretty_uplc in
            let pluc_program = executable_on_path "pluc" in
            let raw_flat, validated_flat =
              match pluc_program with
              | None ->
                  ( None,
                    Some "pluc is not an executable on PATH" )
              | Some program ->
                  (match observe_flat ~pluc:program ~uplc_bytes:pretty_bytes with
                  | Error message -> (None, Some message)
                  | Ok bytes ->
                      (match validate_flat ~pluc:program ~flat_bytes:bytes with
                      | Ok () -> (Some bytes, None)
                      | Error message -> (Some bytes, Some message)))
            in
            let rec r4_facts index acc =
              if index = Array.length ordered then Ok (List.rev acc |> Array.of_list)
              else
                let vector = ordered.(index) in
                let* tool =
                  match
                    R4.Tool.capture vector
                      ~name:(R3.Tool.name (R3.Vector.tool vector))
                      ~version:(R3.Tool.version (R3.Vector.tool vector))
                      ~state:R4.Available
                  with
                  | Ok value -> Ok value
                  | Error error ->
                      fail
                        (R4.string_of_error_code (R4.error_code error))
                        (R3.Vector_id.to_string (R3.Vector.id vector))
                        (R4.error_message error)
                in
                let* cost =
                  match
                    R4.Cost.capture vector ~state:R4.Uncosted ~cpu:None
                      ~memory:None ~ledger_era:None ~cost_model_sha256:None
                      ~reason:(Some (uncosted_reason ())) ~tool
                  with
                  | Ok value -> Ok value
                  | Error error ->
                      fail
                        (R4.string_of_error_code (R4.error_code error))
                        (R3.Vector_id.to_string (R3.Vector.id vector))
                        (R4.error_message error)
                in
                let* raw =
                  match raw_flat with
                  | Some bytes ->
                      serialization generation vector tool R4.Raw_flat R4.Observed
                        (Some bytes) None
                  | None ->
                      serialization generation vector tool R4.Raw_flat
                        R4.Serialization_unavailable None
                        (Some
                           (unavailable_reason
                              (Option.value validated_flat
                                 ~default:"pluc flat encode was not observed")))
                in
                let* validated =
                  match raw_flat, validated_flat with
                  | Some bytes, None ->
                      serialization generation vector tool R4.Validated_flat
                        R4.Observed (Some bytes) None
                  | Some _, Some message ->
                      serialization generation vector tool R4.Validated_flat
                        R4.Serialization_unavailable None
                        (Some (unavailable_reason message))
                  | None, reason ->
                      serialization generation vector tool R4.Validated_flat
                        R4.Serialization_unavailable None
                        (Some
                           (unavailable_reason
                              (Option.value reason
                                 ~default:"pluc flat encode was not observed")))
                in
                let* double_cbor =
                  serialization generation vector tool R4.Double_cbor
                    R4.Serialization_unavailable None
                    (Some (double_cbor_reason ()))
                in
                match
                  R4.Accepted.seal vector ~cost ~raw_flat:raw
                    ~validated_flat:validated ~double_cbor
                with
                | Ok fact -> r4_facts (index + 1) (fact :: acc)
                | Error error ->
                    fail
                      (R4.string_of_error_code (R4.error_code error))
                      (R3.Vector_id.to_string (R3.Vector.id vector))
                      (R4.error_message error)
            in
            let* facts = r4_facts 0 [] in
            match D3_input.seal artifact_receipt complete facts with
            | Ok publication_input ->
                Ok
                  { route_profile_id; artifact_receipt; publication_input }
            | Error error ->
                fail
                  (D3_input.string_of_error_code (D3_input.error_code error))
                  "$d3-input" (D3_input.error_message error)

let publish_bundle ~destination_parent ~destination_leaf ~bundle ~run =
  match
    D3.publish ~destination_parent ~destination_leaf
      ~evidence:bundle.publication_input ~run
  with
  | Ok publication -> Ok publication
  | Error error ->
      fail (D3.error_code error) (D3.error_location error) (D3.error_message error)
