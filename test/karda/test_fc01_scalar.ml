open OUnit2
open Cabol_karda

module S = Karda.Syntax
module T = Karda.Typed
module I = Array_ir
module R = Reference
module Types = Cabol_kernel.Types
module Value = Cabol_kernel.Value

let parse source =
  match S.parse source with
  | Ok program -> program
  | Error error -> assert_failure (S.string_of_parse_error error)

let schema () =
  match T.fc01_scalar_schema ~guard_id:"fc01-outputs"
          ~source:"fixture outputs length" ~maximum:(Z.of_int 4) () with
  | Ok schema -> schema
  | Error error -> assert_failure (T.string_of_schema_error error)

let expression source =
  match parse ("x: " ^ source) with
  | [ { S.node = S.Binding binding; _ } ] -> binding.value
  | _ -> assert_failure "expected one expression binding"

let checked ?(schema = schema ()) source =
  match T.check_expr ~schema (expression source) with
  | Ok checked -> checked
  | Error error -> assert_failure (T.string_of_error error)

let environment bindings =
  match R.of_bindings bindings with
  | Ok environment -> environment
  | Error error -> assert_failure (R.string_of_error error)

let eval_ir environment checked =
  let body =
    match I.lower_checked_expr checked with
    | Ok operation -> operation
    | Error error -> assert_failure (T.string_of_error error)
  in
  let binding =
    I.For_testing.make_operation (I.Let ("result", body)) (I.typ body)
      (I.span body)
  in
  let plan =
    I.For_testing.make_plan ~root:binding ~operations:[ binding ] ~checked:[]
  in
  match I.evaluate environment plan with
  | Ok { R.bindings = [ { name = "result"; value } ]; decision = R.Accepted } ->
      value
  | Ok _ -> assert_failure "expression IR produced a malformed one-binding result"
  | Error error -> assert_failure (R.string_of_error error)

let assert_type_error expected source =
  match T.check_expr ~schema:(schema ()) (expression source) with
  | Ok value ->
      assert_failure
        (Printf.sprintf "expected %s, got %s" expected
           (T.string_of_type value.typ))
  | Error error ->
      assert_equal expected error.code;
      assert_bool "type error has an exact source span"
        (error.span.start_pos.line = 1 && error.span.start_pos.column >= 4)

let assert_parse_error source =
  match S.parse source with
  | Ok _ -> assert_failure ("accepted malformed syntax: " ^ source)
  | Error error ->
      assert_bool "parse error has a real location"
        (error.span.start_pos.line = 1 && error.span.start_pos.column >= 1)

let test_syntax_and_spans _ =
  let source =
    "paid_lovelace: lovelace' paid\n\
     enough: paid_lovelace >= datum`amount\n\
     within: datum`deadline >= tx`validity`to"
  in
  let program = parse source in
  assert_equal source (S.pretty program);
  assert_equal source (S.pretty (parse (S.pretty program)));
  (match program with
   | [ { S.node = S.Binding first; _ };
       { S.node = S.Binding second; _ };
       { S.node = S.Binding third; _ } ] ->
       assert_equal "line 1, column 16-line 1, column 30"
         (S.string_of_span first.value.span);
       assert_equal "line 2, column 9-line 2, column 38"
         (S.string_of_span second.value.span);
       assert_equal "line 3, column 9-line 3, column 41"
         (S.string_of_span third.value.span);
       (match first.value.node, second.value.node, third.value.node with
        | S.Lovelace_of { node = S.Name "paid"; _ },
          S.Greater_equal
            ({ node = S.Name "paid_lovelace"; _ },
             { node = S.Projection [ "datum"; "amount" ]; _ }),
          S.Greater_equal
            ({ node = S.Projection [ "datum"; "deadline" ]; _ },
             { node = S.Projection [ "tx"; "validity"; "to" ]; _ }) -> ()
        | _ -> assert_failure "unexpected scalar foundation AST")
   | _ -> assert_failure "expected three bindings");
  List.iter assert_parse_error
    [ "x: lovelace ' paid"; "x: lovelace'"; "x: lovelace'' paid";
      "x: lovelace' paid trailing" ]

let projection_type path =
  match T.check_expr ~schema:(schema ()) (expression path) with
  | Ok checked -> checked.typ
  | Error error -> assert_failure (T.string_of_error error)

let test_schema_and_types _ =
  assert_equal (T.Scalar T.Lovelace) (projection_type "datum`amount");
  List.iter
    (fun path -> assert_equal (T.Scalar T.Posix_time) (projection_type path))
    [ "datum`deadline"; "tx`validity`from"; "tx`validity`to" ];
  (match projection_type "tx`outputs`value" with
   | T.Shaped_array
       (T.Value,
        { axis = T.Output;
          bound = T.Dynamic { guard_id; source; maximum } }) ->
       assert_equal "fc01-outputs" guard_id;
       assert_equal "fixture outputs length" source;
       assert_equal (Z.of_int 4) maximum
   | typ ->
       assert_failure
         ("FC01 schema lost the output mask shape: " ^ T.string_of_type typ));
  let with_value =
    match T.add_scalar_projection (schema ()) ~path:[ "fixture"; "value" ]
            ~element:T.Value with
    | Ok schema -> schema
    | Error error -> assert_failure (T.string_of_schema_error error)
  in
  assert_equal (T.Scalar T.Lovelace)
    (checked ~schema:with_value "lovelace' fixture`value").typ

let test_schema_isolation_and_conflicts _ =
  (match T.check_expr ~schema:T.default_schema (expression "datum`amount") with
   | Ok _ -> assert_failure "FC01 scalar leaked into default schema"
   | Error error -> assert_equal "KARD-E2001" error.code);
  (match T.add_scalar_projection (schema ()) ~path:[ "datum"; "amount" ]
           ~element:T.Integer with
   | Ok _ -> assert_failure "conflicting nominal scalar projection accepted"
   | Error error -> assert_equal "KARD-E2004" error.code);
  (match T.fc01_scalar_schema ~guard_id:"g" ~source:"fixture"
           ~maximum:(Z.of_int (-1)) () with
   | Ok _ -> assert_failure "negative inherited output bound accepted"
   | Error error -> assert_equal "KARD-E2300" error.code)

let plan_source =
  "paid: +/ tx`outputs`value\n\
   paid_lovelace: lovelace' paid\n\
   enough: paid_lovelace >= datum`amount\n\
   within: datum`deadline >= tx`validity`to"

let checked_program () =
  match T.check_program ~schema:(schema ()) (parse plan_source) with
  | Ok program -> program
  | Error error -> assert_failure (T.string_of_error error)

let binding name =
  List.find_map
    (function
      | T.Checked_binding binding
        when binding.source_binding.node.name.node = name -> Some binding
      | _ -> None)
    (checked_program ())

let lowered name =
  match binding name with
  | None -> assert_failure ("missing checked binding " ^ name)
  | Some binding ->
      (match I.lower_checked_expr binding.value with
       | Ok operation -> binding, operation
       | Error error -> assert_failure (T.string_of_error error))

let test_ir_wiring _ =
  let paid_binding, paid = lowered "paid_lovelace" in
  assert_equal (T.Scalar T.Lovelace) (I.typ paid);
  assert_equal paid_binding.value.source.span (I.span paid);
  (match I.node paid with
   | I.Lovelace_of operand ->
       assert_equal (I.Reference "paid") (I.node operand);
       assert_equal (T.Scalar T.Value) (I.typ operand);
       (match paid_binding.value.form with
        | T.Checked_lovelace_of checked_operand ->
            assert_equal checked_operand.source.span (I.span operand)
        | _ -> assert_failure "checked lovelace form")
   | _ -> assert_failure "expected Lovelace_of IR node");
  List.iter
    (fun name ->
      let binding, operation = lowered name in
      assert_equal (T.Scalar T.Boolean) (I.typ operation);
      assert_equal binding.value.source.span (I.span operation);
      match I.node operation with
      | I.Greater_equal (left, right) ->
          assert_equal binding.value.source.span (I.span operation);
          assert_bool "comparison children retain nominal scalar types"
            (I.typ left = I.typ right
             && (I.typ left = T.Scalar T.Lovelace
                 || I.typ left = T.Scalar T.Posix_time))
      | _ -> assert_failure "expected nominal Greater_equal IR node")
    [ "enough"; "within" ]

let test_type_adversarial _ =
  List.iter
    (fun source -> assert_type_error "KARD-E2015" source)
    [ "lovelace' datum`amount"; "lovelace' datum`deadline";
      "lovelace' tx`outputs`value"; "lovelace' 1" ];
  (* Unit discipline, not width. Lovelace and PosixTime differ so that
     `lovelace >= posixtime` is refused; every integer here is arbitrary
     precision, so a LITERAL carries no unit and may take the other operand's.
     `datum`amount >= 1` is therefore legal now, while every projection-to-
     projection mismatch below is still an error. *)
  (match T.check_expr ~schema:(schema ()) (expression "datum`amount >= 1") with
   | Ok { typ = T.Scalar T.Boolean; _ } -> ()
   | Ok checked ->
       assert_failure
         ("literal against Lovelace should be Boolean, got "
        ^ T.string_of_type checked.typ)
   | Error error ->
       assert_failure
         ("literal against Lovelace should be accepted: " ^ T.string_of_error error));
  List.iter
    (fun source -> assert_type_error "KARD-E2013" source)
    [ "datum`deadline >= datum`amount";
      "tx`outputs`value >= datum`amount";
      "datum`deadline >= tx`outputs`value" ];
  (match T.check_expr ~schema:(schema ())
           (expression "credential' tx`outputs`address = datum`beneficiary") with
   | Ok { typ = T.Shaped_array (T.Boolean, { axis = T.Output; _ }); _ } -> ()
   | Ok checked -> assert_failure ("unexpected equality type " ^ T.string_of_type checked.typ)
   | Error error -> assert_failure (T.string_of_error error));
  (* Scalar broadcast is bidirectional: the same Output-axis equality is
     legal with the scalar on either side (WO Phase 2 Asset/Input/Output). *)
  (match T.check_expr ~schema:(schema ())
           (expression "datum`beneficiary = credential' tx`outputs`address") with
   | Ok { typ = T.Shaped_array (T.Boolean, { axis = T.Output; _ }); _ } -> ()
   | Ok checked ->
       assert_failure
         ("unexpected reverse equality type " ^ T.string_of_type checked.typ)
   | Error error -> assert_failure (T.string_of_error error))

let value_with_asset lovelace =
  let asset =
    { Value.policy = Types.Policy_id.of_string "policy";
      name = Types.Token_name.of_string "token" }
  in
  Value.add
    (Value.of_lovelace (Types.Lovelace.of_z lovelace))
    (Value.singleton asset (Types.Token_amount.of_z (Z.of_int 99)))

let value_schema () =
  match T.add_scalar_projection (schema ()) ~path:[ "fixture"; "value" ]
          ~element:T.Value with
  | Ok schema -> schema
  | Error error -> assert_failure (T.string_of_schema_error error)

let test_lovelace_reference _ =
  let checked = checked ~schema:(value_schema ()) "lovelace' fixture`value" in
  List.iter
    (fun amount ->
      let value = value_with_asset amount in
      let env = environment
          [ ([ "fixture"; "value" ], R.scalar_value value) ] in
      match R.eval_checked_expr env checked with
      | Ok (R.Scalar (R.Lovelace actual)) ->
          assert_equal amount (Types.Lovelace.to_z actual);
          (match eval_ir env checked with
           | R.Scalar (R.Lovelace ir_actual) ->
               assert_equal amount (Types.Lovelace.to_z ir_actual)
           | runtime ->
               assert_failure
                 ("unexpected lovelace IR runtime " ^ R.string_of_runtime runtime))
      | Ok runtime ->
          assert_failure ("unexpected lovelace runtime " ^ R.string_of_runtime runtime)
      | Error error -> assert_failure (R.string_of_error error))
    [ Z.zero; Z.one; Z.neg (Z.of_int 7);
      Z.of_string "123456789012345678901234567890" ];
  assert_equal "Lovelace(-7)"
    (R.string_of_scalar (R.Lovelace (Types.Lovelace.of_z (Z.of_int (-7)))));
  assert_equal "PosixTime(42)"
    (R.string_of_scalar (R.Posix_time (Types.Posix_time.of_z (Z.of_int 42))))

let test_nominal_comparison_reference _ =
  let cases =
    [ ("datum`amount >= required`amount", T.Lovelace,
       [ Z.zero, Z.zero, true; Z.of_int 4, Z.of_int 5, false;
         Z.neg Z.one, Z.neg (Z.of_int 2), true;
         Z.of_string "123456789012345678901234567890",
         Z.of_string "123456789012345678901234567889", true ]);
      ("datum`deadline >= tx`validity`to", T.Posix_time,
       [ Z.of_int 10, Z.of_int 9, true; Z.of_int 10, Z.of_int 10, true;
         Z.of_int 9, Z.of_int 10, false; Z.neg Z.one, Z.neg Z.one, true ]) ]
  in
  List.iter
    (fun (source, element, values) ->
      let schema =
        match element with
        | T.Lovelace ->
            (match T.add_scalar_projection (schema ())
                     ~path:[ "required"; "amount" ] ~element:T.Lovelace with
             | Ok schema -> schema
             | Error error -> assert_failure (T.string_of_schema_error error))
        | T.Posix_time -> schema ()
        | _ -> assert_failure "unexpected nominal comparison element"
      in
      let checked = checked ~schema source in
      List.iter
        (fun (left, right, expected) ->
          let runtime value =
            match element with
            | T.Lovelace -> R.scalar_lovelace (Types.Lovelace.of_z value)
            | T.Posix_time -> R.scalar_posix_time (Types.Posix_time.of_z value)
            | _ -> assert_failure "unexpected nominal runtime element"
          in
          let bindings =
            match element with
            | T.Lovelace ->
                [ ([ "datum"; "amount" ], runtime left);
                  ([ "required"; "amount" ], runtime right) ]
            | T.Posix_time ->
                [ ([ "datum"; "deadline" ], runtime left);
                  ([ "tx"; "validity"; "to" ], runtime right) ]
            | _ -> []
          in
          match R.eval_checked_expr (environment bindings) checked with
          | Ok (R.Scalar (R.Boolean actual)) ->
              assert_equal expected actual;
              (match eval_ir (environment bindings) checked with
               | R.Scalar (R.Boolean ir_actual) -> assert_equal expected ir_actual
               | runtime ->
                   assert_failure
                     ("unexpected comparison IR " ^ R.string_of_runtime runtime))
          | Ok runtime -> assert_failure ("unexpected comparison " ^ R.string_of_runtime runtime)
          | Error error -> assert_failure (R.string_of_error error))
        values)
    cases

let assert_runtime_error code span result =
  match result with
  | Ok _ -> assert_failure ("expected runtime error " ^ code)
  | Error error ->
      assert_equal code error.R.code;
      assert_equal span (S.string_of_span error.R.span)

let test_runtime_adversarial _ =
  let value_checked = checked ~schema:(value_schema ()) "lovelace' fixture`value" in
  assert_runtime_error "KARD-E2101" "line 1, column 14-line 1, column 27"
    (R.eval_checked_expr R.empty_environment value_checked);
  assert_runtime_error "KARD-E2103" "line 1, column 14-line 1, column 27"
    (R.eval_checked_expr
       (environment [ ([ "fixture"; "value" ], R.scalar_integer Z.zero) ])
       value_checked);
  assert_runtime_error "KARD-E2102" "line 1, column 14-line 1, column 27"
    (R.eval_checked_expr
       (environment
          [ ([ "fixture"; "value" ],
             R.array ~element:T.Value ~axis:T.Output
               [ R.Value Value.zero ]) ])
       value_checked);
  let time_checked = checked "datum`deadline >= tx`validity`to" in
  assert_runtime_error "KARD-E2103" "line 1, column 4-line 1, column 18"
    (R.eval_checked_expr
       (environment
          [ ([ "datum"; "deadline" ], R.scalar_integer Z.zero);
            ([ "tx"; "validity"; "to" ],
             R.scalar_posix_time (Types.Posix_time.of_z Z.zero)) ])
       time_checked)

let suite =
  "karda FC01 scalar foundation" >::: [
    "syntax and spans" >:: test_syntax_and_spans;
    "schema and types" >:: test_schema_and_types;
    "schema isolation and conflicts" >:: test_schema_isolation_and_conflicts;
    "IR wiring" >:: test_ir_wiring;
    "type adversarial" >:: test_type_adversarial;
    "lovelace reference" >:: test_lovelace_reference;
    "nominal comparison reference" >:: test_nominal_comparison_reference;
    "runtime adversarial" >:: test_runtime_adversarial;
  ]

let () = run_test_tt_main suite
