open OUnit2

module S = Cabol_karda.Karda.Syntax

let span =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let located node = { S.node; span }
let name value = located value
let string value = located (S.String_literal value)
let integer value = located (S.Integer_literal (Z.of_int value))
let variable value = located (S.Name value)

type sexpr =
  | String of string
  | Integer of string
  | Array of sexpr list
  | Name of string
  | Projection of string list
  | Int_each of sexpr
  | Credential_each of sexpr
  | Lovelace_of of sexpr
  | Sha256_of of sexpr
  | Generic_each of string * sexpr list
  | Equality_each of sexpr * sexpr
  | Mask_where of sexpr * sexpr
  | Membership of sexpr * sexpr
  | Reduction of string * sexpr
  | Scan of sexpr
  | Alignment of sexpr * sexpr * sexpr * sexpr
  | Greater_equal of sexpr * sexpr
  | Greater_than of sexpr * sexpr
  | Mul of sexpr * sexpr
  | Div of sexpr * sexpr
  | Mod of sexpr * sexpr
  | Boolean_and of sexpr * sexpr
  | Boolean_or of sexpr * sexpr
  | Lookup of sexpr * sexpr * sexpr option
  | View of string * string * string list

type sstatement =
  | Purpose of string
  | Params of string list
  | Binding of string * sexpr
  | Require of string * sexpr
  | Require_always_accept of string

let rec semantic expression =
  match expression.S.node with
  | S.String_literal value -> String value
  | S.Integer_literal value -> Integer (Z.to_string value)
  | S.Array_literal values -> Array (List.map semantic values)
  | S.Name value -> Name value
  | S.Projection path -> Projection path
  | S.Int_each value -> Int_each (semantic value)
  | S.Credential_each value -> Credential_each (semantic value)
  | S.Lovelace_of value -> Lovelace_of (semantic value)
  | S.Sha256_of value -> Sha256_of (semantic value)
  | S.Generic_each (function_name, values) ->
      Generic_each (function_name.S.node, List.map semantic values)
  | S.Equality_each (left, right) -> Equality_each (semantic left, semantic right)
  | S.Mask_where (source, mask) -> Mask_where (semantic source, semantic mask)
  | S.Membership (left, right) -> Membership (semantic left, semantic right)
  | S.Reduction (kind, value) ->
      let kind = match kind with S.Sum -> "sum" | S.All -> "all" | S.Any -> "any" in
      Reduction (kind, semantic value)
  | S.Scan value -> Scan (semantic value)
  | S.Alignment { left; right; on; missing } ->
      Alignment (semantic left, semantic right, semantic on, semantic missing)
  | S.Greater_equal (left, right) -> Greater_equal (semantic left, semantic right)
  | S.Greater_than (left, right) -> Greater_than (semantic left, semantic right)
  | S.Mul (left, right) -> Mul (semantic left, semantic right)
  | S.Div (left, right) -> Div (semantic left, semantic right)
  | S.Mod (left, right) -> Mod (semantic left, semantic right)
  | S.Boolean_and (left, right) -> Boolean_and (semantic left, semantic right)
  | S.Boolean_or (left, right) -> Boolean_or (semantic left, semantic right)
  | S.Value_view view ->
      View
        ( view.S.view_domain.S.node,
          view.S.view_key.S.node,
          List.map
            (fun (arg : S.view_arg S.located) ->
               match arg.node with
               | S.View_script_symbol -> "`script"
               | S.View_hex_arg (value, _) -> value
               (* WO D-K datum-view arguments mirror their spellings the
                  same way the pre-existing forms do (raw argument text). *)
               | S.View_int_arg (value, _) -> Z.to_string value
               | S.View_type_arg (value, _) -> "`" ^ value)
            view.S.view_args )
  | S.Lookup (source, key, default) ->
      Lookup (semantic source, semantic key, Option.map semantic default)

let semantic_statement statement =
  match statement.S.node with
  | S.Purpose purpose -> Purpose (S.source_purpose_name purpose.S.node)
  | S.Binding { name; value } -> Binding (name.S.node, semantic value)
  | S.Require { message; predicate } -> Require (message.S.node, semantic predicate)
  | S.Require_always_accept message -> Require_always_accept message.S.node
  | S.Params names ->
      Params (List.map (fun (n : string S.located) -> n.S.node) names)

let semantic_program program = List.map semantic_statement program

let binding binding_name value =
  located (S.Binding { name = name binding_name; value })

let require message predicate =
  located (S.Require { message = located message; predicate })

let parse source =
  match S.parse source with
  | Ok program -> program
  | Error error -> assert_failure (S.string_of_parse_error error)

let assert_round_trip expression =
  let program = [ binding "value" expression ] in
  let source = S.serialize program in
  let reparsed = parse source in
  assert_equal ~printer:(fun _ -> source)
    (semantic_program program) (semantic_program reparsed);
  assert_equal ~printer:(fun value -> value) source (S.serialize reparsed);
  assert_equal source (S.pretty program)

let assert_program_round_trip program =
  let source = S.serialize program in
  let reparsed = parse source in
  assert_equal ~printer:(fun _ -> source)
    (semantic_program program) (semantic_program reparsed);
  assert_equal ~printer:(fun value -> value) source (S.serialize reparsed);
  match S.format_source source with
  | Ok formatted -> assert_equal source formatted
  | Error error -> assert_failure (S.string_of_parse_error error)

let test_all_public_expressions_round_trip _ =
  let x = variable "x" in
  let y = variable "y" in
  let expressions =
    [ located (S.String_literal "");
      string "quote \" and slash \\";
      integer (-123456789);
      located (S.Array_literal [ string "a"; string "b" ]);
      located (S.Array_literal [ integer 1; integer 2 ]);
      variable "_x9";
      located (S.Projection [ "datum"; "field" ]);
      located (S.Int_each x);
      located (S.Int_each (located (S.Credential_each (variable "credential"))));
      located (S.Credential_each (located (S.Projection [ "tx"; "outputs"; "address" ])));
      located (S.Lovelace_of y);
      located (S.Generic_each (name "f", [ x ]));
      located (S.Generic_each
                 (name "f", [ located (S.Generic_each
                                          (name "g", [ located (S.Array_literal
                                                                    [ integer 1; integer 2 ]) ])) ]));
      located (S.Generic_each (name "f", [ x; y ]));
      located (S.Generic_each (name "f", [ located (S.Array_literal [ integer 1; integer 2 ]) ]));
      located (S.Equality_each (x, y));
      located (S.Mask_where (x, y));
      located (S.Membership (x, y));
      located (S.Reduction (S.Sum, x));
      located (S.Reduction (S.All, x));
      located (S.Reduction (S.Any, x));
      located (S.Scan x);
      located (S.Reduction (S.Sum,
                            located (S.Scan (located (S.Reduction (S.Any, x))))));
      located (S.Alignment { left = x; right = y; on = variable "asset";
                             missing = integer 0 });
      located (S.Greater_equal (x, integer 2));
      located (S.Greater_than (x, integer 2));
      located (S.Boolean_and (x, y));
      located (S.Boolean_or (x, y));
      located (S.Lookup (x, y, None));
      located (S.Lookup (x, y, Some (integer 0))) ]
  in
  List.iter assert_round_trip expressions

let test_equal_precedence_and_mixed_nesting _ =
  let a = variable "a" and b = variable "b" and c = variable "c" in
  let binary make =
    [ make (make a b) c; make a (make b c) ]
  in
  List.iter assert_round_trip
    (binary (fun left right -> located (S.Boolean_or (left, right)))
     @ binary (fun left right -> located (S.Boolean_and (left, right)))
     @ binary (fun left right -> located (S.Mask_where (left, right)))
     @ binary (fun left right -> located (S.Greater_equal (left, right)))
     @ binary (fun left right -> located (S.Greater_than (left, right)))
     @ binary (fun left right -> located (S.Equality_each (left, right)))
     @ binary (fun left right -> located (S.Membership (left, right)))
     @ [ located (S.Boolean_or
                   (located (S.Boolean_and (a, b)),
                    located (S.Mask_where (c, a))));
         located (S.Reduction (S.Sum, located (S.Membership (a, b))));
         located (S.Membership (located (S.Reduction (S.Any, a)), b));
         located (S.Int_each (located (S.Boolean_or (a, b))));
         located (S.Generic_each (name "f",
                                  [ located (S.Boolean_and (a, b)); c ])) ])

let test_generic_each_array_argument_is_distinct _ =
  let array_argument = located (S.Array_literal [ integer 1; integer 2 ]) in
  let one_argument = located (S.Generic_each (name "f", [ array_argument ])) in
  let two_arguments = located (S.Generic_each (name "f", [ integer 1; integer 2 ])) in
  let one_source = S.serialize [ binding "one" one_argument ] in
  let two_source = S.serialize [ binding "two" two_arguments ] in
  assert_equal "one: f'([1; 2])" one_source;
  assert_equal "two: f'[1; 2]" two_source;
  assert_equal [ Generic_each ("f", [ Array [ Integer "1"; Integer "2" ] ]) ]
    (match semantic_program (parse one_source) with
     | [ Binding (_, value) ] -> [ value ] | _ -> []);
  assert_equal [ Generic_each ("f", [ Integer "1"; Integer "2" ]) ]
    (match semantic_program (parse two_source) with
     | [ Binding (_, value) ] -> [ value ] | _ -> []);
  assert_bool "the semantic shapes must differ"
    (semantic one_argument <> semantic two_arguments)

let assert_invalid expected thunk =
  match
    try thunk (); None with
    | Invalid_argument message -> Some message
  with
  | Some message -> assert_equal expected message
  | None -> assert_failure "expected Invalid_argument"

let invalid_program expression = [ binding "x" expression ]

let test_unrepresentable_shapes_are_rejected _ =
  let invalid message expression =
    assert_invalid ("Karda.Syntax.serialize: " ^ message)
      (fun () -> ignore (S.serialize (invalid_program expression)))
  in
  invalid "array literals must be nonempty" (located (S.Array_literal []));
  invalid
    "array literal elements must be homogeneous strings, integers, or names bound to those scalar types"
    (located (S.Array_literal [ string "x"; integer 1 ]));
  assert_equal "x: [x]"
    (S.serialize (invalid_program (located (S.Array_literal [ variable "x" ]))));
  invalid
    "array literal elements must be homogeneous strings, integers, or names bound to those scalar types"
    (located
       (S.Array_literal [ located (S.Projection [ "tx"; "signatories" ]) ]));
  invalid "generic each argument list must be nonempty"
    (located (S.Generic_each (name "f", [])));
  invalid "lookup default must be an integer literal"
    (located (S.Lookup (variable "x", variable "y", Some (string "no"))));
  invalid "projection paths must contain at least two identifiers"
    (located (S.Projection []));
  invalid "projection paths must contain at least two identifiers"
    (located (S.Projection [ "x" ]));
  invalid "projection path components must be a lexer-valid identifier"
    (located (S.Projection [ "x"; "in" ]));
  invalid "names must be a lexer-valid identifier" (located (S.Name ""));
  invalid "names must be a lexer-valid identifier" (located (S.Name "where"));
  assert_invalid "Karda.Syntax.serialize: binding names must be a lexer-valid identifier"
    (fun () -> ignore (S.serialize [ binding "" (integer 1) ]));
  assert_invalid "Karda.Syntax.serialize: binding names must be a lexer-valid identifier"
    (fun () -> ignore (S.serialize [ binding "in" (integer 1) ]));
  invalid "generic each function names must be a lexer-valid identifier"
    (located (S.Generic_each (name "", [ variable "x" ])));
  invalid "generic each function names must be a lexer-valid identifier"
    (located (S.Generic_each (name "where", [ variable "x" ])));
  invalid "generic each function names cannot be specialized each names"
    (located (S.Generic_each (name "int", [ variable "x" ])));
  assert_invalid "Karda.Syntax.serialize: require messages must be nonempty strings"
    (fun () -> ignore (S.serialize [ require "" (variable "x") ]));
  invalid "string literals must not contain source newlines"
    (located (S.String_literal "line\nbreak"));
  assert_invalid "Karda.Syntax.serialize: require messages must not contain source newlines"
    (fun () -> ignore (S.serialize [ require "line\nbreak" (variable "x") ]));
  invalid "bare `credential` is not representable in ordinary expression context"
    (variable "credential");
  invalid "bare leading `credential` is not representable in ordinary expression context"
    (located (S.Projection [ "credential"; "field" ]));
  assert_invalid "Karda.Syntax.serialize: bare `credential` is not representable in ordinary expression context"
    (fun () -> ignore (S.serialize [ binding "f" (located (S.Generic_each
      (name "f", [ variable "credential"; integer 1 ]))) ]));
  assert_invalid "Karda.Syntax.serialize: duplicate binding name `x`"
    (fun () -> ignore (S.serialize [ binding "x" (integer 1); binding "x" (integer 2) ]))

let test_empty_program_and_string_escaping _ =
  assert_equal "" (S.serialize []);
  assert_equal [] (parse (S.serialize []));
  assert_round_trip (located (S.String_literal ""));
  let value = String.concat ""
      [ "quote "; String.make 1 (Char.chr 34); " and slash ";
        String.make 1 (Char.chr 92) ]
  in
  let output = S.serialize [ binding "x" (string value) ] in
  assert_bool "quotes and backslashes must be escaped" (String.contains output '\\')

let test_carriage_return_round_trips _ =
  assert_round_trip (string "a\rb");
  assert_round_trip (located (S.Array_literal [ string "a\rb"; string "c" ]));
  let message = String.concat ""
      [ "require "; String.make 1 (Char.chr 34); " and slash ";
        String.make 1 (Char.chr 92); "\r" ]
  in
  assert_program_round_trip
    [ require message (located (S.Boolean_and
        (variable "ok", located (S.Greater_equal (variable "total", integer 2))))) ]

let test_program_require_round_trip_is_semantic _ =
  let message = String.concat ""
      [ "check "; String.make 1 (Char.chr 34); "quoted";
        String.make 1 (Char.chr 92); "\r" ]
  in
  let program =
    [ binding "total" (located (S.Reduction (S.Sum,
          located (S.Scan (located (S.Array_literal [ integer 1; integer 2 ]))))));
      require message (located (S.Greater_equal (variable "total", integer 2))) ]
  in
  assert_program_round_trip program

let test_identifier_boundary _ =
  let program = parse "requirement: 1\n_x9: requirement" in
  assert_equal "requirement: 1\n_x9: requirement" (S.serialize program)

let test_require_reserved_binding_diagnostic _ =
  match S.parse "require: 1" with
  | Ok _ -> assert_failure "reserved require binding unexpectedly parsed"
  | Error error ->
      assert_equal "expected `[` after `require`" error.message;
      assert_equal { S.start_pos = { line = 1; column = 8 };
                      end_pos = { line = 1; column = 8 } } error.span

let test_primary_credential_contexts _ =
  assert_program_round_trip
    [ binding "int_credential"
        (located (S.Int_each (variable "credential")));
      binding "credential_credential"
        (located (S.Credential_each (variable "credential")));
      binding "generic_credential"
        (located (S.Generic_each (name "f", [ variable "credential" ]))) ]

let assert_same_error source =
  match S.parse source, S.format_source source with
  | Error first, Error second -> assert_equal first second
  | _ -> assert_failure "format_source changed a parse error"

let test_format_source_preserves_structured_errors _ =
  assert_same_error "ok: 1\nbad: @\nnext: 2";
  assert_same_error "ok: 1\nrequire[\"x\"]\nnext: 2";
  match S.format_source "  x: 1\n  y: 2" with
  | Ok output -> assert_equal "x: 1\ny: 2" output
  | Error error -> assert_failure (S.string_of_parse_error error)

let test_simultaneous_domain_contention _ =
  let source =
    "xs: [1; 2; 3]\n\
     signed: xs in tx`signatories\n\
     selected: xs where signed\n\
     total: +/ selected\n\
     ok: total >= 2\n\
     final: (ok & (tx`validity`from >= datum`deadline)) | (total = 3)\n\
     require[\"stable\"] final"
  in
  let program = parse source in
  let workers = 4 in
  let iterations = 100 in
  let ready = Atomic.make 0 in
  let go = Atomic.make false in
  let worker index =
    ignore (Atomic.fetch_and_add ready 1);
    while not (Atomic.get go) do Domain.cpu_relax () done;
    let rec loop count output =
      if count = 0 then output
      else
        let serialized = S.serialize program in
        ignore (parse serialized);
        loop (count - 1) serialized
    in
    (index, loop iterations "")
  in
  let domains = Array.init workers (fun index -> Domain.spawn (fun () -> worker index)) in
  while Atomic.get ready <> workers do Domain.cpu_relax () done;
  Atomic.set go true;
  let outputs = Array.to_list (Array.map Domain.join domains) in
  match outputs with
  | [] -> assert_failure "no contention workers"
  | (_, first) :: rest ->
      List.iter (fun (_, output) -> assert_equal first output) rest

let suite =
  "karda serializer core" >::: [
    "all public expressions round trip" >:: test_all_public_expressions_round_trip;
    "equal precedence and mixed nesting" >:: test_equal_precedence_and_mixed_nesting;
    "generic each array argument distinction" >:: test_generic_each_array_argument_is_distinct;
    "unrepresentable shapes rejected" >:: test_unrepresentable_shapes_are_rejected;
    "empty program and string escaping" >:: test_empty_program_and_string_escaping;
    "carriage return round trips" >:: test_carriage_return_round_trips;
    "program require semantic round trip" >:: test_program_require_round_trip_is_semantic;
    "identifier boundary" >:: test_identifier_boundary;
    "reserved require binding diagnostic" >:: test_require_reserved_binding_diagnostic;
    "primary credential contexts" >:: test_primary_credential_contexts;
    "format_source structured errors" >:: test_format_source_preserves_structured_errors;
    "simultaneous domain contention" >:: test_simultaneous_domain_contention;
  ]

let () = run_test_tt_main suite
