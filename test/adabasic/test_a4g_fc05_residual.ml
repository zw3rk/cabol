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

let encode_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter
    (fun character ->
      Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code character)))
    text;
  Buffer.contents buffer

let generated_role role = "_" ^ encode_name role ^ "_"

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
  assert_contains a.cps_text (generated_role "validity_compare");
  assert_before a.cps_text (generated_role "paid_overflow_bound_result")
    (generated_role "paid_projection_head");
  assert_before a.cps_text (generated_role "signer_loop")
    (generated_role "validity_compare");
  assert_before a.cps_text (generated_role "validity_compare")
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
      assert_available_under "Claim flat" 650 sizes.flat_uplc_bytes;
      assert_available_under "Claim double-CBOR" 650 sizes.double_cbor_bytes;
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
        (measurement.sizes.pretty_uplc_bytes <= 20000);
      assert_available_under "cancel compact" 8000 measurement.sizes.compact_uplc_bytes;
      (match measurement.sizes.compact_uplc_bytes with
       | F.Available value when value > 6400 ->
           Printf.printf "%s: %d bytes; hard ceiling remains 8000 bytes\n%!"
             cancel_compact_margin_limitation value
       | F.Available _ -> ()
       | F.Unavailable reason ->
           assert_failure ("cancel compact unavailable: " ^ reason));
      assert_available_under "cancel source map" 30000 measurement.sizes.source_map_bytes;
      assert_available_under "cancel flat" 200 measurement.sizes.flat_uplc_bytes;
      assert_available_under "cancel double-CBOR" 210 measurement.sizes.double_cbor_bytes;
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
     | F.Available value -> value <= 8000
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

let map_field map marker closing =
  match first_index map marker with
  | None -> None
  | Some start ->
      let start = start + String.length marker in
      (match first_index (String.sub map start (String.length map - start)) closing with
       | None -> None
       | Some stop -> Some (String.sub map start stop))

let map_names map =
  match map_field map "\"names\": [" "]" with
  | None -> []
  | Some text ->
      List.filter_map
        (fun item ->
          let item = String.trim item in
          if String.length item >= 2 && item.[0] = '"'
             && item.[String.length item - 1] = '"' then
            Some (String.sub item 1 (String.length item - 2))
          else None)
        (String.split_on_char ',' text)

let base64_value = function
  | 'A' .. 'Z' as c -> Some (Char.code c - Char.code 'A')
  | 'a' .. 'z' as c -> Some (Char.code c - Char.code 'a' + 26)
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0' + 52)
  | '+' -> Some 62
  | '/' -> Some 63
  | _ -> None

let decode_vlq segment =
  let length = String.length segment in
  let rec loop index shift value acc =
    if index >= length then Some (List.rev acc)
    else
      match base64_value segment.[index] with
      | None -> None
      | Some digit ->
          let continuation = digit land 32 <> 0 in
          let next_value = value lor ((digit land 31) lsl shift) in
          if continuation then loop (index + 1) (shift + 5) next_value acc
          else
            let signed =
              if next_value land 1 = 0 then next_value lsr 1
              else -(next_value lsr 1)
            in
            loop (index + 1) 0 0 (signed :: acc)
  in
  loop 0 0 0 []

let mapped_name_indices mappings =
  let name_index = ref 0 in
  let decode_segment segment =
    match decode_vlq segment with
    | Some (_ :: _ :: _ :: _ :: name_delta :: _) ->
        name_index := !name_index + name_delta;
        Some !name_index
    | Some _ -> None
    | None -> None
  in
  List.concat
    (List.map
       (fun line ->
         List.filter_map decode_segment (String.split_on_char ',' line))
       (String.split_on_char ';' mappings))

let test_source_map_references _ =
  let evidence = F.artifact_evidence (compile_claim ()) in
  match evidence.source_map with
  | None -> assert_failure "source map was not emitted"
  | Some map ->
      assert_contains map "\"version\": 3";
      assert_contains map "\"sources\": [\"recovery_vault_fc05.abas\"]";
      let names = map_names map in
      let mappings =
        match map_field map "\"mappings\": \"" "\"" with
        | Some value -> value
        | None -> assert_failure "source map has no mappings field"
      in
      let indices = mapped_name_indices mappings in
      assert_bool "source map mappings are nonempty" (indices <> []);
      List.iter
        (fun generated ->
          assert_bool ("generated name absent from map names: " ^ generated)
            (List.mem generated names);
          match List.find_opt
                  (fun (_, name) -> String.equal generated name)
                  (List.mapi (fun index name -> index, name) names) with
          | Some (index, _) ->
              assert_bool ("generated name is not referenced by mappings: " ^ generated)
                (List.mem index indices)
          | None -> assert_failure "generated name lookup failed")
        evidence.generated_names;
      List.iter
        (fun generated ->
          let expected_site =
            List.find_opt
              (fun site ->
                site.F.name <> "accumulator-use"
                && contains generated ("_" ^ encode_name site.F.name ^ "_"))
              evidence.semantic_sites
          in
          match expected_site with
          | None -> assert_failure ("generated name has no checked site: " ^ generated)
          | Some site ->
              match List.find_opt (fun location -> location.F.name = generated)
                      evidence.generated_locations with
              | None -> assert_failure ("generated name has no location: " ^ generated)
              | Some location -> assert_equal site.F.span location.F.span)
        evidence.generated_names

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
  assert_bool "Cancel pretty ceiling" (cancel_evidence.sizes.pretty_uplc_bytes <= 20000);
  assert_available_under "Cancel compact" 8000 cancel_evidence.sizes.compact_uplc_bytes;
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
    [ ("Claim", claim, 650, 650, spending_context [10]);
      ("Cancel", cancel, 200, 210,
       spending_context ~signatories:["custodian"] []) ]

let suite = "a4g-fc05-residual" >::: [
  "claim same artifact" >:: test_claim_same_artifact;
  "source bound" >:: test_bound_is_source_bound;
  "cancel separate" >:: test_cancel_is_separate;
  "evidence determinism" >:: test_evidence_and_determinism;
  "negative policy" >:: test_negative_parameters;
  "measure accepting context" >:: test_measure_accepting_context;
  "measure cancel" >:: test_measure_cancel;
  "cancel artifact and live terms" >:: test_cancel_artifact_and_live_terms;
  "source map references" >:: test_source_map_references;
  "policy copy and identity" >:: test_policy_copy_and_identity;
  "reference and compiled agreement" >:: test_reference_and_compiled_agree;
  "malformed rows and failure precedence" >:: test_malformed_rows_and_failure_precedence;
  "source bound admission" >:: test_source_bound_admission;
  "canonical envelope" >:: test_canonical_envelope;
  "all size ceilings" >:: test_all_size_ceilings;
]

let () = run_test_tt_main suite
