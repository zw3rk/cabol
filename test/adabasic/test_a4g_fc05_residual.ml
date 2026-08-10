open OUnit2

module A = Cabol_adabasic
module F = A.Basic_fc05_residual
module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module R = A.Basic_eval

let source = {|CONTRACT RecoveryVault
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER Beneficiary AS PaymentKeyHash
PARAMETER Deadline AS PosixTime
PARAMETER MinimumPaid AS Lovelace
DIM Paid AS Lovelace
FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8
  IF OUTPUT_PAID_TO(Output, Beneficiary) THEN
    SUM Output.Lovelace INTO Paid
  ELSE
    REQUIRE TRUE
  END IF
NEXT Output
REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)
REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)
REQUIRE Paid >= MinimumPaid
ACCEPT
END VALIDATOR
VALIDATOR Cancel SPENDING
PARAMETER Custodian AS PaymentKeyHash
REQUIRE TRANSACTION_SIGNED_BY(Custodian)
ACCEPT
END VALIDATOR
END CONTRACT
|}

let filename = "recovery_vault_fc05.abas"
let cancel_compact_margin_limitation =
  "CANCEL_COMPACT_25_PERCENT_MARGIN_LIMITATION"

let spending_context ?(signatories = ["beneficiary"]) ?(validity_lower = 100)
    ?(addresses = []) lovelaces =
  let fixture =
    Cabol_kernel.Sc_fixture.Spending
      { tx_id = "fc05"; out_index = 0; redeemer_int = 0;
        deadline_posix_ms = 100; lovelace_have = 0; lovelace_need = 0;
        datum_beneficiary = "beneficiary" }
  in
  let addresses =
    match addresses with
    | [] -> List.map (fun _ -> "beneficiary") lovelaces
    | values -> values
  in
  let rec pairs left right acc =
    match left, right with
    | address :: addresses, amount :: amounts ->
        pairs addresses amounts ((address, amount) :: acc)
    | _, _ -> List.rev acc
  in
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~output_lovelaces:lovelaces ~output_addrs:(pairs addresses lovelaces [])
    ~signatories ~validity_lower fixture

let replace_output_rows context rows =
  match context with
  | U.Constr (context_tag, U.Constr (txinfo_tag, first :: second :: _old :: rest) :: tail) ->
      U.Constr
        (context_tag,
         U.Constr (txinfo_tag, first :: second :: U.DataList rows :: rest) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let rec replace_nth index replacement = function
  | [] -> []
  | _ :: rest when index = 0 -> replacement :: rest
  | value :: rest -> value :: replace_nth (index - 1) replacement rest

let replace_txinfo_field index replacement = function
  | U.Constr (context_tag, U.Constr (txinfo_tag, fields) :: tail) ->
      U.Constr
        (context_tag,
         U.Constr (txinfo_tag, replace_nth index replacement fields) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let replace_context_tag tag = function
  | U.Constr (_, fields) -> U.Constr (tag, fields)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let replace_txinfo_tag tag = function
  | U.Constr (context_tag, U.Constr (_, fields) :: tail) ->
      U.Constr (context_tag, U.Constr (tag, fields) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let replace_context_fields fields = function
  | U.Constr (context_tag, _old_fields) -> U.Constr (context_tag, fields)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let replace_txinfo_fields fields = function
  | U.Constr (context_tag, U.Constr (txinfo_tag, _old_fields) :: tail) ->
      U.Constr (context_tag, U.Constr (txinfo_tag, fields) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let fields_of_context = function
  | U.Constr (_tag, fields) -> fields
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let fields_of_txinfo = function
  | U.Constr (_context_tag, U.Constr (_tag, fields) :: _tail) -> fields
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let drop_last = function
  | [] -> assert_failure "cannot remove a field from an empty list"
  | fields -> List.rev (List.tl (List.rev fields))

let count_equal value values =
  List.fold_left
    (fun count candidate -> if candidate = value then count + 1 else count)
    0 values

let malformed_output = U.Constr (Z.zero, [U.B (Bytes.of_string "malformed")])

let malformed_context ?(signatories = ["beneficiary"]) ?(validity_lower = 100)
    rows =
  replace_output_rows
    (spending_context ~signatories ~validity_lower []) rows

let contains text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then false
    else if String.sub text index needle_length = needle then true
    else loop (index + 1)
  in
  loop 0

let first_index text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then None
    else if String.sub text index needle_length = needle then Some index
    else loop (index + 1)
  in
  loop 0

let assert_contains text needle =
  assert_bool (Printf.sprintf "missing evidence %S" needle) (contains text needle)

let assert_available_under label ceiling = function
  | F.Available value ->
      assert_bool (label ^ " is positive") (value > 0);
      assert_bool (label ^ " ceiling") (value <= ceiling)
  | F.Unavailable reason ->
      assert_failure (label ^ " unavailable: " ^ reason)

let assert_before text earlier later =
  match first_index text earlier, first_index text later with
  | Some left, Some right ->
      assert_bool (Printf.sprintf "%S must precede %S" earlier later) (left < right)
  | _ -> assert_failure (Printf.sprintf "missing ordered evidence %S / %S" earlier later)

let assert_public_use_site evidence name =
  assert_bool ("missing public use-site " ^ name)
    (List.exists (String.equal name) evidence.F.generated_use_names);
  assert_bool ("missing public location for " ^ name)
    (List.exists (fun site -> String.equal name site.F.name)
       evidence.F.generated_use_locations)

let encode_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter
    (fun character ->
      Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code character)))
    text;
  Buffer.contents buffer

let generated_role role = "_" ^ encode_name role ^ "_"

let is_raw_private_name name =
  String.length name >= 4
  && String.sub name 0 3 = "a4g"
  && name.[3] <> '_'

let compile_claim_error mutated_source =
  match F.compile_claim_source ~filename ~source:mutated_source
          ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
          ~minimum:(Z.of_int 10) with
  | Error error -> error
  | Ok _ -> assert_failure "non-canonical FC05 source was accepted"

let canonical_source_with suffix =
  let marker = "END CONTRACT" in
  Str.global_replace (Str.regexp_string marker) (suffix ^ "\n" ^ marker) source

let compile_claim ?(minimum = 10) ?(deadline = 100) () =
  match F.compile_claim_source ~filename:"recovery_vault_fc05.abas" ~source
          ~beneficiary:(Bytes.of_string "beneficiary")
          ~deadline:(Z.of_int deadline) ~minimum:(Z.of_int minimum) with
  | Ok value -> value
  | Error error -> assert_failure (F.error_to_string error)

let compile_cancel () =
  match F.compile_cancel_source ~filename:"recovery_vault_fc05.abas" ~source
          ~custodian:(Bytes.of_string "custodian") with
  | Ok value -> value
  | Error error -> assert_failure (F.error_to_string error)

let assert_measured_cost label = function
  | F.Measured { cpu; memory } ->
      assert_bool (label ^ " positive CPU") (cpu > 0);
      assert_bool (label ^ " positive memory") (memory > 0)
  | F.Cost_unavailable reason ->
      assert_failure (label ^ " unavailable: " ^ reason)

let succeeds compiled context =
  match F.evaluate_data compiled context with
  | Ok outcome -> E.is_unit_success outcome
  | Error error -> assert_failure (F.error_to_string error)

let fails compiled context =
  match F.evaluate_data compiled context with
  | Ok outcome -> E.is_failure outcome
  | Error error -> assert_failure (F.error_to_string error)

let test_claim_same_artifact _ =
  let compiled = compile_claim () in
  assert_bool "split payments accept"
    (succeeds compiled (spending_context [4; 6]));
  assert_bool "exact threshold accepts"
    (succeeds compiled (spending_context [10]));
  assert_bool "underpayment fails" (fails compiled (spending_context [9]));
  assert_bool "wrong recipient fails"
    (fails compiled (spending_context ~addresses:["other"] [20]));
  assert_bool "missing signer fails"
    (fails compiled (spending_context ~signatories:[] [10]));
  assert_bool "early validity fails"
    (fails compiled (spending_context ~validity_lower:99 [10]));
  assert_bool "deadline equality accepts"
    (succeeds compiled (spending_context ~validity_lower:100 [10]));
  assert_bool "source bound accepts"
    (succeeds compiled (spending_context
      [1; 1; 1; 1; 1; 1; 1; 4]));
  assert_bool "M+1 overflow fails"
    (fails compiled (spending_context
      [10; 0; 0; 0; 0; 0; 0; 0; (-1)]))

let test_bound_is_source_bound _ =
  let source_one = Str.global_replace (Str.regexp_string "UP TO 8") "UP TO 1" source in
  let compiled =
    match F.compile_claim_source ~filename:"recovery_vault_fc05-one.abas"
            ~source:source_one ~beneficiary:(Bytes.of_string "beneficiary")
            ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  assert_equal (Some (Z.of_int 1)) (F.artifact_evidence compiled).source_bound;
  assert_bool "one row accepts" (succeeds compiled (spending_context [10]));
  assert_bool "two rows overflow" (fails compiled (spending_context [10; 1]))

let test_cancel_is_separate _ =
  let compiled = compile_cancel () in
  assert_equal F.Cancel (F.validator_kind compiled);
  assert_bool "custodian accepts"
    (succeeds compiled (spending_context ~signatories:["custodian"] []));
  assert_bool "missing custodian fails"
    (fails compiled (spending_context ~signatories:[] []))

let test_authorized_first_malformed_signer_tail _ =
  let malformed_after signer context =
    replace_txinfo_field 8
      (U.DataList
         [ U.B (Bytes.of_string signer);
           U.I Z.zero ])
      context
  in
  let claim = compile_claim () in
  let valid_claim = spending_context ~signatories:["beneficiary"] [10] in
  assert_bool "Claim accepts well-formed authorized beneficiary"
    (succeeds claim valid_claim);
  assert_bool "Claim rejects malformed signer after authorized beneficiary"
    (fails claim (malformed_after "beneficiary" valid_claim));
  let cancel = compile_cancel () in
  let valid_cancel = spending_context ~signatories:["custodian"] [] in
  assert_bool "Cancel accepts well-formed authorized custodian"
    (succeeds cancel valid_cancel);
  assert_bool "Cancel rejects malformed signer after authorized custodian"
    (fails cancel (malformed_after "custodian" valid_cancel))

let test_ninth_signer_reject _ =
  let signers =
    "beneficiary" :: List.init 8 (fun index -> Printf.sprintf "extra-%d" index)
  in
  let claim = compile_claim () in
  assert_bool "Claim rejects a ninth signer"
    (fails claim (spending_context ~signatories:signers [10]));
  let cancel = compile_cancel () in
  let cancel_signers =
    "custodian" :: List.init 8 (fun index -> Printf.sprintf "extra-%d" index)
  in
  assert_bool "Cancel rejects a ninth signer"
    (fails cancel (spending_context ~signatories:cancel_signers []))

let test_claim_context_shape_validation _ =
  let compiled = compile_claim () in
  let context = spending_context [10] in
  assert_bool "wrong ScriptContext tag rejects"
    (fails compiled (replace_context_tag (Z.of_int 1) context));
  assert_bool "wrong TxInfo tag rejects"
    (fails compiled (replace_txinfo_tag (Z.of_int 1) context));
  assert_bool "missing ScriptContext field rejects"
    (fails compiled
       (replace_context_fields (drop_last (fields_of_context context)) context));
  assert_bool "extra ScriptContext field rejects"
    (fails compiled
       (replace_context_fields (fields_of_context context @ [U.I Z.zero]) context));
  assert_bool "missing TxInfo field rejects"
    (fails compiled
       (replace_txinfo_fields (drop_last (fields_of_txinfo context)) context));
  assert_bool "extra TxInfo field rejects"
    (fails compiled
       (replace_txinfo_fields (fields_of_txinfo context @ [U.I Z.zero]) context))

let test_evidence_and_determinism _ =
  let one = compile_claim () in
  let two = compile_claim () in
  let a = F.artifact_evidence one in
  let b = F.artifact_evidence two in
  assert_equal a.fingerprint b.fingerprint;
  assert_equal a.cps_text b.cps_text;
  assert_equal a.uplc_text b.uplc_text;
  assert_equal a.compact_uplc_text b.compact_uplc_text;
  assert_equal a.source_map b.source_map;
  assert_equal a.sizes b.sizes;
  assert_equal ["ctx"] a.runtime_parameters;
  assert_equal "Spending" a.purpose;
  assert_equal "Residual" a.residual_mode;
  assert_equal "recovery_vault_fc05.abas" a.source_filename;
  List.iter
    (fun name ->
      assert_bool ("missing semantic site " ^ name)
        (List.exists (fun site -> site.F.name = name) a.semantic_sites))
    ["loop"; "projection"; "filter"; "sum"; "accumulator-use";
     "threshold"; "overflow"; "signer"; "validity"; "accept"];
  (match a.unemitted_sites with
   | [{ F.name = "accumulator-use"; _ }] -> ()
   | [] -> assert_failure "expected one unemitted accumulator-use site"
   | [site] ->
       assert_failure ("unexpected unemitted site: " ^ site.F.name)
   | sites ->
       assert_failure
         (Printf.sprintf "expected one unemitted site, got %d"
            (List.length sites)));
  assert_bool "accumulator-use is not claimed as generated"
    (not (List.exists (fun name -> name = "accumulator-use") a.generated_names));
  assert_bool "generated names are unique"
    (List.length a.generated_names = List.length (List.sort_uniq String.compare a.generated_names));
  assert_equal a.generated_names
    (List.map (fun site -> site.F.name) a.generated_locations);
  (* [generated_use_names] and [generated_use_locations] are the public
     pre-projection tables.  Check every entry by its own name: a shared
     source span must never make one role stand in for another. *)
  assert_equal a.F.generated_use_names
    (List.map (fun site -> site.F.name) a.F.generated_use_locations);
  List.iter (assert_public_use_site a) a.F.generated_use_names;
  assert_equal 1
    (count_equal
       ("a4g_" ^ encode_name "adabasic-a4g-fc05-claim" ^ "_" ^
        encode_name "signer" ^ "_" ^ encode_name "signer_loop" ^ "_0")
       a.generated_names);
  let expected_context_name =
    "a4g_" ^ encode_name "adabasic-a4g-fc05-claim" ^ "_" ^
    encode_name "signer" ^ "_" ^ encode_name "context_pair" ^ "_0"
  in
  assert_equal 1 (count_equal expected_context_name a.generated_names);
  assert_equal 1
    (List.length (List.filter (fun site -> site.F.name = "signer")
       a.semantic_sites));
  assert_equal
    ["loop"; "projection"; "filter"; "sum"; "threshold"; "overflow";
     "signer"; "validity"; "accept"]
    (List.filter (fun name -> name <> "accumulator-use")
       (List.map (fun site -> site.F.name) a.semantic_sites));
  assert_equal
    ["loop", 8, 1, 14, 12; "projection", 10, 9, 10, 24;
     "filter", 9, 6, 9, 41; "sum", 10, 5, 10, 34;
     "accumulator-use", 10, 30, 10, 34; "threshold", 17, 1, 17, 28;
     "overflow", 8, 46, 8, 47; "signer", 15, 1, 15, 43;
     "validity", 16, 1, 16, 58; "accept", 18, 1, 18, 7]
    (List.map
       (fun site -> site.F.name, site.F.span.start.line,
         site.F.span.start.column, site.F.span.stop.line,
         site.F.span.stop.column)
       a.semantic_sites);
  List.iter
    (fun needle -> assert_contains a.cps_text needle)
    [ "letcont"; "ctx"; "unConstrData("; "unListData("; "nullList(";
      "headList("; "tailList("; "equalsByteString("; "if "; "fix";
      "+("; "<=("; "halt(" ];
  List.iter
    (fun forbidden ->
      assert_bool ("forbidden structural evidence " ^ forbidden)
        (not (contains (a.cps_text ^ a.uplc_text) forbidden)))
    [ "TSelect"; "live-loop-row"; "Accepted"; "Rejected"; "Unit_success" ];
  assert_contains a.cps_text (generated_role "paid_loop_self");
  assert_contains a.cps_text (generated_role "paid_overflow_bound_result");
  assert_contains a.cps_text (generated_role "paid_projection_head");
  assert_contains a.cps_text (generated_role "paid_filter_matches");
  assert_contains a.cps_text (generated_role "paid_sum_add_k");
  assert_contains a.cps_text (generated_role "paid_threshold_result");
  assert_contains a.cps_text (generated_role "signer_loop");
  (* S-01 removes the private/public value binder [validity_compare].  The
     surviving continuation is stable executable evidence for this order. *)
  assert_contains a.cps_text (generated_role "validity_compare_k");
  List.iter
    (fun role ->
      match List.find_opt
              (fun name -> contains name (generated_role role))
              a.F.generated_use_names with
      | Some name -> assert_public_use_site a name
      | None -> assert_failure ("missing surviving public role " ^ role))
    [ "paid_loop_self"; "paid_overflow_bound_result";
      "paid_projection_head"; "paid_filter_matches"; "paid_sum_add_k";
      "paid_threshold_result"; "signer_loop"; "validity_compare_k" ];
  List.iter
    (fun role ->
      let marker = generated_role role in
      assert_bool ("removed semantic role reintroduced: " ^ role)
        (not (contains a.cps_text marker
              || List.exists (fun name -> contains name marker)
                   a.F.generated_use_names
              || List.exists (fun site -> contains site.F.name marker)
                   a.F.generated_use_locations)))
    [ "validity_lower_data"; "validity_lower"; "validity_compare" ];
  assert_bool "raw private binders are not public use-sites"
    (List.for_all (fun name -> not (is_raw_private_name name))
       a.F.generated_use_names);
  assert_bool "raw private binders are not public locations"
    (List.for_all
       (fun site -> not (is_raw_private_name site.F.name))
       a.F.generated_use_locations);
  assert_before a.cps_text (generated_role "paid_overflow_bound_result")
    (generated_role "paid_projection_head");
  assert_before a.cps_text (generated_role "signer_loop")
    (generated_role "validity_compare_k");
  assert_before a.cps_text (generated_role "validity_compare_k")
    (generated_role "paid_overflow_bound_result");
  assert_bool "pretty ceiling" (a.sizes.pretty_uplc_bytes <= 120000)

let test_negative_parameters _ =
  match F.compile_claim_source ~filename:"recovery_vault_fc05.abas" ~source
          ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int (-1))
          ~minimum:Z.zero with
  | Error error -> assert_equal F.parameter_error error.code
  | Ok _ -> assert_failure "negative deadline was accepted"

let test_measure_accepting_context _ =
  let compiled = compile_claim () in
  match F.measure_data compiled (spending_context [10]) with
  | Error error -> assert_failure (F.error_to_string error)
  | Ok measurement ->
      let availability_bytes = function
        | F.Available value -> string_of_int value
        | F.Unavailable reason -> "unavailable:" ^ reason
      in
      let sizes = measurement.F.sizes in
      Printf.printf
        "FC05 Claim fingerprint=%s measured pretty=%d compact=%s map=%s flat=%s double=%s cost=%s\n%!"
        (F.artifact_evidence compiled).fingerprint
        sizes.pretty_uplc_bytes
        (availability_bytes sizes.compact_uplc_bytes)
        (availability_bytes sizes.source_map_bytes)
        (availability_bytes sizes.flat_uplc_bytes)
        (availability_bytes sizes.double_cbor_bytes)
        (match measurement.execution_cost with
         | F.Measured { cpu; memory } ->
             Printf.sprintf "cpu=%d mem=%d" cpu memory
         | F.Cost_unavailable reason -> "unavailable:" ^ reason);
      (match measurement.runtime_verdict with
       | F.Unit_success -> ()
       | F.Real_failure message -> assert_failure message
       | F.Unsupported message -> assert_failure message);
      assert_available_under "Claim compact" 40000 sizes.compact_uplc_bytes;
      assert_available_under "Claim source map" 100000 sizes.source_map_bytes;
      assert_available_under "Claim flat" 1100 sizes.flat_uplc_bytes;
      assert_available_under "Claim double-CBOR" 1100 sizes.double_cbor_bytes;
      assert_measured_cost "Claim cost" measurement.execution_cost

let test_measure_cancel _ =
  let compiled = compile_cancel () in
  match F.measure_data compiled (spending_context ~signatories:["custodian"] []) with
  | Error error -> assert_failure (F.error_to_string error)
  | Ok measurement ->
      let size = function
        | F.Available value -> string_of_int value
        | F.Unavailable reason -> "unavailable:" ^ reason
      in
      Printf.printf "FC05 Cancel fingerprint=%s measured pretty=%d compact=%s map=%s flat=%s double=%s cost=%s\n%!"
        (F.artifact_evidence compiled).fingerprint
        measurement.sizes.pretty_uplc_bytes
        (size measurement.sizes.compact_uplc_bytes)
        (size measurement.sizes.source_map_bytes)
        (size measurement.sizes.flat_uplc_bytes)
        (size measurement.sizes.double_cbor_bytes)
        (match measurement.execution_cost with
         | F.Measured { cpu; memory } -> Printf.sprintf "cpu=%d mem=%d" cpu memory
         | F.Cost_unavailable reason -> "unavailable:" ^ reason);
      assert_bool "cancel pretty ceiling"
        (measurement.sizes.pretty_uplc_bytes <= 25000);
      assert_available_under "cancel compact" 20000 measurement.sizes.compact_uplc_bytes;
      (match measurement.sizes.compact_uplc_bytes with
       | F.Available value when value > 16000 ->
           Printf.printf "%s: %d bytes; hard ceiling remains 20000 bytes\n%!"
             cancel_compact_margin_limitation value
       | F.Available _ -> ()
       | F.Unavailable reason ->
           assert_failure ("cancel compact unavailable: " ^ reason));
      assert_available_under "cancel source map" 30000 measurement.sizes.source_map_bytes;
      assert_available_under "cancel flat" 400 measurement.sizes.flat_uplc_bytes;
      assert_available_under "cancel double-CBOR" 400 measurement.sizes.double_cbor_bytes;
      assert_measured_cost "cancel cost" measurement.execution_cost

let test_cancel_artifact_and_live_terms _ =
  let compiled = compile_cancel () in
  let evidence = F.artifact_evidence compiled in
  let claim_evidence = F.artifact_evidence (compile_claim ()) in
  assert_equal ["ctx"] evidence.runtime_parameters;
  assert_equal "Cancel" evidence.validator_name;
  assert_equal "Spending" evidence.purpose;
  assert_equal "Residual" evidence.residual_mode;
  assert_bool "cancel compact ceiling"
    (match evidence.sizes.compact_uplc_bytes with
     | F.Available value -> value <= 20000
     | F.Unavailable _ -> false);
  assert_bool "claim has live context decoding"
    (let text = claim_evidence.cps_text in
     List.for_all (fun needle ->
       let rec find index =
         if index + String.length needle > String.length text then false
         else if String.sub text index (String.length needle) = needle then true
         else find (index + 1)
       in find 0)
       ["unConstrData"; "unListData"; "nullList"; "equalsByteString";
        "headList"; "tailList"; "+"; "<="]);
  assert_bool "cancel has only signer and accept sites"
    (List.map (fun site -> site.F.name) evidence.semantic_sites = ["signer"; "accept"])

let test_source_map_references _ =
  let evidence = F.artifact_evidence (compile_claim ()) in
  match evidence.source_map with
  | None -> assert_failure "source map was not emitted"
  | Some map ->
      assert_contains map "\"version\": 3";
      assert_contains map "\"sources\": [\"recovery_vault_fc05.abas\"]";
      let decoded =
        match Cabol_backend.Source_map_v3.decode
                ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty map with
        | Ok value -> value
        | Error error ->
            assert_failure (Cabol_backend.Source_map_v3.error_to_string error)
      in
      assert_bool "source map has named mappings" (decoded.named_mappings <> []);
      List.iter
        (fun (mapping : Cabol_backend.Source_map_v3.named_mapping) ->
          if is_raw_private_name mapping.name then
            assert_bool "raw private source-map binder is not public evidence"
              (not (List.mem mapping.name evidence.F.generated_use_names)))
        decoded.named_mappings;
      List.iter
        (fun role ->
          let marker = generated_role role in
          assert_bool ("removed semantic role in Source Map v3: " ^ role)
            (not (List.exists
                    (fun (mapping : Cabol_backend.Source_map_v3.named_mapping) ->
                      contains mapping.name marker)
                   decoded.named_mappings)))
        [ "validity_lower_data"; "validity_lower"; "validity_compare" ];
      let loc_of_site (site : F.site) : Cabol_common.Ast.loc =
        { filename = site.F.span.start.filename;
          line_start = site.F.span.start.line; line_end = site.F.span.stop.line;
          col_start = site.F.span.start.column; col_end = site.F.span.stop.column }
      in
      let candidate_locs =
        List.map (fun site -> site.F.name, loc_of_site site)
          evidence.generated_locations
      in
      let projected_names, projected_locations =
        A.Basic_source_map_evidence.project ~source_map:(Some map)
          ~use_site_names:evidence.generated_names ~loc_map:candidate_locs
      in
      assert_equal evidence.generated_names projected_names;
      assert_equal candidate_locs projected_locations

let encode_vlq value =
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" in
  let signed = if value < 0 then ((-value * 2) + 1) else value * 2 in
  let buffer = Buffer.create 8 in
  let rec loop value =
    let next = value lsr 5 in
    let digit = (value land 31) lor (if next = 0 then 0 else 32) in
    Buffer.add_char buffer alphabet.[digit];
    if next <> 0 then loop next
  in
  loop signed;
  Buffer.contents buffer

let forged_source_map ~source ~name ~mappings =
  Yojson.Safe.to_string
    (`Assoc [ "version", `Int 3;
              "sources", `List [`String source];
              "names", `List [`String name];
              "mappings", `String mappings ])

let forged_source_map_with_names ~source ~names ~mappings =
  Yojson.Safe.to_string
    (`Assoc [ "version", `Int 3;
              "sources", `List [`String source];
              "names", `List (List.map (fun name -> `String name) names);
              "mappings", `String mappings ])

let named_mapping ~line ~column =
  String.concat ""
    [ encode_vlq 0; encode_vlq 0; encode_vlq line; encode_vlq column;
      encode_vlq 0 ]

let test_source_map_exact_join_regressions _ =
  let evidence = F.artifact_evidence (compile_claim ()) in
  let target =
    match evidence.generated_locations with
    | target :: _ -> target
    | [] -> assert_failure "compiled FC05 artifact has no generated location"
  in
  let loc : Cabol_common.Ast.loc =
    { filename = target.F.span.start.filename;
      line_start = target.F.span.start.line; line_end = target.F.span.stop.line;
      col_start = target.F.span.start.column; col_end = target.F.span.stop.column }
  in
  let project_with candidate_loc map =
    A.Basic_source_map_evidence.project ~source_map:(Some map)
      ~use_site_names:[target.F.name] ~loc_map:[target.F.name, candidate_loc]
  in
  let project map = project_with loc map in
  let assert_empty label map =
    let names, locations = project map in
    assert_equal ~msg:(label ^ " generated names") [] names;
    assert_equal ~msg:(label ^ " generated locations") [] locations
  in
  let valid_mapping source line column =
    forged_source_map ~source ~name:target.F.name
      ~mappings:(named_mapping ~line ~column)
  in
  let valid_map =
    valid_mapping (".\\" ^ filename) (loc.line_start - 1) loc.col_start
  in
  let valid_names, valid_locations = project valid_map in
  assert_equal [target.F.name] valid_names;
  assert_equal [target.F.name, loc] valid_locations;
  let duplicate_name = target.F.name ^ "-duplicate" in
  let duplicate_map =
    forged_source_map_with_names ~source:(".\\" ^ filename)
      ~names:[target.F.name; duplicate_name]
      ~mappings:(
        named_mapping ~line:(loc.line_start - 1) ~column:loc.col_start
        ^ ";"
        ^ String.concat ""
            [ encode_vlq 0; encode_vlq 0; encode_vlq 0; encode_vlq 0;
              encode_vlq 1 ])
  in
  let duplicate_names, duplicate_locations =
    A.Basic_source_map_evidence.project ~source_map:(Some duplicate_map)
      ~use_site_names:[duplicate_name; target.F.name; duplicate_name]
      ~loc_map:[target.F.name, loc; target.F.name, loc;
                duplicate_name, loc; duplicate_name, loc]
  in
  assert_equal [duplicate_name; target.F.name] duplicate_names;
  assert_equal [duplicate_name, loc; target.F.name, loc] duplicate_locations;
  assert_equal duplicate_names (List.map fst duplicate_locations);
  assert_empty "retained but unreferenced name"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"A");
  assert_empty "wrong source path"
    (valid_mapping "different.abas" (loc.line_start - 1) loc.col_start);
  assert_empty "wrong original line"
    (valid_mapping filename loc.line_start loc.col_start);
  assert_empty "wrong original column"
    (valid_mapping filename (loc.line_start - 1) (loc.col_start + 1));
  assert_empty "malformed map" "{";
  assert_empty "structurally invalid map"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"AA");
  assert_empty "overflowed map"
    (forged_source_map ~source:filename ~name:target.F.name
       ~mappings:(String.make 13 'g' ^ "A"));
  assert_empty "valid empty map"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"");
  let invalid_line = { loc with line_start = 0 } in
  let invalid_column = { loc with col_start = -1 } in
  let empty_filename = { loc with filename = "" } in
  let names, locations = project_with invalid_line valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let names, locations = project_with invalid_column valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let names, locations = project_with empty_filename valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let omitted_name = target.F.name ^ "-omitted" in
  let exact_mappings =
    named_mapping ~line:(loc.line_start - 1) ~column:loc.col_start
    ^ ";"
    ^ String.concat ""
        [ encode_vlq 0; encode_vlq 0; encode_vlq 0; encode_vlq 0;
          encode_vlq 1 ]
  in
  let names, locations =
    A.Basic_source_map_evidence.project
      ~source_map:(Some
        (forged_source_map_with_names ~source:(".\\" ^ filename)
           ~names:[target.F.name; omitted_name] ~mappings:exact_mappings))
      ~use_site_names:[target.F.name]
      ~loc_map:[target.F.name, loc; omitted_name, loc]
  in
  assert_equal [target.F.name] names;
  assert_equal [target.F.name, loc] locations

let test_policy_copy_and_identity _ =
  let beneficiary = Bytes.of_string "beneficiary" in
  let compiled =
    match F.compile_claim_source ~filename:"recovery_vault_fc05.abas" ~source
            ~beneficiary ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  let before_evidence = F.artifact_evidence compiled in
  let before = before_evidence.fingerprint in
  let before_identity = before_evidence.policy_identity in
  Bytes.fill beneficiary 0 (Bytes.length beneficiary) 'x';
  assert_equal before (F.artifact_evidence compiled).fingerprint;
  assert_equal before_identity (F.artifact_evidence compiled).policy_identity;
  let changed_beneficiary =
    match F.compile_claim_source ~filename ~source
            ~beneficiary:(Bytes.of_string "other-beneficiary")
            ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  assert_bool "beneficiary changes policy identity"
    (before_identity <> (F.artifact_evidence changed_beneficiary).policy_identity);
  assert_bool "beneficiary changes artifact"
    (before <> (F.artifact_evidence changed_beneficiary).fingerprint);
  let changed_deadline = compile_claim ~deadline:101 () in
  assert_bool "deadline changes policy identity"
    (before_identity <> (F.artifact_evidence changed_deadline).policy_identity);
  let changed = compile_claim ~minimum:11 () in
  assert_bool "minimum changes policy identity"
    (before_identity <> (F.artifact_evidence changed).policy_identity);
  assert_bool "policy changes artifact identity"
    (before <> (F.artifact_evidence changed).fingerprint);
  let changed_bound_source = Str.global_replace
      (Str.regexp_string "UP TO 8") "UP TO 7" source in
  let changed_bound =
    match F.compile_claim_source ~filename ~source:changed_bound_source
            ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
            ~minimum:(Z.of_int 10) with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  assert_bool "source bound changes policy identity"
    (before_identity <> (F.artifact_evidence changed_bound).policy_identity);
  assert_bool "source bound changes artifact"
    (before <> (F.artifact_evidence changed_bound).fingerprint)

let test_reference_and_compiled_agree _ =
  let compiled = compile_claim () in
  let checked =
    match A.Basic_check.check_source ~filename:"recovery_vault_fc05.abas" source with
    | Ok contract -> contract
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  let reference ~signers ~validity addresses amounts =
    let rec outputs addresses amounts acc =
      match addresses, amounts with
      | address :: addresses, amount :: amounts ->
          outputs addresses amounts
            ({ R.payment_credential = address; lovelace = Z.of_int amount } :: acc)
      | [], [] -> List.rev acc
      | _, _ -> []
    in
    match R.evaluate_validator_with_context checked ~validator:"Claim"
            { R.signer_bytes = signers; validity_lower = Z.of_int validity;
              outputs = outputs addresses amounts [] }
            [R.PaymentKeyHash "beneficiary"; R.PosixTime (Z.of_int 100);
             R.Lovelace (Z.of_int 10)] with
    | Ok { R.decision = R.Accepted; _ } -> true
    | Ok { R.decision = R.Rejected _; _ } -> false
    | Error error -> assert_failure (R.error_to_string error)
  in
  let cases =
    [ ["beneficiary"], 100, ["beneficiary"; "beneficiary"], [4; 6];
      ["beneficiary"], 100, ["beneficiary"], [9];
      ["beneficiary"], 100, ["other"], [20];
      [], 100, ["beneficiary"], [10];
      ["beneficiary"], 99, ["beneficiary"], [10] ]
  in
  List.iter
    (fun (signers, validity, addresses, amounts) ->
      let expected = reference ~signers ~validity addresses amounts in
      let actual = succeeds compiled
        (spending_context ~signatories:signers ~validity_lower:validity
           ~addresses amounts) in
      assert_equal ~msg:"Basic_eval and compiled CEK disagree" expected actual)
    cases

let test_malformed_rows_and_failure_precedence _ =
  let compiled = compile_claim () in
  assert_bool "malformed selected output fails"
    (fails compiled (malformed_context [malformed_output]));
  assert_bool "missing signer isolates malformed later data"
    (fails compiled
       (malformed_context ~signatories:[] [malformed_output]));
  assert_bool "early validity isolates malformed later data"
    (fails compiled
       (malformed_context ~validity_lower:99 [malformed_output]));
  assert_bool "malformed validity rejects"
    (fails compiled
       (replace_txinfo_field 7 (U.I Z.zero) (spending_context [10])));
  let m_plus_one_final_row_malformed =
    [ U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I (Z.of_int 10)])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      malformed_output ]
  in
  assert_bool "M+1 malformed final row fails"
    (fails compiled (malformed_context m_plus_one_final_row_malformed))

let test_source_bound_admission _ =
  for bound = 1 to 8 do
    let bounded_source =
      Str.global_replace (Str.regexp_string "UP TO 8")
        (Printf.sprintf "UP TO %d" bound) source
    in
    let compiled =
      match F.compile_claim_source ~filename ~source:bounded_source
              ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
              ~minimum:(Z.of_int 10) with
      | Ok value -> value
      | Error error -> assert_failure (F.error_to_string error)
    in
    assert_equal (Some (Z.of_int bound))
      (F.artifact_evidence compiled).source_bound
  done;
  let zero_source = Str.global_replace (Str.regexp_string "UP TO 8") "UP TO 0" source in
  let zero_error = compile_claim_error zero_source in
  assert_equal "ABAS-A4G-BOUND-ZERO" zero_error.code;
  let nine_source = Str.global_replace (Str.regexp_string "UP TO 8") "UP TO 9" source in
  let nine_error = compile_claim_error nine_source in
  assert_equal "ABAS-A4G-BOUND-TOO-LARGE" nine_error.code

let test_canonical_envelope _ =
  let mixed =
    String.map
      (fun character ->
        if character >= 'A' && character <= 'Z' then Char.lowercase_ascii character
        else Char.uppercase_ascii character)
      source
  in
  (match F.compile_claim_source ~filename ~source:mixed
           ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
           ~minimum:(Z.of_int 10) with
   | Ok _ -> ()
   | Error error -> assert_failure (F.error_to_string error));
  let with_function =
    Str.global_replace
      (Str.regexp_string "TARGET Cardano.PlutusV3\n")
      "TARGET Cardano.PlutusV3\nFUNCTION Extra() AS Integer\nRETURN 1\nEND FUNCTION\n"
      source
  in
  assert_equal ~msg:"FUNCTION mutation code" F.canonical_envelope
    (compile_claim_error with_function).code;
  let with_extra = canonical_source_with
      "VALIDATOR Extra SPENDING\nACCEPT\nEND VALIDATOR" in
  assert_equal F.canonical_envelope (compile_claim_error with_extra).code;
  let without_cancel =
    Str.global_replace
      (Str.regexp_string
         "VALIDATOR Cancel SPENDING\nPARAMETER Custodian AS PaymentKeyHash\nREQUIRE TRANSACTION_SIGNED_BY(Custodian)\nACCEPT\nEND VALIDATOR\n")
      "" source
  in
  assert_equal F.canonical_envelope (compile_claim_error without_cancel).code;
  let reordered =
    let claim_start = first_index source "VALIDATOR Claim SPENDING" in
    let cancel_start = first_index source "VALIDATOR Cancel SPENDING" in
    match claim_start, cancel_start with
    | Some claim_start, Some cancel_start ->
        let claim = String.sub source claim_start (cancel_start - claim_start) in
        let cancel_end = first_index source "END CONTRACT" in
        (match cancel_end with
         | Some cancel_end ->
             let prefix = String.sub source 0 claim_start in
             let cancel = String.sub source cancel_start (cancel_end - cancel_start) in
             prefix ^ cancel ^ claim ^ "END CONTRACT"
         | None -> source)
    | _ -> source
  in
  assert_equal F.canonical_envelope (compile_claim_error reordered).code;
  let wrong_purpose = Str.global_replace
      (Str.regexp_string "VALIDATOR Cancel SPENDING")
      "VALIDATOR Cancel MINTING" source in
  assert_equal F.unsupported_validator (compile_claim_error wrong_purpose).code;
  let wrong_parameter = Str.global_replace
      (Str.regexp_string "PARAMETER Beneficiary AS PaymentKeyHash")
      "PARAMETER Alias AS PaymentKeyHash" source in
  let wrong_parameter_error = compile_claim_error wrong_parameter in
  assert_equal ~msg:"aliased parameter code" "ABAS-E2204"
    wrong_parameter_error.code;
  let reordered_parameters = Str.global_replace
      (Str.regexp_string
         "PARAMETER Beneficiary AS PaymentKeyHash\nPARAMETER Deadline AS PosixTime")
      "PARAMETER Deadline AS PosixTime\nPARAMETER Beneficiary AS PaymentKeyHash" source in
  assert_equal F.parameter_error (compile_claim_error reordered_parameters).code;
  let extra_statement = Str.global_replace
      (Str.regexp_string "ACCEPT\nEND VALIDATOR")
      "ACCEPT\nREQUIRE TRUE\nEND VALIDATOR" source in
  assert_equal ~msg:"extra statement code" "ABAS-E2104"
    (compile_claim_error extra_statement).code

let test_all_size_ceilings _ =
  let claim = compile_claim () in
  let cancel = compile_cancel () in
  let claim_evidence = F.artifact_evidence claim in
  let cancel_evidence = F.artifact_evidence cancel in
  assert_bool "Claim pretty ceiling" (claim_evidence.sizes.pretty_uplc_bytes <= 120000);
  assert_available_under "Claim compact" 40000 claim_evidence.sizes.compact_uplc_bytes;
  assert_available_under "Claim source map" 100000 claim_evidence.sizes.source_map_bytes;
  assert_bool "Cancel pretty ceiling" (cancel_evidence.sizes.pretty_uplc_bytes <= 25000);
  assert_available_under "Cancel compact" 20000 cancel_evidence.sizes.compact_uplc_bytes;
  assert_available_under "Cancel source map" 30000 cancel_evidence.sizes.source_map_bytes;
  List.iter
    (fun (label, compiled, flat_cap, double_cap, context) ->
      match F.measure_data compiled context with
      | Error error -> assert_failure (F.error_to_string error)
      | Ok measurement ->
          assert_available_under (label ^ " flat") flat_cap
            measurement.sizes.flat_uplc_bytes;
          assert_available_under (label ^ " double-CBOR") double_cap
            measurement.sizes.double_cbor_bytes;
          (match measurement.execution_cost with
           | cost -> assert_measured_cost (label ^ " cost") cost))
    [ ("Claim", claim, 1100, 1100, spending_context [10]);
      ("Cancel", cancel, 400, 400,
       spending_context ~signatories:["custodian"] []) ]

let suite = "a4g-fc05-residual" >::: [
  "claim same artifact" >:: test_claim_same_artifact;
  "source bound" >:: test_bound_is_source_bound;
  "cancel separate" >:: test_cancel_is_separate;
  "authorized first malformed signer tail" >::
    test_authorized_first_malformed_signer_tail;
  "ninth signer reject" >:: test_ninth_signer_reject;
  "Claim context shape validation" >:: test_claim_context_shape_validation;
  "evidence determinism" >:: test_evidence_and_determinism;
  "negative policy" >:: test_negative_parameters;
  "measure accepting context" >:: test_measure_accepting_context;
  "measure cancel" >:: test_measure_cancel;
  "cancel artifact and live terms" >:: test_cancel_artifact_and_live_terms;
  "source map references" >:: test_source_map_references;
  "source map exact joins" >:: test_source_map_exact_join_regressions;
  "policy copy and identity" >:: test_policy_copy_and_identity;
  "reference and compiled agreement" >:: test_reference_and_compiled_agree;
  "malformed rows and failure precedence" >:: test_malformed_rows_and_failure_precedence;
  "source bound admission" >:: test_source_bound_admission;
  "canonical envelope" >:: test_canonical_envelope;
  "all size ceilings" >:: test_all_size_ceilings;
]

let () = run_test_tt_main suite
