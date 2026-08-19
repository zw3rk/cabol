open OUnit2
open Cabol_karda

module S = Karda.Syntax
module T = Karda.Typed
module I = Karda.Array_ir
module R = Karda.Reference

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit
    && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

let source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
signed: authorized in tx.signatories\n\
votes: int' signed\n\
count: +/ votes\n\
enough: count >= 2\n\
require[\"at least two authorized signers\"] enough"

let schema () =
  match T.fc03_schema ~guard_id:"fc03-signers" ~source:"tx.signatories length"
          ~maximum:(Z.of_int 3) with
  | Ok schema -> schema
  | Error error -> assert_failure (T.string_of_schema_error error)

let parse source =
  match S.parse source with
  | Ok program -> program
  | Error error -> assert_failure (S.string_of_parse_error error)

let checked ?(use_schema = true) source =
  let program = parse source in
  let result =
    if use_schema then T.validate_plan_program ~schema:(schema ()) program
    else T.check_program ~schema:(schema ()) program
  in
  match result with
  | Ok program -> program
  | Error error -> assert_failure (T.string_of_error error)

let test_parse_pretty_spans _ =
  let program = parse source in
  assert_equal source (S.pretty program);
  assert_equal source (S.pretty (parse (S.pretty program)));
  match program with
  | { S.node = S.Binding binding; _ } :: _ ->
      assert_equal "line 1, column 13-line 1, column 38"
        (S.string_of_span binding.value.span)
  | _ -> assert_failure "missing authorized binding"

let test_k1a_generic_each_parses _ =
  match S.parse "mapped: foo' values" with
  | Ok _ -> ()
  | Error error -> assert_failure (S.string_of_parse_error error)

let test_k1a_generic_each_shape_and_pretty _ =
  let source = "mapped: f' x\nmulti: f'[x; y]" in
  let program = parse source in
  assert_equal ~printer:(fun value -> value) source (S.pretty program);
  assert_equal ~printer:(fun value -> value) source (S.pretty (parse (S.pretty program)));
  match program with
  | { S.node = S.Binding { value = { node = S.Generic_each (name, [ argument ]); span }; _ }; _ }
    :: { S.node = S.Binding { value = { node = S.Generic_each (multi_name, arguments); span = multi_span }; _ }; _ }
    :: [] ->
      assert_equal ~msg:"first function name" "f" name.node;
      assert_equal ~msg:"first function span" ~printer:(fun value -> value)
        "line 1, column 9-line 1, column 10"
        (S.string_of_span name.span);
      assert_equal ~msg:"first argument span" "line 1, column 12-line 1, column 13"
        (S.string_of_span argument.span);
      assert_equal ~msg:"first application span" "line 1, column 9-line 1, column 13"
        (S.string_of_span span);
      assert_equal ~msg:"multi function name" "f" multi_name.node;
      assert_equal ~msg:"multi function span" ~printer:(fun value -> value)
        "line 2, column 8-line 2, column 9"
        (S.string_of_span multi_name.span);
      (match arguments with
       | [ left; right ] ->
           assert_equal ~msg:"left argument span" "line 2, column 11-line 2, column 12"
             (S.string_of_span left.span);
           assert_equal ~msg:"right argument span" "line 2, column 14-line 2, column 15"
             (S.string_of_span right.span)
       | _ -> assert_failure "generic multi-argument shape");
      assert_equal ~msg:"multi application span" "line 2, column 8-line 2, column 16"
        (S.string_of_span multi_span)
  | _ -> assert_failure "generic each AST shape"

let test_k1a_specialized_each_nodes_remain _ =
  match parse "i: int' flags\nc: credential' outputs\nl: lovelace' value" with
  | [ { S.node = S.Binding { name = _; value = { node = S.Int_each _; _ } }; _ };
      { S.node = S.Binding { name = _; value = { node = S.Credential_each _; _ } }; _ };
      { S.node = S.Binding { name = _; value = { node = S.Lovelace_of _; _ } }; _ } ] -> ()
  | _ -> assert_failure "specialized apostrophe nodes changed"

let test_k1a_reductions_and_scan _ =
  let source = "all: &/ xs\nany: |/ xs\nsum: +/ xs\nscan: +\\ xs" in
  let program = parse source in
  assert_equal source (S.pretty program);
  assert_equal source (S.pretty (parse (S.pretty program)));
  match program with
  | [ { S.node = S.Binding { name = _; value = { node = S.Reduction (S.All, _); _ } }; _ };
      { S.node = S.Binding { name = _; value = { node = S.Reduction (S.Any, _); _ } }; _ };
      { S.node = S.Binding { name = _; value = { node = S.Reduction (S.Sum, _); _ } }; _ };
      { S.node = S.Binding { name = _; value = { node = S.Scan operand; span }; _ }; _ } ] ->
      assert_equal "line 4, column 7-line 4, column 12"
        (S.string_of_span span);
      assert_equal "line 4, column 10-line 4, column 12"
        (S.string_of_span operand.span)
  | _ -> assert_failure "reduction/scan AST shape"

let test_k1a_type_layer_rejects_syntax_only_forms _ =
  let assert_rejected ?(code = "KARD-E2213") source expected_span =
    match T.check_program (parse source) with
    | Ok _ -> assert_failure ("expected type-layer rejection for " ^ source)
    | Error error ->
        assert_equal ~msg:("code for " ^ source) code error.code;
        assert_equal ~msg:("root span for " ^ source)
          ~printer:(fun value -> value) expected_span
          (S.string_of_span error.span)
  in
  assert_rejected "xs: [1; 2]\nresult: f' xs"
    "line 2, column 9-line 2, column 14";
  assert_rejected "xs: [1; 2]\nresult: f'[xs; xs]"
    "line 2, column 9-line 2, column 19";
  (* Boolean reduction is supported now, so &/ and |/ over an INTEGER array is
     an ordinary type error (KARD-E2002) rather than the "not supported by the
     current type layer" refusal (KARD-E2213). Still rejected, same span, and
     the reason is now about the operand rather than the operator. *)
  assert_rejected ~code:"KARD-E2002" "xs: [1; 2]\nresult: &/ xs"
    "line 2, column 9-line 2, column 14";
  assert_rejected ~code:"KARD-E2002" "xs: [1; 2]\nresult: |/ xs"
    "line 2, column 9-line 2, column 14";
  assert_rejected "xs: [1; 2]\nresult: +\\ xs"
    "line 2, column 9-line 2, column 14";
  assert_rejected
    ("xs: [1; 2]\ny: [3; 4]\nasset: 0\n"
     ^ "result: align[xs; y; on:asset; missing:0]")
    "line 4, column 9-line 4, column 42"

let test_k1a_alignment_shape_and_pretty _ =
  let source = "aligned: align[x; y; on:asset; missing:0]" in
  let program = parse source in
  assert_equal source (S.pretty program);
  assert_equal source (S.pretty (parse (S.pretty program)));
  match program with
  | [ { S.node = S.Binding { value = { node = S.Alignment alignment; span }; _ }; _ } ] ->
      assert_equal "line 1, column 10-line 1, column 42"
        (S.string_of_span span);
      assert_equal "line 1, column 16-line 1, column 17"
        (S.string_of_span alignment.left.span);
      assert_equal "line 1, column 19-line 1, column 20"
        (S.string_of_span alignment.right.span);
      assert_equal "line 1, column 25-line 1, column 30"
        (S.string_of_span alignment.on.span);
      assert_equal "line 1, column 40-line 1, column 41"
        (S.string_of_span alignment.missing.span)
  | _ -> assert_failure "alignment AST shape"

let assert_k1a_parse_error source message column =
  match S.parse source with
  | Ok _ -> assert_failure ("expected parse error for " ^ source)
  | Error error ->
      assert_equal ~msg:("message for " ^ source) message error.message;
      assert_equal ~msg:("line for " ^ source) ~printer:string_of_int
        1 error.span.start_pos.line;
      assert_equal ~msg:("column for " ^ source) ~printer:string_of_int
        column error.span.start_pos.column

let test_k1a_malformed_forms_are_located _ =
  assert_k1a_parse_error "x: f ' x"
    "function apostrophe must be contiguous with its name" 6;
  assert_k1a_parse_error "x: f'" "expected an expression" 5;
  assert_k1a_parse_error "x: f'[]"
    "generic each argument list must be nonempty" 7;
  assert_k1a_parse_error "x: &/" "expected an expression" 5;
  assert_k1a_parse_error "x: |/" "expected an expression" 5;
  assert_k1a_parse_error "x: +\\" "expected an expression" 5;
  assert_k1a_parse_error "x: align[x; y; nope:asset; missing:0]"
    "expected `on` align label" 16;
  assert_k1a_parse_error "x: align[x; y; on:asset; missing]"
    "expected `:` after align `missing` label" 33;
  assert_k1a_parse_error "x: align[x; y; on:asset; missing:0"
    "expected `]` after align" 34

let test_types_and_dynamic_schema _ =
  let program = checked source in
  let find name =
    List.find_map
      (function
       | T.Checked_binding binding
         when binding.source_binding.node.name.node = name -> Some binding.value.typ
       | _ -> None)
      program
  in
  assert_equal
    (Some (T.Shaped_array (T.String,
       { T.axis = T.Declared_row "authorized"; bound = T.Static (Z.of_int 3) })))
    (find "authorized");
  assert_equal
    (Some (T.Shaped_array (T.Boolean,
       { T.axis = T.Declared_row "authorized";
         bound = T.Static (Z.of_int 3) })))
    (find "signed");
  assert_equal
    (Some (T.Shaped_array (T.Integer,
       { T.axis = T.Declared_row "authorized";
         bound = T.Static (Z.of_int 3) })))
    (find "votes");
  assert_equal (Some (T.Scalar T.Integer)) (find "count");
  assert_equal (Some (T.Scalar T.Boolean)) (find "enough");
  let checked_signers =
    match T.check_expr ~schema:(schema ())
            (match parse "x: tx.signatories" with
             | [ { S.node = S.Binding b; _ } ] -> b.value
             | _ -> assert_failure "projection") with
    | Ok value -> value
    | Error error -> assert_failure (T.string_of_error error)
  in
  match checked_signers.typ with
  | T.Shaped_array (_, { bound = T.Dynamic guard; _ }) ->
      assert_equal "fc03-signers" guard.guard_id;
      assert_equal "tx.signatories length" guard.source
  | _ -> assert_failure "fc03 schema did not update signatories immutably"

let test_ir_sequence_and_format _ =
  let plan =
    match I.lower (checked source) with
    | Ok plan -> plan
    | Error error -> assert_failure (T.string_of_error error)
  in
  assert_equal
    [ "let authorized = constant"; "let signed = membership-each";
      "let votes = bool-to-int-each"; "let count = sum";
      "let enough = greater-equal"; "require" ]
    (I.operation_sequence plan);
  assert_bool "no magic SignerCount spelling"
    (List.for_all
       (fun value ->
         not (contains_sub ~sub:"SignerCount" value)
         && not (contains_sub ~sub:"signer-count" value))
       (I.operation_sequence plan));
  let rendered = List.map I.string_of_operation (I.operations plan) in
  assert_equal rendered
    (List.map I.string_of_operation (I.operations plan));
  List.iter
    (fun value ->
      assert_bool "formatted IR has no SignerCount"
        (not (contains_sub ~sub:"SignerCount" value));
      assert_bool "formatted IR has no signer-count"
        (not (contains_sub ~sub:"signer-count" value)))
    rendered;
  List.iter
    (fun operation ->
      let span = I.span operation in
      assert_bool "real operation span" (span.start_pos.column > 1
                                         || span.start_pos.line > 1))
    (I.operations plan)

let test_wrong_wiring_rejected _ =
  let wrong =
    "authorized: [\"alice\"; \"bob\"]\n\
signed: authorized in tx.signatories\n\
votes: int' signed\n\
count: +/ votes\n\
enough: count >= count\n\
require[\"x\"] enough"
  in
  match T.validate_plan_program ~schema:(schema ()) (parse wrong) with
  | Ok _ -> assert_failure "wrong canonical wiring accepted"
  | Error error -> assert_equal "KARD-E2213" error.code

let test_validation_matrix _ =
  let assert_rejected expected source =
    match T.validate_plan_program ~schema:(schema ()) (parse source) with
    | Ok _ -> assert_failure ("expected " ^ expected)
    | Error error ->
        if error.code <> expected then
          assert_failure (Printf.sprintf "expected %s, got %s"
                            expected error.code)
  in
  assert_rejected "KARD-E2209"
    (String.concat "\n"
       [ "authorized: [\"alice\"; \"alice\"]"; "signed: authorized in tx.signatories";
         "votes: int' signed"; "count: +/ votes"; "enough: count >= 2";
         "require[\"x\"] enough" ]);
  assert_rejected "KARD-E2212"
    (String.concat "\n"
       [ "authorized: [\"alice\"; \"bob\"]"; "signed: authorized in tx.signatories";
         "votes: int' signed"; "count: +/ votes"; "enough: count >= 4";
         "require[\"x\"] enough" ]);
  assert_rejected "KARD-E2212"
    (String.concat "\n"
       [ "authorized: [\"alice\"; \"bob\"]"; "signed: authorized in tx.signatories";
         "votes: int' signed"; "count: +/ votes"; "enough: count >= -1";
         "require[\"x\"] enough" ]);
  assert_rejected "KARD-E2203"
    (String.concat "\n"
       [ "authorized: [\"alice\"; \"bob\"]"; "signed: authorized in tx.signatories";
         "votes: int' signed"; "count: +/ votes"; "enough: count >= 2" ]);
  assert_rejected "KARD-E2204"
    (source ^ "\nrequire[\"again\"] enough")

let test_large_threshold_parse _ =
  match S.parse "n: 1234567890123456789012345678901234567890" with
  | Ok [ { S.node = S.Binding binding; _ } ] ->
      assert_equal
        (Z.of_string "1234567890123456789012345678901234567890")
        (match binding.value.node with
         | S.Integer_literal value -> value
         | _ -> assert_failure "not an integer")
  | Ok _ -> assert_failure "large integer parse"
  | Error error -> assert_failure (S.string_of_parse_error error)

let runtime signers =
  let payload =
    List.map (fun signer ->
      R.Payment_key_hash (Cabol_kernel.Types.Pub_key_hash.of_string signer))
      signers
  in
  match R.bounded_array ~element:T.Payment_key_hash ~axis:T.Signer
          ~bound:(T.Dynamic { guard_id = "fc03-signers";
                              source = "tx.signatories length";
                              maximum = Z.of_int 3 }) payload with
  | Error error -> assert_failure (R.string_of_error error)
  | Ok signers ->
  match R.of_bindings [ ([ "tx"; "signatories" ], signers) ] with
  | Ok environment -> environment
  | Error error -> assert_failure (R.string_of_error error)

let test_reference_accept_reject_and_dynamic_guard _ =
  let plan =
    match I.lower (checked source) with
    | Ok plan -> plan
    | Error error -> assert_failure (T.string_of_error error)
  in
  (match I.evaluate (runtime [ "alice"; "bob"; "unknown" ]) plan with
   | Ok { R.decision = R.Accepted; bindings } ->
       let find name =
         List.find_opt (fun binding -> binding.R.name = name) bindings
       in
       let expected_axis = T.Declared_row "authorized" in
       let expected_bound = T.Static (Z.of_int 3) in
       (match find "signed", find "votes" with
        | ( Some { R.value = R.Array signed; _ },
            Some { R.value = R.Array votes; _ } ) ->
            assert_equal expected_axis signed.axis;
            assert_equal expected_bound signed.bound;
            assert_equal T.Boolean signed.element;
            assert_equal expected_axis votes.axis;
            assert_equal expected_bound votes.bound;
            assert_equal T.Integer votes.element
        | _ -> assert_failure "missing signed/votes intermediate arrays")
   | Ok _ -> assert_failure "authorized pair should accept"
   | Error error -> assert_failure (R.string_of_error error));
  (match I.evaluate (runtime [ "alice" ]) plan with
   | Ok { R.decision = R.Rejected _; _ } -> ()
   | Ok _ -> assert_failure "single signer should reject"
   | Error error -> assert_failure (R.string_of_error error));
  (match I.evaluate (runtime [ "unrelated"; "unknown" ]) plan with
   | Ok { R.decision = R.Rejected _; _ } -> ()
   | Ok _ -> assert_failure "unrelated signers should reject"
   | Error error -> assert_failure (R.string_of_error error));
  let overflow =
    R.Array {
      element = T.Payment_key_hash; axis = T.Signer;
      bound = T.Dynamic { guard_id = "fc03-signers";
                          source = "tx.signatories length";
                          maximum = Z.of_int 3 };
      payload =
        List.init 4 (fun index ->
          R.Payment_key_hash
            (Cabol_kernel.Types.Pub_key_hash.of_string (string_of_int index)));
    }
  in
  match R.of_bindings [ ([ "tx"; "signatories" ], overflow) ] with
  | Error error -> assert_failure (R.string_of_error error)
  | Ok environment ->
      (match I.evaluate environment plan with
       | Ok _ -> assert_failure "dynamic guard overflow accepted"
       | Error error ->
           assert_equal "KARD-E2113" error.code;
           assert_bool "guard id retained"
             (contains_sub ~sub:"fc03-signers" error.message);
           assert_bool "guard source retained"
             (contains_sub ~sub:"tx.signatories length" error.message))

let decision_equal left right =
  match left, right with
  | R.Accepted, R.Accepted -> true
  | R.Rejected left, R.Rejected right ->
      left.message = right.message && left.span = right.span
  | _ -> false

let test_ir_reference_differential _ =
  let plan =
    match I.lower (checked source) with
    | Ok plan -> plan
    | Error error -> assert_failure (T.string_of_error error)
  in
  List.iter
    (fun signers ->
      let environment = runtime signers in
      let reference = R.eval_checked_program_result environment (I.checked_program plan) in
      let ir = I.evaluate environment plan in
      match reference, ir with
      | Ok reference, Ok ir ->
          assert_bool "IR and reference decisions differ"
           (decision_equal reference.decision ir.decision)
      | Error reference, Error ir ->
          assert_equal reference.code ir.code;
          assert_equal reference.span ir.span
      | _ -> assert_failure "IR and reference result shapes differ")
    [ [ "alice"; "bob"; "unknown" ]; [ "alice" ]; [ "unrelated" ] ];
  let overflow =
    R.Array {
      element = T.Payment_key_hash; axis = T.Signer;
      bound = T.Dynamic { guard_id = "fc03-signers";
                         source = "tx.signatories length";
                         maximum = Z.of_int 3 };
      payload =
        List.init 4 (fun index ->
          R.Payment_key_hash
           (Cabol_kernel.Types.Pub_key_hash.of_string (string_of_int index)));
    }
  in
  let environment =
    match R.of_bindings [ ([ "tx"; "signatories" ], overflow) ] with
    | Ok environment -> environment
    | Error error -> assert_failure (R.string_of_error error)
  in
  let run () =
    match I.evaluate environment plan with
    | Error error -> error
    | Ok _ -> assert_failure "overflow accepted"
  in
  let first = run () in
  let second = run () in
  assert_equal "KARD-E2113" first.code;
  assert_equal first.code second.code;
  assert_equal first.span second.span;
  assert_equal first.message second.message

let assert_lower_rejected source =
  match I.lower (checked ~use_schema:false source) with
  | Ok _ -> assert_failure "plain checked miswire accepted by lower"
  | Error _ -> ()

let test_lower_rejects_each_canonical_link _ =
  let cases =
    [ "signed: authorized in tx.signatories", "signed: authorized_alt in tx.signatories";
      "votes: int' signed", "votes: int' signed_alt";
      "count: +/ votes", "count: other_count";
      "enough: count >= 2", "enough: count >= count";
      "require[\"at least two authorized signers\"] enough",
      "require[\"at least two authorized signers\"] enough_alt" ]
  in
  List.iter
    (fun (old, value) ->
      let source =
        let lines = String.split_on_char '\n' source in
        let changed =
          List.map (fun line -> if line = old then value else line) lines
        in
        let extras =
          match old with
          | "signed: authorized in tx.signatories" ->
              [ "authorized_alt: [\"carol\"; \"dave\"]" ]
          | "votes: int' signed" ->
              [ "signed_alt: authorized in tx.signatories" ]
          | "count: +/ votes" -> [ "other_count: +/ votes" ]
          | "require[\"at least two authorized signers\"] enough" ->
              [ "enough_alt: count >= 2" ]
          | _ -> []
        in
        let rec split_last = function
          | [] -> ([], [])
          | [ last ] -> ([], [ last ])
          | head :: rest ->
              let before, last = split_last rest in
              (head :: before, last)
        in
        let before, last = split_last changed in
        String.concat "\n" (before @ extras @ last)
      in
      match I.lower (checked ~use_schema:false source) with
      | Ok _ -> assert_failure "plain checked miswire accepted by lower"
      | Error _ -> ())
    cases;
  assert_lower_rejected
    (source ^ "\nrequire[\"repeated\"] enough");
  assert_lower_rejected
    ("authorized: [\"alice\"; \"bob\"]\n\
      signed: authorized in tx.signatories\n\
      votes: int' signed\n\
      count: +/ votes\n\
      enough: count >= 2\n\
      require[\"x\"] enough\n\
      tail: [\"later\"]")

let test_checked_plan_shape_errors _ =
  let assert_error expected text =
    match T.validate_plan_program ~schema:(schema ()) (parse text) with
    | Ok _ -> assert_failure ("expected " ^ expected)
    | Error error -> assert_equal expected error.code
  in
  assert_error "KARD-E2203"
    "authorized: [\"alice\"]\n\
     signed: authorized in tx.signatories\n\
     votes: int' signed\n\
     count: +/ votes\n\
     enough: count >= 1";
  (match S.parse
     "authorized: [\"alice\"]\n\
      require[] authorized" with
   | Ok _ -> assert_failure "empty require message accepted"
   | Error error ->
       assert_equal "require message must be a nonempty string" error.message);
  assert_error "KARD-E2206"
    "authorized: [\"alice\"]\n\
     signed: authorized in tx.signatories\n\
     votes: int' signed\n\
     count: +/ votes\n\
     enough: count >= 1\n\
     require[\"x\"] count";
  assert_error "KARD-E2205"
    (source ^ "\ntail: [\"later\"]")

let test_lower_missing_canonical_binding _ =
  let missing =
    String.concat "\n"
      (List.filter
         (fun line ->
           line <> "enough: count >= 2"
           && line <> "require[\"at least two authorized signers\"] enough")
         (String.split_on_char '\n' source))
    ^ "\nrequire[\"x\"] signed"
  in
  match I.lower (checked ~use_schema:false missing) with
  | Ok _ -> assert_failure "missing canonical binding accepted"
  | Error _ -> ()

let test_cycle_and_unknown_determinism _ =
  let assert_error source expected =
    let run () =
      match T.check_program (parse source) with
      | Ok _ -> assert_failure "invalid dependency accepted"
      | Error error -> error
    in
    let first = run () in
    let second = run () in
    assert_equal expected first.code;
    assert_equal first.span second.span;
    assert_equal first.message second.message
  in
  assert_error "a: a\nrequire[\"x\"] a" "KARD-E2008";
  assert_error "a: b\nb: a\nrequire[\"x\"] a" "KARD-E2008";
  assert_error "a: missing\nrequire[\"x\"] a" "KARD-E2001"

let test_unbounded_axis_type_and_each_fail_closed _ =
  let unbounded =
    match T.check_program (parse source) with
    | Ok _ -> assert_failure "unbounded signer vector membership accepted"
    | Error error -> error
  in
  assert_equal "KARD-E2014" unbounded.code;
  (match S.parse
     "authorized: [\"alice\"]\nsigned: foo' authorized\nrequire[\"x\"] signed"
   with
   | Error error -> assert_failure (S.string_of_parse_error error)
   | Ok program ->
       (match T.check_program program with
        | Ok _ -> assert_failure "unsupported each type-checked"
        | Error error ->
            assert_equal "KARD-E2213" error.code;
            assert_equal 2 error.span.start_pos.line));
  let checked_plan = checked source in
  let plan =
    match I.lower checked_plan with
    | Ok plan -> plan
    | Error error -> assert_failure (T.string_of_error error)
  in
  let wrong_axis =
    R.Array
      { element = T.Payment_key_hash; axis = T.Asset;
        bound = T.Dynamic
          { guard_id = "fc03-signers"; source = "tx.signatories length";
            maximum = Z.of_int 3 };
        payload = [] }
  in
  let wrong_type =
    R.Array
      { element = T.String; axis = T.Signer;
        bound = T.Dynamic
          { guard_id = "fc03-signers"; source = "tx.signatories length";
            maximum = Z.of_int 3 };
        payload = [] }
  in
  let evaluate_bad expected runtime =
    let environment =
      match R.of_bindings [ ([ "tx"; "signatories" ], runtime) ] with
      | Ok environment -> environment
      | Error error -> assert_failure (R.string_of_error error)
    in
    match I.evaluate environment plan with
    | Ok _ -> assert_failure ("expected " ^ expected)
    | Error error -> assert_equal expected error.code
  in
  evaluate_bad "KARD-E2104" wrong_axis;
  evaluate_bad "KARD-E2103" wrong_type

let test_int_each_rejects_malformed_runtime_cell _ =
  let span =
    { S.start_pos = { line = 1; column = 1 };
      end_pos = { line = 1; column = 4 } }
  in
  let shape =
    { T.axis = T.Declared_row "bad"; bound = T.Static Z.one }
  in
  let operand =
    { T.source = { S.node = S.Name "bad"; span };
      typ = T.Shaped_array (T.Boolean, shape);
      form = T.Checked_name "bad" }
  in
  let expression =
    { T.source = { S.node = S.Int_each operand.source; span };
      typ = T.Shaped_array (T.Integer, shape);
      form = T.Checked_int_each operand }
  in
  let malformed =
    R.Array
      { element = T.Boolean; axis = shape.axis; bound = shape.bound;
        payload = [ R.Integer Z.one ] }
  in
  let environment =
    match R.of_bindings [ ([ "bad" ], malformed) ] with
    | Ok environment -> environment
    | Error error -> assert_failure (R.string_of_error error)
  in
  match R.eval_checked_expr environment expression with
  | Ok _ -> assert_failure "malformed Boolean cell was coerced"
  | Error error -> assert_equal "KARD-E2103" error.code

let suite =
  "karda array ir" >::: [
    "parse pretty spans" >:: test_parse_pretty_spans;
    "K1A generic each parses" >:: test_k1a_generic_each_parses;
    "K1A generic each shape and pretty" >:: test_k1a_generic_each_shape_and_pretty;
    "K1A specialized each nodes remain" >:: test_k1a_specialized_each_nodes_remain;
    "K1A reductions and scan" >:: test_k1a_reductions_and_scan;
    "K1A type layer rejects syntax-only forms"
      >:: test_k1a_type_layer_rejects_syntax_only_forms;
    "K1A alignment shape and pretty" >:: test_k1a_alignment_shape_and_pretty;
    "K1A malformed forms located" >:: test_k1a_malformed_forms_are_located;
    "types and dynamic schema" >:: test_types_and_dynamic_schema;
    "IR sequence and format" >:: test_ir_sequence_and_format;
    "wrong wiring" >:: test_wrong_wiring_rejected;
    "validation matrix" >:: test_validation_matrix;
    "large threshold" >:: test_large_threshold_parse;
    "reference accept reject guard" >:: test_reference_accept_reject_and_dynamic_guard;
    "IR reference differential" >:: test_ir_reference_differential;
    "lower rejects canonical links" >:: test_lower_rejects_each_canonical_link;
    "checked plan shape errors" >:: test_checked_plan_shape_errors;
    "lower missing binding" >:: test_lower_missing_canonical_binding;
    "cycle and unknown determinism" >:: test_cycle_and_unknown_determinism;
    "unbounded axis type each fail closed"
      >:: test_unbounded_axis_type_and_each_fail_closed;
    "int each malformed runtime" >:: test_int_each_rejects_malformed_runtime_cell;
  ]

let () = run_test_tt_main suite
