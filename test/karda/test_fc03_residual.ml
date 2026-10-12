open OUnit2
open Cabol_karda

module F = Fc03_residual
module S = Karda.Syntax
module T = Karda.Typed
module I = Array_ir
module R = Reference
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts

let contains ~needle haystack =
  let n = String.length needle in
  let rec loop index =
    index + n <= String.length haystack
    && (String.sub haystack index n = needle || loop (index + 1))
  in
  loop 0

let assert_structural_source_map ~generated_text ~path map =
  match
    Cabol_backend.Source_map_v3.validate_generated_text
      ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty
      ~generated_text map
  with
  | Error error ->
      assert_failure
        ("invalid Source Map v3: "
         ^ Cabol_backend.Source_map_v3.error_to_string error)
  | Ok decoded ->
      assert_bool "source map has decoded segments"
        (decoded.stats.segment_count > 0);
      assert_bool "source map has named coordinates"
        (decoded.named_mappings <> []);
      assert_bool "every decoded source is the exact Karda input"
        (List.for_all
           (fun mapping ->
             String.equal mapping.Cabol_backend.Source_map_v3.source path)
           decoded.named_mappings);
      (match decoded.named_mappings with
       | first :: _ ->
           assert_equal ~msg:"first original line is zero-based 1:1" 0
             first.Cabol_backend.Source_map_v3.original_line;
           assert_equal ~msg:"first original column is zero-based 1:1" 0
             first.Cabol_backend.Source_map_v3.original_column
       | [] -> assert_failure "source map has no named mapping");
      List.iter
        (fun mapping ->
          assert_bool "decoded original line is nonnegative"
            (mapping.Cabol_backend.Source_map_v3.original_line >= 0);
          assert_bool "decoded original column is nonnegative"
            (mapping.Cabol_backend.Source_map_v3.original_column >= 0))
        decoded.named_mappings

let source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let zero_source =
  String.concat "\n"
    [ "authorized: [\"alice\"; \"bob\"]";
      "signed: authorized in tx`signatories";
      "votes: int' signed";
      "count: +/ votes";
      "enough: count >= 0";
      "require[\"zero threshold\"] enough" ]

let assert_error expected = function
  | Ok _ -> assert_failure ("expected " ^ expected)
  | Error error -> assert_equal expected error.T.code

let canonical_plan () =
  match F.lower_source ~guard_id:"fc03-signers" ~maximum:(Z.of_int 3) source with
  | Ok extracted -> F.plan extracted
  | Error error -> assert_failure (T.string_of_error error)

let rebuild node operation =
  I.For_testing.make_operation node (I.typ operation) (I.span operation)

let rec map_operation f operation =
  let node =
    match I.node operation with
    | I.Constant _ | I.Projection _ | I.Reference _ -> I.node operation
    | I.Let (name, body) -> I.Let (name, map_operation f body)
    | I.Membership_each (left, right) ->
        I.Membership_each (map_operation f left, map_operation f right)
    | I.Credential_each value -> I.Credential_each (map_operation f value)
    | I.Lovelace_of value -> I.Lovelace_of (map_operation f value)
    | I.Equality_each (left, right) ->
        I.Equality_each (map_operation f left, map_operation f right)
    | I.Equality (left, right) ->
        I.Equality (map_operation f left, map_operation f right)
    | I.Mask_where (source, mask) ->
        I.Mask_where (map_operation f source, map_operation f mask)
    | I.Bool_to_int_each value -> I.Bool_to_int_each (map_operation f value)
    | I.Sum value -> I.Sum (map_operation f value)
    | I.Greater_equal (left, right) ->
        I.Greater_equal (map_operation f left, map_operation f right)
    | I.Boolean_and (left, right) ->
        I.Boolean_and (map_operation f left, map_operation f right)
    | I.Boolean_or (left, right) ->
        I.Boolean_or (map_operation f left, map_operation f right)
    | I.Greater_than (left, right) ->
        I.Greater_than (map_operation f left, map_operation f right)
    | I.Arith (op, left, right) ->
        I.Arith (op, map_operation f left, map_operation f right)
    | I.Value_view _ -> I.node operation
    | I.Param _ -> I.node operation
    | I.Require (message, predicate) ->
        I.Require (message, map_operation f predicate)
  in
  f (rebuild node operation)

let with_operations plan operations =
  I.For_testing.make_plan ~root:(I.root plan) ~operations
    ~checked:(I.checked_program plan)

let shifted_span span =
  { S.start_pos = { span.S.start_pos with line = span.S.start_pos.line + 1 };
    end_pos = { span.S.end_pos with line = span.S.end_pos.line + 1 } }

let map_first_reference name replacement operation =
  let changed = ref false in
  map_operation
    (fun operation ->
      if not !changed then
        match I.node operation with
        | I.Reference actual when actual = name ->
            changed := true;
            rebuild (I.Reference replacement) operation
        | _ -> operation
      else operation)
    operation

let map_first_constant replacement operation =
  let changed = ref false in
  map_operation
    (fun operation ->
      if not !changed then
        match I.node operation with
        | I.Constant _checked ->
            changed := true;
            rebuild (I.Constant replacement) operation
        | _ -> operation
      else operation)
    operation

let compile source signers =
  F.compile_source ~path:"examples/karda/fc03.karda"
    ~guard_id:"fc03-signers" ~maximum:(Z.of_int 3) ~signers source

let assert_decision source signers expected =
  match compile source signers with
  | Error error -> assert_failure (T.string_of_error error)
  | Ok outcome ->
      (match outcome.Cabol_backend.Compile.artifacts with
       | None ->
           assert_failure
             (String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string
                   outcome.diagnostics))
       | Some artifacts ->
           let result = Eval.evaluate_validator artifacts in
           assert_equal expected (Eval.is_unit_success result))

let test_source_pipeline _ =
  match F.lower_source ~guard_id:"fc03-signers"
          ~maximum:(Z.of_int 3) source with
  | Error error -> assert_failure (T.string_of_error error)
  | Ok extracted ->
      assert_equal [ "alice"; "bob"; "carol" ] (F.authorized extracted);
      assert_equal Z.(of_int 2) (F.threshold extracted);
      assert_equal "at least two authorized signers"
        (F.require_message extracted);
      assert_equal
        { S.start_pos = { line = 1; column = 1 };
          end_pos = { line = 6; column = 50 } }
        (F.source_span extracted)

let test_residual_differential _ =
  List.iter
    (fun (signers, expected) -> assert_decision source signers expected)
    [ ([ "alice"; "bob" ], true);
      ([ "alice" ], false);
      ([ "alice"; "bob"; "carol" ], true);
      ([ "alice"; "bob"; "unknown" ], true);
      ([ "unknown" ], false);
      ([], false) ]

let reference_environment signers =
  let payload =
    List.map
      (fun signer ->
        R.Payment_key_hash
          (Cabol_kernel.Types.Pub_key_hash.of_string signer))
      signers
  in
  match R.bounded_array ~element:T.Payment_key_hash ~axis:T.Signer
          ~bound:(T.Dynamic { guard_id = "fc03-signers";
                              source = "tx.signatories length";
                              maximum = Z.of_int 3 }) payload with
  | Error error -> assert_failure (R.string_of_error error)
  | Ok array ->
      (match R.of_bindings [ ([ "tx"; "signatories" ], array) ] with
       | Ok environment -> environment
       | Error error -> assert_failure (R.string_of_error error))

let test_array_ir_differential _ =
  match F.lower_source ~guard_id:"fc03-signers"
          ~maximum:(Z.of_int 3) source with
  | Error error -> assert_failure (T.string_of_error error)
  | Ok extracted ->
      List.iter
        (fun (signers, expected) ->
          let reference =
            I.evaluate (reference_environment signers) (F.plan extracted)
          in
          match reference with
          | Error error -> assert_failure (R.string_of_error error)
          | Ok result ->
             let outcome =
               match compile source signers with
               | Error error -> assert_failure (T.string_of_error error)
               | Ok outcome -> outcome
             in
             let artifacts =
               match outcome.artifacts with
               | None -> assert_failure "differential compile failed"
               | Some artifacts -> artifacts
             in
             assert_equal expected
               (Eval.is_unit_success (Eval.evaluate_validator artifacts));
             (match result.R.decision with
              | R.Accepted -> assert_bool "reference accepts" expected
              | R.Rejected _ -> assert_bool "reference rejects" (not expected)))
        [ ([ "alice"; "bob" ], true);
          ([ "alice" ], false);
          ([ "alice"; "bob"; "carol" ], true);
          ([ "alice"; "bob"; "unknown" ], true);
          ([ "unknown" ], false);
          ([], false) ]

let test_zero_threshold _ =
  match F.compile_source ~path:"examples/karda/fc03-zero.karda"
          ~guard_id:"fc03-signers" ~maximum:(Z.of_int 3)
          ~signers:[] zero_source with
  | Error error -> assert_failure (T.string_of_error error)
  | Ok outcome ->
      (match outcome.artifacts with
       | None -> assert_failure "zero threshold did not compile"
       | Some artifacts ->
           assert_bool "zero threshold accepts empty fixture"
             (Eval.is_unit_success (Eval.evaluate_validator artifacts));
           assert_bool "list walk evidence"
             (String.length artifacts.uplc_text > 0);
           assert_bool "source map emitted"
             (Option.is_some artifacts.source_map_v3))

let test_residual_source_metadata _ =
  match compile source [ "alice"; "bob" ] with
  | Error error -> assert_failure (T.string_of_error error)
  | Ok outcome ->
      (match outcome.artifacts with
       | None -> assert_failure "metadata fixture did not compile"
       | Some artifacts ->
           assert_bool "list builtins present"
             (List.for_all
                (fun builtin ->
                  contains ~needle:builtin artifacts.uplc_text)
                [ "headList"; "tailList"; "unIData";
                  "addInteger"; "lessThanEqualsInteger" ]);
           assert_bool "honest whole-program source map"
             (match artifacts.source_map_v3 with
              | Some map ->
                  assert_structural_source_map
                    ~generated_text:artifacts.uplc_text
                    ~path:"examples/karda/fc03.karda" map;
                  contains ~needle:"\"file\": \"examples/karda/fc03.karda.uplc\"" map
                  && contains ~needle:"\"sources\": [\"examples/karda/fc03.karda\"]" map
                  (* Existing backend names its coarse root [PROGRAM] and also
                     reports generated internals. Coordinate correctness is
                     asserted through the decoded structural view above. *)
                  && contains ~needle:"\"names\": [\"PROGRAM\"" map
                  && not (contains ~needle:"authorized" map)
                  && not (contains ~needle:"signed" map)
              | None -> false);
           assert_equal (Some Arts.Fixture_residual) artifacts.residual_mode)

let test_custom_config_preserves_honesty_metadata _ =
  let config = Cabol_backend.Backend_config.default () in
  match F.compile_source ~config ~path:"examples/karda/fc03.karda"
          ~guard_id:"fc03-signers" ~maximum:(Z.of_int 3)
          ~signers:[ "alice"; "bob" ] source with
  | Error error -> assert_failure (T.string_of_error error)
  | Ok { artifacts = None; diagnostics } ->
      assert_failure
        (String.concat "; "
           (List.map Cabol_backend.Diagnostic.to_string diagnostics))
  | Ok { artifacts = Some artifacts; _ } ->
      assert_equal (Some Arts.Fixture_residual) artifacts.residual_mode;
      assert_bool "source map cannot be disabled on the FC03 bridge"
        (Option.is_some artifacts.source_map_v3)

let test_adversarial_plans_rejected _ =
  let plan = canonical_plan () in
  let operations = I.operations plan in
  let authorized, signed, votes, count, enough, require =
    match operations with
    | [ authorized; signed; votes; count; enough; require ] ->
        authorized, signed, votes, count, enough, require
    | _ -> assert_failure "canonical plan operation count"
  in
  let reject label candidate =
    match F.extract candidate with
    | Ok _ -> assert_failure (label ^ " accepted")
    | Error error -> assert_equal "KARD-E2213" error.T.code
  in
  let wrong_type =
    I.For_testing.make_operation (I.node authorized)
      (T.Scalar T.Integer) (I.span authorized)
  in
  let wrong_nested_type =
    with_operations plan
      [ authorized;
        map_operation
          (fun operation ->
           match I.node operation with
           | I.Reference "authorized" ->
               I.For_testing.make_operation (I.node operation)
                 (T.Scalar T.Integer) (I.span operation)
           | _ -> operation)
          signed;
        votes; count; enough; require ]
  in
  let wrong_nested_span =
    with_operations plan
      [ authorized;
        map_operation
          (fun operation ->
           if match I.node operation with I.Reference "authorized" -> true | _ -> false
           then I.For_testing.make_operation (I.node operation) (I.typ operation)
                  (shifted_span (I.span operation))
           else operation)
          signed;
        votes; count; enough; require ]
  in
  let wrong_constant =
    let checked =
      { T.source = authorized |> I.node |> (function
          | I.Let (_, body) -> (match I.node body with I.Constant value -> value.source
                               | _ -> assert_failure "authorized constant")
          | _ -> assert_failure "authorized let");
        typ = T.Scalar T.Integer; form = T.Checked_integer_literal Z.zero }
    in
    with_operations plan
      [ map_first_constant checked authorized; signed; votes; count; enough; require ]
  in
  let wrong_threshold =
    let body =
      match I.node enough with
      | I.Let (_, body) -> body
      | _ -> assert_failure "enough let"
    in
    let threshold =
      match I.node body with
      | I.Greater_equal (_, right) ->
          (match I.node right with
           | I.Constant checked ->
              { checked with form = T.Checked_integer_literal (Z.of_int 9) }
           | _ -> assert_failure "threshold constant")
      | _ -> assert_failure "enough comparison"
    in
    with_operations plan
      [ authorized; signed; votes;
        count;
        map_operation
          (fun operation ->
           match I.node operation with
           | I.Constant _ -> rebuild (I.Constant threshold) operation
           | _ -> operation)
          enough;
        require ]
  in
  reject "reordered" (with_operations plan [ signed; authorized; votes; count; enough; require ]);
  reject "missing" (with_operations plan [ authorized; signed; votes; count; enough ]);
  reject "duplicate"
    (with_operations plan [ authorized; signed; votes; count; enough; enough; require ]);
  reject "extra"
    (with_operations plan
       [ authorized; signed; votes; count; enough; require; authorized ]);
  reject "miswired reference"
    (with_operations plan
       [ authorized; map_first_reference "authorized" "wrong" signed;
         votes; count; enough; require ]);
  reject "wrong nested operation type" wrong_nested_type;
  reject "wrong top-level let type"
    (with_operations plan [ wrong_type; signed; votes; count; enough; require ]);
  reject "wrong nested span" wrong_nested_span;
  reject "wrong top-level span"
    (with_operations plan
       [ I.For_testing.make_operation (I.node authorized) (I.typ authorized)
           (shifted_span (I.span authorized));
         signed; votes; count; enough; require ]);
  reject "malformed constant" wrong_constant;
  reject "malformed threshold" wrong_threshold;
  reject "root mismatch"
    (I.For_testing.make_plan ~root:authorized ~operations
       ~checked:(I.checked_program plan))

let test_source_validation_and_bounds _ =
  let assert_lower_error expected text =
    match F.lower_source ~guard_id:"fc03-signers" ~maximum:(Z.of_int 3) text with
    | Ok _ -> assert_failure ("expected " ^ expected)
    | Error error -> assert_equal expected error.T.code
  in
  assert_lower_error "KARD-E2212"
    (String.concat "\n"
       [ "authorized: [\"alice\"; \"bob\"]";
         "signed: authorized in tx`signatories"; "votes: int' signed";
         "count: +/ votes"; "enough: count >= -1"; "require[\"x\"] enough" ]);
  assert_lower_error "KARD-E2212"
    (String.concat "\n"
       [ "authorized: [\"alice\"; \"bob\"]";
         "signed: authorized in tx`signatories"; "votes: int' signed";
         "count: +/ votes"; "enough: count >= 3"; "require[\"x\"] enough" ]);
  let many =
    String.concat "\n"
      [ "authorized: [\"a\"; \"b\"; \"c\"; \"d\"; \"e\"; \"f\"; \"g\"; \"h\"; \"i\"]";
        "signed: authorized in tx`signatories"; "votes: int' signed";
        "count: +/ votes"; "enough: count >= 0"; "require[\"x\"] enough" ]
  in
  assert_error "KARD-E2214"
    (F.compile_source ~path:"examples/karda/fc03-many.karda"
       ~guard_id:"fc03-signers" ~maximum:(Z.of_int 9) ~signers:[] many);
  assert_error "KARD-E2214"
    (F.compile_source ~path:"examples/karda/fc03-huge.karda"
       ~guard_id:"fc03-signers"
       ~maximum:(Z.of_string "999999999999999999999999999999") ~signers:[] source);
  assert_lower_error "KARD-E2212"
    (String.concat "\n"
       [ "authorized: [\"alice\"]"; "signed: authorized in tx`signatories";
         "votes: int' signed"; "count: +/ votes";
         "enough: count >= 999999999999999999999999999999";
         "require[\"x\"] enough" ])

let test_runtime_guard _ =
  assert_error "KARD-E2114" (compile source [ "alice"; "alice" ]);
  assert_error "KARD-E2113"
    (F.compile_source ~path:"examples/karda/fc03.karda"
       ~guard_id:"fc03-signers" ~maximum:(Z.of_int 3)
       ~signers:[ "alice"; "bob"; "carol"; "unknown" ] source)

let test_runtime_guard_reference_boundary _ =
  (match reference_environment [ "alice"; "alice" ] with
   | environment ->
       (match I.evaluate environment (canonical_plan ()) with
        | Ok _ -> ()
        | Error error -> assert_failure (R.string_of_error error)));
  (match R.bounded_array ~element:T.Payment_key_hash ~axis:T.Signer
           ~bound:(T.Dynamic { guard_id = "fc03-signers";
                               source = "tx.signatories length"; maximum = Z.of_int 3 })
           (List.init 4 (fun index ->
              R.Payment_key_hash
                (Cabol_kernel.Types.Pub_key_hash.of_string (string_of_int index)))) with
   | Ok _ -> assert_failure "reference admitted over-bound signer data"
   | Error error -> assert_equal "KARD-E2113" error.code)

let test_strict_guard_extraction _ =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok program ->
      (match T.fc03_schema ~guard_id:"fc03-signers"
               ~source:"tx.signatories length" ~maximum:(Z.of_int 3) () with
       | Error error -> assert_failure (T.string_of_schema_error error)
       | Ok schema ->
           (match T.validate_plan_program ~schema program with
            | Error error -> assert_failure (T.string_of_error error)
            | Ok checked ->
                (match I.lower checked with
                 | Error error -> assert_failure (T.string_of_error error)
                 | Ok plan ->
                     assert_error "KARD-E2213"
                       (F.extract ~guard_id:"wrong-guard" plan);
                     assert_error "KARD-E2213"
                       (F.extract ~maximum:(Z.of_int 2) plan))))

let suite =
  "karda fc03 residual" >::: [
    "source pipeline" >:: test_source_pipeline;
    "residual differential" >:: test_residual_differential;
    "Array IR differential" >:: test_array_ir_differential;
    "zero threshold" >:: test_zero_threshold;
    "residual source metadata" >:: test_residual_source_metadata;
    "custom config honesty metadata" >::
      test_custom_config_preserves_honesty_metadata;
    "adversarial plans" >:: test_adversarial_plans_rejected;
    "source validation and bounds" >:: test_source_validation_and_bounds;
    "runtime guard" >:: test_runtime_guard;
    "runtime guard reference boundary" >:: test_runtime_guard_reference_boundary;
    "strict guard extraction" >:: test_strict_guard_extraction;
  ]

let () = run_test_tt_main suite
