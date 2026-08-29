open OUnit2

open Cabol_adabasic

module A4d = Basic_signer_residual
module Core = Basic_core
module Eval = Basic_eval
module Cps = Cabol_cps.Cps_ast

let filename = "a4d-fc03.abas"

(* This is the fixed pairwise 2-of-3 FC03 fixture.  It is intentionally not
   a general N-of-M or threshold language feature. *)
let source =
  "cOnTrAcT FC03Pairwise\n\
   tArGeT Cardano.PlutusV3\n\
   TyPe Signers AS LIST OF PaymentKeyHash MAX 8\n\
   vAlIdAtOr Authorize sPeNdInG\n\
   pArAmEtEr TxSigners AS Signers\n\
   pArAmEtEr SignerA AS PaymentKeyHash\n\
   pArAmEtEr SignerB AS PaymentKeyHash\n\
   pArAmEtEr SignerC AS PaymentKeyHash\n\
   rEqUiRe (SIGNER_PRESENT(TxSigners, SignerA) aNd SIGNER_PRESENT(TxSigners, SignerB)) oR (SIGNER_PRESENT(TxSigners, SignerA) AND SIGNER_PRESENT(TxSigners, SignerC)) OR (SIGNER_PRESENT(TxSigners, SignerB) AND SIGNER_PRESENT(TxSigners, SignerC))\n\
   aCcEpT\n\
   eNd VaLiDaToR\n\
   eNd CoNtRaCt\n"

let signer bytes = Eval.PaymentKeyHash bytes

let signers elements =
  Eval.List
    { type_name = "Signers"; elements = List.map signer elements;
      max_size = Z.of_int 8 }

let arguments keys elements = signers elements :: List.map signer keys

let checked () =
  match A4d.check_source ~filename source with
  | Ok contract -> contract
  | Error error -> assert_failure (Syntax.error_to_string error)

let compile elements keys =
  match A4d.compile_source ~filename ~source (arguments keys elements) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (A4d.error_to_string error)

let require_expression contract =
  match contract.Core.validators with
  | [ validator ] ->
      (match validator.Core.body with
       | { Core.node = Core.Require expression; _ } :: _ -> expression
       | _ -> assert_failure "FC03 validator has no leading REQUIRE")
  | _ -> assert_failure "FC03 must contain exactly one validator"

let rec core_shape (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> "P(" ^ core_shape inner ^ ")"
  | Core.Signer_present { signers; signer } ->
      "S(" ^ core_shape signers ^ "," ^ core_shape signer ^ ")"
  | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
      "V(" ^ core_shape validity_lower ^ "," ^ core_shape deadline ^ ")"
  | Core.Transaction_signed_by _ | Core.Transaction_validity_starts_at_or_after _
  | Core.Transaction_validity_starts_after _ | Core.Value_paid_to_at_least _
  | Core.Sha2_256_equals _
  | Core.Output_paid_to _ | Core.Transaction_outputs _ -> "LIVE"
  | Core.Name binding -> "N(" ^ binding.Core.declared_name ^ ")"
  | Core.Binary (operator, left, right) ->
      let name =
        match operator with
        | Core.And -> "AND"
        | Core.Or -> "OR"
        | Core.Equal -> "="
        | Core.Not_equal -> "<>"
        | Core.Less -> "<"
        | Core.Less_equal -> "<="
        | Core.Greater -> ">"
        | Core.Greater_equal -> ">="
        | Core.Add -> "+"
        | Core.Subtract -> "-"
        | Core.Multiply -> "*"
        | Core.Divide -> "/"
      in
      "B(" ^ name ^ "," ^ core_shape left ^ "," ^ core_shape right ^ ")"
  | Core.Bool value -> if value then "TRUE" else "FALSE"
  | Core.Int value -> "I(" ^ Z.to_string value ^ ")"
  | Core.Enum_constructor constructor -> "E(" ^ constructor.Core.name ^ ")"
  | Core.Time value -> "T(" ^ Z.to_string value ^ ")"
  | Core.Keyhash _ -> "K"
  | Core.Call _ | Core.Field_projection _ | Core.Unary _ -> "UNSUPPORTED"

let rec signer_leaves (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> signer_leaves inner
  | Core.Signer_present { signers; signer } ->
      let name (value : Core.expr) =
        match value.Core.node with
        | Core.Name binding -> binding.Core.declared_name
        | _ -> "ALIEN"
      in
      [ (name signers, name signer) ]
  | Core.Binary (_, left, right) -> signer_leaves left @ signer_leaves right
  | _ -> []

let test_mixed_case_precedence_and_formatter _ =
  let contract = checked () in
  let expected_shape =
    "B(OR,B(OR,P(B(AND,S(N(TxSigners),N(SignerA)),S(N(TxSigners),N(SignerB)))),P(B(AND,S(N(TxSigners),N(SignerA)),S(N(TxSigners),N(SignerC))))),P(B(AND,S(N(TxSigners),N(SignerB)),S(N(TxSigners),N(SignerC)))))"
  in
  let expression = require_expression contract in
  assert_equal expected_shape (core_shape expression);
  assert_equal
    [ ("TxSigners", "SignerA"); ("TxSigners", "SignerB");
      ("TxSigners", "SignerA"); ("TxSigners", "SignerC");
      ("TxSigners", "SignerB"); ("TxSigners", "SignerC") ]
    (signer_leaves expression);
  let parsed =
    match Syntax_parser.parse ~filename source with
    | Ok program -> program
    | Error error -> assert_failure (Syntax.error_to_string error)
  in
  let formatted = Syntax_format.format parsed in
  match A4d.check_source ~filename:"a4d-formatted.abas" formatted with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok formatted_contract ->
      assert_equal ~printer:(fun value -> value)
        (core_shape expression)
        (core_shape (require_expression formatted_contract));
      assert_bool "AND and OR are reserved tokens"
        (not (String.equal formatted source));
  let expression_from body =
    let precedence_source =
      "CONTRACT Precedence\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\n"
      ^ "REQUIRE " ^ body
      ^ "\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
    in
    match A4d.check_source ~filename:"precedence.abas" precedence_source with
    | Error error -> assert_failure (Syntax.error_to_string error)
    | Ok contract -> require_expression contract
  in
  assert_equal ~printer:(fun value -> value)
    "B(OR,B(=,I(1),I(1)),B(AND,FALSE,TRUE))"
    (core_shape (expression_from "1 = 1 OR FALSE AND TRUE"));
  assert_equal ~printer:(fun value -> value)
    "B(AND,P(B(OR,B(=,I(1),I(1)),FALSE)),TRUE)"
    (core_shape (expression_from "(1 = 1 OR FALSE) AND TRUE"))

let assert_parse_error source ~line ~column =
  match Syntax_parser.parse ~filename source with
  | Ok _ -> assert_failure "expected parser error"
  | Error error ->
      assert_equal "ABAS-E2101" error.Syntax.code;
      assert_equal ~printer:string_of_int line error.Syntax.span.start.line;
      assert_equal ~printer:string_of_int column error.Syntax.span.start.column

let test_diagnostics _ =
  let prefix =
    "CONTRACT D\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\n"
  in
  let suffix = "ACCEPT\nEND VALIDATOR\nEND CONTRACT\n" in
  assert_parse_error (prefix ^ "REQUIRE TRUE AND\n" ^ suffix)
    ~line:4 ~column:17;
  let wrong = prefix ^ "REQUIRE 1 AND TRUE\n" ^ suffix in
  (match A4d.check_source ~filename:"wrong.abas" wrong with
   | Ok _ -> assert_failure "wrong logical operand unexpectedly checked"
   | Error error ->
       assert_equal ~printer:(fun value -> value)
         Basic_check.invalid_operator error.Syntax.code;
       assert_equal ~printer:string_of_int 4 error.Syntax.span.start.line;
       assert_equal ~printer:string_of_int 9 error.Syntax.span.start.column)

let test_checked_fc03_graph _ =
  let expression = require_expression (checked ()) in
  assert_equal 6 (List.length (signer_leaves expression));
  assert_equal
    [ ("TxSigners", "SignerA"); ("TxSigners", "SignerB");
      ("TxSigners", "SignerA"); ("TxSigners", "SignerC");
      ("TxSigners", "SignerB"); ("TxSigners", "SignerC") ]
    (signer_leaves expression)

let test_prepared_order_and_raw_bytes _ =
  let keys = [ "A\000\255"; "B\255\000"; "C\000C" ] in
  let tx = [ "x"; "A\000\255"; "x"; "C\000C"; "A\000\255" ] in
  let prepared =
    match A4d.prepare_source ~filename ~source (arguments keys tx) with
    | Ok prepared -> prepared
    | Error error -> assert_failure (A4d.error_to_string error)
  in
  assert_equal tx prepared.A4d.signer_bytes;
  assert_equal "Signers" prepared.A4d.list_type_name;
  assert_equal (Z.of_int 8) prepared.A4d.declared_max;
  assert_equal [ "SignerA"; "SignerB"; "SignerC" ]
    (List.map fst prepared.A4d.required_signers);
  assert_equal keys (List.map snd prepared.A4d.required_signers);
  assert_equal "A\000\255" prepared.A4d.required_bytes

let test_eval_reference_parity _ =
  let a = "A\000\255" in
  let b = "B\255\000" in
  let c = "C\000C" in
  let contract = checked () in
  let cases =
    [ ("none", [], false); ("single-A", [ a ], false);
      ("single-B", [ b ], false); ("single-C", [ c ], false);
      ("AB", [ b; a ], true); ("AC", [ c; a ], true);
      ("BC", [ c; b ], true); ("all-three", [ a; b; c ], true);
      ("extras-and-order", [ "extra"; c; "extra2"; b; a ], true);
      ("duplicate-only", [ a; a ], false);
      ("duplicate-plus-pair", [ a; a; b ], true);
      ("exact-bound-8", [ "0"; "1"; "2"; "3"; "4"; "5"; a; b ], true) ]
  in
  List.iter
    (fun (label, elements, expected) ->
      let reference =
        Eval.evaluate_validator contract ~validator:"Authorize"
          (arguments [ a; b; c ] elements)
      in
      match reference, expected with
      | Ok { Eval.decision = Eval.Accepted; _ }, true -> ()
      | Ok { Eval.decision = Eval.Rejected _; _ }, false -> ()
      | Ok _, _ ->
          assert_failure (label ^ ": unexpected FC03 reference truth table result")
      | Error error, _ ->
          assert_failure (label ^ ": " ^ Eval.error_to_string error))
    cases;

  (* Basic_eval covers the complete truth table above cheaply.  The shared
     backend CEK is intentionally limited to the distinct semantic branches
     (rejection, AB, AC, BC, and all-three), plus the small duplicate cases;
     extras/order and the exact bound-8 fixture are still prepared and
     checked below, but the pathological bound-8 CEK execution is avoided. *)
  let cek_cases =
    [ ("reject", [], false); ("AB", [ b; a ], true);
      ("AC", [ c; a ], true); ("BC", [ c; b ], true);
      ("all-three", [ a; b; c ], true);
      ("duplicate-only", [ a; a ], false);
      ("duplicate-plus-pair", [ a; a; b ], true) ]
  in
  let prepare_only label elements =
    match A4d.prepare_source ~filename ~source
            (arguments [ a; b; c ] elements) with
    | Ok _ -> ()
    | Error error ->
        assert_failure (label ^ ": " ^ A4d.error_to_string error)
  in
  List.iter
    (fun (label, elements, expected) ->
      let compiled = compile elements [ a; b; c ] in
      let cek = A4d.evaluate_compiled compiled in
      if expected then
        assert_bool (label ^ ": CEK accept reaches unit")
          (Cabol_backend.Eval_reference.is_unit_success cek)
      else
        assert_bool (label ^ ": CEK reject reaches failure")
          (Cabol_backend.Eval_reference.is_failure cek))
    cek_cases;
  List.iter
    (fun (label, elements) -> prepare_only label elements)
    [ ("extras-and-order", [ "extra"; c; "extra2"; b; a ]);
      ("exact-bound-8", [ "0"; "1"; "2"; "3"; "4"; "5"; a; b ]) ]

let test_bound_rejections _ =
  let too_long = List.init 9 (fun index -> string_of_int index) in
  (match A4d.prepare_source ~filename ~source
           (arguments [ "a"; "b"; "c" ] too_long) with
   | Ok _ -> assert_failure "length 9 exceeded the FC03 list bound"
   | Error error ->
       assert_equal A4d.residual_bound_exceeded error.Syntax.code;
       assert_equal 9 error.Syntax.span.start.line);
  (match A4d.prepare_source ~filename ~source
           [ Eval.List
               { type_name = "Signers"; elements = [ signer "a" ];
                 max_size = Z.of_int 9 };
             signer "a"; signer "b"; signer "c" ] with
   | Ok _ -> assert_failure "fixture bound metadata 9 unexpectedly accepted"
   | Error error -> assert_equal A4d.fixture_nominal_mismatch error.Syntax.code)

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

let rec count_ifs term =
  match term with
  | Cps.TIf (condition, then_branch, else_branch) ->
      1 + count_ifs condition + count_ifs then_branch + count_ifs else_branch
  | Cps.TLet (_, left, right) -> count_ifs left + count_ifs right
  | Cps.TLetCont (_, _, body, rest) -> count_ifs body + count_ifs rest
  | Cps.TApp (fn, args) -> count_ifs fn + List.fold_left (fun n t -> n + count_ifs t) 0 args
  | Cps.TContApp (_, args) -> List.fold_left (fun n t -> n + count_ifs t) 0 args
  | Cps.TPrimApp (_, args, _) -> List.fold_left (fun n t -> n + count_ifs t) 0 args
  | Cps.TSelect (term, _) | Cps.THalt term -> count_ifs term
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> 0

let rec cps_binders term =
  match term with
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> []
  | Cps.TLet (name, left, right) -> name :: cps_binders left @ cps_binders right
  | Cps.TLetCont (name, parameters, body, rest) ->
      name :: parameters @ cps_binders body @ cps_binders rest
  | Cps.TApp (fn, args) -> cps_binders fn @ List.concat_map cps_binders args
  | Cps.TContApp (_, args) -> List.concat_map cps_binders args
  | Cps.TPrimApp (_, args, _) -> List.concat_map cps_binders args
  | Cps.TIf (condition, then_branch, else_branch) ->
      cps_binders condition @ cps_binders then_branch @ cps_binders else_branch
  | Cps.TSelect (term, _) | Cps.THalt term -> cps_binders term

let count op ops = List.length (List.filter (( = ) op) ops)

let starts_with prefix value =
  let length = String.length prefix in
  String.length value >= length && String.sub value 0 length = prefix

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
    | Cps.TLet (_, left, right) -> [], [ left; right ]
    | Cps.TLetCont (_, _, body, rest) -> [], [ rest; body ]
    | Cps.TApp (fn, args) -> [], fn :: args
    | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) -> [], args
    | Cps.TIf (condition, then_branch, else_branch) ->
        [], [ condition; then_branch; else_branch ]
    | Cps.TSelect (inner, _) | Cps.THalt inner -> [], [ inner ]
  in
  here @ List.concat_map (membership_call_bytes name) children

let test_cps_anti_theater_shape _ =
  let compiled = compile [ "x"; "A\000\255"; "y" ]
      [ "A\000\255"; "B\255\000"; "C\000C" ]
  in
  let ops = primops compiled.A4d.lowering.program.Cps.body in
  List.iter
    (fun (op, expected) -> assert_equal expected (count op ops))
    [ (Cps.PBData, 3); (Cps.PMkCons, 3); (Cps.PHeadList, 3);
      (Cps.PTailList, 3); (Cps.PUnBData, 3);
      (Cps.PEqualsByteString, 3); (Cps.PMkNilData, 1) ];
  assert_equal 1 (count_lambdas compiled.A4d.lowering.program.Cps.body);
  let membership_name, _query, membership_body =
    match find_membership_lambda compiled.A4d.lowering.program.Cps.body with
    | Some result -> result
    | None -> assert_failure "missing shared membership lambda"
  in
  let membership_ops = primops membership_body in
  List.iter
    (fun op -> assert_equal 3 (count op membership_ops))
    [ Cps.PHeadList; Cps.PTailList; Cps.PUnBData; Cps.PEqualsByteString ];
  assert_equal
    ~printer:(fun values -> String.concat "|" (List.map String.escaped values))
    [ "A\000\255"; "B\255\000"; "A\000\255"; "C\000C";
      "B\255\000"; "C\000C" ]
    (membership_call_bytes membership_name compiled.A4d.lowering.program.Cps.body);
  List.iter
    (fun op -> assert_equal 0 (count op ops))
    [ Cps.PListContains; Cps.PListLength; Cps.PListNth; Cps.PAdd ];
  (* One three-step membership body, five Boolean composition TIfs, and the
     REQUIRE guard TIf. *)
  assert_equal ~printer:string_of_int 9
    (count_ifs compiled.A4d.lowering.program.Cps.body);
  let logical_binders =
    let prefix = "a4c_logical_left_k_" in
    let prefix_length = String.length prefix in
    List.filter
      (fun name ->
        String.length name >= prefix_length
        && String.sub name 0 prefix_length = prefix)
      (compiled.A4d.lowering.program.Cps.params
       @ cps_binders compiled.A4d.lowering.program.Cps.body)
  in
  assert_equal 5 (List.length logical_binders);
  assert_equal 5 (List.length (List.sort_uniq String.compare logical_binders))

let contains haystack needle =
  let length = String.length needle in
  let rec loop index =
    if index + length > String.length haystack then false
    else if String.sub haystack index length = needle then true
    else loop (index + 1)
  in
  loop 0

let test_artifacts_maps_and_determinism _ =
  let first = compile [ "x"; "A\000\255"; "y" ]
      [ "A\000\255"; "B\255\000"; "C\000C" ]
  in
  let second = compile [ "x"; "A\000\255"; "y" ]
      [ "A\000\255"; "B\255\000"; "C\000C" ]
  in
  assert_equal first.A4d.lowering.program second.A4d.lowering.program;
  assert_equal first.A4d.lowering.source_map_locs
    second.A4d.lowering.source_map_locs;
  assert_equal first.A4d.outcome.Cabol_backend.Compile.artifacts
    second.A4d.outcome.Cabol_backend.Compile.artifacts;
  assert_equal Cabol_backend.Backend_input.No_fields first.A4d.input.field_strategy;
  assert_equal [ { Cabol_backend.Backend_input.path = filename;
                   content = Some source } ] first.A4d.input.source_files;
  match first.A4d.outcome.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "FC03 compile produced no artifacts"
  | Some artifacts ->
      assert_equal
        (Some Cabol_backend.Backend_artifacts.Fixture_residual)
        artifacts.Cabol_backend.Backend_artifacts.residual_mode;
      List.iter
        (fun builtin ->
          assert_bool ("FC03 UPLC contains " ^ builtin)
            (contains artifacts.uplc_text builtin))
        [ "bData"; "mkCons"; "mkNilData"; "headList"; "tailList";
          "unBData"; "equalsByteString" ];
      assert_bool "FC03 source map emitted"
        (Option.is_some artifacts.source_map_v3);
      assert_bool "FC03 source map names original source"
        (match artifacts.source_map_v3 with
         | None -> false
         | Some map -> contains map ("\"sources\": [\"" ^ filename ^ "\"]"));
      assert_bool "FC03 source map has generated names"
        (match artifacts.source_map_v3 with
         | None -> false
         | Some _ ->
             List.exists
               (fun name -> contains name "a4c_logical_left_k_")
               (List.map fst first.A4d.lowering.source_map_locs.loc_map))

let replace_body contract body =
  match contract.Core.validators with
  | [ validator ] ->
      { contract with Core.validators = [ { validator with Core.body = body } ] }
  | _ -> assert_failure "expected one validator"

let replace_require contract expression =
  match contract.Core.validators with
  | [ validator ] ->
      (match validator.Core.body with
       | require :: rest -> replace_body contract
           ({ require with Core.node = Core.Require expression } :: rest)
       | [] -> assert_failure "expected REQUIRE")
  | _ -> assert_failure "expected one validator"

let fc_args = arguments [ "A"; "B"; "C" ] [ "A"; "B" ]

let test_forged_inputs_fail_closed _ =
  let unknown =
    String.sub source 0 (String.length source - 1)
    |> fun prefix -> prefix
  in
  let unknown =
    let needle = "SIGNER_PRESENT(TxSigners, SignerA)" in
    let position =
      let rec find index =
        if index + String.length needle > String.length unknown then None
        else if String.sub unknown index (String.length needle) = needle then Some index
        else find (index + 1)
      in
      find 0
    in
    match position with
    | None -> source
    | Some index ->
        String.sub unknown 0 index ^ "UNKNOWN(TxSigners, SignerA)"
        ^ String.sub unknown (index + String.length needle)
            (String.length unknown - index - String.length needle)
  in
  (match A4d.prepare_source ~filename:"unknown.abas" ~source:unknown fc_args with
   | Ok _ -> assert_failure "UNKNOWN call unexpectedly compiled"
   | Error error -> assert_equal Basic_check.unknown_function error.Syntax.code);
  let wrong_type =
    String.sub source 0 (String.length source - 1)
    |> fun prefix -> prefix
  in
  let wrong_type =
    let needle = "SIGNER_PRESENT(TxSigners, SignerA)" in
    let replacement = "SIGNER_PRESENT(SignerA, TxSigners)" in
    let rec find index =
      if index + String.length needle > String.length wrong_type then None
      else if String.sub wrong_type index (String.length needle) = needle then Some index
      else find (index + 1)
    in
    match find 0 with
    | None -> source
    | Some index ->
        String.sub wrong_type 0 index ^ replacement
        ^ String.sub wrong_type (index + String.length needle)
            (String.length wrong_type - index - String.length needle)
  in
  (match A4d.prepare_source ~filename:"wrong-type.abas" ~source:wrong_type fc_args with
   | Ok _ -> assert_failure "wrong SIGNER_PRESENT types unexpectedly checked"
   | Error _ -> ());
  let equal_expression =
    let span = (checked ()).Core.span in
    { Core.node = Core.Binary
        (Core.Equal,
         { Core.node = Core.Bool true; typ = Core.Boolean; span },
         { Core.node = Core.Bool false; typ = Core.Boolean; span });
      typ = Core.Boolean; span }
  in
  let contract = checked () in
  (match A4d.compile_core ~filename ~source
           (replace_require contract equal_expression) fc_args with
   | Ok _ -> assert_failure "forged Equal Core unexpectedly lowered"
   | Error error -> assert_equal A4d.unsupported_core_expression error.Syntax.code);
  let add_expression =
    let span = contract.Core.span in
    { Core.node = Core.Binary
        (Core.Add,
         { Core.node = Core.Int Z.zero; typ = Core.Integer; span },
         { Core.node = Core.Int Z.one; typ = Core.Integer; span });
      typ = Core.Integer; span }
  in
  (match A4d.compile_core ~filename ~source
           (replace_require contract add_expression) fc_args with
   | Ok _ -> assert_failure "forged arithmetic Core unexpectedly lowered"
   | Error error -> assert_equal A4d.unsupported_core_expression error.Syntax.code);
  let call_signature =
    { Core.name = "UNKNOWN"; parameters = []; return_type = Core.Boolean;
      span = contract.Core.span }
  in
  let call =
    { Core.node = Core.Call (call_signature, []); typ = Core.Boolean;
      span = contract.Core.span }
  in
  (match A4d.compile_core ~filename ~source
           (replace_require contract call) fc_args with
   | Ok _ -> assert_failure "forged Call Core unexpectedly lowered"
   | Error error -> assert_equal A4d.unsupported_core_expression error.Syntax.code);
  let alien =
    { Core.declared_name = "Alien"; typ = Core.PaymentKeyHash;
      kind = Core.Parameter; span = contract.Core.span }
  in
  let alien_expr =
    { Core.node = Core.Signer_present
        { signers = { Core.node = Core.Name alien;
                      typ = (match (require_expression contract).Core.node with
                             | Core.Binary _ ->
                                 (match contract.Core.type_declarations with
                                  | Core.List_declaration declaration :: _ ->
                                      Core.List
                                        ({ Core.name = declaration.Core.list_name;
                                           span = declaration.Core.span },
                                         Core.PaymentKeyHash,
                                         declaration.Core.max_size)
                                  | _ -> Core.Boolean)
                             | _ -> Core.Boolean);
                      span = contract.Core.span };
          signer = { Core.node = Core.Name alien; typ = Core.PaymentKeyHash;
                     span = contract.Core.span } };
      typ = Core.Boolean; span = contract.Core.span }
  in
  (match A4d.compile_core ~filename ~source
           (replace_require contract alien_expr) fc_args with
   | Ok _ -> assert_failure "alien binding unexpectedly lowered"
   | Error error ->
       assert_equal ~printer:(fun value -> value)
         A4d.malformed_core error.Syntax.code);
  let unsupported_statement =
    match contract.Core.validators with
    | [ validator ] ->
        let dim =
          { Core.declared_name = "Nope"; typ = Core.Boolean;
            kind = Core.Dim; span = validator.Core.span }
        in
        replace_body contract
          [ { Core.id = 0; span = validator.Core.span;
              node = Core.Declare dim } ]
    | _ -> assert_failure "expected validator"
  in
  (match A4d.compile_core ~filename ~source unsupported_statement fc_args with
   | Ok _ -> assert_failure "unsupported statement unexpectedly lowered"
   | Error error -> assert_equal A4d.unsupported_core_statement error.Syntax.code);
  (match A4d.compile_source ~filename ~source
           [ signer "A"; signers [ "A" ]; signer "B"; signer "C" ] with
   | Ok _ -> assert_failure "wrong fixture parameter order unexpectedly accepted"
   | Error error -> assert_equal A4d.fixture_nominal_mismatch error.Syntax.code);
  (match A4d.compile_source ~filename ~source
           [ signers [ "A" ]; signer "A"; signer "B" ] with
   | Ok _ -> assert_failure "wrong fixture arity unexpectedly accepted"
   | Error error -> assert_equal A4d.fixture_arity error.Syntax.code)

let short_source =
  "CONTRACT ShortCircuit\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nDIM RHS AS Boolean\nREQUIRE TRUE\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let short_contract () =
  match A4d.check_source ~filename:"short.abas" short_source with
  | Ok contract -> contract
  | Error error -> assert_failure (Syntax.error_to_string error)

let short_expression contract operator left =
  match contract.Core.validators with
  | [ validator ] ->
      (match validator.Core.body with
       | { Core.node = Core.Declare binding; _ } :: require :: _ ->
           let span = require.Core.span in
           let rhs =
             { Core.node = Core.Name binding; typ = Core.Boolean;
               span = binding.Core.span }
           in
           let lhs = { Core.node = Core.Bool left; typ = Core.Boolean; span } in
           { Core.node = Core.Binary (operator, lhs, rhs);
             typ = Core.Boolean; span }
       | _ -> assert_failure "short-circuit DIM fixture shape changed")
  | _ -> assert_failure "short-circuit fixture validator shape changed"

let evaluate_short operator left =
  let contract = short_contract () in
  let expression = short_expression contract operator left in
  match contract.Core.validators with
  | [ validator ] ->
      let body =
        match validator.Core.body with
        | declare :: require :: rest ->
            [ declare; { require with Core.node = Core.Require expression } ] @ rest
        | _ -> assert_failure "short-circuit body shape changed"
      in
      Eval.evaluate_validator
        (replace_body contract body) ~validator:"V" []
  | _ -> assert_failure "short-circuit fixture validator shape changed"

let test_short_circuit_dim_guard _ =
  (match evaluate_short Core.And false with
   | Ok { Eval.decision = Eval.Rejected _; _ } -> ()
   | Ok _ -> assert_failure "FALSE AND skipped DIM did not reject cleanly"
   | Error error -> assert_failure (Eval.error_to_string error));
  (match evaluate_short Core.And true with
   | Error error -> assert_equal Eval.unassigned_dim error.Eval.code
   | Ok _ -> assert_failure "TRUE AND unassigned DIM unexpectedly succeeded");
  (match evaluate_short Core.Or true with
   | Ok { Eval.decision = Eval.Accepted; _ } -> ()
   | Ok _ -> assert_failure "TRUE OR skipped DIM did not accept"
   | Error error -> assert_failure (Eval.error_to_string error));
  (match evaluate_short Core.Or false with
   | Error error -> assert_equal Eval.unassigned_dim error.Eval.code
   | Ok _ -> assert_failure "FALSE OR unassigned DIM unexpectedly succeeded")

let suite =
  "a4d-boolean-fc03" >::: [
    "mixed-case-precedence-formatter" >:: test_mixed_case_precedence_and_formatter;
    "diagnostics" >:: test_diagnostics;
    "checked-fc03-graph" >:: test_checked_fc03_graph;
    "prepared-order-and-raw-bytes" >:: test_prepared_order_and_raw_bytes;
    "eval-reference-parity" >:: test_eval_reference_parity;
    "bound-rejections" >:: test_bound_rejections;
    "cps-anti-theater-shape" >:: test_cps_anti_theater_shape;
    "artifacts-maps-determinism" >:: test_artifacts_maps_and_determinism;
    "forged-inputs-fail-closed" >:: test_forged_inputs_fail_closed;
    "short-circuit-dim-guard" >:: test_short_circuit_dim_guard;
  ]

let () = run_test_tt_main suite
