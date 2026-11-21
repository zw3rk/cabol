open OUnit2

module A = Cabol_adabasic
module Core = A.Basic_core
module E = Basic_eval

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
END CONTRACT|}

let get_program () =
  match A.Syntax_parser.parse ~filename:"recovery_vault_fc05.abas" source with
  | Ok program -> program
  | Error error -> assert_failure (A.Syntax.error_to_string error)

let test_parse_and_core _ =
  let program = get_program () in
  let formatted = A.Syntax_format.format program in
  let reparsed =
    match A.Syntax_parser.parse ~filename:"recovery_vault_fc05.abas" formatted with
    | Ok value -> value
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  assert_equal formatted (A.Syntax_format.format reparsed);
  match A.Basic_check.check ~skip_single_validator_rule:true program with
  | Error error -> assert_failure (A.Syntax.error_to_string error)
  | Ok contract ->
      let validator name =
        match
          List.find_opt (fun (v : Core.validator) -> v.name = name)
            contract.validators
        with
        | Some validator -> validator
        | None -> assert_failure ("missing validator " ^ name)
      in
      let claim = validator "Claim" in
      (match claim.body with
       | _ :: { Core.node = Core.Reduce_transaction_outputs reduction; _ } :: _ ->
           assert_equal Core.Lovelace reduction.accumulator.typ;
           assert_equal Core.TxOutput reduction.output.typ;
           assert_equal (Some (Z.of_int 8)) reduction.max_outputs;
           assert_equal 10 reduction.accumulator_use_span.start.line;
           assert_equal 30 reduction.accumulator_use_span.start.column;
           assert_equal 34 reduction.accumulator_use_span.stop.column
       | _ -> assert_failure "missing checked FC05 reduction");
      let cancel = validator "Cancel" in
      match cancel.body with
      | { Core.node = Core.Require expression; _ } :: _ ->
          (match expression.node with
           | Core.Transaction_signed_by _ -> ()
           | _ -> assert_failure "missing live signer intrinsic")
      | _ -> assert_failure "missing Cancel REQUIRE"

let test_lovelace_is_nominal _ =
  assert_bool "Lovelace is distinct from Integer"
    (Core.Lovelace <> Core.Integer);
  let admission_code source =
    match A.Basic_check.check_source ~filename:"type-admission.abas" source with
    | Ok _ -> assert_failure "context-only TxOutput source type was accepted"
    | Error error ->
        assert_equal ~msg:(A.Syntax.error_to_string error)
          "ABAS-A4G-TXOUTPUT-CONTEXT-ONLY" error.code;
        assert_equal "type-admission.abas" error.span.start.filename
  in
  admission_code {|CONTRACT P
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
PARAMETER Output AS TxOutput
ACCEPT
END VALIDATOR
END CONTRACT|};
  admission_code {|CONTRACT P
TARGET Cardano.PlutusV3
TYPE TxOutputList AS LIST OF TxOutput MAX 4
VALIDATOR V SPENDING
ACCEPT
END VALIDATOR
END CONTRACT|};
  admission_code {|CONTRACT P
TARGET Cardano.PlutusV3
TYPE OutputRecord AS RECORD
Output AS TxOutput
END TYPE
VALIDATOR V SPENDING
ACCEPT
END VALIDATOR
END CONTRACT|};
  admission_code {|CONTRACT P
TARGET Cardano.PlutusV3
TYPE OutputRecord AS RECORD
Output AS TxOutput
END TYPE
TYPE OutputRecords AS LIST OF OutputRecord MAX 4
VALIDATOR V SPENDING
ACCEPT
END VALIDATOR
END CONTRACT|};
  admission_code {|CONTRACT P
TARGET Cardano.PlutusV3
FUNCTION Read(value AS TxOutput) AS Integer
RETURN 1
END FUNCTION
VALIDATOR V SPENDING
ACCEPT
END VALIDATOR
END CONTRACT|};
  admission_code {|CONTRACT P
TARGET Cardano.PlutusV3
FUNCTION Read() AS TxOutput
RETURN 1
END FUNCTION
VALIDATOR V SPENDING
ACCEPT
END VALIDATOR
END CONTRACT|};
  let ordinary = {|CONTRACT P
TARGET Cardano.PlutusV3
TYPE Amount AS RECORD
Value AS Integer
END TYPE
TYPE Amounts AS LIST OF Amount MAX 4
FUNCTION Echo(value AS Amount) AS Amount
RETURN value
END FUNCTION
VALIDATOR V SPENDING
PARAMETER AmountValue AS Amount
REQUIRE TRUE
ACCEPT
END VALIDATOR
END CONTRACT|} in
  (* Lane 99 r8 (class (iii)): the TRUE-leg body over a parameter has
     no lowering (the FUNCTION/TYPE envelope also keeps it out of every
     catalog hint), so public check refuses it with compile's E2401
     triple at the first REQUIRE (12:1). *)
  match A.Basic_check.check_source ~filename:"ordinary-types.abas" ordinary with
  | Ok _ -> assert_failure "ordinary TRUE-leg body unexpectedly checked"
  | Error error ->
      assert_equal ~msg:"ordinary code" "ABAS-E2401" error.code;
      assert_equal ~msg:"ordinary line" 12 error.span.start.line;
      assert_equal ~msg:"ordinary column" 1 error.span.start.column;
  (* Lane 99 r9b (review r8 N4): E2401 is the route-admission post-pass
     that runs only after type checking succeeded, so the
     evaluation-semantics entry still accepts the same source. *)
  (match
     A.Basic_check.check_source_for_eval ~filename:"ordinary-types.abas"
       ordinary
   with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("ordinary TRUE-leg body unexpectedly ill-typed: "
        ^ A.Basic_check.error_to_string error))

let live_source iterable =
  "PROGRAM P\nFOR EACH Output IN " ^ iterable ^ "\nREQUIRE TRUE\nNEXT Output\n"

let parse_error source =
  match A.Syntax_parser.parse ~filename:"negative.abas" source with
  | Ok _ -> assert_failure "expected a located syntax error"
  | Error error -> error

let check_error source =
  match A.Basic_check.check_source ~filename:"negative.abas" source with
  | Ok _ -> assert_failure "expected a located checker error"
  | Error error -> error

let replace_once source before after =
  Str.global_replace (Str.regexp_string before) after source

let contains text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then false
    else if String.sub text index needle_length = needle then true
    else loop (index + 1)
  in
  loop 0

let assert_parse_code iterable code =
  let error = parse_error (live_source iterable) in
  assert_equal code error.code

let test_exact_live_diagnostics _ =
  assert_parse_code "TRANSACTION" "ABAS-A4G-MISSING-OUTPUTS";
  (match
     A.Syntax_parser.parse ~filename:"omitted.abas"
       (live_source "TRANSACTION OUTPUTS" ^ "ACCEPT\n")
   with
   | Error error ->
       assert_failure
         ("omitted UP TO reads the whole list: "
          ^ A.Syntax.error_to_string error)
   | Ok program ->
       let formatted = A.Syntax_format.format program in
       assert_bool "omitted loop prints without a cap"
         (contains formatted "TRANSACTION OUTPUTS"
          && not (contains formatted "UP TO"));
       match A.Syntax_parser.parse ~filename:"omitted.abas" formatted with
       | Error error -> assert_failure (A.Syntax.error_to_string error)
       | Ok again ->
           assert_equal formatted (A.Syntax_format.format again));
  assert_parse_code "TRANSACTION OUTPUTS EXTRA" "ABAS-A4G-MISSING-UP";
  assert_parse_code "TRANSACTION OUTPUTS UP" "ABAS-A4G-MISSING-TO";
  assert_parse_code "TRANSACTION OUTPUTS UP TO" "ABAS-A4G-MISSING-BOUND";
  assert_parse_code "TRANSACTION OUTPUTS UP TO 0" "ABAS-A4G-BOUND-ZERO";
  assert_parse_code "TRANSACTION OUTPUTS UP TO -1" "ABAS-A4G-BOUND-NEGATIVE";
  (match
     A.Syntax_parser.parse ~filename:"negative.abas"
       ("PROGRAM P\nFOR EACH Output IN TRANSACTION OUTPUTS UP TO 9\n\
         REQUIRE TRUE\nNEXT Output\nACCEPT\n")
   with
   | Error error ->
       assert_failure
         ("UP TO 9 must not be a teaching cap of 8: "
          ^ A.Syntax.error_to_string error)
   | Ok _ -> ());
  (match
     A.Syntax_parser.parse ~filename:"huge.abas"
       ("PROGRAM P\nFOR EACH Output IN TRANSACTION OUTPUTS UP TO \
         4611686018427387904\nREQUIRE TRUE\nNEXT Output\nACCEPT\n")
   with
   | Error error ->
       assert_failure
         ("UP TO 4611686018427387904 must parse: "
          ^ A.Syntax.error_to_string error)
   | Ok _ -> ());
  assert_parse_code "TRANSACTION OUTPUTS UP TO Nope" "ABAS-A4G-BOUND-INTEGER";
  assert_parse_code "TRANSACTION OUTPUTS UP TO 8 EXTRA"
    "ABAS-A4G-EXTRA-ITERABLE";
  let ordinary_for = {|PROGRAM P
FOR EACH Item IN Items
REQUIRE TRUE
NEXT Other
|} in
  assert_equal ~printer:(fun value -> value) "ABAS-E2101"
    (parse_error ordinary_for).code

let test_closed_body _ =
  let bad = String.map (fun c -> c) source in
  let bad =
    Str.global_replace
      (Str.regexp "IF OUTPUT_PAID_TO(Output, Beneficiary) THEN")
      "IF TRUE THEN" bad
  in
  match A.Basic_check.check_source ~filename:"bad.abas" bad with
  | Ok _ -> assert_failure "arbitrary live Boolean filter was accepted"
  | Error error -> assert_equal "ABAS-A4G-FILTER-SHAPE" error.code

let test_closed_diagnostics _ =
  assert_equal "ABAS-A4G-SUM-INTO"
    (parse_error (replace_once source "SUM Output.Lovelace INTO Paid"
                    "SUM Output.Lovelace")).code;
  assert_equal "ABAS-A4G-SUM-ACCUMULATOR"
    (parse_error (replace_once source "SUM Output.Lovelace INTO Paid"
                    "SUM Output.Lovelace INTO")).code;
  assert_equal "ABAS-A4G-NEXT-MISMATCH"
    (parse_error (replace_once source "NEXT Output" "NEXT Wrong")).code;
  assert_equal "ABAS-A4G-LOOP-SHADOW"
    (check_error (replace_once source "DIM Paid AS Lovelace"
                    "DIM Paid AS Lovelace\nDIM Output AS Lovelace")).code;
  assert_equal "ABAS-A4G-SUM-RECEIVER"
    (check_error (replace_once source "SUM Output.Lovelace INTO Paid"
                    "SUM Other.Lovelace INTO Paid")).code;
  let with_other_parameter =
    replace_once source "PARAMETER Beneficiary AS PaymentKeyHash"
      "PARAMETER Beneficiary AS PaymentKeyHash\nPARAMETER Other AS PaymentKeyHash"
  in
  (match
     A.Basic_check.check_source ~skip_single_validator_rule:true
       ~filename:"other-parameter.abas"
       (replace_once with_other_parameter
          "OUTPUT_PAID_TO(Output, Beneficiary)"
          "OUTPUT_PAID_TO(Output, Other)")
   with
   | Ok _ -> ()
   | Error error -> assert_failure (A.Syntax.error_to_string error));
  let with_alias =
    replace_once source "DIM Paid AS Lovelace"
      "DIM Paid AS Lovelace\nLET Alias = Beneficiary"
  in
  assert_equal "ABAS-A4G-BENEFICIARY-BINDING"
    (check_error
       (replace_once with_alias
          "OUTPUT_PAID_TO(Output, Beneficiary)"
          "OUTPUT_PAID_TO(Output, Alias)")).code;
  let with_non_parameter =
    replace_once source "DIM Paid AS Lovelace"
      "DIM Paid AS Lovelace\nDIM Other AS PaymentKeyHash\nOther = Beneficiary"
  in
  assert_equal "ABAS-A4G-BENEFICIARY-BINDING"
    (check_error
       (replace_once with_non_parameter
          "OUTPUT_PAID_TO(Output, Beneficiary)"
          "OUTPUT_PAID_TO(Output, Other)")).code;
  let sum_outside = {|PROGRAM P
DIM Paid AS Lovelace
SUM 1 INTO Paid
ACCEPT
|} in
  assert_equal "ABAS-A4G-SUM-OUTSIDE-LOOP" (check_error sum_outside).code

let test_mixed_case_and_contextual_sum _ =
  let mixed_case = {|cOnTrAcT RecoveryVault
tArGeT Cardano.PlutusV3
vAlIdAtOr Claim sPeNdInG
pArAmEtEr SUM aS PaymentKeyHash
pArAmEtEr Deadline aS PosixTime
pArAmEtEr MinimumPaid aS Lovelace
dIm Paid aS Lovelace
fOr eAcH Output iN tRaNsAcTiOn OuTpUtS uP tO 8
  iF oUtPuT_pAiD_tO(Output, SUM) tHeN
    sUm Output.Lovelace iNtO Paid
  eLsE
    rEqUiRe TRUE
  eNd iF
nExT Output
rEqUiRe tRaNsAcTiOn_SiGnEd_By(SUM)
rEqUiRe tRaNsAcTiOn_VaLiDiTy_StArTs_At_Or_AfTeR(Deadline)
rEqUiRe Paid >= MinimumPaid
aCcEpT
eNd vAlIdAtOr
eNd cOnTrAcT|} in
  let program =
    match A.Syntax_parser.parse ~filename:"mixed-case.abas" mixed_case with
    | Ok program -> program
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  let formatted = A.Syntax_format.format program in
  assert_bool "formatter canonicalizes SUM statement" (contains formatted "SUM Output.Lovelace INTO Paid");
  assert_bool "formatter canonicalizes FOR keyword" (contains formatted "FOR EACH Output IN");
  (match A.Basic_check.check ~skip_single_validator_rule:true program with
   | Ok _ -> ()
   | Error error -> assert_failure (A.Syntax.error_to_string error))

(* Lane 96 item 3: the bare two-validator source is refused by bare check
   (ABAS-E2401 multi-hint); structural assertions run on the enrolled route —
   the factory's own [Basic_check.check_source] call with
   [~skip_single_validator_rule:true] — never the bare public check. *)
let checked_contract () =
  match
    A.Basic_check.check_source ~skip_single_validator_rule:true
      ~filename:"checked.abas" source
  with
  | Ok contract -> contract
  | Error error -> assert_failure (A.Syntax.error_to_string error)

let replace_claim (contract : Core.contract) replacement =
  let validators =
    List.map
      (fun (validator : Core.validator) ->
        if validator.name = "Claim" then replacement validator else validator)
      contract.validators
  in
  { contract with validators }

let claim_of (contract : Core.contract) =
  match List.find_opt (fun (v : Core.validator) -> v.name = "Claim")
          contract.validators with
  | Some claim -> claim
  | None -> assert_failure "missing Claim validator"

let update_reduction (contract : Core.contract) transform =
  replace_claim contract (fun validator ->
      { validator with
        body =
          List.map
            (fun (statement : Core.statement) ->
              match statement.node with
              | Core.Reduce_transaction_outputs _ -> transform statement
              | _ -> statement)
            validator.body })

let shifted_span (span : A.Syntax.span) =
  { span with start = { span.start with column = span.start.column + 1 } }

let forge_name_span (expression : Core.expr) =
  match expression.node with
  | Core.Name binding ->
      { expression with node = Core.Name { binding with span = shifted_span binding.span } }
  | _ -> assert_failure "expected a direct binding name"

let forged_predicate_output (statement : Core.statement) =
  match statement.node with
  | Core.Reduce_transaction_outputs
      { output; max_outputs; bound_span; predicate; contribution; accumulator;
        accumulator_use_span; loop_span; sum_span } ->
      (match predicate.node with
       | Core.Output_paid_to { output = predicate_output; beneficiary } ->
           { statement with
             node = Core.Reduce_transaction_outputs
               { output; max_outputs; bound_span;
                 predicate =
                   { predicate with
                     node = Core.Output_paid_to
                       { output = forge_name_span predicate_output; beneficiary } };
                 contribution; accumulator; accumulator_use_span; loop_span; sum_span } }
       | _ -> assert_failure "expected OUTPUT_PAID_TO predicate")
  | _ -> assert_failure "expected live reduction"

let forged_sum_receiver (statement : Core.statement) =
  match statement.node with
  | Core.Reduce_transaction_outputs
      { output; max_outputs; bound_span; predicate; contribution; accumulator;
        accumulator_use_span; loop_span; sum_span } ->
      (match contribution.node with
       | Core.Field_projection (receiver, field) ->
           { statement with
             node = Core.Reduce_transaction_outputs
               { output; max_outputs; bound_span; predicate;
                 contribution =
                   { contribution with
                     node = Core.Field_projection (forge_name_span receiver, field) };
                 accumulator; accumulator_use_span; loop_span; sum_span } }
       | _ -> assert_failure "expected Lovelace projection contribution")
  | _ -> assert_failure "expected live reduction"

let forged_beneficiary (statement : Core.statement) =
  match statement.node with
  | Core.Reduce_transaction_outputs
      { output; max_outputs; bound_span; predicate; contribution; accumulator;
        accumulator_use_span; loop_span; sum_span } ->
      (match predicate.node with
       | Core.Output_paid_to { output = predicate_output; beneficiary } ->
           { statement with
             node = Core.Reduce_transaction_outputs
               { output; max_outputs; bound_span;
                 predicate =
                   { predicate with
                     node = Core.Output_paid_to
                       { output = predicate_output;
                         beneficiary = forge_name_span beneficiary } };
                 contribution; accumulator; accumulator_use_span; loop_span; sum_span } }
       | _ -> assert_failure "expected OUTPUT_PAID_TO predicate")
  | _ -> assert_failure "expected live reduction"

let assert_live_preflight_rejects contract label =
  match
    E.evaluate_validator_with_context contract ~validator:"Claim"
      { E.signer_bytes = []; validity_lower = Z.zero; outputs = [] } []
  with
  | Error error -> assert_equal ~msg:label E.malformed_core error.code
  | Ok _ -> assert_failure (label ^ " was accepted")

let test_live_binding_identity _ =
  let checked = checked_contract () in
  (match
   E.evaluate_validator_with_context checked ~validator:"Claim"
       { E.signer_bytes = []; validity_lower = Z.zero; outputs = [] }
       [ E.PaymentKeyHash "beneficiary"; E.PosixTime Z.zero;
         E.Lovelace Z.zero ]
   with
   | Ok _ -> ()
   | Error error -> assert_failure (Basic_eval.error_to_string error));
  assert_live_preflight_rejects
    (update_reduction checked forged_predicate_output)
    "forged live output operand";
  assert_live_preflight_rejects
    (update_reduction checked forged_sum_receiver)
    "forged Lovelace projection receiver";
  assert_live_preflight_rejects
    (update_reduction checked forged_beneficiary)
    "forged beneficiary parameter"

let test_forged_core_closed_types _ =
  let contract = checked_contract () in
  let claim = claim_of contract in
  let forged_parameter =
    List.map
      (fun (binding : Core.binding) ->
        if String.lowercase_ascii binding.declared_name = "beneficiary" then
          { binding with typ = Core.TxOutput }
        else binding)
      claim.parameters
  in
  let forged = replace_claim contract
      (fun validator -> { validator with parameters = forged_parameter })
  in
  (match
     E.evaluate_validator_with_context forged ~validator:"Claim"
       { E.signer_bytes = []; validity_lower = Z.zero; outputs = [] } []
   with
   | Error error -> assert_equal E.malformed_core error.code
   | Ok _ -> assert_failure "forged TxOutput parameter was accepted");
  let forged_list =
    { Core.list_name = "ForgedOutputs"; element_type = Core.TxOutput;
      max_size = Z.one; span = contract.span }
  in
  let forged = { contract with
    type_declarations = contract.type_declarations @ [Core.List_declaration forged_list] }
  in
  (match
     E.evaluate_validator_with_context forged ~validator:"Claim"
       { E.signer_bytes = []; validity_lower = Z.zero; outputs = [] } []
   with
   | Error error -> assert_equal E.malformed_core error.code
   | Ok _ -> assert_failure "forged TxOutput list declaration was accepted")

let test_forged_paid_to_outside_reduction _ =
  let contract = checked_contract () in
  let claim = claim_of contract in
  let beneficiary =
    match List.find_opt
            (fun (binding : Core.binding) ->
              String.lowercase_ascii binding.declared_name = "beneficiary")
            claim.parameters with
    | Some binding -> binding
    | None -> assert_failure "missing Beneficiary binding"
  in
  let output =
    { Core.node = Core.Int Z.zero; typ = Core.TxOutput; span = contract.span }
  in
  let expression =
    { Core.node = Core.Output_paid_to
        { output; beneficiary =
            { Core.node = Core.Name beneficiary; typ = Core.PaymentKeyHash;
              span = beneficiary.span } };
      typ = Core.Boolean; span = contract.span }
  in
  let forged = replace_claim contract
      (fun validator ->
        { validator with
          body = [ { Core.id = 0; span = contract.span;
                    node = Core.Require expression } ] })
  in
  (match
     E.evaluate_validator_with_context forged ~validator:"Claim"
       { E.signer_bytes = []; validity_lower = Z.zero; outputs = [] } []
   with
   | Error error ->
       assert_equal Basic_eval.malformed_core error.code;
       assert_equal [] error.trace
   | Ok _ -> assert_failure "forged OUTPUT_PAID_TO outside reduction executed");
  test_live_binding_identity ()

let suite =
  "a4g-fc05-syntax-core" >::: [
    "parse-and-core" >:: test_parse_and_core;
    "lovelace-nominal" >:: test_lovelace_is_nominal;
    "exact-live-diagnostics" >:: test_exact_live_diagnostics;
    "closed-body" >:: test_closed_body;
    "closed-diagnostics" >:: test_closed_diagnostics;
    "mixed-case-contextual-sum" >:: test_mixed_case_and_contextual_sum;
    "forged-core-closed-types" >:: test_forged_core_closed_types;
    "forged-paid-to-outside-reduction" >:: test_forged_paid_to_outside_reduction;
  ]

let () = run_test_tt_main suite
