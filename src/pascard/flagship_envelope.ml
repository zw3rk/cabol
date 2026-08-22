(** Native PasCard flagship artifact and cost honesty envelopes.

    Since the DEBT-SURF1 de-duplication (adversarial review S5) the pluc
    envelope core — the subprocess runner and cost parsing
    ([Flagship_process]/[Measurement_tools], themselves adapters over the
    shared [Cabol_backend.Pluc_process] harness), the pluc Data-argument
    replacement, and the flat/double-CBOR size metrics — is shared with the
    other FEs through the backend; this file keeps the PasCard
    expectation/metric/report vocabulary, its fixture table and canonical
    source proofs, and the report codecs. *)

module Arts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Eval = Cabol_backend.Eval_reference
module Source_map = Cabol_backend.Source_map_v3
module U = Cabol_uplc.Uplc_ast
module Process = Flagship_process
module Pluc = Cabol_backend.Pluc_process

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

let validate_source_map_v3 text =
  match Source_map.decode ~empty_policy:Source_map.Require_nonempty text with
  | Error error -> Error (Source_map.error_to_string error)
  | Ok parsed ->
      Ok
        { byte_count = parsed.stats.byte_count;
          source_count = parsed.stats.source_count;
          name_count = parsed.stats.name_count;
          decoded_vlq_segments = parsed.stats.segment_count }

let mapped_source_map_names text =
  match Source_map.decode ~empty_policy:Source_map.Require_nonempty text with
  | Error error -> Error (Source_map.error_to_string error)
  | Ok parsed -> Ok parsed.mapped_names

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

let parse_cost_line = Measurement_tools.parse_cost_line
let flat_encode = Measurement_tools.flat_encode
let flat_encode_validated = Measurement_tools.flat_encode_validated

let cost_with_data ?command ?timeout_seconds ~data uplc_text =
  match
    Measurement_tools.cost_with_data ?command ?timeout_seconds ~data uplc_text
  with
  | Measurement_tools.Measured_cost { cpu; memory } -> Measured_cost { cpu; memory }
  | Measurement_tools.Uncosted reason -> Uncosted reason

(* pluc's Data-argument spelling. This PasCard renderer (over [pp_data],
   with the fixture argument ending up verbatim in the report's
   fixture_script_context_data field) stays FE-side so report bytes cannot
   drift; the text replacement itself is the shared backend helper. *)
let pluc_data_argument fixture_data =
  let printed =
    Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data fixture_data
  in
  List.fold_left
    (fun text (lower, upper) -> Pluc.replace_all ~needle:lower ~replacement:upper text)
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

(* The size-metric core (flat/double-CBOR wrap + parity check, optional
   text sizing) is the shared backend implementation; PasCard's
   Measured_bytes/Unavailable_bytes vocabulary is nominal, so map it at
   the seam. *)
let metric_of_size (size : Pluc.size) : metric =
  match size with
  | Pluc.Available bytes -> Measured_bytes bytes
  | Pluc.Unavailable reason -> Unavailable_bytes reason

let inspect_artifact (arts : Arts.t) =
  let compact_text_bytes =
    metric_of_size
      (Pluc.optional_text_size ~missing:"artifact has no compact UPLC text"
         arts.uplc_compact_text)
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
      let flat_size, double_cbor_size = Pluc.flat_and_double_cbor (Error reason) in
      ({
         (inspect_artifact artifact) with
         flat_bytes = metric_of_size flat_size;
         double_cbor_bytes = metric_of_size double_cbor_size;
       }, None)
  | Ok flat ->
      let flat_size, double_cbor_size = Pluc.flat_and_double_cbor (Ok flat) in
      ({
         (inspect_artifact artifact) with
         flat_bytes = metric_of_size flat_size;
         double_cbor_bytes = metric_of_size double_cbor_size;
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

let successful_artifact ~route (outcome : Compile.compile_outcome) =
  if Diagnostic.has_error outcome.Compile.diagnostics then
    Error
      (Printf.sprintf "native %s route diagnostics: %s" route
         (String.concat "; "
            (List.map Diagnostic.to_string outcome.Compile.diagnostics)))
  else
    match outcome.Compile.artifacts with
    | Some artifact -> Ok artifact
    | None ->
        Error (Printf.sprintf "native %s route produced no artifact" route)

let identical_artifact_fields (public : Arts.t) (direct : Arts.t) =
  let mismatch field =
    Error ("native public/direct artifact parity mismatch in " ^ field)
  in
  if public.uplc_program <> direct.uplc_program then mismatch "uplc_program"
  else if not (String.equal public.uplc_text direct.uplc_text) then
    mismatch "uplc_text"
  else if public.uplc_compact_text <> direct.uplc_compact_text then
    mismatch "uplc_compact_text"
  else if public.source_map_v3 <> direct.source_map_v3 then
    mismatch "source_map_v3"
  else if public.structural_report <> direct.structural_report then
    mismatch "structural_report"
  else if not (String.equal public.build_fingerprint direct.build_fingerprint) then
    mismatch "build_fingerprint"
  else if public.residual_mode <> direct.residual_mode then
    mismatch "residual_mode"
  else Ok ()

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
                    let public_outcome = Smoke.compile_source source in
                    (match
                       successful_artifact ~route:"public Smoke.compile_source"
                         public_outcome
                     with
                    | Error message -> Error message
                    | Ok public_artifact ->
                        let direct_outcome = Smoke.compile_program program in
                        (match
                           successful_artifact
                             ~route:"direct Smoke.compile_program" direct_outcome
                         with
                        | Error message -> Error message
                        | Ok direct_artifact ->
                            (match
                               identical_artifact_fields public_artifact
                                 direct_artifact
                             with
                            | Error message -> Error message
                            | Ok () ->
                                let artifact = public_artifact in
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
                                             })))))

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
