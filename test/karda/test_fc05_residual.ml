open OUnit2
open Cabol_karda

module M = Fc05_residual
module F = Fc05
module S = Karda.Syntax
module T = Karda.Typed
module I = Array_ir
module R = Reference
module V = Cabol_kernel.Value
module Types = Cabol_kernel.Types
module Cps = Cabol_cps.Cps_ast
module Eval = Cabol_backend.Eval_reference

let source =
  "credentials: credential' tx`outputs`address\n\
matches: credentials = datum`beneficiary\n\
selected: tx`outputs`value where matches\n\
paid: +/ selected\n\
paid_lovelace: lovelace' paid\n\
beneficiary_signed: datum`beneficiary in tx`signatories\n\
custodian_signed: datum`custodian in tx`signatories\n\
paid_enough: paid_lovelace >= datum`amount\n\
unlocked: tx`validity`from >= datum`deadline\n\
claim_ok: beneficiary_signed & unlocked & paid_enough\n\
claim_action: redeemer`action = \"CLAIM\"\n\
cancel_action: redeemer`action = \"CANCEL\"\n\
claim_selected: claim_action & claim_ok\n\
cancel_selected: cancel_action & custodian_signed\n\
authorized: claim_selected | cancel_selected\n\
require[\"vault action unauthorized\"] authorized"

let beneficiary = Types.Pub_key_hash.of_string "k3g-beneficiary"
let custodian = Types.Pub_key_hash.of_string "k3g-custodian"
let stranger = Types.Pub_key_hash.of_string "k3g-stranger"
let address hash = Cabol_kernel.Credential.make
    ~payment:(Cabol_kernel.Credential.payment_pubkey hash) ()

let output hash amount =
  { M.address = address hash;
    value = V.of_lovelace (Types.Lovelace.of_z (Z.of_int amount)) }

let checked () =
  match M.lower_source ~output_guard_id:"fc05-outputs"
          ~signer_guard_id:"fc05-signers"
          ~output_source:"tx.outputs length"
          ~signer_source:"tx.signatories length"
          ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8) source with
  | Ok value -> value
  | Error error -> assert_failure (M.string_of_error error)

let fixture ?(outputs = [ output beneficiary 5 ])
    ?(signers = [ beneficiary ]) ?(amount = 5) ?(deadline = 10)
    ?(validity_from = 10) ?(action = "CLAIM") () =
  { M.outputs; signers; beneficiary; custodian;
    amount = Z.of_int amount; deadline = Z.of_int deadline;
    validity_from = Z.of_int validity_from; action }

let accepted = function
  | R.{ decision = Accepted; _ } -> true
  | R.{ decision = Rejected _; _ } -> false

let residual_accepted artifact =
  match M.eval_residual artifact with
  | Ok result -> Eval.is_unit_success result
  | Error error -> assert_failure (M.string_of_error error)

let compile fixture =
  match M.compile ~path:"examples/karda/vault_s3_claim_cancel.karda"
          ~checked:(checked ()) fixture with
  | Ok artifact -> artifact
  | Error error -> assert_failure (M.string_of_error error)

let test_parse_pretty_and_precedence _ =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok program ->
      assert_equal source (S.pretty program);
      assert_equal source (S.pretty (match S.parse (S.pretty program) with
        | Ok value -> value
        | Error error -> assert_failure (S.string_of_parse_error error)));
      (match List.find_opt (fun statement ->
               match statement.S.node with
               | S.Binding binding -> binding.name.node = "authorized"
               | S.Purpose _ | S.Params _ | S.Require _
               | S.Require_always_accept _ -> false) program with
       | Some { S.node = S.Binding { value = { S.node = S.Boolean_or _; _ }; _ }; _ } -> ()
       | _ -> assert_failure "FC05 authorized binding must be scalar OR")

let test_types_and_ir _ =
  let plan = F.plan (checked ()) in
  assert_equal
    [ "let credentials = credential-each"; "let matches = equality-each";
      "let selected = mask-where"; "let paid = sum";
      "let paid_lovelace = lovelace-of";
      "let beneficiary_signed = membership-each";
      "let custodian_signed = membership-each";
      "let paid_enough = greater-equal"; "let unlocked = greater-equal";
      "let claim_ok = boolean-and"; "let claim_action = equality";
      "let cancel_action = equality"; "let claim_selected = boolean-and";
      "let cancel_selected = boolean-and"; "let authorized = boolean-or";
      "require" ]
    (I.operation_sequence plan);
  assert_bool "complete FC05 plan validates" (match F.validate_plan plan with
    | Ok () -> true | Error _ -> false)

let test_scalar_operator_types_and_forged_plan _ =
  let schema =
    match T.fc05_schema ~output_guard_id:"o" ~signer_guard_id:"s"
            ~output_source:"outputs" ~signer_source:"signers"
            ~output_maximum:(Z.of_int 2) ~signer_maximum:(Z.of_int 2) () with
    | Ok schema -> schema
    | Error error -> assert_failure (T.string_of_schema_error error)
  in
  let expression text =
    match S.parse ("x: " ^ text) with
    | Ok [ { S.node = S.Binding binding; _ } ] -> binding.value
    | Ok _ -> assert_failure "one expression expected"
    | Error error -> assert_failure (S.string_of_parse_error error)
  in
  (match S.parse "x: left | middle & right" with
   | Ok [ { S.node = S.Binding { value = { S.node = S.Boolean_or (_, right); _ }; _ }; _ } ] ->
       (match right.S.node with
        | S.Boolean_and _ -> ()
        | _ -> assert_failure "& must bind more tightly than |")
   | _ -> assert_failure "OR precedence parse");
  (match T.check_expr ~schema (expression "datum`beneficiary in tx`signatories") with
   | Ok { T.typ = T.Scalar T.Boolean; _ } -> ()
   | Ok _ -> assert_failure "nominal membership type"
   | Error error -> assert_failure (T.string_of_error error));
  (match T.check_expr ~schema
           (expression "datum`beneficiary = datum`custodian") with
   | Ok { T.form = T.Checked_equality _; typ = T.Scalar T.Boolean; _ } -> ()
   | Ok _ -> assert_failure "same-typed nominal scalar equality"
   | Error error -> assert_failure (T.string_of_error error));
  (match T.check_expr ~schema:(T.with_scalar_equality T.default_schema)
           (expression "1 = 2") with
   | Ok { T.form = T.Checked_equality _; typ = T.Scalar T.Boolean; _ } -> ()
   | Ok _ -> assert_failure "reusable scalar equality opt-in"
   | Error error -> assert_failure (T.string_of_error error));
  List.iter
    (fun (text, code) ->
      match T.check_expr ~schema (expression text) with
      | Ok _ -> assert_failure ("expected type error for " ^ text)
      | Error error -> assert_equal code error.T.code)
    [ ("1 | 2", "KARD-E2017");
      ("1 = \"one\"", "KARD-E2304");
      ("1 in tx`signatories", "KARD-E2003") ];
  let plan = F.plan (checked ()) in
  let root = I.root plan in
  let shifted =
    { (I.span root) with
      S.start_pos = { (I.span root).S.start_pos with column = 2 } }
  in
  let forged = I.For_testing.make_plan ~root:(I.For_testing.make_operation
      (I.node root) (I.typ root) shifted)
      ~operations:(I.operations plan) ~checked:(I.checked_program plan)
  in
  match F.validate_plan forged with
  | Ok () -> assert_failure "forged FC05 plan accepted"
  | Error error -> assert_equal "KARD-E2400" error.T.code

let test_reference_ir_differential _ =
  let cases =
    [ ("claim happy", fixture (), true);
      ("missing beneficiary", fixture ~signers:[ custodian ] (), false);
      ("early validity", fixture ~validity_from:9 (), false);
      ("low payout", fixture ~outputs:[ output beneficiary 4 ] (), false);
      ("cancel custodian", fixture ~action:"CANCEL" ~validity_from:0
         ~outputs:[ output stranger 0 ] ~signers:[ custodian ] (), true);
      ("cancel missing custodian", fixture ~action:"CANCEL" ~signers:[ beneficiary ] (), false);
      ("claim with cancel evidence", fixture ~signers:[ custodian ] (), false);
      ("cancel with claim evidence", fixture ~action:"CANCEL" ~signers:[ beneficiary ] (), false);
      ("duplicate beneficiary signer", fixture
         ~signers:[ beneficiary; beneficiary ] (), true);
      ("split aggregate", fixture ~outputs:[ output stranger 99; output beneficiary 2;
         output beneficiary 3 ] (), true) ]
  in
  List.iter
    (fun (label, fixture, expected) ->
      let plan = checked () in
      let reference =
        match M.eval_reference plan fixture with
        | Ok value -> accepted value
        | Error error -> assert_failure (label ^ ": " ^ M.string_of_error error)
      in
      let array_ir =
        match M.eval_array_ir plan fixture with
        | Ok value -> accepted value
        | Error error -> assert_failure (label ^ ": " ^ M.string_of_error error)
      in
      assert_equal ~msg:(label ^ " reference") expected reference;
      assert_equal ~msg:(label ^ " array IR") reference array_ir;
      let artifact = compile fixture in
      assert_equal ~msg:(label ^ " residual") expected
        (residual_accepted artifact))
    cases;
  (* Unknown actions still reject on the interpreter; residual compile must
     not invent Constr tag 0. *)
  let unknown = fixture ~action:"OTHER" () in
  let plan = checked () in
  (match M.eval_reference plan unknown with
   | Ok value -> assert_equal ~msg:"unknown action reference" false (accepted value)
   | Error error -> assert_failure ("unknown action reference: " ^ M.string_of_error error));
  (match M.eval_array_ir plan unknown with
   | Ok value -> assert_equal ~msg:"unknown action array IR" false (accepted value)
   | Error error -> assert_failure ("unknown action array IR: " ^ M.string_of_error error))

let test_full_value_survives_and_rows_are_lovelace_only _ =
  let asset = { V.policy = Types.Policy_id.of_string "k3g-policy";
                name = Types.Token_name.of_string "token" } in
  let full = V.add (V.of_lovelace (Types.Lovelace.of_z (Z.of_int 5)))
      (V.singleton asset (Types.Token_amount.of_z Z.one)) in
  let fixture = fixture ~outputs:[ { M.address = address beneficiary; value = full } ] () in
  let artifact = compile fixture in
  assert_equal 1 (List.length (M.fixture artifact).outputs);
  assert_equal [ (1, 5) ] (M.output_pairs artifact);
  assert_bool "non-ADA value remains in fixture"
    (match (M.fixture artifact).outputs with
     | [ row ] -> V.equal row.value full
     | _ -> false)

let test_fixture_bounds_and_action_tags _ =
  let nine_outputs = List.init 9 (fun _ -> output beneficiary 1) in
  let nine_signers =
    List.init 9 (fun index ->
      Types.Pub_key_hash.of_string ("k3g-signer-" ^ string_of_int index))
  in
  let assert_compile_error code value =
    match M.compile ~path:"examples/karda/vault_s3_claim_cancel.karda"
            ~checked:(checked ()) value with
    | Ok _ -> assert_failure ("expected " ^ code)
    | Error error -> assert_equal code error.T.code
  in
  assert_compile_error "KARD-E2413" (fixture ~outputs:nine_outputs ());
  assert_compile_error "KARD-E2413" (fixture ~signers:nine_signers ());
  (* + CLAIM/CANCEL keep the canonical residual tags. *)
  assert_equal 1 (M.action_tag (compile (fixture ~action:"CLAIM" ())));
  assert_equal 2 (M.action_tag (compile (fixture ~action:"CANCEL" ())));
  (* − Unknown / lowercase actions must not bake Constr tag 0. *)
  List.iter
    (fun action ->
      match M.compile ~path:"examples/karda/vault_s3_claim_cancel.karda"
              ~checked:(checked ()) (fixture ~action ()) with
      | Ok artifact ->
          assert_failure
            (Printf.sprintf
               "unknown action %S must not compile (got tag %d)"
               action (M.action_tag artifact))
      | Error error ->
          assert_equal ~msg:("unknown action " ^ action) "KARD-E2418"
            error.T.code;
          assert_bool
            ("unknown action " ^ action ^ " names the text")
            (let needle = "\"" ^ action ^ "\"" in
             let rec contains i =
               i + String.length needle <= String.length error.T.message
               && (String.sub error.T.message i (String.length needle) = needle
                   || contains (i + 1))
             in
             contains 0))
    [ "STEAL"; "claim"; "OTHER" ]

let rec count_primop wanted = function
  | Cps.TLocated (_, term) -> count_primop wanted term
  | Cps.TPrimApp (operation, args, _) ->
      (if operation = wanted then 1 else 0)
      + List.fold_left (fun total term -> total + count_primop wanted term) 0 args
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      count_primop wanted left + count_primop wanted right
  | Cps.TApp (fn, args) ->
      count_primop wanted fn
      + List.fold_left (fun total term -> total + count_primop wanted term) 0 args
  | Cps.TContApp (_, args) ->
      List.fold_left (fun total term -> total + count_primop wanted term) 0 args
  | Cps.TIf (condition, yes, no) ->
      count_primop wanted condition + count_primop wanted yes
      + count_primop wanted no
  | Cps.TSelect (term, _) | Cps.THalt term -> count_primop wanted term
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> 0

let test_cps_backend_metadata_and_determinism _ =
  let first = compile (fixture ()) in
  let second = compile (fixture ()) in
  let first_outcome = M.outcome first in
  let second_outcome = M.outcome second in
  let artifacts outcome =
    match outcome.Cabol_backend.Compile.artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "missing deterministic artifact"
  in
  let first_artifacts = artifacts first_outcome in
  let second_artifacts = artifacts second_outcome in
  assert_equal first_artifacts.uplc_text second_artifacts.uplc_text;
  assert_equal first_artifacts.source_map_v3 second_artifacts.source_map_v3;
  assert_equal (M.cps_program first) (M.cps_program second);
  assert_equal (M.input first).source_files (M.input second).source_files;
  assert_equal (Some Cabol_kernel.Script_context.Spending) (M.input first).purpose;
  assert_equal "karda" (M.input first).language_id;
  assert_equal
    (Some Cabol_backend.Backend_artifacts.Fixture_residual)
    first_artifacts.residual_mode;
  assert_bool "fixture residual is nonempty" (String.length first_artifacts.uplc_text > 0);
  assert_bool "list walk" (count_primop Cps.PHeadList (M.cps_program first).body > 0);
  assert_bool "equality" (count_primop Cps.PEq (M.cps_program first).body > 0);
  assert_bool "addition" (count_primop Cps.PAdd (M.cps_program first).body > 0);
  assert_bool "lower-bound" (count_primop Cps.PLte (M.cps_program first).body > 1);
  assert_bool "conditional" (match Cps.strip_locations (M.cps_program first).body with
    | Cps.TLetCont _ | Cps.TIf _ -> true
    | _ -> false);
  match first_artifacts.source_map_v3 with
  | None -> assert_failure "missing source map"
  | Some map ->
      assert_bool "source path" (String.length map > 0 &&
        let needle = "examples/karda/vault_s3_claim_cancel.karda" in
        let rec contains i =
          i + String.length needle <= String.length map
          && (String.sub map i (String.length needle) = needle
              || contains (i + 1))
        in contains 0);
      (match (M.input first).source_map_locs with
       | None -> assert_failure "missing input source locations"
       | Some locations ->
           List.iter (fun name ->
             assert_bool ("source location " ^ name)
               (List.exists (fun (actual, _) -> actual = name) locations.loc_map))
             [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
               "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
               "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
               "cancel_selected"; "authorized"; "require" ])

let suite =
  "fc05-residual" >::: [
    "parse-pretty-precedence" >:: test_parse_pretty_and_precedence;
    "types-ir" >:: test_types_and_ir;
    "scalar-operators-forged-plan" >:: test_scalar_operator_types_and_forged_plan;
    "reference-ir-residual" >:: test_reference_ir_differential;
    "full-value-rows" >:: test_full_value_survives_and_rows_are_lovelace_only;
    "fixture-bounds-action-tags" >:: test_fixture_bounds_and_action_tags;
    "cps-metadata-determinism" >:: test_cps_backend_metadata_and_determinism;
  ]

let () = run_test_tt_main suite
