(** Test-only honest dual-artifact vesting claim/refund portfolio. *)

(* CONTRACT-SPECIFIC MODULE (adv0821 S3 fence — do not generalize).

   This module evaluates one fixed portfolio — the PasCard vesting
   claim/refund showcase program built from its own pinned sources — and
   reports on that program's artifacts. It is a measurement harness for a
   single contract, not a compiler route: nothing dispatches into it from
   [Smoke.compile_source], and generalizing its admission would be a
   language decision, not an edit here. *)

(* This module is compiled inside [cabol_pascard], so the implementation uses
   the sibling modules directly.  The aliases below keep the admission route
   explicit and make it difficult to accidentally use an older helper. *)
module A = Ast
module Parse = Parse
module Pretty = Pretty
module Lower = Lower
module Smoke = Smoke
module Arts = Cabol_backend.Backend_artifacts
module Diagnostic = Cabol_backend.Diagnostic
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Envelope = Flagship_envelope

type expectation = Accept | Reject

type observation =
  | Observed_accept
  | Observed_reject of string
  | Observed_evaluation_error of string

type source_map_status =
  | Source_map_present of { text : string; byte_count : int }
  | Source_map_unavailable of string

type byte_sizes = {
  uplc_text_bytes : int;
  uplc_compact_text_bytes : int option;
}

type deterministic_proof = {
  repeated_compile_matches : bool;
  compared_fields : string list;
}

type structural_report = Arts.structural_report

type artifact = {
  uplc_text : string;
  uplc_compact_text : string option;
  source_map : source_map_status;
  structural_report : structural_report;
  build_fingerprint : string;
  residual_mode : string;
  residual_stamp : string;
  byte_sizes : byte_sizes;
}

type scenario = {
  label : string;
  expected : expectation;
  observed : observation;
  agreement : bool;
  artifact_fingerprint : string;
  signatories : string list;
  validity_lower : int;
  script_context_data : string;
}

type leg = {
  label : string;
  name : string;
  source : string;
  formatted_source : string;
  route : string;
  plan_label : string;
  artifact : artifact;
  deterministic_compilation : deterministic_proof;
  scenarios : scenario list;
}

type t = {
  portfolio_label : string;
  representation_label : string;
  action_dispatch : bool;
  explanation : string;
  claim : leg;
  refund : leg;
}

let claim_source =
  "program VestingClaim;\n"
  ^ "begin\n"
  ^ "  require Context.Tx.SignedBy(beneficiary);\n"
  ^ "  require Context.Validity.StartsAtOrAfter(1000);\n"
  ^ "  accept\n"
  ^ "end.\n"

let refund_source =
  "program VestingRefund;\n"
  ^ "begin\n"
  ^ "  require Context.Tx.SignedBy(custodian);\n"
  ^ "  accept\n"
  ^ "end.\n"

let route = "normal-parser-ast-lower"
let residual_mode = "residual"
let residual_stamp = "[RESIDUAL-SC]"
let source_map_unavailable_reason =
  "normal parser→AST→lower canonical residual route does not emit a source map "
  ^ "(shared residual predicate builder sets emit_source_map=false)"

let failf format = Printf.ksprintf (fun message -> Error message) format

let expected_program name body : A.program =
  {
    A.name;
    params = [ "ctx" ];
    body;
    purpose = None;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    script_params = [];
    functions = [];
  }

let expected_claim_ast =
  expected_program "VestingClaim"
    (A.Seq
       ( A.Require_cardano (A.Cardano_signed_by "beneficiary"),
         A.Seq
           ( A.Require_cardano
               (A.Cardano_validity_starts_at_or_after 1000),
             A.Accept ) ))

let expected_refund_ast =
  expected_program "VestingRefund"
    (A.Seq
       (A.Require_cardano (A.Cardano_signed_by "custodian"), A.Accept))

let equal_scalar expected actual =
  match (expected, actual) with
  | Lower.Scalar e, Lower.Scalar a ->
      e.signers = a.signers && e.deadline = a.deadline && e.paid = a.paid
  | _ -> false

let plan_label = function
  | Lower.Scalar { signers; deadline; paid } ->
      let signers = "[" ^ String.concat "," signers ^ "]" in
      let deadline =
        match deadline with None -> "None" | Some n -> string_of_int n
      in
      let paid =
        match paid with
        | None -> "None"
        | Some (address, amount) ->
            Printf.sprintf "Some(%s,%d)" address amount
      in
      Printf.sprintf "Scalar(signers=%s,deadline=%s,paid=%s)" signers deadline
        paid
  | Lower.Threshold { threshold; authorized } ->
      Printf.sprintf "Threshold(threshold=%d,authorized=[%s])" threshold
        (String.concat "," authorized)
  | Lower.Always_accept -> "Always_accept"
  | Lower.Redeemer { message; sha256; signers } ->
      Printf.sprintf "Redeemer(message=%s,sha256=%s,signers=[%s])"
        (Option.value message ~default:"None")
        (Option.value sha256 ~default:"None")
        (String.concat "," signers)
  | Lower.Minting { authority; mints_one } ->
      Printf.sprintf "Minting(authority=%s,mints_one=%b)"
        (match authority with
         | None -> "None"
         | Some (tx, i) -> Printf.sprintf "Some(%s,%d)" tx i)
        mints_one
  | Lower.Datum_bound { beneficiary; deadline } ->
      let bound = function
        | None -> "None"
        | Some (field, index) -> Printf.sprintf "Some(%s,%d)" field index
      in
      Printf.sprintf "Datum_bound(beneficiary=%s,deadline=%s)"
        (bound beneficiary) (bound deadline)
  | Lower.Param_bound { signer; validity } ->
      let name = function
        | None -> "None"
        | Some p -> Printf.sprintf "Some(%s)" p
      in
      Printf.sprintf "Param_bound(signer=%s,validity=%s)" (name signer)
        (name validity)
  | Lower.Script_record { purpose; target; redeemer; signer; validity; gated = _ } ->
      let operand = function
        | Lower.Op_none -> "None"
        | Lower.Op_redeemer -> "redeemer"
        | Lower.Op_datum (field, index)
        | Lower.Op_datum_subrange (field, index, _) ->
            Printf.sprintf "datum(%s,%d)" field index
        | Lower.Op_datum_record { field; index; _ } ->
            Printf.sprintf "datum(%s,%d)" field index
      in
      Printf.sprintf
        "Script_record(purpose=%s,target=%s,redeemer=%s,signer=%s,validity=%s)"
        (Cabol_kernel.Script_context.purpose_to_string purpose)
        (match target with
         | Ast.Cardano_uplc_v1 -> "v1"
         | Ast.Cardano_uplc_v2 -> "v2"
         | Ast.Cardano_uplc_v3 -> "v3")
        (match redeemer with
         | Ast.Redeemer_ignored -> "ignored"
         | Ast.Redeemer_bound { name; element } ->
             Printf.sprintf "bound(%s:%s)" name
               (match element with
                | Ast.Redelem_bytes -> "bytes"
                | Ast.Redelem_int -> "int"))
        (operand signer) (operand validity)

let expected_plan_label = function
  | `Claim -> "Scalar(signers=[beneficiary],deadline=1000,paid=None)"
  | `Refund -> "Scalar(signers=[custodian],deadline=None,paid=None)"

let expected_plan = function
  | `Claim ->
      Lower.Scalar
        { signers = [ "beneficiary" ]; deadline = Some 1000; paid = None }
  | `Refund ->
      Lower.Scalar { signers = [ "custodian" ]; deadline = None; paid = None }

let parse_exact ~label ~source ~expected =
  match Parse.of_string source with
  | Error message -> failf "%s source did not parse: %s" label message
  | Ok parsed ->
      if parsed <> expected then
        failf "%s parse produced an unexpected exact AST" label
      else Ok parsed

let formatter_roundtrip ~label parsed =
  match Pretty.wirth_program parsed with
  | Error message -> failf "%s formatter admission failed: %s" label message
  | Ok formatted -> (
      match Parse.of_string formatted with
      | Error message -> failf "%s formatted source did not parse: %s" label message
      | Ok reparsed when reparsed = parsed -> Ok formatted
      | Ok _ -> failf "%s formatter changed the exact AST" label)

let compile_admitted ~label parsed =
  let first = Smoke.compile_program parsed in
  let second = Smoke.compile_program parsed in
  match (first.artifacts, second.artifacts) with
  | Some first_artifact, Some second_artifact ->
      if Diagnostic.has_error first.diagnostics then
        failf "%s first compile emitted an error diagnostic" label
      else if Diagnostic.has_error second.diagnostics then
        failf "%s repeated compile emitted an error diagnostic" label
      else if first_artifact.residual_mode <> Some Arts.Residual then
        failf "%s compile did not return exact Residual mode" label
      else if
        Arts.cli_stamp_of_option first_artifact.residual_mode <> residual_stamp
      then failf "%s compile did not return exact [RESIDUAL-SC] stamp" label
      else
        let matches =
          first_artifact.uplc_text = second_artifact.uplc_text
          && first_artifact.uplc_compact_text
             = second_artifact.uplc_compact_text
          && first_artifact.source_map_v3 = second_artifact.source_map_v3
          && first_artifact.build_fingerprint
             = second_artifact.build_fingerprint
          && first_artifact.residual_mode = second_artifact.residual_mode
          && first_artifact.structural_report
             = second_artifact.structural_report
        in
        if not matches then
          failf "%s repeated compile was not deterministic" label
        else Ok first_artifact
  | None, _ -> failf "%s first compile produced no artifact" label
  | Some _, None -> failf "%s repeated compile produced no artifact" label

let source_map_status_of_backend = function
  | None -> Ok (Source_map_unavailable source_map_unavailable_reason)
  | Some text when String.length text = 0 ->
      Error "admitted artifact has an empty source map"
  | Some text -> (
      match Envelope.validate_source_map_v3 text with
      | Ok _ ->
          Ok (Source_map_present { text; byte_count = String.length text })
      | Error message ->
          Error ("admitted artifact has an invalid source map: " ^ message))

let byte_size = function None -> None | Some text -> Some (String.length text)

let artifact_of_backend (arts : Arts.t) : (artifact, string) result =
  let byte_sizes =
    {
      uplc_text_bytes = String.length arts.uplc_text;
      uplc_compact_text_bytes = byte_size arts.uplc_compact_text;
    }
  in
  if byte_sizes.uplc_text_bytes <= 0 then
    Error "admitted artifact has a non-positive UPLC text size"
  else
    match byte_sizes.uplc_compact_text_bytes with
    | Some n when n <= 0 ->
        Error "admitted artifact has a non-positive compact UPLC text size"
    | Some _ | None -> (
        match source_map_status_of_backend arts.source_map_v3 with
        | Error _ as error -> error
        | Ok source_map ->
            Ok
              {
                uplc_text = arts.uplc_text;
                uplc_compact_text = arts.uplc_compact_text;
                source_map;
                structural_report = arts.structural_report;
                build_fingerprint = arts.build_fingerprint;
                residual_mode;
                residual_stamp = Arts.cli_stamp_of_option arts.residual_mode;
                byte_sizes;
              })

let deterministic_proof =
  {
    repeated_compile_matches = true;
    compared_fields =
      [
        "uplc_text";
        "uplc_compact_text";
        "source_map_v3";
        "build_fingerprint";
        "residual_mode";
        "structural_report";
      ];
  }

let rendered_data (data : U.data) : string =
  Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_data data

let expected_name = function Accept -> "accept" | Reject -> "reject"

let observed_of_eval (outcome : Eval.t) : observation =
  match outcome with
  | Eval.Success (Eval.VConst U.Unit) -> Observed_accept
  | Eval.Failure message -> Observed_reject message
  | Eval.Unsupported message -> Observed_evaluation_error ("unsupported: " ^ message)
  | Eval.Success _ -> Observed_evaluation_error "success was not unit"

let observation_agrees expected = function
  | Observed_accept -> expected = Accept
  | Observed_reject _ -> expected = Reject
  | Observed_evaluation_error _ -> false

let scenario ~label ~expected ~(arts : Arts.t) ~signatories ~validity_lower =
  let data =
    Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ()) ~signatories
      ~validity_lower
  in
  let observed = observed_of_eval (Eval.evaluate_validator_with_data arts data) in
  let agreement = observation_agrees expected observed in
  if not agreement then
    failf "%s expected %s but observed an incompatible result" label
      (expected_name expected)
  else
    Ok
      {
        label;
        expected;
        observed;
        agreement;
        artifact_fingerprint = arts.build_fingerprint;
        signatories;
        validity_lower;
        script_context_data = rendered_data data;
      }

let build_leg ~kind ~label ~name ~source ~expected_ast ~signatories_and_times =
  match parse_exact ~label ~source ~expected:expected_ast with
  | Error _ as error -> error
  | Ok parsed -> (
      match formatter_roundtrip ~label parsed with
      | Error _ as error -> error
      | Ok formatted -> (
          match Lower.lower_program parsed with
          | Error message -> failf "%s lower admission failed: %s" label message
          | Ok (Lower.Cardano actual_plan) ->
              let expected = expected_plan kind in
              if not (equal_scalar expected actual_plan) then
                failf "%s lower plan was not exact: %s" label
                  (plan_label actual_plan)
              else (
                match compile_admitted ~label parsed with
                | Error _ as error -> error
                | Ok backend_artifact -> (
                    match artifact_of_backend backend_artifact with
                    | Error _ as error -> error
                    | Ok artifact ->
                        let rec make_scenarios acc = function
                          | [] -> Ok (List.rev acc)
                          | (scenario_label, expected_outcome, signers, lower)
                            :: rest -> (
                              match
                                scenario ~label:scenario_label
                                  ~expected:expected_outcome
                                  ~arts:backend_artifact ~signatories:signers
                                  ~validity_lower:lower
                              with
                              | Error _ as error -> error
                              | Ok item -> make_scenarios (item :: acc) rest)
                        in
                        match make_scenarios [] signatories_and_times with
                        | Error _ as error -> error
                        | Ok scenarios ->
                            Ok
                              {
                                label;
                                name;
                                source;
                                formatted_source = formatted;
                                route;
                                plan_label = expected_plan_label kind;
                                artifact;
                                deterministic_compilation = deterministic_proof;
                                scenarios;
                              }))
          | Ok (Lower.Cps _) ->
              failf "%s did not lower to the required Scalar plan" label))

let claim_scenarios =
  [
    ("claim-accept", Accept, [ "beneficiary" ], 1000);
    ("claim-early-reject", Reject, [ "beneficiary" ], 999);
    ("claim-missing-signer", Reject, [], 1000);
  ]

let refund_scenarios =
  [
    ("refund-accept", Accept, [ "custodian" ], 0);
    ("refund-missing-signer", Reject, [], 0);
  ]

let contains text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec scan index =
    if index + needle_length > text_length then false
    else if String.sub text index needle_length = needle then true
    else scan (index + 1)
  in
  if needle_length = 0 then true else scan 0

let report_honest (report : t) : bool =
  let observation_text = function
    | Observed_accept -> "accept"
    | Observed_reject message -> "reject:" ^ message
    | Observed_evaluation_error message -> "evaluation-error:" ^ message
  in
  let scenario_text (item : scenario) =
    [
      item.label;
      item.artifact_fingerprint;
      item.script_context_data;
      observation_text item.observed;
    ]
  in
  let leg_text (item : leg) =
    [
      item.label;
      item.name;
      item.source;
      item.formatted_source;
      item.route;
      item.plan_label;
      item.artifact.uplc_text;
      item.artifact.build_fingerprint;
      item.artifact.residual_mode;
      item.artifact.residual_stamp;
    ]
    @ List.concat (List.map scenario_text item.scenarios)
  in
  let text =
    String.concat "\n"
      ([ report.portfolio_label; report.representation_label; report.explanation ]
      @ leg_text report.claim @ leg_text report.refund)
  in
  not
    (List.exists
       (contains text)
       [ "FC05"; "require-tx-"; "host-verdict"; "fixture-residual" ])

let build () : (t, string) result =
  match
    build_leg ~kind:`Claim ~label:"claim" ~name:"VestingClaim"
      ~source:claim_source ~expected_ast:expected_claim_ast
      ~signatories_and_times:claim_scenarios
  with
  | Error _ as error -> error
  | Ok claim -> (
      match
        build_leg ~kind:`Refund ~label:"refund" ~name:"VestingRefund"
          ~source:refund_source ~expected_ast:expected_refund_ast
          ~signatories_and_times:refund_scenarios
      with
      | Error _ as error -> error
      | Ok refund ->
          if claim.artifact.build_fingerprint = refund.artifact.build_fingerprint
          then Error "claim and refund artifacts unexpectedly share a fingerprint"
          else if claim.artifact.uplc_text = refund.artifact.uplc_text then
            Error "claim and refund artifacts unexpectedly share UPLC text"
          else
            let report =
              {
                portfolio_label = "vesting-claim-refund";
                representation_label =
                  "two-separately-compiled-residual-programs";
                action_dispatch = false;
                explanation =
                  "The claim and refund legs are separate artifacts; no redeemer action dispatch is represented.";
                claim;
                refund;
              }
            in
            if report_honest report then Ok report
            else Error "portfolio report crossed a forbidden honesty boundary")

let json_option_string = function
  | None -> `Null
  | Some value -> `String value

let json_observation = function
  | Observed_accept -> `Assoc [ ("label", `String "accept") ]
  | Observed_reject message ->
      `Assoc [ ("label", `String "reject"); ("detail", `String message) ]
  | Observed_evaluation_error message ->
      `Assoc
        [ ("label", `String "evaluation-error"); ("detail", `String message) ]

let json_expected = function
  | Accept -> `String "accept"
  | Reject -> `String "reject"

let json_source_map = function
  | Source_map_present { text; byte_count } ->
      `Assoc
        [
          ("status", `String "present");
          ("text", `String text);
          ("byte_count", `Int byte_count);
        ]
  | Source_map_unavailable reason ->
      `Assoc
        [ ("status", `String "unavailable"); ("reason", `String reason) ]

let json_scenario (item : scenario) =
  `Assoc
    [
      ("label", `String item.label);
      ("expected", json_expected item.expected);
      ("observed", json_observation item.observed);
      ("agreement", `Bool item.agreement);
      ("artifact_fingerprint", `String item.artifact_fingerprint);
      ( "signatories",
        `List (List.map (fun signer -> `String signer) item.signatories) );
      ("validity_lower", `Int item.validity_lower);
      ("script_context_data", `String item.script_context_data);
    ]

let json_sizes (sizes : byte_sizes) =
  `Assoc
    [
      ("uplc_text_bytes", `Int sizes.uplc_text_bytes);
      ( "uplc_compact_text_bytes",
        match sizes.uplc_compact_text_bytes with
        | None -> `Null
        | Some n -> `Int n );
    ]

let json_structural (report : structural_report) =
  `Assoc
    [
      ("pre_opt_ok", `Bool report.pre_opt_ok);
      ("post_opt_ok", `Bool report.post_opt_ok);
      ("messages", `List (List.map (fun s -> `String s) report.messages));
    ]

let json_proof (proof : deterministic_proof) =
  `Assoc
    [
      ("repeated_compile_matches", `Bool proof.repeated_compile_matches);
      ( "compared_fields",
        `List (List.map (fun s -> `String s) proof.compared_fields) );
    ]

let json_artifact (item : artifact) =
  `Assoc
    [
      ("uplc_text", `String item.uplc_text);
      ("uplc_compact_text", json_option_string item.uplc_compact_text);
      ("source_map", json_source_map item.source_map);
      ("structural_report", json_structural item.structural_report);
      ("build_fingerprint", `String item.build_fingerprint);
      ("residual_mode", `String item.residual_mode);
      ("residual_stamp", `String item.residual_stamp);
      ("byte_sizes", json_sizes item.byte_sizes);
    ]

let json_leg (item : leg) =
  `Assoc
    [
      ("label", `String item.label);
      ("name", `String item.name);
      ("source", `String item.source);
      ("formatted_source", `String item.formatted_source);
      ("route", `String item.route);
      ("plan_label", `String item.plan_label);
      ("artifact", json_artifact item.artifact);
      ( "deterministic_compilation",
        json_proof item.deterministic_compilation );
      ("scenarios", `List (List.map json_scenario item.scenarios));
    ]

let to_json (report : t) =
  Yojson.Safe.to_string
    (`Assoc
      [
        ("portfolio_label", `String report.portfolio_label);
        ("representation_label", `String report.representation_label);
        ("action_dispatch", `Bool report.action_dispatch);
        ("explanation", `String report.explanation);
        ("claim", json_leg report.claim);
        ("refund", json_leg report.refund);
      ])

let to_text report = "portfolio=" ^ to_json report ^ "\n"
