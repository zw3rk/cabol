open OUnit2
open Cabol_karda

module S = Karda.Syntax
module T = Karda.Typed
module R = Karda.Reference
module I = Karda.Array_ir
module C = Cabol_karda.Compatibility

let parse source =
  match S.parse source with
  | Ok program -> program
  | Error error -> assert_failure (S.string_of_parse_error error)

let checked ?schema source =
  let result =
    match schema with
    | None -> T.check_program (parse source)
    | Some schema -> T.check_program ~schema (parse source)
  in
  match result with
  | Ok program -> program
  | Error error -> assert_failure (T.string_of_error error)

let lookup_schema ~value =
  match
    T.add_keyed_projection T.default_schema ~path:[ "rows"; "values" ]
      ~key:T.Integer ~value ~axis:(T.Declared_row "rows")
      ~bound:(T.Static (Z.of_int 3))
  with
  | Error error -> assert_failure (T.string_of_schema_error error)
  | Ok schema ->
      (match
         T.add_projection schema ~path:[ "rows"; "keys" ] ~element:T.Integer
           ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
       with
       | Ok schema -> schema
       | Error error -> assert_failure (T.string_of_schema_error error))

let lookup_checked source = checked ~schema:(lookup_schema ~value:T.Integer) source

let test_top_level_and_nested_aliases _ =
  let program = checked "values: [1; 2]" in
  let top = C.of_checked_program program in
  let nested = Cabol_karda.Karda.Compatibility.of_checked_program program in
  assert_equal (C.to_text top) (C.to_text nested);
  assert_equal (C.to_compact_json top) (C.to_compact_json nested)

let test_unbounded_projection _ =
  match C.arrays (C.of_checked_program (checked "values: tx`outputs`value")) with
  | [ row ] ->
      assert_equal T.Value row.C.element;
      assert_equal T.Output row.C.axis;
      assert_equal T.Unbounded row.C.bound
  | _ -> assert_failure "expected one array occurrence"

let test_static_literal_shape _ =
  match C.arrays (C.of_checked_program (checked "values: [1; 2; 3]")) with
  | [ row ] ->
      assert_equal T.Integer row.C.element;
      assert_equal (T.Declared_row "values") row.C.axis;
      assert_equal (T.Static (Z.of_int 3)) row.C.bound
  | _ -> assert_failure "expected one literal array occurrence"

let test_dynamic_guard _ =
  let schema =
    match
      T.fc03_schema ~guard_id:"guard-7" ~source:"signer count" ~maximum:(Z.of_int 7) ()
    with
    | Ok schema -> schema
    | Error error -> assert_failure (T.string_of_schema_error error)
  in
  match C.guards (C.of_checked_program (checked ~schema "signers: tx`signatories")) with
  | [ guard ] ->
      assert_equal "guard-7" guard.C.guard_id;
      assert_equal "signer count" guard.C.source;
      assert_equal (Z.of_int 7) guard.C.maximum;
      assert_equal T.Signer guard.C.axis;
      assert_equal "line 1, column 10-line 1, column 24"
        (S.string_of_span guard.C.span)
  | _ -> assert_failure "expected one dynamic guard"

let test_lookup_without_default _ =
  let object_ = C.of_checked_program (lookup_checked "found: lookup[rows`values; rows`keys]") in
  match C.lookups object_ with
  | [ row ] ->
      assert_equal C.Reject_duplicates row.C.duplicate_policy;
      assert_equal C.Return_option row.C.missing_policy;
      assert_equal (Some [ "rows"; "values" ]) row.C.source_path;
      assert_equal T.Integer row.C.key_element;
      assert_equal T.Integer row.C.value_element;
      assert_equal (T.Declared_row "rows") row.C.axis;
      assert_equal (T.Static (Z.of_int 3)) row.C.bound;
      (match row.C.result_type with
       | T.Option_array (T.Integer, shape) ->
           assert_equal (T.Static (Z.of_int 3)) shape.T.bound
       | _ -> assert_failure "lookup without default lost Option_array result")
  | _ -> assert_failure "expected one lookup policy row"

let test_lookup_with_default _ =
  let object_ =
    C.of_checked_program
      (lookup_checked "found: lookup[rows`values; rows`keys; default:7]")
  in
  match C.lookups object_ with
  | [ row ] ->
      (match row.C.missing_policy with
       | C.Explicit_default { element; span } ->
           assert_equal T.Integer element;
           assert_equal "line 1, column 47-line 1, column 48"
             (S.string_of_span span)
       | C.Return_option -> assert_failure "explicit default became Return_option");
      (match row.C.result_type with
       | T.Shaped_array (T.Integer, _) -> ()
       | _ -> assert_failure "lookup with default lost Shaped_array result")
  | _ -> assert_failure "expected one lookup policy row"

let test_lookup_order _ =
  let object_ =
    C.of_checked_program
      (lookup_checked
         "first: lookup[rows`values; rows`keys]\nsecond: lookup[rows`values; rows`keys; default:7]")
  in
  match C.lookups object_ with
  | [ first; second ] ->
      assert_bool "first lookup precedes second" (first.C.span.start_pos.line < second.C.span.start_pos.line)
  | _ -> assert_failure "lookup occurrence order changed"

let test_diagnostic_adapters _ =
  let typed_error =
    match T.check_program (parse "bad: unknown") with
    | Ok _ -> assert_failure "unknown name unexpectedly checked"
    | Error error -> error
  in
  let schema_error =
    let first =
      match T.add_keyed_projection T.default_schema ~path:[ "rows"; "values" ]
              ~key:T.Integer ~value:T.Integer ~axis:(T.Declared_row "rows") with
      | Ok schema -> schema
      | Error error -> assert_failure (T.string_of_schema_error error)
    in
    match T.add_keyed_projection first ~path:[ "rows"; "values" ]
            ~key:T.Integer ~value:T.Boolean ~axis:(T.Declared_row "rows") with
    | Ok _ -> assert_failure "conflicting keyed schema accepted"
    | Error error -> error
  in
  let reference_error =
    match
      R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
        ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 2))
        [ (R.Integer Z.zero, R.Integer Z.zero); (R.Integer Z.zero, R.Integer Z.one) ]
    with
    | Ok _ -> assert_failure "duplicate runtime key accepted"
    | Error error -> error
  in
  let typed = C.of_typed_error typed_error in
  let schema = C.of_schema_error schema_error in
  let reference = C.of_reference_error reference_error in
  assert_equal "typed" typed.C.stage;
  assert_equal typed_error.code typed.C.code;
  assert_equal (C.Span typed_error.span) typed.C.location;
  assert_equal typed_error.message typed.C.message;
  assert_equal "typed-schema" schema.C.stage;
  assert_equal schema_error.code schema.C.code;
  assert_equal (C.Path schema_error.path) schema.C.location;
  assert_equal schema_error.message schema.C.message;
  assert_equal "reference" reference.C.stage;
  assert_equal "KARD-E2111" reference.C.code;
  assert_equal (C.Span reference_error.span) reference.C.location;
  assert_equal reference_error.message reference.C.message

let test_reference_axis_mismatch_adapter _ =
  let keyed =
    match
      R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
        ~axis:T.Asset ~bound:(T.Static (Z.of_int 2))
        [ (R.Integer Z.zero, R.Integer Z.one) ]
    with
    | Ok keyed -> keyed
    | Error error -> assert_failure (R.string_of_error error)
  in
  let requested =
    match
      R.bounded_array ~element:T.Integer ~axis:T.Signer
        ~bound:(T.Static (Z.of_int 2)) [ R.Integer Z.zero ]
    with
    | Ok (R.Array requested) -> requested
    | Ok _ -> assert_failure "expected requested array"
    | Error error -> assert_failure (R.string_of_error error)
  in
  match R.align keyed requested R.Return_option with
  | Ok _ -> assert_failure "axis mismatch unexpectedly aligned"
  | Error reference_error ->
      assert_equal "KARD-E2112" reference_error.R.code;
      let diagnostic = C.of_reference_error reference_error in
      assert_equal "reference" diagnostic.C.stage;
      assert_equal reference_error.R.code diagnostic.C.code;
      assert_equal (C.Span reference_error.R.span) diagnostic.C.location;
      assert_equal reference_error.R.message diagnostic.C.message

let test_invalid_default_rejected_before_compatibility _ =
  match T.check_program ~schema:(lookup_schema ~value:T.Boolean)
          (parse "bad: lookup[rows`values; rows`keys; default:7]") with
  | Ok _ -> assert_failure "invalid lookup default accepted"
  | Error error -> assert_equal "KARD-E2006" error.code

let test_array_ir_lookup_rejection _ =
  let program = lookup_checked "found: lookup[rows`values; rows`keys]" in
  match program with
  | [ T.Checked_binding binding ] ->
      (match I.lower_checked_expr binding.T.value with
       | Ok _ -> assert_failure "Array_ir accepted Checked_lookup"
       | Error error -> assert_equal "KARD-E2213" error.code)
  | _ -> assert_failure "expected one lookup binding"

let test_renderers_are_stable_and_json _ =
  let object_ =
    C.of_checked_program
      (lookup_checked "found: lookup[rows`values; rows`keys; default:7]")
  in
  let text = C.to_text object_ in
  let json = C.to_compact_json object_ in
  ignore (Yojson.Safe.from_string json);
  assert_equal text (C.to_text object_);
  assert_equal json (C.to_compact_json object_)

let test_interleaved_objects _ =
  let left = C.of_checked_program (checked "left: [1; 2]") in
  let right = C.of_checked_program (checked "right: tx`outputs`value") in
  let left_text = C.to_text left in
  let right_json = C.to_compact_json right in
  ignore (C.to_text right);
  ignore (C.to_compact_json left);
  assert_equal left_text (C.to_text left);
  assert_equal right_json (C.to_compact_json right)

let test_parallel_objects _ =
  let program =
    lookup_checked "found: lookup[rows`values; rows`keys; default:7]"
  in
  let expected =
    let object_ = C.of_checked_program program in
    C.to_text object_ ^ "\000" ^ C.to_compact_json object_
  in
  let workers =
    List.init 8 (fun _ ->
      Domain.spawn (fun () ->
        let object_ = C.of_checked_program program in
        C.to_text object_ ^ "\000" ^ C.to_compact_json object_))
  in
  List.iter (fun worker -> assert_equal expected (Domain.join worker)) workers

let suite =
  "compatibility"
  >::: [
    "top-level-and-nested-aliases" >:: test_top_level_and_nested_aliases;
    "unbounded-projection" >:: test_unbounded_projection;
    "static-literal-shape" >:: test_static_literal_shape;
    "dynamic-guard" >:: test_dynamic_guard;
    "lookup-without-default" >:: test_lookup_without_default;
    "lookup-with-default" >:: test_lookup_with_default;
    "lookup-order" >:: test_lookup_order;
    "diagnostic-adapters" >:: test_diagnostic_adapters;
    "reference-axis-mismatch-adapter" >:: test_reference_axis_mismatch_adapter;
    "invalid-default" >:: test_invalid_default_rejected_before_compatibility;
    "array-ir-lookup-rejection" >:: test_array_ir_lookup_rejection;
    "stable-renderers" >:: test_renderers_are_stable_and_json;
    "interleaved-objects" >:: test_interleaved_objects;
    "parallel-objects" >:: test_parallel_objects;
  ]

let () = run_test_tt_main suite
