open OUnit2

module A = Cabol_adabasic
module F = A.Basic_fc01_residual
module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module Opt = Cabol_common.Optimization_level

let filename = "vesting_fc01.abas"
let beneficiary = Bytes.of_string "beneficiary"
let alternate = Bytes.of_string "alternate"
let source = {|CONTRACT Fc01Vesting
TARGET Cardano.PlutusV3
TYPE Signers AS LIST OF PaymentKeyHash MAX 8
VALIDATOR Claim SPENDING
PARAMETER TxSigners AS Signers
PARAMETER Beneficiary AS PaymentKeyHash
PARAMETER TxValidityLower AS PosixTime
PARAMETER Deadline AS PosixTime
REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)
REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)
ACCEPT
END VALIDATOR
END CONTRACT|}

(* Ruling 25: artifacts-and-evidence fidelity pins the O1 lowering. *)
let compile ?(deadline = Z.of_int 100) () =
  match F.compile_source_with ~requested_optimization:(Some Opt.O1)
          ~filename ~source ~beneficiary ~deadline with
  | Ok value -> value
  | Error error -> assert_failure (F.error_to_string error)

let context ?(signers = ["beneficiary"]) ?(validity_lower = 100) () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories:signers ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 1; lovelace_need = 1;
         datum_beneficiary = "beneficiary" })

let accepted compiled data =
  match F.evaluate_data compiled data with
  | Ok (E.Success (E.VConst U.Unit)) -> true
  | Ok _ | Error _ -> false

let rejected compiled data = not (accepted compiled data)

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

let encode_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter
    (fun character ->
      Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code character)))
    text;
  Buffer.contents buffer

let generated_name ~scope ~site ~role =
  "a4g_" ^ encode_name scope ^ "_" ^ encode_name site ^ "_"
  ^ encode_name role ^ "_0"

let host_reference signers validity_lower =
  List.length signers <= 8
  && validity_lower >= 100
  && List.exists (String.equal "beneficiary") signers

let replace_nth index value values =
  List.mapi (fun current item -> if current = index then value else item) values

let map_txinfo context transform =
  match context with
  | U.Constr (context_tag, txinfo :: rest) ->
      (match txinfo with
       | U.Constr (txinfo_tag, fields) ->
           U.Constr (context_tag, U.Constr (txinfo_tag, transform fields) :: rest)
       | _ -> assert_failure "fixture did not contain a TxInfo Constr")
  | _ -> assert_failure "fixture did not contain a ScriptContext Constr"

let replace_validity_range_tag tag context =
  map_txinfo context (fun fields ->
    match List.nth_opt fields 7 with
    | Some (U.Constr (_, range_fields)) ->
        replace_nth 7 (U.Constr (Z.of_int tag, range_fields)) fields
    | Some _ -> assert_failure "fixture validity range was not a Constr"
    | None -> assert_failure "fixture did not contain a validity range field")

let replace_validity_range_fields range_fields context =
  map_txinfo context (fun fields ->
    replace_nth 7 (U.Constr (Z.zero, range_fields)) fields)

let replace_txinfo context txinfo =
  match context with
  | U.Constr (context_tag, _old :: rest) -> U.Constr (context_tag, txinfo :: rest)
  | _ -> assert_failure "fixture did not contain a ScriptContext Constr"

let context_with_signatory_data signatories =
  map_txinfo (context ()) (fun fields -> replace_nth 8 (U.DataList signatories) fields)

let assert_live_matrix compiled =
  let matrix =
    [ (["beneficiary"], 100);
      (["beneficiary"], 101);
      (["alternate"], 100);
      ([], 100);
      (["beneficiary"], 99);
      (["alternate"; "beneficiary"], 100);
      (["beneficiary"; "alternate"], 100);
      (["alternate"; "beneficiary"; "beneficiary"], 100);
      (["beneficiary"; "x"; "x"; "x"; "x"; "x"; "x"; "x"], 100);
      (["beneficiary"; "x"; "x"; "x"; "x"; "x"; "x"; "x"; "x"], 100);
      (["alternate"; "x"; "x"; "x"; "x"; "x"; "x"; "x"], 100) ]
  in
  List.iter
    (fun (signers, validity_lower) ->
      let expected = host_reference signers validity_lower in
      assert_equal ~msg:(String.concat "," signers ^ ":" ^ string_of_int validity_lower)
        expected
        (accepted compiled (context ~signers ~validity_lower ())))
    matrix;
  assert_bool "eight-signatory bound accepts a matching beneficiary"
    (accepted compiled
       (context ~signers:["x"; "x"; "x"; "x"; "x"; "x"; "x"; "beneficiary"] ()));
  assert_bool "ninth signatory rejects before beneficiary membership"
    (not
       (accepted compiled
          (context
             ~signers:
               [ "x"; "x"; "x"; "x"; "x"; "x"; "x"; "beneficiary"; "x" ]
             ())));
  assert_bool "MAX 8 overflows before a ninth matching signer"
    (not
       (accepted compiled
          (context
             ~signers:
               [ "x"; "x"; "x"; "x"; "x"; "x"; "x"; "x"; "beneficiary" ]
             ())))

let assert_malformed_context_matrix compiled =
  let base = context () in
  let malformed =
    [ ("non-Constr ScriptContext", U.I Z.zero);
      ("wrong ScriptContext tag",
       match base with
       | U.Constr (_, fields) -> U.Constr (Z.of_int 1, fields)
       | _ -> assert_failure "fixture did not contain a ScriptContext Constr");
      ("missing ScriptContext field",
       match base with
       | U.Constr (tag, _ :: fields) -> U.Constr (tag, fields)
       | _ -> assert_failure "fixture did not contain a ScriptContext Constr");
      ("extra ScriptContext field",
       match base with
       | U.Constr (tag, fields) -> U.Constr (tag, fields @ [U.I Z.zero])
       | _ -> assert_failure "fixture did not contain a ScriptContext Constr");
      ("non-Constr TxInfo", replace_txinfo base (U.I Z.zero));
      ("wrong TxInfo tag",
       match base with
       | U.Constr (context_tag, U.Constr (_, fields) :: rest) ->
           U.Constr (context_tag, U.Constr (Z.of_int 1, fields) :: rest)
       | _ -> assert_failure "fixture did not contain a TxInfo Constr");
      ("missing TxInfo field",
       map_txinfo base (fun fields -> List.rev (List.tl (List.rev fields))));
      ("extra TxInfo field",
       map_txinfo base (fun fields -> fields @ [U.I Z.zero]));
      ("non-list signatories",
       map_txinfo base (fun fields -> replace_nth 8 (U.I Z.zero) fields));
      ("malformed signatory element",
       context_with_signatory_data [U.I Z.zero]);
      ("malformed validity data",
       map_txinfo base (fun fields -> replace_nth 7 (U.I (Z.of_int 100)) fields));
      ("short validity range",
       replace_validity_range_fields [U.I (Z.of_int 100)] base);
      ("long validity range",
       replace_validity_range_fields
         [U.I (Z.of_int 100); U.I (Z.of_int 200); U.I (Z.of_int 300)] base);
      ("missing validity lower bound",
       map_txinfo base (fun fields -> replace_nth 7 (Cabol_kernel.Sc_fixture.data_script_info_spending_no_datum ~tx_id:"s02-fixture" ~index:0) fields)) ]
  in
  List.iter
    (fun (label, data) -> assert_bool (label ^ " must reject or fail") (rejected compiled data))
    malformed

let test_live_matrix _ =
  let compiled = compile () in
  assert_live_matrix compiled;
  assert_malformed_context_matrix compiled;
  assert_bool "canonical validity range tag accepts"
    (accepted compiled (context ()));
  assert_bool "wrong validity range tag rejects or fails closed"
    (rejected compiled (replace_validity_range_tag 1 (context ())))

let test_checked_boundary _ =
  let replace needle replacement =
    Str.global_replace (Str.regexp_string needle) replacement source
  in
  let expect code altered =
    match F.compile_source ~filename ~source:altered ~beneficiary
            ~deadline:(Z.of_int 100) with
    | Ok _ -> assert_failure "mutated FC01 source unexpectedly compiled"
    | Error error -> assert_equal ~printer:(fun value -> value) code error.code
  in
  (match
     F.compile_source ~filename
       ~source:(replace "Fc01Vesting" "OtherContract") ~beneficiary
       ~deadline:(Z.of_int 100)
   with
   | Error error ->
       assert_failure
         ("GEN-1: renamed FC01 must compile: " ^ F.error_to_string error)
   | Ok _ -> ());
  expect "ABAS-E2204"
    (replace "PARAMETER Beneficiary AS PaymentKeyHash"
       "PARAMETER Foreign AS PaymentKeyHash");
  expect "ABAS-E2101"
    (replace "REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)\nREQUIRE VALIDITY"
       "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)\nREQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)");
  let max9 =
    replace "TYPE Signers AS LIST OF PaymentKeyHash MAX 8"
      "TYPE Signers AS LIST OF PaymentKeyHash MAX 9"
  in
  (match F.compile_source ~filename ~source:max9 ~beneficiary
           ~deadline:(Z.of_int 100) with
   | Error error ->
       assert_failure
         ("MAX 9 must not be a compiler law of 8: " ^ F.error_to_string error)
   | Ok compiled ->
       assert_equal 9 (F.artifact_evidence compiled).max_signatories)

let test_checked_intrinsic_format_round_trip _ =
  let parsed =
    match A.Syntax_parser.parse ~filename source with
    | Ok value -> value
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  let formatted = A.Syntax_format.format parsed in
  assert_bool "formatter retains signer intrinsic"
    (contains formatted "SIGNER_PRESENT(TxSigners, Beneficiary)");
  assert_bool "formatter retains validity intrinsic"
    (contains formatted
       "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)");
  let reparsed =
    match A.Syntax_parser.parse ~filename:"formatted-fc01.abas" formatted with
    | Ok value -> value
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  assert_equal formatted (A.Syntax_format.format reparsed);
  match A.Basic_check.check ~skip_single_validator_rule:true reparsed with
  | Ok _ -> ()
  | Error error -> assert_failure (A.Syntax.error_to_string error)

let test_checked_intrinsic_diagnostics _ =
  let replace needle replacement =
    Str.global_replace (Str.regexp_string needle) replacement source
  in
  let expect ~code ~line ~column altered =
    match A.Basic_check.check_source ~filename altered with
    | Ok _ -> assert_failure ("expected checked error " ^ code)
    | Error error ->
        assert_equal ~printer:(fun value -> value) code error.A.Syntax.code;
        assert_equal filename error.span.start.filename;
        assert_equal ~printer:string_of_int line error.span.start.line;
        assert_equal ~printer:string_of_int column error.span.start.column
  in
  let mixed_case =
    replace "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
      "vAlIdItY_sTaRtS_aT_oR_aFtEr(TxValidityLower, Deadline)"
  in
  (match A.Basic_check.check_source ~skip_single_validator_rule:true ~filename mixed_case with
   | Ok _ -> ()
   | Error error -> assert_failure (A.Syntax.error_to_string error));
  expect ~code:A.Basic_check.validity_starts_at_or_after_arity ~line:10
    ~column:9
    (replace "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
       "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower)");
  expect ~code:A.Basic_check.validity_starts_at_or_after_lower_type ~line:10
    ~column:37
    (replace "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
       "VALIDITY_STARTS_AT_OR_AFTER(Beneficiary, Deadline)");
  expect ~code:A.Basic_check.validity_starts_at_or_after_deadline_type ~line:10
    ~column:54
    (replace "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
       "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Beneficiary)");
  expect ~code:A.Basic_check.validity_starts_at_or_after_function_collision
    ~line:4 ~column:10
    (replace "VALIDATOR Claim SPENDING"
       "FUNCTION validity_starts_at_or_after() AS Boolean\n\
        RETURN TRUE\nEND FUNCTION\nVALIDATOR Claim SPENDING")

let span_tuple (span : A.Syntax.span) =
  (span.start.line, span.start.column, span.stop.line, span.stop.column)

let test_artifacts_and_evidence _ =
  let first = compile () in
  let second = compile () in
  let one = F.artifact_evidence first in
  let two = F.artifact_evidence second in
  assert_equal one.fingerprint two.fingerprint;
  assert_equal one.policy_identity two.policy_identity;
  assert_equal one.cps_text two.cps_text;
  assert_equal one.uplc_text two.uplc_text;
  assert_equal one.compact_uplc_text two.compact_uplc_text;
  assert_equal one.source_map two.source_map;
  assert_equal one.generated_names two.generated_names;
  assert_equal one.generated_locations two.generated_locations;
  assert_equal one.F.generated_use_names two.F.generated_use_names;
  assert_equal one.F.generated_use_locations two.F.generated_use_locations;
  assert_equal one.semantic_sites two.semantic_sites;
  assert_equal one.sizes two.sizes;
  assert_equal "Claim" one.validator_name;
  assert_equal "Spending" one.purpose;
  assert_equal "Residual" one.residual_mode;
  assert_equal ["ctx"] one.runtime_parameters;
  assert_equal ["Beneficiary"; "Deadline"] one.configured_parameters;
  assert_equal "Signers" one.list_type_name;
  assert_equal 8 one.max_signatories;
  assert_equal
    ["fc01-decoder"; "fc01-signer"; "fc01-validity"; "fc01-accept"]
    (List.map (fun site -> site.F.name) one.semantic_sites);
  assert_equal [(1, 1, 13, 13); (9, 1, 9, 47); (10, 1, 10, 63); (11, 1, 11, 7)]
    (List.map (fun site -> span_tuple site.F.span) one.semantic_sites);
  List.iter
    (fun site -> assert_equal filename site.F.span.start.filename)
    one.semantic_sites;
  assert_bool "source map is present" (Option.is_some one.source_map);
  let map = Option.get one.source_map in
  let decoded =
    match Cabol_backend.Source_map_v3_reader.decode
            ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty map with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_backend.Source_map_v3_reader.error_to_string error)
  in
  assert_bool "source map has named mappings" (decoded.named_mappings <> []);
  assert_bool "generated names are nonempty" (one.generated_names <> []);
  assert_equal (List.length one.generated_names)
    (List.length (List.sort_uniq String.compare one.generated_names));
  assert_equal one.generated_names
    (List.map (fun site -> site.F.name) one.generated_locations);
  let expected_validity_names =
    List.map
      (fun role ->
        generated_name ~scope:"adabasic-a4h-fc01" ~site:"fc01-validity" ~role)
      [ "validity_range_tag_k"; "validity_range_tag";
        "validity_range_tag_equals_k"; "validity_range_tag_equals" ]
  in
  let expected_emitted_validity_names =
    [ List.nth expected_validity_names 1; List.nth expected_validity_names 3 ]
  in
  assert_equal expected_emitted_validity_names
    (List.filter (fun name -> List.mem name expected_emitted_validity_names)
       one.generated_names);
  let validity_site =
    match List.find_opt (fun site -> site.F.name = "fc01-validity") one.semantic_sites with
    | Some site -> site
    | None -> assert_failure "missing fc01 validity semantic site"
  in
  let validity_locations =
    List.filter
      (fun site -> List.mem site.F.name expected_validity_names)
      one.generated_locations
  in
  assert_equal expected_emitted_validity_names
    (List.map (fun site -> site.F.name) validity_locations);
  List.iter
    (fun site -> assert_equal validity_site.F.span site.F.span)
    validity_locations;
  let raw_validity_names =
    List.filter
      (fun name -> List.mem name expected_validity_names)
      one.F.generated_use_names
  in
  assert_equal expected_validity_names raw_validity_names;
  let raw_validity_locations =
    List.filter
      (fun site -> List.mem site.F.name expected_validity_names)
      one.F.generated_use_locations
  in
  assert_equal expected_validity_names
    (List.map (fun site -> site.F.name) raw_validity_locations);
  List.iter
    (fun site -> assert_equal validity_site.F.span site.F.span)
    raw_validity_locations;
  List.iter
    (fun site -> assert_equal filename site.F.span.start.filename)
    one.generated_locations;
  let candidate_locs =
    List.map
      (fun site ->
        (site.F.name,
         { Cabol_common.Ast.filename = site.F.span.start.filename;
           line_start = site.F.span.start.line; line_end = site.F.span.stop.line;
           col_start = site.F.span.start.column; col_end = site.F.span.stop.column }))
      one.generated_locations
  in
  let projected_names, projected_locations =
    A.Basic_source_map_evidence.project ~source_map:one.source_map
      ~use_site_names:one.generated_names ~loc_map:candidate_locs
  in
  assert_equal one.generated_names projected_names;
  assert_equal candidate_locs projected_locations;
  assert_bool "decoder is structurally live"
    (contains one.cps_text "unConstrData");
  assert_bool "signer walk is structurally live"
    (contains one.cps_text "unListData");
  assert_bool "validity decode is structurally live"
    (contains one.cps_text "unIData");
  List.iter
    (fun marker ->
      assert_bool ("forbidden fixture/host marker " ^ marker)
        (not (contains one.cps_text marker || contains one.uplc_text marker
              || contains map marker)))
    ["Fixture_residual"; "Residual_sc_surface"; "host-fold"; "a4c_"];
  match F.output_artifacts ~emit_flat:true first, F.output_artifacts ~emit_flat:true second with
  | Ok first_output, Ok second_output ->
      assert_equal first_output.flat second_output.flat;
      assert_equal first_output.double_cbor_hex second_output.double_cbor_hex
  | Error message, _ | _, Error message -> assert_failure message

let test_policy_identity _ =
  let first = F.artifact_evidence (compile ~deadline:(Z.of_int 100) ()) in
  let second =
    F.artifact_evidence
      (match F.compile_source ~filename ~source ~beneficiary:alternate
               ~deadline:(Z.of_int 101) with
       | Ok value -> value
       | Error error -> assert_failure (F.error_to_string error))
  in
  assert_bool "policy identity includes configured policy"
    (first.policy_identity <> second.policy_identity);
  assert_bool "build fingerprint includes configured policy"
    (first.fingerprint <> second.fingerprint);
  let expect_policy_error policy_beneficiary deadline =
    match F.compile_source ~filename ~source ~beneficiary:policy_beneficiary ~deadline with
    | Ok _ -> assert_failure "invalid FC01 policy unexpectedly compiled"
    | Error error -> assert_equal F.parameter_error error.code
  in
  expect_policy_error Bytes.empty (Z.of_int 100);
  expect_policy_error beneficiary (Z.of_int (-1));
  expect_policy_error beneficiary (Z.shift_left (Z.of_int 1) 100)

let test_measurement_same_artifact _ =
  let compiled = compile () in
  let evidence = F.artifact_evidence compiled in
  let independently_compiled = F.artifact_evidence (compile ()) in
  assert_equal evidence.fingerprint independently_compiled.fingerprint;
  assert_equal evidence.uplc_text independently_compiled.uplc_text;
  assert_equal evidence.compact_uplc_text independently_compiled.compact_uplc_text;
  assert_equal evidence.source_map independently_compiled.source_map;
  let accepting = context () in
  let rejecting = context ~signers:[] () in
  assert_bool "accepting context remains successful"
    (accepted compiled accepting);
  assert_bool "rejecting context remains a reference failure"
    (rejected compiled rejecting);
  let measure data =
    match F.measure_data compiled data with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  let accepting_measurements = [measure accepting; measure accepting; measure accepting] in
  List.iter
    (fun (accepting_measurement : F.measurement) ->
      assert_equal evidence.fingerprint accepting_measurement.evidence.fingerprint;
      assert_equal evidence.uplc_text accepting_measurement.evidence.uplc_text;
      assert_equal evidence.compact_uplc_text
        accepting_measurement.evidence.compact_uplc_text;
      assert_equal evidence.source_map accepting_measurement.evidence.source_map;
      match accepting_measurement.runtime_verdict with
      | F.Unit_success -> ()
      | F.Real_failure message -> assert_failure message
      | F.Unsupported message -> assert_failure message)
    accepting_measurements;
  let availability = function
    | F.Available value -> string_of_int value
    | F.Unavailable reason -> "unavailable:" ^ reason
  in
  let cost = function
    | F.Measured { cpu; memory } ->
        (* S-01's exact validity-arity guard adds work to the retained
           accepting artifact; these are the stable three-run PluC baselines. *)
        (* S-02 gate (2026-08-18): this route decodes a ScriptContext, so it
           now checks the script purpose. Measured before -> after:
           CPU 12,336,888 -> 14,972,609, memory 48,228 -> 57,783. The deltas
           (~2.6M CPU, ~9.5k memory) match the gate's cost on every other
           route, because the gate is a fixed prefix. *)
        (* Unbounded signer walk (no teaching remaining-counter of 8) is
           cheaper than the old unrolled ceiling. Keep the three-run
           equality below as the stability check. *)
        assert_bool "FC01 measured CPU is positive" (cpu > 0);
        assert_bool "FC01 measured memory is positive" (memory > 0);
        (* EQ re-pin: the spending boundary checks the spent output
           reference (Basic_spent_ref); the ceilings are the new measured
           values (CPU ceiling 20,000,000 -> 26,009,231, memory ceiling 100,000
           -> 100,315).
           Strict Bool closure: CPU 26,009,231 -> 27,813,801, memory
           100,315 -> 107,716. The ceilings are the new measured values. *)
        (* Lane 48r2 (null-proven purpose gate): the gate prefix grows,
           so measured CPU 27,813,801 -> 29,327,060 and memory 107,716
           -> 113,548. Verdicts unchanged (same-test live and malformed
           matrices still pass).
           Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload
           in the shared spending purpose gate): measured CPU 29,327,060 ->
           30,954,390 and memory 113,548 -> 120,747. Ceilings track the new
           measured values exactly (zero margin, as before).
           Lane 99 (D2 decided kind/null checks at -O1): measured CPU
           30,954,390 -> 34,990,014 and memory 120,747 -> 138,211.
           Ceilings track the new measured values exactly (zero margin,
           as before). Verdicts unchanged.
           Lane 99 r11 (D2 residue kind/null checks at -O1: range/outputs
           kind gates, validate_exact_list_with_field null proofs,
           redeemer kind gates): measured CPU 34,990,014 -> 43,027,596
           and memory 138,211 -> 170,171. Ceilings track the new measured
           values exactly (zero margin, as before). Verdicts unchanged
           (accept/reject matrices in this file still pass).
           Lane 99 r12 (deeper-field D2 residue at -O1: range arity/kind
           gates, output-element kind gate, signatory-element kind gate
           on the FC01 claim legs): measured CPU 43,027,596 ->
           44,264,444 and memory 170,171 -> 175,837. Ceilings track
           the new measured values exactly (zero margin, as before).
           Verdicts unchanged (accept/reject matrices in this file still
           pass).
           Lane 99 r13 (review r12 N1 inner walks at -O1: lower-bound
           fields/extended-bound kind, finite kind, closure tail on the
           FC01 claim validity leg): measured CPU 44,264,444 ->
           46,282,256 and memory 175,837 -> 184,569. Ceilings track
           the new measured values exactly (zero margin, as before).
           Verdicts unchanged (accept/reject matrices in this file still
           pass). *)
        assert_bool (Printf.sprintf "FC01 CPU hard ceiling (%d)" cpu) (cpu <= 46282256);
        assert_bool (Printf.sprintf "FC01 memory hard ceiling (%d)" memory) (memory <= 184569);
        Printf.sprintf "cpu=%d mem=%d" cpu memory
    | F.Cost_unavailable reason -> assert_failure reason
  in
  let measured_costs = List.map (fun (measurement : F.measurement) ->
    match measurement.execution_cost with
    | F.Measured { cpu; memory } ->
        ignore (cost measurement.execution_cost);
        cpu, memory
    | F.Cost_unavailable reason -> assert_failure reason)
    accepting_measurements in
  (match measured_costs with
   | first :: rest ->
       List.iter
         (fun measured -> assert_equal first measured)
         rest
   | [] -> assert_failure "missing accepting measurements");
  let accepting_measurement = List.hd accepting_measurements in
  Printf.printf
    "FC01 accepting fingerprint=%s pretty=%d compact=%s map=%s flat=%s double=%s runtime=Unit_success cost=%s\n%!"
    evidence.fingerprint accepting_measurement.sizes.pretty_uplc_bytes
    (availability accepting_measurement.sizes.compact_uplc_bytes)
    (availability accepting_measurement.sizes.source_map_bytes)
    (availability accepting_measurement.sizes.flat_uplc_bytes)
    (availability accepting_measurement.sizes.double_cbor_bytes)
    (cost accepting_measurement.execution_cost);
  let rejecting_measurement = measure rejecting in
  (match rejecting_measurement.runtime_verdict with
   | F.Real_failure _ -> ()
   | F.Unit_success -> assert_failure "rejecting FC01 context unexpectedly accepted"
   | F.Unsupported message -> assert_failure message);
  assert_equal
    (F.Cost_unavailable "accepting cost only; runtime was Failure")
    rejecting_measurement.execution_cost

(* 2026-08-22 adversarial review item 4: FC01 source values must FLOW into
   the compiled policy. A source may state its specialization with a 56-hex
   keyhash literal at the Beneficiary operand and a posix-ms integer literal
   at the Deadline operand; the CLI flags must then state the SAME values
   (they flow into the artifact bytes), and any mismatch is a loud located
   refusal — never a silently-ignored source value. *)

let ben_hex = String.make 56 '1'
let ben_bytes = Bytes.init 28 (fun _ -> Char.chr 0x11)
let other_hex = String.make 56 '2'
let other_bytes = Bytes.init 28 (fun _ -> Char.chr 0x22)
let ben_hex_bs = String.concat "" (List.init 56 (fun _ -> "1"))

let stated_source =
  {|CONTRACT Fc01Vesting
TARGET Cardano.PlutusV3
TYPE Signers AS LIST OF PaymentKeyHash MAX 8
VALIDATOR Claim SPENDING
PARAMETER TxSigners AS Signers
PARAMETER Beneficiary AS PaymentKeyHash
PARAMETER TxValidityLower AS PosixTime
PARAMETER Deadline AS PosixTime
REQUIRE SIGNER_PRESENT(TxSigners, PaymentKeyHash("|} ^ ben_hex_bs ^ {|"))
REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, 1000)
ACCEPT
END VALIDATOR
END CONTRACT|}

let expect_specialization_error label source beneficiary deadline =
  match F.compile_source ~filename ~source ~beneficiary ~deadline with
  | Ok _ -> assert_failure (label ^ ": mismatched specialization compiled")
  | Error error ->
      assert_equal ~printer:(fun value -> value) F.specialize_error
        error.A.Syntax.code

let test_source_specialization_flows _ =
  ignore ben_hex;
  (* Matching CLI specialization compiles, and the source-stated values are
     in the artifact bytes: the deadline as an integer constant, the
     beneficiary as its decoded 28-byte bytestring. *)
  let compiled =
    match
      F.compile_source ~filename ~source:stated_source
        ~beneficiary:ben_bytes ~deadline:(Z.of_int 1000)
    with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  let uplc = (F.artifact_evidence compiled).uplc_text in
  assert_bool "stated deadline flows into the artifact"
    (contains uplc "(con integer 1000)");
  assert_bool "stated beneficiary flows into the artifact"
    (contains uplc ("bytestring #" ^ ben_hex_bs));
  (* The stated policy is live: accepts the matching context, rejects an
     unsigning one. *)
  assert_bool "stated policy accepts matching context"
    (accepted compiled (context ~signers:[ Bytes.to_string ben_bytes ]
                          ~validity_lower:1000 ()));
  assert_bool "stated policy rejects unsigned context"
    (rejected compiled (context ~signers:[ "nobody" ] ~validity_lower:1000 ()))

let test_source_specialization_mismatch_refuses _ =
  (* deadline mismatch: source states 1000, CLI passes 2000 *)
  expect_specialization_error "deadline mismatch" stated_source ben_bytes
    (Z.of_int 2000);
  (* beneficiary mismatch: source states 0x11..1, CLI passes 0x22..2 *)
  expect_specialization_error "beneficiary mismatch" stated_source other_bytes
    (Z.of_int 1000);
  ignore other_hex;
  (* A malformed keyhash literal (not 56 hex) is a typed located refusal,
     not a silently-dropped value. *)
  let bad_hash_source =
    String.concat "\n"
      [ "CONTRACT Fc01Vesting"; "TARGET Cardano.PlutusV3";
        "TYPE Signers AS LIST OF PaymentKeyHash MAX 8";
        "VALIDATOR Claim SPENDING"; "PARAMETER TxSigners AS Signers";
        "PARAMETER Beneficiary AS PaymentKeyHash";
        "PARAMETER TxValidityLower AS PosixTime";
        "PARAMETER Deadline AS PosixTime";
        "REQUIRE SIGNER_PRESENT(TxSigners, PaymentKeyHash(\"notahexkeyhash\"))";
        "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)";
        "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  (match
     F.compile_source ~filename ~source:bad_hash_source
       ~beneficiary:ben_bytes ~deadline:(Z.of_int 1000)
   with
   | Ok _ -> assert_failure "malformed keyhash literal compiled"
   | Error error ->
       assert_bool "malformed keyhash literal is a located type refusal"
         (contains (F.error_to_string error) "hexadecimal"))

(* 2026-08-22 adversarial review item 5: a reordered FC01 body refuses with
   a diagnostic that names the canonical statement order. *)
let test_reordered_body_names_boundary _ =
  let reordered =
    Str.global_replace
      (Str.regexp_string
         "REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)\nREQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)")
      "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)\nREQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)"
      source
  in
  (match
     F.compile_source ~filename ~source:reordered ~beneficiary
       ~deadline:(Z.of_int 100)
   with
   | Ok _ -> assert_failure "reordered FC01 body unexpectedly compiled"
   | Error error ->
       assert_equal ~msg:"reordered body code" F.malformed_core
         error.A.Syntax.code;
       let text = F.error_to_string error in
       assert_bool "names the canonical first REQUIRE"
         (contains text "first REQUIRE must be SIGNER_PRESENT(TxSigners,");
       assert_bool "says reordering is unsupported"
         (contains text "reordering is not supported by this route"))

let suite =
  "a4h-fc01-live" >::: [
    "source-specialization-flows" >:: test_source_specialization_flows;
    "source-specialization-mismatch-refuses"
    >:: test_source_specialization_mismatch_refuses;
    "reordered-body-names-boundary" >:: test_reordered_body_names_boundary;
    "live-matrix" >:: test_live_matrix;
    "checked-boundary" >:: test_checked_boundary;
    "checked-intrinsic-format-round-trip"
    >:: test_checked_intrinsic_format_round_trip;
    "checked-intrinsic-diagnostics" >:: test_checked_intrinsic_diagnostics;
    "artifacts-and-evidence" >:: test_artifacts_and_evidence;
    "policy-identity" >:: test_policy_identity;
    "measurement-same-artifact" >:: test_measurement_same_artifact;
  ]

let () = run_test_tt_main suite
