open OUnit2

open Cabol_adabasic

(* Lane 99 r8 (class (iii)): the evaluation-semantics entry. These sources
   test LET / IF / IN / enum / arithmetic evaluation through [Basic_eval];
   several spell uncompilable bodies (public check refuses them with
   compile's E2401 triple), so they typecheck without the route-admission
   step instead of claiming public-check acceptance. *)
let source_checked source =
  match Basic_check.check_source_for_eval ~filename:"basic-eval.abas" source with
  | Ok contract -> contract
  | Error error -> assert_failure (Basic_check.error_to_string error)

let eval source value =
  Basic_eval.evaluate_validator (source_checked source) ~validator:"v" value

let assert_accepted = function
  | Ok { Basic_eval.decision = Basic_eval.Accepted; _ } -> ()
  | Ok { decision = Basic_eval.Rejected message; _ } ->
      assert_failure ("expected acceptance, got rejection: " ^ message)
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let assert_rejected expected = function
  | Ok { Basic_eval.decision = Basic_eval.Rejected message; _ } ->
      assert_equal expected message
  | Ok _ -> assert_failure "expected rejection"
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let assert_error_code expected = function
  | Error error -> assert_equal expected error.Basic_eval.code
  | Ok _ -> assert_failure ("expected evaluator error " ^ expected)

let int n = Basic_eval.Integer (Z.of_int n)

let test_a3c_calls_and_trace _ =
  let source =
    "CONTRACT C\n\
     TARGET Cardano.PlutusV3\n\
     FUNCTION Add(left AS Integer, right AS Integer) AS Integer\n\
     RETURN left + right\n\
     END FUNCTION\n\
     FUNCTION Twice(value AS Integer) AS Integer\n\
     RETURN add(value, value)\n\
     END FUNCTION\n\
     VALIDATOR V\n\
     SPENDING CONTEXT Ctx\n\
     REQUIRE tWiCe(3) = 6\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let first = eval source [] in
  assert_accepted first;
  let second = eval source [] in
  assert_equal first second;
  match first with
  | Ok { trace; _ } ->
      ignore trace;
      assert_equal
        [ "enter:Twice"; "enter:Add"; "return:Add"; "return:Twice";
          "s0:require-continue"; "s1:accept" ]
        (match second with
         | Ok { trace; _ } ->
             List.map
               (function
                 | Basic_eval.Statement { id; label; _ } ->
                     Printf.sprintf "s%d:%s" id label
                 | Basic_eval.Function_enter { name; _ } -> "enter:" ^ name
                 | Basic_eval.Function_return { name; _ } -> "return:" ^ name)
               trace
         | Error _ -> [])
        ~printer:(String.concat ",")
  | Error _ -> assert_failure "trace test unexpectedly failed"

let test_require_and_exact_injection _ =
  let source =
    "CONTRACT C\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     PARAMETER Flag AS Boolean\n\
     REQUIRE flag\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  assert_rejected Basic_eval.require_failed_message
    (eval source [ Basic_eval.Boolean false ]);
  assert_accepted (eval source [ Basic_eval.Boolean true ]);
  assert_error_code Basic_eval.invalid_injected_value
    (eval source [ int 1 ])

let test_arithmetic_and_division_error _ =
  let source =
    "CONTRACT C\n\
     TARGET Cardano.PlutusV3\n\
     FUNCTION Calc() AS Integer\n\
     RETURN -7 + +3 * 4 / 2\n\
     END FUNCTION\n\
     VALIDATOR V\n\
     SPENDING CONTEXT Ctx\n\
     REQUIRE Calc() = -1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  assert_accepted (eval source []);
  (* W2 da/ma lanes: a LITERAL zero divisor is now a check-time error
     (ABAS-E2278, the M-A ruling: static zero divisors refuse when
     detectable), so the runtime guard is exercised through a zero the
     checker cannot see — a FUNCTION PARAMETER bound to 0 by the caller.
     The test's intent (runtime divide_by_zero) is preserved. *)
  let runtime_division_by_zero =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "FUNCTION Bad(n AS Integer) AS Integer"; "RETURN 1 / n"; "END FUNCTION";
        "VALIDATOR V"; "SPENDING CONTEXT Ctx"; "REQUIRE Bad(0) = 0"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_error_code Basic_eval.divide_by_zero (eval runtime_division_by_zero [])

let span =
  let position =
    { Syntax.filename = "handcrafted.abas"; line = 1; column = 1 }
  in
  { Syntax.start = position; stop = position }

let typ_ref name = { Basic_core.name; span }

let expr typ node : Basic_core.expr = { Basic_core.node; typ; span }

let statement id node : Basic_core.statement = { id; span; node }

let binding name typ kind : Basic_core.binding =
  { declared_name = name; typ; kind; span; origin = Basic_core.Origin_dynamic }

let hand_contract ?(types = []) ?(functions = []) parameters body =
  { Basic_core.name = "Hand";
    target = Basic_core.PlutusV3;
    type_declarations = types;
    functions;
    validators =
      [ { name = "V"; purpose = Some Basic_core.Spending; parameters; context = None; body; span } ];
    span }

let test_dim_assignment_and_immutable_fail_closed _ =
  let x = binding "x" Basic_core.Integer Basic_core.Dim in
  let x_name = expr Basic_core.Integer (Basic_core.Name x) in
  let body =
    [ statement 0 (Basic_core.Declare x);
      statement 1 (Basic_core.Assign (x, expr Basic_core.Integer (Basic_core.Int (Z.of_int 7))));
      statement 2
        (Basic_core.Require
           (expr Basic_core.Boolean
              (Basic_core.Binary
                 (Basic_core.Equal, x_name,
                  expr Basic_core.Integer (Basic_core.Int (Z.of_int 7))))));
      statement 3 Basic_core.Accept ]
  in
  assert_accepted (Basic_eval.evaluate_validator (hand_contract [] body)
                     ~validator:"v" []);
  let twice =
    hand_contract []
      [ statement 0 (Basic_core.Declare x);
        statement 1
          (Basic_core.Assign
             (x, expr Basic_core.Integer (Basic_core.Int Z.one)));
        statement 2
          (Basic_core.Assign
             (x, expr Basic_core.Integer (Basic_core.Int (Z.of_int 2))));
        statement 3 Basic_core.Accept ]
  in
  assert_error_code Basic_eval.second_assignment
    (Basic_eval.evaluate_validator twice ~validator:"v" []);
  let unassigned =
    hand_contract []
      [ statement 0 (Basic_core.Declare x);
        statement 1
          (Basic_core.Require
             (expr Basic_core.Boolean
                (Basic_core.Binary
                   (Basic_core.Equal, x_name,
                    expr Basic_core.Integer (Basic_core.Int Z.zero)))));
        statement 2 Basic_core.Accept ]
  in
  assert_error_code Basic_eval.unassigned_dim
    (Basic_eval.evaluate_validator unassigned ~validator:"v" []);
  let let_x = binding "x" Basic_core.Integer Basic_core.Let in
  let immutable =
    hand_contract []
      [ statement 0
          (Basic_core.Bind
             (let_x, expr Basic_core.Integer (Basic_core.Int Z.one)));
        statement 1
          (Basic_core.Assign
             (let_x, expr Basic_core.Integer (Basic_core.Int Z.zero)));
        statement 2 Basic_core.Accept ]
  in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator immutable ~validator:"v" [])

let test_boolean_short_circuit_skips_unassigned_dim _ =
  let rhs = binding "rhs" Basic_core.Boolean Basic_core.Dim in
  let rhs_name = expr Basic_core.Boolean (Basic_core.Name rhs) in
  let evaluate operator left =
    let condition =
      expr Basic_core.Boolean
        (Basic_core.Binary
           (operator, expr Basic_core.Boolean (Basic_core.Bool left), rhs_name))
    in
    Basic_eval.evaluate_validator
      (hand_contract []
         [ statement 0 (Basic_core.Declare rhs);
           statement 1 (Basic_core.Require condition);
           statement 2 Basic_core.Accept ])
      ~validator:"v" []
  in
  assert_rejected Basic_eval.require_failed_message
    (evaluate Basic_core.And false);
  assert_error_code Basic_eval.unassigned_dim (evaluate Basic_core.And true);
  assert_accepted (evaluate Basic_core.Or true);
  assert_error_code Basic_eval.unassigned_dim (evaluate Basic_core.Or false)

let test_if_select_nominal_and_branch_scope _ =
  let enum =
    { Basic_core.enum_name = "Status";
      constructors =
        [ { enum_name = "Status"; name = "Open"; span };
          { enum_name = "Status"; name = "Closed"; span } ];
      span }
  in
  let status = Basic_core.Enum (typ_ref "Status") in
  let parameter = binding "state" status Basic_core.Parameter in
  let state = expr status (Basic_core.Name parameter) in
  let open_value =
    expr status
      (Basic_core.Enum_constructor
         { enum_name = "Status"; name = "Open"; span })
  in
  let closed_value =
    expr status
      (Basic_core.Enum_constructor
         { enum_name = "Status"; name = "Closed"; span })
  in
  let x = binding "x" Basic_core.Integer Basic_core.Dim in
  let local = binding "local" Basic_core.Integer Basic_core.Dim in
  let body =
    [ statement 0 (Basic_core.Declare x);
      statement 1
        (Basic_core.If
           (expr Basic_core.Boolean (Basic_core.Bool true),
            [ statement 2 (Basic_core.Declare local);
              statement 3
                (Basic_core.Assign
                   (x, expr Basic_core.Integer (Basic_core.Int Z.one))) ],
            [ statement 4 (Basic_core.Reject "wrong branch") ]));
      statement 5
        (Basic_core.Select
           (state,
            [ { pattern = closed_value;
                body = [ statement 6 (Basic_core.Reject "closed") ]; span };
              { pattern = open_value;
                body = [ statement 7 Basic_core.Accept ]; span } ],
            Some [ statement 8 (Basic_core.Reject "default") ])) ]
  in
  let contract = hand_contract ~types:[ Basic_core.Enum_declaration enum ]
      [ parameter ] body
  in
  assert_accepted
    (Basic_eval.evaluate_validator contract ~validator:"V"
       [ Basic_eval.Enum { type_name = "status"; constructor = "open" } ]);
  assert_rejected "closed"
    (Basic_eval.evaluate_validator contract ~validator:"v"
       [ Basic_eval.Enum { type_name = "STATUS"; constructor = "CLOSED" } ]);
  assert_error_code Basic_eval.invalid_injected_value
    (Basic_eval.evaluate_validator contract ~validator:"v"
       [ Basic_eval.Enum { type_name = "Other"; constructor = "Open" } ])

let test_record_and_bounded_list_injection _ =
  let record =
    { Basic_core.record_name = "Pair";
      fields =
        [ { record_name = "Pair"; field_name = "left";
            typ = Basic_core.Integer; span };
          { record_name = "Pair"; field_name = "right";
            typ = Basic_core.Boolean; span } ];
      span }
  in
  let list =
    { Basic_core.list_name = "Numbers"; element_type = Basic_core.Integer;
      max_size = Z.of_int 2; span }
  in
  let pair_binding =
    binding "pair" (Basic_core.Record (typ_ref "Pair")) Basic_core.Parameter
  in
  let params =
    [ pair_binding;
      binding "numbers"
        (Basic_core.List (typ_ref "Numbers", Basic_core.Integer, Z.of_int 2))
        Basic_core.Parameter ]
  in
  let contract =
    hand_contract ~types:[ Basic_core.Record_declaration record;
                           Basic_core.List_declaration list ] params
      [ statement 0
          (Basic_core.Bind
             (binding "left" Basic_core.Integer Basic_core.Let,
              expr Basic_core.Integer
                (Basic_core.Field_projection
                   (expr (Basic_core.Record (typ_ref "Pair"))
                      (Basic_core.Name pair_binding),
                    { record_name = "Pair"; field_name = "left";
                      typ = Basic_core.Integer; span }))));
        statement 1 Basic_core.Accept ]
  in
  let good_pair =
    Basic_eval.Record
      { type_name = "pair";
        fields = [ "RIGHT", Basic_eval.Boolean true;
                   "LEFT", int 4 ] }
  in
  let good_list =
    Basic_eval.List
      { type_name = "numbers"; elements = [ int 1; int 2 ]; max_size = Z.of_int 2 }
  in
  assert_accepted
    (Basic_eval.evaluate_validator contract ~validator:"v"
       [ good_pair; good_list ]);
  let too_long =
    Basic_eval.List
      { type_name = "Numbers";
        elements = [ int 1; int 2; int 3 ]; max_size = Z.of_int 2 }
  in
  assert_error_code Basic_eval.invalid_injected_value
    (Basic_eval.evaluate_validator contract ~validator:"v"
       [ good_pair; too_long ]);
  let missing_field =
    Basic_eval.Record
      { type_name = "Pair"; fields = [ "left", int 1 ] }
  in
  assert_error_code Basic_eval.invalid_injected_value
    (Basic_eval.evaluate_validator contract ~validator:"v"
       [ missing_field; good_list ])

let test_recursive_function_depth_and_ir_differential _ =
  let x = binding "x" Basic_core.Integer Basic_core.Parameter in
  let x_name = expr Basic_core.Integer (Basic_core.Name x) in
  let require_positive =
    hand_contract [ x ]
      [ statement 0
          (Basic_core.Require
             (expr Basic_core.Boolean
                (Basic_core.Binary
                   (Basic_core.Greater, x_name,
                    expr Basic_core.Integer (Basic_core.Int Z.zero)))));
        statement 1 Basic_core.Accept ]
  in
  let reference accepts =
    match Basic_ir.fold_reject_message
            (Basic_ir.require_positive ~name:"diff" ~x:accepts) with
    | Ok None -> `Accepted
    | Ok (Some _) -> `Rejected
    | Error message -> assert_failure message
  in
  let ours n =
    match Basic_eval.evaluate_validator require_positive ~validator:"v" [ int n ] with
    | Ok { decision = Basic_eval.Accepted; _ } -> `Accepted
    | Ok { decision = Basic_eval.Rejected _; _ } -> `Rejected
    | Error error -> assert_failure (Basic_eval.error_to_string error)
  in
  assert_equal (reference 1) (ours 1);
  assert_equal (reference 0) (ours 0);
  let signature =
    { Basic_core.name = "Loop"; parameters = []; return_type = Basic_core.Integer;
      span; return_origin = Basic_core.Origin_dynamic }
  in
  let recursive =
    { Basic_core.signature;
      body = expr Basic_core.Integer (Basic_core.Call (signature, [])); span }
  in
  let call = expr Basic_core.Integer (Basic_core.Call (signature, [])) in
  let looping =
    hand_contract ~functions:[ recursive ] []
      [ statement 0
          (Basic_core.Bind
             (binding "value" Basic_core.Integer Basic_core.Let, call));
        statement 1 Basic_core.Accept ]
  in
  assert_error_code Basic_eval.call_depth_exceeded
    (Basic_eval.evaluate_validator ~max_call_depth:2 looping ~validator:"v" [])

let test_checked_enum_calls_and_select_flow _ =
  let source =
    "CONTRACT C\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Status AS ENUM (Open, Closed)\n\
     FUNCTION Earlier() AS Integer\n\
     RETURN later()\n\
     END FUNCTION\n\
     FUNCTION Later() AS Integer\n\
     RETURN 1\n\
     END FUNCTION\n\
     FUNCTION Identity(value AS Status) AS Status\n\
     RETURN value\n\
     END FUNCTION\n\
     FUNCTION LaterStatus(value AS Status) AS Status\n\
     RETURN identity(value)\n\
     END FUNCTION\n\
     VALIDATOR V SPENDING\n\
     PARAMETER state AS Status\n\
     REQUIRE earlier() = 1\n\
     REQUIRE lAtErStatus(state) = Open\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  assert_accepted
    (eval source
       [ Basic_eval.Enum { type_name = "STATUS"; constructor = "open" } ]);
  let select scrutinee cases default_body =
    hand_contract []
      [ statement 0 (Basic_core.Select (scrutinee, cases, default_body)) ]
  in
  let integer n = expr Basic_core.Integer (Basic_core.Int (Z.of_int n)) in
  let accept id = [ statement id Basic_core.Accept ] in
  let reject id text = [ statement id (Basic_core.Reject text) ] in
  let first =
    select (integer 1)
      [ { Basic_core.pattern = integer 1; body = reject 2 "first"; span };
        { pattern = integer 1; body = accept 3; span } ]
      (Some (reject 4 "default"))
  in
  assert_rejected "first" (Basic_eval.evaluate_validator first ~validator:"v" []);
  let default =
    select (integer 2)
      [ { Basic_core.pattern = integer 1; body = reject 5 "case"; span } ]
      (Some (reject 6 "default"))
  in
  assert_rejected "default" (Basic_eval.evaluate_validator default ~validator:"v" []);
  let fallthrough =
    select (integer 2)
      [ { Basic_core.pattern = integer 1; body = reject 7 "case"; span } ] None
  in
  assert_error_code Basic_eval.missing_terminal
    (Basic_eval.evaluate_validator fallthrough ~validator:"v" [])

let test_primitives_and_posix_ordering _ =
  let check expression expected =
    let contract =
      hand_contract []
        [ statement 0 (Basic_core.Require expression);
          statement 1 Basic_core.Accept ]
    in
    if expected then assert_accepted (Basic_eval.evaluate_validator contract ~validator:"v" [])
    else assert_rejected Basic_eval.require_failed_message
           (Basic_eval.evaluate_validator contract ~validator:"v" [])
  in
  let integer n = expr Basic_core.Integer (Basic_core.Int (Z.of_int n)) in
  let binary op left right =
    expr Basic_core.Integer (Basic_core.Binary (op, integer left, integer right))
  in
  (* Division must follow UPLC DivideInteger = Haskell div (floor, toward
     -∞): -7/3 = -3, -7/2 = -4, 7/-2 = -4, -7/-2 = 3. Truncation toward
     zero (zarith's Z.div, -7/3 = -2) is the drift this pins out — the old
     table pinned -7/3 = -2, i.e. the divergent behavior itself. *)
  List.iter
    (fun (op, left, right, result) -> check (binary op left right |> fun e ->
      expr Basic_core.Boolean
        (Basic_core.Binary (Basic_core.Equal, e, integer result))) true)
    [ Basic_core.Add, 2, -3, -1; Basic_core.Subtract, -2, 3, -5;
      Basic_core.Multiply, -2, 3, -6;
      Basic_core.Divide, -7, 3, -3;
      Basic_core.Divide, -7, 2, -4;
      Basic_core.Divide, 7, -2, -4;
      Basic_core.Divide, -7, -2, 3;
      Basic_core.Divide, 7, 2, 3;
      Basic_core.Divide, -8, 2, -4;
      Basic_core.Divide, 8, 2, 4 ];
  let unary op n result =
    check
      (expr Basic_core.Boolean
         (Basic_core.Binary
            (Basic_core.Equal,
             expr Basic_core.Integer (Basic_core.Unary (op, integer n)),
             integer result)))
      true
  in
  unary Basic_core.Negate 3 (-3);
  unary Basic_core.Positive (-3) (-3);
  check
    (expr Basic_core.Boolean
       (Basic_core.Binary (Basic_core.Equal, integer 2, integer 2)))
    true;
  check
    (expr Basic_core.Boolean
       (Basic_core.Binary (Basic_core.Not_equal, integer 2, integer 3)))
    true;
  let ordered op expected =
    let left = binding "left" Basic_core.PosixTime Basic_core.Parameter in
    let right = binding "right" Basic_core.PosixTime Basic_core.Parameter in
    let expression =
      expr Basic_core.Boolean
        (Basic_core.Binary
           (op, expr Basic_core.PosixTime (Basic_core.Name left),
            expr Basic_core.PosixTime (Basic_core.Name right)))
    in
    let contract =
      hand_contract [ left; right ]
        [ statement 0
            (Basic_core.Require
               (expr Basic_core.Boolean
                  (Basic_core.Binary
                     (Basic_core.Equal, expression,
                      expr Basic_core.Boolean (Basic_core.Bool expected)))));
          statement 1 Basic_core.Accept ]
    in
    assert_accepted
      (Basic_eval.evaluate_validator contract ~validator:"v"
         [ Basic_eval.PosixTime Z.one; Basic_eval.PosixTime (Z.of_int 2) ])
  in
  ordered Basic_core.Less true;
  ordered Basic_core.Less_equal true;
  ordered Basic_core.Greater false;
  ordered Basic_core.Greater_equal false;
  let enum_a =
    { Basic_core.enum_name = "A";
      constructors = [ { enum_name = "A"; name = "Same"; span } ]; span }
  in
  let enum_b =
    { Basic_core.enum_name = "B";
      constructors = [ { enum_name = "B"; name = "Same"; span } ]; span }
  in
  let a = Basic_core.Enum (typ_ref "A") in
  let a_same =
    expr a (Basic_core.Enum_constructor { enum_name = "A"; name = "Same"; span })
  in
  let b_same =
    expr a (Basic_core.Enum_constructor { enum_name = "B"; name = "Same"; span })
  in
  let nominal =
    hand_contract ~types:[ Basic_core.Enum_declaration enum_a;
                           Basic_core.Enum_declaration enum_b ] []
      [ statement 0
          (Basic_core.Require
             (expr Basic_core.Boolean (Basic_core.Binary (Basic_core.Equal, a_same, b_same))));
        statement 1 Basic_core.Accept ]
  in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator nominal ~validator:"v" [])

let test_preflight_flow_ids_and_literals _ =
  let bad =
    hand_contract []
      [ statement 0 Basic_core.Accept;
        statement 1
          (Basic_core.Require
             (expr Basic_core.Boolean (Basic_core.Bool true))) ]
  in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator bad ~validator:"v" []);
  let duplicate =
    hand_contract []
      [ statement 0
          (Basic_core.If
             (expr Basic_core.Boolean (Basic_core.Bool true),
              [ statement 1 Basic_core.Accept ],
              [ statement 1 (Basic_core.Reject "x") ])) ]
  in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator duplicate ~validator:"v" []);
  let negative = hand_contract [] [ statement (-1) Basic_core.Accept ] in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator negative ~validator:"v" []);
  let call_signature =
    { Basic_core.name = "F"; parameters = [];
      return_type = Basic_core.Boolean; span;
      return_origin = Basic_core.Origin_dynamic }
  in
  let definition =
    { Basic_core.signature =
        { call_signature with return_type = Basic_core.Integer };
      body = expr Basic_core.Integer (Basic_core.Int Z.one); span }
  in
  let embedded =
    hand_contract ~functions:[ definition ] []
      [ statement 0
          (Basic_core.Bind
             (binding "x" Basic_core.Integer Basic_core.Let,
              expr Basic_core.Integer (Basic_core.Call (call_signature, []))));
        statement 1 Basic_core.Accept ]
  in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator embedded ~validator:"v" []);
  let pattern =
    { Basic_core.name = "P"; parameters = [];
      return_type = Basic_core.Integer; span;
      return_origin = Basic_core.Origin_dynamic }
  in
  let nonliteral =
    hand_contract ~functions:
      [ { Basic_core.signature = pattern;
          body = expr Basic_core.Integer (Basic_core.Int Z.one); span } ] []
      [ statement 0
          (Basic_core.Select
             (expr Basic_core.Integer (Basic_core.Int Z.one),
              [ { Basic_core.pattern =
                    expr Basic_core.Integer (Basic_core.Call (pattern, []));
                  body = [ statement 2 Basic_core.Accept ]; span } ],
              Some [ statement 3 (Basic_core.Reject "default") ])) ]
  in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator nonliteral ~validator:"v" []);
  let missing = hand_contract [] [] in
  assert_error_code Basic_eval.missing_terminal
    (Basic_eval.evaluate_validator missing ~validator:"v" [])

let test_injection_shape_errors_and_lookup _ =
  let record =
    { Basic_core.record_name = "Pair";
      fields =
        [ { record_name = "Pair"; field_name = "left";
            typ = Basic_core.Integer; span };
          { record_name = "Pair"; field_name = "right";
            typ = Basic_core.Boolean; span } ];
      span }
  in
  let list =
    { Basic_core.list_name = "Numbers"; element_type = Basic_core.Integer;
      max_size = Z.of_int 2; span }
  in
  let pair_type = Basic_core.Record (typ_ref "Pair") in
  let list_type = Basic_core.List (typ_ref "Numbers", Basic_core.Integer, Z.of_int 2) in
  let contract =
    hand_contract ~types:[ Basic_core.Record_declaration record;
                           Basic_core.List_declaration list ]
      [ binding "pair" pair_type Basic_core.Parameter;
        binding "numbers" list_type Basic_core.Parameter ]
      [ statement 0 Basic_core.Accept ]
  in
  let pair fields = Basic_eval.Record { type_name = "Pair"; fields } in
  let numbers max_size elements =
    Basic_eval.List { type_name = "Numbers"; elements; max_size }
  in
  let good_pair = pair [ "left", int 1; "right", Basic_eval.Boolean true ] in
  let good_numbers = numbers (Z.of_int 2) [ int 1 ] in
  let good = [ good_pair; good_numbers ] in
  assert_accepted (Basic_eval.evaluate_validator contract ~validator:"v" good);
  List.iter
    (fun value ->
      assert_error_code Basic_eval.invalid_injected_value
        (Basic_eval.evaluate_validator contract ~validator:"v" [ value; good_numbers ]))
    [ pair [ "left", int 1 ]; pair [ "left", int 1; "right", Basic_eval.Boolean true;
                                      "extra", int 0 ];
      pair [ "left", int 1; "left", int 2; "right", Basic_eval.Boolean true ];
      pair [ "left", Basic_eval.Boolean true; "right", Basic_eval.Boolean true ];
      Basic_eval.Record { type_name = "Other"; fields = [] } ];
  List.iter
    (fun value ->
      assert_error_code Basic_eval.invalid_injected_value
        (Basic_eval.evaluate_validator contract ~validator:"v" [ good_pair; value ]))
    [ numbers (Z.of_int 3) [ int 1 ]; numbers (Z.of_int 2) [ int 1; int 2; int 3 ];
      numbers (Z.of_int 2) [ Basic_eval.Boolean true ];
      Basic_eval.List { type_name = "Other"; elements = []; max_size = Z.of_int 2 } ];
  assert_error_code Basic_eval.unknown_validator
    (Basic_eval.evaluate_validator contract ~validator:"missing" good);
  assert_error_code Basic_eval.validator_arity_mismatch
    (Basic_eval.evaluate_validator contract ~validator:"v" []);
  assert_error_code Basic_eval.invalid_max_call_depth
    (Basic_eval.evaluate_validator ~max_call_depth:0 contract ~validator:"v" good)

let test_opaque_runtime_values_are_nominal _ =
  let byte_string = binding "payload" Basic_core.ByteString Basic_core.Parameter in
  let payment_key_hash =
    binding "key_hash" Basic_core.PaymentKeyHash Basic_core.Parameter
  in
  let credential = binding "credential" Basic_core.Credential Basic_core.Parameter in
  let name (binding : Basic_core.binding) =
    expr binding.Basic_core.typ (Basic_core.Name binding)
  in
  let equal left right =
    expr Basic_core.Boolean (Basic_core.Binary (Basic_core.Equal, left, right))
  in
  let contract =
    hand_contract [ byte_string; payment_key_hash; credential ]
      [ statement 0 (Basic_core.Require (equal (name byte_string) (name byte_string)));
        statement 1
          (Basic_core.Require
             (equal (name payment_key_hash) (name payment_key_hash)));
        statement 2 (Basic_core.Require (equal (name credential) (name credential)));
        statement 3 Basic_core.Accept ]
  in
  let bytes = "\000\255\001\254opaque" in
  let good =
    [ Basic_eval.ByteString bytes;
      Basic_eval.PaymentKeyHash bytes;
      Basic_eval.Credential bytes ]
  in
  let first = Basic_eval.evaluate_validator contract ~validator:"v" good in
  assert_accepted first;
  assert_equal first
    (Basic_eval.evaluate_validator contract ~validator:"v" good);
  List.iter
    (fun wrong ->
      assert_error_code Basic_eval.invalid_injected_value
        (Basic_eval.evaluate_validator contract ~validator:"v" wrong))
    [ [ Basic_eval.PaymentKeyHash bytes;
        Basic_eval.PaymentKeyHash bytes;
        Basic_eval.Credential bytes ];
      [ Basic_eval.Credential bytes;
        Basic_eval.PaymentKeyHash bytes;
        Basic_eval.Credential bytes ];
      [ Basic_eval.ByteString bytes;
        Basic_eval.ByteString bytes;
        Basic_eval.Credential bytes ];
      [ Basic_eval.ByteString bytes;
        Basic_eval.Credential bytes;
        Basic_eval.Credential bytes ];
      [ Basic_eval.ByteString bytes;
        Basic_eval.PaymentKeyHash bytes;
        Basic_eval.ByteString bytes ];
      [ Basic_eval.ByteString bytes;
        Basic_eval.PaymentKeyHash bytes;
        Basic_eval.PaymentKeyHash bytes ] ]

let suite =
  "basic_eval"
  >::: [ "A3c calls and deterministic trace" >:: test_a3c_calls_and_trace;
         "exact Boolean injection and REQUIRE" >:: test_require_and_exact_injection;
         "arithmetic and division" >:: test_arithmetic_and_division_error;
         "DIM assignment and immutable bindings"
         >:: test_dim_assignment_and_immutable_fail_closed;
         "Boolean short-circuit skips unassigned DIM"
         >:: test_boolean_short_circuit_skips_unassigned_dim;
         "IF SELECT and nominal enums" >:: test_if_select_nominal_and_branch_scope;
         "record and bounded list injection"
         >:: test_record_and_bounded_list_injection;
         "recursive depth and BasicIR differential"
         >:: test_recursive_function_depth_and_ir_differential;
         "primitive and nominal semantics" >:: test_primitives_and_posix_ordering;
         "preflight flow IDs and literal patterns"
         >:: test_preflight_flow_ids_and_literals;
         "checked enum calls and SELECT flow"
         >:: test_checked_enum_calls_and_select_flow;
         "injection shape errors and lookup"
         >:: test_injection_shape_errors_and_lookup;
         "opaque runtime values are nominal"
         >:: test_opaque_runtime_values_are_nominal ]

let () = run_test_tt_main suite
