(** Native PasCard flagship artifact and cost honesty envelopes. *)

module Arts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Process = Flagship_process

type flagship = Fc01 | Fc03 | Fc05
type expectation = Accept | Reject
type metric = Measured_bytes of int | Unavailable_bytes of string

type source_map_metrics = {
  byte_count : int;
  source_count : int;
  name_count : int;
  decoded_vlq_segments : int;
}

type source_map_status =
  | Source_map_present of source_map_metrics
  | Source_map_unavailable of string
  | Source_map_invalid of string

type artifact_metrics = {
  pretty_text_bytes : metric;
  compact_text_bytes : metric;
  flat_bytes : metric;
  double_cbor_bytes : metric;
  source_map : source_map_status;
}

type ceiling_status =
  | Within_ceiling
  | Ceiling_exceeded of { observed : int; ceiling : int }
  | Ceiling_unavailable of string

type ceilings = {
  pretty_text : int;
  compact_text : int;
  flat : int;
  double_cbor : int;
}

type ceiling_checks = {
  pretty_text : ceiling_status;
  compact_text : ceiling_status;
  flat : ceiling_status;
  double_cbor : ceiling_status;
}

type observation =
  | Observed_accept
  | Observed_reject of string
  | Observed_evaluation_error of string

type pluc_cost =
  | Measured_cost of { cpu : int; memory : int }
  | Uncosted of string

type available_report = {
  flagship : flagship;
  scenario : string;
  route : string;
  residual_mode : string;
  residual_stamp : string;
  expected : expectation;
  observed : observation;
  agreement : bool;
  artifact : artifact_metrics;
  build_fingerprint : string;
  ceilings : ceilings;
  ceiling_checks : ceiling_checks;
  fixture_script_context_data : string;
  pluc_version : string option;
  supported_plc_target : string;
  plutus_version : string;
  purpose : string;
  provisional_units : string;
  cost : pluc_cost;
}

type unavailable_report = {
  flagship : flagship;
  scenario : string;
  reason : string;
}

type report =
  | Native_report of available_report
  | Unavailable_report of unavailable_report

let fc01_source =
  "program CanonicalClaim;\n"
  ^ "begin\n"
  ^ "  require Context.Tx.SignedBy(ben);\n"
  ^ "  require Context.Validity.StartsAtOrAfter(1000);\n"
  ^ "  require Context.Tx.ValuePaidToAtLeast(ben, 40);\n"
  ^ "  accept\n"
  ^ "end.\n"

let fc03_source =
  "program CanonicalThreshold;\n"
  ^ "begin\n"
  ^ "  require Context.Tx.SignerCountAtLeast(2, a1, a2, a3);\n"
  ^ "  accept\n"
  ^ "end.\n"

let flagship_name = function Fc01 -> "FC01" | Fc03 -> "FC03" | Fc05 -> "FC05"
let expectation_name = function Accept -> "accept" | Reject -> "reject"
let residual_route = "normal-parser-ast-lower"

let observation_name = function
  | Observed_accept -> "accept"
  | Observed_reject _ -> "reject"
  | Observed_evaluation_error _ -> "evaluation-error"

let source_map_gap =
  "normal parser→AST→lower canonical residual route does not emit a source map "
  ^ "(shared residual predicate builder sets emit_source_map=false)"

let json_field name fields =
  let rec loop = function
    | [] -> None
    | (key, value) :: rest ->
        if String.equal key name then Some value else loop rest
  in
  loop fields

let json_string_array name fields =
  match json_field name fields with
  | Some (`List values) ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | `String value :: rest -> collect (value :: acc) rest
        | _ -> Error (name ^ " must contain only strings")
      in
      collect [] values
  | Some _ -> Error (name ^ " must be an array")
  | None -> Error ("source map is missing " ^ name)

let base64_vlq_value = function
  | 'A' .. 'Z' as c -> Some (Char.code c - Char.code 'A')
  | 'a' .. 'z' as c -> Some (Char.code c - Char.code 'a' + 26)
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0' + 52)
  | '+' -> Some 62
  | '/' -> Some 63
  | _ -> None

let decode_vlq_segment segment =
  let length = String.length segment in
  let max_vlq_raw = 4294967295L in
  let rec one index shift raw =
    if index >= length then Error "unterminated VLQ value"
    else
      match base64_vlq_value segment.[index] with
      | None -> Error "invalid base64 VLQ character"
      | Some value ->
          let continuation = value land 32 <> 0 in
          let next = index + 1 in
          let payload = Int64.of_int (value land 31) in
          if shift > 60 then Error "VLQ value has excessive shift"
          else if payload > Int64.shift_right_logical max_vlq_raw shift then
            Error "VLQ value overflows Int64"
          else
            let contribution = Int64.shift_left payload shift in
            if raw > Int64.sub max_vlq_raw contribution then
              Error "VLQ value overflows bounded source-map integer"
            else
              let raw = Int64.add raw contribution in
              if continuation && shift >= 60 then
                Error "VLQ value has excessive shift"
              else if continuation then one next (shift + 5) raw
              else
                let magnitude = Int64.shift_right_logical raw 1 in
                let decoded =
                  if Int64.logand raw 1L = 0L then magnitude
                  else Int64.neg magnitude
                in
                Ok (decoded, next)
  in
  let rec all index acc =
    if index = length then Ok (List.rev acc)
    else
      match one index 0 0L with
      | Error _ as error -> error
      | Ok (value, next) -> all next (value :: acc)
  in
  all 0 []

let add_index ~kind ~limit current delta =
  if delta > 0L && current > Int64.sub Int64.max_int delta then
    Error (kind ^ " index overflows Int64")
  else if delta < 0L && current < Int64.sub Int64.min_int delta then
    Error (kind ^ " index overflows Int64")
  else
    let next = Int64.add current delta in
    if next < 0L then Error (kind ^ " index became negative")
    else if next >= Int64.of_int limit then
      Error (Printf.sprintf "%s index %Ld is outside 0..%d" kind next (limit - 1))
    else Ok next

let validate_mappings ~source_count ~name_count mappings =
  let lines = String.split_on_char ';' mappings in
  let rec validate_lines count source_index name_index = function
    | [] -> Ok count
    | line :: rest ->
        let segments = String.split_on_char ',' line in
        let rec validate_segments count source_index name_index = function
          | [] -> Ok (count, source_index, name_index)
          | "" :: more -> validate_segments count source_index name_index more
          | segment :: more -> (
              match decode_vlq_segment segment with
              | Error message -> Error ("invalid mappings segment: " ^ message)
              | Ok values ->
                  let arity = List.length values in
                  if arity = 1 || arity = 4 || arity = 5 then
                    match values with
                    | _generated :: source_delta :: _ -> (
                        match
                          add_index ~kind:"source" ~limit:source_count source_index
                            source_delta
                        with
                        | Error _ as error -> error
                        | Ok source_index ->
                            if arity = 5 then
                              (match values with
                              | _generated :: _source_delta :: _line_delta :: _column_delta
                                :: name_delta :: [] -> (
                                  match
                                    add_index ~kind:"name" ~limit:name_count name_index
                                      name_delta
                                  with
                                  | Error _ as error -> error
                                  | Ok name_index ->
                                      validate_segments (count + 1) source_index
                                        name_index more)
                              | _ -> Error "invalid five-field VLQ segment")
                            else validate_segments (count + 1) source_index name_index more)
                    | _ -> validate_segments (count + 1) source_index name_index more
                  else
                    Error
                      (Printf.sprintf
                         "invalid mappings segment arity %d (expected 1, 4, or 5)"
                         arity))
        in
        (match validate_segments count source_index name_index segments with
        | Error _ as error -> error
        | Ok (next, source_index, name_index) ->
            validate_lines next source_index name_index rest)
  in
  validate_lines 0 0L 0L lines

let validate_source_map_v3 text =
  try
    match Yojson.Safe.from_string text with
    | `Assoc fields -> (
        match json_field "version" fields with
        | Some (`Int 3) -> (
            match
              (json_string_array "sources" fields,
               json_string_array "names" fields,
               json_field "mappings" fields)
            with
            | Ok sources, Ok names, Some (`String mappings) -> (
                match
                  validate_mappings ~source_count:(List.length sources)
                    ~name_count:(List.length names) mappings
                with
                | Ok decoded_vlq_segments ->
                    Ok
                      {
                        byte_count = String.length text;
                        source_count = List.length sources;
                        name_count = List.length names;
                        decoded_vlq_segments;
                      }
                | Error _ as error -> error)
            | Error message, _, _ | _, Error message, _ -> Error message
            | _, _, Some _ -> Error "source map mappings must be a string"
            | _, _, None -> Error "source map is missing mappings")
        | Some _ -> Error "source map version must be integer 3"
        | None -> Error "source map is missing version")
    | _ -> Error "source map must be a JSON object"
  with Yojson.Json_error message -> Error ("invalid source map JSON: " ^ message)

let source_map_status = function
  | None -> Source_map_unavailable source_map_gap
  | Some text -> (
      match validate_source_map_v3 text with
      | Ok metrics -> Source_map_present metrics
      | Error message -> Source_map_invalid message)

let string_contains text needle =
  let n = String.length needle in
  let rec loop index =
    if index + n > String.length text then false
    else if String.sub text index n = needle then true
    else loop (index + 1)
  in
  if n = 0 then true else loop 0

let flat_encode ?(command = "pluc") ?(timeout_seconds = 5.0) uplc_text =
  let input_path = ref None in
  let cleanup () = Option.iter (fun path -> try Sys.remove path with Sys_error _ -> ()) !input_path in
  Fun.protect ~finally:cleanup (fun () ->
      try
        input_path := Some (Filename.temp_file "pascard_flagship_uplc_" ".uplc");
        match !input_path with
        | None -> Error "pluc flat input unavailable: temporary path allocation failed"
        | Some input_path ->
            Out_channel.with_open_bin input_path (fun channel ->
                Out_channel.output_string channel uplc_text);
            let result =
              Process.run ~timeout_seconds ~command
                [| command; "--echo"; "--output-format"; "flat"; input_path |]
            in
            match result.status with
            | Process.Process_output_limit reason ->
                Error ("pluc flat encode output limit exceeded (" ^ reason ^ ")")
            | _ -> (
                match result.stdout with
                | Error reason -> Error ("pluc flat output read failed: " ^ reason)
                | Ok stdout when Bytes.length stdout = 0 ->
                    Error
                      (if result.timed_out then
                         Printf.sprintf "pluc flat encode timed out (%s)"
                           (Process.status_description result.status)
                       else
                         Printf.sprintf "pluc flat encode unavailable (%s)"
                           (Process.status_description result.status))
                | Ok stdout -> (
                    match result.status with
                    | Process.Process_exited 0 -> Ok stdout
                    | _ ->
                        Error
                          (Printf.sprintf "pluc flat encode failed (%s)"
                             (Process.status_description result.status))))
      with Sys_error message -> Error ("pluc flat input unavailable: " ^ message))

let cost_line line =
  let length = String.length line in
  let is_ws = function ' ' | '\t' | '\r' -> true | _ -> false in
  let rec trim_start index =
    if index < length && is_ws line.[index] then trim_start (index + 1)
    else index
  in
  let rec trim_end index =
    if index > 0 && is_ws line.[index - 1] then trim_end (index - 1) else index
  in
  let start = trim_start 0 in
  let finish = trim_end length in
  let index = ref start in
  let take literal =
    let literal_length = String.length literal in
    if !index + literal_length <= finish
       && String.sub line !index literal_length = literal
    then (
      index := !index + literal_length;
      true)
    else false
  in
  let skip_ws () =
    while !index < finish && (line.[!index] = ' ' || line.[!index] = '\t') do
      index := !index + 1
    done
  in
  let unsigned_int () =
    let number_start = !index in
    let value = ref 0 in
    let overflow = ref false in
    let rec digits () =
      if !index < finish then
        match line.[!index] with
        | '0' .. '9' as digit ->
            let digit = Char.code digit - Char.code '0' in
            if !value > (max_int - digit) / 10 then overflow := true;
            if not !overflow then value := (!value * 10) + digit;
            index := !index + 1;
            digits ()
        | _ -> ()
    in
    digits ();
    if !index = number_start || !overflow then None else Some !value
  in
  if not (take "({cpu:") then None
  else (
    skip_ws ();
    match unsigned_int () with
    | None -> None
    | Some cpu ->
        skip_ws ();
        if not (take "|") then None
        else (
          skip_ws ();
          if not (take "mem:") then None
          else (
            skip_ws ();
            match unsigned_int () with
            | None -> None
            | Some memory ->
                skip_ws ();
                if take "})" && !index = finish then Some (cpu, memory)
                else None)))

let cost_from_output text =
  let lines = String.split_on_char '\n' text in
  let rec find = function
    | [] -> None
    | line :: rest ->
        match cost_line line with Some cost -> Some cost | None -> find rest
  in
  find lines

let parse_cost_line = cost_from_output

let cost_from_process ~status ~stdout =
  match cost_from_output (Bytes.to_string stdout) with
  | Some (cpu, memory) -> Measured_cost { cpu; memory }
  | None ->
      Uncosted
        (Printf.sprintf "pluc emitted no complete cost line (%s)"
           (Process.status_description status))

let cost_with_data ?(command = "pluc") ?(timeout_seconds = 5.0) ~data uplc_text =
  let input_path = ref None in
  let cleanup () = Option.iter (fun path -> try Sys.remove path with Sys_error _ -> ()) !input_path in
  Fun.protect ~finally:cleanup (fun () ->
      try
        input_path := Some (Filename.temp_file "pascard_flagship_cost_" ".uplc");
        match !input_path with
        | None -> Uncosted "pluc cost input unavailable: temporary path allocation failed"
        | Some input_path ->
            Out_channel.with_open_bin input_path (fun channel ->
                Out_channel.output_string channel uplc_text);
            let result =
              Process.run ~timeout_seconds ~command
                [| command; "--costs-stdout"; "--arg"; data; input_path |]
            in
            if result.timed_out then Uncosted "pluc cost evaluation timed out"
            else
              match result.status with
              | Process.Process_output_limit reason ->
                  Uncosted ("pluc cost output limit exceeded (" ^ reason ^ ")")
              | _ -> (
                  match result.stdout with
                  | Error reason -> Uncosted ("pluc cost stdout read failed: " ^ reason)
                  | Ok stdout -> cost_from_process ~status:result.status ~stdout)
      with Sys_error message -> Uncosted ("pluc cost input unavailable: " ^ message))

let replace_all text needle replacement =
  let needle_length = String.length needle in
  let buffer = Buffer.create (String.length text) in
  let rec loop index =
    if index >= String.length text then ()
    else if
      index + needle_length <= String.length text
      && String.sub text index needle_length = needle
    then (
      Buffer.add_string buffer replacement;
      loop (index + needle_length))
    else (
      Buffer.add_char buffer text.[index];
      loop (index + 1))
  in
  loop 0;
  Buffer.contents buffer

let pluc_data_argument fixture_data =
  let printed =
    Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data fixture_data
  in
  List.fold_left
    (fun text (lower, upper) -> replace_all text lower upper)
    printed
    [
      ("(constr ", "(Constr ");
      ("(map ", "(Map ");
      ("(list ", "(List ");
      ("(i ", "(I ");
      ("(b ", "(B ");
    ]

let pluc_info ?(command = "pluc") () =
  let result = Process.run ~command [| command; "--version" |] in
  match (result.stdout, result.stderr) with
  | Ok stdout, Ok stderr ->
      let text = Bytes.to_string stdout ^ Bytes.to_string stderr in
      let lines = String.split_on_char '\n' text in
      let rec version = function
        | [] -> None
        | line :: rest ->
            if String.length line >= 13 && String.sub line 0 13 = "pluc version "
            then Some (String.sub line 13 (String.length line - 13))
            else version rest
      in
      (version lines, if string_contains text "1.1.0" then "1.1.0" else "unavailable")
  | Error _, _ | _, Error _ -> (None, "unavailable")

let inspect_artifact (arts : Arts.t) =
  let compact_text_bytes =
    match arts.uplc_compact_text with
    | Some text -> Measured_bytes (String.length text)
    | None -> Unavailable_bytes "artifact has no compact UPLC text"
  in
  {
    pretty_text_bytes = Measured_bytes (String.length arts.uplc_text);
    compact_text_bytes;
    flat_bytes = Unavailable_bytes "flat serialization not run";
    double_cbor_bytes = Unavailable_bytes "double-CBOR serialization not run";
    source_map = source_map_status arts.source_map_v3;
  }

let metric_with_flat (artifact : Arts.t) ~command =
  match flat_encode ~command artifact.uplc_text with
  | Error reason ->
      ({
         (inspect_artifact artifact) with
         flat_bytes = Unavailable_bytes reason;
         double_cbor_bytes = Unavailable_bytes reason;
       }, None)
  | Ok flat ->
      let wrapped_hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
      let double_cbor_bytes =
        if String.length wrapped_hex mod 2 = 0 then
          Measured_bytes (String.length wrapped_hex / 2)
        else Unavailable_bytes "double-CBOR wrapper returned odd-length hex"
      in
      ({
         (inspect_artifact artifact) with
         flat_bytes = Measured_bytes (Bytes.length flat);
         double_cbor_bytes;
       }, Some flat)

let ceiling_for : flagship -> ceilings option = function
  | Fc01 -> Some { pretty_text = 30000; compact_text = 5000; flat = 600; double_cbor = 620 }
  | Fc03 -> Some { pretty_text = 18000; compact_text = 3500; flat = 450; double_cbor = 470 }
  | Fc05 -> None

let check_ceiling_status ~ceiling = function
  | Measured_bytes observed when observed <= ceiling -> Within_ceiling
  | Measured_bytes observed -> Ceiling_exceeded { observed; ceiling }
  | Unavailable_bytes reason -> Ceiling_unavailable reason

let ceiling_checks (ceilings : ceilings) (artifact : artifact_metrics) =
  {
    pretty_text = check_ceiling_status ~ceiling:ceilings.pretty_text artifact.pretty_text_bytes;
    compact_text = check_ceiling_status ~ceiling:ceilings.compact_text artifact.compact_text_bytes;
    flat = check_ceiling_status ~ceiling:ceilings.flat artifact.flat_bytes;
    double_cbor = check_ceiling_status ~ceiling:ceilings.double_cbor artifact.double_cbor_bytes;
  }

let admit_artifact artifact =
  match artifact.source_map with
  | Source_map_invalid reason ->
      Error ("native artifact has a malformed present source map: " ^ reason)
  | Source_map_present _ | Source_map_unavailable _ -> Ok ()

let expected_agreement expected observed =
  match (expected, observed) with
  | Accept, Observed_accept -> true
  | Reject, Observed_reject _ -> true
  | _ -> false

let verify_plan flagship program =
  match (flagship, Lower.lower_program program) with
  | Fc01,
    Ok
      (Lower.Cardano
        (Lower.Scalar
          { signers = [ "ben" ]; deadline = Some 1000; paid = Some ("ben", 40) })) ->
      Ok ()
  | Fc03,
    Ok
      (Lower.Cardano
        (Lower.Threshold
          { threshold = 2; authorized = [ "a1"; "a2"; "a3" ] })) ->
      Ok ()
  | Fc01, Ok _ -> Error "FC01 source lowered to a non-exact native Scalar plan"
  | Fc03, Ok _ -> Error "FC03 source lowered to a non-exact native Threshold plan"
  | Fc05, _ -> Error "FC05 has no native canonical plan"
  | _, Error message -> Error ("native lower proof failed: " ^ message)

let verify_exact_ast flagship (program : Ast.program) =
  let common_metadata_ok =
    program.params = [ "ctx" ]
    && Option.is_none program.purpose
    && Option.is_none program.spending_view
    && Option.is_none program.redeemer
    && Option.is_none program.schema
    && program.types = []
    && program.functions = []
  in
  if not common_metadata_ok then Error "native AST has unexpected metadata"
  else
    match flagship with
    | Fc01 -> (
        match program with
        | { name = "CanonicalClaim";
            body =
              Ast.Seq
                ( Ast.Require_cardano
                    (Ast.Cardano_signed_by "ben"),
                  Ast.Seq
                    ( Ast.Require_cardano
                        (Ast.Cardano_validity_starts_at_or_after 1000),
                      Ast.Seq
                        ( Ast.Require_cardano
                            (Ast.Cardano_value_paid_to_at_least ("ben", 40)),
                          Ast.Accept ) ) ) ; _ } -> Ok ()
        | _ -> Error "FC01 parser did not produce the exact canonical AST")
    | Fc03 -> (
        match program with
        | { name = "CanonicalThreshold";
            body =
              Ast.Seq
                ( Ast.Require_cardano
                    (Ast.Cardano_signer_count_at_least
                       (2, [ "a1"; "a2"; "a3" ])),
                  Ast.Accept ) ; _ } -> Ok ()
        | _ -> Error "FC03 parser did not produce the exact canonical AST")
    | Fc05 -> Error "FC05 has no native canonical AST"

let evaluate artifact fixture_data =
  match Eval.evaluate_validator_with_data artifact fixture_data with
  | result when Eval.is_unit_success result -> Observed_accept
  | Eval.Failure message -> Observed_reject message
  | Eval.Unsupported message -> Observed_evaluation_error message
  | Eval.Success _ ->
      Observed_evaluation_error "reference evaluator returned a non-unit success"

let measure ~flagship ~scenario ~expected ~source ~fixture_data =
  match flagship with
  | Fc05 -> Error "FC05 is unavailable; use unavailable_fc05"
  | Fc01 | Fc03 ->
      let canonical =
        match flagship with Fc01 -> fc01_source | Fc03 -> fc03_source | Fc05 -> ""
      in
      if not (String.equal source canonical) then
        Error
          (Printf.sprintf "%s requires its exact canonical source"
             (flagship_name flagship))
      else
        match Parse.of_string source with
        | Error message -> Error ("native parser proof failed: " ^ message)
        | Ok program ->
            match verify_exact_ast flagship program with
            | Error message -> Error message
            | Ok () ->
                match verify_plan flagship program with
                | Error message -> Error message
                | Ok () ->
                    let outcome = Smoke.compile_program program in
                    if Diagnostic.has_error outcome.Compile.diagnostics then
                      Error
                        ("native Smoke.compile_program diagnostics: "
                        ^ String.concat "; "
                            (List.map Diagnostic.to_string outcome.Compile.diagnostics))
                    else
                      match outcome.Compile.artifacts with
                      | None ->
                          Error "native Smoke.compile_program produced no artifact"
                      | Some artifact ->
                          (match artifact.residual_mode with
                          | None ->
                              Error
                                (Printf.sprintf
                                   "%s normal route artifact has no residual mode"
                                   (flagship_name flagship))
                          | Some mode ->
                              if mode <> Arts.Residual then
                                Error
                                  (Printf.sprintf
                                     "%s normal route artifact mode is %s, expected Residual"
                                     (flagship_name flagship)
                                     (Arts.string_of_residual_mode mode))
                              else
                                let residual_mode = Arts.string_of_residual_mode mode in
                                let residual_stamp = Arts.cli_stamp_of_residual_mode mode in
                                let route = residual_route in
                                let initial_metrics = inspect_artifact artifact in
                                match admit_artifact initial_metrics with
                                | Error message -> Error message
                                | Ok () ->
                                    let artifact_metrics, _flat =
                                      metric_with_flat artifact ~command:"pluc"
                                    in
                                    match ceiling_for flagship with
                                    | None -> Error "native flagship has no admitted ceiling"
                                    | Some ceilings ->
                                        let fixture_script_context_data =
                                          pluc_data_argument fixture_data
                                        in
                                        let observed = evaluate artifact fixture_data in
                                        let cost =
                                          cost_with_data ~data:fixture_script_context_data
                                            artifact.uplc_text
                                        in
                                        let pluc_version, supported_plc_target =
                                          pluc_info ()
                                        in
                                        Ok
                                          (Native_report
                                             {
                                               flagship;
                                               scenario;
                                               route;
                                               residual_mode;
                                               residual_stamp;
                                               expected;
                                               observed;
                                               agreement = expected_agreement expected observed;
                                               artifact = artifact_metrics;
                                               build_fingerprint = artifact.build_fingerprint;
                                               ceilings;
                                               ceiling_checks = ceiling_checks ceilings artifact_metrics;
                                               fixture_script_context_data;
                                               pluc_version;
                                               supported_plc_target;
                                               plutus_version = "Plutus V3";
                                               purpose = "spending";
                                               provisional_units =
                                                 "provisional PluC exunits (not final ledger budget)";
                                               cost;
                                             }))

let unavailable_fc05 ~scenario =
  Unavailable_report
    {
      flagship = Fc05;
      scenario;
      reason =
        "FC05 unavailable: canonical cardano_predicate/cardano_plan has no "
        ^ "redeemer action dispatch or claim/cancel branch representation; "
        ^ "require-tx helpers and host-fold examples are not native FC05; "
        ^ "route/stamp, artifact sizes, costs, and ceilings are intentionally absent";
    }

type json =
  | J_string of string
  | J_int of int
  | J_bool of bool
  | J_null
  | J_object of (string * json) list

let escaped_string s =
  let buffer = Buffer.create (String.length s + 8) in
  Buffer.add_char buffer '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buffer "\\\""
      | '\\' -> Buffer.add_string buffer "\\\\"
      | '\n' -> Buffer.add_string buffer "\\n"
      | '\r' -> Buffer.add_string buffer "\\r"
      | '\t' -> Buffer.add_string buffer "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buffer (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buffer c)
    s;
  Buffer.add_char buffer '"';
  Buffer.contents buffer

let rec json_to_string = function
  | J_string value -> escaped_string value
  | J_int value -> string_of_int value
  | J_bool value -> if value then "true" else "false"
  | J_null -> "null"
  | J_object fields ->
      let field (name, value) = escaped_string name ^ ":" ^ json_to_string value in
      "{" ^ String.concat "," (List.map field fields) ^ "}"

let metric_json = function
  | Measured_bytes bytes -> J_object [ ("status", J_string "measured"); ("bytes", J_int bytes) ]
  | Unavailable_bytes reason ->
      J_object [ ("status", J_string "unavailable"); ("reason", J_string reason) ]

let source_map_json = function
  | Source_map_present metrics ->
      J_object
        [ ("status", J_string "present"); ("bytes", J_int metrics.byte_count);
          ("sources", J_int metrics.source_count); ("names", J_int metrics.name_count);
          ("decoded_vlq_segments", J_int metrics.decoded_vlq_segments) ]
  | Source_map_unavailable reason ->
      J_object [ ("status", J_string "unavailable"); ("reason", J_string reason) ]
  | Source_map_invalid reason ->
      J_object [ ("status", J_string "invalid"); ("reason", J_string reason) ]

let observation_json = function
  | Observed_accept -> J_object [ ("status", J_string "accept") ]
  | Observed_reject reason ->
      J_object [ ("status", J_string "reject"); ("reason", J_string reason) ]
  | Observed_evaluation_error reason ->
      J_object [ ("status", J_string "evaluation-error"); ("reason", J_string reason) ]

let cost_json = function
  | Measured_cost { cpu; memory } ->
      J_object
        [ ("status", J_string "measured"); ("cpu", J_int cpu);
          ("memory", J_int memory);
          ("units", J_string "provisional PluC exunits (not final ledger budget)") ]
  | Uncosted reason ->
      J_object [ ("status", J_string "uncosted"); ("reason", J_string reason) ]

let ceiling_status_json = function
  | Within_ceiling -> J_object [ ("status", J_string "within") ]
  | Ceiling_exceeded { observed; ceiling } ->
      J_object
        [ ("status", J_string "exceeded"); ("observed", J_int observed);
          ("ceiling", J_int ceiling) ]
  | Ceiling_unavailable reason ->
      J_object [ ("status", J_string "unavailable"); ("reason", J_string reason) ]

let ceilings_json (ceilings : ceilings) =
  J_object
    [ ("pretty_text", J_int ceilings.pretty_text); ("compact_text", J_int ceilings.compact_text);
      ("flat", J_int ceilings.flat); ("double_cbor", J_int ceilings.double_cbor) ]

let ceiling_checks_json (checks : ceiling_checks) =
  J_object
    [ ("pretty_text", ceiling_status_json checks.pretty_text);
      ("compact_text", ceiling_status_json checks.compact_text);
      ("flat", ceiling_status_json checks.flat);
      ("double_cbor", ceiling_status_json checks.double_cbor) ]

let artifact_json artifact =
  J_object
    [ ("pretty_text", metric_json artifact.pretty_text_bytes);
      ("compact_text", metric_json artifact.compact_text_bytes);
      ("flat", metric_json artifact.flat_bytes);
      ("double_cbor", metric_json artifact.double_cbor_bytes);
      ("source_map", source_map_json artifact.source_map) ]

let native_json (report : available_report) =
  J_object
    [ ("availability", J_string "native"); ("flagship", J_string (flagship_name report.flagship));
      ("scenario", J_string report.scenario); ("route", J_string report.route);
      ("residual_mode", J_string report.residual_mode);
      ("residual_stamp", J_string report.residual_stamp);
      ("expected", J_string (expectation_name report.expected));
      ("observed", observation_json report.observed); ("agreement", J_bool report.agreement);
      ("artifact", artifact_json report.artifact);
      ("build_fingerprint", J_string report.build_fingerprint);
      ("ceilings", ceilings_json report.ceilings);
      ("ceiling_checks", ceiling_checks_json report.ceiling_checks);
      ("fixture_script_context_data", J_string report.fixture_script_context_data);
      ("pluc_version", match report.pluc_version with Some value -> J_string value | None -> J_null);
      ("supported_plc_target", J_string report.supported_plc_target);
      ("plutus_version", J_string report.plutus_version);
      ("purpose", J_string report.purpose);
      ("provisional_units", J_string report.provisional_units);
      ("cost", cost_json report.cost) ]

let unavailable_json (report : unavailable_report) =
  J_object
    [ ("availability", J_string "unavailable"); ("flagship", J_string (flagship_name report.flagship));
      ("scenario", J_string report.scenario); ("reason", J_string report.reason);
      ("artifact", J_null); ("cost", J_null); ("ceilings", J_null) ]

let to_json = function
  | Native_report report -> json_to_string (native_json report)
  | Unavailable_report report -> json_to_string (unavailable_json report)

let to_text report = "report=" ^ escaped_string (to_json report) ^ "\n"
