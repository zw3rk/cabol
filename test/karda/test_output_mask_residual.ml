open OUnit2
open Cabol_karda

module M = Output_mask_residual
module S = Karda.Syntax
module T = Karda.Typed
module I = Array_ir
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Cps = Cabol_cps.Cps_ast

let source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected"

let path = "examples/karda/k3c-output-mask.karda"
let target = Cabol_kernel.Types.Pub_key_hash.of_string "target"
let other = Cabol_kernel.Types.Pub_key_hash.of_string "other"

let address payment = Cabol_kernel.Credential.make ~payment ()
let payment hash = Cabol_kernel.Credential.payment_pubkey hash
let script =
  Cabol_kernel.Credential.payment_script
    (Cabol_kernel.Types.Script_hash.of_string "script")

let output_z address lovelace =
  { M.address;
    value =
      Cabol_kernel.Value.of_lovelace
        (Cabol_kernel.Types.Lovelace.of_z lovelace) }

let output address lovelace = output_z address (Z.of_int lovelace)

let multiasset_output address lovelace =
  let ada =
    Cabol_kernel.Value.of_lovelace
      (Cabol_kernel.Types.Lovelace.of_z (Z.of_int lovelace))
  in
  let asset =
    { Cabol_kernel.Value.policy =
        Cabol_kernel.Types.Policy_id.of_string "policy";
      name = Cabol_kernel.Types.Token_name.of_string "token" }
  in
  { M.address;
    value =
      Cabol_kernel.Value.add ada
        (Cabol_kernel.Value.singleton asset
           (Cabol_kernel.Types.Token_amount.of_z Z.one)) }

let checked maximum =
  match
    M.lower_source ~guard_id:"k3c" ~source_guard:"fixture length"
      ~maximum:(Z.of_int maximum) source
  with
  | Ok value -> value
  | Error error -> assert_failure (M.string_of_error error)

let compile ?config ?(threshold = Z.of_int 6) ?(fixture = []) checked =
  match
    M.compile ?config ~path ~checked ~target ~threshold fixture
      ~reject_message:"insufficient payment"
  with
  | Error error -> assert_failure (M.string_of_error error)
  | Ok artifact ->
      (match artifact.outcome.artifacts with
       | Some artifacts -> artifact, artifacts
       | None -> assert_failure "fixture residual did not produce artifacts")

let contains ~needle haystack =
  let n = String.length needle in
  let rec loop i =
    if i + n > String.length haystack then false
    else String.sub haystack i n = needle || loop (i + 1)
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

let assert_error code = function
  | Ok _ -> assert_failure ("expected " ^ code)
  | Error error -> assert_equal code error.M.code

let binding_value name checked =
  List.find_map
    (function
      | T.Checked_binding binding
        when binding.source_binding.node.name.node = name ->
          Some binding.value
      | _ -> None)
    checked

let verify_output_mask_source_spans checked_plan
    ~credentials ~matches ~selected ~paid =
  let checked = M.checked_program checked_plan in
  let value name =
    match binding_value name checked with
    | Some value -> value
    | None -> assert_failure ("missing source expression " ^ name)
  in
  (match (value "credentials").T.form with
   | T.Checked_credential_each projection ->
       (match I.node credentials with
        | I.Let (_, body) ->
            (match I.node body with
             | I.Credential_each operation ->
                 assert_equal projection.T.source.span (I.span operation)
             | _ -> assert_failure "credential source span")
        | _ -> assert_failure "credential operation")
   | _ -> assert_failure "credential checked form");
  (match (value "matches").T.form with
   | T.Checked_equality_each (left, right) ->
       let operation =
         match I.node matches with
         | I.Let (_, body) -> body
         | _ -> assert_failure "matches operation"
       in
       (match I.node operation with
        | I.Equality_each (left_operation, right_operation) ->
            assert_equal left.T.source.span (I.span left_operation);
            assert_equal right.T.source.span (I.span right_operation)
        | _ -> assert_failure "matches source spans")
   | _ -> assert_failure "matches checked form");
  (match (value "selected").T.form with
   | T.Checked_mask_where (checked_source, checked_mask) ->
       let operation =
         match I.node selected with
         | I.Let (_, body) -> body
         | _ -> assert_failure "selected operation"
       in
       (match I.node operation with
        | I.Mask_where (selected_operation, mask_operation) ->
            assert_equal checked_source.T.source.span (I.span selected_operation);
            assert_equal checked_mask.T.source.span (I.span mask_operation)
        | _ -> assert_failure "selected source spans")
   | _ -> assert_failure "selected checked form");
  (match (value "paid").T.form, I.node paid with
   | T.Checked_reduction (S.Sum, checked_selected), I.Let (_, body) ->
       (match I.node body with
        | I.Sum selected_operation ->
            assert_equal checked_selected.T.source.span
              (I.span selected_operation)
        | _ -> assert_failure "paid source span")
   | _ -> assert_failure "paid checked form")

let dynamic_shape ~element ~axis ~guard_id ~guard_source ~maximum = function
  | T.Shaped_array
      (actual_element,
       { T.axis = actual_axis;
         bound =
           T.Dynamic
             { guard_id = actual_guard_id;
               source = actual_source;
               maximum = actual_maximum } }) ->
      assert_equal ~printer:T.string_of_element_type element actual_element;
      assert_equal axis actual_axis;
      assert_equal guard_id actual_guard_id;
      assert_equal guard_source actual_source;
      assert_equal maximum actual_maximum
  | T.Option_array
      (actual_element,
       { T.axis = actual_axis;
         bound =
           T.Dynamic
             { guard_id = actual_guard_id;
               source = actual_source;
               maximum = actual_maximum } }) ->
      assert_equal ~printer:T.string_of_element_type element actual_element;
      assert_equal axis actual_axis;
      assert_equal guard_id actual_guard_id;
      assert_equal guard_source actual_source;
      assert_equal maximum actual_maximum
  | _ -> assert_failure "expected shared dynamic shaped or option array"

let test_graph _ =
  let checked_plan = checked 4 in
  let plan = M.array_plan checked_plan in
  let operations = I.operations plan in
  assert_equal 4 (List.length operations);
  let credentials, matches, selected, paid =
    match operations with
    | [ credentials; matches; selected; paid ] ->
        credentials, matches, selected, paid
    | _ -> assert_failure "output-mask graph operation count"
  in
  let shared_guard operation element =
    dynamic_shape ~element ~axis:T.Output ~guard_id:"k3c"
      ~guard_source:"fixture length" ~maximum:(Z.of_int 4)
      (I.typ operation)
  in
  let shape =
    { T.axis = T.Output;
      bound =
        T.Dynamic
          { guard_id = "k3c";
            source = "fixture length";
            maximum = Z.of_int 4 } }
  in
  shared_guard credentials T.Payment_key_hash;
  shared_guard matches T.Boolean;
  shared_guard selected T.Value;
  assert_equal (T.Scalar T.Value) (I.typ paid);
  (match I.node credentials with
   | I.Let ("credentials", body) ->
       assert_equal
         (I.Projection [ "tx"; "outputs"; "address" ])
         (I.node (match I.node body with
             | I.Credential_each projection ->
                 assert_equal (T.Shaped_array (T.Address, shape))
                   (I.typ projection);
                 projection
             | _ -> assert_failure "credentials wiring"));
       assert_equal (T.Option_array (T.Payment_key_hash, shape))
         (I.typ body)
   | _ -> assert_failure "credentials node");
  (match I.node matches with
   | I.Let ("matches", body) ->
       (match I.node body with
        | I.Equality_each (left, right) ->
            assert_equal (I.Reference "credentials") (I.node left);
            assert_equal (T.Option_array (T.Payment_key_hash, shape))
              (I.typ left);
            assert_equal
              (I.Projection [ "datum"; "beneficiary" ]) (I.node right);
            assert_equal (T.Scalar T.Payment_key_hash) (I.typ right);
            assert_equal (T.Shaped_array (T.Boolean, shape)) (I.typ body)
        | _ -> assert_failure "matches wiring")
   | _ -> assert_failure "matches node");
  (match I.node selected with
   | I.Let ("selected", body) ->
       (match I.node body with
        | I.Mask_where (values, mask) ->
            assert_equal
              (I.Projection [ "tx"; "outputs"; "value" ]) (I.node values);
            assert_equal (T.Shaped_array (T.Value, shape)) (I.typ values);
            assert_equal (I.Reference "matches") (I.node mask);
            assert_equal (T.Shaped_array (T.Boolean, shape)) (I.typ mask);
            assert_equal (T.Shaped_array (T.Value, shape)) (I.typ body)
        | _ -> assert_failure "selected wiring")
   | _ -> assert_failure "selected node");
  (match I.node paid with
   | I.Let ("paid", body) ->
       (match I.node body with
        | I.Sum operand ->
            assert_equal (I.Reference "selected") (I.node operand);
            assert_equal (I.typ selected) (I.typ operand)
        | _ -> assert_failure "paid wiring")
   | _ -> assert_failure "paid node");
  assert_bool "root is the exact paid operation" (I.root plan == paid);
  List.iter
    (fun (name, operation) ->
      match binding_value name (M.checked_program checked_plan) with
      | Some value -> assert_equal value.T.source.span (I.span operation)
      | None -> assert_failure ("missing checked binding " ^ name))
    [ ("credentials", credentials); ("matches", matches);
      ("selected", selected); ("paid", paid) ];
  assert_equal
    [ "let credentials = credential-each";
      "let matches = equality-each";
      "let selected = mask-where";
      "let paid = sum" ]
    (I.operation_sequence plan);
  verify_output_mask_source_spans checked_plan
    ~credentials ~matches ~selected ~paid

let rec count_primop wanted = function
  | Cps.TLocated (_, term) -> count_primop wanted term
  | Cps.TPrimApp (op, args, _) ->
      (if op = wanted then 1 else 0)
      + List.fold_left (fun total term -> total + count_primop wanted term) 0 args
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      count_primop wanted left + count_primop wanted right
  | Cps.TApp (fn, args) ->
      count_primop wanted fn
      + List.fold_left (fun total term -> total + count_primop wanted term) 0 args
  | Cps.TContApp (_, args) ->
      List.fold_left (fun total term -> total + count_primop wanted term) 0 args
  | Cps.TIf (test, yes, no) ->
      count_primop wanted test + count_primop wanted yes
      + count_primop wanted no
  | Cps.TSelect (term, _) | Cps.THalt term ->
      count_primop wanted term
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> 0

let rec count_if = function
  | Cps.TLocated (_, term) -> count_if term
  | Cps.TIf (test, yes, no) ->
      1 + count_if test + count_if yes + count_if no
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      count_if left + count_if right
  | Cps.TApp (fn, args) ->
      count_if fn
      + List.fold_left (fun total term -> total + count_if term) 0 args
  | Cps.TContApp (_, args) ->
      List.fold_left (fun total term -> total + count_if term) 0 args
  | Cps.TPrimApp (_, args, _) ->
      List.fold_left (fun total term -> total + count_if term) 0 args
  | Cps.TSelect (term, _) | Cps.THalt term -> count_if term
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> 0

let assert_differential checked_plan threshold fixture =
  let expected =
    match M.eval_reference checked_plan ~target ~threshold fixture with
    | Ok value -> value
    | Error error -> assert_failure (M.string_of_error error)
  in
  let artifact, artifacts = compile ~threshold ~fixture checked_plan in
  let residual =
    match M.eval_residual artifact with
    | Ok outcome -> outcome
    | Error error -> assert_failure (M.string_of_error error)
  in
  assert_bool "reference/residual differential"
    (expected = Eval.is_unit_success residual);
  artifact, artifacts

let test_differential_matrix _ =
  let checked_plan = checked 8 in
  let target_row = output (address (payment target)) 3 in
  let target_multi = multiasset_output (address (payment target)) 3 in
  let other_row = output (address (payment other)) 4 in
  let script_row = output (address script) 100 in
  let rows = [ target_row; other_row; script_row; target_row ] in
  let cases =
    [ ("empty threshold zero", Z.zero, [], true);
      ("empty positive", Z.one, [], false);
      ("all match", Z.of_int 6,
       [ target_multi; output (address (payment target)) 3 ], true);
      ("none match", Z.one, [ other_row; script_row ], false);
      ("mixed including script", Z.of_int 6, rows, true);
      ("reordered same rows", Z.of_int 6, List.rev rows, true);
      ("exact threshold", Z.of_int 3, [ target_row ], true);
      ("below threshold", Z.of_int 4, [ target_row ], false);
      ("above threshold", Z.of_int 2, [ target_row ], true);
      ("zero amounts", Z.zero,
       [ output (address (payment target)) 0;
         output (address (payment other)) 0 ], true) ]
  in
  List.iter
    (fun (label, threshold, fixture, expected) ->
      let artifact, artifacts =
        assert_differential checked_plan threshold fixture
      in
      let reference =
        match M.eval_reference checked_plan ~target ~threshold fixture with
        | Ok value -> value
        | Error error -> assert_failure (M.string_of_error error)
      in
      assert_equal ~msg:(label ^ " reference") expected reference;
      assert_equal ~msg:(label ^ " pairs")
        (List.map
           (fun row ->
             ((if
                 match row.M.address.Cabol_kernel.Credential.payment with
                 | Cabol_kernel.Credential.PubKey hash ->
                     Cabol_kernel.Types.Pub_key_hash.equal hash target
                 | Cabol_kernel.Credential.Script _ -> false
               then 1 else 0),
              Z.to_int
                (Cabol_kernel.Types.Lovelace.to_z
                   (Cabol_kernel.Value.lovelace row.M.value))))
           fixture)
        artifact.pairs;
      assert_equal (expected, expected)
        (expected, Eval.is_unit_success (Eval.evaluate_validator artifacts)))
    cases;
  let mixed_artifact, _ = compile ~fixture:rows checked_plan in
  assert_equal [ (1, 3); (0, 4); (0, 100); (1, 3) ]
    mixed_artifact.pairs

let test_full_value_reference_and_lovelace_projection _ =
  let checked_plan = checked 3 in
  let first = multiasset_output (address (payment target)) 2 in
  let second = output (address (payment target)) 3 in
  let ignored = multiasset_output (address (payment other)) 100 in
  let fixture = [ first; ignored; second ] in
  let result =
    match M.eval_plan checked_plan ~target fixture with
    | Ok result -> result
    | Error error -> assert_failure (M.string_of_error error)
  in
  let paid =
    match List.find_opt (fun binding -> binding.Reference.name = "paid")
            result.Reference.bindings with
    | Some { Reference.value =
               Reference.Scalar (Reference.Value value); _ } ->
        value
    | _ -> assert_failure "full reference plan did not produce paid Value"
  in
  assert_bool "reference retains the selected row's non-ADA asset"
    (Cabol_kernel.Value.equal paid
       (Cabol_kernel.Value.add first.M.value second.M.value));
  assert_equal [ (1, 2); (0, 100); (1, 3) ]
    (match M.prepare_pairs checked_plan ~target fixture with
     | Ok pairs -> pairs
     | Error error -> assert_failure (M.string_of_error error));
  let artifact, artifacts = compile ~threshold:(Z.of_int 5) ~fixture checked_plan in
  assert_bool "only the lovelace projection drives the residual decision"
    (Eval.is_unit_success (Eval.evaluate_validator artifacts));
  assert_equal [ (1, 2); (0, 100); (1, 3) ] artifact.pairs

let test_anti_theater _ =
  let checked_plan = checked 8 in
  let fixture =
    [ output (address (payment target)) 1;
      output (address (payment other)) 2;
      output (address (payment target)) 3;
      output (address script) 4 ]
  in
  let artifact, artifacts =
    assert_differential checked_plan (Z.of_int 4) fixture
  in
  assert_equal "karda-output-mask-residual" artifact.cps_program.name;
  let cps = artifact.cps_program.body in
  assert_equal 8 (count_primop Cps.PIData cps);
  assert_equal 8 (count_primop Cps.PMkCons cps);
  assert_bool "at least one tag equality per row"
    (count_primop Cps.PEq cps >= 4);
  assert_bool "at least one add per row"
    (count_primop Cps.PAdd cps >= 4);
  assert_bool "final threshold comparison present"
    (count_primop Cps.PLte cps >= 1);
  assert_bool "at least one conditional per row" (count_if cps >= 4);
  assert_bool "UPLC list materialization"
    (contains ~needle:"headList" artifacts.uplc_text
     && contains ~needle:"tailList" artifacts.uplc_text
     && contains ~needle:"equalsInteger" artifacts.uplc_text
     && contains ~needle:"ifThenElse" artifacts.uplc_text
     && contains ~needle:"addInteger" artifacts.uplc_text
     && contains ~needle:"lessThanEqualsInteger" artifacts.uplc_text);
  let changed =
    [ output (address (payment other)) 1;
      output (address (payment other)) 2;
      output (address (payment target)) 3;
      output (address script) 4 ]
  in
  let reference_changed =
    match M.eval_reference checked_plan ~target ~threshold:(Z.of_int 4) changed with
    | Ok value -> value
    | Error error -> assert_failure (M.string_of_error error)
  in
  let changed_artifact, changed_artifacts =
    compile ~threshold:(Z.of_int 4) ~fixture:changed checked_plan
  in
  assert_equal (List.map snd artifact.pairs)
    (List.map snd changed_artifact.pairs);
  assert_bool "same amounts have different credential tags"
    (List.map fst artifact.pairs <> List.map fst changed_artifact.pairs);
  assert_equal false reference_changed;
  assert_equal false
    (Eval.is_unit_success (Eval.evaluate_validator changed_artifacts));
  assert_bool "original outcome accepted"
    (Eval.is_unit_success (Eval.evaluate_validator artifacts))

let test_source_map_and_source_content _ =
  let checked_plan = checked 2 in
  let config = Cabol_backend.Backend_config.default () in
  let config =
    { config with emit_source_map = false;
                  residual_mode = Some Arts.Host_fold }
  in
  let artifact, artifacts =
    compile ~config ~fixture:[ output (address (payment target)) 1 ] checked_plan
  in
  assert_bool "the compiled input retains the exact CPS program"
    (artifact.input.Cabol_backend.Backend_input.program == artifact.cps_program);
  assert_equal
    [ { Cabol_backend.Backend_input.path;
        content = Some source } ]
    artifact.input.source_files;
  (match artifact.input.source_map_locs with
   | Some { loc_map =
              [ ("_program",
                 { Cabol_common.Ast.filename;
                   line_start; line_end; col_start; col_end }) ];
            output_file; _ } ->
       assert_equal path filename;
       assert_equal 1 line_start;
       assert_equal 4 line_end;
       assert_equal 0 col_start;
       assert_equal 17 col_end;
       assert_equal (path ^ ".uplc") output_file
   | _ -> assert_failure "expected one exact coarse _program source location");
  assert_equal (Some Arts.Fixture_residual) artifacts.residual_mode;
  match artifacts.source_map_v3 with
  | None -> assert_failure "expected source-map JSON"
  | Some map ->
      assert_structural_source_map ~generated_text:artifacts.uplc_text ~path map;
      List.iter
        (fun evidence -> assert_bool evidence (contains ~needle:evidence map))
        [ "\"file\": \"examples/karda/k3c-output-mask.karda.uplc\"";
          "\"sources\": [\"examples/karda/k3c-output-mask.karda\"]";
          "\"names\": [\"PROGRAM\"" ];
      List.iter
        (fun name ->
          assert_bool ("source map leaked binding " ^ name)
            (not (contains ~needle:("\"" ^ name ^ "\"") map)))
        [ "credentials"; "matches"; "selected"; "paid" ]

let test_rejections_and_bounds _ =
  let checked_plan = checked 4 in
  assert_error "KARD-E2310"
    (M.lower_source ~guard_id:"k3c" ~source_guard:"fixture length"
       ~maximum:(Z.of_int 4) (source ^ "\nextra: 1"));
  assert_error "KARD-E2300"
    (M.lower_source ~guard_id:"k3c" ~source_guard:"fixture length"
       ~maximum:(Z.of_int (-1)) source);
  assert_error "KARD-E2313"
    (M.prepare_pairs checked_plan ~target
       [ output (address (payment target)) 1;
         output (address (payment target)) 1;
         output (address (payment target)) 1;
         output (address (payment target)) 1;
         output (address (payment target)) 1 ]);
  assert_error "KARD-E2315"
    (M.prepare_pairs checked_plan ~target
       [ output (address (payment target)) (-1) ]);
  assert_error "KARD-E2315"
    (M.eval_reference checked_plan ~target ~threshold:(Z.of_int (-1)) []);
  assert_error "KARD-E2314"
    (M.compile ~path ~checked:checked_plan ~target
       ~threshold:(Z.shift_left Z.one 1000) [] ~reject_message:"x");
  let huge = output_z (address (payment target)) (Z.shift_left Z.one 1000) in
  assert_error "KARD-E2314"
    (M.prepare_pairs checked_plan ~target [ huge ]);
  let over_array_core =
    List.init (M.max_bulk_residual_n + 1)
      (fun _ -> output (address (payment target)) 1)
  in
  let checked_large = checked (M.max_bulk_residual_n + 1) in
  assert_error "KARD-E2314"
    (M.compile ~path ~checked:checked_large ~target ~threshold:Z.zero
       over_array_core ~reject_message:"x");
  let at_bound =
    List.init M.max_bulk_residual_n
      (fun _ -> output (address (payment target)) 1)
  in
  let artifact, _ = compile ~threshold:(Z.of_int 8) ~fixture:at_bound checked_large in
  assert_equal M.max_bulk_residual_n
    (List.length artifact.pairs)

let suite =
  "karda output mask residual" >::: [
    "exact graph" >:: test_graph;
    "differential matrix" >:: test_differential_matrix;
    "full Value reference and lovelace projection"
      >:: test_full_value_reference_and_lovelace_projection;
    "CPS and UPLC anti-theater" >:: test_anti_theater;
    "source map evidence" >:: test_source_map_and_source_content;
    "structured rejections and bounds" >:: test_rejections_and_bounds;
  ]

let () = run_test_tt_main suite
