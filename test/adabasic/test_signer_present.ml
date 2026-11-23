open OUnit2

open Cabol_adabasic

let source =
  "CONTRACT SignerGate\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER RequiredSigner AS PaymentKeyHash\n\
   REQUIRE sIgNeR_PrEsEnT(TxSigners, RequiredSigner)\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

(* Lane 99 r8 (class (iii)): the evaluation-semantics entry. The
   param-keyed IN-membership source spells an uncompilable body (public
   check refuses it with compile's E2401 triple), so membership
   evaluation drives the typed program without claiming
   public-check acceptance. *)
let checked_source value =
  match Basic_check.check_source_for_eval ~filename:"signer-present.abas" value with
  | Ok contract -> contract
  | Error error -> assert_failure (Basic_check.error_to_string error)

let evaluate value arguments =
  Basic_eval.evaluate_validator (checked_source value) ~validator:"authorize"
    arguments

let signer value = Basic_eval.PaymentKeyHash value

let signers ?(type_name = "Signers") ?(max_size = Z.of_int 8) elements =
  Basic_eval.List { type_name; elements; max_size }

let assert_accepted = function
  | Ok { Basic_eval.decision = Basic_eval.Accepted; _ } -> ()
  | Ok { decision = Basic_eval.Rejected message; _ } ->
      assert_failure ("expected acceptance, got rejection: " ^ message)
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let assert_require_rejected = function
  | Ok { Basic_eval.decision = Basic_eval.Rejected message; _ } ->
      assert_equal Basic_eval.require_failed_message message
  | Ok _ -> assert_failure "expected REQUIRE rejection"
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let assert_eval_error expected = function
  | Error error -> assert_equal expected error.Basic_eval.code
  | Ok _ -> assert_failure ("expected evaluator error " ^ expected)

let test_membership_and_require _ =
  let present = evaluate source [ signers [ signer "a"; signer "b" ]; signer "b" ] in
  assert_accepted present;
  assert_equal present
    (evaluate source [ signers [ signer "a"; signer "b" ]; signer "b" ]);
  assert_require_rejected
    (evaluate source [ signers [ signer "a"; signer "b" ]; signer "missing" ]);
  assert_require_rejected (evaluate source [ signers []; signer "missing" ]);
  assert_accepted
    (evaluate source
       [ signers
           [ signer "k0"; signer "k1"; signer "k2"; signer "k3";
             signer "k4"; signer "k5"; signer "k6"; signer "k7" ];
         signer "k7" ])

let test_checked_core_spans _ =
  match (checked_source source).Basic_core.validators with
  | [ validator ] ->
      (match validator.Basic_core.body with
       | { Basic_core.node = Basic_core.Require expression; _ } :: _ ->
           (match expression.Basic_core.node with
            | Basic_core.Signer_present { signers; signer } ->
                assert_equal "signer-present.abas"
                  expression.Basic_core.span.start.filename;
                assert_equal 7 expression.Basic_core.span.start.line;
                assert_equal 9 expression.Basic_core.span.start.column;
                assert_equal 7 expression.Basic_core.span.stop.line;
                assert_equal 50 expression.Basic_core.span.stop.column;
                assert_equal 24 signers.Basic_core.span.start.column;
                assert_equal 35 signer.Basic_core.span.start.column
            | _ -> assert_failure "expected checked Signer_present expression")
       | _ -> assert_failure "expected REQUIRE as first statement")
  | _ -> assert_failure "expected one checked validator"

let test_injection_is_nominal_and_bounded _ =
  let values =
    [ signers ~max_size:(Z.of_int 8)
        [ signer "0"; signer "1"; signer "2"; signer "3"; signer "4";
          signer "5"; signer "6"; signer "7"; signer "8" ];
      signers ~max_size:(Z.of_int 7) [ signer "0" ];
      signers ~type_name:"Other" [ signer "0" ];
      signers [ Basic_eval.ByteString "0" ];
      signers [ Basic_eval.Credential "0" ] ]
  in
  List.iter
    (fun value ->
      assert_eval_error Basic_eval.invalid_injected_value
        (evaluate source [ value; signer "0" ]))
    values

let source_with_types ?(extra_type = "") ~first_type ~second_type call =
  let extra = if String.equal extra_type "" then "" else extra_type ^ "\n" in
  String.concat "\n"
    [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
      "TYPE Signers AS LIST OF PaymentKeyHash MAX 8"; extra ^
      "VALIDATOR V SPENDING";
      "PARAMETER First AS " ^ first_type;
      "PARAMETER Second AS " ^ second_type;
      "REQUIRE " ^ call; "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let assert_check_error ~code ~line ~column value =
  match Basic_check.check_source ~filename:"signer-errors.abas" value with
  | Ok _ -> assert_failure ("expected checker error " ^ code)
  | Error error ->
      assert_equal code error.Syntax.code;
      assert_equal line error.Syntax.span.start.line;
      assert_equal column error.Syntax.span.start.column

let test_source_diagnostics _ =
  let arity line call =
    assert_check_error ~code:Basic_check.signer_present_arity ~line ~column:9
      (source_with_types ~first_type:"PaymentKeyHash"
         ~second_type:"PaymentKeyHash" call)
  in
  arity 7 "SIGNER_PRESENT()";
  arity 7 "SIGNER_PRESENT(First)";
  arity 7 "SIGNER_PRESENT(First, Second, First)";
  let first_error ~first_type ~extra_type ~line =
    assert_check_error ~code:Basic_check.signer_present_list_type ~line ~column:24
      (source_with_types ~extra_type ~first_type
         ~second_type:"PaymentKeyHash" "SIGNER_PRESENT(First, Second)")
  in
  first_error ~first_type:"ByteString" ~extra_type:"" ~line:7;
  first_error ~first_type:"Credential" ~extra_type:"" ~line:7;
  first_error ~first_type:"Integer" ~extra_type:"" ~line:7;
  first_error ~first_type:"BadCredentials"
    ~extra_type:"TYPE BadCredentials AS LIST OF Credential MAX 8" ~line:8;
  first_error ~first_type:"BadBytes"
    ~extra_type:"TYPE BadBytes AS LIST OF ByteString MAX 8" ~line:8;
  first_error ~first_type:"BadIntegers"
    ~extra_type:"TYPE BadIntegers AS LIST OF Integer MAX 8" ~line:8;
  let second_error second_type =
    assert_check_error ~code:Basic_check.signer_present_signer_type ~line:7
      ~column:31
      (source_with_types ~first_type:"Signers" ~second_type
         "SIGNER_PRESENT(First, Second)")
  in
  second_error "Credential";
  second_error "ByteString";
  second_error "Integer"

let test_function_name_reservation _ =
  let collision =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "FUNCTION sIgNeR_pReSeNt() AS Boolean"; "RETURN TRUE";
        "END FUNCTION"; "VALIDATOR V SPENDING"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_check_error ~code:Basic_check.signer_present_function_collision
    ~line:3 ~column:10 collision;
  let unrelated =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "FUNCTION Other() AS Boolean"; "RETURN TRUE"; "END FUNCTION";
        "VALIDATOR V"; "SPENDING CONTEXT Ctx"; "REQUIRE Other()"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  ignore (checked_source unrelated)

let span =
  let position =
    { Syntax.filename = "signer-handcrafted.abas"; line = 1; column = 1 }
  in
  { Syntax.start = position; stop = position }

let typ_ref name = { Basic_core.name; span }

let expr typ node : Basic_core.expr = { Basic_core.node; typ; span }

let statement id node : Basic_core.statement = { id; span; node }

let binding name typ kind : Basic_core.binding =
  { declared_name = name; typ; kind; span; origin = Basic_core.Origin_dynamic }

let signer_contract expression =
  let declaration =
    { Basic_core.list_name = "Signers";
      element_type = Basic_core.PaymentKeyHash; max_size = Z.of_int 8; span }
  in
  let list_type =
    Basic_core.List (typ_ref "Signers", Basic_core.PaymentKeyHash, Z.of_int 8)
  in
  let signers_binding = binding "signers" list_type Basic_core.Parameter in
  let signer_binding =
    binding "required" Basic_core.PaymentKeyHash Basic_core.Parameter
  in
  let body_expression =
    match expression with
    | `Valid ->
        expr Basic_core.Boolean
          (Basic_core.Signer_present
             { signers = expr list_type (Basic_core.Name signers_binding);
               signer =
                 expr Basic_core.PaymentKeyHash
                   (Basic_core.Name signer_binding) })
    | `Wrong_result ->
        expr Basic_core.Integer
          (Basic_core.Signer_present
             { signers = expr list_type (Basic_core.Name signers_binding);
               signer =
                 expr Basic_core.PaymentKeyHash
                   (Basic_core.Name signer_binding) })
    | `Wrong_list_operand ->
        expr Basic_core.Boolean
          (Basic_core.Signer_present
             { signers = expr Basic_core.Integer (Basic_core.Int Z.zero);
               signer =
                 expr Basic_core.PaymentKeyHash
                   (Basic_core.Name signer_binding) })
    | `Wrong_signer_operand ->
        expr Basic_core.Boolean
          (Basic_core.Signer_present
             { signers = expr list_type (Basic_core.Name signers_binding);
               signer =
                 expr Basic_core.ByteString (Basic_core.Name signer_binding) })
    | `Wrong_list_metadata ->
        let wrong_type =
          Basic_core.List (typ_ref "Signers", Basic_core.PaymentKeyHash, Z.of_int 7)
        in
        expr Basic_core.Boolean
          (Basic_core.Signer_present
             { signers = expr wrong_type (Basic_core.Name signers_binding);
               signer =
                 expr Basic_core.PaymentKeyHash
                   (Basic_core.Name signer_binding) })
  in
  { Basic_core.name = "HandSigner"; target = Basic_core.PlutusV3;
    type_declarations = [ Basic_core.List_declaration declaration ]; functions = [];
    validators =
      [ { name = "V"; purpose = Some Basic_core.Spending;
          parameters = [ signers_binding; signer_binding ]; context = None;
          body = [ statement 0 (Basic_core.Require body_expression);
                   statement 1 Basic_core.Accept ]; span } ];
    span }

let test_malformed_core_is_closed _ =
  let good = [ signers [ signer "wanted" ]; signer "wanted" ] in
  List.iter
    (fun shape ->
      assert_eval_error Basic_eval.malformed_core
        (Basic_eval.evaluate_validator (signer_contract shape) ~validator:"v"
           good))
    [ `Wrong_result; `Wrong_list_operand; `Wrong_signer_operand;
      `Wrong_list_metadata ]

let has_substring haystack needle =
  let haystack_length = String.length haystack in
  let needle_length = String.length needle in
  let rec at index offset =
    if offset = needle_length then true
    else if index + offset >= haystack_length then false
    else if Char.equal haystack.[index + offset] needle.[offset] then
      at index (offset + 1)
    else false
  in
  let rec search index =
    if index + needle_length > haystack_length then false
    else if at index 0 then true
    else search (index + 1)
  in
  search 0

let test_parse_format_parse_preserves_intrinsic _ =
  let parsed =
    match Syntax_parser.parse ~filename:"roundtrip.abas" source with
    | Ok program -> program
    | Error error -> assert_failure (Syntax_parser.error_to_string error)
  in
  let formatted = Syntax_format.format parsed in
  assert_bool "formatter retained mixed-case intrinsic spelling"
    (has_substring formatted "sIgNeR_PrEsEnT(TxSigners, RequiredSigner)");
  let reparsed =
    match Syntax_parser.parse ~filename:"roundtrip-formatted.abas" formatted with
    | Ok program -> program
    | Error error -> assert_failure (Syntax_parser.error_to_string error)
  in
  assert_equal formatted (Syntax_format.format reparsed)

let suite =
  "signer_present"
  >::: [ "membership, REQUIRE, and deterministic boundaries"
         >:: test_membership_and_require;
         "checked Core signer spans" >:: test_checked_core_spans;
         "nominal bounded injection" >:: test_injection_is_nominal_and_bounded;
         "located source diagnostics" >:: test_source_diagnostics;
         "reserved intrinsic name" >:: test_function_name_reservation;
         "malformed Core is closed" >:: test_malformed_core_is_closed;
         "syntax format parse round-trip"
         >:: test_parse_format_parse_preserves_intrinsic ]

let () = run_test_tt_main suite
