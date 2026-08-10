open OUnit2

module V2 = Cabol_pascard.Canonical_v2
module S = Cabol_pascard.Surface_ast
module P = Cabol_pascard.Pascore
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture
module Source_map = Cabol_backend.Source_map_v3
module Measurement = Cabol_pascard.Flagship_envelope

let source =
  {|program CanonicalRecoveryVaultV2;
params Context
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(beneficiary);
    require Context.Validity.StartsAtOrAfter(1000);
    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(custodian);
    accept
  end
  end
end.|}

let parsed source =
  match V2.parse ~filename:"recovery-v2.pascard" source with
  | Ok parsed -> parsed
  | Error error ->
      assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)

let diagnostics source =
  match V2.parse ~filename:"recovery-v2.pascard" source with
  | Ok _ -> assert_failure "source unexpectedly parsed"
  | Error (Cabol_pascard.Surface_bridge.Diagnostics diagnostics) -> diagnostics
  | Error error ->
      assert_failure
        ("expected located diagnostics, got "
        ^ Cabol_pascard.Surface_bridge.error_to_string error)

let has_code code diagnostics =
  List.exists (fun (d : S.diagnostic) -> String.equal d.code code) diagnostics

let diagnostic code diagnostics =
  match List.find_opt (fun (d : S.diagnostic) -> d.S.code = code) diagnostics with
  | Some diagnostic -> diagnostic
  | None -> assert_failure ("missing diagnostic " ^ code)

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  String.length needle = 0 || loop 0

let compiled_artifact label outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ ": "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let encoded text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter (fun c -> Printf.bprintf buffer "x%02x" (Char.code c)) text;
  Buffer.contents buffer

let source_map_name_for stable_name name =
  name = stable_name || contains name (encoded stable_name)

let assert_typed_rejected label typed =
  let outcome =
    V2.compile_typed ~filename:"recovery-v2.pascard" ~source typed
  in
  assert_equal ~msg:(label ^ ": artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  assert_bool (label ^ ": actionable diagnostic")
    (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics)

let with_case_arms typed transform =
  match typed.P.body with
  | [ P.V2_case { scrutinee; action; arms; default; span } ] ->
      { typed with
        P.body =
          [ P.V2_case
              { scrutinee; action; arms = transform arms; default; span } ] }
  | _ -> assert_failure "expected one typed FC05 case"

let map_claim_body typed transform =
  with_case_arms typed (fun arms ->
      let arms =
        List.map
          (fun (arm : P.v2_case_arm) ->
            if String.equal arm.P.constructor.P.spelling "Claim" then
              { arm with P.body = transform arm.P.body }
            else arm)
          arms
      in
      arms)

let spending_data ~redeemer ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data
    ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "fc05-v2"; out_index = 0; redeemer_int = redeemer;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "beneficiary" })

let replace_at index value values =
  let rec loop index = function
    | [] -> None
    | _ :: rest when index = 0 -> Some (value :: rest)
    | head :: rest when index > 0 ->
        (match loop (index - 1) rest with
         | None -> None
         | Some rest -> Some (head :: rest))
    | _ -> None
  in
  loop index values

let alter_txinfo_field field value data =
  match data with
  | U.Constr (context_tag,
              [ U.Constr (txinfo_tag, fields); redeemer; purpose ]) ->
      (match replace_at field value fields with
       | Some fields ->
           U.Constr (context_tag,
             [ U.Constr (txinfo_tag, fields); redeemer; purpose ])
       | None -> data)
  | _ -> data

let alter_context_tag tag = function
  | U.Constr (_, fields) -> U.Constr (tag, fields)
  | data -> data

let alter_context_fields transform = function
  | U.Constr (context_tag, fields) -> U.Constr (context_tag, transform fields)
  | data -> data

let alter_redeemer value = function
  | U.Constr (context_tag, [ txinfo; _; purpose ]) ->
      U.Constr (context_tag, [ txinfo; value; purpose ])
  | data -> data

let drop_at index values =
  let rec loop index = function
    | [] -> []
    | _ :: rest when index = 0 -> rest
    | head :: rest when index > 0 -> head :: loop (index - 1) rest
    | values -> values
  in
  loop index values

let alter_txinfo_tag tag = function
  | U.Constr (context_tag,
              [ U.Constr (_, fields); redeemer; purpose ]) ->
      U.Constr (context_tag, [ U.Constr (tag, fields); redeemer; purpose ])
  | data -> data

let data_for_pluc data =
  let printed =
    Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  in
  List.fold_left
    (fun text (lower, upper) ->
      let buffer = Buffer.create (String.length text) in
      let rec copy index =
        if index >= String.length text then ()
        else if
          index + String.length lower <= String.length text
          && String.sub text index (String.length lower) = lower
        then (
          Buffer.add_string buffer upper;
          copy (index + String.length lower))
        else (
          Buffer.add_char buffer text.[index];
          copy (index + 1))
      in
      copy 0;
      Buffer.contents buffer)
    printed
    [ ("(constr ", "(Constr "); ("(map ", "(Map ");
      ("(list ", "(List "); ("(i ", "(I "); ("(b ", "(B ") ]

let assert_backend_fields label
    (left : Cabol_backend.Backend_artifacts.t)
    (right : Cabol_backend.Backend_artifacts.t) =
  assert_equal ~msg:(label ^ ": UPLC AST") left.uplc_program right.uplc_program;
  assert_equal ~msg:(label ^ ": pretty UPLC") left.uplc_text right.uplc_text;
  assert_equal ~msg:(label ^ ": compact UPLC") left.uplc_compact_text
    right.uplc_compact_text;
  assert_equal ~msg:(label ^ ": source map") left.source_map_v3 right.source_map_v3;
  assert_equal ~msg:(label ^ ": structural report") left.structural_report
    right.structural_report;
  assert_equal ~msg:(label ^ ": fingerprint") left.build_fingerprint
    right.build_fingerprint;
  assert_equal ~msg:(label ^ ": residual mode") left.residual_mode right.residual_mode

let fc05_mapped_sites typed =
  let arm label arms =
    match
      List.find_opt
        (fun (arm : P.v2_case_arm) ->
          String.equal (String.lowercase_ascii arm.P.constructor.P.spelling)
            (String.lowercase_ascii label))
        arms
    with
    | Some arm -> arm
    | None -> assert_failure ("missing FC05 " ^ label ^ " arm")
  in
  match typed.P.body with
  | [ P.V2_case
        { scrutinee = P.Context_redeemer { projection_span; _ }; arms;
          span = case_span; _ } ] ->
      let claim = arm "Claim" arms in
      let cancel = arm "Cancel" arms in
      let claim_signed, claim_validity, claim_paid =
        match claim.P.body with
        | P.V2_require (P.V2_signed_by _, signed_span)
          :: P.V2_require
               (P.V2_validity_starts_at_or_after _, validity_span)
          :: P.V2_require (P.V2_value_paid_to_at_least _, paid_span) :: _ ->
            signed_span, validity_span, paid_span
        | _ -> assert_failure "FC05 Claim span inventory is incomplete"
      in
      let cancel_signed =
        match cancel.P.body with
        | P.V2_require (P.V2_signed_by _, signed_span) :: _ -> signed_span
        | _ -> assert_failure "FC05 Cancel span inventory is incomplete"
      in
      [ ("fc05.redeemer.projection", projection_span);
        ("fc05.case.dispatch", case_span);
        ("fc05.claim.signer", claim_signed);
        ("fc05.claim.validity", claim_validity);
        ("fc05.claim.paid.loop", claim_paid);
        ("fc05.claim.paid.projection", claim_paid);
        ("fc05.claim.paid.filter", claim_paid);
        ("fc05.claim.paid.sum", claim_paid);
        ("fc05.claim.paid.threshold", claim_paid);
        ("fc05.claim.paid.overflow", claim_paid);
        ("fc05.cancel.signer", cancel_signed) ]
  | _ -> assert_failure "expected one typed FC05 case"

let expect_unit_v2 label = function
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let expect_failure_v2 label = function
  | Eval.Failure _ -> ()
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let test_v2_fc05_retained_artifact_evidence _ =
  let filename = "test/pascard/recovery_vault_v2_fc05.pascard" in
  let output_file = "test/pascard/recovery_vault_v2_fc05.uplc" in
  (* This is the explicit v2 FC05 source route.  Do not replace it with the
     default/v1 Recovery_vault source or measurement helper. *)
  let artifact =
    compiled_artifact "v2 FC05 retained evidence"
      (V2.compile_source ~filename ~output_file source)
  in
  let snapshot : Cabol_backend.Backend_artifacts.t =
    { uplc_program = artifact.uplc_program;
      uplc_text = artifact.uplc_text;
      uplc_compact_text = artifact.uplc_compact_text;
      source_map_v3 = artifact.source_map_v3;
      structural_report = artifact.structural_report;
      build_fingerprint = artifact.build_fingerprint;
      residual_mode = artifact.residual_mode }
  in
  let retained label thunk =
    assert_backend_fields (label ^ " before") snapshot artifact;
    let value = thunk () in
    assert_backend_fields (label ^ " after") snapshot artifact;
    value
  in
  let claim_accept =
    spending_data ~redeemer:0 ~signatories:[ "beneficiary" ]
      ~validity_lower:1000 ~outputs:[ ("beneficiary", 40) ]
  in
  let claim_reject =
    spending_data ~redeemer:0 ~signatories:[ "custodian" ]
      ~validity_lower:1000 ~outputs:[ ("beneficiary", 40) ]
  in
  let cancel_accept =
    spending_data ~redeemer:1 ~signatories:[ "custodian" ] ~validity_lower:0
      ~outputs:[ ("not-claim", 0) ]
  in
  let cancel_reject =
    spending_data ~redeemer:1 ~signatories:[] ~validity_lower:0
      ~outputs:[ ("not-claim", 0) ]
  in
  expect_unit_v2 "v2 FC05 Claim accept"
    (retained "Claim reference accept" (fun () ->
       Eval.evaluate_validator_with_data artifact claim_accept));
  expect_failure_v2 "v2 FC05 Claim reject"
    (retained "Claim reference reject" (fun () ->
       Eval.evaluate_validator_with_data artifact claim_reject));
  expect_unit_v2 "v2 FC05 Cancel accept"
    (retained "Cancel reference accept" (fun () ->
       Eval.evaluate_validator_with_data artifact cancel_accept));
  expect_failure_v2 "v2 FC05 Cancel reject"
    (retained "Cancel reference reject" (fun () ->
       Eval.evaluate_validator_with_data artifact cancel_reject));
  let decoded_map =
    retained "source-map validation" (fun () ->
      match artifact.source_map_v3 with
      | None -> assert_failure "v2 FC05 source map is missing"
      | Some map ->
          (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
           | Ok decoded -> decoded
           | Error error -> assert_failure (Source_map.error_to_string error)))
  in
  assert_bool "v2 FC05 source map has segments"
    (decoded_map.stats.segment_count > 0);
  List.iter
    (fun mapping ->
      assert_equal ~msg:"v2 FC05 actual input filename" filename mapping.Source_map.source)
    decoded_map.named_mappings;
  let parsed_value =
    match V2.parse ~filename source with
    | Ok value -> value
    | Error error ->
        assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)
  in
  List.iter
    (fun (stable_name, span) ->
      assert_bool ("v2 FC05 exact mapped site " ^ stable_name)
        (List.exists
           (fun mapping ->
             String.equal span.S.filename filename
             && source_map_name_for stable_name mapping.Source_map.name
             && mapping.Source_map.source = filename
             && mapping.Source_map.original_line = span.S.start_pos.line - 1
             && mapping.Source_map.original_column = span.S.start_pos.column)
           decoded_map.named_mappings))
    (fc05_mapped_sites parsed_value.typed);
  let pretty = retained "pretty serialization" (fun () -> String.length artifact.uplc_text) in
  let compact =
    match retained "compact serialization" (fun () -> artifact.uplc_compact_text) with
    | Some text -> String.length text
    | None -> assert_failure "v2 FC05 compact UPLC is missing"
  in
  let source_map =
    retained "source-map serialization" (fun () ->
      Option.value ~default:0 (Option.map String.length artifact.source_map_v3))
  in
  let flat =
    match retained "flat serialization" (fun () ->
        Measurement.flat_encode ~timeout_seconds:2.0 artifact.uplc_text) with
    | Ok bytes -> bytes
    | Error reason -> assert_failure ("v2 FC05 flat serialization: " ^ reason)
  in
  let double_cbor =
    retained "double-CBOR serialization" (fun () ->
      let wrapped = Cabol_common.Cip57.double_cbor_wrap_hex flat in
      assert_bool "v2 FC05 double-CBOR wrapper has even hex length"
        (String.length wrapped mod 2 = 0);
      String.length wrapped / 2)
  in
  let measure_cost label data =
    match retained label (fun () ->
        Measurement.cost_with_data ~timeout_seconds:2.0
          ~data:(data_for_pluc data) artifact.uplc_text) with
    | Measurement.Measured_cost { cpu; memory } -> cpu, memory
    | Measurement.Uncosted reason ->
        assert_failure (label ^ " unexpectedly Uncosted: " ^ reason)
  in
  let claim_cpu, claim_memory = measure_cost "Claim PluC cost" claim_accept in
  let cancel_cpu, cancel_memory = measure_cost "Cancel PluC cost" cancel_accept in
  let assert_uncosted label data =
    match retained label (fun () ->
        Measurement.cost_with_data ~timeout_seconds:2.0
          ~data:(data_for_pluc data) artifact.uplc_text) with
    | Measurement.Uncosted reason -> assert_bool (label ^ " has reason") (String.length reason > 0)
    | Measurement.Measured_cost { cpu; memory } ->
        assert_failure
          (Printf.sprintf "%s fabricated success cost cpu=%d memory=%d" label cpu memory)
  in
  assert_uncosted "rejecting Claim PluC cost" claim_reject;
  assert_uncosted "unknown-action PluC cost"
    (spending_data ~redeemer:2 ~signatories:[ "beneficiary" ]
       ~validity_lower:1000 ~outputs:[ ("beneficiary", 40) ]);
  Printf.printf
    "V2 FC05 retained evidence pretty=%d compact=%d map=%d flat=%d double-cbor=%d Claim cpu=%d memory=%d Cancel cpu=%d memory=%d\n%!"
    pretty compact source_map (Bytes.length flat) double_cbor claim_cpu claim_memory
    cancel_cpu cancel_memory;
  assert_equal ~msg:"v2 FC05 exact pretty length" 60437 pretty;
  assert_equal ~msg:"v2 FC05 exact compact length" 38953 compact;
  assert_equal ~msg:"v2 FC05 exact source-map length" 22807 source_map;
  assert_equal ~msg:"v2 FC05 exact Flat length" 761 (Bytes.length flat);
  assert_equal ~msg:"v2 FC05 exact double-CBOR length" 767 double_cbor;
  assert_equal ~msg:"v2 FC05 exact Claim CPU" 18316994 claim_cpu;
  assert_equal ~msg:"v2 FC05 exact Claim memory" 73318 claim_memory;
  assert_equal ~msg:"v2 FC05 exact Cancel CPU" 11166251 cancel_cpu;
  assert_equal ~msg:"v2 FC05 exact Cancel memory" 44067 cancel_memory;
  assert_bool "v2 FC05 pretty finite ceiling" (pretty < 65000);
  assert_bool "v2 FC05 compact finite ceiling" (compact < 41000);
  assert_bool "v2 FC05 source map finite ceiling" (source_map < 24000);
  assert_bool "v2 FC05 flat finite ceiling" (Bytes.length flat < 800);
  assert_bool "v2 FC05 double-CBOR finite ceiling" (double_cbor < 810);
  assert_bool "v2 FC05 Claim CPU finite ceiling" (claim_cpu < 19000000);
  assert_bool "v2 FC05 Claim memory finite ceiling" (claim_memory < 75000);
  assert_bool "v2 FC05 Cancel CPU finite ceiling" (cancel_cpu < 19000000);
  assert_bool "v2 FC05 Cancel memory finite ceiling" (cancel_memory < 75000)

let test_v2_fc05_parallel_public_determinism _ =
  let filename = "test/pascard/recovery_vault_v2_fc05.pascard" in
  let output_file = "test/pascard/recovery_vault_v2_fc05.uplc" in
  let jobs =
    Array.init 4 (fun _ ->
      Domain.spawn (fun () ->
        V2.compile_source ~filename ~output_file source))
  in
  let outcomes = Array.map Domain.join jobs in
  let baseline = compiled_artifact "v2 FC05 parallel baseline" outcomes.(0) in
  let baseline_map =
    match baseline.source_map_v3 with
    | None -> assert_failure "v2 FC05 parallel baseline source map is missing"
    | Some map ->
        (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
         | Ok decoded -> decoded
         | Error error -> assert_failure (Source_map.error_to_string error))
  in
  Array.iteri
    (fun index outcome ->
      let current = compiled_artifact (Printf.sprintf "v2 FC05 parallel worker %d" index) outcome in
      assert_backend_fields (Printf.sprintf "v2 FC05 parallel worker %d" index)
        baseline current;
      match current.source_map_v3 with
      | None -> assert_failure "v2 FC05 parallel worker source map is missing"
      | Some map ->
          (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
           | Ok decoded ->
               assert_equal
                 ~msg:(Printf.sprintf "v2 FC05 decoded map worker %d" index)
                 baseline_map decoded
           | Error error -> assert_failure (Source_map.error_to_string error)))
    outcomes

let expect_unit label = function
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let expect_failure label = function
  | Eval.Failure _ -> ()
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let test_backend_artifact_map_and_public_parity _ =
  let value = parsed source in
  let from_source =
    V2.compile_source ~filename:"recovery-v2.pascard" source
  in
  let from_typed =
    V2.compile_typed ~filename:"recovery-v2.pascard"
      ~source value.typed
  in
  let first = compiled_artifact "compile_source" from_source in
  let second = compiled_artifact "compile_typed" from_typed in
  assert_equal first.uplc_program second.uplc_program;
  assert_equal first.uplc_text second.uplc_text;
  assert_equal first.uplc_compact_text second.uplc_compact_text;
  assert_equal first.source_map_v3 second.source_map_v3;
  assert_equal first.structural_report second.structural_report;
  assert_equal first.build_fingerprint second.build_fingerprint;
  assert_equal first.residual_mode second.residual_mode;
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual)
    first.residual_mode;
  let () =
    match first.source_map_v3 with
   | None -> assert_failure "v2 FC05 source map is missing"
   | Some source_map ->
       let decoded =
         match Source_map.decode ~empty_policy:Source_map.Require_nonempty source_map with
         | Ok decoded -> decoded
         | Error error ->
             assert_failure (Source_map.error_to_string error)
       in
       let stable_names =
         [ "fc05.redeemer.projection"; "fc05.case.dispatch";
           "fc05.claim.signer"; "fc05.claim.validity";
           "fc05.claim.paid.loop"; "fc05.claim.paid.projection";
           "fc05.claim.paid.filter"; "fc05.claim.paid.sum";
           "fc05.claim.paid.threshold"; "fc05.claim.paid.overflow";
           "fc05.cancel.signer" ]
       in
       let assert_mapping_at stable_name (span : S.span) =
         assert_bool ("source map missing exact " ^ stable_name)
           (List.exists
              (fun mapping ->
                String.equal mapping.Source_map.source "recovery-v2.pascard"
                && source_map_name_for stable_name mapping.Source_map.name
                && mapping.Source_map.original_line = span.S.start_pos.line - 1
                && mapping.Source_map.original_column = span.S.start_pos.column)
              decoded.named_mappings)
       in
       List.iter
         (fun stable_name ->
           assert_bool ("source map missing " ^ stable_name ^ " names="
                        ^ String.concat "," decoded.mapped_names)
             (List.exists
                (fun mapping ->
                  String.equal mapping.Source_map.source "recovery-v2.pascard"
                  && source_map_name_for stable_name mapping.Source_map.name)
                decoded.named_mappings))
         stable_names;
       (match value.typed.P.body with
        | [ P.V2_case { scrutinee; span = case_span; _ } ] ->
            assert_mapping_at "fc05.redeemer.projection"
              (match scrutinee with
               | P.Context_redeemer { projection_span; _ } -> projection_span
               | _ -> assert_failure "missing typed redeemer projection");
            assert_mapping_at "fc05.case.dispatch" case_span
        | _ -> assert_failure "missing typed FC05 case for source map");
       (match value.typed.P.body with
        | [ P.V2_case { arms; _ } ] ->
            List.iter
              (fun (arm : P.v2_case_arm) ->
                let label =
                  if String.equal arm.P.constructor.P.spelling "Claim" then
                    "claim"
                  else "cancel"
                in
                match arm.P.body with
                | P.V2_require (P.V2_signed_by _, signer_span) :: rest ->
                    assert_mapping_at ("fc05." ^ label ^ ".signer") signer_span;
                    (match label, rest with
                     | "claim",
                       P.V2_require
                         (P.V2_validity_starts_at_or_after _, validity_span)
                       :: P.V2_require
                            (P.V2_value_paid_to_at_least _, paid_span) :: _ ->
                         assert_mapping_at "fc05.claim.validity" validity_span;
                         assert_mapping_at "fc05.claim.paid.loop" paid_span
                     | _ -> ())
                | _ -> assert_failure (label ^ " arm has no signer"))
              arms
        | _ -> assert_failure "missing typed FC05 arms for source map")
       in
  ignore value

let test_backend_live_evaluation_matrix _ =
  let artifact =
    compiled_artifact "live compile"
      (V2.compile_source ~filename:"recovery-v2.pascard" source)
  in
  let fingerprint = artifact.build_fingerprint in
  let retained () = assert_equal fingerprint artifact.build_fingerprint in
  let claim outputs signers lower =
    spending_data ~redeemer:0 ~signatories:signers ~validity_lower:lower ~outputs
  in
  let cancel =
    spending_data ~redeemer:1 ~signatories:[ "custodian" ] ~validity_lower:0
      ~outputs:[ ("not-claim", 0) ]
  in
  let accept label data =
    retained (); expect_unit label (Eval.evaluate_validator_with_data artifact data); retained ()
  in
  let reject label data =
    retained (); expect_failure label (Eval.evaluate_validator_with_data artifact data); retained ()
  in
  accept "claim" (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000);
  reject "wrong signer" (claim [ ("beneficiary", 40) ] [ "custodian" ] 1000);
  reject "missing signer" (claim [ ("beneficiary", 40) ] [] 1000);
  reject "early validity" (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 999);
  reject "underpayment" (claim [ ("beneficiary", 39) ] [ "beneficiary" ] 1000);
  reject "wrong address" (claim [ ("custodian", 40) ] [ "beneficiary" ] 1000);
  reject "ninth output"
    (claim (List.init 9 (fun _ -> ("beneficiary", 5))) [ "beneficiary" ] 1000);
  reject "malformed Claim-only schema"
    (alter_txinfo_field 2 (U.DataList [ U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  accept "cancel" cancel;
  accept "cancel lazy over malformed outputs"
    (alter_txinfo_field 2 (U.B (Bytes.of_string "malformed")) cancel);
  accept "cancel lazy over malformed validity"
    (alter_txinfo_field 7 (U.B (Bytes.of_string "malformed")) cancel);
  reject "missing custodian"
    (spending_data ~redeemer:1 ~signatories:[] ~validity_lower:0
       ~outputs:[ ("not-claim", 0) ]);
  reject "unknown tag"
    (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000
     |> alter_redeemer (U.I (Z.of_int 2)));
  reject "non-integer redeemer"
    (alter_redeemer (U.B (Bytes.of_string "not-an-integer"))
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "wrong ScriptContext constructor"
    (alter_context_tag Z.one (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "missing ScriptContext field"
    (alter_context_fields (drop_at 2)
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "extra ScriptContext field"
    (alter_context_fields (fun fields -> fields @ [ U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "wrong TxInfo constructor"
    (alter_txinfo_tag Z.one (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000))

let test_constructor_order_is_semantic _ =
  let swapped = Str.global_replace (Str.regexp "(Claim, Cancel)")
      "(Cancel, Claim)" source
  in
  let swapped = Str.global_replace (Str.regexp "  Claim: begin")
      "  Claim: begin" swapped in
  let nominal = compiled_artifact "nominal compile"
      (V2.compile_source ~filename:"recovery-v2.pascard" source)
  in
  let reversed = compiled_artifact "swapped compile"
      (V2.compile_source ~filename:"recovery-v2.pascard"
         swapped)
  in
  assert_bool "constructor order changes artifact"
    (nominal.build_fingerprint <> reversed.build_fingerprint);
  expect_unit "swapped Cancel tag 0"
    (Eval.evaluate_validator_with_data reversed
       (spending_data ~redeemer:0 ~signatories:[ "custodian" ]
          ~validity_lower:0 ~outputs:[ ("not-claim", 0) ]));
  expect_unit "swapped Claim tag 1"
    (Eval.evaluate_validator_with_data reversed
       (spending_data ~redeemer:1 ~signatories:[ "beneficiary" ]
          ~validity_lower:1000 ~outputs:[ ("beneficiary", 40) ]))

let test_public_typed_boundary_rejects_forged_tag _ =
  let value = parsed source in
  let action = List.hd value.typed.P.actions in
  let constructors =
    match action.P.constructors with
    | first :: rest -> { first with P.tag = 1 } :: rest
    | [] -> assert_failure "RecoveryAction has no constructors"
  in
  let typed = { value.typed with P.actions = [ { action with P.constructors } ] } in
  assert_typed_rejected "forged typed tag" typed

let test_literal_identity_is_byte_sensitive _ =
  let mixed_source =
    Str.global_replace (Str.regexp "SignedBy(beneficiary)")
      "SignedBy(Beneficiary)" source
  in
  let source_outcome =
    V2.compile_source ~filename:"recovery-v2.pascard" mixed_source
  in
  assert_equal None source_outcome.Cabol_backend.Compile.artifacts;
  let mixed_typed =
    map_claim_body (parsed source).typed (function
      | P.V2_require
          (P.V2_signed_by ({ signer = _; _ } as predicate), span) :: rest ->
          P.V2_require
            (P.V2_signed_by { predicate with signer = "Beneficiary" }, span)
          :: rest
      | _ -> assert_failure "unexpected Claim shape")
  in
  assert_typed_rejected "forged mixed-case typed literal" mixed_typed

let test_public_typed_boundary_rejects_forged_identity _ =
  let value = parsed source in
  let action = List.hd value.typed.P.actions in
  let forged_owner =
    match action.P.constructors with
    | first :: rest ->
        { first with P.owner = { first.P.owner with P.kind = P.Variant } }
        :: rest
    | [] -> assert_failure "RecoveryAction has no constructors"
  in
  assert_typed_rejected "forged owner kind"
    { value.typed with P.actions = [ { action with P.constructors = forged_owner } ] };
  let forged_constructor_span =
    match action.P.constructors with
    | first :: rest -> { first with P.span = action.P.span } :: rest
    | [] -> assert_failure "RecoveryAction has no constructors"
  in
  assert_typed_rejected "forged constructor span"
    { value.typed with
      P.actions = [ { action with P.constructors = forged_constructor_span } ] };
  let forged_arm_constructor =
    with_case_arms value.typed (fun arms ->
        match arms with
        | first :: rest ->
            { first with
              P.constructor =
                { first.P.constructor with P.span = value.typed.P.span } }
            :: rest
        | [] -> assert_failure "FC05 case has no arms")
  in
  assert_typed_rejected "forged arm constructor span" forged_arm_constructor

let test_public_typed_boundary_rejects_forged_source_provenance _ =
  let value = parsed source in
  let forged_arm_span =
    with_case_arms value.typed (fun arms ->
        match arms with
        | first :: rest -> { first with P.span = value.typed.P.span } :: rest
        | [] -> assert_failure "FC05 case has no arms")
  in
  assert_typed_rejected "forged arm span" forged_arm_span;
  let invalid_location =
    map_claim_body value.typed (function
      | P.V2_require
          (P.V2_signed_by predicate, span) :: rest ->
          let bad_span =
            { span with
              S.start_pos =
                S.make_position ~offset:(String.length source + 1)
                  ~line:999999 ~column:999999 }
          in
          P.V2_require (P.V2_signed_by predicate, bad_span) :: rest
      | _ -> assert_failure "unexpected Claim shape")
  in
  assert_typed_rejected "out-of-range typed position" invalid_location;
  let unrelated_source =
    Str.global_replace (Str.regexp "CanonicalRecoveryVaultV2") "OtherVault" source
  in
  let unrelated =
    V2.compile_typed ~filename:"recovery-v2.pascard" ~source:unrelated_source
      value.typed
  in
  assert_equal None unrelated.Cabol_backend.Compile.artifacts;
  assert_bool "unrelated source has actionable diagnostic"
    (Cabol_backend.Diagnostic.has_error unrelated.Cabol_backend.Compile.diagnostics);
  let filename_mismatch =
    V2.compile_typed ~filename:"different.pascard" ~source value.typed
  in
  assert_equal None filename_mismatch.Cabol_backend.Compile.artifacts;
  assert_bool "filename mismatch has actionable diagnostic"
    (Cabol_backend.Diagnostic.has_error
       filename_mismatch.Cabol_backend.Compile.diagnostics)

let test_typed_action_case _ =
  let value = parsed source in
  assert_equal 1 (List.length value.surface.S.actions);
  let action = List.hd value.surface.S.actions in
  assert_equal "RecoveryAction" action.S.name.S.spelling;
  assert_equal 3 action.S.span.S.start_pos.line;
  assert_equal [ "Claim"; "Cancel" ]
    (List.map (fun (constructor : S.ident) -> constructor.S.spelling)
       action.S.constructors);
  assert_equal 1 (List.length value.typed.P.actions);
  let typed_action = List.hd value.typed.P.actions in
  assert_equal "RecoveryAction" typed_action.P.spelling;
  assert_equal [ ("Claim", 0); ("Cancel", 1) ]
    (List.map
       (fun (constructor : P.v2_action_constructor) ->
         constructor.P.spelling, constructor.P.tag)
       typed_action.P.constructors);
  match value.surface.S.body, value.typed.P.body with
  | [ S.V2_case { scrutinee; arms; _ } ],
    [ P.V2_case
        { scrutinee = typed_scrutinee; action = case_action; arms = typed_arms; _ } ] ->
      assert_equal 2 (List.length arms);
      assert_equal 2 (List.length typed_arms);
      (match scrutinee with
       | S.Context_redeemer { context; projection; action_type; span } ->
           assert_equal "Context" context.S.spelling;
           assert_equal "Redeemer" projection.S.spelling;
           assert_equal "RecoveryAction" action_type.S.spelling;
           assert_equal 5 span.S.start_pos.line
       | _ -> assert_failure "surface case scrutinee is not Context.Redeemer");
      (match typed_scrutinee with
       | P.Context_redeemer { context; action_type; _ } ->
           assert_bool "Context binding is immutable" context.P.immutable;
           assert_equal "Context" context.P.spelling;
           assert_equal P.ScriptContext
             (match context.P.typ with P.Scalar typ -> typ | P.Nominal _ -> P.Integer);
           assert_equal "RecoveryAction" action_type.P.spelling
       | _ -> assert_failure "typed case scrutinee is not Context.Redeemer");
      assert_equal [ "Claim"; "Cancel" ]
        (List.map (fun (arm : P.v2_case_arm) -> arm.P.constructor.P.spelling)
           typed_arms);
      assert_bool "typed case retains the unique action identity"
        (case_action.P.id = typed_action.P.id);
      assert_bool "typed scrutinee retains the unique action identity"
        (match typed_scrutinee with
         | P.Context_redeemer { action_type; _ } ->
             action_type.P.id = typed_action.P.id
         | _ -> false);
      List.iter
        (fun (arm : P.v2_case_arm) ->
          assert_equal typed_action.P.id arm.P.constructor.P.owner.P.id)
        typed_arms;
      let first_arm = List.hd arms in
      assert_equal 6 first_arm.S.span.S.start_pos.line;
      (match first_arm.S.body with
       | S.V2_require { span; _ } :: _ ->
           assert_equal 7 span.S.start_pos.line
       | _ -> assert_failure "Claim arm lost its first requirement span")
  | _ -> assert_failure "recovery source did not produce one typed case"

let test_pretty_roundtrip _ =
  let value = parsed source in
  let formatted = V2.pretty value.surface in
  assert_bool "pretty output retains action declaration"
    (String.contains formatted '(' && String.contains formatted ',');
  assert_bool "pretty output retains redeemer case"
    (String.length formatted > 0 &&
     let lower = String.lowercase_ascii formatted in
     try ignore (Str.search_forward (Str.regexp "case context.redeemer") lower 0); true
     with Not_found -> false);
  let reparsed = parsed formatted in
  assert_bool "pretty/reparse preserves typed semantics"
    (P.equal_v2_semantic value.typed reparsed.typed)

let test_mixed_keyword_case _ =
  let mixed =
    List.fold_left
      (fun text (lower, mixed) ->
        Str.global_replace (Str.regexp lower) mixed text)
      source
      [ ("program", "PrOgRaM"); ("params", "PaRaMs");
        ("type", "TyPe"); ("begin", "BeGiN"); ("case", "CaSe");
        ("of", "Of"); ("require", "ReQuIrE"); ("accept", "AcCePt");
        ("end", "EnD") ]
  in
  let value = parsed mixed in
  let constructors = (List.hd value.surface.S.actions).S.constructors in
  assert_equal "Claim" (List.hd constructors).S.spelling;
  assert_equal "Cancel" (List.hd (List.tl constructors)).S.spelling

let test_diagnostics _ =
  let check label replacement code line column =
    let changed =
      let needle, replacement = replacement in
      let index =
        try Some (Str.search_forward (Str.regexp_string needle) source 0)
        with Not_found -> None
      in
      match index with
      | None -> assert_failure (label ^ ": source needle missing")
      | Some index ->
          String.sub source 0 index ^ replacement
          ^ String.sub source (index + String.length needle)
              (String.length source - index - String.length needle)
    in
    let ds = diagnostics changed in
    assert_bool (label ^ ": diagnostic code") (has_code code ds);
    let diagnostic = List.find (fun (d : S.diagnostic) -> d.code = code) ds in
    assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
      diagnostic.S.primary.S.start_pos.line;
    assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
      diagnostic.S.primary.S.start_pos.column
  in
  check "unknown constructor" ("Claim:", "Unknown:") "PASC-P5-E017" 6 3;
  check "duplicate constructor" ("Claim, Cancel", "Claim, Claim") "PASC-P5-E015" 3 31;
  check "wrong projection" ("Context.Redeemer", "Context.Tx") "PASC-P5-E018" 5 16;
  check "wrong branch shape" ("    accept\n  end;\n  Cancel:", "  end;\n  Cancel:")
    "PASC-P5-E019" 6 3;
  let check_code label changed code =
    assert_bool (label ^ ": diagnostic code") (has_code code (diagnostics changed))
  in
  check_code "unknown action" (Str.global_replace
    (Str.regexp "type RecoveryAction = (Claim, Cancel);\n") "" source) "PASC-P5-E016";
  check_code "missing Claim arm" (Str.global_replace
    (Str.regexp
       "  Claim: begin\n    require Context.Tx.SignedBy(beneficiary);\n    require Context.Validity.StartsAtOrAfter(1000);\n    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);\n    accept\n  end;\n") "" source) "PASC-P5-E016";
  check_code "duplicate arm" (Str.global_replace
    (Str.regexp "  Cancel: begin") "  Claim: begin" source) "PASC-P5-E021";
  check_code "extra constructor" (Str.global_replace
    (Str.regexp "(Claim, Cancel)") "(Claim, Cancel, Other)" source) "PASC-P5-E020";
  check_code "extra arm" (Str.global_replace
    (Str.regexp "  Cancel: begin") "  Other: begin" source) "PASC-P5-E017"
  ; check_code "negative deadline"
      (Str.global_replace (Str.regexp "StartsAtOrAfter(1000)")
         "StartsAtOrAfter(-1)" source) "PASC-P5-E009";
    check_code "negative payout"
      (Str.global_replace (Str.regexp "ValuePaidToAtLeast(beneficiary, 40)")
         "ValuePaidToAtLeast(beneficiary, -1)" source) "PASC-P5-E009";
    check_code "out-of-range deadline"
      (Str.global_replace (Str.regexp "StartsAtOrAfter(1000)")
         "StartsAtOrAfter(999999999999999999999999999999999999999999)" source)
      "PASC-P5-E009";
    check_code "out-of-range payout"
      (Str.global_replace (Str.regexp "ValuePaidToAtLeast(beneficiary, 40)")
         "ValuePaidToAtLeast(beneficiary, 999999999999999999999999999999999999999999)"
         source) "PASC-P5-E009"

let test_declaration_order_is_typed _ =
  let swapped = Str.global_replace (Str.regexp "(Claim, Cancel)") "(Cancel, Claim)" source in
  let value = parsed swapped in
  let typed_action = List.hd value.typed.P.actions in
  assert_equal [ ("Cancel", 0); ("Claim", 1) ]
    (List.map
       (fun (constructor : P.v2_action_constructor) ->
         constructor.P.spelling, constructor.P.tag)
       typed_action.P.constructors);
  match value.typed.P.body with
  | [ P.V2_case
        { scrutinee = P.Context_redeemer { action_type; _ }; action; arms; _ } ] ->
      assert_equal ~printer:string_of_int typed_action.P.id action.P.id;
      assert_equal ~printer:string_of_int typed_action.P.id action_type.P.id;
      assert_equal
        ~printer:(fun values ->
          String.concat ";"
            (List.map
               (fun (name, tag, owner) ->
                 Printf.sprintf "%s/%d/%d" name tag owner)
               values))
        [ ("Claim", 1, typed_action.P.id); ("Cancel", 0, typed_action.P.id) ]
        (List.map
           (fun (arm : P.v2_case_arm) ->
             arm.P.constructor.P.spelling, arm.P.constructor.P.tag,
             arm.P.constructor.P.owner.P.id)
           arms)
  | _ -> assert_failure "swapped declaration did not produce one typed case"

let test_action_declaration_identity _ =
  let check label changed expected_line expected_column =
    let ds = diagnostics changed in
    assert_bool (label ^ ": action diagnostic") (has_code "PASC-P5-E016" ds);
    let found = diagnostic "PASC-P5-E016" ds in
    assert_equal ~msg:(label ^ ": precise declaration location")
      ~printer:string_of_int expected_line found.S.primary.S.start_pos.line;
    assert_equal ~msg:(label ^ ": declaration column") ~printer:string_of_int expected_column
      found.S.primary.S.start_pos.column
  in
  check "wrong action name"
    (Str.global_replace (Str.regexp "type RecoveryAction") "type WrongAction" source)
    3 6;
  check "duplicate same-name declarations"
    (Str.global_replace (Str.regexp "type RecoveryAction = (Claim, Cancel);\n")
       "type RecoveryAction = (Claim, Cancel);\ntype recoveryaction = (Claim, Cancel);\n"
       source)
    4 6;
  check "multiple distinct declarations"
    (Str.global_replace (Str.regexp "type RecoveryAction = (Claim, Cancel);\n")
       "type RecoveryAction = (Claim, Cancel);\ntype OtherAction = (Claim, Cancel);\n"
       source)
    4 6;
  check "missing action declaration"
    (Str.global_replace
       (Str.regexp "type RecoveryAction = (Claim, Cancel);\n") "" source)
    4 3

let test_case_separators _ =
  let missing =
    Str.global_replace (Str.regexp "  end;\n  Cancel:") "  end\n  Cancel:" source
  in
  let missing_diagnostic = diagnostic "PASC-P5-E010" (diagnostics missing) in
  assert_equal ~printer:string_of_int 12 missing_diagnostic.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 3 missing_diagnostic.S.primary.S.start_pos.column;
  let trailing =
    Str.global_replace (Str.regexp "  end\n  end\nend.")
      "  end;\n  end\nend." source
  in
  let trailing_diagnostic = diagnostic "PASC-P5-E010" (diagnostics trailing) in
  assert_equal ~printer:string_of_int 15 trailing_diagnostic.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 6 trailing_diagnostic.S.primary.S.start_pos.column;
  ignore (parsed source)

let test_eof_diagnostic_retains_filename _ =
  let truncated = String.sub source 0 (String.length source - 1) in
  let ds =
    match V2.parse ~filename:"caller-recovery.pascard" truncated with
    | Ok _ -> assert_failure "truncated source unexpectedly parsed"
    | Error (Cabol_pascard.Surface_bridge.Diagnostics diagnostics) -> diagnostics
    | Error error ->
        assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)
  in
  let found = diagnostic "PASC-P5-E010" ds in
  assert_equal "caller-recovery.pascard" found.S.primary.S.filename;
  assert_equal ~printer:string_of_int 17 found.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 4 found.S.primary.S.start_pos.column

let test_missing_arm_location _ =
  let changed =
    Str.global_replace
      (Str.regexp
         "  Claim: begin\n    require Context.Tx.SignedBy(beneficiary);\n    require Context.Validity.StartsAtOrAfter(1000);\n    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);\n    accept\n  end;\n")
      "" source
  in
  let found = diagnostic "PASC-P5-E016" (diagnostics changed) in
  assert_equal 3 found.S.primary.S.start_pos.line;
  assert_equal 1 found.S.primary.S.start_pos.column

let test_backend_emits_artifact _ =
  let outcome = V2.compile_source ~filename:"recovery-v2.pascard" source in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact ->
      assert_bool "FC05 artifact has UPLC" (String.length artifact.uplc_text > 0);
      assert_bool "FC05 artifact has a source map"
        (Option.is_some artifact.source_map_v3);
      assert_bool "FC05 artifact has no error diagnostics"
        (not (Cabol_backend.Diagnostic.has_error
                outcome.Cabol_backend.Compile.diagnostics))
  | None ->
      assert_failure
        ("FC05 lowering did not produce an artifact: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let source_with_nominals ~action ~claim ~cancel =
  source
  |> Str.global_replace (Str.regexp "RecoveryAction") action
  |> Str.global_replace (Str.regexp "Claim") claim
  |> Str.global_replace (Str.regexp "Cancel") cancel

let assert_source_compiles label source =
  let outcome = V2.compile_source ~filename:"recovery-v2.pascard" source in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact ->
      assert_bool (label ^ ": lowered UPLC")
        (String.length artifact.uplc_text > 0);
      assert_bool (label ^ ": source map")
        (Option.is_some artifact.source_map_v3);
      outcome
  | None ->
      assert_failure
        (label ^ ": compile_source rejected nominal spelling: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let assert_source_rejected label expected_code source =
  let outcome = V2.compile_source ~filename:"recovery-v2.pascard" source in
  assert_equal ~msg:(label ^ ": artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  assert_bool (label ^ ": actionable diagnostic")
    (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics);
  assert_bool (label ^ ": existing diagnostic code")
    (List.exists
       (fun (diagnostic : Cabol_backend.Diagnostic.t) ->
         String.equal diagnostic.code expected_code)
       outcome.Cabol_backend.Compile.diagnostics)

let test_compile_source_accepts_normalized_nominals _ =
  let spellings =
    [ "lower RecoveryAction", "recoveryaction", "Claim", "Cancel";
      "upper RecoveryAction", "RECOVERYACTION", "Claim", "Cancel";
      "mixed RecoveryAction", "rEcOvErYaCtIoN", "Claim", "Cancel";
      "lower Claim", "RecoveryAction", "claim", "Cancel";
      "upper Claim", "RecoveryAction", "CLAIM", "Cancel";
      "mixed Claim", "RecoveryAction", "cLaIm", "Cancel";
      "lower Cancel", "RecoveryAction", "Claim", "cancel";
      "upper Cancel", "RecoveryAction", "Claim", "CANCEL";
      "mixed Cancel", "RecoveryAction", "Claim", "cAnCeL";
      "all mixed", "rEcOvErYaCtIoN", "claim", "CANCEL" ]
  in
  List.iter
    (fun (label, action, claim, cancel) ->
      ignore
        (assert_source_compiles label
           (source_with_nominals ~action ~claim ~cancel)))
    spellings

let test_normalized_nominals_retain_provenance _ =
  let action_name = "rEcOvErYaCtIoN" in
  let claim_name = "cLaIm" in
  let cancel_name = "CANCEL" in
  let mixed = source_with_nominals ~action:action_name ~claim:claim_name
      ~cancel:cancel_name in
  ignore (assert_source_compiles "provenance" mixed);
  let value = parsed mixed in
  let surface_action = List.hd value.surface.S.actions in
  let typed_action = List.hd value.typed.P.actions in
  assert_equal action_name surface_action.S.name.S.spelling;
  assert_equal action_name typed_action.P.spelling;
  assert_equal surface_action.S.span typed_action.P.span;
  assert_equal [ claim_name; cancel_name ]
    (List.map (fun (constructor : S.ident) -> constructor.S.spelling)
       surface_action.S.constructors);
  assert_equal [ claim_name; cancel_name ]
    (List.map
       (fun (constructor : P.v2_action_constructor) ->
         constructor.P.spelling)
       typed_action.P.constructors);
  List.iter2
    (fun (surface_constructor : S.ident)
         (typed_constructor : P.v2_action_constructor) ->
      assert_equal surface_constructor.S.span typed_constructor.P.span;
      assert_equal surface_action.S.span typed_constructor.P.owner.P.span)
    surface_action.S.constructors typed_action.P.constructors;
  match value.surface.S.body, value.typed.P.body with
  | [ S.V2_case { scrutinee = S.Context_redeemer { action_type; _ }; arms; _ } ],
    [ P.V2_case
        { scrutinee = P.Context_redeemer { action_type = typed_action_type; _ };
          arms = typed_arms; _ } ] ->
      assert_equal action_name action_type.S.spelling;
      assert_equal action_name typed_action_type.P.spelling;
      assert_equal surface_action.S.span typed_action_type.P.span;
      List.iter2
        (fun (surface_arm : S.v2_case_arm)
             (typed_arm : P.v2_case_arm) ->
          assert_equal surface_arm.S.span typed_arm.P.span;
          assert_equal surface_arm.S.label.S.spelling
            typed_arm.P.constructor.P.spelling;
          let declaration_constructor =
            List.find
              (fun (constructor : S.ident) ->
                constructor.S.spelling = surface_arm.S.label.S.spelling)
              surface_action.S.constructors
          in
          assert_equal declaration_constructor.S.span
            typed_arm.P.constructor.P.span)
        arms typed_arms
  | _ -> assert_failure "normalized source did not produce one typed case"

let test_compile_source_rejects_nominal_near_misses _ =
  assert_source_rejected "RecoveryActions" "PASC-P5-E016"
    (source_with_nominals ~action:"RecoveryActions" ~claim:"Claim"
       ~cancel:"Cancel");
  assert_source_rejected "Claimed" "PASC-P5-E016"
    (source_with_nominals ~action:"RecoveryAction" ~claim:"Claimed"
       ~cancel:"Cancel");
  assert_source_rejected "Cancelled" "PASC-P5-E016"
    (source_with_nominals ~action:"RecoveryAction" ~claim:"Claim"
       ~cancel:"Cancelled")

let suite =
  "recovery-vault-v2" >:::
  [ "typed action case" >:: test_typed_action_case;
    "pretty roundtrip" >:: test_pretty_roundtrip;
    "mixed keyword case" >:: test_mixed_keyword_case;
    "located diagnostics" >:: test_diagnostics;
    "declaration order tags" >:: test_declaration_order_is_typed;
    "action declaration identity" >:: test_action_declaration_identity;
    "case separators" >:: test_case_separators;
    "eof filename" >:: test_eof_diagnostic_retains_filename;
    "missing arm location" >:: test_missing_arm_location;
    "backend emits artifact" >:: test_backend_emits_artifact;
    "compile_source normalized nominals" >::
      test_compile_source_accepts_normalized_nominals;
    "normalized nominal provenance" >::
      test_normalized_nominals_retain_provenance;
    "compile_source nominal near misses" >::
      test_compile_source_rejects_nominal_near_misses;
    "artifact map and public parity" >:: test_backend_artifact_map_and_public_parity;
    "live evaluation matrix" >:: test_backend_live_evaluation_matrix;
    "constructor order is semantic" >:: test_constructor_order_is_semantic;
    "typed boundary rejects forged tag" >:: test_public_typed_boundary_rejects_forged_tag;
    "literal identity is byte-sensitive" >:: test_literal_identity_is_byte_sensitive;
    "typed boundary rejects forged identity" >:: test_public_typed_boundary_rejects_forged_identity;
    "typed boundary rejects forged provenance" >::
      test_public_typed_boundary_rejects_forged_source_provenance;
    "v2 FC05 retained artifact evidence" >:: test_v2_fc05_retained_artifact_evidence;
    "v2 FC05 parallel public determinism" >::
      test_v2_fc05_parallel_public_determinism ]

let () = run_test_tt_main suite
