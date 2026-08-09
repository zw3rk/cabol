open OUnit2

open Cabol_adabasic

module A4f = Basic_vesting_residual
module Core = Basic_core
module Eval = Basic_eval
module Cps = Cabol_cps.Cps_ast

let filename = "a4f-fc01-vesting.abas"

let source =
  "cOnTrAcT Fc01Vesting\n\
   tArGeT Cardano.PlutusV3\n\
   TyPe Signers AS LIST OF PaymentKeyHash MAX 8\n\
   vAlIdAtOr Claim SPENDING\n\
   pArAmEtEr TxSigners AS Signers\n\
   pArAmEtEr Beneficiary AS PaymentKeyHash\n\
   pArAmEtEr TxValidityLower AS PosixTime\n\
   pArAmEtEr Deadline AS PosixTime\n\
   rEqUiRe SIGNER_PRESENT(TxSigners, Beneficiary)\n\
   REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let signer bytes = Eval.PaymentKeyHash bytes

let contains haystack needle =
  let rec scan index =
    if index + String.length needle > String.length haystack then false
    else if String.sub haystack index (String.length needle) = needle then true
    else scan (index + 1)
  in
  scan 0

let signers elements =
  Eval.List
    { type_name = "Signers"; elements = List.map signer elements;
      max_size = Z.of_int 8 }

let fixture ?(elements = [ "head"; "beneficiary"; "tail" ])
    ?(beneficiary = "beneficiary") ?(lower = 100) ?(deadline = 100) () =
  [ signers elements; signer beneficiary; Eval.PosixTime (Z.of_int lower);
    Eval.PosixTime (Z.of_int deadline) ]

let compile ?(elements = [ "head"; "beneficiary"; "tail" ])
    ?(beneficiary = "beneficiary") ?(lower = 100) ?(deadline = 100) () =
  match
    A4f.compile_source ~filename ~source
      (fixture ~elements ~beneficiary ~lower ~deadline ())
  with
  | Ok compiled -> compiled
  | Error error -> assert_failure (A4f.error_to_string error)

let assert_error ~code ~line ~column thunk =
  match thunk () with
  | Ok _ -> assert_failure ("expected A4f error " ^ code)
  | Error error ->
      assert_equal ~printer:(fun value -> value) code error.Syntax.code;
      assert_equal ~printer:(fun value -> value) filename
        error.Syntax.span.start.filename;
      assert_equal ~printer:string_of_int ~msg:"diagnostic line" line
        error.Syntax.span.start.line;
      assert_equal ~printer:string_of_int ~msg:"diagnostic column" column
        error.Syntax.span.start.column

let replace_once source needle replacement =
  match String.index_opt source needle.[0] with
  | None -> assert_failure ("missing replacement needle " ^ needle)
  | Some first ->
      let rec seek index =
        if index + String.length needle > String.length source then
          assert_failure ("missing replacement needle " ^ needle)
        else if String.sub source index (String.length needle) = needle then
          String.sub source 0 index ^ replacement
          ^ String.sub source (index + String.length needle)
              (String.length source - index - String.length needle)
        else seek (index + 1)
      in
      seek first

let with_source new_source thunk =
  match thunk new_source with
  | Ok value -> value
  | Error error -> assert_failure (A4f.error_to_string error)

let rec core_expr_shape (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> "P(" ^ core_expr_shape inner ^ ")"
  | Core.Name binding -> "N(" ^ binding.Core.declared_name ^ ")"
  | Core.Signer_present { signers; signer } ->
      "S(" ^ core_expr_shape signers ^ "," ^ core_expr_shape signer ^ ")"
  | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
      "V(" ^ core_expr_shape validity_lower ^ "," ^ core_expr_shape deadline ^ ")"
  | Core.Bool value -> if value then "TRUE" else "FALSE"
  | Core.Int value -> "I(" ^ Z.to_string value ^ ")"
  | _ -> "OTHER"

let core_statement_shape (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require expression -> "REQUIRE(" ^ core_expr_shape expression ^ ")"
  | Core.Accept -> "ACCEPT"
  | Core.Reject message -> "REJECT(" ^ message ^ ")"
  | _ -> "OTHER"

let canonical_core_shape (contract : Core.contract) =
  ( contract.Core.name,
    List.map
      (fun (validator : Core.validator) ->
        ( validator.Core.name,
          validator.Core.purpose,
          List.map
            (fun (binding : Core.binding) -> binding.Core.declared_name)
            validator.Core.parameters,
          List.map core_statement_shape validator.Core.body ))
      contract.Core.validators )

let test_parse_format_round_trip _ =
  let parsed = with_source source (fun value -> A4f.check_source ~filename value) in
  let formatted =
    match Syntax_parser.parse ~filename source with
    | Error error -> assert_failure (Syntax.error_to_string error)
    | Ok program -> Syntax_format.format program
  in
  let formatted_lines = String.split_on_char '\n' formatted in
  assert_bool "formatter emits concrete CONTRACT text"
    (List.mem "CONTRACT Fc01Vesting" formatted_lines);
  assert_bool "formatter emits concrete VALIDATOR text"
    (List.mem "VALIDATOR Claim SPENDING" formatted_lines);
  assert_bool "formatter retains signer intrinsic"
    (contains formatted "SIGNER_PRESENT(TxSigners, Beneficiary)");
  assert_bool "formatter retains validity intrinsic"
    (contains formatted
       "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)");
  let formatted_checked =
    with_source formatted (fun value ->
        A4f.check_source ~filename:"a4f-formatted.abas" value)
  in
  assert_equal ~msg:"formatted source preserves canonical Core shape/order"
    (canonical_core_shape parsed) (canonical_core_shape formatted_checked);
  let reparsed =
    match Syntax_parser.parse ~filename formatted with
    | Error error -> assert_failure (Syntax.error_to_string error)
    | Ok program -> program
  in
  let reformatted = Syntax_format.format reparsed in
  assert_equal formatted reformatted;
  match parsed.Core.validators with
  | [ validator ] ->
      assert_equal
        [ "TxSigners"; "Beneficiary"; "TxValidityLower"; "Deadline" ]
        (List.map (fun (binding : Core.binding) -> binding.Core.declared_name)
           validator.Core.parameters);
      (match validator.body with
       | { Core.node = Core.Require first; _ }
         :: { Core.node = Core.Require second; _ } :: _ ->
           (match first.Core.node, second.Core.node with
            | Core.Signer_present _, Core.Validity_starts_at_or_after _ -> ()
            | _ -> assert_failure "A4f Core intrinsic order changed")
       | _ -> assert_failure "expected two REQUIRE statements")
  | _ -> assert_failure "expected one validator"

let test_checker_diagnostics _ =
  let mixed_case =
    replace_once source "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
      "vAlIdItY_sTaRtS_aT_oR_aFtEr(TxValidityLower, Deadline)"
  in
  (match A4f.check_source ~filename mixed_case with
   | Ok _ -> ()
   | Error error ->
       assert_failure
         ("mixed-case validity intrinsic was rejected: "
          ^ A4f.error_to_string error));
  let arity =
    replace_once source "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
      "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower)"
  in
  assert_error ~code:A4f.validity_starts_at_or_after_arity ~line:10 ~column:9
    (fun () -> A4f.check_source ~filename arity);
  let lower =
    replace_once source "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
      "VALIDITY_STARTS_AT_OR_AFTER(Beneficiary, Deadline)"
  in
  assert_error ~code:A4f.validity_starts_at_or_after_lower_type ~line:10 ~column:37
    (fun () -> A4f.check_source ~filename lower);
  let deadline =
    replace_once source "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
      "VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Beneficiary)"
  in
  assert_error ~code:A4f.validity_starts_at_or_after_deadline_type ~line:10
    ~column:54 (fun () -> A4f.check_source ~filename deadline);
  let collision =
    replace_once source "vAlIdAtOr Claim SPENDING\n"
      "FUNCTION validity_starts_at_or_after() AS Boolean\nRETURN TRUE\nEND FUNCTION\n\
       vAlIdAtOr Claim SPENDING\n"
  in
  assert_error ~code:A4f.validity_starts_at_or_after_function_collision ~line:4
    ~column:10 (fun () -> A4f.check_source ~filename collision)

let assert_reference_and_cek ~elements ~beneficiary ~lower ~deadline ~accepted =
  let compiled = compile ~elements ~beneficiary ~lower ~deadline () in
  let reference =
    Eval.evaluate_validator compiled.A4f.prepared.contract
      ~validator:compiled.A4f.prepared.validator.Core.name
      (fixture ~elements ~beneficiary ~lower ~deadline ())
  in
  let cek = A4f.evaluate_compiled compiled in
  let reference_accepts =
    match reference with
    | Ok { Eval.decision = Eval.Accepted; _ } -> true
    | Ok { decision = Eval.Rejected _; _ } -> false
    | Error error -> assert_failure (Eval.error_to_string error)
  in
  assert_equal ~printer:string_of_bool accepted reference_accepts;
  if accepted then
    assert_bool "accepted case must be CEK unit success"
      (Cabol_backend.Eval_reference.is_unit_success cek)
  else
    assert_bool "rejected case must be a CEK failure"
      (Cabol_backend.Eval_reference.is_failure cek)

let test_reference_and_cek_matrix _ =
  assert_reference_and_cek ~elements:[ "a"; "beneficiary" ] ~beneficiary:"beneficiary"
    ~lower:100 ~deadline:100 ~accepted:true;
  assert_reference_and_cek ~elements:[ "a"; "beneficiary" ] ~beneficiary:"beneficiary"
    ~lower:101 ~deadline:100 ~accepted:true;
  assert_reference_and_cek ~elements:[ "a"; "missing" ] ~beneficiary:"beneficiary"
    ~lower:100 ~deadline:100 ~accepted:false;
  assert_reference_and_cek ~elements:[ "a"; "beneficiary" ] ~beneficiary:"beneficiary"
    ~lower:99 ~deadline:100 ~accepted:false

let rec primops term =
  match term with
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> []
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      primops left @ primops right
  | Cps.TApp (fn, args) -> primops fn @ List.concat_map primops args
  | Cps.TContApp (_, args) -> List.concat_map primops args
  | Cps.TPrimApp (op, args, _) -> op :: List.concat_map primops args
  | Cps.TIf (condition, then_branch, else_branch) ->
      primops condition @ primops then_branch @ primops else_branch
  | Cps.TSelect (inner, _) | Cps.THalt inner -> primops inner

let count expected ops = List.length (List.filter (( = ) expected) ops)

let rec find_lte_operands term =
  match term with
  | Cps.TPrimApp (Cps.PLte, [ Cps.TValue (Cps.VInt deadline);
                               Cps.TValue (Cps.VInt lower) ], _) ->
      Some (deadline, lower)
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> None
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      (match find_lte_operands left with
       | Some result -> Some result
       | None -> find_lte_operands right)
  | Cps.TApp (fn, args) ->
      (match find_lte_operands fn with
       | Some result -> Some result
       | None -> List.find_map find_lte_operands args)
  | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) ->
      List.find_map find_lte_operands args
  | Cps.TIf (condition, then_branch, else_branch) ->
      (match find_lte_operands condition with
       | Some result -> Some result
       | None ->
           (match find_lte_operands then_branch with
            | Some result -> Some result
            | None -> find_lte_operands else_branch))
  | Cps.TSelect (inner, _) | Cps.THalt inner -> find_lte_operands inner

let rec count_lambdas term =
  match term with
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> 0
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      count_lambdas left + count_lambdas right
  | Cps.TApp (Cps.TValue (Cps.VBuiltin "lambda"), [ _; body ]) ->
      1 + count_lambdas body
  | Cps.TApp (fn, args) ->
      count_lambdas fn + List.fold_left (fun n arg -> n + count_lambdas arg) 0 args
  | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) ->
      List.fold_left (fun n arg -> n + count_lambdas arg) 0 args
  | Cps.TIf (condition, then_branch, else_branch) ->
      count_lambdas condition + count_lambdas then_branch
      + count_lambdas else_branch
  | Cps.TSelect (inner, _) | Cps.THalt inner -> count_lambdas inner

let test_residual_shape _ =
  let compiled =
    compile ~elements:[ "head"; "beneficiary"; "tail" ] ~lower:99 ~deadline:100 ()
  in
  let ops = primops compiled.A4f.lowering.program.Cps.body in
  assert_equal ~printer:string_of_int 3 (count Cps.PBData ops);
  assert_equal ~printer:string_of_int 3 (count Cps.PMkCons ops);
  assert_equal ~printer:string_of_int 3 (count Cps.PHeadList ops);
  assert_equal ~printer:string_of_int 3 (count Cps.PTailList ops);
  assert_equal ~printer:string_of_int 3 (count Cps.PUnBData ops);
  assert_equal ~printer:string_of_int 3 (count Cps.PEqualsByteString ops);
  assert_equal ~printer:string_of_int 1 (count Cps.PLte ops);
  assert_equal ~printer:string_of_int 1 (count Cps.PMkNilData ops);
  List.iter
    (fun op -> assert_equal ~printer:string_of_int 0 (count op ops))
    [ Cps.PListContains; Cps.PListLength; Cps.PListNth; Cps.PAdd ];
  assert_equal (Some (100, 99))
    (find_lte_operands compiled.A4f.lowering.program.Cps.body);
  assert_equal ~printer:string_of_int 1
    (count_lambdas compiled.A4f.lowering.program.Cps.body);
  assert_bool "signer equality appears in UPLC"
    (contains (Option.get compiled.A4f.outcome.artifacts).uplc_text
       "equalsByteString");
  assert_bool "time less-than-equals appears in UPLC"
    (contains (Option.get compiled.A4f.outcome.artifacts).uplc_text
       "lessThanEqualsInteger");
  assert_equal Cabol_backend.Backend_artifacts.Fixture_residual
    (Option.get (Option.get compiled.A4f.outcome.artifacts).residual_mode);
  assert_equal Cabol_backend.Backend_input.No_fields compiled.A4f.input.field_strategy;
  assert_equal [ "ctx" ] compiled.A4f.lowering.program.Cps.params

let test_artifact_evidence_and_determinism _ =
  let first = compile ~elements:[ "x"; "beneficiary"; "x" ] () in
  let second = compile ~elements:[ "x"; "beneficiary"; "x" ] () in
  let first_artifacts = Option.get first.A4f.outcome.artifacts in
  let second_artifacts = Option.get second.A4f.outcome.artifacts in
  assert_equal 3468 (String.length first_artifacts.uplc_text);
  assert_equal 2718
    (String.length (Option.get first_artifacts.uplc_compact_text));
  assert_equal 2651 (String.length (Option.get first_artifacts.source_map_v3));
  assert_equal first_artifacts.uplc_text second_artifacts.uplc_text;
  assert_equal first_artifacts.uplc_compact_text second_artifacts.uplc_compact_text;
  assert_equal first_artifacts.build_fingerprint second_artifacts.build_fingerprint;
  assert_equal first_artifacts.source_map_v3 second_artifacts.source_map_v3;
  assert_bool "source map is emitted"
    (Option.is_some first_artifacts.source_map_v3);
  assert_bool "source map names the real source"
    (contains (Option.get first_artifacts.source_map_v3) filename);
  let generated_locations = first.A4f.lowering.source_map_locs.loc_map in
  let assert_generated_require_line line =
    assert_bool
      (Printf.sprintf "source map has generated location for REQUIRE line %d" line)
      (List.exists
         (fun (name, location) ->
           String.length name >= 4
           && String.sub name 0 4 = "a4c_"
           && String.equal location.Cabol_common.Ast.filename filename
           && location.Cabol_common.Ast.line_start = line)
         generated_locations)
  in
  assert_generated_require_line 9;
  assert_generated_require_line 10;
  assert_equal "fixture-residual"
    (Cabol_backend.Backend_artifacts.string_of_residual_mode
       (Option.get first_artifacts.residual_mode));
  assert_bool "uplc has a bounded size" (String.length first_artifacts.uplc_text < 20000);
  assert_bool "compact uplc has a bounded size"
    (String.length (Option.get first_artifacts.uplc_compact_text) < 12000);
  assert_bool "source map has a bounded size"
    (String.length (Option.get first_artifacts.source_map_v3) < 30000)

let test_fixture_and_shape_fail_closed _ =
  assert_error ~code:A4f.fixture_arity ~line:4 ~column:1
    (fun () -> A4f.prepare_source ~filename ~source [ signer "x" ]);
  assert_error ~code:A4f.fixture_nominal_mismatch ~line:4 ~column:1
    (fun () -> A4f.prepare_source ~filename ~source
       [ Eval.List { type_name = "Other"; elements = [ signer "x" ]; max_size = Z.of_int 8 };
         signer "beneficiary"; Eval.PosixTime (Z.of_int 100);
         Eval.PosixTime (Z.of_int 100) ]);
  let outside_ocaml_int =
    Eval.PosixTime (Z.of_string "9223372036854775808")
  in
  assert_error ~code:A4f.fixture_time_range ~line:4 ~column:1
    (fun () ->
      A4f.prepare_source ~filename ~source
        [ signers [ "x" ]; signer "beneficiary"; outside_ocaml_int;
          Eval.PosixTime (Z.of_int 100) ]);
  let unsupported =
    replace_once source "rEqUiRe SIGNER_PRESENT(TxSigners, Beneficiary)"
      "REQUIRE TRUE"
  in
  assert_error ~code:A4f.fixture_missing_signer_present ~line:9 ~column:9
    (fun () -> A4f.compile_source ~filename ~source:unsupported (fixture ()));
  let missing_validity =
    replace_once source "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)"
      "REQUIRE TRUE"
  in
  assert_error ~code:A4f.fixture_missing_validity ~line:10 ~column:9
    (fun () -> A4f.compile_source ~filename ~source:missing_validity (fixture ()))

let suite =
  "a4f-fc01-vesting" >::: [
    "parse-format-round-trip" >:: test_parse_format_round_trip;
    "checker-diagnostics" >:: test_checker_diagnostics;
    "reference-and-cek-matrix" >:: test_reference_and_cek_matrix;
    "residual-shape" >:: test_residual_shape;
    "artifact-evidence-and-determinism" >:: test_artifact_evidence_and_determinism;
    "fixture-and-shape-fail-closed" >:: test_fixture_and_shape_fail_closed;
  ]

let () = run_test_tt_main suite
