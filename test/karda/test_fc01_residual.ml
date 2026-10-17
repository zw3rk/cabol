open OUnit2
open Cabol_karda

module M = Fc01_residual
module S = Karda.Syntax
module T = Karda.Typed
module I = Array_ir
module R = Reference
module Eval = Cabol_backend.Eval_reference
module Cps = Cabol_cps.Cps_ast
module Value = Cabol_kernel.Value
module Types = Cabol_kernel.Types

let source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let target = Types.Pub_key_hash.of_string "fc01-target"
let other = Types.Pub_key_hash.of_string "fc01-other"
let address payment = Cabol_kernel.Credential.make ~payment ()
let pubkey hash = Cabol_kernel.Credential.payment_pubkey hash
let script =
  Cabol_kernel.Credential.payment_script
    (Types.Script_hash.of_string "fc01-script")

let output address lovelace =
  { M.address;
    value = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int lovelace)) }

let output_z address lovelace =
  { M.address;
    value = Value.of_lovelace (Types.Lovelace.of_z lovelace) }

let fixture ?(amount = 5) ?(deadline = 10) ?(validity_from = 10) outputs =
  { M.outputs = outputs;
    datum_amount = Z.of_int amount;
    datum_deadline = Z.of_int deadline;
    validity_from = Z.of_int validity_from }

let checked () =
  match M.lower_source ~guard_id:"fc01-test" ~source_guard:"fixture outputs"
          ~maximum:(Z.of_int 8) source with
  | Ok value -> value
  | Error error -> assert_failure (M.string_of_error error)

let contains ~needle haystack =
  let n = String.length needle in
  let rec loop i =
    if i + n > String.length haystack then false
    else String.sub haystack i n = needle || loop (i + 1)
  in
  loop 0

let assert_error code = function
  | Ok _ -> assert_failure ("expected " ^ code)
  | Error error -> assert_equal code error.T.code

let span ~line ~start_column ~end_column =
  { S.start_pos = { line; column = start_column };
    end_pos = { line; column = end_column } }

let replace_once ~needle ~replacement text =
  let rec find i =
    if i + String.length needle > String.length text then None
    else if String.sub text i (String.length needle) = needle then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> text
  | Some i ->
      String.sub text 0 i ^ replacement
      ^ String.sub text (i + String.length needle)
          (String.length text - i - String.length needle)

let rec count_primop wanted = function
  | Cps.TLocated (_, term) -> count_primop wanted term
  | Cps.TPrimApp (operation, arguments, _) ->
      (if operation = wanted then 1 else 0)
      + List.fold_left
          (fun total term -> total + count_primop wanted term) 0 arguments
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      count_primop wanted left + count_primop wanted right
  | Cps.TApp (fn, arguments) ->
      count_primop wanted fn
      + List.fold_left
          (fun total term -> total + count_primop wanted term) 0 arguments
  | Cps.TContApp (_, arguments) ->
      List.fold_left
        (fun total term -> total + count_primop wanted term) 0 arguments
  | Cps.TIf (condition, yes, no) ->
      count_primop wanted condition + count_primop wanted yes
      + count_primop wanted no
  | Cps.TSelect (term, _) | Cps.THalt term -> count_primop wanted term
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> 0

let rec count_if = function
  | Cps.TLocated (_, term) -> count_if term
  | Cps.TIf (condition, yes, no) ->
      1 + count_if condition + count_if yes + count_if no
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      count_if left + count_if right
  | Cps.TApp (fn, arguments) ->
      count_if fn
      + List.fold_left (fun total term -> total + count_if term) 0 arguments
  | Cps.TContApp (_, arguments) | Cps.TPrimApp (_, arguments, _) ->
      List.fold_left (fun total term -> total + count_if term) 0 arguments
  | Cps.TSelect (term, _) | Cps.THalt term -> count_if term
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> 0

let test_parse_and_types _ =
  (match S.parse source with
   | Error error -> assert_failure (S.string_of_parse_error error)
   | Ok program ->
       assert_equal source (S.pretty program);
       assert_equal source (S.pretty (match S.parse (S.pretty program) with
           | Ok reparsed -> reparsed
           | Error error -> assert_failure (S.string_of_parse_error error)));
       (match program with
        | _ :: _ :: _ :: _ :: _ :: _ :: _ ::
          { S.node = S.Binding { value = conjunction; _ }; _ } :: [ _ ] ->
            assert_equal
              (span ~line:8 ~start_column:11 ~end_column:33)
              conjunction.span;
            (match conjunction.node with
             | S.Boolean_and (left, right) ->
                 assert_equal
                   (span ~line:8 ~start_column:11 ~end_column:22) left.span;
                 assert_equal
                   (span ~line:8 ~start_column:25 ~end_column:33) right.span
             | _ -> assert_failure "claim_ok is not a conjunction")
        | _ -> assert_failure "canonical source statement count changed"));
  (match S.parse "left: a & b & c" with
   | Ok [ { S.node = S.Binding { value = { node = S.Boolean_and
                    ({ node = S.Boolean_and _; _ }, _); _ }; _ }; _ } ] -> ()
   | Ok _ -> assert_failure "Boolean conjunction is not left associative"
   | Error error -> assert_failure (S.string_of_parse_error error));
  (match S.parse "claim: paid >= due & lower >= deadline" with
   | Ok [ { S.node = S.Binding { value = { node = S.Boolean_and
                    ({ node = S.Greater_equal _; _ },
                     { node = S.Greater_equal _; _ }); _ }; _ }; _ } ] -> ()
   | Ok _ -> assert_failure "comparison/conjunction precedence changed"
   | Error error -> assert_failure (S.string_of_parse_error error));
  (match S.parse "x: a &" with
   | Ok _ -> assert_failure "accepted incomplete conjunction"
   | Error _ -> ());
  (match S.parse "x: a && b" with
   | Ok _ -> assert_failure "accepted empty conjunction operand"
   | Error _ -> ());
  (match S.parse "x: datum`amount & datum`deadline" with
   | Error error -> assert_failure (S.string_of_parse_error error)
   | Ok program ->
       let schema =
         match T.fc01_scalar_schema ~guard_id:"g" ~source:"fixture"
                 ~maximum:(Z.of_int 8) () with
         | Ok schema -> schema
         | Error error -> assert_failure (T.string_of_schema_error error)
       in
       (match T.check_program ~schema program with
        | Ok _ -> assert_failure "accepted nominal non-Boolean conjunction"
        | Error error -> assert_equal "KARD-E2016" error.code));
  let custom_message_source =
    replace_once ~needle:"vesting claim failed" ~replacement:"custom reject"
      source
  in
  (match M.lower_source ~guard_id:"fc01-test" ~source_guard:"fixture outputs"
           ~maximum:(Z.of_int 8) custom_message_source with
   | Error error -> assert_failure (M.string_of_error error)
   | Ok checked ->
       assert_equal (Ok "custom reject")
         (Fc01.require_message (M.checked_program checked)))

let test_checked_graph_and_ir _ =
  let value = checked () in
  let checked_program = M.checked_program value in
  let plan = M.array_plan value in
  assert_equal
    [ "let credentials = credential-each";
      "let matches = equality-each";
      "let selected = mask-where";
      "let paid = sum";
      "let paid_lovelace = lovelace-of";
      "let paid_enough = greater-equal";
      "let unlocked = greater-equal";
      "let claim_ok = boolean-and";
      "require" ]
    (I.operation_sequence plan);
  assert_equal (T.Scalar T.Boolean)
    (match List.rev checked_program with
     | T.Checked_require require :: _ -> require.predicate.typ
     | _ -> assert_failure "missing terminal require");
  assert_equal (Ok ()) (Fc01.validate_plan plan);
  (match I.operations plan with
   | _credentials :: _matches :: _selected :: _paid :: _paid_lovelace
     :: _paid_enough :: _unlocked :: claim :: _ ->
       (match I.node claim with
        | I.Let ("claim_ok", body) ->
            (match I.node body with
             | I.Boolean_and (left, right) ->
                 assert_equal (T.Scalar T.Boolean) (I.typ left);
                 assert_equal (T.Scalar T.Boolean) (I.typ right);
                 assert_equal (I.span body) (I.span claim);
                 assert_equal
                   (span ~line:8 ~start_column:11 ~end_column:22)
                   (I.span left);
                 assert_equal
                   (span ~line:8 ~start_column:25 ~end_column:33)
                   (I.span right)
             | _ -> assert_failure "missing Boolean-and IR node")
        | _ -> assert_failure "missing claim_ok binding")
   | _ -> assert_failure "FC01 operation sequence is incomplete")

let ir_decision checked fixture =
  match M.eval_array_ir checked ~target fixture with
  | Ok result -> result.R.decision
  | Error error -> assert_failure (M.string_of_error error)

let residual_decision checked fixture =
  match M.compile ~path:"examples/karda/fc01_fixture.karda" ~checked
          ~target fixture with
  | Error error -> assert_failure (M.string_of_error error)
  | Ok artifact ->
      (match M.eval_residual artifact with
       | Ok observation -> Eval.is_unit_success observation
       | Error error -> assert_failure (M.string_of_error error))

let test_differential_decisions _ =
  let checked = checked () in
  let target_row = output (address (pubkey target)) 5 in
  let other_row = output (address (pubkey other)) 100 in
  let cases =
    [ ("accept", fixture [ target_row ], true);
      ("time-only reject", fixture ~validity_from:9 [ target_row ], false);
      ("payment-only reject", fixture ~amount:6 [ target_row ], false);
      ("both reject", fixture ~amount:6 ~validity_from:9 [ target_row ], false);
      ("payment equality", fixture ~amount:5 [ target_row ], true);
      ("deadline equality", fixture ~deadline:10 ~validity_from:10 [ target_row ], true);
      ("zero payment equality", fixture ~amount:0 [], true);
      ("irrelevant pkey", fixture [ other_row; target_row ], true);
      ("script output", fixture [ output (address script) 100; target_row ], true);
      ("zero selected", fixture [ other_row ], false) ]
  in
  List.iter
    (fun (label, input, expected) ->
      let reference =
        match M.eval_reference checked ~target input with
        | Ok result -> result.R.decision
        | Error error -> assert_failure (M.string_of_error error)
      in
      assert_equal ~msg:(label ^ " Reference/Array_ir") reference
        (ir_decision checked input);
      assert_equal ~msg:(label ^ " Reference") expected
        (match reference with R.Accepted -> true | R.Rejected _ -> false);
      assert_equal ~msg:(label ^ " residual") expected
        (residual_decision checked input))
    cases

let test_full_value_and_order_preservation _ =
  let ada = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int 5)) in
  let asset =
    { Value.policy = Types.Policy_id.of_string "policy";
      name = Types.Token_name.of_string "token" }
  in
  let full = Value.add ada (Value.singleton asset (Types.Token_amount.of_z Z.one)) in
  let row = { M.address = address (pubkey target); value = full } in
  let original_fixture =
    fixture [ row; output (address (pubkey other)) 999 ]
  in
  let artifact =
    match M.compile ~path:"examples/karda/fc01_fixture.karda" ~checked:(checked ())
            ~target original_fixture with
    | Ok artifact -> artifact
    | Error error -> assert_failure (M.string_of_error error)
  in
  assert_bool "raw beneficiary is preserved"
    (Types.Pub_key_hash.equal target (M.target artifact));
  assert_equal original_fixture (M.fixture artifact);
  assert_equal [ (1, 5); (0, 999) ] (M.pairs artifact);
  (match M.eval_residual artifact with
   | Ok observation -> assert_bool "multiasset lovelace residual accepts"
                         (Eval.is_unit_success observation)
   | Error error -> assert_failure (M.string_of_error error))

let test_artifacts_and_bounds _ =
  (* Unfolded-builtin needles need the O1 output; O3 folds addInteger away. *)
  let checked = checked () in
  let input_fixture = fixture [ output (address (pubkey target)) 5 ] in
  let artifact =
    match M.compile_with ~requested_optimization:Cabol_common.Optimization_level.O1
            ~path:"examples/karda/fc01_fixture.karda" ~checked ~target
            input_fixture with
    | Ok artifact -> artifact
    | Error error -> assert_failure (M.string_of_error error)
  in
  let outcome = M.outcome artifact in
  let cps = M.cps_program artifact in
  let input = M.input artifact in
  assert_bool "backend input retains the exact CPS object"
    (input.Cabol_backend.Backend_input.program == cps);
  assert_equal ~msg:"CPS name" "karda-fc01-residual" cps.name;
  assert_equal ~msg:"PIData count" 2 (count_primop Cps.PIData cps.body);
  assert_equal ~msg:"PMkCons count" 2 (count_primop Cps.PMkCons cps.body);
  assert_equal ~msg:"PHeadList count" 2 (count_primop Cps.PHeadList cps.body);
  assert_equal ~msg:"PTailList count" 2 (count_primop Cps.PTailList cps.body);
  assert_equal ~msg:"PUnIData count" 2 (count_primop Cps.PUnIData cps.body);
  assert_equal ~msg:"PEq count" 1 (count_primop Cps.PEq cps.body);
  assert_equal ~msg:"PAdd count" 1 (count_primop Cps.PAdd cps.body);
  assert_bool "both nominal comparisons are residual"
    (count_primop Cps.PLte cps.body >= 2);
  assert_bool "selection, conjunction, and decision are residual"
    (count_if cps.body >= 3);
  assert_equal ~msg:"source files"
    [ { Cabol_backend.Backend_input.path =
          "examples/karda/fc01_fixture.karda";
        content = Some source } ]
    input.source_files;
  assert_equal ~msg:"input language" "karda" input.language_id;
  assert_equal ~msg:"input version" "0.0.0" input.language_version;
  assert_equal ~msg:"input purpose"
    (Some Cabol_kernel.Script_context.Spending) input.purpose;
  (match input.source_map_locs with
   | None -> assert_failure "missing FC01 source-map input"
   | Some locations ->
       assert_equal ~msg:"source-map loc names"
         [ "_program"; "credentials"; "matches"; "selected"; "paid";
           "paid_lovelace"; "paid_enough"; "unlocked"; "claim_ok";
           "require" ]
         (List.map fst locations.loc_map);
       assert_equal ~msg:"node origins replace name-ordered use queues"
         [] locations.use_site_names;
       assert_equal [] locations.use_locs;
       assert_equal ~msg:"source-map output" "examples/karda/fc01_fixture.karda.uplc"
         locations.output_file);
  (match outcome.artifacts with
   | None -> assert_failure "missing FC01 artifacts"
   | Some artifacts ->
       assert_equal (Some Cabol_backend.Backend_artifacts.Fixture_residual)
         artifacts.residual_mode;
       assert_bool "real list walk" (contains ~needle:"headList" artifacts.uplc_text);
       assert_bool "tag compare" (contains ~needle:"equalsInteger" artifacts.uplc_text);
       assert_bool "sum" (contains ~needle:"addInteger" artifacts.uplc_text);
       assert_bool "both comparison builtins reach UPLC"
         (count_primop Cps.PLte cps.body >= 2);
       assert_bool "residual conjunction/decision"
         (contains ~needle:"ifThenElse" artifacts.uplc_text);
       (match artifacts.source_map_v3 with
        | Some map ->
            assert_bool "source map source" (contains ~needle:"fc01_fixture.karda" map);
            assert_bool "source map name" (contains ~needle:"claim_ok" map)
        | None -> assert_failure "missing source map"));
  let oversized =
    List.init (Array_core.max_bulk_residual_n + 1)
      (fun _ -> output (address (pubkey target)) 1)
  in
  assert_error "KARD-E2413"
    (M.compile ~path:"examples/karda/fc01_fixture.karda" ~checked ~target
       (fixture oversized));
  assert_error "KARD-E2415"
    (M.compile ~path:"examples/karda/fc01_fixture.karda" ~checked ~target
       (fixture ~amount:(-1) []));
  assert_error "KARD-E2415"
    (M.compile ~path:"examples/karda/fc01_fixture.karda" ~checked ~target
       (fixture [ output (address (pubkey target)) (-1) ]));
  let huge = Z.shift_left Z.one 1000 in
  assert_error "KARD-E2414"
    (M.compile ~path:"examples/karda/fc01_fixture.karda" ~checked ~target
       { M.outputs = []; datum_amount = Z.zero; datum_deadline = huge;
         validity_from = Z.zero });
  assert_error "KARD-E2414"
    (M.compile ~path:"examples/karda/fc01_fixture.karda" ~checked ~target
       { M.outputs = [ output_z (address (pubkey target)) huge ];
         datum_amount = Z.zero; datum_deadline = Z.zero;
         validity_from = Z.zero })

let test_rejection_and_determinism _ =
  let bad_source ~needle replacement =
    let text = replace_once ~needle ~replacement source in
    match M.lower_source ~guard_id:"fc01-test" ~source_guard:"fixture outputs"
            ~maximum:(Z.of_int 8) text with
    | Ok _ -> assert_failure "accepted a non-canonical FC01 graph"
    | Error _ -> ()
  in
  List.iter
    (fun (needle, replacement) -> bad_source ~needle replacement)
    [ ("claim_ok: paid_enough & unlocked",
       "claim_ok: unlocked & paid_enough");
      ("claim_ok: paid_enough & unlocked", "claim_ok: paid_enough");
      ("paid_enough: paid_lovelace >= datum`amount",
       "paid_enough: datum`amount >= paid_lovelace");
      ("unlocked: tx`validity`from >= datum`deadline",
       "unlocked: tx`validity`to >= datum`deadline");
      ("selected: tx`outputs`value where matches",
       "selected: tx`outputs`value");
      ("paid: +/ selected\n", "");
      ("paid: +/ selected",
       "paid: +/ selected\nextra: paid");
      ("paid: +/ selected\npaid_lovelace: lovelace' paid",
       "paid_lovelace: lovelace' paid\npaid: +/ selected");
      ("require[\"vesting claim failed\"] claim_ok",
       "require[\"vesting claim failed\"] claim_ok\nextra: 1") ];
  let checked_program = M.checked_program (checked ()) in
  (match checked_program with
   | [ credentials; matches; selected; paid;
       T.Checked_binding paid_lovelace; paid_enough; unlocked; claim_ok;
       terminal ] ->
       let old_span = paid_lovelace.value.source.span in
       let forged_span =
         { old_span with
           end_pos =
             { old_span.end_pos with column = old_span.end_pos.column + 1 } }
       in
       let forged_value =
         { paid_lovelace.value with
           source = { paid_lovelace.value.source with span = forged_span } }
       in
       let forged =
         [ credentials; matches; selected; paid;
           T.Checked_binding { paid_lovelace with value = forged_value };
           paid_enough; unlocked; claim_ok; terminal ]
       in
       assert_error "KARD-E2400" (Fc01.validate_checked_plan forged)
   | _ -> assert_failure "unexpected canonical checked shape");
  let plan = M.array_plan (checked ()) in
  (match I.operations plan with
   | credentials :: matches :: selected :: paid :: paid_lovelace
     :: paid_enough :: unlocked :: claim_ok :: [ terminal ] ->
       let span = I.span claim_ok in
       let forged_span =
         { span with
           end_pos = { span.end_pos with column = span.end_pos.column + 1 } }
       in
       let forged_claim =
         I.For_testing.make_operation (I.node claim_ok) (I.typ claim_ok)
           forged_span
       in
       let forged =
         I.For_testing.make_plan ~root:terminal
           ~operations:[ credentials; matches; selected; paid; paid_lovelace;
                         paid_enough; unlocked; forged_claim; terminal ]
           ~checked:(I.checked_program plan)
       in
       assert_error "KARD-E2400" (Fc01.validate_plan forged)
   | _ -> assert_failure "unexpected canonical IR shape");
  let checked = checked () in
  let input_fixture = fixture [ output (address (pubkey target)) 5 ] in
  let compile_once () =
    match M.compile ~path:"examples/karda/fc01_fixture.karda" ~checked ~target
            input_fixture with
    | Ok artifact -> artifact
    | Error error -> assert_failure (M.string_of_error error)
  in
  let first = compile_once () in
  let second = compile_once () in
  let artifacts_of artifact =
    match (M.outcome artifact).artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "determinism compile lost artifacts"
  in
  let first_artifacts = artifacts_of first in
  let second_artifacts = artifacts_of second in
  assert_equal ~msg:"deterministic UPLC" first_artifacts.uplc_text second_artifacts.uplc_text;
  assert_equal ~msg:"deterministic source map" first_artifacts.source_map_v3
    second_artifacts.source_map_v3;
  assert_equal ~msg:"deterministic fingerprint" first_artifacts.build_fingerprint
    second_artifacts.build_fingerprint

let suite =
  "fc01 residual" >::: [
    "parse/types" >:: test_parse_and_types;
    "checked graph and IR" >:: test_checked_graph_and_ir;
    "differential decisions" >:: test_differential_decisions;
    "full values and order" >:: test_full_value_and_order_preservation;
    "artifacts and bounds" >:: test_artifacts_and_bounds;
    "rejections and determinism" >:: test_rejection_and_determinism;
  ]

let () = run_test_tt_main suite
