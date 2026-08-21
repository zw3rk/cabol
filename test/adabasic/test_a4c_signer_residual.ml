open OUnit2

open Cabol_adabasic

module A4c = Basic_signer_residual
module Core = Basic_core
module Eval = Basic_eval
module Cps = Cabol_cps.Cps_ast

let filename = "a4c-signer.abas"

let source =
  "CONTRACT SignerGate\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER RequiredSigner AS PaymentKeyHash\n\
   REQUIRE SIGNER_PRESENT(TxSigners, RequiredSigner)\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let signer bytes = Eval.PaymentKeyHash bytes

let signers elements =
  Eval.List
    { type_name = "Signers"; elements = List.map signer elements;
      max_size = Z.of_int 8 }

let prepare elements required =
  match A4c.prepare_source ~filename ~source [ signers elements; signer required ] with
  | Ok prepared -> prepared
  | Error error -> assert_failure (A4c.error_to_string error)

let compile elements required =
  match A4c.compile_source ~filename ~source
          [ signers elements; signer required ] with
  | Ok compiled -> compiled
  | Error error -> assert_failure (A4c.error_to_string error)

let assert_error ~code ~line ~column thunk =
  match thunk () with
  | Ok _ -> assert_failure ("expected A4c error " ^ code)
  | Error error ->
      assert_equal code error.Syntax.code;
      assert_equal filename error.Syntax.span.start.filename;
      assert_equal line error.Syntax.span.start.line;
      assert_equal column error.Syntax.span.start.column

let find_signer_expression contract =
  match contract.Core.validators with
  | [ validator ] ->
      (match validator.Core.body with
       | { Core.node = Core.Require expression; _ } :: _ ->
           (match expression.Core.node with
            | Core.Signer_present { signers; signer } -> expression, signers, signer
            | _ -> assert_failure "expected Signer_present Core node")
       | _ -> assert_failure "expected REQUIRE as first body statement")
  | _ -> assert_failure "expected one validator"

let test_checked_core_spans _ =
  match A4c.check_source ~filename source with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok contract ->
      let expression, signers, required = find_signer_expression contract in
      assert_equal filename expression.Core.span.start.filename;
      assert_equal 7 expression.Core.span.start.line;
      assert_equal 9 expression.Core.span.start.column;
      assert_equal 7 expression.Core.span.stop.line;
      assert_equal 50 expression.Core.span.stop.column;
      assert_equal 7 signers.Core.span.start.line;
      assert_equal 24 signers.Core.span.start.column;
      assert_equal 7 required.Core.span.start.line;
      assert_equal 35 required.Core.span.start.column

let test_prepared_order_and_nominality _ =
  let values = [ ""; "a"; "a"; "m"; "z" ] in
  let prepared = prepare values "m" in
  assert_equal "Signers" prepared.A4c.list_type_name;
  assert_equal (Z.of_int 8) prepared.A4c.declared_max;
  assert_equal values prepared.A4c.signer_bytes;
  assert_equal "m" prepared.A4c.required_bytes

let test_cek_agrees_with_basic_eval _ =
  let cases =
    [ ([], "missing");
      ([ "wanted" ], "wanted");
      ([ "head"; "wanted"; "tail" ], "wanted");
      ([ "head"; "tail"; "wanted" ], "wanted");
      ([ "wanted"; "middle"; "wanted" ], "wanted");
      ([ "head"; "middle" ], "missing");
      ([ "k0"; "k1"; "k2"; "k3"; "k4"; "k5"; "k6"; "k7" ], "k7");
      ([ "\000\255"; "x"; "\000\255" ], "\000\255") ]
  in
  List.iter
    (fun (elements, required) ->
      let compiled = compile elements required in
      let cek = A4c.evaluate_compiled compiled in
      let reference =
        Eval.evaluate_validator compiled.A4c.prepared.contract
          ~validator:compiled.A4c.prepared.validator.Core.name
          [ signers elements; signer required ]
      in
      match reference with
      | Ok { Eval.decision = Eval.Accepted; _ } ->
          assert_bool
            (Printf.sprintf "Basic_eval accepted; CEK outcome: %s"
               (Cabol_backend.Eval_reference.string_of_outcome cek))
            (Cabol_backend.Eval_reference.is_unit_success cek)
      | Ok { decision = Eval.Rejected _; _ } ->
          assert_bool
            (Printf.sprintf "Basic_eval rejected; CEK outcome: %s"
               (Cabol_backend.Eval_reference.string_of_outcome cek))
            (Cabol_backend.Eval_reference.is_failure cek)
      | Error error -> assert_failure (Eval.error_to_string error))
    cases

let test_bound_and_nominal_errors _ =
  let too_long =
    List.init 9 (fun index -> Printf.sprintf "k%d" index)
  in
  assert_error ~code:A4c.residual_bound_exceeded ~line:7 ~column:24
    (fun () -> A4c.prepare_source ~filename ~source
       [ signers too_long; signer "k8" ]);
  let declared_nine =
    match String.index_opt source '8' with
    | None -> source
    | Some index ->
        String.mapi (fun current value -> if current = index then '9' else value)
          source
  in
  (match
     A4c.prepare_source ~filename ~source:declared_nine
       [ Eval.List
           { type_name = "Signers"; elements = [ signer "x" ];
             max_size = Z.of_int 9 };
         signer "x" ]
   with
   | Error error ->
       assert_failure
         ("MAX 9 must not die as a teaching cap of 8: "
          ^ A4c.error_to_string error)
   | Ok prepared ->
       assert_equal (Z.of_int 9) prepared.A4c.declared_max);
  assert_error ~code:A4c.fixture_nominal_mismatch ~line:7 ~column:24
    (fun () -> A4c.prepare_source ~filename ~source
       [ Eval.List
           { type_name = "Other"; elements = [ signer "x" ];
             max_size = Z.of_int 8 };
         signer "x" ]);
  assert_error ~code:A4c.fixture_nominal_mismatch ~line:7 ~column:24
    (fun () -> A4c.prepare_source ~filename ~source
       [ Eval.List
           { type_name = "Signers"; elements = [ signer "x" ];
             max_size = Z.of_int 7 };
         signer "x" ]);
  assert_error ~code:A4c.fixture_nominal_mismatch ~line:7 ~column:24
    (fun () -> A4c.prepare_source ~filename ~source
       [ Eval.List
           { type_name = "Signers"; elements = [ Eval.ByteString "x" ];
             max_size = Z.of_int 8 };
         signer "x" ]);
  assert_error ~code:A4c.fixture_nominal_mismatch ~line:7 ~column:35
    (fun () -> A4c.prepare_source ~filename ~source
       [ signers [ "x" ]; Eval.ByteString "x" ]);
  assert_error ~code:A4c.fixture_nominal_mismatch ~line:7 ~column:35
    (fun () -> A4c.prepare_source ~filename ~source
       [ signers [ "x" ]; Eval.Credential "x" ])

let rec primops term =
  match term with
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> []
  | Cps.TLet (_, left, right) -> primops left @ primops right
  | Cps.TLetCont (_, _, body, rest) -> primops body @ primops rest
  | Cps.TApp (fn, args) -> primops fn @ List.concat_map primops args
  | Cps.TContApp (_, args) -> List.concat_map primops args
  | Cps.TPrimApp (op, args, _) -> op :: List.concat_map primops args
  | Cps.TIf (condition, then_branch, else_branch) ->
      primops condition @ primops then_branch @ primops else_branch
  | Cps.TSelect (term, _) -> primops term
  | Cps.THalt term -> primops term

let has_primop expected ops = List.exists (fun op -> op = expected) ops

let count_primop expected ops =
  List.length (List.filter (fun op -> op = expected) ops)

let starts_with prefix value =
  let prefix_length = String.length prefix in
  String.length value >= prefix_length
  && String.sub value 0 prefix_length = prefix

let backend_location_of_span (span : Syntax.span) =
  { Cabol_common.Ast.filename = span.Syntax.start.filename;
    line_start = span.Syntax.start.line;
    line_end = span.Syntax.stop.line;
    col_start = span.Syntax.start.column;
    col_end = span.Syntax.stop.column }

let rec cps_binders term =
  match term with
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> []
  | Cps.TLet (name, left, body) ->
      name :: (cps_binders left @ cps_binders body)
  | Cps.TLetCont (continuation, parameters, body, rest) ->
      continuation :: parameters @ cps_binders body @ cps_binders rest
  | Cps.TApp (fn, args) -> cps_binders fn @ List.concat_map cps_binders args
  | Cps.TContApp (_, args) -> List.concat_map cps_binders args
  | Cps.TPrimApp (_, args, _) -> List.concat_map cps_binders args
  | Cps.TIf (condition, then_branch, else_branch) ->
      cps_binders condition @ cps_binders then_branch
      @ cps_binders else_branch
  | Cps.TSelect (term, _) -> cps_binders term
  | Cps.THalt term -> cps_binders term

let cps_program_binders (program : Cps.program) =
  program.Cps.params @ cps_binders program.Cps.body

let contains haystack needle =
  let haystack_length = String.length haystack in
  let needle_length = String.length needle in
  let rec scan index =
    if index + needle_length > haystack_length then false
    else if String.sub haystack index needle_length = needle then true
    else scan (index + 1)
  in
  scan 0

let first_some left right =
  match left with Some _ -> left | None -> right ()

let rec count_lambdas term =
  match term with
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> 0
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      count_lambdas left + count_lambdas right
  | Cps.TApp (Cps.TValue (Cps.VBuiltin "lambda"), [ Cps.TVar _; body ]) ->
      1 + count_lambdas body
  | Cps.TApp (fn, args) ->
      count_lambdas fn + List.fold_left (fun n arg -> n + count_lambdas arg) 0 args
  | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) ->
      List.fold_left (fun n arg -> n + count_lambdas arg) 0 args
  | Cps.TIf (condition, then_branch, else_branch) ->
      count_lambdas condition + count_lambdas then_branch
      + count_lambdas else_branch
  | Cps.TSelect (inner, _) | Cps.THalt inner -> count_lambdas inner

let rec find_membership_lambda term =
  match term with
  | Cps.TLet (name,
      Cps.TApp (Cps.TValue (Cps.VBuiltin "lambda"),
        [ Cps.TVar parameter; body ]), _rest)
    when starts_with "a4c_signer_membership_" name ->
      Some (name, parameter, body)
  | Cps.TLet (_, left, right) ->
      first_some (find_membership_lambda left)
        (fun () -> find_membership_lambda right)
  | Cps.TLetCont (_, _, body, rest) ->
      first_some (find_membership_lambda body)
        (fun () -> find_membership_lambda rest)
  | Cps.TApp (fn, args) ->
      first_some (find_membership_lambda fn)
        (fun () -> List.find_map find_membership_lambda args)
  | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) ->
      List.find_map find_membership_lambda args
  | Cps.TIf (condition, then_branch, else_branch) ->
      first_some (find_membership_lambda condition)
        (fun () ->
          first_some (find_membership_lambda then_branch)
            (fun () -> find_membership_lambda else_branch))
  | Cps.TSelect (inner, _) | Cps.THalt inner -> find_membership_lambda inner
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> None

let rec membership_call_bytes name term =
  let here, children =
    match term with
    | Cps.TApp (Cps.TVar called, [ Cps.TValue (Cps.VByteString bytes) ])
      when String.equal called name -> [ Bytes.to_string bytes ], []
    | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> [], []
    | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
        [], [ left; right ]
    | Cps.TApp (fn, args) -> [], fn :: args
    | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) -> [], args
    | Cps.TIf (condition, then_branch, else_branch) ->
        [], [ condition; then_branch; else_branch ]
    | Cps.TSelect (inner, _) | Cps.THalt inner -> [], [ inner ]
  in
  here @ List.concat_map (membership_call_bytes name) children

let test_cps_backend_shape _ =
  let compiled = compile [ "head"; "\000\255"; "tail" ] "\000\255" in
  let ops = primops compiled.A4c.lowering.program.Cps.body in
  List.iter
    (fun (expected, count) ->
      assert_equal count (count_primop expected ops))
    [ (Cps.PBData, 3); (Cps.PMkCons, 3); (Cps.PHeadList, 3);
      (Cps.PTailList, 3); (Cps.PUnBData, 3); (Cps.PEqualsByteString, 3);
      (Cps.PMkNilData, 1) ];
  assert_equal 1 (count_lambdas compiled.A4c.lowering.program.Cps.body);
  let membership_name, _query, membership_body =
    match find_membership_lambda compiled.A4c.lowering.program.Cps.body with
    | Some result -> result
    | None -> assert_failure "missing shared membership lambda"
  in
  let membership_ops = primops membership_body in
  List.iter
    (fun op -> assert_equal 3 (count_primop op membership_ops))
    [ Cps.PHeadList; Cps.PTailList; Cps.PUnBData; Cps.PEqualsByteString ];
  assert_equal [ "\000\255" ]
    (membership_call_bytes membership_name compiled.A4c.lowering.program.Cps.body);
  assert_bool "no generic/host list membership primop"
    (not (has_primop Cps.PListContains ops));
  let input = compiled.A4c.input in
  assert_equal Cabol_backend.Backend_input.No_fields input.field_strategy;
  assert_equal "adabasic" input.language_id;
  assert_equal (Some Cabol_kernel.Script_context.Spending) input.purpose;
  assert_equal [ { Cabol_backend.Backend_input.path = filename;
                   content = Some source } ] input.source_files;
  (match input.source_map_locs with
   | None -> assert_failure "A4c source-map locations are absent"
   | Some locs ->
       assert_bool "non-empty source-map location table" (locs.loc_map <> []);
       assert_bool "original filename is mapped"
         (List.exists
            (fun (_, loc) -> String.equal filename loc.Cabol_common.Ast.filename)
            locs.loc_map);
       assert_bool "intrinsic name maps to call location"
         (List.exists
            (fun (_, loc) ->
              String.equal filename loc.Cabol_common.Ast.filename
              && loc.Cabol_common.Ast.line_start = 7
              && loc.Cabol_common.Ast.col_start = 9)
            locs.loc_map);
       assert_bool "list operand names map to operand location"
         (List.exists
            (fun (_, loc) ->
              String.equal filename loc.Cabol_common.Ast.filename
              && loc.Cabol_common.Ast.line_start = 7
              && loc.Cabol_common.Ast.col_start = 24)
            locs.loc_map);
       assert_bool "required operand names map to operand location"
         (List.exists
            (fun (_, loc) ->
              String.equal filename loc.Cabol_common.Ast.filename
              && loc.Cabol_common.Ast.line_start = 7
              && loc.Cabol_common.Ast.col_start = 35)
            locs.loc_map);
       assert_bool "generated use locations are present" (locs.use_locs <> []);
       assert_equal (List.map fst locs.use_locs) locs.use_site_names;
       List.iter
         (fun (name, loc) ->
           assert_equal (Some loc) (List.assoc_opt name locs.loc_map))
         locs.use_locs);
  match compiled.A4c.outcome.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "A4c compile returned no artifact"
  | Some artifacts ->
      assert_equal
        (Some Cabol_backend.Backend_artifacts.Fixture_residual)
        artifacts.Cabol_backend.Backend_artifacts.residual_mode;
      assert_bool "A4c source map emitted"
        (Option.is_some artifacts.source_map_v3);
      List.iter
        (fun builtin ->
          assert_bool ("A4c UPLC contains " ^ builtin)
            (contains artifacts.uplc_text builtin))
        [ "bData"; "mkCons"; "mkNilData"; "headList"; "tailList";
          "unBData"; "equalsByteString" ];
      assert_bool "A4c source map names exact original source"
        (match artifacts.source_map_v3 with
         | None -> false
         | Some map ->
             contains map ("\"sources\": [\"" ^ filename ^ "\"]"));
      assert_bool "A4c source map has generated name"
        (match artifacts.source_map_v3 with
         | None -> false
         | Some map -> contains map "\"names\": [\""
                      && contains map "a4c_");
      assert_bool "A4c source map has mappings"
        (match artifacts.source_map_v3 with
         | None -> false
         | Some map -> not (contains map "\"mappings\": \"\""))

let if_source =
  "CONTRACT SignerIf\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER RequiredSigner AS PaymentKeyHash\n\
   IF SIGNER_PRESENT(TxSigners, RequiredSigner) THEN\n\
   ACCEPT\n\
   ELSE\n\
   REJECT \"not signed\"\n\
   END IF\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_if_branch _ =
  let compile_if elements required =
    match A4c.compile_source ~filename:"a4c-if.abas" ~source:if_source
            [ signers elements; signer required ] with
    | Ok compiled -> compiled
    | Error error -> assert_failure (A4c.error_to_string error)
  in
  assert_bool "IF present branch accepts"
    (Cabol_backend.Eval_reference.is_unit_success
       (A4c.evaluate_compiled (compile_if [ "a"; "b" ] "b")));
  assert_bool "IF absent branch rejects"
    (Cabol_backend.Eval_reference.is_failure
       (A4c.evaluate_compiled (compile_if [ "a"; "b" ] "c")))

let two_require_source =
  "CONTRACT SignerTwoRequires\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER RequiredSigner AS PaymentKeyHash\n\
   REQUIRE SIGNER_PRESENT(TxSigners, RequiredSigner)\n\
   REQUIRE SIGNER_PRESENT(TxSigners, RequiredSigner)\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_condition_names_are_collision_free _ =
  let compile_two elements required =
    match A4c.compile_source ~filename:"a4c-two-requires.abas"
            ~source:two_require_source
            [ signers elements; signer required ] with
    | Ok compiled -> compiled
    | Error error -> assert_failure (A4c.error_to_string error)
  in
  let accepted = compile_two [ "a" ] "a" in
  let rejected = compile_two [ "a" ] "b" in
  assert_bool "both REQUIRE conditions accept"
    (Cabol_backend.Eval_reference.is_unit_success
       (A4c.evaluate_compiled accepted));
  assert_bool "both REQUIRE conditions reject"
    (Cabol_backend.Eval_reference.is_failure
       (A4c.evaluate_compiled rejected));
  let names = cps_program_binders accepted.A4c.lowering.program in
  let unique_names = List.sort_uniq String.compare names in
  assert_equal ~msg:"all CPS binders and continuations are unique"
    (List.length names) (List.length unique_names);
  let result_names =
    List.filter (starts_with "a4c_require_ok_") names
  in
  assert_equal ~msg:"two fresh REQUIRE result binders" 2
    (List.length result_names);
  let locations = accepted.A4c.lowering.source_map_locs.loc_map in
  let result_locations =
    List.map
      (fun name ->
        match List.assoc_opt name locations with
        | Some location -> location
        | None -> assert_failure ("missing location for " ^ name))
      result_names
    |> List.sort (fun left right ->
           compare left.Cabol_common.Ast.line_start
             right.Cabol_common.Ast.line_start)
  in
  let expected_locations =
    match A4c.check_source ~filename:"a4c-two-requires.abas"
            two_require_source with
    | Error error -> assert_failure (A4c.error_to_string error)
    | Ok { Core.validators = [ validator ]; _ } ->
        List.filter_map
          (fun (statement : Core.statement) ->
            match statement.Core.node with
            | Core.Require _ -> Some (backend_location_of_span statement.Core.span)
            | _ -> None)
          validator.Core.body
    | Ok _ -> assert_failure "expected one validator"
  in
  assert_equal ~msg:"REQUIRE result binders use exact owning statement spans"
    expected_locations result_locations

let test_deterministic_compile _ =
  let first = compile [ "a"; "\000\255"; "a" ] "\000\255" in
  let second = compile [ "a"; "\000\255"; "a" ] "\000\255" in
  assert_equal first.A4c.lowering.program second.A4c.lowering.program;
  assert_equal first.A4c.lowering.source_map_locs
    second.A4c.lowering.source_map_locs;
  assert_equal first.A4c.outcome.Cabol_backend.Compile.artifacts
    second.A4c.outcome.Cabol_backend.Compile.artifacts

let mutate_body contract node =
  match contract.Core.validators with
  | [ validator ] ->
      { contract with
        Core.validators =
          [ { validator with
              Core.body =
                [ { id = 0; span = validator.Core.span; node } ] } ] }
  | _ -> assert_failure "expected one validator"

let replace_body contract statement =
  match contract.Core.validators with
  | [ validator ] ->
      { contract with
        Core.validators = [ { validator with Core.body = [ statement ] } ] }
  | _ -> assert_failure "expected one validator"

let handcrafted_span =
  { Syntax.start =
      { Syntax.filename = "a4c-handcrafted.abas"; line = 17; column = 4 };
    stop =
      { Syntax.filename = "a4c-handcrafted.abas"; line = 17; column = 19 } }

let assert_core_error ~code ~span thunk =
  match thunk () with
  | Ok _ -> assert_failure ("expected A4c error " ^ code)
  | Error error ->
      assert_equal code error.Syntax.code;
      assert_equal span error.Syntax.span

let test_malformed_core_is_closed _ =
  let contract =
    match A4c.check_source ~filename source with
    | Ok contract -> contract
    | Error error -> assert_failure (Syntax.error_to_string error)
  in
  let span = contract.Core.span in
  let bad_integer =
    { Core.node = Core.Binary (Core.Add,
        { node = Core.Int Z.one; typ = Core.Integer; span },
        { node = Core.Int Z.one; typ = Core.Integer; span });
      typ = Core.Integer; span }
  in
  let bad = mutate_body contract (Core.Require bad_integer) in
  assert_error ~code:A4c.unsupported_core_expression ~line:span.start.line
    ~column:span.start.column
    (fun () -> A4c.compile_core ~filename ~source bad
       [ signers [ "x" ]; signer "x" ])

let test_handcrafted_core_fails_closed _ =
  let contract =
    match A4c.check_source ~filename source with
    | Ok contract -> contract
    | Error error -> assert_failure (Syntax.error_to_string error)
  in
  let call_signature =
    { Core.name = "Unsupported"; parameters = []; return_type = Core.Boolean;
      span = handcrafted_span }
  in
  let call =
    { Core.node = Core.Call (call_signature, []); typ = Core.Boolean;
      span = handcrafted_span }
  in
  let call_statement =
    { Core.id = 101; span = handcrafted_span; node = Core.Require call }
  in
  assert_core_error ~code:A4c.unsupported_core_expression
    ~span:handcrafted_span
    (fun () -> A4c.compile_core ~filename ~source
       (replace_body contract call_statement)
       [ signers [ "x" ]; signer "x" ]);
  let declared =
    { Core.declared_name = "Declared"; typ = Core.Boolean; kind = Core.Let;
      span = handcrafted_span }
  in
  let declare_statement =
    { Core.id = 102; span = handcrafted_span; node = Core.Declare declared }
  in
  assert_core_error ~code:A4c.unsupported_core_statement
    ~span:handcrafted_span
    (fun () -> A4c.compile_core ~filename ~source
       (replace_body contract declare_statement)
       [ signers [ "x" ]; signer "x" ]);
  let loop_binding =
    { Core.declared_name = "Item"; typ = Core.Integer;
      kind = Core.Loop_variable; span = handcrafted_span }
  in
  let iterable =
    { Core.node = Core.Int Z.zero; typ = Core.Integer; span = handcrafted_span }
  in
  let for_each_statement =
    { Core.id = 103; span = handcrafted_span;
      node = Core.For_each (loop_binding, iterable, []) }
  in
  assert_core_error ~code:A4c.unsupported_core_statement
    ~span:handcrafted_span
    (fun () -> A4c.compile_core ~filename ~source
       (replace_body contract for_each_statement)
       [ signers [ "x" ]; signer "x" ])

let suite =
  "a4c-signer-residual" >::: [
    "checked-core-spans" >:: test_checked_core_spans;
    "prepared-order-and-nominality" >:: test_prepared_order_and_nominality;
    "cek-agrees-with-basic-eval" >:: test_cek_agrees_with_basic_eval;
    "bound-and-nominal-errors" >:: test_bound_and_nominal_errors;
    "cps-backend-shape" >:: test_cps_backend_shape;
    "if-branch" >:: test_if_branch;
    "collision-free-condition-names" >:: test_condition_names_are_collision_free;
    "deterministic-compile" >:: test_deterministic_compile;
    "malformed-core-is-closed" >:: test_malformed_core_is_closed;
    "handcrafted-core-fails-closed" >:: test_handcrafted_core_fails_closed;
  ]

let () = run_test_tt_main suite
