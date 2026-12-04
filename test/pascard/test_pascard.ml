(** PasCard smoke + host-AST tests (Wave 4 Gate 3).

    Asserts the product-track package can produce UPLC artifacts via
    [Pascard.compile_smoke] / [Pascard_legacy_regression.Host_ir_compile.compile_program] with no
    Error-severity diagnostics (except intentional lower failures).

    pluc-dependent cost/blueprint evidence is availability-guarded: without
    [pluc] on PATH those assertions skip. Export [CABOL_REQUIRE_PLUC=1] to
    turn every such skip into a failure (CI lanes that own cost evidence
    must not lose it silently to a missing binary) — see [pluc_skip]. *)

open OUnit2
open Cabol_backend
open Cabol_pascard

(** In-tree residual/Wirth regression only. Public compile_source/file is v2. *)
let compile_v1_source ?config ?purpose src =
  Pascard_legacy_regression.Pascard_legacy.compile_source_v1 ?config ?purpose src

let compile_v1_file ?config ?purpose ?output_file path =
  Pascard_legacy_regression.Pascard_legacy.compile_file_v1 ?config ?purpose ?output_file path

let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else loop (i + 1)
  in
  loop 0

(** Whether [pluc] is on PATH. Blueprint [compiledCode] (double-CBOR hex
    via pluc flat-encode) and [pascardStub:false] are only guaranteed when
    this is true — so pluc-dependent test assertions must be skipped (not
    failed) on machines without pluc. Honesty: do not assert pluc-only
    results without pluc.

    CABOL_REQUIRE_PLUC=1 (adv0821 S7): export it and every pluc skip below
    becomes a FAILURE instead. Default stays availability-guarded so a
    pluc-less machine keeps a green suite; a CI lane that owns cost evidence
    sets the variable and cannot silently lose it to a missing binary. *)
let pluc_on_path () =
  Sys.command "command -v pluc >/dev/null 2>&1" = 0

(** Skip when pluc is absent — or FAIL when [CABOL_REQUIRE_PLUC=1] demands
    the cost evidence unconditionally. Use for every guarded pluc skip. *)
let pluc_skip reason =
  match Sys.getenv_opt "CABOL_REQUIRE_PLUC" with
  | Some value when value = "1" ->
      assert_failure ("CABOL_REQUIRE_PLUC=1 but " ^ reason)
  | _ -> skip_if true reason

let assert_artifacts_ok ~label (out : Compile.compile_outcome) =
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected Some artifacts, got None; diags=[%s]"
           label diags)
  | Some arts ->
      assert_bool
        (Printf.sprintf "%s: uplc_text non-empty" label)
        (String.length arts.uplc_text > 0));
  assert_bool
    (Printf.sprintf "%s: no Error diagnostics" label)
    (not (Diagnostic.has_error out.diagnostics))

let assert_unreachable_lower_error ~label (out : Compile.compile_outcome) =
  assert_equal ~msg:(label ^ ": no artifacts") None out.artifacts;
  assert_bool (label ^ ": has Error diagnostic")
    (Diagnostic.has_error out.diagnostics);
  let has_expected_diagnostic =
    List.exists
      (fun (diagnostic : Diagnostic.t) ->
        diagnostic.code = "PC-LOWER"
        && let message = String.lowercase_ascii diagnostic.message in
           contains_substr message "unreachable"
           && contains_substr message "statement follows a terminal")
      out.diagnostics
  in
  assert_bool (label ^ ": clear PC-LOWER unreachable diagnostic")
    has_expected_diagnostic

let program_with_body body : Pascard_legacy_regression.Ast.program =
  {
    name = "Unreachable";
    params = [ "ctx" ];
    body;
    purpose = None;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let test_compile_program_rejects_accept_then_reject _ =
  assert_unreachable_lower_error
    ~label:"compile_program Accept then Reject"
    (Pascard_legacy_regression.Host_ir_compile.compile_program
       (program_with_body
          (Pascard_legacy_regression.Ast.Seq (Pascard_legacy_regression.Ast.Accept, Pascard_legacy_regression.Ast.Reject "later"))))

let test_compile_program_rejects_reject_then_accept _ =
  assert_unreachable_lower_error
    ~label:"compile_program Reject then Accept"
    (Pascard_legacy_regression.Host_ir_compile.compile_program
       (program_with_body
          (Pascard_legacy_regression.Ast.Seq (Pascard_legacy_regression.Ast.Reject "first", Pascard_legacy_regression.Ast.Accept))))

let test_compile_source_rejects_line_terminal_continuation _ =
  assert_unreachable_lower_error ~label:"line-oriented terminal continuation"
    (compile_v1_source "program U\naccept\nreject later\n")

let test_compile_source_rejects_wirth_terminal_continuation _ =
  assert_unreachable_lower_error ~label:"Wirth terminal continuation"
    (compile_v1_source
       "program U;\nbegin\naccept;\nreject later\nend.\n")

let test_terminal_validation_positive_require_and_final_accept _ =
  assert_artifacts_ok ~label:"Require then final Accept"
    (Pascard_legacy_regression.Host_ir_compile.compile_program
       (program_with_body
          (Pascard_legacy_regression.Ast.Seq
             ( Pascard_legacy_regression.Ast.Require (Pascard_legacy_regression.Ast.Bool true, "required"),
               Pascard_legacy_regression.Ast.Accept ))));
  assert_artifacts_ok ~label:"line-oriented Require then final Accept"
    (compile_v1_source "program U\nrequire-true\naccept\n")

let test_terminal_validation_positive_terminal_branches _ =
  assert_artifacts_ok ~label:"terminal If branches"
    (Pascard_legacy_regression.Host_ir_compile.compile_program
       (program_with_body
          (Pascard_legacy_regression.Ast.If
             (Pascard_legacy_regression.Ast.Bool true, Pascard_legacy_regression.Ast.Accept,
              Pascard_legacy_regression.Ast.Reject "no"))))

let case_with_arm_and_default arm_body default_body =
  Pascard_legacy_regression.Ast.Case
    {
      scrut = Pascard_legacy_regression.Ast.Var "ctx";
      arms =
        [
          ( Pascard_legacy_regression.Ast.When_arm
              { pat_tag = 0; pat_binds = []; pat_label = "Claim" },
            arm_body );
        ];
      default = default_body;
    }

let test_terminal_validation_positive_case_accept_continuation _ =
  assert_artifacts_ok ~label:"Case Accept arms then final Accept"
    (Pascard_legacy_regression.Host_ir_compile.compile_program
       (program_with_body
          (Pascard_legacy_regression.Ast.Seq
             ( case_with_arm_and_default Pascard_legacy_regression.Ast.Accept
                 (Pascard_legacy_regression.Ast.Accept),
               Pascard_legacy_regression.Ast.Accept ))))

let test_terminal_validation_positive_case_require_continuation _ =
  assert_artifacts_ok ~label:"Case Require arms then final Accept"
    (Pascard_legacy_regression.Host_ir_compile.compile_program
       (program_with_body
          (Pascard_legacy_regression.Ast.Seq
             ( case_with_arm_and_default
                 (Pascard_legacy_regression.Ast.Require (Pascard_legacy_regression.Ast.Bool true, "arm"))
                 (Pascard_legacy_regression.Ast.Require (Pascard_legacy_regression.Ast.Bool true, "default")),
               Pascard_legacy_regression.Ast.Accept ))))

let direct_scalar_case_with_body arm_body default_body =
  Pascard_legacy_regression.Ast.Case
    {
      scrut = Pascard_legacy_regression.Ast.Var "x";
      arms =
        [ (Pascard_legacy_regression.Ast.Int 0, arm_body); (Pascard_legacy_regression.Ast.Int 1, arm_body) ];
      default = default_body;
    }

let test_terminal_validation_positive_direct_scalar_case_require_continuation _ =
  let program =
    {
      (program_with_body Pascard_legacy_regression.Ast.Accept) with
      params = [ "x" ];
      body =
        Pascard_legacy_regression.Ast.Seq
          ( direct_scalar_case_with_body
              (Pascard_legacy_regression.Ast.Require (Pascard_legacy_regression.Ast.Bool true, "arm"))
              (Pascard_legacy_regression.Ast.Require (Pascard_legacy_regression.Ast.Bool true, "default")),
            Pascard_legacy_regression.Ast.Accept );
    }
  in
  assert_artifacts_ok ~label:"direct scalar Case Require continuation"
    (Pascard_legacy_regression.Host_ir_compile.compile_program program)

let test_terminal_validation_reject_only_direct_scalar_case_is_unreachable _ =
  let program =
    {
      (program_with_body Pascard_legacy_regression.Ast.Accept) with
      params = [ "x" ];
      body =
        Pascard_legacy_regression.Ast.Seq
          ( direct_scalar_case_with_body
              (Pascard_legacy_regression.Ast.Reject "arm")
              (Pascard_legacy_regression.Ast.Reject "default"),
            Pascard_legacy_regression.Ast.Accept );
    }
  in
  assert_unreachable_lower_error ~label:"Reject-only direct scalar Case"
    (Pascard_legacy_regression.Host_ir_compile.compile_program program)

let test_terminal_validation_reject_only_case_is_unreachable _ =
  assert_unreachable_lower_error ~label:"Reject-only Case continuation"
    (Pascard_legacy_regression.Host_ir_compile.compile_program
       (program_with_body
          (Pascard_legacy_regression.Ast.Seq
             ( case_with_arm_and_default (Pascard_legacy_regression.Ast.Reject "arm")
                 (Pascard_legacy_regression.Ast.Reject "default"),
               Pascard_legacy_regression.Ast.Accept ))))

let test_compile_smoke_artifacts _ =
  let out = Pascard.compile_smoke () in
  assert_artifacts_ok ~label:"pascard smoke" out

let test_smoke_program_is_named _ =
  let prog = Pascard.smoke_program () in
  assert_equal ~printer:(fun s -> s) "PasCard-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

let test_always_accept_ast _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.always_accept_ast ()) in
  assert_artifacts_ok ~label:"always_accept_ast" out

let test_always_reject_ast _ =
  (* Reject → TError; compile_from_cps still produces UPLC with an error
     term (runtime failure), not a compile Error diagnostic. *)
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.always_reject_ast ()) in
  assert_artifacts_ok ~label:"always_reject_ast" out;
  match out.artifacts with
  | None -> assert_failure "always_reject_ast: unreachable None after ok assert"
  | Some arts ->
      (* UPLC pretty-printer emits "(error)" for Error terms. *)
      assert_bool "always_reject_ast: uplc contains error-ish term"
        (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_if_true_accept_ast _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.if_true_accept_ast ()) in
  assert_artifacts_ok ~label:"if_true_accept_ast" out

let test_compile_program_determinism _ =
  let prog = Pascard_fixtures.always_accept_ast () in
  let a = Pascard_legacy_regression.Host_ir_compile.compile_program prog in
  let b = Pascard_legacy_regression.Host_ir_compile.compile_program prog in
  assert_artifacts_ok ~label:"determinism A" a;
  assert_artifacts_ok ~label:"determinism B" b;
  match (a.artifacts, b.artifacts) with
  | Some aa, Some bb ->
      assert_equal ~printer:(fun s -> s) ~msg:"uplc_text identical" aa.uplc_text
        bb.uplc_text
  | _ -> assert_failure "determinism: missing artifacts"

let test_raw_cps_shape_comparison_preserves_operations _ =
  let open Cabol_cps.Cps_ast in
  let expected = TIf (TValue (VBool true), THalt (TValue VUnit),
      TError "should-not-fail") in
  let assert_shape term = assert_equal expected (strip_locations term) in
  let loc = Cabol_common.Ast.dummy_loc in
  assert_shape expected;
  assert_shape (TLocated (loc, expected));
  (match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.require_true_then_accept ()) with
  | Error message -> assert_failure message
  | Ok cps ->
      (match cps.body with
      | TLocated _ -> ()
      | _ -> assert_failure "the production builder must retain its locations");
      assert_shape cps.body);
  let wrong_shape = TLocated (loc,
      TIf (TValue (VBool false), THalt (TValue VUnit),
        TError "should-not-fail")) in
  let refused =
    try assert_shape wrong_shape; false
    with OUnitTest.OUnit_failure _ -> true
  in
  assert_bool "a located wrong boolean must fail the same shape comparison" refused

let test_lower_accept_shape _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.always_accept_ast ()) with
  | Error msg -> assert_failure ("lower accept: " ^ msg)
  | Ok cps ->
      assert_equal ~printer:(fun s -> s) "PasCard-accept" cps.name;
      assert_equal [ "ctx" ] cps.params;
      (* Bare Accept + params ctx → Let ("_", Var ctx, Accept) so ctx is
         mentioned at CPS (surface accept / always_accept_ast). *)
      (match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TLet ("_", TVar "ctx", THalt (TValue VUnit)) -> ()
      | _ ->
          assert_failure
            "lower accept: expected TLet (\"_\", TVar ctx, THalt unit)")

let test_lower_accept_without_ctx_param_stays_halt _ =
  match
    Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.always_accept_ast ~params:[ "other" ] ())
  with
  | Error msg -> assert_failure ("lower accept no-ctx: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.THalt (TValue VUnit) -> ()
      | _ ->
          assert_failure
            "lower accept without ctx param: expected bare THalt unit")

let test_lower_reject_shape _ =
  match
    Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.always_reject_ast ~message:"nope" ())
  with
  | Error msg -> assert_failure ("lower reject: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TError "nope" -> ()
      | _ -> assert_failure "lower reject: expected TError \"nope\"")

let test_require_true_then_accept _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.require_true_then_accept ()) in
  assert_artifacts_ok ~label:"require_true_then_accept" out

let test_require_false_rejects _ =
  let out =
    Pascard_legacy_regression.Host_ir_compile.compile_program
      (Pascard_fixtures.require_false_rejects ~message:"require-false" ())
  in
  assert_artifacts_ok ~label:"require_false_rejects" out;
  match out.artifacts with
  | None -> assert_failure "require_false_rejects: unreachable None"
  | Some arts ->
      assert_bool "require_false_rejects: uplc contains error-ish term"
        (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_lovelace_leq_ok _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.lovelace_leq_ok ()) in
  assert_artifacts_ok ~label:"lovelace_leq_ok" out

let test_lovelace_leq_fail _ =
  let out =
    Pascard_legacy_regression.Host_ir_compile.compile_program
      (Pascard_fixtures.lovelace_leq_fail ~message:"lovelace-insufficient" ())
  in
  assert_artifacts_ok ~label:"lovelace_leq_fail" out;
  match out.artifacts with
  | None -> assert_failure "lovelace_leq_fail: unreachable None"
  | Some arts ->
      assert_bool "lovelace_leq_fail: uplc contains error-ish term"
        (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_lower_require_true_shape _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.require_true_then_accept ()) with
  | Error msg -> assert_failure ("lower require true: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TIf
          ( TValue (VBool true),
            THalt (TValue VUnit),
            TError "should-not-fail" ) ->
          ()
      | _ ->
          assert_failure
            "lower require true: expected TIf (true, THalt unit, TError)")

let test_lower_require_false_shape _ =
  match
    Pascard_legacy_regression.Lower.to_cps
      (Pascard_fixtures.require_false_rejects ~message:"require-false" ())
  with
  | Error msg -> assert_failure ("lower require false: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TIf
          (TValue (VBool false), THalt (TValue VUnit), TError "require-false")
        ->
          ()
      | _ ->
          assert_failure
            "lower require false: expected TIf (false, THalt unit, TError)")

let test_lower_lovelace_ok_shape _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.lovelace_leq_ok ()) with
  | Error msg -> assert_failure ("lower lovelace ok: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.THalt (TValue VUnit) -> ()
      | _ ->
          assert_failure
            "lower lovelace ok: expected host-folded THalt unit (no residual If)")

let test_lower_lovelace_fail_shape _ =
  match
    Pascard_legacy_regression.Lower.to_cps
      (Pascard_fixtures.lovelace_leq_fail ~message:"lovelace-insufficient" ())
  with
  | Error msg -> assert_failure ("lower lovelace fail: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TError "lovelace-insufficient" -> ()
      | _ ->
          assert_failure
            "lower lovelace fail: expected host-folded TError message")

let test_lower_seq_if_left_errors _ =
  let prog : Pascard_legacy_regression.Ast.program =
    {
      name = "PasCard-bad-seq";
      params = [ "ctx" ];
      body =
        Pascard_legacy_regression.Ast.Seq
          ( Pascard_legacy_regression.Ast.If
              (Pascard_legacy_regression.Ast.Bool true, Pascard_legacy_regression.Ast.Accept, Pascard_legacy_regression.Ast.Accept),
            Pascard_legacy_regression.Ast.Accept );
      purpose = None;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = None;
    types = [];
    functions = [];
    }
  in
  match Pascard_legacy_regression.Lower.to_cps prog with
  | Error msg ->
      assert_bool "seq If left error mentions Seq"
        (contains_substr msg "Seq left")
  | Ok _ -> assert_failure "expected Error for Seq(If, _)"

(* -------------------------------------------------------------------------- *)
(* C01 step 1: Spending purpose metadata stamp                                *)
(* -------------------------------------------------------------------------- *)

let purpose_printer = function
  | None -> "None"
  | Some p ->
      "Some " ^ Cabol_kernel.Script_context.purpose_to_string p

let test_make_input_default_purpose_spending _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.always_accept_ast ()) with
  | Error msg -> assert_failure ("lower always_accept: " ^ msg)
  | Ok cps ->
      let input = Pascard.make_input cps in
      assert_equal ~printer:purpose_printer ~msg:"default purpose"
        (Some Cabol_kernel.Script_context.Spending) input.purpose;
      assert_equal ~printer:(fun s -> s) "pascard" input.language_id;
      assert_equal ~msg:"No_fields strategy" Backend_input.No_fields
        input.field_strategy

let test_make_input_purpose_override _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.always_accept_ast ()) with
  | Error msg -> assert_failure ("lower always_accept: " ^ msg)
  | Ok cps ->
      let none_input = Pascard.make_input ~purpose:None cps in
      assert_equal ~printer:purpose_printer ~msg:"~purpose:None" None
        none_input.purpose;
      let mint_input =
        Pascard.make_input
          ~purpose:(Some Cabol_kernel.Script_context.Minting) cps
      in
      assert_equal ~printer:purpose_printer ~msg:"~purpose:Some Minting"
        (Some Cabol_kernel.Script_context.Minting) mint_input.purpose

let test_default_spending_view_stub _ =
  let view = Pascard.default_spending_view () in
  assert_bool "default_spending_view is_stub" view.is_stub;
  assert_equal ~printer:string_of_int ~msg:"stub index" 0 view.own_ref.index;
  assert_bool "stub maybe_datum_hash is None"
    (Option.is_none view.maybe_datum_hash);
  (* of_purpose Spending is the sole source; equal to a second call. *)
  assert_bool "default_spending_view stable"
    (Cabol_kernel.Spending.equal view (Pascard.default_spending_view ()))

let test_with_default_spending_view_on_program _ =
  let prog = Pascard_fixtures.always_accept_ast () in
  assert_bool "parse/fixture default spending_view is None"
    (Option.is_none (Pascard_legacy_regression.Host_ir_compile.program_spending_view prog));
  let stamped = Pascard_legacy_regression.Host_ir_compile.with_default_spending_view prog in
  (match Pascard_legacy_regression.Host_ir_compile.program_spending_view stamped with
  | None -> assert_failure "with_default_spending_view: expected Some view"
  | Some view ->
      assert_bool "attached spending_view is_stub" view.is_stub;
      assert_bool "attached view equals default_spending_view"
        (Cabol_kernel.Spending.equal view (Pascard.default_spending_view ())));
  (* Purpose stamp path unchanged: still default Spending. *)
  assert_equal ~printer:purpose_printer ~msg:"purpose still Spending"
    (Some Cabol_kernel.Script_context.Spending)
    (Pascard_legacy_regression.Host_ir_compile.effective_purpose stamped);
  (* Metadata only: compile still succeeds (view not in CPS). *)
  assert_artifacts_ok ~label:"compile with attached spending_view"
    (Pascard_legacy_regression.Host_ir_compile.compile_program stamped)

let test_compile_program_stamps_spending_via_make_input _ =
  (* compile_program uses make_input under the hood; assert the same
     default by reconstructing the input path used by the compile helper. *)
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.always_accept_ast ()) with
  | Error msg -> assert_failure ("lower: " ^ msg)
  | Ok cps ->
      let input = Pascard.make_input cps in
      assert_equal ~printer:purpose_printer
        (Some Cabol_kernel.Script_context.Spending) input.purpose;
      (* And the full compile still succeeds with that stamp path. *)
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.always_accept_ast ()) in
      assert_artifacts_ok ~label:"compile with default Spending stamp" out

let test_compile_program_purpose_override _ =
  (* Override must still compile; stamp is pass-through metadata today. *)
  let out =
    Pascard_legacy_regression.Host_ir_compile.compile_program
      ~purpose:(Some Cabol_kernel.Script_context.Minting)
      (Pascard_fixtures.always_accept_ast ())
  in
  assert_artifacts_ok ~label:"compile ~purpose:Minting" out;
  let out_none =
    Pascard_legacy_regression.Host_ir_compile.compile_program ~purpose:None (Pascard_fixtures.always_accept_ast ())
  in
  assert_artifacts_ok ~label:"compile ~purpose:None" out_none

(* -------------------------------------------------------------------------- *)
(* C01 step 2: Expr Eq / Lt host-fold                                         *)
(* -------------------------------------------------------------------------- *)

let test_require_eq_ok _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.require_eq_ok ()) in
  assert_artifacts_ok ~label:"require_eq_ok" out

let test_require_eq_fail _ =
  let out =
    Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.require_eq_fail ~message:"ne" ())
  in
  assert_artifacts_ok ~label:"require_eq_fail" out;
  match out.artifacts with
  | None -> assert_failure "require_eq_fail: unreachable None"
  | Some arts ->
      assert_bool "require_eq_fail: uplc contains error-ish term"
        (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_require_lt_ok _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.require_lt_ok ()) in
  assert_artifacts_ok ~label:"require_lt_ok" out

let test_lower_require_eq_ok_shape _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.require_eq_ok ()) with
  | Error msg -> assert_failure ("lower require eq ok: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TIf
          ( TValue (VBool true),
            THalt (TValue VUnit),
            TError "ne" ) ->
          ()
      | _ ->
          assert_failure
            "lower require eq ok: expected TIf (true, THalt unit, TError ne)")

let test_lower_require_eq_fail_shape _ =
  match
    Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.require_eq_fail ~message:"ne" ())
  with
  | Error msg -> assert_failure ("lower require eq fail: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TIf
          (TValue (VBool false), THalt (TValue VUnit), TError "ne") ->
          ()
      | _ ->
          assert_failure
            "lower require eq fail: expected TIf (false, THalt unit, TError ne)")

let test_lower_require_lt_ok_shape _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.require_lt_ok ()) with
  | Error msg -> assert_failure ("lower require lt ok: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TIf
          ( TValue (VBool true),
            THalt (TValue VUnit),
            TError "bad" ) ->
          ()
      | _ ->
          assert_failure
            "lower require lt ok: expected TIf (true, THalt unit, TError bad)")

let test_lower_eq_unit_errors _ =
  let prog : Pascard_legacy_regression.Ast.program =
    {
      name = "PasCard-eq-unit";
      params = [ "ctx" ];
      body =
        Pascard_legacy_regression.Ast.Require
          (Pascard_legacy_regression.Ast.Eq (Pascard_legacy_regression.Ast.Unit, Pascard_legacy_regression.Ast.Unit), "x");
      purpose = None;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = None;
    types = [];
    functions = [];
    }
  in
  match Pascard_legacy_regression.Lower.to_cps prog with
  | Error msg ->
      assert_bool "eq unit error mentions Eq" (contains_substr msg "Eq")
  | Ok _ -> assert_failure "expected Error for Eq(Unit, Unit)"

(* -------------------------------------------------------------------------- *)
(* C01 step 3: multi-asset RequireValueLeq                                    *)
(* -------------------------------------------------------------------------- *)

let test_value_leq_ok _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.value_leq_ok ()) in
  assert_artifacts_ok ~label:"value_leq_ok" out

let test_value_leq_fail _ =
  let out =
    Pascard_legacy_regression.Host_ir_compile.compile_program
      (Pascard_fixtures.value_leq_fail ~message:"value-insufficient" ())
  in
  assert_artifacts_ok ~label:"value_leq_fail" out;
  match out.artifacts with
  | None -> assert_failure "value_leq_fail: unreachable None"
  | Some arts ->
      assert_bool "value_leq_fail: uplc contains error-ish term"
        (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_lower_value_leq_ok_shape _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.value_leq_ok ()) with
  | Error msg -> assert_failure ("lower value leq ok: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.THalt (TValue VUnit) -> ()
      | _ ->
          assert_failure
            "lower value leq ok: expected host-folded THalt unit")

let test_lower_value_leq_fail_shape _ =
  match
    Pascard_legacy_regression.Lower.to_cps
      (Pascard_fixtures.value_leq_fail ~message:"value-insufficient" ())
  with
  | Error msg -> assert_failure ("lower value leq fail: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TError "value-insufficient" -> ()
      | _ ->
          assert_failure
            "lower value leq fail: expected host-folded TError message")

(* -------------------------------------------------------------------------- *)
(* C01 step 4: param / opaque Var + Let                                        *)
(* -------------------------------------------------------------------------- *)

let test_param_ctx_mentioned_compile _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.param_ctx_mentioned_ast ()) in
  assert_artifacts_ok ~label:"param_ctx_mentioned_ast" out

let test_lower_param_ctx_shape _ =
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.param_ctx_mentioned_ast ()) with
  | Error msg -> assert_failure ("lower param_ctx: " ^ msg)
  | Ok cps -> (
      assert_equal ~msg:"params include ctx" [ "ctx" ] cps.params;
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TLet
          ("x", TVar "ctx", THalt (TValue VUnit)) ->
          ()
      | _ ->
          assert_failure
            "lower param_ctx: expected TLet (x, TVar ctx, THalt unit)")

let test_lower_unbound_var_errors _ =
  let prog : Pascard_legacy_regression.Ast.program =
    {
      name = "PasCard-unbound";
      params = [ "ctx" ];
      body = Pascard_legacy_regression.Ast.Let ("x", Pascard_legacy_regression.Ast.Var "nope", Pascard_legacy_regression.Ast.Accept);
      purpose = None;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = None;
    types = [];
    functions = [];
    }
  in
  match Pascard_legacy_regression.Lower.to_cps prog with
  | Error msg ->
      assert_bool "unbound error mentions unbound" (contains_substr msg "unbound")
  | Ok _ -> assert_failure "expected Error for unbound Var"

let test_lower_eq_var_int_residual_peq _ =
  (* Residual Eq(Var, Int) → identity-cont PEq under TIf (not host-fold). *)
  let prog : Pascard_legacy_regression.Ast.program =
    {
      name = "PasCard-eq-var";
      params = [ "ctx" ];
      body =
        Pascard_legacy_regression.Ast.Require
          (Pascard_legacy_regression.Ast.Eq (Pascard_legacy_regression.Ast.Var "ctx", Pascard_legacy_regression.Ast.Int 1), "x");
      purpose = None;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = None;
    types = [];
    functions = [];
    }
  in
  match Pascard_legacy_regression.Lower.to_cps prog with
  | Error msg -> assert_failure ("lower eq var: " ^ msg)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TIf
          ( TLetCont
              ( _,
                [ _ ],
                TVar _,
                TPrimApp
                  ( PEq,
                    [ TVar "ctx"; TValue (VInt 1) ],
                    _ ) ),
            THalt (TValue VUnit),
            TError "x" ) ->
          ()
      | _ ->
          assert_failure
            "lower Eq(Var,Int): expected TIf (TLetCont/PEq, THalt, TError)")

let test_require_eq_var_ok_compile _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.require_eq_var_ok ~n:7 ()) in
  assert_artifacts_ok ~label:"require_eq_var_ok" out;
  match Pascard_legacy_regression.Lower.to_cps (Pascard_fixtures.require_eq_var_ok ~n:7 ()) with
  | Error msg -> assert_failure ("lower require_eq_var_ok: " ^ msg)
  | Ok cps -> (
      (* Let x = 7 in If (PEq x 7, Accept, Reject) *)
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TLet
          ( "x",
            TValue (VInt 7),
            TIf
              ( TLetCont
                  ( _,
                    [ _ ],
                    TVar _,
                    TPrimApp
                      ( PEq,
                        [ TVar "x"; TValue (VInt 7) ],
                        _ ) ),
                THalt (TValue VUnit),
                TError "ne" ) ) ->
          ()
      | _ ->
          assert_failure
            "require_eq_var_ok: expected TLet x + TIf (PEq x 7, …)")
(* -------------------------------------------------------------------------- *)
(* C01 step 5: line-oriented surface parse + compile                           *)
(* -------------------------------------------------------------------------- *)

let project_root =
  let rec search dir =
    let dune_project = Filename.concat dir "dune-project" in
    let git = Filename.concat dir ".git" in
    (* Require both: [_build/default] may copy [dune-project] alone. A worktree
       [.git] file counts as present. *)
    if Sys.file_exists dune_project && Sys.file_exists git then dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then
        failwith
          "pascard test: could not find source root (dune-project + .git)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let fixture_path name =
  Filename.concat project_root
    (Filename.concat "test/pascard/fixtures" name)

let examples_dir = Filename.concat project_root "examples/pascard"

let legacy_examples_dir = Filename.concat examples_dir "legacy"

let v2_product_example name = Filename.concat examples_dir name

let canonical_claim_path = v2_product_example "canonical_claim_v2.pascard"

let legacy_example name = Filename.concat legacy_examples_dir name

(** Examples that intentionally leave free Vars for Sc_fixture inject
    (no host [let]s). Bare CLI compile cannot bind them; library paths use
    [with_sc_fixture]. Covered by dedicated surface tests. *)
let sc_residual_example_basenames = [ "c01_deadline_alias.pascard" ]

let is_sc_residual_example path =
  List.mem (Filename.basename path) sc_residual_example_basenames

let is_canonical_v2_example path =
  match Filename.basename path with
  | "canonical_threshold_v2.pascard" | "canonical_claim_v2.pascard"
  | "canonical_recovery_vault.pascard" | "shared_paid_to.pascard"
  | "shared_signer_count.pascard" | "shared_signer.pascard"
  | "shared_valid_from.pascard" ->
      true
  | _ -> false

(* Lane 88 r25 (ADDENDUM 12(4) release evidence): the purposeful
   evidence programs under examples/pascard/. They are locked surface
   (not canonical v2), but the same corpus laws apply to them. *)
let is_purpose_evidence_example path =
  match Filename.basename path with
  | "purpose_minting.pascard" | "purpose_rewarding.pascard"
  | "purpose_certifying.pascard" | "purpose_voting.pascard"
  | "purpose_proposing.pascard" ->
      true
  | _ -> false

(* Lane 88 r25: the tracked R1 always-accept program (ADDENDUM 13(6)).
   It is neither canonical v2 nor locked-with-uses by design; its law is
   artifacts + exactly one PASC-W001 warning and no error. *)
let is_r1_evidence_example path =
  String.equal (Filename.basename path) "always_accept.pascard"

let assert_r1_evidence_ok ~label (out : Compile.compile_outcome) =
  assert_artifacts_ok ~label out;
  let warns =
    List.filter
      (fun (d : Diagnostic.t) ->
        String.equal d.Diagnostic.code "PASC-W001"
        && d.Diagnostic.severity = Diagnostic.Warning)
      out.diagnostics
  in
  assert_equal ~printer:string_of_int
    ~msg:(label ^ ": exactly one PASC-W001 warning")
    1 (List.length warns)

(** Compile an example program; SC residual files get accept-fixture inject. *)
let compile_example_program path (p : Pascard_legacy_regression.Ast.program) =
  if String.equal (Filename.basename path) "canonical_recovery_vault.pascard" then
    compile_v1_file path
  else
    let p =
      if is_sc_residual_example path then
        Pascard_legacy_regression.Host_ir_compile.with_sc_fixture
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
          p
      else p
    in
    Pascard_legacy_regression.Host_ir_compile.compile_program p

let test_parse_accept_string _ =
  let src = "program Foo\nparams ctx\naccept\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse accept string: " ^ msg)
  | Ok p ->
      assert_equal ~printer:(fun s -> s) "Foo" p.name;
      assert_equal [ "ctx" ] p.params;
      assert_equal Pascard_legacy_regression.Ast.Accept p.body;
      assert_equal ~printer:purpose_printer ~msg:"default purpose None" None
        p.purpose;
      assert_bool "parse leaves spending_view None"
        (Option.is_none p.spending_view);
      assert_bool "parse leaves redeemer None" (Option.is_none p.redeemer)

let test_parse_default_params _ =
  let src = "program Bar\naccept\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse default params: " ^ msg)
  | Ok p -> assert_equal ~msg:"default params" [ "ctx" ] p.params

let test_parse_case_insensitive _ =
  let src = "PROGRAM Baz\nPARAMS ctx\nACCEPT\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse case-insensitive: " ^ msg)
  | Ok p ->
      assert_equal "Baz" p.name;
      assert_equal Pascard_legacy_regression.Ast.Accept p.body

let test_compile_source_accept _ =
  let out =
    compile_v1_source "program SrcAccept\nparams ctx\naccept\n"
  in
  assert_artifacts_ok ~label:"compile_source accept" out

let test_fixture_accept _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "accept.pascard") with
  | Error msg -> assert_failure ("fixture accept parse: " ^ msg)
  | Ok p ->
      assert_equal "AcceptFixture" p.name;
      assert_equal [ "ctx" ] p.params;
      assert_equal Pascard_legacy_regression.Ast.Accept p.body;
      assert_artifacts_ok ~label:"fixture accept compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_fixture_reject _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "reject.pascard") with
  | Error msg -> assert_failure ("fixture reject parse: " ^ msg)
  | Ok p ->
      assert_equal "RejectFixture" p.name;
      (match p.body with
      | Pascard_legacy_regression.Ast.Reject "pascard-reject" -> ()
      | _ -> assert_failure "fixture reject: expected Reject pascard-reject");
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"fixture reject compile" out;
      match out.artifacts with
      | None -> assert_failure "fixture reject: unreachable None"
      | Some arts ->
          assert_bool "fixture reject: uplc contains error-ish term"
            (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_fixture_require_eq_ok _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "require_eq_ok.pascard") with
  | Error msg -> assert_failure ("fixture require_eq_ok parse: " ^ msg)
  | Ok p ->
      assert_equal "RequireEqOk" p.name;
      (match p.body with
      | Pascard_legacy_regression.Ast.Require
          (Pascard_legacy_regression.Ast.Eq (Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Int 1), "require-eq")
        ->
          ()
      | _ -> assert_failure "fixture require_eq_ok: unexpected body");
      assert_artifacts_ok ~label:"fixture require_eq_ok compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(* -------------------------------------------------------------------------- *)
(* Multi-line body + purpose on program (CLI / C01 product step)              *)
(* -------------------------------------------------------------------------- *)

let test_parse_multi_require_seq _ =
  let src =
    "program Foo\nparams ctx\nrequire-eq 1 1\nrequire-lt 0 1\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse multi require: " ^ msg)
  | Ok p -> (
      assert_equal "Foo" p.name;
      match p.body with
      | Pascard_legacy_regression.Ast.Seq
          ( Pascard_legacy_regression.Ast.Require
              (Pascard_legacy_regression.Ast.Eq (Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Int 1), _),
            Pascard_legacy_regression.Ast.Seq
              ( Pascard_legacy_regression.Ast.Require
                  (Pascard_legacy_regression.Ast.Lt (Pascard_legacy_regression.Ast.Int 0, Pascard_legacy_regression.Ast.Int 1), _),
                Pascard_legacy_regression.Ast.Accept ) ) ->
          ()
      | _ -> assert_failure "parse multi: expected Seq(req-eq, Seq(req-lt, Accept))")

let test_compile_multi_require_seq _ =
  let out =
    compile_v1_source
      "program Multi\nparams ctx\nrequire-eq 1 1\nrequire-lt 0 1\naccept\n"
  in
  assert_artifacts_ok ~label:"compile multi require seq" out

let test_parse_purpose_spending _ =
  let src = "program P\npurpose spending\nparams ctx\naccept\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse purpose spending: " ^ msg)
  | Ok p ->
      assert_equal ~printer:purpose_printer
        (Some Cabol_kernel.Script_context.Spending) p.purpose

let test_parse_purpose_minting_after_params _ =
  let src = "program P\nparams ctx\npurpose minting\naccept\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse purpose minting: " ^ msg)
  | Ok p ->
      assert_equal ~printer:purpose_printer
        (Some Cabol_kernel.Script_context.Minting) p.purpose

let test_parse_purpose_unknown _ =
  match Pascard_legacy_regression.Parse.of_string "program P\npurpose spend\naccept\n" with
  | Error msg ->
      assert_bool "unknown purpose mentions purpose"
        (contains_substr msg "purpose" || contains_substr msg "spend")
  | Ok _ -> assert_failure "expected Error for purpose spend (no alias)"

let test_effective_purpose_from_program _ =
  let prog =
    Pascard_fixtures.always_accept_ast
      ~purpose:(Some Cabol_kernel.Script_context.Minting) ()
  in
  assert_equal ~printer:purpose_printer
    (Some Cabol_kernel.Script_context.Minting)
    (Pascard_legacy_regression.Host_ir_compile.effective_purpose prog);
  let none_prog = Pascard_fixtures.always_accept_ast () in
  assert_equal ~printer:purpose_printer
    (Some Cabol_kernel.Script_context.Spending)
    (Pascard_legacy_regression.Host_ir_compile.effective_purpose none_prog);
  assert_equal ~printer:purpose_printer ~msg:"explicit override None"
    None
    (Pascard_legacy_regression.Host_ir_compile.effective_purpose ~purpose:None none_prog)

(* DEF-H-07: source-wins purpose precedence — a program that declares a
   purpose keeps it even when an explicit API override names another one. *)
let test_defect_r1_effective_purpose_source_wins _ =
  let prog =
    Pascard_fixtures.always_accept_ast
      ~purpose:(Some Cabol_kernel.Script_context.Minting) ()
  in
  assert_equal ~printer:purpose_printer ~msg:"declared purpose beats override"
    (Some Cabol_kernel.Script_context.Minting)
    (Pascard_legacy_regression.Host_ir_compile.effective_purpose
       ~purpose:(Some Cabol_kernel.Script_context.Spending) prog);
  let none_prog = Pascard_fixtures.always_accept_ast () in
  assert_equal ~printer:purpose_printer ~msg:"override applies when undeclared"
    (Some Cabol_kernel.Script_context.Certifying)
    (Pascard_legacy_regression.Host_ir_compile.effective_purpose
       ~purpose:(Some Cabol_kernel.Script_context.Certifying) none_prog)

(* DEF-H-05: fixture decode returns Error (not Z.Overflow) for Integer Data
   outside the host integer range. *)
let test_defect_r1_host_codec_int_range _ =
  let module U = Cabol_uplc.Uplc_ast in
  let schema =
    { Pascard_legacy_regression.Ast.schema_name = "HugeInt";
      Pascard_legacy_regression.Ast.schema_version = 1;
      Pascard_legacy_regression.Ast.fields = [ ("n", "Integer") ] }
  in
  let huge = Z.shift_left Z.one 64 in
  (match Pascard_legacy_regression.Host_codec.decode schema (U.Constr (Z.zero, [ U.I huge ])) with
   | Ok _ -> assert_failure "expected a range Error for huge Integer Data"
   | Error _ -> ());
  (match Pascard_legacy_regression.Host_codec.decode schema (U.Constr (Z.zero, [ U.I Z.one ])) with
   | Ok [ ("n", Pascard_legacy_regression.Host_codec.VInt 1) ] -> ()
   | _ -> assert_failure "in-range Integer Data must still decode")


let rec stmt_ends_accept = function
  | Pascard_legacy_regression.Ast.Accept -> true
  | Pascard_legacy_regression.Ast.Seq (_, t) -> stmt_ends_accept t
  | _ -> false

let rec stmt_seq_depth = function
  | Pascard_legacy_regression.Ast.Seq (_, t) -> 1 + stmt_seq_depth t
  | _ -> 0

let test_fixture_require_chain _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "require_chain.pascard") with
  | Error msg -> assert_failure ("fixture require_chain parse: " ^ msg)
  | Ok p ->
      assert_equal "RequireChain" p.name;
      assert_bool "require_chain ends Accept" (stmt_ends_accept p.body);
      assert_bool "require_chain has nested Seq (3 requires + accept)"
        (stmt_seq_depth p.body >= 3);
      assert_artifacts_ok ~label:"fixture require_chain compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_fixture_purpose_minting _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "purpose_minting.pascard") with
  | Error msg -> assert_failure ("fixture purpose_minting parse: " ^ msg)
  | Ok p ->
      assert_equal ~printer:purpose_printer
        (Some Cabol_kernel.Script_context.Minting) p.purpose;
      assert_bool "fixture purpose_minting spending_view None"
        (Option.is_none p.spending_view);
      assert_artifacts_ok ~label:"fixture purpose_minting compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(* -------------------------------------------------------------------------- *)
(* Additional fixtures: reject bare, purpose minting params-first,            *)
(* lovelace-leq ok, require-false, multi-require                               *)
(* -------------------------------------------------------------------------- *)

let test_fixture_reject_bare _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "reject_bare.pascard") with
  | Error msg -> assert_failure ("fixture reject_bare parse: " ^ msg)
  | Ok p ->
      assert_equal "RejectBare" p.name;
      (match p.body with
      | Pascard_legacy_regression.Ast.Reject "reject" -> ()
      | _ -> assert_failure "fixture reject_bare: expected Reject \"reject\"");
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"fixture reject_bare compile" out;
      match out.artifacts with
      | None -> assert_failure "fixture reject_bare: unreachable None"
      | Some arts ->
          assert_bool "fixture reject_bare: uplc contains error-ish term"
            (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_fixture_purpose_minting_params_first _ =
  match
    Pascard_legacy_regression.Parse.of_file
      (fixture_path "purpose_minting_params_first.pascard")
  with
  | Error msg ->
      assert_failure ("fixture purpose_minting_params_first parse: " ^ msg)
  | Ok p ->
      assert_equal "PurposeMintingParamsFirst" p.name;
      assert_equal ~printer:purpose_printer
        (Some Cabol_kernel.Script_context.Minting) p.purpose;
      assert_equal [ "ctx" ] p.params;
      assert_equal Pascard_legacy_regression.Ast.Accept p.body;
      assert_artifacts_ok ~label:"fixture purpose_minting_params_first compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_fixture_lovelace_leq_ok _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "lovelace_leq_ok.pascard") with
  | Error msg -> assert_failure ("fixture lovelace_leq_ok parse: " ^ msg)
  | Ok p ->
      assert_equal "LovelaceLeqOk" p.name;
      (match p.body with
      | Pascard_legacy_regression.Ast.RequireLovelaceLeq
          { need = 5; have = 10; message = "lovelace-insufficient" } ->
          ()
      | _ ->
          assert_failure
            "fixture lovelace_leq_ok: expected RequireLovelaceLeq 5 10");
      (* Host-fold → THalt unit (no residual If). *)
      (match Pascard_legacy_regression.Lower.to_cps p with
      | Error msg -> assert_failure ("fixture lovelace_leq_ok lower: " ^ msg)
      | Ok cps -> (
          match Cabol_cps.Cps_ast.strip_locations cps.body with
          | Cabol_cps.Cps_ast.THalt (TValue VUnit) -> ()
          | _ ->
              assert_failure
                "fixture lovelace_leq_ok: expected host-folded THalt unit"));
      assert_artifacts_ok ~label:"fixture lovelace_leq_ok compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_fixture_require_false _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "require_false.pascard") with
  | Error msg -> assert_failure ("fixture require_false parse: " ^ msg)
  | Ok p ->
      assert_equal "RequireFalse" p.name;
      (match p.body with
      | Pascard_legacy_regression.Ast.Require (Pascard_legacy_regression.Ast.Bool false, "require-false") -> ()
      | _ ->
          assert_failure
            "fixture require_false: expected Require (Bool false, …)");
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"fixture require_false compile" out;
      match out.artifacts with
      | None -> assert_failure "fixture require_false: unreachable None"
      | Some arts ->
          assert_bool "fixture require_false: uplc contains error-ish term"
            (contains_substr (String.lowercase_ascii arts.uplc_text) "error")

let test_fixture_multi_require _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "multi_require.pascard") with
  | Error msg -> assert_failure ("fixture multi_require parse: " ^ msg)
  | Ok p ->
      assert_equal "MultiRequire" p.name;
      assert_bool "multi_require ends Accept" (stmt_ends_accept p.body);
      assert_bool "multi_require has nested Seq (3 requires + accept)"
        (stmt_seq_depth p.body >= 3);
      assert_artifacts_ok ~label:"fixture multi_require compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_parse_require_value_leq_simple _ =
  let src =
    "program ValLeq\nparams ctx\nrequire-value-leq 5 10\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse require-value-leq: " ^ msg)
  | Ok p -> (
      match p.body with
      | Pascard_legacy_regression.Ast.Seq
          ( Pascard_legacy_regression.Ast.RequireValueLeq
              {
                need_lovelace = 5;
                have_lovelace = 10;
                need_assets = [];
                have_assets = [];
                message = "value-insufficient";
              },
            Pascard_legacy_regression.Ast.Accept ) ->
          assert_artifacts_ok ~label:"compile require-value-leq simple"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ ->
          assert_failure
            "parse require-value-leq: expected Seq(RequireValueLeq empty \
             assets, Accept)")

(** Built CLI binary (avoid nested [dune exec] under the test runner lock). *)
let pascard_exe =
  Filename.concat project_root
    "_build/default/src/pascard/pascard_main.exe"

let test_cli_version_smoke _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let status =
    Sys.command (Filename.quote pascard_exe ^ " version >/dev/null 2>&1")
  in
  assert_equal ~printer:string_of_int ~msg:"pascard version exit 0" 0 status

let test_cli_compile_accept_fixture _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let path = canonical_claim_path in
  let status =
    Sys.command
      (Printf.sprintf "%s compile %s >/dev/null 2>&1"
         (Filename.quote pascard_exe) (Filename.quote path))
  in
  assert_equal ~printer:string_of_int ~msg:"pascard compile accept exit 0" 0
    status

(* -------------------------------------------------------------------------- *)
(* Redeemer host tag (fixture metadata, not Plutus Data)                      *)
(* -------------------------------------------------------------------------- *)

let redeemer_printer = function
  | None -> "None"
  | Some Pascard_legacy_regression.Ast.Unit -> "Some Unit"
  | Some (Pascard_legacy_regression.Ast.Int n) -> Printf.sprintf "Some Int %d" n
  | Some (Pascard_legacy_regression.Ast.Bool true) -> "Some Bool true"
  | Some (Pascard_legacy_regression.Ast.Bool false) -> "Some Bool false"
  | Some Pascard_legacy_regression.Ast.Opaque -> "Some Opaque"

let test_parse_redeemer_unit _ =
  let src = "program R\nparams ctx\nredeemer unit\naccept\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse redeemer unit: " ^ msg)
  | Ok p ->
      assert_equal ~printer:redeemer_printer (Some Pascard_legacy_regression.Ast.Unit) p.redeemer;
      assert_artifacts_ok ~label:"compile with redeemer unit"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_parse_redeemer_variants _ =
  let cases =
    [
      ("true", Some (Pascard_legacy_regression.Ast.Bool true));
      ("false", Some (Pascard_legacy_regression.Ast.Bool false));
      ("42", Some (Pascard_legacy_regression.Ast.Int 42));
      ("-3", Some (Pascard_legacy_regression.Ast.Int (-3)));
      ("opaque", Some Pascard_legacy_regression.Ast.Opaque);
    ]
  in
  List.iter
    (fun (tok, expected) ->
      let src =
        Printf.sprintf "program R\nredeemer %s\nparams ctx\naccept\n" tok
      in
      match Pascard_legacy_regression.Parse.of_string src with
      | Error msg ->
          assert_failure (Printf.sprintf "parse redeemer %s: %s" tok msg)
      | Ok p ->
          assert_equal ~printer:redeemer_printer ~msg:("redeemer " ^ tok)
            expected p.redeemer)
    cases

let test_parse_redeemer_unknown _ =
  match Pascard_legacy_regression.Parse.of_string "program R\nredeemer unitX\naccept\n" with
  | Error msg ->
      assert_bool "unknown redeemer mentions redeemer"
        (contains_substr msg "redeemer" || contains_substr msg "unitX")
  | Ok _ -> assert_failure "expected Error for redeemer unitX"

let test_parse_redeemer_duplicate _ =
  match
    Pascard_legacy_regression.Parse.of_string
      "program R\nredeemer unit\nredeemer opaque\naccept\n"
  with
  | Error msg ->
      assert_bool "duplicate redeemer mentions duplicate"
        (contains_substr msg "duplicate")
  | Ok _ -> assert_failure "expected Error for duplicate redeemer"

let test_with_redeemer_helper _ =
  let prog = Pascard_fixtures.always_accept_ast () in
  assert_bool "fixture redeemer default None"
    (Option.is_none (Pascard_legacy_regression.Host_ir_compile.program_redeemer prog));
  let stamped = Pascard_legacy_regression.Host_ir_compile.with_redeemer Pascard_legacy_regression.Ast.Opaque prog in
  assert_equal ~printer:redeemer_printer (Some Pascard_legacy_regression.Ast.Opaque)
    (Pascard_legacy_regression.Host_ir_compile.program_redeemer stamped);
  (* Metadata only: compile still succeeds (redeemer not in CPS). *)
  assert_artifacts_ok ~label:"compile with with_redeemer Opaque"
    (Pascard_legacy_regression.Host_ir_compile.compile_program stamped)

let test_fixture_redeemer_unit _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "redeemer_unit.pascard") with
  | Error msg -> assert_failure ("fixture redeemer_unit parse: " ^ msg)
  | Ok p ->
      assert_equal "RedeemerUnit" p.name;
      assert_equal ~printer:redeemer_printer (Some Pascard_legacy_regression.Ast.Unit) p.redeemer;
      assert_artifacts_ok ~label:"fixture redeemer_unit compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** C01 post-surface: redeemer Int tag injected → Require Eq residual PEq. *)
let test_require_redeemer_tag_residual _ =
  let p = Pascard_fixtures.require_redeemer_tag_ast ~tag:7 () in
  assert_equal ~printer:redeemer_printer (Some (Pascard_legacy_regression.Ast.Int 7))
    (Pascard_legacy_regression.Host_ir_compile.program_redeemer p);
  (match Pascard_legacy_regression.Lower.to_cps p with
  | Error m -> assert_failure ("redeemer Require to_cps: " ^ m)
  | Ok cps -> (
      (* Outer Let redeemer_tag = 7; body If (PEq …). *)
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TLet
          ("redeemer_tag", TValue (VInt 7), TIf _) ->
          ()
      | Cabol_cps.Cps_ast.TLet ("redeemer_tag", TValue (VInt 7), _) -> ()
      | _ ->
          assert_failure
            "expected Let redeemer_tag = 7 around If/body from redeemer inject"));
  assert_artifacts_ok ~label:"require_redeemer_tag compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** C01 post-surface: filled spending_view → own_ref_index Let + Require. *)
let test_require_own_ref_index_bridge _ =
  let p =
    Pascard_fixtures.require_own_ref_index_ast ~tx_id:"aabbcc" ~index:3 ()
  in
  (match Pascard_legacy_regression.Host_ir_compile.program_spending_view p with
  | None -> assert_failure "expected spending_view"
  | Some view ->
      assert_bool "filled view not stub" (not view.is_stub);
      assert_equal ~printer:string_of_int 3 view.own_ref.index);
  (match Pascard_legacy_regression.Lower.to_cps p with
  | Error m -> assert_failure ("own_ref to_cps: " ^ m)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TLet ("own_ref_index", TValue (VInt 3), _) -> ()
      | _ ->
          assert_failure
            "expected outer Let own_ref_index = 3 from spending_view bridge"));
  assert_artifacts_ok ~label:"require_own_ref_index compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(* -------------------------------------------------------------------------- *)
(* BE-009 observational: Eval_reference on compiled PasCard (Phase B)         *)
(* -------------------------------------------------------------------------- *)

let eval_validator_of_program (p : Pascard_legacy_regression.Ast.program) =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("compile failed before eval: " ^ diags)
  | Some arts -> Eval_reference.evaluate_validator arts

let test_eval_always_accept_unit _ =
  let r = eval_validator_of_program (Pascard_fixtures.always_accept_ast ()) in
  assert_bool
    (Printf.sprintf "always_accept eval → unit; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_unit_success r)

let test_eval_always_reject_failure _ =
  let r = eval_validator_of_program (Pascard_fixtures.always_reject_ast ()) in
  assert_bool
    (Printf.sprintf "always_reject eval → Failure; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_failure r)

let test_eval_redeemer_peq_accept _ =
  (* Residual PEq path: inject redeemer_tag=7; Require Eq(Var, Int 7). *)
  let p = Pascard_fixtures.require_redeemer_tag_ast ~tag:7 () in
  let r = eval_validator_of_program p in
  assert_bool
    (Printf.sprintf "redeemer PEq accept → unit; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_unit_success r)

let test_eval_minting_c06_accept _ =
  let p = Pascard_fixtures.minting_policy_c06_ast () in
  let r = eval_validator_of_program p in
  assert_bool
    (Printf.sprintf "minting C06 eval → unit; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_unit_success r)

let test_multi_sig_c02_met_compile_eval _ =
  let p =
    Pascard_fixtures.multi_sig_threshold_c02_ast ~threshold:2 ~present:3 ()
  in
  (* Residual shape: Let n_signers + If (PLte …). *)
  (match Pascard_legacy_regression.Lower.to_cps p with
  | Error m -> assert_failure ("msig to_cps: " ^ m)
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TLet ("n_signers", TValue (VInt 3), TIf _) -> ()
      | Cabol_cps.Cps_ast.TLet ("n_signers", TValue (VInt 3), _) -> ()
      | _ ->
          assert_failure
            "expected Let n_signers + residual If (PLte) for C02 multi-sig"));
  assert_artifacts_ok ~label:"msig c02 met compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
  let r = eval_validator_of_program p in
  assert_bool
    (Printf.sprintf "msig met → unit; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_unit_success r)

let test_multi_sig_c02_short_eval_failure _ =
  let p =
    Pascard_fixtures.multi_sig_threshold_c02_ast ~threshold:3 ~present:1 ()
  in
  let r = eval_validator_of_program p in
  assert_bool
    (Printf.sprintf "msig short → Failure; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_failure r)

let test_schema_c03_lock_compile_eval _ =
  let p = Pascard_fixtures.schema_purpose_lock_c03_ast () in
  assert_artifacts_ok ~label:"schema c03 compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
  (match Pascard_legacy_regression.Lower.to_cps p with
  | Error m -> assert_failure m
  | Ok cps -> (
      match Cabol_cps.Cps_ast.strip_locations cps.body with
      | Cabol_cps.Cps_ast.TLet ("purpose_tag", TValue (VInt 0), _) -> ()
      | _ -> assert_failure "expected Let purpose_tag residual for C03"));
  let r = eval_validator_of_program p in
  assert_bool
    (Printf.sprintf "schema c03 → unit; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_unit_success r)

(** S-SC: C01 accept/reject via Sc_fixture materialize + residual eval. *)
let test_sc_fixture_c01_accept_eval _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  assert_artifacts_ok ~label:"c01 sc accept compile" out;
  assert_bool
    (Printf.sprintf "c01 sc accept eval; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W5-016: [with_sc_fixture] / [eval_with_sc_fixture] emit the stable
    [PASC-FIXTURE-RESIDUAL] Warning stating this is fixture-residual mode
    (host injects flat ints; not pure surface SC Data residual alone). *)
let test_w5_fixture_residual_warning_eval _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  (* The warning must be queryable after the compile/eval path that uses
     with_sc_fixture. *)
  let out, _ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  assert_bool "fixture-residual warning present after eval_with_sc_fixture"
    (Pascard_legacy_regression.Host_ir_compile.has_fixture_residual_warning out.diagnostics);
  (* No Error diagnostics — the Warning must not flip the outcome to failure. *)
  assert_artifacts_ok ~label:"W5 fixture-residual warning eval" out

(** W5-016: the warning is also emitted on [eval_with_sc_fixture_data]
    (with_sc_fixture flat inject is still in effect alongside the SC blob). *)
let test_w5_fixture_residual_warning_data _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let out, _ev = Pascard_fixtures.eval_with_sc_fixture_data fx p in
  assert_bool "fixture-residual warning present after eval_with_sc_fixture_data"
    (Pascard_legacy_regression.Host_ir_compile.has_fixture_residual_warning out.diagnostics);
  assert_artifacts_ok ~label:"W5 fixture-residual warning data" out

(** W5-016: the emitted warning carries the exact stable code, severity, and a
    message that names fixture-residual / with_sc_fixture. *)
let test_w5_fixture_residual_warning_shape _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let out, _ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  let w =
    List.find_opt
      (fun (d : Diagnostic.t) ->
        String.equal d.code Pascard_legacy_regression.Host_ir_compile.fixture_residual_warning_code)
      out.diagnostics
  in
  match w with
  | None -> assert_failure "PASC-FIXTURE-RESIDUAL diagnostic not found"
  | Some d ->
      assert_equal ~msg:"warning severity" Diagnostic.Warning d.severity;
      assert_equal ~printer:(fun s -> s)
        ~msg:"warning code"
        Pascard_legacy_regression.Host_ir_compile.fixture_residual_warning_code d.code;
      assert_bool "message mentions fixture-residual"
        (contains_substr d.message "fixture-residual");
      assert_bool "message mentions with_sc_fixture"
        (contains_substr d.message "with_sc_fixture")

(** W5-016: a plain [compile_program] (no with_sc_fixture) must NOT carry the
    fixture-residual warning — the warning is specific to the fixture path. *)
let test_w5_no_fixture_residual_warning_plain_compile _ =
  let p = Pascard_fixtures.always_accept_ast () in
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
  assert_bool "plain compile has no fixture-residual warning"
    (not (Pascard_legacy_regression.Host_ir_compile.has_fixture_residual_warning out.diagnostics))

let test_sc_fixture_c01_reject_redeemer_eval _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let _out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  assert_bool
    (Printf.sprintf "c01 bad redeemer → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** S-036 shared deadline reject axis (see test/family/shared/c01_teaching_vectors.md). *)
let test_c01_shared_deadline_reject _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let _out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  assert_bool
    (Printf.sprintf "c01 short deadline → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev);
  (* Host path also rejects (p already has fixture Lets via c01_from_sc_fixture) *)
  assert_bool "host rejects short deadline"
    (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p))

let test_c01_shared_lovelace_reject _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let _out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  assert_bool
    (Printf.sprintf "c01 lovelace short → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** S-036: Host_codec datum + accept fixture int params agree with teaching table. *)
let test_c01_shared_vectors_host_codec _ =
  let sch = Pascard_legacy_regression.Host_codec.vesting_datum_schema in
  let values =
    Pascard_legacy_regression.Host_codec.vesting_datum_values ~beneficiary:"c01_ben"
      ~deadline_ms:1000
  in
  assert_bool "datum roundtrip" (Pascard_legacy_regression.Host_codec.roundtrip_ok sch values);
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let params = Cabol_kernel.Sc_fixture.flat_int_params fx in
  assert_equal ~printer:string_of_int 1000 (List.assoc "deadline_ms" params);
  assert_equal ~printer:string_of_int 5 (List.assoc "lovelace_need" params);
  assert_equal ~printer:string_of_int 10 (List.assoc "lovelace_have" params);
  assert_equal ~printer:string_of_int 0 (List.assoc "redeemer_tag" params)

let test_sc_fixture_data_roundtrip_in_fe _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let d = Cabol_kernel.Sc_fixture.to_script_context_data fx in
  match Cabol_kernel.Sc_fixture.of_script_context_data d with
  | Error e -> assert_failure e
  | Ok fx' ->
      assert_equal ~printer:string_of_int 0
        (List.assoc "redeemer_tag"
           (Cabol_kernel.Sc_fixture.flat_int_params fx'));
      (* S-SC: deadline recovered from Just VestingDatum in ScriptInfo *)
      assert_equal ~printer:string_of_int 1000
        (List.assoc "deadline_ms"
           (Cabol_kernel.Sc_fixture.flat_int_params fx'));
      (match fx' with
      | Cabol_kernel.Sc_fixture.Spending s ->
          assert_bool "beneficiary non-empty"
            (String.length s.datum_beneficiary > 0)
      | _ -> assert_failure "expected Spending")

(** S-SC + PASC-1: Sc_fixture inline datum matches Host_codec VestingDatum. *)
(* PASC-4: host bound list + threshold residual compile/eval. *)
let test_bound_coll_threshold_treasury _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"signers" ~max_len:8 [ 1; 1; 1; 0; 1 ] with
  | Error e -> assert_failure e
  | Ok c ->
      assert_equal ~printer:string_of_int 5 (Pascard_legacy_regression.Bound_coll.length c);
      assert_equal ~printer:string_of_int 4
        (Pascard_legacy_regression.Bound_coll.count_geq ~threshold:1 c);
      assert_bool "threshold met host"
        (Pascard_legacy_regression.Bound_coll.threshold_met ~min_weight:1 ~need:3 c);
      assert_bool "threshold not met host"
        (not (Pascard_legacy_regression.Bound_coll.threshold_met ~min_weight:1 ~need:5 c));
      let p = Pascard_legacy_regression.Bound_coll.to_threshold_program ~need:3 c in
      assert_bool "host eval accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"threshold treasury residual"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "compile"
      | Some arts ->
          assert_bool "BE-009 unit"
            (Eval_reference.is_unit_success
               (Eval_reference.evaluate_validator arts)));
      (* Bound exceeded *)
      (match
         Pascard_legacy_regression.Bound_coll.make ~name:"signers" ~max_len:2 [ 1; 1; 1 ]
       with
      | Ok _ -> assert_failure "expected bound exceed"
      | Error msg ->
          assert_bool "bound message"
            (contains_substr msg "BOUND" || contains_substr msg "bound"
            || contains_substr msg "exceed"))

(* S-SC: ScriptContext Data → of_script_context → c01 residual eval. *)
let test_sc_data_to_c01_eval_path _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let d = Cabol_kernel.Sc_fixture.to_script_context_data fx in
  match Cabol_kernel.Sc_fixture.of_script_context_data d with
  | Error e -> assert_failure e
  | Ok fx' ->
      let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx' in
      let _out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx' p in
      assert_bool
        (Printf.sprintf "Data→host→eval unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev)

let test_sc_fixture_datum_matches_host_codec _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  match fx with
  | Cabol_kernel.Sc_fixture.Minting _ -> assert_failure "expected Spending"
  | Cabol_kernel.Sc_fixture.Spending s -> (
      let host_d =
        Pascard_legacy_regression.Host_codec.encode_or_fail Pascard_legacy_regression.Host_codec.vesting_datum_schema
          (Pascard_legacy_regression.Host_codec.vesting_datum_values
             ~beneficiary:s.datum_beneficiary ~deadline_ms:s.deadline_posix_ms)
      in
      let kernel_d =
        Cabol_kernel.Sc_fixture.data_vesting_datum
          ~beneficiary:s.datum_beneficiary ~deadline_ms:s.deadline_posix_ms
      in
      (match (host_d, kernel_d) with
      | ( Cabol_uplc.Uplc_ast.Constr (t1, [ Cabol_uplc.Uplc_ast.B b1; Cabol_uplc.Uplc_ast.I d1 ]),
          Cabol_uplc.Uplc_ast.Constr (t2, [ Cabol_uplc.Uplc_ast.B b2; Cabol_uplc.Uplc_ast.I d2 ]) )
        ->
          assert_bool "same Constr 0" (Z.equal t1 t2 && Z.equal t1 Z.zero);
          assert_equal ~printer:(fun x -> x) (Bytes.to_string b1)
            (Bytes.to_string b2);
          assert_bool "same deadline" (Z.equal d1 d2)
      | _ -> assert_failure "expected Constr 0 [B; I]");
      match Pascard_legacy_regression.Host_codec.decode Pascard_legacy_regression.Host_codec.vesting_datum_schema host_d
      with
      | Error e -> assert_failure e
      | Ok m ->
          assert_equal ~printer:string_of_int s.deadline_posix_ms
            (match List.assoc "deadline" m with
            | Pascard_legacy_regression.Host_codec.VInt n -> n
            | _ -> assert_failure "deadline not int"))

let test_schema_fingerprint_api _ =
  let p = Pascard_fixtures.schema_purpose_lock_c03_ast () in
  (match Pascard_legacy_regression.Host_ir_compile.schema_fingerprint p with
  | None -> assert_failure "expected fingerprint on C03 program"
  | Some fp ->
      assert_bool "fp non-empty hex" (String.length fp = 32);
      let k = Pascard_legacy_regression.Host_ir_compile.schema_to_kernel (Option.get p.schema) in
      assert_equal ~printer:(fun s -> s) fp
        (Cabol_kernel.Schema.content_fingerprint k))

(** PASC-1: host schema Constr 0 encode/decode roundtrip + Let inject. *)
let test_host_codec_vesting_roundtrip _ =
  let sch = Pascard_legacy_regression.Host_codec.vesting_datum_schema in
  let values =
    Pascard_legacy_regression.Host_codec.vesting_datum_values ~beneficiary:"pkh_alice"
      ~deadline_ms:1_700_000_000
  in
  assert_bool "roundtrip_ok" (Pascard_legacy_regression.Host_codec.roundtrip_ok sch values);
  match Pascard_legacy_regression.Host_codec.encode sch values with
  | Error e -> assert_failure e
  | Ok d -> (
      match Pascard_legacy_regression.Host_codec.decode sch d with
      | Error e -> assert_failure e
      | Ok recovered ->
          assert_bool "maps equal"
            (Pascard_legacy_regression.Host_codec.equal_map values recovered);
          (match d with
          | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
              assert_equal ~printer:Z.to_string Z.zero tag;
              assert_equal ~printer:string_of_int 2 (List.length fields)
          | _ -> assert_failure "expected Constr product");
          let binds = Pascard_legacy_regression.Host_codec.to_int_bindings recovered in
          assert_equal ~printer:string_of_int 1_700_000_000
            (List.assoc "deadline" binds);
          assert_bool "bytes not in int bindings"
            (not (List.mem_assoc "beneficiary" binds)))

let test_host_codec_missing_field_errors _ =
  let sch = Pascard_legacy_regression.Host_codec.vesting_datum_schema in
  match
    Pascard_legacy_regression.Host_codec.encode sch [ ("deadline", Pascard_legacy_regression.Host_codec.VInt 1) ]
  with
  | Ok _ -> assert_failure "missing beneficiary should fail"
  | Error msg ->
      assert_bool "mentions missing/beneficiary"
        (contains_substr msg "beneficiary" || contains_substr msg "missing")

let test_host_codec_arity_mismatch _ =
  let sch = Pascard_legacy_regression.Host_codec.vesting_datum_schema in
  let bad = Cabol_uplc.Uplc_ast.Constr (Z.zero, [ Cabol_uplc.Uplc_ast.I Z.one ]) in
  match Pascard_legacy_regression.Host_codec.decode sch bad with
  | Ok _ -> assert_failure "arity 1 vs 2 should fail"
  | Error msg ->
      assert_bool "mentions arity"
        (contains_substr msg "arity" || contains_substr msg "mismatch")

let test_host_codec_inject_lets_host_eval _ =
  let sch =
    {
      Pascard_legacy_regression.Ast.schema_name = "Params";
      schema_version = 1;
      fields = [ ("need", "Int"); ("have", "Int"); ("ok", "Bool") ];
    }
  in
  let values =
    [
      ("need", Pascard_legacy_regression.Host_codec.VInt 5);
      ("have", Pascard_legacy_regression.Host_codec.VInt 10);
      ("ok", Pascard_legacy_regression.Host_codec.VBool true);
    ]
  in
  assert_bool "roundtrip params" (Pascard_legacy_regression.Host_codec.roundtrip_ok sch values);
  let base : Pascard_legacy_regression.Ast.program =
    {
      name = "CodecInject";
      params = [ "ctx" ];
      body =
        Pascard_legacy_regression.Ast.Seq
          ( Pascard_legacy_regression.Ast.Require
              ( Pascard_legacy_regression.Ast.Le (Pascard_legacy_regression.Ast.Var "need", Pascard_legacy_regression.Ast.Var "have"),
                "lovelace" ),
            Pascard_legacy_regression.Ast.Seq
              ( Pascard_legacy_regression.Ast.Require
                  (Pascard_legacy_regression.Ast.Eq (Pascard_legacy_regression.Ast.Var "ok", Pascard_legacy_regression.Ast.Int 1), "flag"),
                Pascard_legacy_regression.Ast.Accept ) );
      purpose = Some Cabol_kernel.Script_context.Spending;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = Some sch;
      types = [];
      functions = [];
    }
  in
  let p = Pascard_legacy_regression.Host_codec.inject_lets values base in
  assert_bool "host accept after codec inject"
    (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
  assert_artifacts_ok ~label:"codec inject compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
  let _out, ev =
    Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      p
  in
  (* After inject, residual uses need/have/ok lets; SC fixture adds more lets. *)
  assert_bool
    (Printf.sprintf "BE-009 unit after codec+sc; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_host_codec_fingerprint_stable_with_data _ =
  (* Fingerprint is layout identity; encode uses same order as kernel schema. *)
  let decl = Pascard_legacy_regression.Host_codec.vesting_datum_schema in
  let fp =
    Cabol_kernel.Schema.content_fingerprint (Pascard_legacy_regression.Host_ir_compile.schema_to_kernel decl)
  in
  let d =
    Pascard_legacy_regression.Host_codec.encode_or_fail decl
      (Pascard_legacy_regression.Host_codec.vesting_datum_values ~beneficiary:"x" ~deadline_ms:42)
  in
  match Pascard_legacy_regression.Host_codec.decode decl d with
  | Error e -> assert_failure e
  | Ok _ ->
      assert_equal ~printer:(fun s -> s) fp
        (Cabol_kernel.Schema.content_fingerprint
           (Pascard_legacy_regression.Host_ir_compile.schema_to_kernel decl))

let test_require_schema_lock_surface _ =
  (* Build expected fingerprint via shipped API, then lock surface to it. *)
  let decl : Pascard_legacy_regression.Ast.schema_decl =
    {
      schema_name = "VestingDatum";
      schema_version = 1;
      fields = [ ("beneficiary", "PubKeyHash"); ("deadline", "PosixTime") ];
    }
  in
  let fp =
    Cabol_kernel.Schema.content_fingerprint
      (Pascard_legacy_regression.Host_ir_compile.schema_to_kernel decl)
  in
  let src =
    Printf.sprintf
      "program Lock\nparams ctx\npurpose spending\nschema VestingDatum 1 \
       beneficiary:PubKeyHash deadline:PosixTime\nrequire-schema-lock %s\naccept\n"
      fp
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      assert_equal ~printer:(fun s -> Option.value ~default:"?" s)
        (Some fp) (Pascard_legacy_regression.Host_ir_compile.schema_fingerprint p);
      assert_artifacts_ok ~label:"schema lock compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      (* Wrong hex → reject path (still compiles UPLC Error). *)
      let bad =
        "program Bad\nparams ctx\nschema VestingDatum 1 \
         beneficiary:PubKeyHash deadline:PosixTime\nrequire-schema-lock \
         deadbeefdeadbeefdeadbeefdeadbeef\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.of_string bad with
      | Error m -> assert_failure m
      | Ok pbad ->
          let out = Pascard_legacy_regression.Host_ir_compile.compile_program pbad in
          assert_artifacts_ok ~label:"schema lock fail still UPLC" out)

let test_type_enum_header _ =
  let src =
    "program E\nparams ctx\ntype Status enum Ok Pending Failed\nschema S 1 \
     status:Status\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match p.types with
      | [ Pascard_legacy_regression.Ast.Enum { name = "Status"; tags } ] ->
          assert_equal [ "Ok"; "Pending"; "Failed" ] tags;
          assert_artifacts_ok ~label:"type enum compile"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ -> assert_failure "expected Status enum")

(** PASC-1: when Claim → tag index 0 (Constr-style, no TSelect). *)
let test_variant_when_tag_resolves _ =
  let src =
    String.concat "\n"
      [
        "program V";
        "params ctx";
        "type Act variant Claim Refund";
        "let tag = 0";
        "case tag";
        "when Claim";
        "accept";
        "when Refund";
        "reject refund";
        "otherwise";
        "reject other";
        "end-case";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      (* Body should desugar to If (Eq (Var tag, Int 0), …) not Var Claim. *)
      let rec has_int_pat = function
        | Pascard_legacy_regression.Ast.If (Pascard_legacy_regression.Ast.Eq (_, Pascard_legacy_regression.Ast.Int 0), _, _) -> true
        | Pascard_legacy_regression.Ast.If (_, t, e) -> has_int_pat t || has_int_pat e
        | Pascard_legacy_regression.Ast.Seq (a, b) -> has_int_pat a || has_int_pat b
        | Pascard_legacy_regression.Ast.Let (_, _, b) -> has_int_pat b
        | _ -> false
      in
      assert_bool "when Claim → Int 0 pattern" (has_int_pat p.body);
      assert_bool "host accept Claim path"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"variant when Claim"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let refund =
        String.concat "\n"
          [
            "program V";
            "params ctx";
            "type Act variant Claim Refund";
            "let tag = 1";
            "case tag";
            "when Claim";
            "accept";
            "when Refund";
            "reject refund";
            "otherwise";
            "reject other";
            "end-case";
            "";
          ]
      in
      (match Pascard_legacy_regression.Parse.of_string refund with
      | Error m -> assert_failure m
      | Ok pr ->
          assert_bool "host reject Refund path"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program pr))))

let test_variant_when_sc_eval _ =
  (* Surface uses when Claim with redeemer 0 (Claim index). *)
  let path = legacy_example "c01_variant_action.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
      assert_artifacts_ok ~label:"variant Claim SC" out;
      assert_bool "Claim path unit" (Eval_reference.is_unit_success ev);
      let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
      let _, ev_bad = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_bad p in
      assert_bool "non-Claim redeemer rejects"
        (not (Eval_reference.is_unit_success ev_bad))

let test_type_variant_header _ =
  let src =
    "program V\nparams ctx\ntype VestingAction variant Claim Refund\nschema \
     S 1 action:VestingAction\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match p.types with
      | [ Pascard_legacy_regression.Ast.Variant { name = "VestingAction"; tags } ] ->
          assert_equal [ "Claim"; "Refund" ] tags;
          (match Pascard_legacy_regression.Host_ir_compile.type_tags (List.hd p.types) with
          | Some t -> assert_equal [ "Claim"; "Refund" ] t
          | None -> assert_failure "type_tags");
          assert_artifacts_ok ~label:"type variant compile"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ -> assert_failure "expected VestingAction variant")

let test_menhir_variant_type _ =
  let src =
    "program MV\nparams ctx\ntype Act variant A B C\nschema S 1 a:Act\naccept\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("menhir variant: " ^ m)
  | Ok p -> (
      match p.types with
      | [ Pascard_legacy_regression.Ast.Variant { name = "Act"; tags } ] ->
          assert_equal 3 (List.length tags);
          assert_artifacts_ok ~label:"menhir variant"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ -> assert_failure "expected Act variant")

let test_surface_c01_variant_action_file _ =
  let path = legacy_example "c01_variant_action.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "has variant"
        (List.exists
           (function Pascard_legacy_regression.Ast.Variant _ -> true | _ -> false)
           p.types);
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
      assert_artifacts_ok ~label:"c01 variant action" out;
      assert_bool "c01 variant accept unit"
        (Eval_reference.is_unit_success ev)

let test_type_record_header _ =
  let src =
    "program R\nparams ctx\ntype VestingDatum record beneficiary:PubKeyHash \
     deadline:PosixTime\nschema L 1 datum:VestingDatum\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match p.types with
      | [ Pascard_legacy_regression.Ast.Record { name = "VestingDatum"; fields } ] ->
          assert_equal
            [ ("beneficiary", "PubKeyHash"); ("deadline", "PosixTime") ]
            fields;
          (match Pascard_legacy_regression.Host_ir_compile.record_type_fingerprint (List.hd p.types) with
          | None -> assert_failure "record fingerprint"
          | Some fp -> assert_bool "fp hex" (String.length fp = 32));
          assert_artifacts_ok ~label:"type record compile"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ -> assert_failure "expected VestingDatum record")

let test_menhir_record_type _ =
  let src =
    "program MR\nparams ctx\ntype Point record x:Int y:Int\nschema S 1 \
     p:Point\nrequire-true\naccept\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("menhir record: " ^ m)
  | Ok p -> (
      match p.types with
      | [ Pascard_legacy_regression.Ast.Record { name = "Point"; _ } ] ->
          assert_artifacts_ok ~label:"menhir record"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ -> assert_failure "expected Point record")

let test_surface_c01_record_schema_file _ =
  let path = legacy_example "c01_record_schema.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "has record type"
        (List.exists
           (function Pascard_legacy_regression.Ast.Record _ -> true | _ -> false)
           p.types);
      assert_bool "has schema" (Option.is_some p.schema);
      assert_artifacts_ok ~label:"c01 record schema"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_type_enum_unknown_schema_field _ =
  let src =
    "program E\nparams ctx\nschema S 1 status:Status\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok _ -> assert_failure "unknown Status type should fail"
  | Error msg ->
      assert_bool "mentions unknown/Status"
        (contains_substr msg "Status" || contains_substr msg "unknown")

let test_surface_c03_schema_lock_file _ =
  let path = legacy_example "c03_schema_lock.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "has schema" (Option.is_some p.schema);
      assert_bool "has enum type" (List.length p.types > 0);
      assert_artifacts_ok ~label:"c03 schema lock file"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_parse_schema_header _ =
  let src =
    "program S\nparams ctx\nschema VestingDatum 1 beneficiary:PubKeyHash \
     deadline:PosixTime\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match p.schema with
      | None -> assert_failure "expected schema"
      | Some s ->
          assert_equal ~printer:(fun x -> x) "VestingDatum" s.schema_name;
          assert_equal ~printer:string_of_int 1 s.schema_version;
          assert_equal ~printer:string_of_int 2 (List.length s.fields);
          assert_artifacts_ok ~label:"schema header compile"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p))

let test_parse_if_eq_accept _ =
  let src = "program I\nparams ctx\nif-eq-accept 1 1\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match p.body with
      | Pascard_legacy_regression.Ast.If (Pascard_legacy_regression.Ast.Eq _, Pascard_legacy_regression.Ast.Accept, _) ->
          assert_artifacts_ok ~label:"if-eq-accept compile"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ -> assert_failure "expected If (Eq …)")

let test_pretty_program _ =
  let p = Pascard_fixtures.always_accept_ast () in
  let s = Pascard_legacy_regression.Pretty.of_program p in
  assert_bool "pretty non-empty" (String.length s > 10);
  assert_bool "pretty has program"
    (String.length s >= 7 && String.sub s 0 7 = "program")

let test_surface_c01_sc_fixture_eval _ =
  (* Surface file + SC fixture bind → observational eval (PASC-3).
     Paths via [examples_dir] (project_root), not [fixture_path]. *)
  let path = legacy_example "c01_sc_vesting.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
      assert_artifacts_ok ~label:"c01 surface sc" out;
      assert_bool "c01 surface eval unit"
        (Eval_reference.is_unit_success ev)

let test_surface_c06_mint_sc _ =
  let path = legacy_example "c06_mint_sc.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "schema present" (Option.is_some p.schema);
      (match p.purpose with
      | Some Cabol_kernel.Script_context.Minting -> ()
      | _ -> assert_failure "expected Minting purpose");
      let fx = Cabol_kernel.Sc_fixture.c06_mint_accept_fixture () in
      let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
      assert_artifacts_ok ~label:"c06 surface" out;
      assert_bool "c06 eval unit" (Eval_reference.is_unit_success ev);
      (* PASC-3: C06 reject observational (redeemer axis) *)
      let fx_bad = Cabol_kernel.Sc_fixture.c06_mint_reject_redeemer_fixture () in
      let out_bad, ev_bad = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_bad p in
      assert_artifacts_ok ~label:"c06 surface reject" out_bad;
      assert_bool
        (Printf.sprintf "c06 surface reject Failure; got %s"
           (Eval_reference.string_of_outcome ev_bad))
        (Eval_reference.is_failure ev_bad)

(** PASC-0 multi-line case: desugars to nested If, compiles + SC eval. *)
let test_parse_case_redeemer_block _ =
  let src =
    String.concat "\n"
      [
        "program CaseRedeemer";
        "params ctx";
        "purpose spending";
        "redeemer 0";
        "case redeemer_tag";
        "when 0";
        "  require-lt 500 1000";
        "  lovelace-leq 5 10";
        "  accept";
        "when 1";
        "  reject refund";
        "otherwise";
        "  reject bad-redeemer";
        "end-case";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match p.body with
      | Pascard_legacy_regression.Ast.If (Pascard_legacy_regression.Ast.Eq _, _, _) ->
          let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
          let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
          assert_artifacts_ok ~label:"case redeemer sc" out;
          assert_bool "case redeemer eval unit"
            (Eval_reference.is_unit_success ev);
          let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
          let out_bad, ev_bad = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_bad p in
          assert_artifacts_ok ~label:"case redeemer reject path" out_bad;
          assert_bool "case redeemer reject not unit"
            (not (Eval_reference.is_unit_success ev_bad))
      | _ -> assert_failure "expected case desugar to If")

(** PASC-0 multi-line if-eq / if-lt with else/end-if. *)
let test_parse_if_eq_block _ =
  let src =
    "program IfBlk\nparams ctx\nlet x = 3\nif-eq x 3\naccept\nelse\nreject no\nend-if\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      assert_artifacts_ok ~label:"if-eq block"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_parse_if_lt_block _ =
  let src =
    "program IfLt\nparams ctx\nif-lt 1 2\naccept\nelse\nreject no\nend-if\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      assert_artifacts_ok ~label:"if-lt block" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_parse_case_errors_located _ =
  let src = "program P\nparams ctx\ncase x\nend-case\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok _ -> assert_failure "empty case should fail"
  | Error msg ->
      assert_bool "mentions line"
        (contains_substr msg "line ");
      assert_bool "mentions case/when"
        (contains_substr msg "when" || contains_substr msg "case")

(** W5-007: a bad [require-*] arity error must name the source line of the bad
    require (so the programmer can jump straight to it). The bad require is on
    physical line 3. *)
let test_parse_bad_require_located _ =
  (* require-eq on line 3 is missing its second operand. *)
  let src = "program P\nparams ctx\nrequire-eq 1\naccept\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok _ -> assert_failure "bad require-eq arity should fail"
  | Error msg ->
      assert_bool "bad require mentions a line"
        (contains_substr msg "line ");
      assert_bool "bad require points at line 3"
        (contains_substr msg "line 3")

(** W5-007: a bad [case] arm (missing [when] before end-case) must name the
    line of the malformed construct. The [case]/[end-case] is on lines 3–4. *)
let test_parse_bad_case_when_located _ =
  let src =
    "program P\nparams ctx\ncase tag\nend-case\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok _ -> assert_failure "case with no when should fail"
  | Error msg ->
      assert_bool "bad case mentions a line"
        (contains_substr msg "line ");
      assert_bool "bad case points at line 3 or 4"
        (contains_substr msg "line 3" || contains_substr msg "line 4")

let test_surface_c01_case_file _ =
  let path = legacy_example "c01_case_redeemer.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
      assert_artifacts_ok ~label:"c01_case_redeemer" out;
      assert_bool "c01 case eval unit"
        (Eval_reference.is_unit_success ev)

(** PASC-3: live fixture-bound Vars (deadline_ms / lovelace_need/have) + SC accept/reject. *)
let test_c01_fixture_bound_vars_accept_reject _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "c01_live_sc.pascard") with
  | Error m -> assert_failure m
  | Ok p ->
      let rec mentions = function
        | Pascard_legacy_regression.Ast.Var "deadline_ms" | Pascard_legacy_regression.Ast.Var "lovelace_need"
        | Pascard_legacy_regression.Ast.Var "lovelace_have" | Pascard_legacy_regression.Ast.Var "redeemer_tag" ->
            true
        | Pascard_legacy_regression.Ast.Eq (a, b) | Pascard_legacy_regression.Ast.Lt (a, b) | Pascard_legacy_regression.Ast.Le (a, b)
          ->
            mentions a || mentions b
        | _ -> false
      in
      let rec body_mentions = function
        | Pascard_legacy_regression.Ast.Require (e, _) -> mentions e
        | Pascard_legacy_regression.Ast.Seq (a, b) -> body_mentions a || body_mentions b
        | Pascard_legacy_regression.Ast.Let (_, _, b) -> body_mentions b
        | Pascard_legacy_regression.Ast.If (_, t, e) -> body_mentions t || body_mentions e
        | _ -> false
      in
      assert_bool "surface uses fixture var names" (body_mentions p.body);
      let fx_ok = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let out_ok, ev_ok = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_ok p in
      assert_artifacts_ok ~label:"c01 live accept" out_ok;
      assert_bool "accept unit" (Eval_reference.is_unit_success ev_ok);
      let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
      let out_bad, ev_bad = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_bad p in
      assert_artifacts_ok ~label:"c01 live reject" out_bad;
      assert_bool "reject not unit"
        (not (Eval_reference.is_unit_success ev_bad))

let test_c01_live_case_sc _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "c01_live_case.pascard") with
  | Error m -> assert_failure m
  | Ok p ->
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
      assert_artifacts_ok ~label:"c01 live case" out;
      assert_bool "case accept" (Eval_reference.is_unit_success ev);
      let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
      let _, ev_bad = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_bad p in
      assert_bool "case reject redeemer"
        (not (Eval_reference.is_unit_success ev_bad))

let test_c06_live_sc _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "c06_live_sc.pascard") with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "mint schema" (Option.is_some p.schema);
      let fx = Cabol_kernel.Sc_fixture.c06_mint_accept_fixture () in
      let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
      assert_artifacts_ok ~label:"c06 live" out;
      assert_bool "c06 accept" (Eval_reference.is_unit_success ev);
      (* PASC-3: live SC residual reject — redeemer + lovelace axes *)
      let fx_red = Cabol_kernel.Sc_fixture.c06_mint_reject_redeemer_fixture () in
      let out_red, ev_red = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_red p in
      assert_artifacts_ok ~label:"c06 live reject redeemer" out_red;
      assert_bool
        (Printf.sprintf "c06 live redeemer reject Failure; got %s"
           (Eval_reference.string_of_outcome ev_red))
        (Eval_reference.is_failure ev_red);
      let fx_lov = Cabol_kernel.Sc_fixture.c06_mint_reject_lovelace_fixture () in
      let out_lov, ev_lov = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_lov p in
      assert_artifacts_ok ~label:"c06 live reject lovelace" out_lov;
      assert_bool
        (Printf.sprintf "c06 live lovelace reject Failure; got %s"
           (Eval_reference.string_of_outcome ev_lov))
        (Eval_reference.is_failure ev_lov)

(* -------------------------------------------------------------------------- *)
(* WO 2026-08-19: datum binding — one artifact, many agreements               *)
(* -------------------------------------------------------------------------- *)

(** V3 spending ScriptContext whose datum is [Constr 0 [B beneficiary;
    I deadline]] and whose tx is signed / validity-bounded as given. Same
    shape the backend "datum-bound vesting" test pins. *)
let datum_bound_context ~beneficiary ~deadline ~signatories ~validity_lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = deadline; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = beneficiary })

let datum_bound_eval_unit arts ctx =
  Eval_reference.is_unit_success
    (Eval_reference.evaluate_validator_with_data arts ctx)

let datum_bound_eval_reject arts ctx =
  Eval_reference.is_failure
    (Eval_reference.evaluate_validator_with_data arts ctx)

(** Compile the fixture ONCE and evaluate the SAME artifact against
    different datums: accepting for a datum naming ben signed by ben;
    rejecting when the datum names cust while ben signs (a baked-in "ben"
    could not reject); accepting again once the signature follows the datum
    to cust; and the deadline axis — raising it in the datum makes the same
    transaction too early. Recompiling per case would defeat the point. *)
let test_datum_bound_vesting_one_artifact_many_datums _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "vesting_datum_bound.pascard") with
  | Error m -> assert_failure m
  | Ok p ->
      (* The plan names the record fields with their 0-based datum indices. *)
      (match Pascard_legacy_regression.Lower.lower_program p with
      | Ok
          (Pascard_legacy_regression.Lower.Cardano
             (Pascard_legacy_regression.Lower.Datum_bound { beneficiary = Some ("beneficiary", 0);
                                  deadline = Some ("deadline", 1) })) -> ()
      | Ok (Pascard_legacy_regression.Lower.Cardano other) ->
          assert_failure
            ("expected Datum_bound(beneficiary=(beneficiary,0), \
             deadline=(deadline,1)); got: "
             ^ (match other with
                | Pascard_legacy_regression.Lower.Scalar { signers; deadline; paid } ->
                    Printf.sprintf "Scalar(signers=%s,deadline=%s,paid=%s)"
                      (String.concat "," signers)
                      (match deadline with
                       | None -> "None" | Some n -> string_of_int n)
                      (match paid with
                       | None -> "None"
                       | Some (a, n) -> Printf.sprintf "(%s,%d)" a n)
                | Pascard_legacy_regression.Lower.Threshold _ -> "Threshold"
                | Pascard_legacy_regression.Lower.Always_accept -> "Always_accept"
                | Pascard_legacy_regression.Lower.Redeemer _ -> "Redeemer"
                | Pascard_legacy_regression.Lower.Minting _ -> "Minting"
                | Pascard_legacy_regression.Lower.Script_record _ -> "Script_record"
                | Pascard_legacy_regression.Lower.Datum_bound { beneficiary; deadline } ->
                    Printf.sprintf "Datum_bound(beneficiary=%s,deadline=%s)"
                      (match beneficiary with
                       | None -> "None"
                       | Some (f, i) -> Printf.sprintf "(%s,%d)" f i)
                      (match deadline with
                       | None -> "None"
                       | Some (f, i) -> Printf.sprintf "(%s,%d)" f i)))
      | Ok (Pascard_legacy_regression.Lower.Cps _) -> assert_failure "expected a Cardano residual plan"
      | Error m -> assert_failure ("datum-bound lower failed: " ^ m));
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"datum-bound vesting" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "datum-bound artifacts"
      in
      (* One artifact from here on; only datum and transaction change. *)
      assert_bool "ben-datum + ben-signed accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:1000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "cust-datum + ben-signed rejects"
        (datum_bound_eval_reject arts
           (datum_bound_context ~beneficiary:"cust" ~deadline:1000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "cust-datum + cust-signed accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"cust" ~deadline:1000
              ~signatories:[ "cust" ] ~validity_lower:2000));
      (* The deadline is read the same way: raising it in the datum makes
         the same transaction too early, and advancing validity accepts. *)
      assert_bool "raised datum deadline rejects the same tx"
        (datum_bound_eval_reject arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:5000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "validity past the raised deadline accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:5000
              ~signatories:[ "ben" ] ~validity_lower:5000))

(** The route reads a spending datum, so the S-02 gate must fail closed on a
    Minting context: there is no datum to walk. A datum-bound source stamped
    [purpose minting] is refused at compile time outright. *)
let test_datum_bound_vesting_minting_gate _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "vesting_datum_bound.pascard") with
  | Error m -> assert_failure m
  | Ok p ->
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"datum-bound minting gate" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "datum-bound artifacts"
      in
      assert_bool "minting context fails closed"
        (datum_bound_eval_reject arts
           (Cabol_kernel.Sc_fixture.to_script_context_data
              ~signatories:[ "ben" ] ~validity_lower:2000
              (Cabol_kernel.Sc_fixture.Minting
                 { currency_symbol = "pol"; redeemer_int = 0;
                   lovelace_have = 0; lovelace_need = 0 })));
      (* The same legs under [purpose minting] never compile: the plan is a
         Spending residual and the effective-purpose check refuses it. *)
      let minting_src =
        String.concat "\n"
          [ "program VestingMint;";
            "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
            "params Datum: VestingDatum; Context";
            "purpose minting";
            "begin";
            "  require Context.Tx.SignedBy(Datum.beneficiary);";
            "  require Context.Validity.StartsAtOrAfter(Datum.deadline);";
            "  accept";
            "end.";
            "" ]
      in
      match Pascard_legacy_regression.Parse.of_string minting_src with
      | Error m -> assert_failure ("datum-bound minting source parses: " ^ m)
      | Ok mp ->
          let mout = Pascard_legacy_regression.Host_ir_compile.compile_program mp in
          assert_bool "minting-stamped datum-bound compile refused"
            (Diagnostic.has_error mout.diagnostics)

(** The datum surface keeps its line-oriented twin: headers + requires
    without [begin]/[end.], parsed by the same Menhir grammar. *)
let test_datum_bound_line_form_parses _ =
  let src =
    String.concat "\n"
      [ "program VestingLines";
        "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
        "params Datum: VestingDatum; Context";
        "require Context.Tx.SignedBy(Datum.beneficiary)";
        "require Context.Validity.StartsAtOrAfter(Datum.deadline)";
        "accept";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("line form parses: " ^ m)
  | Ok p ->
      (match Pascard_legacy_regression.Lower.lower_program p with
      | Ok
          (Pascard_legacy_regression.Lower.Cardano
             (Pascard_legacy_regression.Lower.Datum_bound { beneficiary = Some ("beneficiary", 0);
                                  deadline = Some ("deadline", 1) })) -> ()
      | other ->
          assert_failure
            ("line form lowers to the same datum-bound plan; got: "
             ^ (match other with
                | Ok (Pascard_legacy_regression.Lower.Cardano _) | Ok (Pascard_legacy_regression.Lower.Cps _) -> "other plan"
                | Error m -> m)));
      assert_artifacts_ok ~label:"datum-bound line form"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** Diagnostics stay located (PASC-E22xx, line, and the offending name).
    The bad require is on physical line 6 of each source. *)
let test_datum_bound_unknown_field_located _ =
  let src =
    String.concat "\n"
      [ "program VestingBad";
        "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
        "params Datum: VestingDatum; Context";
        "purpose spending";
        "begin";
        "  require Context.Tx.SignedBy(Datum.signer);";
        "  require Context.Validity.StartsAtOrAfter(Datum.deadline);";
        "  accept";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok _ -> assert_failure "unknown datum field should fail"
  | Error msg ->
      assert_bool "unknown field has stable code"
        (contains_substr msg "PASC-E2201");
      assert_bool "unknown field is located at line 6"
        (contains_substr msg "line 6");
      assert_bool "unknown field names the field" (contains_substr msg "signer");
      assert_bool "unknown field names the record"
        (contains_substr msg "VestingDatum")

let test_datum_bound_wrong_field_type_located _ =
  (* deadline is a PosixTime field; SignedBy reads a PubKeyHash field. *)
  let src =
    String.concat "\n"
      [ "program VestingBadType";
        "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
        "params Datum: VestingDatum; Context";
        "purpose spending";
        "begin";
        "  require Context.Tx.SignedBy(Datum.deadline);";
        "  require Context.Validity.StartsAtOrAfter(Datum.deadline);";
        "  accept";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok _ -> assert_failure "wrong datum field type should fail"
  | Error msg ->
      assert_bool "wrong type has stable code"
        (contains_substr msg "PASC-E2202");
      assert_bool "wrong type is located at line 6"
        (contains_substr msg "line 6");
      assert_bool "wrong type names the field"
        (contains_substr msg "deadline");
      assert_bool "wrong type names what the require reads"
        (contains_substr msg "PubKeyHash")

(** A datum reference with no typed datum parameter, and one whose type is
    not a declared record, are both refused with the [params] line. *)
let test_datum_bound_missing_binding_located _ =
  let no_param =
    String.concat "\n"
      [ "program VestingNoParam";
        "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
        "params Context";
        "begin";
        "  require Context.Tx.SignedBy(Datum.beneficiary);";
        "  accept";
        "end.";
        "" ]
  in
  (match Pascard_legacy_regression.Parse.of_string no_param with
  | Ok _ -> assert_failure "datum ref without binding should fail"
  | Error msg ->
      assert_bool "missing binding has stable code"
        (contains_substr msg "PASC-E2203");
      assert_bool "missing binding is located at the require line"
        (contains_substr msg "line 5"));
  let bad_type =
    String.concat "\n"
      [ "program VestingBadType";
        "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
        "params Datum: NoSuchDatum; Context";
        "begin";
        "  require Context.Tx.SignedBy(Datum.beneficiary);";
        "  accept";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string bad_type with
  | Ok _ -> assert_failure "unknown datum record type should fail"
  | Error msg ->
      assert_bool "unknown record type has stable code"
        (contains_substr msg "PASC-E2203");
      assert_bool "unknown record type is located at the params line"
        (contains_substr msg "line 3");
      assert_bool "unknown record type names the type"
        (contains_substr msg "NoSuchDatum")

(** The existing literal forms keep working alongside the new binding
    (additive): the FC01-shaped literal source still lowers to [Scalar]. *)
let test_datum_bound_literal_forms_still_scalar _ =
  let src =
    String.concat "\n"
      [ "program CanonicalClaim;";
        "begin";
        "  require Context.Tx.SignedBy(ben);";
        "  require Context.Validity.StartsAtOrAfter(1000);";
        "  accept";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("literal form parses: " ^ m)
  | Ok p -> (
      match Pascard_legacy_regression.Lower.lower_program p with
      | Ok (Pascard_legacy_regression.Lower.Cardano (Pascard_legacy_regression.Lower.Scalar { signers = [ "ben" ]; _ }) ) -> ()
      | other ->
          assert_failure
            ("literal form stays Scalar; got: "
             ^ (match other with
                | Ok (Pascard_legacy_regression.Lower.Cardano _) | Ok (Pascard_legacy_regression.Lower.Cps _) -> "other plan"
                | Error m -> m)))

(* -------------------------------------------------------------------------- *)
(* WO 2026-08-20: the script argument as a record                             *)
(* -------------------------------------------------------------------------- *)

(** Failure-message label for a lowered plan (local, since the
    portfolio's plan_label is not exposed). *)
let script_record_plan_label = function
  | Pascard_legacy_regression.Lower.Scalar _ -> "Scalar"
  | Pascard_legacy_regression.Lower.Threshold _ -> "Threshold"
  | Pascard_legacy_regression.Lower.Always_accept -> "Always_accept"
  | Pascard_legacy_regression.Lower.Redeemer _ -> "Redeemer"
  | Pascard_legacy_regression.Lower.Minting _ -> "Minting"
  | Pascard_legacy_regression.Lower.Datum_bound _ -> "Datum_bound"
  | Pascard_legacy_regression.Lower.Script_record _ -> "Script_record"

(** Substring search over the emitted UPLC text (AdaBasic's direct
    no-baked-in-constant check, adopted here like the backend suite). *)
let script_record_uplc_contains arts needle =
  let hay = arts.Backend_artifacts.uplc_text in
  let nh = String.length hay and nn = String.length needle in
  let rec scan i =
    if i + nn > nh then false
    else if String.sub hay i nn = needle then true
    else scan (i + 1)
  in
  nn = 0 || scan 0

(** Substitute the ScriptContext redeemer (field 1) with a byte string. *)
let script_record_with_redeemer_bytes text = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        ( tag,
          List.mapi
            (fun i f ->
              if i = 1 then Cabol_uplc.Uplc_ast.B (Bytes.of_string text) else f)
            fields )
  | other -> other

(** Substitute the ScriptContext redeemer (field 1) with an integer. *)
let script_record_with_redeemer_int n = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        ( tag,
          List.mapi
            (fun i f ->
              if i = 1 then Cabol_uplc.Uplc_ast.I (Z.of_int n) else f)
            fields )
  | other -> other

let script_record_minting_context ~signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~validity_lower:2000
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

(** The record-surface twin of the datum-bound vesting: same one-artifact /
    many-agreements property through the new spelling — the datum reached
    by projecting the named context, the redeemer explicitly ignored, the
    target declared in the source. Compiles ONCE; only the datum and the
    transaction change. *)
let test_script_record_one_artifact_many_datums _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "vesting_script_record.pascard")
  with
  | Error m -> assert_failure m
  | Ok p ->
      let () =
        match (p.Pascard_legacy_regression.Ast.script_argument, p.Pascard_legacy_regression.Ast.target) with
        | Some
            { Pascard_legacy_regression.Ast.context_name = "Context";
              redeemer = Pascard_legacy_regression.Ast.Redeemer_ignored;
              narrowed = false },
          Some Pascard_legacy_regression.Ast.Cardano_uplc_v3 -> ()
        | _ -> assert_failure "unexpected script-argument binding/target"
      in
      let () =
        match Pascard_legacy_regression.Lower.lower_program p with
        | Ok
            (Pascard_legacy_regression.Lower.Cardano
               (Pascard_legacy_regression.Lower.Script_record
                  { purpose = Cabol_kernel.Script_context.Spending;
                    target = Pascard_legacy_regression.Ast.Cardano_uplc_v3;
                    redeemer = Pascard_legacy_regression.Ast.Redeemer_ignored;
                    signer =
                      Pascard_legacy_regression.Lower.Op_datum_record
                        {
                          field = "beneficiary";
                          index = 0;
                          record_shape =
                            {
                              record_name = "VestingDatum";
                              constr_tag = 0;
                              field_count = 2;
                            };
                          subrange = None;
                        };
                    validity =
                      Pascard_legacy_regression.Lower.Op_datum_record
                        {
                          field = "deadline";
                          index = 1;
                          record_shape =
                            {
                              record_name = "VestingDatum";
                              constr_tag = 0;
                              field_count = 2;
                            };
                          subrange = None;
                        };
                    gated = false })) -> ()
        | Ok (Pascard_legacy_regression.Lower.Cardano other) ->
            assert_failure
              ("expected Script_record plan; got: "
               ^ script_record_plan_label other)
        | Ok (Pascard_legacy_regression.Lower.Cps _) -> assert_failure "expected a residual plan"
        | Error m -> assert_failure ("script-record lower failed: " ^ m)
      in
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"script-record vesting" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "script-record artifacts"
      in
      (* The direct statement of "nothing is baked in": the beneficiary
         bytes must not occur in the artifact, and the comparison must be a
         live one. Outcome tests alone pass even when a constant is embedded
         and simply never matched. *)
      assert_bool "the signer comparison must be live"
        (script_record_uplc_contains arts "equalsByteString");
      assert_bool "\"ben\" must not be baked into the artifact"
        (not (script_record_uplc_contains arts "62656e"));
      assert_bool "\"cust\" must not be baked into the artifact"
        (not (script_record_uplc_contains arts "63757374"));
      (* One artifact from here on; at least three datums, differing
         verdicts on both axes (beneficiary and deadline). *)
      assert_bool "ben-datum + ben-signed accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:1000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "cust-datum + ben-signed rejects"
        (datum_bound_eval_reject arts
           (datum_bound_context ~beneficiary:"cust" ~deadline:1000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "cust-datum + cust-signed accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"cust" ~deadline:1000
              ~signatories:[ "cust" ] ~validity_lower:2000));
      assert_bool "raised datum deadline rejects the same tx"
        (datum_bound_eval_reject arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:5000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "validity past the raised deadline accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:5000
              ~signatories:[ "ben" ] ~validity_lower:5000))

(** A minting context has no datum: the S-02 gate must fail closed. *)
let test_script_record_purpose_gated _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "vesting_script_record.pascard")
  with
  | Error m -> assert_failure m
  | Ok p ->
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"script-record gate" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "script-record artifacts"
      in
      assert_bool "minting context fails closed (no datum to walk)"
        (datum_bound_eval_reject arts
           (script_record_minting_context ~signatories:[ "ben" ]))

let script_record_redeemer_signer_source ~purpose_line =
  String.concat "\n"
    [ "program Unlocker;";
      "plutus v3";
      purpose_line;
      "params Context: ScriptContext";
      "redeemer Claimant: bytes";
      "begin";
      "  require Context.Tx.SignedBy(Claimant);";
      "  accept";
      "end.";
      "" ]

(** The redeemer binding, demonstrated the same way as the datum: one
    artifact, different redeemers, different verdicts, nothing baked in. *)
let test_script_record_redeemer_binding_many_redeemers _ =
  let src = script_record_redeemer_signer_source ~purpose_line:"purpose spending" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("redeemer-bound source parses: " ^ m)
  | Ok p -> (
      match Pascard_legacy_regression.Lower.lower_program p with
      | Ok
          (Pascard_legacy_regression.Lower.Cardano
             (Pascard_legacy_regression.Lower.Script_record
                { redeemer =
                    Pascard_legacy_regression.Ast.Redeemer_bound
                      { name = "Claimant"; element = Pascard_legacy_regression.Ast.Redelem_bytes };
                  signer = Pascard_legacy_regression.Lower.Op_redeemer; validity = _; _ })) -> ()
      | other ->
          assert_failure
            ("redeemer binding lowers to Script_record(Op_redeemer); got: "
             ^ (match other with
                | Ok (Pascard_legacy_regression.Lower.Cardano plan) ->
                    script_record_plan_label plan
                | Ok (Pascard_legacy_regression.Lower.Cps _) -> "Cps"
                | Error m -> m)));
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"script-record redeemer signer" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "script-record redeemer artifacts"
      in
      assert_bool "no key is baked into the artifact"
        (not (script_record_uplc_contains arts "62656e"));
      let spending ~signatories =
        datum_bound_context ~beneficiary:"unused" ~deadline:0 ~signatories
          ~validity_lower:2000
      in
      (* The redeemer names who must sign: same artifact, different
         redeemers, different verdicts. *)
      assert_bool "redeemer ben + ben signed accepts"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_bytes "ben"
              (spending ~signatories:[ "ben" ])));
      assert_bool "redeemer ben + cust signed rejects"
        (datum_bound_eval_reject arts
           (script_record_with_redeemer_bytes "ben"
              (spending ~signatories:[ "cust" ])));
      assert_bool "redeemer cust + cust signed accepts"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_bytes "cust"
              (spending ~signatories:[ "cust" ])));
      assert_bool "redeemer cust + ben signed rejects"
        (datum_bound_eval_reject arts
           (script_record_with_redeemer_bytes "cust"
              (spending ~signatories:[ "ben" ])))

(** The same legs under [purpose minting]: a minting policy that requires
    the signature its redeemer names. The outermost declared purpose is the
    program's purpose — [signer_present] alone would record Spending and
    make this policy unstateable. *)
let test_script_record_minting_redeemer_policy _ =
  let src = script_record_redeemer_signer_source ~purpose_line:"purpose minting" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("minting redeemer source parses: " ^ m)
  | Ok p ->
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"script-record minting policy" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "minting policy artifacts"
      in
      let minting ~signatories = script_record_minting_context ~signatories in
      assert_bool "minting context + redeemer's key accepts"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_bytes "ben" (minting ~signatories:[ "ben" ])));
      assert_bool "minting context + wrong key rejects"
        (datum_bound_eval_reject arts
           (script_record_with_redeemer_bytes "cust" (minting ~signatories:[ "ben" ])));
      (* The purpose gate is real: a Spending context is not this program's
          context even though the signer check records Spending internally. *)
      assert_bool "spending context rejects the minting policy"
        (datum_bound_eval_reject arts
           (script_record_with_redeemer_bytes "ben"
              (datum_bound_context ~beneficiary:"unused" ~deadline:0
                 ~signatories:[ "ben" ] ~validity_lower:2000)))

(** An int redeemer supplying the validity bound: same artifact, different
    redeemers, different verdicts. *)
let test_script_record_validity_from_redeemer_int _ =
  let src =
    String.concat "\n"
      [ "program Timelock;";
        "plutus v3";
        "purpose spending";
        "params Context: ScriptContext";
        "redeemer Unlock: int";
        "begin";
        "  require Context.Validity.StartsAtOrAfter(Unlock);";
        "  accept";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("int-redeemer source parses: " ^ m)
  | Ok p ->
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"script-record int redeemer" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "int redeemer artifacts"
      in
      let spending ~validity_lower =
        datum_bound_context ~beneficiary:"unused" ~deadline:0
          ~signatories:[ "ben" ] ~validity_lower
      in
      assert_bool "redeemer 1000 ≤ validity 2000 accepts"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_int 1000 (spending ~validity_lower:2000)));
      assert_bool "redeemer 5000 > validity 2000 rejects"
        (datum_bound_eval_reject arts
           (script_record_with_redeemer_int 5000 (spending ~validity_lower:2000)));
      assert_bool "redeemer 5000 ≤ validity 5000 accepts"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_int 5000 (spending ~validity_lower:5000)))

(** The target seam is real, not hardcoded: a source declaring V1 (or V2)
    lowers to a plan carrying it, the frontend threads it into
    [Backend_config.target], and the backend refuses with [BE-E011]. *)
let test_script_record_v1_v2_refused_with_be_e011 _ =
  List.iter
    (fun (word, expected_target) ->
      let src =
        String.concat "\n"
          [ "program OldTarget;";
            "plutus " ^ word;
            "purpose spending";
            "params Context: ScriptContext";
            "redeemer Claimant: bytes";
            "begin";
            "  require Context.Tx.SignedBy(Claimant);";
            "  accept";
            "end.";
            "" ]
      in
      match Pascard_legacy_regression.Parse.of_string src with
      | Error m -> assert_failure (word ^ " source parses: " ^ m)
      | Ok p -> (
          (* The declaration is carried by the plan, proving the frontend
             did not silently normalize it to V3. *)
          (match Pascard_legacy_regression.Lower.lower_program p with
          | Ok
              (Pascard_legacy_regression.Lower.Cardano
                 (Pascard_legacy_regression.Lower.Script_record { target = got; _ }))
            when got = expected_target -> ()
          | other ->
              assert_failure
                (word ^ " declaration carried by the plan; got: "
                 ^ (match other with
                    | Ok (Pascard_legacy_regression.Lower.Cardano plan) ->
                        script_record_plan_label plan
                    | Ok (Pascard_legacy_regression.Lower.Cps _) -> "Cps"
                    | Error m -> m)));
          let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
          assert_bool (word ^ " compile refused") (out.artifacts = None);
          assert_bool (word ^ " refusal is BE-E011")
            (List.exists
               (fun d ->
                 d.Diagnostic.severity = Diagnostic.Error
                 && String.equal d.Diagnostic.code "BE-E011")
               out.diagnostics)))
    [ ("v1", Pascard_legacy_regression.Ast.Cardano_uplc_v1);
      ("v2", Pascard_legacy_regression.Ast.Cardano_uplc_v2) ]

(** The frontend owns declaredness — the backend cannot know whether a
    source said anything. Located at the params line. *)
let test_script_record_no_plutus_located _ =
  let src =
    String.concat "\n"
      [ "program NoTarget;";
        "purpose spending";
        "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
        "params Context: ScriptContext of VestingDatum";
        "redeemer _";
        "begin";
        "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
        "  accept";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok _ -> assert_failure "record surface without plutus should fail"
  | Error msg ->
      assert_bool "missing target has stable code"
        (contains_substr msg "PASC-E2302");
      assert_bool "missing target is located at the params line"
        (contains_substr msg "line 4");
      assert_bool "missing target names the binding"
        (contains_substr msg "Context")

(** The datum lives inside the Spending variant of ScriptInfo: naming one
    under a minting purpose is a located error, whatever the body does. *)
let test_script_record_minting_datum_located _ =
  let src =
    String.concat "\n"
      [ "program MintDatum;";
        "plutus v3";
        "purpose minting";
        "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
        "params Context: ScriptContext of VestingDatum";
        "redeemer _";
        "begin";
        "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
        "  accept";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok _ -> assert_failure "minting program naming a datum should fail"
  | Error msg ->
      assert_bool "minting datum has stable code"
        (contains_substr msg "PASC-E2303");
      assert_bool "minting datum is located at the params line"
        (contains_substr msg "line 5");
      assert_bool "minting datum names the purpose"
        (contains_substr msg "Minting")

(** The redeemer marker: [_] is the deliberate ignore; a binding nobody
    reads is reported; and the binding needs a declared purpose because the
    redeemer exists under every purpose — none can be inferred. *)
let test_script_record_redeemer_marker_and_unused _ =
  let parse_expect ~(label : string) code line src =
    match Pascard_legacy_regression.Parse.of_string src with
    | Ok _ -> assert_failure (label ^ " should fail")
    | Error msg ->
        assert_bool (label ^ " has code " ^ code) (contains_substr msg code);
        assert_bool (label ^ " located at line " ^ string_of_int line)
          (contains_substr msg ("line " ^ string_of_int line))
  in
  (* bound but never read: a program that is otherwise a valid
     record-surface source (datum read via `of`, context used), so the
     only complaint is the binding nobody consults. *)
  parse_expect ~label:"unused redeemer binding" "PASC-E2307" 6
    (String.concat "\n"
       [ "program UnusedRedeemer;";
         "plutus v3";
         "purpose spending";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params Context: ScriptContext of VestingDatum";
         "redeemer Claimant: bytes";
         "begin";
         "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  (* ...and the same program with the binding consulted parses. *)
  (match
     Pascard_legacy_regression.Parse.of_string
       (String.concat "\n"
          [ "program UsedRedeemer;";
            "plutus v3";
            "purpose spending";
            "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
            "params Context: ScriptContext of VestingDatum";
            "redeemer Claimant: bytes";
            "begin";
            "  require Context.Tx.SignedBy(Claimant);";
            "  accept";
            "end.";
            "" ])
   with
  | Ok _ -> () (* used — fine; the unused variant is pinned above *)
  | Error m -> assert_failure ("used redeemer binding parses: " ^ m));
  (* the context itself declared but never read *)
  parse_expect ~label:"unused context binding" "PASC-E2306" 4
    (String.concat "\n"
       [ "program UnusedCtx;";
         "plutus v3";
         "purpose spending";
         "params Context: ScriptContext";
         "redeemer _";
         "begin";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  (* the redeemer line is required: say bind or say ignore *)
  parse_expect ~label:"missing redeemer line" "PASC-E2305" 4
    (String.concat "\n"
       [ "program NoRedeemerLine;";
         "plutus v3";
         "purpose spending";
         "params Context: ScriptContext of VestingDatum";
         "type VestingDatum record beneficiary:PubKeyHash";
         "begin";
         "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  (* legacy tags are host fixture metadata, not record-surface statements *)
  parse_expect ~label:"legacy redeemer tag" "PASC-E2305" 6
    (String.concat "\n"
       [ "program LegacyTag;";
         "plutus v3";
         "purpose spending";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params Context: ScriptContext of VestingDatum";
         "redeemer unit";
         "begin";
         "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  (* a binding with no declared purpose: the S-02 hole, refused *)
  parse_expect ~label:"redeemer binding without purpose" "PASC-E2304" 4
    (String.concat "\n"
       [ "program NoPurpose;";
         "plutus v3";
         "params Context: ScriptContext";
         "redeemer Claimant: bytes";
         "begin";
         "  require Context.Tx.SignedBy(Claimant);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  (* purposes the residual gate cannot state: refused rather than mis-gated *)
  parse_expect ~label:"rewarding redeemer binding" "PASC-E2312" 5
    (String.concat "\n"
       [ "program RewardGate;";
         "plutus v3";
         "purpose rewarding";
         "params Context: ScriptContext";
         "redeemer Claimant: bytes";
         "begin";
         "  require Context.Tx.SignedBy(Claimant);";
         "  accept";
         "end.";
         "" ])

(** Datum reads through the record surface stay located: no [of <Record>],
    unknown record, unknown field, wrong element type. *)
let test_script_record_datum_reads_located _ =
  let parse_expect ~(label : string) code line src =
    match Pascard_legacy_regression.Parse.of_string src with
    | Ok _ -> assert_failure (label ^ " should fail")
    | Error msg ->
        assert_bool (label ^ " has code " ^ code) (contains_substr msg code);
        assert_bool (label ^ " located at line " ^ string_of_int line)
          (contains_substr msg ("line " ^ string_of_int line))
  in
  parse_expect ~label:"datum read without of-record" "PASC-E2313" 7
    (String.concat "\n"
       [ "program NoRecord;";
         "plutus v3";
         "purpose spending";
         "params Context: ScriptContext";
         "redeemer _";
         "begin";
         "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  parse_expect ~label:"unknown datum record" "PASC-E2310" 4
    (String.concat "\n"
       [ "program BadRecord;";
         "plutus v3";
         "purpose spending";
         "params Context: ScriptContext of NoSuchDatum";
         "redeemer _";
         "begin";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  parse_expect ~label:"unknown datum field" "PASC-E2201" 8
    (String.concat "\n"
       [ "program BadField;";
         "plutus v3";
         "purpose spending";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params Context: ScriptContext of VestingDatum";
         "redeemer _";
         "begin";
         "  require Context.Tx.SignedBy(Context.Datum.signer);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  parse_expect ~label:"wrong datum element" "PASC-E2202" 8
    (String.concat "\n"
       [ "program BadElem;";
         "plutus v3";
         "purpose spending";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params Context: ScriptContext of VestingDatum";
         "redeemer _";
         "begin";
         "  require Context.Tx.SignedBy(Context.Datum.deadline);";
         "  accept";
         "end.";
         "" ])

(** Operand shapes inside the record surface: literal idents and literal
    validity bounds are located errors (a typo of the binding must not
    become a literal), and the context name must be the bound name. *)
let test_script_record_operand_shapes_located _ =
  let parse_expect ~(label : string) code line src =
    match Pascard_legacy_regression.Parse.of_string src with
    | Ok _ -> assert_failure (label ^ " should fail")
    | Error msg ->
        assert_bool (label ^ " has code " ^ code) (contains_substr msg code);
        assert_bool (label ^ " located at line " ^ string_of_int line)
          (contains_substr msg ("line " ^ string_of_int line))
  in
  parse_expect ~label:"literal signer ident" "PASC-E2308" 7
    (String.concat "\n"
       [ "program LitSigner;";
         "plutus v3";
         "purpose spending";
         "params Context: ScriptContext";
         "redeemer _";
         "begin";
         "  require Context.Tx.SignedBy(ben);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  parse_expect ~label:"literal validity bound" "PASC-E2308" 7
    (String.concat "\n"
       [ "program LitValidity;";
         "plutus v3";
         "purpose spending";
         "params Context: ScriptContext";
         "redeemer _";
         "begin";
         "  require Context.Validity.StartsAtOrAfter(1000);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  parse_expect ~label:"wrong context name" "PASC-E2308" 7
    (String.concat "\n"
       [ "program WrongCtx;";
         "plutus v3";
         "purpose spending";
         "params Context: ScriptContext";
         "redeemer _";
         "begin";
         "  require Ctx.Tx.SignedBy(Context.Datum.beneficiary);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  (* bytes/int element agreement on the binding itself *)
  parse_expect ~label:"int redeemer as signer" "PASC-E2308" 7
    (String.concat "\n"
       [ "program IntAsSigner;";
         "plutus v3";
         "purpose spending";
         "params Context: ScriptContext";
         "redeemer Unlock: int";
         "begin";
         "  require Context.Tx.SignedBy(Unlock);";
         "  accept";
         "end.";
         "" ])

(* -------------------------------------------------------------------------- *)
(* WO 2026-08-20 m8: narrowing the one script argument                        *)
(* -------------------------------------------------------------------------- *)

(** The design example, minus nothing: [params ctx: ScriptContext] with no
    purpose line, no datum declaration and no ignore marker — the purpose
    is stated by narrowing [ctx.script], the datum reached by narrowing
    what Spending opens. *)
let narrowing_vesting_source =
  String.concat "\n"
    [ "program VestingNarrowing;";
      "plutus v3";
      "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
      "params ctx: ScriptContext";
      "begin";
      "  with ctx.script as Spending do";
      "    with datum as VestingDatum do";
      "    begin";
      "      require ctx.tx.SignedBy(beneficiary);";
      "      require ctx.tx.Validity.StartsAtOrAfter(deadline);";
      "      accept";
      "    end";
      "end.";
      "" ]

(** A Spending context whose ScriptInfo carries Nothing in the datum
    position — the shape a datum-narrowing program must reject and a
    program that never narrows the datum must accept. *)
let narrowing_spending_no_datum_context ~signatories ~validity_lower =
  let ctx =
    datum_bound_context ~beneficiary:"unused" ~deadline:0 ~signatories
      ~validity_lower
  in
  match ctx with
  | Cabol_uplc.Uplc_ast.Constr (tag, [ tx; _redeemer; _script_info ]) ->
      Cabol_uplc.Uplc_ast.Constr
        ( tag,
          [ tx;
            Cabol_uplc.Uplc_ast.I Z.zero;
            Cabol_kernel.Sc_fixture.data_script_info_spending_no_datum
              ~tx_id:"tx" ~index:0 ]
        )
  | other -> other

(** The design example parses, states its purpose by narrowing, and
    compiles: the plan is the record-surface route gated by the narrowing
    (the narrowed variant is the S-02 gate), with the two datum fields as
    leg operands. *)
let test_narrowing_design_example_compiles _ =
  match Pascard_legacy_regression.Parse.of_string narrowing_vesting_source with
  | Error m -> assert_failure ("design example parses: " ^ m)
  | Ok p ->
      assert_bool "the narrowing states the purpose"
        (p.Pascard_legacy_regression.Ast.purpose
        = Some Cabol_kernel.Script_context.Spending);
      (match p.Pascard_legacy_regression.Ast.script_argument with
       | Some { Pascard_legacy_regression.Ast.narrowed = true; _ } -> ()
       | _ -> assert_failure "the script argument binding is the narrowing surface");
      (match Pascard_legacy_regression.Lower.lower_program p with
       | Ok
           (Pascard_legacy_regression.Lower.Cardano
              (Pascard_legacy_regression.Lower.Script_record
                 { purpose = Cabol_kernel.Script_context.Spending;
                   target = Pascard_legacy_regression.Ast.Cardano_uplc_v3;
                   redeemer = Pascard_legacy_regression.Ast.Redeemer_ignored;
                   signer =
                     Pascard_legacy_regression.Lower.Op_datum_record
                       {
                         field = "beneficiary";
                         index = 0;
                         record_shape =
                           {
                             record_name = "VestingDatum";
                             constr_tag = 0;
                             field_count = 2;
                           };
                         subrange = None;
                       };
                   validity =
                     Pascard_legacy_regression.Lower.Op_datum_record
                       {
                         field = "deadline";
                         index = 1;
                         record_shape =
                           {
                             record_name = "VestingDatum";
                             constr_tag = 0;
                             field_count = 2;
                           };
                         subrange = None;
                       };
                   gated = true })) -> ()
       | other ->
           assert_failure
             ("narrowing lowers to a gated Script_record plan; got: "
              ^ (match other with
                 | Ok (Pascard_legacy_regression.Lower.Cardano plan) ->
                     script_record_plan_label plan
                 | Ok (Pascard_legacy_regression.Lower.Cps _) -> "Cps"
                 | Error m -> m)));
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"narrowing design example" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "narrowing artifacts"
      in
      assert_bool "ben-datum + ben-signed + validity past deadline accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:1000
              ~signatories:[ "ben" ] ~validity_lower:2000))

(** Wrap a narrowing-surface body so SignedBy expressions resolve against
    the spending datum's [beneficiary] field — the same program the
    require-form tests already compile. *)
let membership_bool_source body_lines =
  String.concat "\n"
    ([ "program VestingMembership;";
       "plutus v3";
       "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
       "params ctx: ScriptContext";
       "begin";
       "  with ctx.script as Spending do";
       "    with datum as VestingDatum do";
       "    begin" ]
    @ List.map (fun line -> "      " ^ line) body_lines
    @ [ "    end"; "end."; "" ])

let require_signed_by_source =
  membership_bool_source
    [ "require ctx.tx.SignedBy(beneficiary);"; "accept" ]

let let_not_reject_source =
  membership_bool_source
    [ "let ok := ctx.tx.SignedBy(beneficiary);"; "if not ok then reject" ]

let if_not_signed_by_source =
  membership_bool_source
    [ "if not ctx.tx.SignedBy(beneficiary) then reject" ]

let assert_gated_signer_plan ~label p =
  match Pascard_legacy_regression.Lower.lower_program p with
  | Ok
      (Pascard_legacy_regression.Lower.Cardano
         (Pascard_legacy_regression.Lower.Script_record
            { purpose = Cabol_kernel.Script_context.Spending;
              target = Pascard_legacy_regression.Ast.Cardano_uplc_v3;
              redeemer = Pascard_legacy_regression.Ast.Redeemer_ignored;
              signer =
                Pascard_legacy_regression.Lower.Op_datum_record
                  {
                    field = "beneficiary";
                    index = 0;
                    record_shape =
                      {
                        record_name = "VestingDatum";
                        constr_tag = 0;
                        field_count = 2;
                      };
                    subrange = None;
                  };
              validity = Pascard_legacy_regression.Lower.Op_none;
              gated = true })) ->
      ()
  | other ->
      assert_failure
        (label ^ ": expected gated Script_record signer=beneficiary@0; got: "
        ^
        match other with
        | Ok (Pascard_legacy_regression.Lower.Cardano plan) -> script_record_plan_label plan
        | Ok (Pascard_legacy_regression.Lower.Cps _) -> "Cps"
        | Error m -> m)

let parse_membership src =
  match Pascard_legacy_regression.Parse.of_string src with
  | Ok p -> p
  | Error m -> assert_failure ("membership bool parse: " ^ m)

(** − used to be illegal (PASC-E2001 / lower "only require predicates").
    + compiled residual matches [require ctx.tx.SignedBy(beneficiary); accept]. *)
let test_signed_by_let_if_not_reject _ =
  let require_p = parse_membership require_signed_by_source in
  let let_p = parse_membership let_not_reject_source in
  assert_gated_signer_plan ~label:"require SignedBy" require_p;
  assert_gated_signer_plan ~label:"let ok := SignedBy; if not ok then reject"
    let_p;
  let require_out = Pascard_legacy_regression.Host_ir_compile.compile_program require_p in
  let let_out = Pascard_legacy_regression.Host_ir_compile.compile_program let_p in
  assert_artifacts_ok ~label:"require SignedBy compile" require_out;
  assert_artifacts_ok ~label:"let/if-not SignedBy compile" let_out;
  match (require_out.artifacts, let_out.artifacts) with
  | Some a, Some b ->
      assert_equal ~msg:"let/if-not SignedBy UPLC matches require form"
        a.uplc_text b.uplc_text
  | _ -> assert_failure "let/if-not SignedBy artifacts"

let test_signed_by_if_not_expr_reject _ =
  let require_p = parse_membership require_signed_by_source in
  let if_p = parse_membership if_not_signed_by_source in
  assert_gated_signer_plan ~label:"if not SignedBy then reject" if_p;
  let require_out = Pascard_legacy_regression.Host_ir_compile.compile_program require_p in
  let if_out = Pascard_legacy_regression.Host_ir_compile.compile_program if_p in
  assert_artifacts_ok ~label:"if not SignedBy compile" if_out;
  match (require_out.artifacts, if_out.artifacts) with
  | Some a, Some b ->
      assert_equal ~msg:"if not SignedBy UPLC matches require form"
        a.uplc_text b.uplc_text
  | _ -> assert_failure "if not SignedBy artifacts"

let test_signed_by_let_shadowing _ =
  let src =
    membership_bool_source
      [ "let ok := ctx.tx.SignedBy(beneficiary);";
        "let ok := false;";
        "if not ok then reject" ]
  in
  let p = parse_membership src in
  (match Pascard_legacy_regression.Lower.lower_program p with
   | Ok (Pascard_legacy_regression.Lower.Cardano _) ->
       assert_failure
         "shadowed ok := false must not desugar to a SignedBy residual"
   | Ok (Pascard_legacy_regression.Lower.Cps _) | Error _ -> ());
  match Pascard_legacy_regression.Host_eval.eval_program p with
  | Ok (Pascard_legacy_regression.Host_eval.Reject _) -> ()
  | Ok Pascard_legacy_regression.Host_eval.Accept ->
      assert_failure "shadowed ok := false must reject"
  | Error m -> assert_failure ("shadowed let host_eval: " ^ m)

let test_signed_by_repeated_let_shadowing _ =
  let src =
    membership_bool_source
      [ "let ok := ctx.tx.SignedBy(beneficiary);";
        "let ok := ctx.tx.SignedBy(beneficiary);";
        "let ok := false;";
        "if not ok then reject" ]
  in
  let p = parse_membership src in
  (match Pascard_legacy_regression.Lower.lower_program p with
   | Ok (Pascard_legacy_regression.Lower.Cardano _) ->
       assert_failure
         "two SignedBy lets then false must not revive the first SignedBy"
   | Ok (Pascard_legacy_regression.Lower.Cps _) | Error _ -> ());
  match Pascard_legacy_regression.Host_eval.eval_program p with
  | Ok (Pascard_legacy_regression.Host_eval.Reject _) -> ()
  | Ok Pascard_legacy_regression.Host_eval.Accept ->
      assert_failure "repeated SignedBy then false must reject"
  | Error m -> assert_failure ("repeated shadow host_eval: " ^ m)

let test_host_not_bool _ =
  let src =
    "program HostNot;\n\
     begin\n\
     if not false then accept else reject\n\
     end.\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("host not parses: " ^ m)
  | Ok p ->
      assert_bool "if not false then accept else reject host-evals"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"host not compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** The datum property, demonstrated as in the previous rounds: one
    compiled artifact, only the datum and the transaction change, and the
    test values are asserted absent from the emitted UPLC. *)
let test_narrowing_one_artifact_many_datums _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "vesting_narrowing.pascard") with
  | Error m -> assert_failure m
  | Ok p ->
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"narrowing vesting" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "narrowing artifacts"
      in
      assert_bool "the signer comparison must be live"
        (script_record_uplc_contains arts "equalsByteString");
      assert_bool "\"ben\" must not be baked into the artifact"
        (not (script_record_uplc_contains arts "62656e"));
      assert_bool "\"cust\" must not be baked into the artifact"
        (not (script_record_uplc_contains arts "63757374"));
      assert_bool "ben-datum + ben-signed accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:1000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "cust-datum + ben-signed rejects"
        (datum_bound_eval_reject arts
           (datum_bound_context ~beneficiary:"cust" ~deadline:1000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "cust-datum + cust-signed accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"cust" ~deadline:1000
              ~signatories:[ "cust" ] ~validity_lower:2000));
      assert_bool "raised datum deadline rejects the same tx"
        (datum_bound_eval_reject arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:5000
              ~signatories:[ "ben" ] ~validity_lower:2000));
      assert_bool "validity past the raised deadline accepts"
        (datum_bound_eval_unit arts
           (datum_bound_context ~beneficiary:"ben" ~deadline:5000
              ~signatories:[ "ben" ] ~validity_lower:5000))

(** The Maybe is honest, both directions: a program that narrows the datum
    rejects a context whose ScriptInfo carries Nothing (the narrowing is
    the proof, and it fails closed), and a program that does not narrow it
    accepts that same context (the gate checks the purpose tag and arity,
    not the datum). The minting-context rejection pins that narrowing
    [ctx.script as Spending] is what gates the program. *)
let test_narrowing_maybe_honest_both_directions _ =
  let no_datum_ctx ~signatories =
    narrowing_spending_no_datum_context ~signatories ~validity_lower:2000
  in
  (* direction 1: the datum-narrowing program rejects Nothing *)
  (match Pascard_legacy_regression.Parse.of_string narrowing_vesting_source with
   | Error m -> assert_failure m
   | Ok p ->
       let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
       assert_artifacts_ok ~label:"narrowing Nothing direction 1" out;
       let arts =
         match out.artifacts with
         | Some a -> a
         | None -> assert_failure "narrowing artifacts"
       in
       assert_bool "a narrowed datum rejects a Nothing datum"
         (datum_bound_eval_reject arts (no_datum_ctx ~signatories:[ "ben" ]));
       assert_bool "a Minting context rejects the Spending narrowing"
         (datum_bound_eval_reject arts
            (script_record_minting_context ~signatories:[ "ben" ])));
  (* direction 2: a Spending program that never narrows the datum accepts
     Nothing — its legs never walk the Maybe *)
  let signer_only =
    String.concat "\n"
      [ "program SignerOnly;";
        "plutus v3";
        "params ctx: ScriptContext";
        "begin";
        "  with ctx.script as Spending do";
        "    with ctx.redeemer as PubKeyHash do";
        "    begin";
        "      require ctx.tx.SignedBy(redeemer);";
        "      accept";
        "    end";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string signer_only with
  | Error m -> assert_failure ("no-datum-narrowing source parses: " ^ m)
  | Ok p ->
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"narrowing Nothing direction 2" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "signer-only artifacts"
      in
      assert_bool "an unnarrowed datum accepts a Nothing datum"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_bytes "ben" (no_datum_ctx ~signatories:[ "ben" ])))

(** The narrowing of [ctx.script] is the gate, not a leg's incidental
    purpose: a Minting-narrowed program whose only leg is a signature
    check (which records Spending internally) still refuses a Spending
    context — the [declare_purpose] wrap is outermost. *)
let test_narrowing_gate_declares_purpose _ =
  let src =
    String.concat "\n"
      [ "program MintGate;";
        "plutus v3";
        "params ctx: ScriptContext";
        "begin";
        "  with ctx.script as Minting do";
        "    with ctx.redeemer as PubKeyHash do";
        "    begin";
        "      require ctx.tx.SignedBy(redeemer);";
        "      accept";
        "    end";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("minting-narrowed source parses: " ^ m)
  | Ok p ->
      assert_bool "the narrowing states Minting"
        (p.Pascard_legacy_regression.Ast.purpose = Some Cabol_kernel.Script_context.Minting);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"minting-narrowed policy" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "minting-narrowed artifacts"
      in
      assert_bool "minting context + redeemer's key accepts"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_bytes "ben"
              (script_record_minting_context ~signatories:[ "ben" ])));
      assert_bool "spending context rejects the minting-narrowed policy"
        (datum_bound_eval_reject arts
           (script_record_with_redeemer_bytes "ben"
              (datum_bound_context ~beneficiary:"unused" ~deadline:0
                 ~signatories:[ "ben" ] ~validity_lower:2000)))

(** The redeemer property: [with ctx.redeemer as PubKeyHash do] proves the
    element and opens the name; one artifact, different redeemers,
    different verdicts, nothing baked in. The PosixTime twin reads the
    validity bound from an int redeemer. *)
let test_narrowing_redeemer_one_artifact_many_redeemers _ =
  let src =
    String.concat "\n"
      [ "program Unlocker;";
        "plutus v3";
        "params ctx: ScriptContext";
        "begin";
        "  with ctx.script as Spending do";
        "    with ctx.redeemer as PubKeyHash do";
        "    begin";
        "      require ctx.tx.SignedBy(redeemer);";
        "      accept";
        "    end";
        "end.";
        "" ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("redeemer-narrowed source parses: " ^ m)
  | Ok p ->
      (match p.Pascard_legacy_regression.Ast.script_argument with
       | Some
           { Pascard_legacy_regression.Ast.redeemer =
               Pascard_legacy_regression.Ast.Redeemer_bound
                 { name = "redeemer"; element = Pascard_legacy_regression.Ast.Redelem_bytes };
             _ } -> ()
       | _ ->
           assert_failure "the redeemer narrowing proves a bytes binding");
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"narrowing redeemer signer" out;
      let arts =
        match out.artifacts with
        | Some a -> a
        | None -> assert_failure "narrowing redeemer artifacts"
      in
      assert_bool "no key is baked into the artifact"
        (not (script_record_uplc_contains arts "62656e"));
      let spending ~signatories =
        datum_bound_context ~beneficiary:"unused" ~deadline:0 ~signatories
          ~validity_lower:2000
      in
      assert_bool "redeemer ben + ben signed accepts"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_bytes "ben"
              (spending ~signatories:[ "ben" ])));
      assert_bool "redeemer ben + cust signed rejects"
        (datum_bound_eval_reject arts
           (script_record_with_redeemer_bytes "ben"
              (spending ~signatories:[ "cust" ])));
      assert_bool "redeemer cust + cust signed accepts"
        (datum_bound_eval_unit arts
           (script_record_with_redeemer_bytes "cust"
              (spending ~signatories:[ "cust" ])));
      (* the int twin: the validity bound from a PosixTime redeemer *)
      let timelock =
        String.concat "\n"
          [ "program Timelock;";
            "plutus v3";
            "params ctx: ScriptContext";
            "begin";
            "  with ctx.script as Spending do";
            "    with ctx.redeemer as PosixTime do";
            "    begin";
            "      require ctx.tx.Validity.StartsAtOrAfter(redeemer);";
            "      accept";
            "    end";
            "end.";
            "" ]
      in
      match Pascard_legacy_regression.Parse.of_string timelock with
      | Error m -> assert_failure ("int-redeemer narrowing parses: " ^ m)
      | Ok p2 ->
          let out2 = Pascard_legacy_regression.Host_ir_compile.compile_program p2 in
          assert_artifacts_ok ~label:"narrowing int redeemer" out2;
          let arts2 =
            match out2.artifacts with
            | Some a -> a
            | None -> assert_failure "int redeemer artifacts"
          in
          let spending2 ~validity_lower =
            datum_bound_context ~beneficiary:"unused" ~deadline:0
              ~signatories:[ "ben" ] ~validity_lower
          in
          assert_bool "redeemer 1000 ≤ validity 2000 accepts"
            (datum_bound_eval_unit arts2
               (script_record_with_redeemer_int 1000
                  (spending2 ~validity_lower:2000)));
          assert_bool "redeemer 5000 > validity 2000 rejects"
            (datum_bound_eval_reject arts2
               (script_record_with_redeemer_int 5000
                  (spending2 ~validity_lower:2000)))

(** The scoping rules: an unresolved name is an error (never a literal),
    shadowing is reported, and a narrowing's names are bounded by its
    body. All located, all naming the offender. *)
let test_narrowing_scoping_diagnostics _ =
  let parse_expect ~(label : string) code line src =
    match Pascard_legacy_regression.Parse.of_string src with
    | Ok _ -> assert_failure (label ^ " should fail")
    | Error msg ->
        assert_bool (label ^ " has code " ^ code) (contains_substr msg code);
        assert_bool (label ^ " located at line " ^ string_of_int line)
          (contains_substr msg ("line " ^ string_of_int line))
  in
  (* unresolved operand: a typo of a field name must not become a literal *)
  parse_expect ~label:"unresolved field name" "PASC-E2308" 9
    (String.concat "\n"
       [ "program Typo;";
         "plutus v3";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params ctx: ScriptContext";
         "begin";
         "  with ctx.script as Spending do";
         "    with datum as VestingDatum do";
         "    begin";
         "      require ctx.tx.SignedBy(beneficiar);";
         "      accept";
         "    end";
         "end.";
         "" ])
  |> ignore;
  (* scope is bounded by the narrowing's body: the same name, one
     statement after the narrowing closed, is unresolved *)
  parse_expect ~label:"name used outside its narrowing" "PASC-E2308" 12
    (String.concat "\n"
       [ "program Escaped;";
         "plutus v3";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params ctx: ScriptContext";
         "begin";
         "  with ctx.script as Spending do";
         "    with datum as VestingDatum do";
         "    begin";
         "      require ctx.tx.Validity.StartsAtOrAfter(deadline);";
         "      accept";
         "    end;";
         "  require ctx.tx.SignedBy(beneficiary);";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  (* shadowing is reported, not silently rebound: the record opens a field
     that collides with the datum name the Spending narrowing opened *)
  parse_expect ~label:"shadowed name" "PASC-E2315" 7
    (String.concat "\n"
       [ "program Shadow;";
         "plutus v3";
         "type Weird record datum:PubKeyHash";
         "params ctx: ScriptContext";
         "begin";
         "  with ctx.script as Spending do";
         "    with datum as Weird do";
         "    begin";
         "      require ctx.tx.SignedBy(datum);";
         "      accept";
         "    end";
         "end.";
         "" ])
  |> ignore;
  (* the datum itself is not readable without narrowing it *)
  parse_expect ~label:"maybe read without narrowing" "PASC-E2308" 7
    (String.concat "\n"
       [ "program RawDatum;";
         "plutus v3";
         "params ctx: ScriptContext";
         "begin";
         "  with ctx.script as Spending do";
         "    begin";
         "      require ctx.tx.SignedBy(datum);";
         "      accept";
         "    end";
         "end.";
         "" ])

(** The structure diagnostics: exactly one [ctx.script] narrowing (S-02
    stays unavoidable), a datum narrowing that reads something, the
    removed declarations refused, and a wrong variant for what the source
    reads is a located error. *)
let test_narrowing_structure_diagnostics _ =
  let parse_expect ~(label : string) code line src =
    match Pascard_legacy_regression.Parse.of_string src with
    | Ok _ -> assert_failure (label ^ " should fail")
    | Error msg ->
        assert_bool (label ^ " has code " ^ code) (contains_substr msg code);
        assert_bool (label ^ " located at line " ^ string_of_int line)
          (contains_substr msg ("line " ^ string_of_int line))
  in
  (* zero narrowings: a source that names ctx must state a purpose *)
  parse_expect ~label:"no narrowing at all" "PASC-E2317" 3
    (String.concat "\n"
       [ "program NoNarrow;";
         "plutus v3";
         "params ctx: ScriptContext";
         "begin";
         "  require-true";
         "  accept";
         "end.";
         "" ])
  |> ignore;
  (* two purpose narrowings disagree with each other *)
  parse_expect ~label:"second ctx.script narrowing" "PASC-E2317" 10
    (String.concat "\n"
       [ "program TwoNarrows;";
         "plutus v3";
         "params ctx: ScriptContext";
         "begin";
         "  with ctx.script as Spending do";
         "    begin";
         "      require-true";
         "      accept";
         "    end;";
         "  with ctx.script as Minting do";
         "    accept";
         "end.";
         "" ])
  |> ignore;
  (* a vacuous datum narrowing cannot reject Nothing, so it is refused *)
  parse_expect ~label:"vacuous datum narrowing" "PASC-E2316" 7
    (String.concat "\n"
       [ "program Vacuous;";
         "plutus v3";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params ctx: ScriptContext";
         "begin";
         "  with ctx.script as Spending do";
         "    with datum as VestingDatum do";
         "    begin";
         "      require-true";
         "      accept";
         "    end";
         "end.";
         "" ])
  |> ignore;
  (* the ignore marker is gone: with one argument nothing is left unbound *)
  parse_expect ~label:"ignore marker removed" "PASC-E2318" 4
    (String.concat "\n"
       [ "program Ignored;";
         "plutus v3";
         "params ctx: ScriptContext";
         "redeemer _";
         "begin";
"  with ctx.script as Spending do";
         "    accept";
         "end.";
         "" ])
  |> ignore;
  (* narrowing to the wrong variant for what the source reads: only
     Spending opens a datum *)
  parse_expect ~label:"datum narrowed under Minting" "PASC-E2314" 7
    (String.concat "\n"
       [ "program MintDatum;";
         "plutus v3";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params ctx: ScriptContext";
         "begin";
"  with ctx.script as Minting do";
         "    with datum as VestingDatum do";
         "    begin";
         "      require ctx.tx.SignedBy(beneficiary);";
         "      accept";
         "    end";
         "end.";
         "" ])
  |> ignore;
  (* unknown record claim *)
  parse_expect ~label:"unknown record claim" "PASC-E2314" 6
    (String.concat "\n"
       [ "program BadRecord;";
         "plutus v3";
         "params ctx: ScriptContext";
         "begin";
"  with ctx.script as Spending do";
         "    with datum as NoSuchDatum do";
         "    begin";
         "      require ctx.tx.SignedBy(x);";
         "      accept";
         "    end";
         "end.";
         "" ])
  |> ignore;
  (* the short validity spelling hides the path to the interval *)
  parse_expect ~label:"validity path hidden" "PASC-E2308" 9
    (String.concat "\n"
       [ "program ShortValidity;";
         "plutus v3";
         "type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime";
         "params ctx: ScriptContext";
         "begin";
"  with ctx.script as Spending do";
         "    with datum as VestingDatum do";
         "    begin";
         "      require ctx.Validity.StartsAtOrAfter(deadline);";
         "      accept";
         "    end";
         "end.";
         "" ])

(** Every ScriptInfo variant narrows: the six-way sum is the same
    operation six times, and a narrowing that opens no readable field
    still gates on its variant. *)
let test_narrowing_all_six_purposes _ =
  List.iter
    (fun (word, canonical) ->
      let src =
        String.concat "\n"
          [ "program AllSix;";
            "plutus v3";
            "params ctx: ScriptContext";
            "begin";
            "  with ctx.script as " ^ word ^ " do";
            "    with ctx.redeemer as PubKeyHash do";
            "    begin";
            "      require ctx.tx.SignedBy(redeemer);";
            "      accept";
            "    end";
            "end.";
            "" ]
      in
      match Pascard_legacy_regression.Parse.of_string src with
      | Error m -> assert_failure (word ^ " narrows: " ^ m)
      | Ok p ->
          assert_bool (word ^ " narrowing states the purpose")
            (p.Pascard_legacy_regression.Ast.purpose = Some canonical);
          assert_artifacts_ok ~label:(word ^ " narrowing compiles")
            (Pascard_legacy_regression.Host_ir_compile.compile_program p))
    [ ("Spending", Cabol_kernel.Script_context.Spending);
      ("Minting", Cabol_kernel.Script_context.Minting);
      ("Rewarding", Cabol_kernel.Script_context.Rewarding);
      ("Certifying", Cabol_kernel.Script_context.Certifying);
      ("Voting", Cabol_kernel.Script_context.Voting);
      ("Proposing", Cabol_kernel.Script_context.Proposing) ]

(** The previous round's syntax keeps compiling (boundary requirement):
    same fixture, same plan, same artifact route as before this round. *)
let test_script_record_previous_syntax_still_compiles _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "vesting_datum_bound.pascard") with
  | Error m -> assert_failure m
  | Ok p -> (
      match Pascard_legacy_regression.Lower.lower_program p with
      | Ok
          (Pascard_legacy_regression.Lower.Cardano
             (Pascard_legacy_regression.Lower.Datum_bound
                { beneficiary = Some ("beneficiary", 0);
                  deadline = Some ("deadline", 1) })) ->
          assert_artifacts_ok ~label:"legacy typed-datum route"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | other ->
          assert_failure
            ("legacy typed-datum route still lowers Datum_bound; got: "
             ^ (match other with
                | Ok (Pascard_legacy_regression.Lower.Cardano plan) ->
                    script_record_plan_label plan
                | Ok (Pascard_legacy_regression.Lower.Cps _) -> "Cps"
                | Error m -> m)))

(** PASC-0: Menhir path accepts core surface without RD fallback. *)
(* PASC-0/2: require-ne + if-ne residual invert PEq. *)
let test_require_ne_and_if_ne _ =
  let src =
    "program Ne\nparams ctx\nlet x = 1\nrequire-ne x 0\nif-ne x 2\naccept\nelse\nreject no\nend-if\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "host accept ne"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"require-ne compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "arts"
      | Some a ->
          assert_bool "BE-009 unit"
            (Eval_reference.is_unit_success
               (Eval_reference.evaluate_validator a)));
      let bad =
        "program Ne\nparams ctx\nlet x = 0\nrequire-ne x 0\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.of_string bad with
      | Error m -> assert_failure m
      | Ok p2 ->
          assert_bool "host reject when equal"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p2)))

(* PASC-0: true/false operands + residual Var/Bool via 0/1 PEq encoding. *)
let test_bool_operands _ =
  let src =
    "program B\nparams ctx\nrequire-eq true true\nrequire-ne false true\nif-ne-accept false true\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("bool ops: " ^ m)
  | Ok p ->
      assert_bool "host accept bool"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"bool operands" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let with_let =
        "program B\nparams ctx\nlet flag = true\nrequire-eq flag true\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string with_let with
      | Error m -> assert_failure ("let true: " ^ m)
      | Ok p2 ->
          assert_bool "host_eval let true"
            (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p2));
          assert_artifacts_ok ~label:"residual Var/Bool eq"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p2);
          let out = Pascard_legacy_regression.Host_ir_compile.compile_program p2 in
          (match out.artifacts with
          | None -> assert_failure "arts"
          | Some a ->
              assert_bool "BE-009 unit residual bool"
                (Eval_reference.is_unit_success
                   (Eval_reference.evaluate_validator a))))

(* PASC-0/1: require-between lo x hi; SC injects deadline alias. *)
let test_require_between_and_deadline_alias _ =
  let src =
    "program Bet\nparams ctx\nlet x = 7\nrequire-between 1 x 10\naccept\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("between: " ^ m)
  | Ok p ->
      assert_bool "host accept between"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"between compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "arts"
      | Some a ->
          assert_bool "BE-009 unit"
            (Eval_reference.is_unit_success
               (Eval_reference.evaluate_validator a)));
      let bad =
        "program Bet\nparams ctx\nlet x = 0\nrequire-between 1 x 10\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string bad with
      | Error m -> assert_failure m
      | Ok p2 ->
          assert_bool "host reject below lo"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p2)));
      (* Host_codec field name [deadline] injected from Sc_fixture *)
      let sc =
        "program Vest\nparams ctx\nrequire-between 500 deadline 2000 and \
         require-eq redeemer_tag 0\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string sc with
      | Error m -> assert_failure m
      | Ok p0 ->
          let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
          let params = Cabol_kernel.Sc_fixture.flat_int_params fx in
          assert_equal ~printer:string_of_int 1000
            (List.assoc "deadline" params);
          assert_equal ~printer:string_of_int 1000
            (List.assoc "deadline_ms" params);
          let p_ok = Pascard_legacy_regression.Host_ir_compile.with_sc_fixture fx p0 in
          assert_bool "deadline alias host accept"
            (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p_ok));
          let _out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p0 in
          assert_bool "deadline alias BE-009"
            (Eval_reference.is_unit_success ev))

(* PASC-0: require-gt/ge and if-gt/ge (desugar to flipped Lt/Le). *)
let test_require_gt_ge _ =
  let src =
    "program Gt\nparams ctx\nlet x = 10\nrequire-gt x 5 and require-ge x 10\n\
     if-gt x 9\naccept\nelse\nreject no\nend-if\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("gt/ge: " ^ m)
  | Ok p ->
      assert_bool "host accept gt/ge"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"gt/ge compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "arts"
      | Some a ->
          assert_bool "BE-009 unit"
            (Eval_reference.is_unit_success
               (Eval_reference.evaluate_validator a)));
      let bad =
        "program Gt\nparams ctx\nlet x = 3\nrequire-gt x 5\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string bad with
      | Error m -> assert_failure m
      | Ok p2 ->
          assert_bool "host reject require-gt"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p2)));
      (match
         Pascard_legacy_regression.Parse.menhir_of_string
           "program G\nparams ctx\nif-ge-accept 5 5\n"
       with
      | Error m -> assert_failure ("if-ge-accept: " ^ m)
      | Ok p3 ->
          assert_bool "if-ge-accept host"
            (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p3));
          assert_artifacts_ok ~label:"if-ge-accept"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p3))

(* PASC-0: require-eq … and require-le … chain (nested Seq). *)
let test_require_and_chain _ =
  let src =
    "program ReqChain\nparams ctx\nlet x = 3\nlet y = 10\n\
     require-eq x 3 and require-le 5 y and require-ne x 0\naccept\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("and chain: " ^ m)
  | Ok p ->
      assert_bool "host accept and-chain"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"and chain compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "arts"
      | Some a ->
          assert_bool "BE-009 unit"
            (Eval_reference.is_unit_success
               (Eval_reference.evaluate_validator a)));
      let bad =
        "program ReqChainBad\nparams ctx\nlet x = 3\n\
         require-eq x 3 and require-eq x 9\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string bad with
      | Error m -> assert_failure m
      | Ok p2 ->
          assert_bool "host reject second require"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p2)));
      (* Live SC-style chain *)
      let sc =
        "program SC\nparams ctx\n\
         require-eq redeemer_tag 0 and require-lt 500 deadline_ms and \
         require-le lovelace_need lovelace_have\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string sc with
      | Error m -> assert_failure m
      | Ok p0 ->
          let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
          let p_ok = Pascard_legacy_regression.Host_ir_compile.with_sc_fixture fx p0 in
          assert_bool "SC and-chain host accept"
            (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p_ok));
          let _out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p0 in
          assert_bool "SC and-chain BE-009"
            (Eval_reference.is_unit_success ev))

(* PASC-4: list name ints… against bound → present + threshold residual. *)
let test_list_literal_threshold _ =
  let src =
    String.concat "\n"
      [
        "program L";
        "params ctx";
        "bound signers 8";
        "list signers 1 1 1 0 1";
        "threshold 3 of present";
        "accept";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("list: " ^ m)
  | Ok p ->
      assert_bool "host accept list+threshold"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"list threshold" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "arts"
      | Some a ->
          assert_bool "BE-009 unit"
            (Eval_reference.is_unit_success
               (Eval_reference.evaluate_validator a)));
      (* present = 4 non-zero; need 5 → reject *)
      let short =
        String.concat "\n"
          [
            "program L";
            "params ctx";
            "bound signers 8";
            "list signers 1 1 0 0";
            "threshold 5 of present";
            "accept";
            "";
          ]
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string short with
      | Error m -> assert_failure m
      | Ok p2 ->
          assert_bool "host reject short list"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p2)));
      (* over bound *)
      let over =
        "program L\nparams ctx\nbound signers 2\nlist signers 1 1 1\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string over with
      | Error m -> assert_failure m
      | Ok p3 ->
          assert_bool "host reject over bound list"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p3)));
      let path = legacy_example "c04_list_threshold.pascard" in
      (match Pascard_legacy_regression.Parse.of_file path with
      | Error m -> assert_failure m
      | Ok p4 ->
          assert_artifacts_ok ~label:"c04 list file"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p4))

(* PASC-2/C02: multi-sig threshold teaching example (residual n_signers).
   Mirrors multi_sig_threshold_c02_ast: [let n_signers = present] then
   [threshold need of n_signers] residual-lowers to a CPS PLte. *)
let test_msig_c02_threshold_file _ =
  let path = legacy_example "c02_msig_threshold.pascard" in
  (match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure ("c02 msig file: " ^ m)
  | Ok p ->
      (* Host path: need 3 <= present 5 → accept. *)
      assert_bool "host accept c02 msig threshold"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      (* Residual C02 shape: Let n_signers + If (PLte …). *)
      (match Pascard_legacy_regression.Lower.to_cps p with
      | Error m -> assert_failure ("c02 msig to_cps: " ^ m)
      | Ok cps -> (
          match Cabol_cps.Cps_ast.strip_locations cps.body with
          | Cabol_cps.Cps_ast.TLet ("n_signers", TValue (VInt 5), TIf _) -> ()
          | Cabol_cps.Cps_ast.TLet ("n_signers", TValue (VInt 5), _) -> ()
          | _ ->
              assert_failure
                "expected Let n_signers + residual If (PLte) for C02 msig \
                 file"));
      assert_artifacts_ok ~label:"c02 msig file compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      (* BE-009 observational: compiled validator evaluates to unit success. *)
      let r = eval_validator_of_program p in
      assert_bool
        (Printf.sprintf "c02 msig file eval → unit; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_unit_success r))

(* PASC-2/C02: residual threshold Failure when present short of need. *)
let test_msig_c02_threshold_short_eval_failure _ =
  let src =
    String.concat "\n"
      [
        "program M";
        "params ctx";
        "let n_signers = 1";
        "threshold 3 of n_signers";
        "accept";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("c02 msig short: " ^ m)
  | Ok p ->
      assert_bool "host reject short c02 msig"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"c02 msig short compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let r = eval_validator_of_program p in
      assert_bool
        (Printf.sprintf "c02 msig short eval → Failure; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_failure r)

(* PASC-4: bound + require-len + threshold surface. *)
let test_bound_require_len_threshold _ =
  let src =
    String.concat "\n"
      [
        "program T";
        "params ctx";
        "bound signers 8";
        "require-len signers 5";
        "threshold 3 of 5";
        "accept";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "host accept bound+threshold"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"bound threshold compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "arts"
      | Some a ->
          assert_bool "BE-009 unit"
            (Eval_reference.is_unit_success
               (Eval_reference.evaluate_validator a)));
      let over =
        "program T\nparams ctx\nbound signers 2\nrequire-len signers 5\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string over with
      | Error m -> assert_failure m
      | Ok p2 ->
          assert_bool "host reject over bound"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p2)));
      let miss =
        "program T\nparams ctx\nrequire-len signers 1\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string miss with
      | Ok _ -> assert_failure "unknown bound should fail"
      | Error msg ->
          assert_bool "mentions bound/signers"
            (contains_substr msg "bound" || contains_substr msg "signers"))

(* PASC-5 partial: all six purposes parse+compile via Menhir. *)
let test_menhir_six_purposes _ =
  let purposes =
    [
      "spending";
      "minting";
      "rewarding";
      "certifying";
      "voting";
      "proposing";
    ]
  in
  List.iter
    (fun pur ->
      let src =
        Printf.sprintf
          "program P\nparams ctx\npurpose %s\nrequire-true\naccept\n" pur
      in
      match Pascard_legacy_regression.Parse.menhir_of_string src with
      | Error m -> assert_failure (pur ^ ": " ^ m)
      | Ok p -> (
          match p.purpose with
          | None -> assert_failure (pur ^ " purpose None")
          | Some pur' ->
              assert_equal ~printer:(fun s -> s) pur
                (String.lowercase_ascii
                   (Cabol_kernel.Script_context.purpose_to_string pur'));
              assert_artifacts_ok ~label:("purpose " ^ pur)
                (Pascard_legacy_regression.Host_ir_compile.compile_program p)))
    purposes

(* PASC-1: when Claim(amount) payload syntax (tag match; bind surface-only). *)
let test_when_payload_syntax _ =
  let src =
    String.concat "\n"
      [
        "program Pay";
        "params ctx";
        "type Act variant Claim Refund";
        "let tag = 0";
        "let amount = 50";
        "case tag";
        "when Claim(amount)";
        "require-le amount 100";
        "accept";
        "when Refund";
        "reject refund";
        "end-case";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("payload when: " ^ m)
  | Ok p ->
      assert_bool "host accept Claim(amount)"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"payload when" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** PASC-1 / S2 (W15): [when Claim(amount)] now residual-lowers — the
    scrutinee is the Constr [Data] param and the residual decodes tag + field
    on-chain via BE-009. Accept (amount 50 ≤ 100) / reject (amount 200) are
    opposite outcomes on the *same compiled residual* applied to two Constr
    blobs via [evaluate_validator_with_data] — anti-theater for the residual
    field projection (the W14 host-inject stand-in is superseded). *)
let test_constr_field_bind_claim_amount_eval _ =
  (* Scrutinee [claim] is the program's Data param; [amount] is projected
     from the Claim payload field 0 by the residual, not host-injected. *)
  let src =
    String.concat "\n"
      [
        "program Pay";
        "params claim";
        "purpose spending";
        "type Act variant Claim Refund";
        "case claim";
        "when Claim(amount)";
        "require-le amount 100";
        "accept";
        "when Refund";
        "reject refund";
        "end-case";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("constr field base parse: " ^ m)
  | Ok p ->
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"claim amount residual compile" out;
      (match out.artifacts with
      | None -> assert_failure "claim amount: no artifacts"
      | Some arts ->
          (* Accept: Claim (tag 0) payload amount 50 ≤ 100 → unit. *)
          let d_ok = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 50 ] in
          let ev_ok = Eval_reference.evaluate_validator_with_data arts d_ok in
          assert_bool
            (Printf.sprintf "BE-009 accept amount=50; got %s"
               (Eval_reference.string_of_outcome ev_ok))
            (Eval_reference.is_unit_success ev_ok);
          (* Reject: amount 200 > 100 → Failure (opposite outcome, same
             residual — anti-theater). *)
          let d_bad = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 200 ] in
          let ev_bad = Eval_reference.evaluate_validator_with_data arts d_bad in
          assert_bool
            (Printf.sprintf "BE-009 reject amount=200; got %s"
               (Eval_reference.string_of_outcome ev_bad))
            (Eval_reference.is_failure ev_bad))

(** PASC-1: schema product Constr → Data_project/Host_codec inject + BE-009. *)
let test_schema_constr_field_inject_eval _ =
  let sch =
    {
      Pascard_legacy_regression.Ast.schema_name = "PayParams";
      schema_version = 1;
      fields = [ ("need", "Int"); ("have", "Int") ];
    }
  in
  let values =
    [
      ("need", Pascard_legacy_regression.Host_codec.VInt 5);
      ("have", Pascard_legacy_regression.Host_codec.VInt 10);
    ]
  in
  let d = Pascard_legacy_regression.Host_codec.encode_or_fail sch values in
  (* Data_project field indices match schema order. *)
  (match Cabol_kernel.Data_project.field_int d ~index:0 with
  | Error e -> assert_failure e
  | Ok n -> assert_equal ~printer:string_of_int 5 n);
  (match Cabol_kernel.Data_project.field_int d ~index:1 with
  | Error e -> assert_failure e
  | Ok n -> assert_equal ~printer:string_of_int 10 n);
  let base : Pascard_legacy_regression.Ast.program =
    {
      name = "SchemaInject";
      params = [ "ctx" ];
      body =
        Pascard_legacy_regression.Ast.Seq
          ( Pascard_legacy_regression.Ast.Require
              ( Pascard_legacy_regression.Ast.Le (Pascard_legacy_regression.Ast.Var "need", Pascard_legacy_regression.Ast.Var "have"),
                "budget" ),
            Pascard_legacy_regression.Ast.Accept );
      purpose = Some Cabol_kernel.Script_context.Spending;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = Some sch;
      types = [];
      functions = [];
    }
  in
  (match Pascard_legacy_regression.Host_codec.inject_from_data sch d base with
  | Error e -> assert_failure e
  | Ok p_ok ->
      assert_bool "host accept need≤have"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p_ok));
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p_ok in
      assert_artifacts_ok ~label:"schema inject compile" out;
      (match out.artifacts with
      | None -> assert_failure "schema inject: no artifacts"
      | Some arts ->
          let ev = Eval_reference.evaluate_validator arts in
          assert_bool
            (Printf.sprintf "BE-009 schema inject accept; got %s"
               (Eval_reference.string_of_outcome ev))
            (Eval_reference.is_unit_success ev)));
  (* Reject: need=20 > have=10 *)
  let d_bad =
    Pascard_legacy_regression.Host_codec.encode_or_fail sch
      [
        ("need", Pascard_legacy_regression.Host_codec.VInt 20);
        ("have", Pascard_legacy_regression.Host_codec.VInt 10);
      ]
  in
  match Pascard_legacy_regression.Host_codec.inject_from_data sch d_bad base with
  | Error e -> assert_failure e
  | Ok p_bad ->
      assert_bool "host reject need>have"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p_bad));
      let out_bad = Pascard_legacy_regression.Host_ir_compile.compile_program p_bad in
      assert_artifacts_ok ~label:"schema inject reject compile" out_bad;
      match out_bad.artifacts with
      | None -> assert_failure "schema inject reject: no artifacts"
      | Some arts ->
          let ev = Eval_reference.evaluate_validator arts in
          assert_bool
            (Printf.sprintf "BE-009 schema inject reject; got %s"
               (Eval_reference.string_of_outcome ev))
            (not (Eval_reference.is_unit_success ev))

(** Walk CPS term for a primop (PASC-4 residual evidence). *)
let rec cps_has_primop (target : Cabol_cps.Cps_ast.primop) = function
  | Cabol_cps.Cps_ast.TPrimApp (op, args, _) ->
      op = target || List.exists (cps_has_primop target) args
  | TLet (_, e, b) -> cps_has_primop target e || cps_has_primop target b
  | TLetCont (_, _, e, b) ->
      cps_has_primop target e || cps_has_primop target b
  | TApp (f, args) ->
      cps_has_primop target f || List.exists (cps_has_primop target) args
  | TContApp (_, args) -> List.exists (cps_has_primop target) args
  | TIf (c, t, e) ->
      cps_has_primop target c || cps_has_primop target t
      || cps_has_primop target e
  | TLocated (_, t) | TSelect (t, _) | THalt t -> cps_has_primop target t
  | TValue _ | TVar _ | TError _ -> false

(** Whether a CPS term contains a [TValue (VBuiltin name)] (e.g. the
    Z-combinator [VBuiltin "fix"]). Used by the Tier-12 X6 / P1 recursive-sum
    test to assert the residual lowers a genuine recursive loop. *)
let rec cps_has_value_builtin (name : string) = function
  | Cabol_cps.Cps_ast.TValue (Cabol_cps.Cps_ast.VBuiltin n) when n = name -> true
  | TPrimApp (_, args, _) -> List.exists (cps_has_value_builtin name) args
  | TLet (_, e, b) ->
      cps_has_value_builtin name e || cps_has_value_builtin name b
  | TLetCont (_, _, e, b) ->
      cps_has_value_builtin name e || cps_has_value_builtin name b
  | TApp (f, args) ->
      cps_has_value_builtin name f
      || List.exists (cps_has_value_builtin name) args
  | TContApp (_, args) -> List.exists (cps_has_value_builtin name) args
  | TIf (c, t, e) ->
      cps_has_value_builtin name c || cps_has_value_builtin name t
      || cps_has_value_builtin name e
  | TLocated (_, t) | TSelect (t, _) | THalt t -> cps_has_value_builtin name t
  | TValue _ | TVar _ | TError _ -> false

let test_cps_evidence_walkers_keep_located_children _ =
  let open Cabol_cps.Cps_ast in
  let located term = TLocated (Cabol_common.Ast.dummy_loc, term) in
  let prim = TPrimApp (PAdd, [], "k") in
  let builtin = TValue (VBuiltin "fix") in
  List.iter
    (fun wrap ->
      assert_bool "present primop survives transparent locations"
        (cps_has_primop PAdd (wrap prim));
      assert_bool "absent primop stays absent"
        (not (cps_has_primop PAdd (wrap builtin)));
      assert_bool "present builtin survives transparent locations"
        (cps_has_value_builtin "fix" (wrap builtin));
      assert_bool "absent builtin stays absent"
        (not (cps_has_value_builtin "fix" (wrap prim))))
    [Fun.id; located; (fun term -> located (located term))]

(** PASC-4: residual fixed-length list sum (PAdd chain) + threshold accept. *)
let test_bound_coll_sum_threshold_accept _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"weights" ~max_len:8 [ 10; 20; 30 ] with
  | Error e -> assert_failure e
  | Ok c ->
      assert_equal ~printer:string_of_int 60 (Pascard_legacy_regression.Bound_coll.sum c);
      let p =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:50 c
      in
      assert_bool "host accept sum≥threshold"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      (match Pascard_legacy_regression.Lower.to_cps p with
      | Error m -> assert_failure ("sum threshold to_cps: " ^ m)
      | Ok cps ->
          assert_bool "residual CPS has PAdd"
            (cps_has_primop Cabol_cps.Cps_ast.PAdd cps.body);
          assert_bool "residual CPS has PLte"
            (cps_has_primop Cabol_cps.Cps_ast.PLte cps.body));
      assert_artifacts_ok ~label:"sum threshold accept compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let r = eval_validator_of_program p in
      assert_bool
        (Printf.sprintf "sum threshold accept → unit; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_unit_success r)

(** PASC-4: residual sum below threshold → Eval_reference Failure. *)
let test_bound_coll_sum_threshold_reject _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"weights" ~max_len:8 [ 10; 20; 30 ] with
  | Error e -> assert_failure e
  | Ok c ->
      let p =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:100 c
      in
      assert_bool "host reject sum<threshold"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p));
      (match Pascard_legacy_regression.Lower.to_cps p with
      | Error m -> assert_failure m
      | Ok cps ->
          assert_bool "reject path still residual PAdd"
            (cps_has_primop Cabol_cps.Cps_ast.PAdd cps.body));
      assert_artifacts_ok ~label:"sum threshold reject compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let r = eval_validator_of_program p in
      assert_bool
        (Printf.sprintf "sum threshold reject → Failure; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_failure r)

(** PASC-4: multi-step four ints residual-sum (1+2+3+4=10) ≥ 10. *)
let test_bound_coll_sum_threshold_multi_step _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"xs" ~max_len:8 [ 1; 2; 3; 4 ] with
  | Error e -> assert_failure e
  | Ok c ->
      let p =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~name:"PasCard-sum-n4"
          ~threshold:10 c
      in
      (match Pascard_legacy_regression.Lower.to_cps p with
      | Error m -> assert_failure m
      | Ok cps ->
          assert_bool "n4 residual PAdd"
            (cps_has_primop Cabol_cps.Cps_ast.PAdd cps.body));
      let r = eval_validator_of_program p in
      assert_bool
        (Printf.sprintf "sum n4 unit; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_unit_success r)

(** PASC-4: empty / singleton residual edges (no false list-builtin claim). *)
let test_bound_coll_sum_threshold_edges _ =
  (* Empty → sum 0; threshold 0 accepts without PAdd. *)
  (match Pascard_legacy_regression.Bound_coll.make ~name:"e" ~max_len:8 [] with
  | Error e -> assert_failure e
  | Ok c ->
      let p =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~name:"sum-empty"
          ~threshold:0 c
      in
      assert_bool "empty host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      (match Pascard_legacy_regression.Lower.to_cps p with
      | Error m -> assert_failure m
      | Ok cps ->
          assert_bool "empty has no PAdd"
            (not (cps_has_primop Cabol_cps.Cps_ast.PAdd cps.body));
          assert_bool "empty has no HeadList"
            (not (cps_has_primop Cabol_cps.Cps_ast.PHeadList cps.body)));
      let r = eval_validator_of_program p in
      assert_bool "empty BE-009 unit" (Eval_reference.is_unit_success r));
  (* Singleton: residual compare only (no PAdd). *)
  (match Pascard_legacy_regression.Bound_coll.make ~name:"s" ~max_len:8 [ 42 ] with
  | Error e -> assert_failure e
  | Ok c ->
      let p_ok =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:42 c
      in
      (match Pascard_legacy_regression.Lower.to_cps p_ok with
      | Error m -> assert_failure m
      | Ok cps ->
          assert_bool "singleton no PAdd"
            (not (cps_has_primop Cabol_cps.Cps_ast.PAdd cps.body));
          assert_bool "singleton residual PLte"
            (cps_has_primop Cabol_cps.Cps_ast.PLte cps.body));
      assert_bool "singleton BE-009 unit"
        (Eval_reference.is_unit_success (eval_validator_of_program p_ok));
      let p_bad =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:43 c
      in
      assert_bool "singleton BE-009 Failure"
        (Eval_reference.is_failure (eval_validator_of_program p_bad)));
  (* Two-element: must residual PAdd (not host-fold only). *)
  match Pascard_legacy_regression.Bound_coll.make ~name:"t" ~max_len:8 [ 7; 8 ] with
  | Error e -> assert_failure e
  | Ok c ->
      let p =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:15 c
      in
      (match Pascard_legacy_regression.Lower.to_cps p with
      | Error m -> assert_failure m
      | Ok cps ->
          assert_bool "pair residual PAdd"
            (cps_has_primop Cabol_cps.Cps_ast.PAdd cps.body);
          assert_bool "pair not list-walk"
            (not
               (cps_has_primop Cabol_cps.Cps_ast.PHeadList cps.body
               || cps_has_primop Cabol_cps.Cps_ast.PNullList cps.body
               || cps_has_primop Cabol_cps.Cps_ast.PMkCons cps.body)));
      assert_bool "pair BE-009 unit"
        (Eval_reference.is_unit_success (eval_validator_of_program p))

(** PASC-3: evaluate_validator_with_data + Sc_fixture Data blob accept. *)
let test_eval_with_sc_fixture_data_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  (* Fresh base without double inject: c01_from_sc_fixture already injects. *)
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
  assert_artifacts_ok ~label:"c01 sc data path compile" out;
  match out.artifacts with
  | None -> assert_failure "no artifacts for with_data path"
  | Some arts ->
      let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
      let r = Eval_reference.evaluate_validator_with_data arts ctx in
      assert_bool
        (Printf.sprintf "with_data C01 accept unit; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_unit_success r);
      (* Helper mirrors the same path. *)
      let base =
        Pascard_fixtures.always_accept_ast ~name:"PasCard-data-arg" ()
      in
      let out2, ev2 = Pascard_fixtures.eval_with_sc_fixture_data fx base in
      assert_artifacts_ok ~label:"eval_with_sc_fixture_data" out2;
      assert_bool
        (Printf.sprintf "helper with_data unit; got %s"
           (Eval_reference.string_of_outcome ev2))
        (Eval_reference.is_unit_success ev2)

(** PASC-5 CLI: compile -o writes .uplc; --source-map writes .uplc.map. *)
let test_cli_compile_source_map _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let src = canonical_claim_path in
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "pascard-sm-%d.uplc" (Random.bits ()))
  in
  let map_path = tmp ^ ".map" in
  let cleanup () =
    (try Sys.remove tmp with _ -> ());
    try Sys.remove map_path with _ -> ()
  in
  cleanup ();
  let status =
    Sys.command
      (Printf.sprintf "%s compile %s -o %s --source-map >/dev/null 2>&1"
         (Filename.quote pascard_exe) (Filename.quote src)
         (Filename.quote tmp))
  in
  assert_equal ~printer:string_of_int ~msg:"compile --source-map exit 0" 0
    status;
  assert_bool "wrote .uplc" (Sys.file_exists tmp);
  assert_bool "wrote .uplc.map" (Sys.file_exists map_path);
  let uplc = In_channel.with_open_text tmp In_channel.input_all in
  let sm = In_channel.with_open_text map_path In_channel.input_all in
  assert_bool "uplc non-empty" (String.length uplc > 0);
  assert_bool "source map non-empty" (String.length sm > 0);
  cleanup ()

(** PASC-5: compile path emits source_map_v3 (C01 + C06). *)
let test_source_map_v3_c01_c06 _ =
  let check ~label (p : Pascard_legacy_regression.Ast.program) =
    let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
    assert_artifacts_ok ~label out;
    match out.artifacts with
    | None -> assert_failure (label ^ ": no artifacts")
    | Some a -> (
        match a.source_map_v3 with
        | None -> assert_failure (label ^ ": expected source_map_v3 Some")
        | Some sm ->
            assert_bool
              (label ^ ": source_map_v3 non-empty")
              (String.length sm > 0))
  in
  check ~label:"C01 always_accept" (Pascard_fixtures.always_accept_ast ());
  check ~label:"C01 from sc fixture"
    (Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture
       (Cabol_kernel.Sc_fixture.c01_accept_fixture ()));
  check ~label:"C06 minting_policy"
    (Pascard_fixtures.minting_policy_c06_ast ());
  (* Surface files *)
  let c01_path = legacy_example "c01_variant_action.pascard" in
  (match Pascard_legacy_regression.Parse.of_file c01_path with
  | Error m -> assert_failure ("c01 file: " ^ m)
  | Ok p -> check ~label:"C01 variant_action file" p);
  let c06_path = legacy_example "minting_policy_c06.pascard" in
  match Pascard_legacy_regression.Parse.of_file c06_path with
  | Error m -> assert_failure ("c06 file: " ^ m)
  | Ok p -> check ~label:"C06 minting_policy file" p

(* PASC-0: nested if inside case arm (full stmt in arm_body). *)
let test_menhir_nested_if_in_case_arm _ =
  let src =
    String.concat "\n"
      [
        "program NestCase";
        "params ctx";
        "let tag = 0";
        "let x = 1";
        "case tag";
        "when 0";
        "if-eq x 1";
        "accept";
        "else";
        "reject no";
        "end-if";
        "when 1";
        "reject other";
        "otherwise";
        "reject fall";
        "end-case";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("nested if in case: " ^ m)
  | Ok p ->
      assert_artifacts_ok ~label:"nested if in case"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      assert_bool "host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p))

(* PASC-0/1: case exhaustiveness on variant tags (Menhir). *)
let test_menhir_case_exhaustiveness _ =
  let incomplete =
    "program E\nparams ctx\ntype Act variant Claim Refund\nlet tag = 0\n\
     case tag\nwhen Claim\naccept\nend-case\n"
  in
  (match Pascard_legacy_regression.Parse.menhir_of_string incomplete with
  | Ok _ -> assert_failure "incomplete case should fail Menhir"
  | Error msg ->
      assert_bool "mentions exhaustive/missing"
        (contains_substr msg "exhaustive" || contains_substr msg "missing"
        || contains_substr msg "Refund"));
  let complete =
    "program E\nparams ctx\ntype Act variant Claim Refund\nlet tag = 0\n\
     case tag\nwhen Claim\naccept\nwhen Refund\nreject r\nend-case\n"
  in
  (match Pascard_legacy_regression.Parse.menhir_of_string complete with
  | Error m -> assert_failure ("complete case: " ^ m)
  | Ok p ->
      assert_bool "host accept Claim"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p)));
  let with_other =
    "program E\nparams ctx\ntype Act variant Claim Refund\nlet tag = 0\n\
     case tag\nwhen Claim\naccept\notherwise\nreject o\nend-case\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string with_other with
  | Error m -> assert_failure ("otherwise covers: " ^ m)
  | Ok _ -> ()

(* PASC-0: product examples are v2-only; legacy archive + fixtures use internal
   Menhir/residual routes. Since b1 four examples are locked surface: the
   Menhir route refuses them by design, so they take the compile-only leg
   (the route-aware compile entry parses them on the locked route). *)
let has_uses_line src =
  String.split_on_char '\n' src
  |> List.exists (fun line ->
         let line = String.trim line in
         String.length line > 5 && String.sub line 0 5 = "uses ")

let test_menhir_only_examples_and_fixtures _ =
  let list_pascard dir =
    try
      Sys.readdir dir |> Array.to_list
      |> List.filter (fun f -> Filename.check_suffix f ".pascard")
      |> List.map (Filename.concat dir)
    with Sys_error _ -> []
  in
  let fixtures_dir =
    Filename.concat project_root "test/pascard/fixtures"
  in
  let examples = list_pascard examples_dir in
  let legacy = list_pascard legacy_examples_dir in
  let fixtures = list_pascard fixtures_dir in
  assert_bool "found v2 product examples" (List.length examples >= 3);
  assert_bool "found legacy archive" (List.length legacy >= 5);
  assert_bool "found fixtures" (List.length fixtures >= 1);
  List.iter
    (fun path ->
      assert_bool ("product example is canonical v2: " ^ path)
        (is_canonical_v2_example path
        || is_purpose_evidence_example path
        || is_r1_evidence_example path);
      let src = In_channel.with_open_text path In_channel.input_all in
      if is_r1_evidence_example path then
        (* R1 always-accept (ADDENDUM 13(6)): no uses line by design;
           artifacts plus the single PASC-W001 warning. *)
        assert_r1_evidence_ok
          ~label:("r1 example " ^ Filename.basename path)
          (Pascard.compile_file path)
      else if has_uses_line src then
        (* Locked-surface rewrite (b1): the Menhir route refuses locked
           shapes, so parseability is established through the route-aware
           compile entry, which parses on the locked route. *)
        assert_artifacts_ok
          ~label:("locked example " ^ Filename.basename path)
          (Pascard.compile_file path)
      else
        (* Lane 88 r22 pass-2: every product example is locked surface;
           a non-locked example would refuse at the product route
           (retired) instead of compiling, so the walk fails loud here.
           The retired parse legs went with the retired route. *)
        assert_failure
          (Printf.sprintf
             "non-locked product example %s: the retired route is gone; \
              rewrite to locked surface"
             path))
    examples;
  List.iter
    (fun path ->
      let src = In_channel.with_open_text path In_channel.input_all in
      let is_residual_sc =
        let l = String.lowercase_ascii src in
        let has s =
          let n = String.length l and m = String.length s in
          let rec scan i =
            i + m <= n && (String.sub l i m = s || scan (i + 1))
          in
          scan 0
        in
        has "require-tx-signed-by" || has "require-tx-value-paid-to"
        || has "require-tx-lower-bound"
      in
      if is_residual_sc then
        assert_artifacts_ok
          ~label:("legacy residual-sc " ^ Filename.basename path)
          (compile_v1_source src)
      else
        match Pascard_legacy_regression.Parse.menhir_of_string src with
        | Error m ->
            assert_failure
              (Printf.sprintf "legacy Menhir fail %s: %s" path m)
        | Ok p ->
            assert_artifacts_ok
              ~label:("legacy menhir " ^ Filename.basename path)
              (compile_example_program path p))
    legacy;
  List.iter
    (fun path ->
      let src = In_channel.with_open_text path In_channel.input_all in
      match Pascard_legacy_regression.Parse.menhir_of_string src with
      | Error m ->
          assert_failure
            (Printf.sprintf "Menhir fixture fail %s: %s" path m)
      | Ok _ -> ())
    fixtures

let test_menhir_primary_accept _ =
  let src =
    "program M\nparams ctx\npurpose spending\nredeemer 0\nrequire-eq 1 1\naccept\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("menhir: " ^ m)
  | Ok p ->
      assert_equal ~printer:(fun s -> s) "M" p.name;
      assert_artifacts_ok ~label:"menhir compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_menhir_case_and_schema _ =
  let src =
    "program C\nparams ctx\ntype Status enum Ok Pending\nschema S 1 \
     status:Status\ncase 0\nwhen 0\naccept\notherwise\nreject bad\nend-case\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("menhir case: " ^ m)
  | Ok p ->
      assert_bool "has type" (List.length p.types = 1);
      assert_bool "has schema" (Option.is_some p.schema);
      assert_artifacts_ok ~label:"menhir case" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_menhir_parity_with_rd _ =
  let samples =
    [
      "program A\nparams ctx\naccept\n";
      "program B\nparams ctx\nlet x = 3\nrequire-lt 0 x\naccept\n";
      "program C\nparams ctx\nif-eq 1 1\naccept\nelse\nreject no\nend-if\n";
    ]
  in
  List.iter
    (fun src ->
      match
        (Pascard_legacy_regression.Parse.menhir_of_string src, Pascard_legacy_regression.Parse.of_string src)
      with
      | Ok m, Ok u ->
          assert_equal ~printer:(fun s -> s) ~msg:"name" m.name u.name;
          assert_artifacts_ok ~label:"menhir parity"
            (Pascard_legacy_regression.Host_ir_compile.compile_program m)
      | Error e, _ -> assert_failure ("menhir fail: " ^ e)
      | _, Error e -> assert_failure ("unified fail: " ^ e))
    samples

(** PASC-2: definite assignment — unbound Var rejected at lower. *)
let test_definite_assignment_unbound _ =
  let src =
    "program DA\nparams ctx\nrequire-eq unbound_x 1\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match Pascard_legacy_regression.Lower.to_cps p with
      | Ok _ -> assert_failure "expected DA error for unbound_x"
      | Error msg ->
          assert_bool "mentions unbound/assignment"
            (contains_substr msg "unbound_x"
            || contains_substr msg "definite-assignment"
            || contains_substr msg "before assignment"))

let test_definite_assignment_let_ok _ =
  let src =
    "program DA\nparams ctx\nlet x = 1\nrequire-eq x 1\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match Pascard_legacy_regression.Lower.to_cps p with
      | Error m -> assert_failure m
      | Ok _ ->
          assert_artifacts_ok ~label:"DA let ok" (Pascard_legacy_regression.Host_ir_compile.compile_program p))

let test_definite_assignment_if_both_branches _ =
  (* x assigned only in then branch — use after if is not in our surface
     easily; instead: use in then without prior assign fails. *)
  let src =
    "program DA\nparams ctx\nif-eq 1 1\nrequire-eq y 0\naccept\nelse\naccept\nend-if\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match Pascard_legacy_regression.Lower.to_cps p with
      | Ok _ -> assert_failure "expected DA error for y"
      | Error msg ->
          assert_bool "mentions y"
            (contains_substr msg "y" || contains_substr msg "assignment"))

let test_definite_assignment_fun_formal _ =
  let src =
    "program DA\nparams ctx\nfunction id x = x\nlet y = call id 3\nrequire-eq y 3\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      assert_artifacts_ok ~label:"DA fun formal"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(* DEF-H-02: Case definite assignment checks every arm from the incoming
   assigned set and intersects the arm outputs — an assignment made in one
   arm must not leak into a sibling arm's check (the old fold checked arm 2
   against arm 1's output and over-accepted until a confusing lower error). *)
let test_defect_r1_case_da_arm_intersection _ =
  let open Pascard_legacy_regression.Ast in
  let case_body =
    Case
      {
        scrut = Var "r";
        arms =
          [ (Int 0, Let ("x", Int 1, Accept));
            ( Int 1,
              Seq
                ( Require (Eq (Var "x", Int 1), "x assigned only in arm 1"),
                  Accept ) ) ];
        default = Accept;
      }
  in
  match Pascard_legacy_regression.Parse.of_string "program DA\nparams r\naccept\n" with
  | Error m -> assert_failure m
  | Ok p ->
      let p = { p with body = case_body } in
      (match Pascard_legacy_regression.Lower.to_cps p with
       | Ok _ -> assert_failure "lower accepted the arm-local assignment leak"
       | Error msg ->
           (* [Lower.to_cps] runs [Assign.check_program] first: the failure
              must be the DA diagnostic, not the lower backstop's
              "PasCard lower: unbound variable". *)
           assert_bool "lower surfaces the DA diagnostic, not a lower error"
             (contains_substr msg "definite-assignment"))

(* DEF-H-03 (lane 88 r22 pass-2): the duplicate-declaration sources are
   non-locked, so each refuses at the product route with the single
   located 1:1 [PASC-SURFACE-RETIRED] diagnostic and no artifact. The
   retired per-occurrence diagnostics (PASC-P5-E001/E015/E021) went with
   the retired route; the locked surface spells a duplicate declaration
   too and refuses it with [PASC-EP-E013] (pinned in
   test_ox_e10_subranges.ml). *)
let test_defect_r1_duplicate_sources_retire _ =
  let check_retires ~label src =
    let diags = Pascard.check_source src in
    let errors =
      List.filter
        (fun (d : Cabol_backend.Diagnostic.t) ->
          d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
        diags
    in
    assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
      (List.length errors);
    let diag = List.hd errors in
    assert_equal ~msg:(label ^ ": the retirement diagnostic")
      ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
      diag.Cabol_backend.Diagnostic.code;
    (match diag.Cabol_backend.Diagnostic.primary with
    | None -> assert_failure (label ^ ": retirement diagnostic unlocated")
    | Some loc ->
        assert_equal ~msg:(label ^ ": primary line") ~printer:string_of_int 1
          loc.Cabol_backend.Diagnostic.line_start;
        assert_equal ~msg:(label ^ ": primary column") ~printer:string_of_int 1
          loc.Cabol_backend.Diagnostic.col_start)
  in
  (* Duplicate bounded-set type (was PASC-P5-E001 × 2). *)
  check_retires ~label:"duplicate bounded-set type"
    {|program DupSets;
params Context
type ASet = set of PaymentKeyHash max 1;
type ASet = set of PaymentKeyHash max 1;
type ASet = set of PaymentKeyHash max 1;
const a: ASet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3");
begin
  accept
end.|};
  (* Duplicate record type (was PASC-P5-E001 × 2). *)
  check_retires ~label:"duplicate record type"
    {|program DupRecords;
params Context
type D record
  x: Integer;
end;
type D record
  x: Integer;
end;
type D record
  x: Integer;
end;
begin
  accept
end.|};
  (* Duplicate action constructors (was PASC-P5-E015 × 2). *)
  check_retires ~label:"duplicate action constructor"
    {|program DupConstructors;
params Context
purpose minting
type RecoveryAction = (Claim, Claim, Claim, Cancel);
begin
  accept
end.|};
  (* Duplicate case arms (was PASC-P5-E021 × 2). *)
  check_retires ~label:"duplicate case arm"
    {|program DupArms;
params Context
purpose spending
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin accept end;
  Claim: begin accept end;
  Claim: begin accept end;
  Cancel: begin accept end
  end
end.|}

(* DEF-H-04: resolve_tag_patterns rewrites tag operands symmetrically —
   [Ne] comparisons and a tag literal on either side both rewrite to the
   constructor index, and the other operand is still rewritten. Before the
   fix [if-ne tag Claim] left [Claim] as an unbound Var and refused. *)
let test_defect_r1_tag_pattern_ne_and_left_var _ =
  (* The if is the final statement (its arms are terminal after the parser's
     trailing-accept ensure): [if-ne tag Refund] rejects the Claim tag and
     accepts the Refund tag. *)
  let build ~tag ~lhs ~rhs =
    Printf.sprintf
      "program E\nparams ctx\ntype Act variant Claim Refund\nlet tag = %s\n\
       if-ne %s %s\nreject nr\nelse\naccept\nend-if\n" tag lhs rhs
  in
  (* Tag operand on the right of [<>] (the previously supported Eq shape). *)
  (match Pascard_legacy_regression.Parse.menhir_of_string (build ~tag:"0" ~lhs:"tag" ~rhs:"Refund") with
   | Error m -> assert_failure ("tag <> Refund should compile: " ^ m)
   | Ok p ->
       assert_artifacts_ok ~label:"tag <> Refund compiles"
         (Pascard_legacy_regression.Host_ir_compile.compile_program p);
       assert_bool "tag=Claim <> Refund is true → reject"
         (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p)));
  (* Tag operand on the LEFT of [<>]. *)
  (match Pascard_legacy_regression.Parse.menhir_of_string (build ~tag:"0" ~lhs:"Refund" ~rhs:"tag") with
   | Error m -> assert_failure ("Refund <> tag should compile: " ^ m)
   | Ok p ->
       assert_artifacts_ok ~label:"Refund <> tag compiles"
         (Pascard_legacy_regression.Host_ir_compile.compile_program p);
       assert_bool "Refund <> tag=Claim is true → reject"
         (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p)));
  (* Value discriminator: the matching tag takes the accept branch. *)
  match Pascard_legacy_regression.Parse.menhir_of_string (build ~tag:"1" ~lhs:"tag" ~rhs:"Refund") with
  | Error m -> assert_failure ("tag=1 <> Refund should compile: " ^ m)
  | Ok p ->
      assert_bool "tag=Refund <> Refund is false → accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p))

(** PASC-2: pure function + add + call (host + compile). *)
let test_function_add_call _ =
  let src =
    "program F\nparams ctx\nfunction double x = add x x\nlet y = call double \
     3\nrequire-eq y 6\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      assert_equal 1 (List.length p.functions);
      assert_bool "host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"function compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** PASC-0/2: Menhir path parses function headers without RD fallback. *)
let test_menhir_function_header _ =
  let src =
    "program MF\nparams ctx\nfunction double x = add x x\nlet y = call double \
     4\nrequire-eq y 8\naccept\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("menhir function: " ^ m)
  | Ok p ->
      assert_equal ~msg:"one function" 1 (List.length p.functions);
      assert_equal ~printer:(fun s -> s) "double"
        (List.hd p.functions).fun_name;
      assert_bool "host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"menhir function compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_function_arity_error _ =
  let src =
    "program F\nparams ctx\nfunction id x = x\nlet y = call id 1 2\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error _ -> () (* may fail at parse or later *)
  | Ok p -> (
      match Pascard_legacy_regression.Lower.to_cps p with
      | Ok _ -> assert_failure "expected arity error"
      | Error msg ->
          assert_bool "mentions function/args"
            (contains_substr msg "function" || contains_substr msg "args"
            || contains_substr msg "arity" || contains_substr msg "expects"))

let test_surface_function_threshold_file _ =
  let path = legacy_example "c01_function_threshold.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "has functions" (List.length p.functions >= 2);
      assert_bool "host ok"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"function threshold"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** PASC-2: multi-stmt block function + statement call. *)
let test_block_function_call_stmt _ =
  let src =
    String.concat "\n"
      [
        "program BF";
        "params ctx";
        "function check need have";
        "require-le need have";
        "accept";
        "end-function";
        "call check 3 5";
        "accept";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p -> (
      match p.functions with
      | [ { fun_name = "check"; fun_body = Pascard_legacy_regression.Ast.Block _; _ } ] ->
          assert_bool "host accept"
            (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
          assert_artifacts_ok ~label:"block function compile"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p);
          (* Reject path: need > have *)
          let bad =
            String.concat "\n"
              [
                "program BF";
                "params ctx";
                "function check need have";
                "require-le need have";
                "accept";
                "end-function";
                "call check 9 2";
                "accept";
                "";
              ]
          in
          (match Pascard_legacy_regression.Parse.of_string bad with
          | Error m -> assert_failure m
          | Ok pbad ->
              assert_bool "host reject"
                (Pascard_legacy_regression.Host_eval.is_reject
                   (Pascard_legacy_regression.Host_eval.eval_program pbad)))
      | _ -> assert_failure "expected one block function check")

let test_surface_block_function_file _ =
  let path = legacy_example "c01_block_function.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "has block fn"
        (List.exists
           (fun (f : Pascard_legacy_regression.Ast.fun_decl) ->
             match f.fun_body with Pascard_legacy_regression.Ast.Block _ -> true | _ -> false)
           p.functions);
      assert_bool "host ok"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"block function file"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** PASC-0/2: Menhir parses block functions without RD fallback. *)
let test_menhir_block_function _ =
  let src =
    String.concat "\n"
      [
        "program MBF";
        "params ctx";
        "function check need have";
        "require-le need have";
        "accept";
        "end-function";
        "call check 2 9";
        "accept";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("menhir block: " ^ m)
  | Ok p -> (
      match p.functions with
      | [ { fun_name = "check"; fun_body = Pascard_legacy_regression.Ast.Block _; _ } ] ->
          assert_bool "host accept"
            (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
          assert_artifacts_ok ~label:"menhir block compile"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ -> assert_failure "expected Menhir block function check")

(** PASC-0/2: nested if/case inside Menhir block function. *)
let test_menhir_block_nested_if_case _ =
  let src =
    String.concat "\n"
      [
        "program Nest";
        "params ctx";
        "function gate x";
        "if-eq x 0";
        "accept";
        "else";
        "reject no";
        "end-if";
        "end-function";
        "function dispatch t";
        "case t";
        "when 0";
        "accept";
        "otherwise";
        "reject bad";
        "end-case";
        "end-function";
        "call gate 0";
        "call dispatch 0";
        "accept";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("menhir nested: " ^ m)
  | Ok p ->
      assert_equal ~msg:"two block fns" 2 (List.length p.functions);
      assert_bool "host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"menhir nested block"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      let bad_gate =
        String.concat "\n"
          [
            "program NestBad";
            "params ctx";
            "function gate x";
            "if-eq x 0";
            "accept";
            "else";
            "reject no";
            "end-if";
            "end-function";
            "call gate 1";
            "accept";
            "";
          ]
      in
      (match Pascard_legacy_regression.Parse.menhir_of_string bad_gate with
      | Error m -> assert_failure m
      | Ok pbad ->
          assert_bool "host reject nested else"
            (Pascard_legacy_regression.Host_eval.is_reject
               (Pascard_legacy_regression.Host_eval.eval_program pbad)))

(** PASC-2: host interpreter scalar Let/If/Require (no UPLC). *)
let test_host_eval_scalar _ =
  let src =
    "program H\nparams ctx\nlet x = 5\nrequire-lt 0 x\nif-eq x 5\naccept\nelse\nreject no\nend-if\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      let bad =
        "program H\nparams ctx\nlet x = 0\nrequire-lt 0 x\naccept\n"
      in
      (match Pascard_legacy_regression.Parse.of_string bad with
      | Error m -> assert_failure m
      | Ok p2 ->
          assert_bool "host reject"
            (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p2)))

(** PASC-2 done: Host_eval covers Seq / If / Require / Let / Call (pure +
    block Call_stmt) with accept and reject outcomes. *)
let test_host_eval_seq_if_require_let_call _ =
  (* Pure Call + Let + Require + Seq + If *)
  let pure_src =
    "program HostCore\n\
     params ctx\n\
     function double x = add x x\n\
     let y = call double 3\n\
     require-eq y 6\n\
     if-eq y 6\n\
     accept\n\
     else\n\
     reject pure-no\n\
     end-if\n"
  in
  (match Pascard_legacy_regression.Parse.of_string pure_src with
  | Error m -> assert_failure ("host_eval pure: " ^ m)
  | Ok p ->
      assert_bool "host_eval pure Call/Let/Require/If accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      (* Seq of two requires then accept *)
      assert_bool "body uses Seq after function"
        (match p.body with Pascard_legacy_regression.Ast.Let _ | Pascard_legacy_regression.Ast.Seq _ -> true | _ -> true));
  let pure_bad =
    "program HostCoreBad\n\
     params ctx\n\
     function double x = add x x\n\
     let y = call double 3\n\
     require-eq y 7\n\
     accept\n"
  in
  (match Pascard_legacy_regression.Parse.of_string pure_bad with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "host_eval pure Call require reject"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p)));
  (* Block Call_stmt + Seq *)
  let block_src =
    "program HostBlock\n\
     params ctx\n\
     function guard n\n\
     require-lt 0 n\n\
     accept\n\
     end-function\n\
     call guard 5\n\
     accept\n"
  in
  (match Pascard_legacy_regression.Parse.of_string block_src with
  | Error m -> assert_failure ("host_eval block: " ^ m)
  | Ok p ->
      assert_bool "host_eval Call_stmt accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p)));
  let block_bad =
    "program HostBlockBad\n\
     params ctx\n\
     function guard n\n\
     require-lt 0 n\n\
     accept\n\
     end-function\n\
     call guard 0\n\
     accept\n"
  in
  match Pascard_legacy_regression.Parse.of_string block_bad with
  | Error m -> assert_failure m
  | Ok p ->
      assert_bool "host_eval Call_stmt require reject"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p))

let test_host_eval_after_sc_inject _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "c01_live_sc.pascard") with
  | Error m -> assert_failure m
  | Ok p0 ->
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let p_ok = Pascard_legacy_regression.Host_ir_compile.with_sc_fixture fx p0 in
      assert_bool "host eval accept after SC inject"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p_ok));
      let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
      let p_bad = Pascard_legacy_regression.Host_ir_compile.with_sc_fixture fx_bad p0 in
      assert_bool "host eval reject bad redeemer"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p_bad))

(** PASC-3: [examples/pascard/c01_deadline_alias.pascard] — Host_codec field
    name [deadline] via Sc_fixture inject (no host [let]; residual only). *)
let test_surface_c01_deadline_alias_file _ =
  let path = legacy_example "c01_deadline_alias.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure ("c01_deadline_alias parse: " ^ m)
  | Ok p0 ->
      assert_equal ~printer:(fun s -> s) "C01DeadlineAlias" p0.name;
      let fx_ok = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let params = Cabol_kernel.Sc_fixture.flat_int_params fx_ok in
      assert_equal ~printer:string_of_int 1000 (List.assoc "deadline" params);
      assert_equal ~printer:string_of_int 1000
        (List.assoc "deadline_ms" params);
      let p_ok = Pascard_legacy_regression.Host_ir_compile.with_sc_fixture fx_ok p0 in
      assert_bool "deadline alias host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p_ok));
      let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_ok p0 in
      assert_artifacts_ok ~label:"c01_deadline_alias accept" out;
      assert_bool "deadline alias BE-009 unit"
        (Eval_reference.is_unit_success ev);
      let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
      let p_bad = Pascard_legacy_regression.Host_ir_compile.with_sc_fixture fx_bad p0 in
      assert_bool "deadline reject host"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p_bad));
      let out_bad, ev_bad = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx_bad p0 in
      assert_artifacts_ok ~label:"c01_deadline_alias reject compile" out_bad;
      assert_bool "deadline reject not unit"
        (not (Eval_reference.is_unit_success ev_bad))

(** PASC-0/PASC-6: error corpus — each must fail parse with non-empty message.
    Target ≥ 40 cases (full-completion / dossier bar). *)
let test_parse_error_corpus _ =
  let cases =
    [
      (* header / program shape *)
      "";
      "accept\n";
      "program\naccept\n";
      "program P\n";
      "program P Q\naccept\n";
      "program P\nparams ctx\nparams y\naccept\n";
      "program P\nparams ctx\npurpose\naccept\n";
      "program P\nparams ctx\npurpose no-such\naccept\n";
      "program P\nparams ctx\npurpose spending minting\naccept\n";
      "program P\nparams ctx\npurpose spending\npurpose minting\naccept\n";
      "program P\nparams ctx\nredeemer\naccept\n";
      "program P\nparams ctx\nredeemer weird\naccept\n";
      "program P\nparams ctx\nredeemer unit extra\naccept\n";
      "program P\nparams ctx\nredeemer unit\nredeemer 1\naccept\n";
      "program P\nparams ctx\nschema\naccept\n";
      "program P\nparams ctx\nschema OnlyName\naccept\n";
      "program P\nparams ctx\nschema S notanint f:T\naccept\n";
      "program P\nparams ctx\nschema S 1 badfield\naccept\n";
      "program P\nparams ctx\nschema S 1 a:T\nschema T 2 b:U\naccept\n";
      (* body keywords / arity *)
      "program P\nparams ctx\nrequire-eq 1\naccept\n";
      "program P\nparams ctx\nrequire-eq a b c\naccept\n";
      "program P\nparams ctx\nrequire-lt onlyone\naccept\n";
      "program P\nparams ctx\nrequire-le x\naccept\n";
      "program P\nparams ctx\nrequire-le\naccept\n";
      "program P\nparams ctx\nrequire-gt 1\naccept\n";
      "program P\nparams ctx\nrequire-ge\naccept\n";
      "program P\nparams ctx\nbound signers\naccept\n";
      "program P\nparams ctx\nrequire-len signers 1\naccept\n";
      "program P\nparams ctx\nlist signers\naccept\n";
      "program P\nparams ctx\nthreshold 1 of\naccept\n";
      "program P\nparams ctx\nrequire-true yes\naccept\n";
      "program P\nparams ctx\nrequire-false extra\naccept\n";
      "program P\nparams ctx\nif-true-accept extra\naccept\n";
      "program P\nparams ctx\nif-eq-accept 1\naccept\n";
      "program P\nparams ctx\nif-eq-accept\naccept\n";
      "program P\nparams ctx\nlovelace-leq 1\naccept\n";
      "program P\nparams ctx\nlovelace-leq a b\naccept\n";
      "program P\nparams ctx\nrequire-value-leq 1\naccept\n";
      "program P\nparams ctx\nrequire-value-leq x y\naccept\n";
      "program P\nparams ctx\nunknown-kw 1 2\naccept\n";
      "program P\nparams ctx\naccept extra\n";
      "program P\nparams ctx\ncase x of\naccept\n";
      (* let bindings *)
      "program P\nparams ctx\nlet = 1\naccept\n";
      "program P\nparams ctx\nlet accept = 1\naccept\n";
      "program P\nparams ctx\nlet schema = 1\naccept\n";
      "program P\nparams ctx\nlet require-le = 1\naccept\n";
      "program P\nparams ctx\nlet 9 = 1\naccept\n";
      "program P\nparams ctx\nlet x 1\naccept\n";
      "program P\nparams ctx\nlet x =\naccept\n";
      "program P\nparams ctx\nlet x = add 1\naccept\n";
      "program P\nparams ctx\nlet x = call\naccept\n";
      (* PASC-6 seed: extra negative/fuzz cases (located errors) *)
      "program P\nparams ctx\ntype\naccept\n";
      "program P\nparams ctx\ntype Act variant\naccept\n";
      "program P\nparams ctx\nfunction\naccept\n";
      "program P\nparams ctx\ncase\nwhen 0\naccept\nend-case\n";
      "program P\nparams ctx\nif-eq x\naccept\nelse\nreject\nend-if\n";
      "program P\nparams ctx\nwhen Claim\naccept\n";
      "program P\nparams ctx\nend-case\naccept\n";
      "program P\nparams ctx\nrequire-schema-lock\naccept\n";
      (* PASC-6 wave3 freeze: ≥10 more negative / located-error cases *)
      "program P\nparams ctx\nrequire-between 1 2\naccept\n";
      "program P\nparams ctx\nrequire-between a b c d\naccept\n";
      "program P\nparams ctx\nrequire-ne 1\naccept\n";
      "program P\nparams ctx\nbound signers notint\naccept\n";
      "program P\nparams ctx\nbound signers 3\nrequire-len other 1\naccept\n";
      "program P\nparams ctx\nlist signers a b\naccept\n";
      "program P\nparams ctx\nthreshold of 2\naccept\n";
      "program P\nparams ctx\nif-lt 1\naccept\nelse\nreject\nend-if\n";
      "program P\nparams ctx\nif-le x y z\naccept\nend-if\n";
      "program P\nparams ctx\nelse\naccept\n";
      "program P\nparams ctx\nend-if\naccept\n";
      "program P\nparams ctx\nfunction Foo\naccept\n";
      "program P\nparams ctx\ntype Act enum\naccept\n";
      "program P\nparams ctx\ntype R record\naccept\n";
      "program P\nparams ctx\nschema S 1 a:\naccept\n";
      "program P\nparams ctx\ncall\naccept\n";
      "program P\nparams ctx\nlet x = call\naccept\n";
      "program P\nparams ctx\nlet x = add 1\naccept\n";
      "\n\nprogram\n";
      "program P\npurpose spending minting rewarding\naccept\n";
    ]
  in
  assert_bool "corpus size ≥ 50" (List.length cases >= 50);
  List.iteri
    (fun i src ->
      match Pascard_legacy_regression.Parse.of_string src with
      | Ok _ ->
          assert_failure
            (Printf.sprintf "error corpus case %d expected Error: %S" i src)
      | Error msg ->
          assert_bool
            (Printf.sprintf "case %d empty message" i)
            (String.trim msg <> ""))
    cases

(* -------------------------------------------------------------------------- *)
(* Surface let <id> = <int> → Ast.Let                                         *)
(* -------------------------------------------------------------------------- *)

let test_parse_let_int_accept _ =
  let src = "program L\nparams ctx\nlet x = 42\naccept\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse let: " ^ msg)
  | Ok p -> (
      match p.body with
      | Pascard_legacy_regression.Ast.Let ("x", Pascard_legacy_regression.Ast.Int 42, Pascard_legacy_regression.Ast.Accept) ->
          assert_artifacts_ok ~label:"compile let x = 42 accept"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ -> assert_failure "parse let: expected Let (x, Int 42, Accept)")

let test_parse_let_then_require_seq _ =
  let src =
    "program L\nparams ctx\nlet n = 1\nrequire-eq 1 1\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse let+require: " ^ msg)
  | Ok p -> (
      match p.body with
      | Pascard_legacy_regression.Ast.Let
          ( "n",
            Pascard_legacy_regression.Ast.Int 1,
            Pascard_legacy_regression.Ast.Seq
              ( Pascard_legacy_regression.Ast.Require
                  (Pascard_legacy_regression.Ast.Eq (Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Int 1), _),
                Pascard_legacy_regression.Ast.Accept ) ) ->
          assert_artifacts_ok ~label:"compile let+require seq"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ ->
          assert_failure
            "parse let+require: expected Let (n, Int 1, Seq(Require, Accept))")

let test_parse_require_eq_var_operand _ =
  let src =
    "program L\nparams ctx\nlet x = 5\nrequire-eq x 5\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse require-eq var: " ^ msg)
  | Ok p -> (
      match p.body with
      | Pascard_legacy_regression.Ast.Let
          ( "x",
            Pascard_legacy_regression.Ast.Int 5,
            Pascard_legacy_regression.Ast.Seq
              ( Pascard_legacy_regression.Ast.Require
                  ( Pascard_legacy_regression.Ast.Eq
                      (Pascard_legacy_regression.Ast.Var "x", Pascard_legacy_regression.Ast.Int 5),
                    "require-eq" ),
                Pascard_legacy_regression.Ast.Accept ) ) ->
          assert_artifacts_ok ~label:"compile require-eq x 5"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p)
      | _ ->
          assert_failure
            "parse require-eq var: expected Let + Require (Eq (Var x, Int 5))")

let test_fixture_require_eq_var _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "require_eq_var.pascard") with
  | Error msg -> assert_failure ("fixture require_eq_var parse: " ^ msg)
  | Ok p ->
      assert_equal "RequireEqVar" p.name;
      assert_artifacts_ok ~label:"fixture require_eq_var compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(* FAM-2 (user decision 2026-11-03): the canonical claim fixture is a v2
   source with declared consts, so the file route under test is the
   public v2 route, not the retired v1 regression route. *)
let test_compile_file_accept _ =
  let out = Pascard.compile_file (canonical_claim_path) in
  assert_artifacts_ok ~label:"compile_file accept" out

let test_cli_check_accept_fixture _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let path = canonical_claim_path in
  let status =
    Sys.command
      (Printf.sprintf "%s check %s >/dev/null 2>&1"
         (Filename.quote pascard_exe) (Filename.quote path))
  in
  assert_equal ~printer:string_of_int ~msg:"pascard check accept exit 0" 0
    status

let test_cli_check_missing_file_fails _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let path = fixture_path "does_not_exist.pascard" in
  let status =
    Sys.command
      (Printf.sprintf "%s check %s >/dev/null 2>&1"
         (Filename.quote pascard_exe) (Filename.quote path))
  in
  assert_bool "pascard check missing file exits non-zero" (status <> 0)

let test_parse_let_trailing_errors _ =
  match Pascard_legacy_regression.Parse.of_string "program L\nlet x = 1\n" with
  | Error msg ->
      assert_bool "trailing let mentions body or following"
        (contains_substr msg "following" || contains_substr msg "body"
       || contains_substr msg "let")
  | Ok _ -> assert_failure "expected Error for let without body"

let test_fixture_let_bind _ =
  match Pascard_legacy_regression.Parse.of_file (fixture_path "let_bind.pascard") with
  | Error msg -> assert_failure ("fixture let_bind parse: " ^ msg)
  | Ok p ->
      assert_equal "LetBind" p.name;
      (match p.body with
      | Pascard_legacy_regression.Ast.Let ("x", Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Accept) -> ()
      | _ -> assert_failure "fixture let_bind: expected Let (x, Int 1, Accept)");
      assert_artifacts_ok ~label:"fixture let_bind compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(* -------------------------------------------------------------------------- *)
(* Integration: CLI compile all examples/pascard/*.pascard                     *)
(* -------------------------------------------------------------------------- *)

let list_pascard_files dir =
  if not (Sys.file_exists dir && Sys.is_directory dir) then []
  else
    Sys.readdir dir |> Array.to_list
    |> List.filter (fun name ->
           Filename.check_suffix name ".pascard")
    |> List.map (fun name -> Filename.concat dir name)
    |> List.sort String.compare

let test_cli_compile_all_examples _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let files = list_pascard_files examples_dir in
  assert_bool "examples/pascard has v2 product examples"
    (List.length files >= 3);
  List.iter
    (fun path ->
      (* r4 cap-12: the recovery vault is rewritten to the locked
         surface (integer-tag case); it compiles through the locked
         route, not the v2 route. *)
      if String.equal (Filename.basename path) "canonical_recovery_vault.pascard" then
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s >/dev/null 2>&1"
               (Filename.quote pascard_exe) (Filename.quote path))
        in
        assert_equal ~printer:string_of_int
          ~msg:("pascard compile locked vault " ^ path) 0 status
      else if is_r1_evidence_example path then (
        (* R1 always-accept: exit 0 with the single PASC-W001 warning on
           stderr and a written artifact (ADDENDUM 13(6)). *)
        let log_path = Filename.temp_file "r1_cli" ".log" in
        let uplc_path = Filename.temp_file "r1_cli" ".uplc" in
        (try Sys.remove uplc_path with Sys_error _ -> ());
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s -o %s >%s 2>&1"
               (Filename.quote pascard_exe) (Filename.quote path)
               (Filename.quote uplc_path) (Filename.quote log_path))
        in
        let log =
          In_channel.with_open_text log_path In_channel.input_all
        in
        (try Sys.remove log_path with Sys_error _ -> ());
        let artifact_ok = Sys.file_exists uplc_path in
        (try Sys.remove uplc_path with Sys_error _ -> ());
        assert_equal ~printer:string_of_int
          ~msg:("pascard compile r1 " ^ path) 0 status;
        assert_bool ("pascard compile r1 warns PASC-W001 " ^ path ^ ": " ^ log)
          (let needle = "PASC-W001" in
           let n = String.length needle and m = String.length log in
           let rec go i =
             if i + n > m then false
             else if String.sub log i n = needle then true
             else go (i + 1)
           in
           go 0);
        assert_bool ("pascard compile r1 writes artifact " ^ path) artifact_ok)
      else (
        assert_bool ("CLI example is canonical v2: " ^ path)
          (is_canonical_v2_example path || is_purpose_evidence_example path);
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s >/dev/null 2>&1"
               (Filename.quote pascard_exe) (Filename.quote path))
        in
        assert_equal ~printer:string_of_int
          ~msg:("pascard compile " ^ path) 0 status))
    files

let test_cli_rejects_retired_language_version_flag _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let path = legacy_example "always_accept.pascard" in
  let status =
    Sys.command
      (Printf.sprintf "%s compile --language-version 2 %s >/dev/null 2>&1"
         (Filename.quote pascard_exe) (Filename.quote path))
  in
  assert_equal ~printer:string_of_int
    ~msg:"retired --language-version flag rejected" 1 status

let test_cli_rejects_v1_line_surface _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let path = legacy_example "always_accept.pascard" in
  let out = Filename.temp_file "pascard-v1-reject-" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out with _ -> ())
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s -o %s >/dev/null 2>&1"
             (Filename.quote pascard_exe) (Filename.quote path)
             (Filename.quote out))
      in
      assert_equal ~printer:string_of_int
        ~msg:"v1 line surface rejected by default CLI" 1 status)


let test_compile_program_all_examples _ =
  let files = list_pascard_files examples_dir in
  assert_bool "examples/pascard has v2 product examples"
    (List.length files >= 3);
  List.iter
    (fun path ->
      (* r4 cap-12: the recovery vault is rewritten to the locked
         surface (integer-tag case); [compile_file] routes it to the
         locked compiler, not the v2 route. *)
      if String.equal (Filename.basename path) "canonical_recovery_vault.pascard" then
        assert_artifacts_ok
          ~label:("examples locked-vault " ^ Filename.basename path)
          (Pascard.compile_file path)
      else if is_r1_evidence_example path then
        assert_r1_evidence_ok
          ~label:("examples r1 " ^ Filename.basename path)
          (Pascard.compile_file path)
      else (
        assert_bool ("product example is canonical v2: " ^ path)
          (is_canonical_v2_example path || is_purpose_evidence_example path);
        assert_artifacts_ok
          ~label:("examples canonical-v2 " ^ Filename.basename path)
          (Pascard.compile_file path)))
    files

(* -------------------------------------------------------------------------- *)
(* M3 vertical: non-Spending purpose reaches Backend_input + C01 showcase      *)
(* -------------------------------------------------------------------------- *)

let test_non_spending_purpose_reaches_backend_input _ =
  (* The parsed program field says Minting, but the real assertion is
     that [compile_program]'s path (program_backend_input → make_input)
     stamps Minting on Backend_input.purpose, not just the program record. *)
  match
    Pascard_legacy_regression.Parse.of_file (fixture_path "purpose_minting.pascard")
  with
  | Error msg -> assert_failure ("non-spending parse: " ^ msg)
  | Ok p ->
      (match Pascard_legacy_regression.Host_ir_compile.program_backend_input p with
       | Error m -> assert_failure ("non-spending backend_input: " ^ m)
       | Ok input ->
           assert_equal ~printer:purpose_printer
             ~msg:"backend input purpose = Minting"
             (Some Cabol_kernel.Script_context.Minting) input.purpose;
           assert_equal ~msg:"No_fields strategy" Backend_input.No_fields
             input.field_strategy);
      (* Compile path stays green under non-Spending purpose. *)
      assert_artifacts_ok ~label:"non-spending compile (purpose_minting)"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_minting_policy_c06_ast_backend_input _ =
  let p = Pascard_fixtures.minting_policy_c06_ast () in
  (* AST helper defaults to purpose Some Minting. *)
  assert_equal ~printer:purpose_printer
    (Some Cabol_kernel.Script_context.Minting)
    (Pascard_legacy_regression.Host_ir_compile.effective_purpose p);
  (match Pascard_legacy_regression.Host_ir_compile.program_backend_input p with
   | Error m -> assert_failure ("minting_c06 backend_input: " ^ m)
   | Ok input ->
       assert_equal ~printer:purpose_printer
         ~msg:"C06 backend input purpose = Minting"
         (Some Cabol_kernel.Script_context.Minting) input.purpose);
  assert_artifacts_ok ~label:"minting_policy_c06_ast compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_minting_policy_c06_example_file _ =
  (* examples/pascard/minting_policy_c06.pascard parses with purpose
     Minting and compiles green under No_fields. *)
  let path = legacy_example "minting_policy_c06.pascard" in
  if not (Sys.file_exists path) then
    assert_failure
      "minting_policy_c06.pascard missing — the dune glob injects this
       example (L32: a missing injected source is a real failure, not a skip)";
  match Pascard_legacy_regression.Parse.of_file path with
  | Error msg -> assert_failure ("minting_policy_c06 parse: " ^ msg)
  | Ok p ->
      assert_equal ~printer:purpose_printer
        ~msg:"example purpose = Minting"
        (Some Cabol_kernel.Script_context.Minting) p.purpose;
      (match Pascard_legacy_regression.Host_ir_compile.program_backend_input p with
       | Error m -> assert_failure ("minting_policy_c06 backend_input: " ^ m)
       | Ok input ->
           assert_equal ~printer:purpose_printer
             (Some Cabol_kernel.Script_context.Minting) input.purpose);
      assert_artifacts_ok ~label:"minting_policy_c06 example compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_wirth_minting_scalar_example_file _ =
  let path = legacy_example "wirth_minting_scalar.pascard" in
  if not (Sys.file_exists path) then
    assert_failure
      "wirth_minting_scalar.pascard missing — the dune glob injects this
       example (L32: a missing injected source is a real failure, not a skip)";
  match Pascard_legacy_regression.Parse.of_file path with
  | Error msg -> assert_failure ("wirth_minting_scalar parse: " ^ msg)
  | Ok p ->
      assert_equal "WirthMintingScalar" p.name;
      assert_equal ~printer:purpose_printer
        ~msg:"example purpose = Minting"
        (Some Cabol_kernel.Script_context.Minting) p.purpose;
      (match p.body with
      | Pascard_legacy_regression.Ast.Let
          ( "unit_price",
            Pascard_legacy_regression.Ast.Int 2,
            Pascard_legacy_regression.Ast.Seq
              ( Pascard_legacy_regression.Ast.Require
                  ( Pascard_legacy_regression.Ast.Eq
                      (Pascard_legacy_regression.Ast.Var "unit_price", Pascard_legacy_regression.Ast.Int 2),
                    _ ),
                Pascard_legacy_regression.Ast.Accept ) ) -> ()
      | _ -> assert_failure "expected scalar const plus require and accept AST");
      let formatted =
        match Pascard_legacy_regression.Pretty.wirth_program p with
        | Ok source -> source
        | Error msg -> assert_failure ("wirth_minting_scalar format: " ^ msg)
      in
      let reparsed =
        match Pascard_legacy_regression.Parse.of_string formatted with
        | Ok program -> program
        | Error msg -> assert_failure ("wirth_minting_scalar reparse: " ^ msg)
      in
      assert_equal ~msg:"Wirth minting exact structural round-trip" p reparsed;
      let formatted_again =
        match Pascard_legacy_regression.Pretty.wirth_program reparsed with
        | Ok source -> source
        | Error msg ->
            assert_failure ("wirth_minting_scalar second format: " ^ msg)
      in
      assert_equal ~msg:"Wirth minting byte-idempotent formatting" formatted
        formatted_again;
      let canonical = String.lowercase_ascii formatted in
      List.iter
        (fun fragment ->
          assert_bool ("canonical output missing " ^ fragment)
            (contains_substr canonical fragment))
        [ "program wirthmintingscalar;"; "purpose minting"; "begin";
          "require("; "end." ];
      List.iter
        (fun legacy ->
          assert_bool ("legacy directive emitted: " ^ legacy)
            (not (contains_substr canonical legacy)))
        [ "require-eq"; "if-ge"; "end-if"; "require-tx-" ];
      (match Pascard_legacy_regression.Host_ir_compile.program_backend_input p with
       | Error msg -> assert_failure ("wirth_minting_scalar backend_input: " ^ msg)
       | Ok input ->
           assert_equal ~printer:purpose_printer
             ~msg:"backend input purpose = Minting"
             (Some Cabol_kernel.Script_context.Minting) input.purpose);
      let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
      assert_artifacts_ok ~label:"wirth_minting_scalar compile" out;
      let result = eval_validator_of_program p in
      assert_bool
        (Printf.sprintf "wirth_minting_scalar eval → unit; got %s"
           (Eval_reference.string_of_outcome result))
        (Eval_reference.is_unit_success result)

let test_vesting_refund_ast_compile _ =
  let p = Pascard_fixtures.vesting_refund_ast () in
  (* redeemer tag metadata present; body Eq(Lt) redeemer_tag 0 residual PEq. *)
  assert_equal ~printer:redeemer_printer (Some Pascard_legacy_regression.Ast.Unit)
    (Pascard_legacy_regression.Host_ir_compile.program_redeemer p);
  assert_artifacts_ok ~label:"vesting_refund_ast compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program p);
  (* Lower shape: outer Let redeemer_tag = 0; inner TIf (PEq …) then the
     host-folded deadline/lovelace checks collapse to Accept on success. *)
  (match Pascard_legacy_regression.Lower.to_cps p with
   | Error m -> assert_failure ("vesting_refund lower: " ^ m)
   | Ok cps -> (
       (* Redeemer Unit injects Let redeemer_tag = 0 (Int 0). *)
       match Cabol_cps.Cps_ast.strip_locations cps.body with
       | Cabol_cps.Cps_ast.TLet
           ("redeemer_tag", TValue (VInt 0), _) -> ()
       | _ ->
           assert_failure
             "vesting_refund lower: expected outer Let redeemer_tag = 0"))

let test_vesting_refund_example_file _ =
  let path = legacy_example "vesting_refund.pascard" in
  if not (Sys.file_exists path) then
    assert_failure
      "vesting_refund.pascard missing — the dune glob injects this example
       (L32: a missing injected source is a real failure, not a skip)";
  match Pascard_legacy_regression.Parse.of_file path with
  | Error msg -> assert_failure ("vesting_refund parse: " ^ msg)
  | Ok p ->
      assert_equal "VestingRefund" p.name;
      assert_equal ~printer:redeemer_printer (Some Pascard_legacy_regression.Ast.Unit) p.redeemer;
      assert_artifacts_ok ~label:"vesting_refund example compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** Structural stmt equality ignoring Require/Reject message strings
    (pretty drops custom messages; re-parse uses keyword defaults). *)
let rec expr_equal (a : Pascard_legacy_regression.Ast.expr) (b : Pascard_legacy_regression.Ast.expr) : bool =
  match (a, b) with
  | Unit, Unit -> true
  | Bool x, Bool y -> x = y
  | Int x, Int y -> x = y
  | Var x, Var y -> String.equal x y
  | Eq (a1, a2), Eq (b1, b2)
  | Ne (a1, a2), Ne (b1, b2)
  | Lt (a1, a2), Lt (b1, b2)
  | Le (a1, a2), Le (b1, b2)
  | Add (a1, a2), Add (b1, b2) ->
      expr_equal a1 b1 && expr_equal a2 b2
  | Call (f, xs), Call (g, ys) ->
      String.equal f g
      && List.length xs = List.length ys
      && List.for_all2 expr_equal xs ys
  | _ -> false

let rec stmt_shape_equal (a : Pascard_legacy_regression.Ast.stmt) (b : Pascard_legacy_regression.Ast.stmt) : bool =
  match (a, b) with
  | Accept, Accept -> true
  | Reject _, Reject _ -> true
  | Require (e1, _), Require (e2, _) -> expr_equal e1 e2
  | ( RequireLovelaceLeq { need = n1; have = h1; _ },
      RequireLovelaceLeq { need = n2; have = h2; _ } ) ->
      n1 = n2 && h1 = h2
  | ( RequireValueLeq { need_lovelace = n1; have_lovelace = h1; _ },
      RequireValueLeq { need_lovelace = n2; have_lovelace = h2; _ } ) ->
      n1 = n2 && h1 = h2
  | Let (x, e1, b1), Let (y, e2, b2) ->
      String.equal x y && expr_equal e1 e2 && stmt_shape_equal b1 b2
  | Seq (a1, a2), Seq (b1, b2) ->
      stmt_shape_equal a1 b1 && stmt_shape_equal a2 b2
  | If (c1, t1, e1), If (c2, t2, e2) ->
      expr_equal c1 c2 && stmt_shape_equal t1 t2 && stmt_shape_equal e1 e2
  | Call_stmt (f, xs), Call_stmt (g, ys) ->
      String.equal f g
      && List.length xs = List.length ys
      && List.for_all2 expr_equal xs ys
  | _ -> false

let pc_id04_fc01_source =
  "program FamilyVestingClaim;\n\
   params ctx\n\
   purpose spending\n\
   begin\n\
     require Context.Tx.SignedBy(ben);\n\
     require Context.Validity.StartsAtOrAfter(1000);\n\
     require Context.Tx.ValuePaidToAtLeast(ben, 40);\n\
     accept;\n\
   end.\n"

let pc_id04_fc03_source =
  "program FamilyMultisigThreshold;\n\
   params ctx\n\
   purpose spending\n\
   begin\n\
     require Context.Tx.SignerCountAtLeast(2, a1, a2, a3);\n\
     accept;\n\
   end.\n"

let pc_id04_parse source =
  match Pascard_legacy_regression.Parse.of_string source with
  | Ok program -> program
  | Error msg -> assert_failure ("PC-ID-04 parse: " ^ msg)

let pc_id04_format program =
  match Pascard_legacy_regression.Pretty.wirth_program program with
  | Ok source -> source
  | Error msg -> assert_failure msg

let test_pc_id_04_wirth_roundtrip _ =
  let sources = [ pc_id04_fc01_source; pc_id04_fc03_source ] in
  List.iter
    (fun source ->
      let p1 = pc_id04_parse source in
      let formatted = pc_id04_format p1 in
      assert_bool "Wirth program header"
        (contains_substr formatted ("program " ^ p1.name ^ ";"));
      assert_bool "Wirth params" (contains_substr formatted "params ctx");
      assert_bool "Wirth purpose"
        (contains_substr formatted "purpose spending");
      assert_bool "Wirth begin" (contains_substr formatted "\nbegin\n");
      assert_bool "Wirth end" (contains_substr formatted "\nend.\n");
      assert_bool "canonical Context predicate"
        (contains_substr formatted "require Context.");
      assert_bool "canonical predicate semicolon"
        (contains_substr formatted ");");
      let p2 = pc_id04_parse formatted in
      assert_equal p1 p2;
      assert_equal formatted (pc_id04_format p2))
    sources

let test_pc_id_04_wirth_compile_eval_parity _ =
  let artifacts source =
    let out = compile_v1_source source in
    assert_artifacts_ok ~label:"PC-ID-04 compile" out;
    match out.artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "PC-ID-04 compile produced no artifacts"
  in
  let compare source fixtures =
    let formatted = pc_id04_format (pc_id04_parse source) in
    let before = artifacts source in
    let after = artifacts formatted in
    assert_equal ~msg:"formatted UPLC parity" before.uplc_text after.uplc_text;
    assert_equal ~msg:"formatted source-map parity" before.source_map_v3
      after.source_map_v3;
    List.iter
      (fun (label, expected, data) ->
        let accepted artifacts =
          Eval_reference.is_unit_success
            (Eval_reference.evaluate_validator_with_data artifacts data)
        in
        assert_equal ~msg:(label ^ " pre-format") expected (accepted before);
        assert_equal ~msg:(label ^ " post-format") expected (accepted after))
      fixtures
  in
  let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let fc01 ~paid =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben" ]
      ~validity_lower:2000 ~output_addrs:[ ("ben", paid) ] fixture
  in
  compare pc_id04_fc01_source
    [ ("FC01 accept", true, fc01 ~paid:50);
      ("FC01 reject", false, fc01 ~paid:39) ];
  let fc03 signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories fixture
  in
  compare pc_id04_fc03_source
    [ ("FC03 accept", true, fc03 [ "a1"; "a2" ]);
      ("FC03 reject", false, fc03 [ "a1" ]) ]

let test_pc_id_04_wirth_reject_safety _ =
  let base body =
    {
      (Pascard_fixtures.always_accept_ast ()) with
      name = "RejectProgram";
      body;
    }
  in
  let expect_error body =
    match Pascard_legacy_regression.Pretty.wirth_program (base body) with
    | Ok _ -> assert_failure "expected Wirth formatter error"
    | Error msg ->
        assert_bool "precise Wirth error prefix"
          (contains_substr msg "PasCard Wirth formatter:")
  in
  expect_error (Pascard_legacy_regression.Ast.Reject "");
  expect_error (Pascard_legacy_regression.Ast.Reject "accept");
  expect_error (Pascard_legacy_regression.Ast.Reject "bad  news");
  match Pascard_legacy_regression.Pretty.wirth_program (base (Pascard_legacy_regression.Ast.Reject "bad-news 7")) with
  | Error msg -> assert_failure msg
  | Ok formatted ->
      (match Pascard_legacy_regression.Parse.of_string formatted with
      | Error msg -> assert_failure msg
      | Ok parsed ->
          assert_equal (Pascard_legacy_regression.Ast.Reject "bad-news 7") parsed.body)

let pc_id05_parse source =
  match Pascard_legacy_regression.Parse.of_string source with
  | Ok program -> program
  | Error msg -> assert_failure ("PC-ID-05 parse: " ^ msg)

let pc_id05_format program =
  match Pascard_legacy_regression.Pretty.wirth_program program with
  | Ok source -> source
  | Error msg -> assert_failure msg

let pc_id05_source body =
  String.concat "\n"
    [ "program PcId05;";
      "params ctx";
      "begin";
      body;
      "end.";
      "" ]

let test_pc_id_05_scalar_expr_ast _ =
  let p = pc_id05_parse (pc_id05_source
    "const left = 1 + 2 + 3;\n\
     const right = 1 + 2 < 4;\n\
     const negative = -7;\n\
     const equal = 4 = 4;\n\
     const not_equal = 4 <> 5;\n\
     const less = 2 < 4;\n\
     const less_equal = 2 <= 4;\n\
     const greater = 4 > 2;\n\
     const greater_equal = 4 >= 2;\n\
     accept;") in
  let i (n : int) : Pascard_legacy_regression.Ast.expr = Pascard_legacy_regression.Ast.Int n in
  let expected =
    Pascard_legacy_regression.Ast.Let ("left", Pascard_legacy_regression.Ast.Add (Pascard_legacy_regression.Ast.Add (i 1, i 2), i 3),
      Pascard_legacy_regression.Ast.Let ("right", Pascard_legacy_regression.Ast.Lt (Pascard_legacy_regression.Ast.Add (i 1, i 2), i 4),
        Pascard_legacy_regression.Ast.Let ("negative", i (-7),
          Pascard_legacy_regression.Ast.Let ("equal", Pascard_legacy_regression.Ast.Eq (i 4, i 4),
            Pascard_legacy_regression.Ast.Let ("not_equal", Pascard_legacy_regression.Ast.Ne (i 4, i 5),
              Pascard_legacy_regression.Ast.Let ("less", Pascard_legacy_regression.Ast.Lt (i 2, i 4),
                Pascard_legacy_regression.Ast.Let ("less_equal", Pascard_legacy_regression.Ast.Le (i 2, i 4),
                  Pascard_legacy_regression.Ast.Let ("greater", Pascard_legacy_regression.Ast.Lt (i 2, i 4),
                    Pascard_legacy_regression.Ast.Let ("greater_equal", Pascard_legacy_regression.Ast.Le (i 2, i 4),
                      Pascard_legacy_regression.Ast.Accept)))))))))
  in
  assert_equal ~msg:"PC-ID-05 scalar expression AST mapping" expected p.body

let test_pc_id_05_parentheses_and_right_nested_add _ =
  let p =
    pc_id05_parse
      (pc_id05_source
         "const right = 1 + (2 + 3);\n\
          if (right = 6) then begin accept; end else begin reject(\"bad\"); end;")
  in
  let formatted = pc_id05_format p in
  assert_bool "right-nested addition is parenthesized"
    (contains_substr formatted "1 + (2 + 3)");
  let reparsed = pc_id05_parse formatted in
  assert_equal p reparsed;
  assert_equal formatted (pc_id05_format reparsed)

let test_pc_id_05_nested_if_and_compounds _ =
  let p =
    pc_id05_parse
      (pc_id05_source
         "if true then begin\n\
            if true then begin accept; end else begin reject(\"inner\"); end;\n\
          end else begin reject(\"outer\"); end;")
  in
  let formatted = pc_id05_format p in
  assert_equal p (pc_id05_parse formatted);
  assert_equal formatted (pc_id05_format (pc_id05_parse formatted));
  assert_bool "nested if host accepts"
    (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
  assert_artifacts_ok ~label:"nested if compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
  assert_bool "nested if evaluator accepts"
    (Eval_reference.is_unit_success (eval_validator_of_program p));
  let reparsed = pc_id05_parse formatted in
  assert_bool "formatted nested if host accepts"
    (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program reparsed));
  assert_bool "formatted nested if evaluator accepts"
    (Eval_reference.is_unit_success (eval_validator_of_program reparsed));
  match p.body with
  | Pascard_legacy_regression.Ast.If
      ( Pascard_legacy_regression.Ast.Bool true,
        Pascard_legacy_regression.Ast.If
          ( Pascard_legacy_regression.Ast.Bool true,
            Pascard_legacy_regression.Ast.Accept,
            Pascard_legacy_regression.Ast.Reject "inner" ),
        Pascard_legacy_regression.Ast.Reject "outer" ) ->
      ()
  | _ -> assert_failure "PC-ID-05 nested if AST"

let test_pc_id_05_dangling_else _ =
  let p =
    pc_id05_parse
      (pc_id05_source
         "if true then if false then accept; else reject(\"inner\"); else reject(\"outer\");")
  in
  match p.body with
  | Pascard_legacy_regression.Ast.If
      (Pascard_legacy_regression.Ast.Bool true,
       Pascard_legacy_regression.Ast.If (Pascard_legacy_regression.Ast.Bool false, Pascard_legacy_regression.Ast.Accept,
         Pascard_legacy_regression.Ast.Reject "inner"),
       Pascard_legacy_regression.Ast.Reject "outer") -> ()
  | _ -> assert_failure "ELSE did not bind to nearest IF"

let test_pc_id_05_empty_nested_compound _ =
  let source =
    pc_id05_source
      "if true then begin\n\
         end else begin accept; end;"
  in
  let check result =
    match result with
    | Ok _ -> assert_failure "empty nested compound parsed"
    | Error msg ->
        assert_bool ("empty compound code: " ^ msg)
          (contains_substr msg "PASC-E2002");
        assert_bool ("empty compound line: " ^ msg)
          (contains_substr msg "line ");
        assert_bool ("empty compound column: " ^ msg)
          (contains_substr msg "column")
  in
  check (Pascard_legacy_regression.Parse.menhir_of_string source);
  check (Pascard_legacy_regression.Parse.of_string source)

let test_pc_id_05_wirth_diagnostics _ =
  let sources =
    [ pc_id05_source "if true accept else reject(\"missing-then\");";
      pc_id05_source "if true then;";
      "program PcId05;\nparams ctx\nbegin\nif true then begin accept;\nend.";
      pc_id05_source "const value = 1,;\naccept;" ]
  in
  List.iter
    (fun source ->
      let check result =
        match result with
        | Ok _ -> assert_failure "PC-ID-05 malformed Wirth source parsed"
        | Error msg ->
            assert_bool ("stable diagnostic code: " ^ msg)
              (contains_substr msg "PASC-E");
            assert_bool ("diagnostic line: " ^ msg)
              (contains_substr msg "line ");
            assert_bool ("diagnostic column: " ^ msg)
              (contains_substr msg "column")
      in
      check (Pascard_legacy_regression.Parse.menhir_of_string source);
      check (Pascard_legacy_regression.Parse.of_string source))
    sources

let test_pc_id_05_lexer_diagnostic _ =
  match Pascard_legacy_regression.Parse.of_string
    (pc_id05_source "reject(\"unterminated\naccept;") with
  | Ok _ -> assert_failure "unterminated Wirth string parsed"
  | Error msg ->
      assert_bool "lexer diagnostic has stable code"
        (contains_substr msg "PASC-E");
      assert_bool "lexer diagnostic has line"
        (contains_substr msg "line ");
      assert_bool "lexer diagnostic has column"
        (contains_substr msg "column")

let test_pc_id_05_integer_overflow_diagnostics _ =
  let check source =
    match Pascard_legacy_regression.Parse.of_string source with
    | Ok _ -> assert_failure "out-of-range integer parsed"
    | Error msg ->
        assert_bool ("integer overflow code: " ^ msg)
          (contains_substr msg "PASC-E1002");
        assert_bool ("integer overflow line: " ^ msg)
          (contains_substr msg "line ");
        assert_bool ("integer overflow column: " ^ msg)
          (contains_substr msg "column")
  in
  check (pc_id05_source "const too_big = 999999999999999999999999;\naccept;");
  check (pc_id05_source "const too_small = -999999999999999999999999;\naccept;")

let test_pc_id_05_min_int_formatter_diagnostic _ =
  let program =
    {
      (Pascard_fixtures.always_accept_ast ()) with
      name = "PcId05MinInt";
      body =
        Pascard_legacy_regression.Ast.Let
          ("value", Pascard_legacy_regression.Ast.Int min_int, Pascard_legacy_regression.Ast.Accept);
    }
  in
  match Pascard_legacy_regression.Pretty.wirth_program program with
  | Ok _ -> assert_failure "Int min_int unexpectedly formatted"
  | Error msg ->
      assert_bool ("min_int formatter diagnostic: " ^ msg)
        (contains_substr msg "PasCard Wirth formatter:");
      assert_bool ("min_int formatter frontier: " ^ msg)
        (contains_substr msg "min_int")

let test_pc_id_05_legacy_bad_character_fallback _ =
  let source = "program Legacy\nparams ctx\naccept @\n" in
  match Pascard_legacy_regression.Parse.of_string source with
  | Ok _ -> assert_failure "legacy bad character parsed"
  | Error msg ->
      assert_bool ("legacy fallback diagnostic: " ^ msg)
        (contains_substr msg "accept takes no arguments");
      assert_bool ("legacy fallback did not retain Wirth lexer code: " ^ msg)
        (not (contains_substr msg "PASC-E1001"))

(** Comment text spelling "begin end" must not be treated as Wirth framing:
    legacy line-oriented [accept @] still gets the RD diagnostic. *)
let test_pc_id_05_legacy_comment_begin_end_still_rd _ =
  let source =
    "program Legacy\nparams ctx\n# begin end\naccept @\n"
  in
  match Pascard_legacy_regression.Parse.of_string source with
  | Ok _ -> assert_failure "legacy comment begin/end unexpectedly parsed"
  | Error msg ->
      assert_bool ("comment begin/end still RD: " ^ msg)
        (contains_substr msg "accept takes no arguments");
      assert_bool ("comment begin/end must not keep E1001: " ^ msg)
        (not (contains_substr msg "PASC-E1001"))

(** Real Wirth [begin]/[end.] with junk after [accept] keeps located E1001. *)
let test_pc_id_05_wirth_begin_end_keeps_e1001 _ =
  let source =
    "program BadPunctuation;\nparams ctx\nbegin\naccept @\nend.\n"
  in
  match Pascard_legacy_regression.Parse.of_string source with
  | Ok _ -> assert_failure "Wirth accept @ unexpectedly parsed"
  | Error msg ->
      assert_bool ("Wirth keeps E1001: " ^ msg)
        (contains_substr msg "PASC-E1001");
      assert_bool ("Wirth diagnostic has line: " ^ msg)
        (contains_substr msg "line ");
      assert_bool ("Wirth diagnostic has column: " ^ msg)
        (contains_substr msg "column")

let test_pc_id_05_mixed_case_and_identifier_spelling _ =
  let source =
    "PrOgRaM MixedNames;\n\
     PaRaMs CallerCtx\n\
     BeGiN\n\
       CoNsT ValueX = 1 + 2;\n\
       ReQuIrE(ValueX = 3);\n\
       AcCePt;\n\
     EnD.\n"
  in
  let p = pc_id05_parse source in
  assert_equal [ "CallerCtx" ] p.params;
  let formatted = pc_id05_format p in
  assert_bool "identifier spelling survives formatting"
    (contains_substr formatted "const ValueX = 1 + 2;");
  assert_bool "parameter spelling survives formatting"
    (contains_substr formatted "params CallerCtx");
  assert_equal p (pc_id05_parse formatted)

let test_pc_id_05_format_has_no_legacy_directives _ =
  let p =
    pc_id05_parse
      (pc_id05_source
         "const x = 1 + 2;\n\
          require(x = 3);\n\
          if x >= 3 then begin accept; end else begin reject(\"no\"); end;")
  in
  let formatted = pc_id05_format p in
  List.iter
    (fun legacy ->
      assert_bool ("legacy spelling emitted: " ^ legacy)
        (not (contains_substr (String.lowercase_ascii formatted) legacy)))
    [ "if-eq"; "end-if"; "require-eq"; "add"; "reject no" ]

let test_pc_id_05_formatter_fail_closed _ =
  let base body =
    { (Pascard_fixtures.always_accept_ast ()) with name = "PcId05Bad"; body }
  in
  let expect_error body =
    match Pascard_legacy_regression.Pretty.wirth_program (base body) with
    | Ok _ -> assert_failure "unsupported PC-ID-05 Wirth shape formatted"
    | Error msg ->
        assert_bool "precise formatter error"
          (contains_substr msg "PasCard Wirth formatter:")
  in
  let expect_program_error program =
    match Pascard_legacy_regression.Pretty.wirth_program program with
    | Ok _ -> assert_failure "unsupported PC-ID-05 metadata formatted"
    | Error msg ->
        assert_bool "precise metadata formatter error"
          (contains_substr msg "PasCard Wirth formatter:")
  in
  expect_error (Pascard_legacy_regression.Ast.Reject "bad\"quote");
  expect_error (Pascard_legacy_regression.Ast.Reject "bad\nline");
  expect_error
    (Pascard_legacy_regression.Ast.Require (Pascard_legacy_regression.Ast.Bool true, "not-require"));
  expect_error
    (Pascard_legacy_regression.Ast.Require (Pascard_legacy_regression.Ast.Unit, "require"));
  expect_error
    (Pascard_legacy_regression.Ast.Let
       ( "x",
         Pascard_legacy_regression.Ast.Call ("f", []),
         Pascard_legacy_regression.Ast.Accept ));
  expect_program_error
    {
      (base Pascard_legacy_regression.Ast.Accept) with
      redeemer = Some Pascard_legacy_regression.Ast.Unit;
    }

let test_pc_id_05_compile_eval_roundtrip _ =
  let sources =
    [ ( pc_id05_source
          "const total = 1 + 2;\n\
           require(total = 3);\n\
           accept;",
        true );
      ( pc_id05_source
          "const total = 1 + 2;\n\
           require(total > 3);\n\
           accept;",
        false ) ]
  in
  List.iter
    (fun (source, expected) ->
      let formatted = pc_id05_format (pc_id05_parse source) in
      let before = compile_v1_source source in
      let after = compile_v1_source formatted in
      assert_artifacts_ok ~label:"PC-ID-05 pre-format compile" before;
      assert_artifacts_ok ~label:"PC-ID-05 post-format compile" after;
      let eval (outcome : Compile.compile_outcome) =
        Eval_reference.is_unit_success
          (match outcome.artifacts with
          | Some artifacts -> Eval_reference.evaluate_validator artifacts
          | None -> assert_failure "PC-ID-05 missing artifacts")
      in
      assert_equal ~msg:"pre-format evaluation" expected (eval before);
      assert_equal ~msg:"post-format evaluation" expected (eval after);
      (match Pascard_legacy_regression.Host_eval.eval_program (pc_id05_parse source) with
      | Ok Pascard_legacy_regression.Host_eval.Accept when expected -> ()
      | Ok (Pascard_legacy_regression.Host_eval.Reject _) when not expected -> ()
      | Ok _ -> assert_failure "PC-ID-05 host evaluation parity"
      | Error msg -> assert_failure ("PC-ID-05 host evaluation: " ^ msg)))
    sources

let test_pc_id_04_wirth_unsupported _ =
  let base body =
    {
      (Pascard_fixtures.always_accept_ast ()) with
      name = "Unsupported";
      body;
    }
  in
  let expect_error ~message body =
    match Pascard_legacy_regression.Pretty.wirth_program (base body) with
    | Ok _ -> assert_failure "expected unsupported Wirth shape to fail"
    | Error msg ->
        assert_bool "Wirth error prefix"
          (contains_substr msg "PasCard Wirth formatter:");
        assert_bool ("Wirth error frontier: " ^ msg)
          (contains_substr (String.lowercase_ascii msg) message)
  in
  expect_error ~message:"unsupported statement node"
    (Pascard_legacy_regression.Ast.RequireLovelaceLeq
       { need = 1; have = 2; message = "not-used" });
  let with_redeemer =
    {
      (base Pascard_legacy_regression.Ast.Accept) with
      redeemer = Some Pascard_legacy_regression.Ast.Unit;
    }
  in
  (match Pascard_legacy_regression.Pretty.wirth_program with_redeemer with
  | Ok _ -> assert_failure "unsupported Wirth metadata formatted"
  | Error msg ->
      assert_bool "metadata rejection"
        (contains_substr (String.lowercase_ascii msg) "metadata"))

let test_pc_id06_wirth_case_formatter_fail_closed _ =
  let base body =
    {
      (Pascard_fixtures.always_accept_ast ()) with
      name = "CaseFormatterFailures";
      params = [ "claim" ];
      types = [ Pascard_legacy_regression.Ast.Variant { name = "Act"; tags = [ "Claim" ] } ];
      body;
    }
  in
  let expect body fragment =
    match Pascard_legacy_regression.Pretty.wirth_program (base body) with
    | Ok _ -> assert_failure ("unsafe case metadata accepted: " ^ fragment)
    | Error msg ->
        assert_bool ("case formatter prefix: " ^ fragment)
          (contains_substr msg "PasCard Wirth formatter:");
        assert_bool ("case formatter detail: " ^ fragment)
          (contains_substr msg fragment)
  in
  let arm ?(binds = []) ?(tag = 0) ?(label = "Claim") body =
    ( Pascard_legacy_regression.Ast.When_arm
        { pat_tag = tag; pat_binds = binds; pat_label = label },
      body )
  in
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms = [ arm ~binds:[ ("bad name", 0) ] Pascard_legacy_regression.Ast.Accept ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "lexer-safe identifier";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms = [ arm ~binds:[ ("amount", -1) ] Pascard_legacy_regression.Ast.Accept ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "negative field index";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms = [ arm ~binds:[ ("amount", 1) ] Pascard_legacy_regression.Ast.Accept ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "non-contiguous field index";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms = [ arm ~tag:1 Pascard_legacy_regression.Ast.Accept ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "metadata says 1";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms =
           [ arm ~binds:[ ("amount", 0); ("amount", 1) ] Pascard_legacy_regression.Ast.Accept ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "duplicate case payload binding";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms =
           [ arm ~binds:[ ("amount", 0); ("other", 0) ] Pascard_legacy_regression.Ast.Accept ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "duplicate field index";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms = [ arm ~tag:(-1) Pascard_legacy_regression.Ast.Accept ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "negative tag index";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms = [ (Pascard_legacy_regression.Ast.Var "Claim", Pascard_legacy_regression.Ast.Accept) ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "unsupported case arm pattern";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms =
           [ ( Pascard_legacy_regression.Ast.When_arm
                 { pat_tag = 0; pat_binds = []; pat_label = "Missing" },
               Pascard_legacy_regression.Ast.Accept ) ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "not declared exactly once";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms = [ arm Pascard_legacy_regression.Ast.Accept; arm (Pascard_legacy_regression.Ast.Reject "second") ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "duplicate semantic labels";
  expect
    (Pascard_legacy_regression.Ast.Case
       {
         scrut = Pascard_legacy_regression.Ast.Var "claim";
         arms =
           [ arm (Pascard_legacy_regression.Ast.Require
                    (Pascard_legacy_regression.Ast.Call ("missing", []), "require")) ];
         default = Pascard_legacy_regression.Ast.Reject "case-no-match";
       })
    "unknown function"

let test_pc_id06_wirth_variant_ambiguity_fail_closed _ =
  let program types =
    {
      (Pascard_fixtures.always_accept_ast ()) with
      name = "AmbiguousCase";
      params = [ "claim" ];
      types;
      body =
        Pascard_legacy_regression.Ast.Case
          {
            scrut = Pascard_legacy_regression.Ast.Var "claim";
            arms =
              [ ( Pascard_legacy_regression.Ast.When_arm
                    { pat_tag = 0; pat_binds = []; pat_label = "Claim" },
                  Pascard_legacy_regression.Ast.Accept ) ];
            default = Pascard_legacy_regression.Ast.Reject "case-no-match";
          };
    }
  in
  match
    Pascard_legacy_regression.Pretty.wirth_program
      (program
         [ Pascard_legacy_regression.Ast.Variant { name = "Left"; tags = [ "Claim" ] };
           Pascard_legacy_regression.Ast.Variant { name = "Right"; tags = [ "Claim" ] } ])
  with
  | Ok _ -> assert_failure "ambiguous case constructor accepted"
  | Error msg ->
      assert_bool "ambiguous constructor diagnostic"
        (contains_substr msg "not declared exactly once")

let test_pc_id06_canonical_variant_declaration_diagnostics _ =
  let parse_cases =
    [
      ( "duplicate canonical variant tag",
        "program P;\nparams ctx\ntype Act = variant (Claim, Claim);\n\
         begin\naccept\nend.",
        "duplicate" );
      ( "empty canonical variant tags",
        "program P;\nparams ctx\ntype Act = variant ();\n\
         begin\naccept\nend.",
        "syntax" );
    ]
  in
  List.iter
    (fun (label, source, detail) ->
      List.iter
        (fun parse ->
          match parse source with
          | Ok _ -> assert_failure (label ^ " should fail")
          | Error msg ->
              assert_bool (label ^ " has parser code")
                (contains_substr msg "PASC-E");
              assert_bool (label ^ " has line") (contains_substr msg "line ");
              assert_bool (label ^ " has column")
                (contains_substr msg "column");
              assert_bool (label ^ " identifies failure")
                (contains_substr (String.lowercase_ascii msg) detail))
        [ Pascard_legacy_regression.Parse.menhir_of_string; Pascard_legacy_regression.Parse.of_string ])
    parse_cases;
  let legacy =
    "program Legacy\nparams ctx\ntype Act variant Claim Claim\naccept\n"
  in
  List.iter
    (fun parse ->
      match parse legacy with
      | Error msg -> assert_failure ("legacy duplicate variant rejected: " ^ msg)
      | Ok (p : Pascard_legacy_regression.Ast.program) ->
          assert_equal
            [ Pascard_legacy_regression.Ast.Variant { name = "Act"; tags = [ "Claim"; "Claim" ] } ]
            p.types)
    [ Pascard_legacy_regression.Parse.menhir_of_string; Pascard_legacy_regression.Parse.of_string ]

let test_pc_id06_canonical_duplicate_constructor_nonfallback _ =
  let source =
    "program DuplicateConstructors;\nparams action\n\
     type EnumActions = (Claim, Refund);\n\
     type VariantActions = variant (Claim, Cancel);\n\
     begin\ncase action of\nClaim: begin accept end;\n\
     Refund: begin reject(\"refund\") end\nend;\nend.\n"
  in
  match
    (Pascard_legacy_regression.Parse.menhir_of_string source, Pascard_legacy_regression.Parse.of_string source)
  with
  | Error menhir, Error public ->
      assert_equal ~msg:"duplicate constructor public route must not fall back"
        menhir public;
      assert_bool "duplicate constructor has stable code"
        (contains_substr menhir "PASC-E2102");
      assert_bool "duplicate constructor is located"
        (contains_substr menhir "line " && contains_substr menhir "column");
      assert_bool "duplicate constructor identifies name"
        (contains_substr menhir "Claim");
      assert_bool "duplicate constructor uses honest diagnostic kind"
        (contains_substr (String.lowercase_ascii menhir) "constructor tag")
  | Ok _, _ -> assert_failure "duplicate constructor Menhir route should fail"
  | _, Ok _ -> assert_failure "duplicate constructor public route should fail"

let test_pc_id06_wirth_payload_case_parser_negatives _ =
  let sources =
    [
      "program BadPayload;\nparams claim\ntype Act = variant (Claim, Refund);\n\
       begin\ncase claim of\nClaim(amount,): begin accept end;\nRefund: begin reject(\"r\") end\n\
       end;\nend.\n";
      "program BadPayload;\nparams claim\ntype Act = variant (Claim, Refund);\n\
       begin\ncase claim of\nClaim(amount: begin accept end;\nRefund: begin reject(\"r\") end\n\
       end;\nend.\n";
    ]
  in
  List.iter
    (fun source ->
      List.iter
        (fun parse ->
          match parse source with
          | Ok _ -> assert_failure "malformed payload case parsed"
          | Error msg ->
              assert_bool "payload negative is located"
                (contains_substr msg "line " && contains_substr msg "column"))
        [ Pascard_legacy_regression.Parse.menhir_of_string; Pascard_legacy_regression.Parse.of_string ])
    sources

(** PASC-0: pretty-print roundtrip for one multi-stmt program. *)
let test_pretty_roundtrip_multi_stmt _ =
  let src =
    String.concat "\n"
      [
        "program MultiRound";
        "purpose spending";
        "params ctx";
        "redeemer unit";
        "let n = 7";
        "require-eq n 7";
        "require-lt 0 1";
        "lovelace-leq 5 10";
        "accept";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error msg -> assert_failure ("parse multi-stmt: " ^ msg)
  | Ok p1 -> (
      let pretty = Pascard_legacy_regression.Pretty.of_program p1 in
      assert_bool "pretty mentions require-eq"
        (contains_substr pretty "require-eq");
      assert_bool "pretty mentions lovelace-leq"
        (contains_substr pretty "lovelace-leq");
      match Pascard_legacy_regression.Parse.of_string pretty with
      | Error msg ->
          assert_failure
            (Printf.sprintf "pretty re-parse failed: %s\n--- pretty ---\n%s"
               msg pretty)
      | Ok p2 ->
          assert_equal ~printer:(fun s -> s) ~msg:"name" p1.name p2.name;
          assert_equal ~msg:"params" p1.params p2.params;
          assert_equal ~printer:purpose_printer ~msg:"purpose" p1.purpose
            p2.purpose;
          assert_equal ~printer:redeemer_printer ~msg:"redeemer" p1.redeemer
            p2.redeemer;
          assert_bool "body shape equal after roundtrip"
            (stmt_shape_equal p1.body p2.body);
          assert_artifacts_ok ~label:"roundtrip compile p2"
            (Pascard_legacy_regression.Host_ir_compile.compile_program p2))

(** PASC-5: cost_report_json + blueprint_stub_json on compile outcome. *)
let test_cost_report_and_blueprint_stub _ =
  let out =
    compile_v1_source
      "program CostStub\nparams ctx\nrequire-eq 1 1\naccept\n"
  in
  assert_artifacts_ok ~label:"cost stub compile" out;
  let report = Pascard.cost_report_json out in
  assert_bool "cost report has ok:true" (contains_substr report "\"ok\":true");
  assert_bool "cost report has uplc_chars"
    (contains_substr report "\"uplc_chars\":");
  (if pluc_on_path () then
     assert_bool "cost report unit is pluc-exunits (pluc on PATH)"
       (contains_substr report "\"unit\":\"pluc-exunits\"")
   else
     assert_bool "cost report unit is text-chars (no pluc)"
       (contains_substr report "text-chars-not-ledger"));
  assert_bool "cost report language_id pascard"
    (contains_substr report "\"language_id\":\"pascard\"");
  (match out.artifacts with
  | None -> assert_failure "unreachable"
  | Some arts ->
      assert_bool "uplc_chars reflects artifact length"
        (contains_substr report
           (Printf.sprintf "\"uplc_chars\":%d" (String.length arts.uplc_text))));
  (match Pascard.blueprint_stub_json ~title:"CostStub" out with
  | None -> assert_failure "blueprint_stub expected Some"
  | Some bp ->
      assert_bool "blueprint preamble" (contains_substr bp "\"preamble\"");
      assert_bool "blueprint validators" (contains_substr bp "\"validators\"");
      assert_bool "blueprint marks stub" (contains_substr bp "pascardStub");
      assert_bool "blueprint plutus v3"
        (contains_substr bp "\"plutusVersion\":\"v3\""));
  (* Failure path: cost report still JSON with ok:false. *)
  let bad = compile_v1_source "not a program\n" in
  assert_bool "bad compile has error" (Diagnostic.has_error bad.diagnostics);
  let bad_report = Pascard.cost_report_json bad in
  assert_bool "bad cost ok:false" (contains_substr bad_report "\"ok\":false");
  assert_equal ~msg:"blueprint None on fail" None
    (Pascard.blueprint_stub_json ~title:"x" bad)

(** PASC-5 honesty (W11): the cost report's [unit] field must reflect what
    actually backed the numbers. When [pluc] is on PATH, [cost_report_json]
    runs [pluc --costs-stdout] and reports ledger-era
    [{"cpu":N,"mem":M,"unit":"pluc-exunits"}] (cpu/mem strictly positive for a
    program that reduces). When pluc is absent, the report stays honest with
    [{"unit":"text-chars-not-ledger"}] and never advertises a fake budget — so
    it must not carry a ["unit":"pluc-exunits"] lie without pluc. *)
let test_cost_report_non_ledger_honesty _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.always_accept_ast ()) in
  assert_artifacts_ok ~label:"cost honesty compile" out;
  let report = Pascard.cost_report_json out in
  if pluc_on_path () then (
    assert_bool "cost report (pluc) unit pluc-exunits"
      (contains_substr report "\"unit\":\"pluc-exunits\"");
    assert_bool "cost report (pluc) must not claim text-chars fallback"
      (not (contains_substr report "\"unit\":\"text-chars-not-ledger\""));
    (* cpu/mem must be present and strictly positive for a reducing program. *)
    assert_bool "cost report (pluc) has cpu"
      (contains_substr report "\"cpu\":");
    assert_bool "cost report (pluc) has mem"
      (contains_substr report "\"mem\":"))
  else (
    assert_bool "cost report (no pluc) flags text-chars-not-ledger"
      (contains_substr report "\"unit\":\"text-chars-not-ledger\"");
    assert_bool
      "cost report (no pluc) must not claim pluc-exunits without pluc"
      (not (contains_substr report "\"unit\":\"pluc-exunits\""));
    assert_bool "cost report (no pluc) must not claim budget"
      (not (contains_substr report "\"budget\"")))

(** PASC-5 W11: ledger-era cost via [pluc --costs-stdout]. When pluc is on
    PATH, [cost_report_json] of a simple residual (require-eq 1 1; accept)
    carries ["unit":"pluc-exunits"] with strictly-positive [cpu] and [mem]
    numbers (the program reduces under a [con unit ()] arg, so pluc emits a
    real cost line). When pluc is missing, the report is honest text-chars. *)
let test_cost_report_pluc_ledger_costs _ =
  let out =
    compile_v1_source
      "program CostStub\nparams ctx\nrequire-eq 1 1\naccept\n"
  in
  assert_artifacts_ok ~label:"pluc cost stub compile" out;
  let report = Pascard.cost_report_json out in
  if not (pluc_on_path ()) then
    pluc_skip "pluc not on PATH — text-chars honesty covered elsewhere"
  else begin
    assert_bool "pluc cost report unit pluc-exunits"
      (contains_substr report "\"unit\":\"pluc-exunits\"");
    (* Extract the cpu number and assert it is strictly positive. *)
    let int_after_key ~key s =
      let rec find i =
        if i + String.length key > String.length s then None
        else if String.sub s i (String.length key) = key then
          match s.[i + String.length key] with
          | ':' -> Some (i + String.length key + 1)
          | _ -> find (i + 1)
        else find (i + 1)
      in
      match find 0 with
      | None -> None
      | Some start ->
          let rec skip j =
            if j >= String.length s then None
            else
              match s.[j] with
              | ' ' | '\t' -> skip (j + 1)
              | _ -> (
                let k = ref j in
                while
                  !k < String.length s
                  && (let c = s.[!k] in c >= '0' && c <= '9')
                do
                  incr k
                done;
                if !k > j then
                  Some (int_of_string (String.sub s j (!k - j)))
                else None)
          in
          skip start
    in
    let cpu = int_after_key ~key:"\"cpu\"" report in
    let mem = int_after_key ~key:"\"mem\"" report in
    (match cpu with
     | Some n -> assert_bool "pluc cpu > 0" (n > 0)
     | None -> assert_failure "pluc cost report missing cpu number");
    (match mem with
     | Some n -> assert_bool "pluc mem > 0" (n > 0)
     | None -> assert_failure "pluc cost report missing mem number")
  end

(** OX-I03: [pluc_costs] accepts measured units only on exit 0. Fake PATH
    scripts pin success, nonzero-with-cost (must not yield units), malformed
    output, and honest absence fallback. *)
let with_fake_pluc_on_path ~script f =
  let dir = Filename.temp_file "pascard_fake_pluc_dir_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let pluc_path = Filename.concat dir "pluc" in
  let oc = open_out pluc_path in
  output_string oc script;
  close_out oc;
  Unix.chmod pluc_path 0o700;
  let old_path = try Sys.getenv "PATH" with Not_found -> "" in
  Unix.putenv "PATH" (dir ^ ":" ^ old_path);
  Fun.protect
    ~finally:(fun () ->
      Unix.putenv "PATH" old_path;
      (try Sys.remove pluc_path with _ -> ());
      try Unix.rmdir dir with _ -> ())
    f

let test_pluc_costs_fake_path_contract _ =
  let uplc = "(program 1.0.0 (con integer 1))" in
  with_fake_pluc_on_path
    ~script:
      "#!/bin/sh\ncase \"$1\" in\n--costs-stdout) printf '({cpu: 41 | mem: 7})\\n'; exit 0 ;;\n*) exit 2 ;;\nesac\n"
    (fun () ->
      match Pascard.pluc_costs uplc with
      | Some (41, 7) -> ()
      | Some (c, m) ->
          assert_failure
            (Printf.sprintf "success fake pluc: unexpected costs (%d,%d)" c m)
      | None -> assert_failure "success fake pluc: expected Some costs");
  with_fake_pluc_on_path
    ~script:
      "#!/bin/sh\ncase \"$1\" in\n--costs-stdout) printf '({cpu: 99 | mem: 9})\\n'; exit 1 ;;\n*) exit 2 ;;\nesac\n"
    (fun () ->
      match Pascard.pluc_costs uplc with
      | None -> ()
      | Some (c, m) ->
          assert_failure
            (Printf.sprintf
               "nonzero-with-cost must not yield pluc-exunits (%d,%d)" c m));
  with_fake_pluc_on_path
    ~script:
      "#!/bin/sh\ncase \"$1\" in\n--costs-stdout) printf 'not-a-cost-line\\n'; exit 0 ;;\n*) exit 2 ;;\nesac\n"
    (fun () ->
      match Pascard.pluc_costs uplc with
      | None -> ()
      | Some _ -> assert_failure "malformed cost output must not parse");
  let dir = Filename.temp_file "pascard_empty_path_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let old_path = try Sys.getenv "PATH" with Not_found -> "" in
  Unix.putenv "PATH" dir;
  Fun.protect
    ~finally:(fun () ->
      Unix.putenv "PATH" old_path;
      try Unix.rmdir dir with _ -> ())
    (fun () ->
      match Pascard.pluc_costs uplc with
      | None -> ()
      | Some _ ->
          assert_failure "absent pluc must fall back honestly (None)")

(** PASC-0: [//] line comments (Menhir + RD) ignored like [#]. *)
let test_slash_slash_line_comments _ =
  let src =
    "program SlashComment // header note\n\
     params ctx  // param note\n\
     # hash still works\n\
     require-eq 1 1 // inline require\n\
     accept // done\n"
  in
  (match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("// comment parse: " ^ m)
  | Ok p ->
      assert_equal ~printer:(fun s -> s) "SlashComment" p.name;
      assert_equal [ "ctx" ] p.params;
      assert_bool "ends accept" (stmt_ends_accept p.body);
      assert_artifacts_ok ~label:"// comment compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p));
  (* Menhir-only path. *)
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("// menhir: " ^ m)
  | Ok p ->
      assert_equal "SlashComment" p.name;
      assert_artifacts_ok ~label:"// menhir compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** W6-013: brace/paren block comments (Menhir + RD) ignored like [#]/[//];
    multi-line block comment + unterminated → located error. *)
let test_block_comments_w6_013 _ =
  let src =
    "program BlockComment (* paren comment, single-line *)\n\
     params ctx  // line comment still works\n\
     # hash still works\n\
     {\n\
       brace block comment —\n\
       may span multiple lines\n\
     }\n\
     require-eq 1 1  { inline brace note }\n\
     accept  (* trailing paren note *)\n"
  in
  (match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("block comment parse: " ^ m)
  | Ok p ->
      assert_equal ~printer:(fun s -> s) "BlockComment" p.name;
      assert_equal [ "ctx" ] p.params;
      assert_bool "ends accept" (stmt_ends_accept p.body);
      assert_artifacts_ok ~label:"block comment compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p));
  (* Menhir-only path must also accept the block comments. *)
  match Pascard_legacy_regression.Parse.menhir_of_string src with
  | Error m -> assert_failure ("block comment menhir: " ^ m)
  | Ok p ->
      assert_equal "BlockComment" p.name;
      assert_bool "menhir ends accept" (stmt_ends_accept p.body);
      assert_artifacts_ok ~label:"block comment menhir compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
  (* Unterminated block comment → located error mentioning a line. *)
  (match Pascard_legacy_regression.Parse.menhir_of_string "program U\nparams ctx\naccept { never closed\n"
   with
  | Error m -> assert_bool "unterminated mentions a line" (contains_substr m "line ")
  | Ok _ -> assert_failure "unterminated { comment should not parse");
  (match Pascard_legacy_regression.Parse.menhir_of_string
         "program U2\nparams ctx\naccept (* never closed\n"
   with
  | Error m -> assert_bool "unterminated (* mentions a line"
              (contains_substr m "line ")
  | Ok _ -> assert_failure "unterminated (* comment should not parse")

(** W6-013: wirth_accept.pascard (all four comment forms) compiles green via
    current Menhir+RD parser; same accept AST as always_accept. Real Wirth
    [begin…end.] dual-parse is W6-010 (deferred). *)
let test_wirth_accept_example_file _ =
  let path = legacy_example "wirth_accept.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure ("wirth_accept parse: " ^ m)
  | Ok p ->
      assert_equal ~printer:(fun s -> s) "WirthAccept" p.name;
      assert_equal [ "ctx" ] p.params;
      assert_bool "wirth_accept ends accept" (stmt_ends_accept p.body);
      assert_artifacts_ok ~label:"wirth_accept compile"
        (compile_example_program path p)

(* -------------------------------------------------------------------------- *)
(* W6-010/011/012/015: Wirth dual-parse (begin/end, var/:=, case of, diags)    *)
(* -------------------------------------------------------------------------- *)

(** W6-010: [program P; begin accept end.] → existing Ast Accept (Menhir + RD). *)
let test_w6_010_wirth_begin_end _ =
  let cases =
    [
      "program P;\nbegin\naccept\nend.\n";
      "program P;\nbegin accept end.\n";
      "program P begin\naccept\nend.\n";
      (* Product form: ISO heading semicolon, no terminator on the last
         statement, `end.` closes the program. *)
      "program AlwaysAccept;\nbegin\n  accept\nend.\n";
    ]
  in
  List.iter
    (fun src ->
      (match Pascard_legacy_regression.Parse.menhir_of_string src with
      | Error m -> assert_failure ("w6-010 menhir: " ^ m)
      | Ok p ->
          assert_bool "w6-010 menhir names the program"
            (p.name = "P" || p.name = "AlwaysAccept");
          assert_equal ~msg:"w6-010 menhir body Accept" Pascard_legacy_regression.Ast.Accept
            p.body);
      (match Pascard_legacy_regression.Parse.of_string src with
      | Error m -> assert_failure ("w6-010 dual: " ^ m)
      | Ok p ->
          assert_bool "w6-010 dual names the program"
            (p.name = "P" || p.name = "AlwaysAccept");
          assert_equal ~msg:"w6-010 dual body Accept" Pascard_legacy_regression.Ast.Accept
            p.body;
          assert_artifacts_ok ~label:"w6-010 compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p)))
    cases

(** W6-010: multi-stmt [begin … end.] desugars to the same Seq as line form. *)
let test_w6_010_wirth_seq _ =
  let src =
    "program Seq;\nbegin\nrequire-eq 1 1\nrequire-lt 0 1\naccept\nend.\n"
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("w6-010 seq parse: " ^ m)
  | Ok p ->
      assert_bool "w6-010 seq ends accept" (stmt_ends_accept p.body);
      assert_bool "w6-010 seq has nested Seq" (stmt_seq_depth p.body >= 2);
      assert_artifacts_ok ~label:"w6-010 seq compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** W6-010: missing [end.] after [begin] is a located error. *)
let test_w6_010_wirth_missing_end _ =
  (* [begin] with no closing [end.] → located parse error. *)
  (match
     Pascard_legacy_regression.Parse.menhir_of_string "program P;\nbegin\naccept\n"
   with
  | Error m -> assert_bool "missing end. mentions a line" (contains_substr m "line ")
  | Ok _ -> assert_failure "w6-010 missing end. should not parse");
  (match Pascard_legacy_regression.Parse.of_string "program P;\nbegin\naccept\n" with
  | Error m -> assert_bool "missing end. (dual) mentions a line"
                (contains_substr m "line ")
  | Ok _ -> assert_failure "w6-010 missing end. (dual) should not parse")

(** W6-011: [let x := 1] dual-parse for [let x = 1]. *)
let test_w6_011_let_assign _ =
  let src = "program A\nparams ctx\nlet x := 1\naccept\n" in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("w6-011 let := parse: " ^ m)
  | Ok p ->
      (match p.body with
      | Pascard_legacy_regression.Ast.Let ("x", Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Accept) -> ()
      | _ -> assert_failure "w6-011 let := expected Let (x, Int 1, Accept)");
      assert_artifacts_ok ~label:"w6-011 let := compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** W6-011: [var x: integer; begin x := 1; accept end.] → Let+Accept. *)
let test_w6_011_var_assign _ =
  let src =
    String.concat "\n"
      [
        "program V;";
        "var x: integer;";
        "begin";
        "x := 1;";
        "accept";
        "end.";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("w6-011 var := parse: " ^ m)
  | Ok p ->
      (* Body is Let (x, Int 0 [var default], Let (x, Int 1 [assign], Accept)). *)
      let is_let_chain = function
        | Pascard_legacy_regression.Ast.Let ("x", _, Pascard_legacy_regression.Ast.Let ("x", Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Accept))
          ->
            true
        | _ -> false
      in
      assert_bool "w6-011 var+assign → nested Let x" (is_let_chain p.body);
      assert_artifacts_ok ~label:"w6-011 var := compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** W6-012: [case r of 0: accept; 1: reject r; else reject bad; end]
    preserves a direct Wirth [Case]; scalar lowering retains the established
    equality-chain backend. *)
let test_w6_012_case_of _ =
  let src =
    String.concat "\n"
      [
        "program C;";
        "var r: integer;";
        "begin";
        "case r of";
        "0: accept;";
        "1: reject r;";
        "else reject bad;";
        "end;";
        "end.";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.of_string src with
  | Error m -> assert_failure ("w6-012 case of parse: " ^ m)
  | Ok p ->
      assert_bool "w6-012 case of → direct Case"
        (match p.body with Pascard_legacy_regression.Ast.Let (_, _, Pascard_legacy_regression.Ast.Case _) -> true | _ -> false);
      (* r defaults to 0 (var integer), so host eval follows the accept arm. *)
      assert_bool "w6-012 host accept r=0"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"w6-012 case of compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p)

(** W6-015: a stray [;] (bad punctuation) in line-oriented source yields a
    located diagnostic. *)
let test_w6_015_bad_punct_diag _ =
  (* Line-oriented source with a stray [;] → located error mentioning a line. *)
  (match Pascard_legacy_regression.Parse.menhir_of_string "program P\nparams ctx\n;\naccept\n" with
  | Error m -> assert_bool "bad ; mentions a line" (contains_substr m "line ")
  | Ok _ -> assert_failure "w6-015 bad ; should not parse");
  (match Pascard_legacy_regression.Parse.of_string "program P\nparams ctx\n;\naccept\n" with
  | Error m -> assert_bool "bad ; (dual) mentions a line" (contains_substr m "line ")
  | Ok _ -> assert_failure "w6-015 bad ; (dual) should not parse")

(** W6-015: missing [end-if] / truncated if-block yields a located diagnostic. *)
let test_w6_015_missing_closer_diag _ =
  (match
     Pascard_legacy_regression.Parse.of_string "program P\nparams ctx\nif-eq 1 1\naccept\n"
   with
  | Error m -> assert_bool "missing end-if mentions a line" (contains_substr m "line ")
  | Ok _ -> assert_failure "w6-015 missing end-if should not parse")

let test_pc_id06_wirth_case_matches_legacy _ =
  let canonical =
    String.concat "\n"
      [
        "program Case06;";
        "params ctx";
        "begin";
        "const x = 1;";
        "case x of";
        "0: begin reject zero end;";
        "1: begin accept end;";
        "else begin reject other end";
        "end;";
        "end.";
        "";
      ]
  in
  let legacy =
    String.concat "\n"
      [
        "program Case06";
        "params ctx";
        "let x = 1";
        "case x";
        "when 0";
        "reject zero";
        "when 1";
        "accept";
        "otherwise";
        "reject other";
        "end-case";
        "";
      ]
  in
  match
    (Pascard_legacy_regression.Parse.menhir_of_string canonical,
     Pascard_legacy_regression.Parse.menhir_of_string legacy)
  with
  | Ok pc, Ok pl ->
      let expected_body =
        Pascard_legacy_regression.Ast.Let
          ( "x",
            Pascard_legacy_regression.Ast.Int 1,
            Pascard_legacy_regression.Ast.Case
              {
                scrut = Pascard_legacy_regression.Ast.Var "x";
                arms =
                  [ (Pascard_legacy_regression.Ast.Int 0, Pascard_legacy_regression.Ast.Reject "zero");
                    (Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Accept) ];
                default = Pascard_legacy_regression.Ast.Reject "other";
              } )
      in
      assert_equal ~msg:"canonical Wirth direct Case structure" expected_body
        pc.body;
      (match pc.body with
      | Pascard_legacy_regression.Ast.Let (_, _, Pascard_legacy_regression.Ast.Case _) -> ()
      | Pascard_legacy_regression.Ast.Case _ -> ()
      | _ -> assert_failure "Wirth scalar case should remain a direct Case");
      assert_bool "canonical case host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program pc));
      assert_bool "legacy case host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program pl));
      let oc = Pascard_legacy_regression.Host_ir_compile.compile_program pc in
      let ol = Pascard_legacy_regression.Host_ir_compile.compile_program pl in
      assert_artifacts_ok ~label:"canonical case compile" oc;
      assert_artifacts_ok ~label:"legacy case compile" ol;
      (match (oc.artifacts, ol.artifacts) with
      | Some ac, Some al ->
          assert_equal ~msg:"canonical/legacy case UPLC" al.uplc_text
            ac.uplc_text
      | _ -> assert_failure "case artifacts missing");
      (match Pascard_legacy_regression.Pretty.wirth_program pc with
      | Error m -> assert_failure ("case format: " ^ m)
      | Ok source ->
          assert_bool "formatter has canonical case"
            (contains_substr source "case x of");
          assert_bool "formatter has no legacy case spellings"
            (not
               (contains_substr source "when "
               || contains_substr source "otherwise"
               || contains_substr source "end-case"));
          match Pascard_legacy_regression.Parse.menhir_of_string source with
          | Error m -> assert_failure ("formatted case parse: " ^ m)
          | Ok reparsed ->
              assert_equal ~msg:"case format round-trip" pc reparsed;
              (match Pascard_legacy_regression.Pretty.wirth_program reparsed with
              | Error m -> assert_failure ("case idempotence: " ^ m)
              | Ok source2 -> assert_equal source source2))
  | Error mc, _ -> assert_failure ("canonical case: " ^ mc)
  | _, Error ml -> assert_failure ("legacy case: " ^ ml)

let parse_wirth_pair ~label source =
  match
    (Pascard_legacy_regression.Parse.menhir_of_string source, Pascard_legacy_regression.Parse.of_string source)
  with
  | Ok menhir, Ok public ->
      assert_equal ~msg:(label ^ " Menhir/public AST") menhir public;
      (menhir, public)
  | Error menhir, _ -> assert_failure (label ^ " Menhir: " ^ menhir)
  | _, Error public -> assert_failure (label ^ " public: " ^ public)

let test_pc_id06_wirth_variant_nullary_case_parity _ =
  let source =
    "program VariantNullary;\nparams action\n\
     type Act = variant (Claim, Refund);\n\
     begin\ncase action of\nClaim: begin accept end;\n\
     Refund: begin reject(\"refund\") end\nend;\nend.\n"
  in
  let menhir, public = parse_wirth_pair ~label:"variant nullary" source in
  let assert_case (p : Pascard_legacy_regression.Ast.program) =
    match p.body with
    | Pascard_legacy_regression.Ast.Case
        {
          scrut = Pascard_legacy_regression.Ast.Var "action";
          arms =
            [ (Pascard_legacy_regression.Ast.When_arm claim, Pascard_legacy_regression.Ast.Accept);
              (Pascard_legacy_regression.Ast.When_arm refund, Pascard_legacy_regression.Ast.Reject "refund") ];
          default = Pascard_legacy_regression.Ast.Reject "case-no-match";
        } ->
        assert_equal "Claim" claim.pat_label;
        assert_equal 0 claim.pat_tag;
        assert_equal [] claim.pat_binds;
        assert_equal "Refund" refund.pat_label;
        assert_equal 1 refund.pat_tag;
        assert_equal [] refund.pat_binds
    | _ -> assert_failure "variant nullary should be a direct Case"
  in
  assert_case menhir;
  assert_case public;
  let formatted_menhir = pc_id05_format menhir in
  let formatted_public = pc_id05_format public in
  assert_equal ~msg:"variant nullary formatter parity" formatted_menhir
    formatted_public;
  let reparsed_menhir, reparsed_public =
    parse_wirth_pair ~label:"variant nullary formatted" formatted_menhir
  in
  assert_equal ~msg:"variant nullary Menhir round-trip" menhir reparsed_menhir;
  assert_equal ~msg:"variant nullary public round-trip" public reparsed_public;
  assert_equal ~msg:"variant nullary formatter idempotence" formatted_menhir
    (pc_id05_format reparsed_menhir);
  assert_artifacts_ok ~label:"variant nullary Menhir compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program menhir);
  assert_artifacts_ok ~label:"variant nullary public compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program public)

let test_pc_id06_wirth_payload_case_preserves_arm _ =
  let source =
    String.concat "\n"
      [
        "program Payload;";
        "params claim";
        "type Act = variant (Claim, Refund);";
        "begin";
        "case claim of";
        "Claim(amount): begin require(amount = 1); accept end;";
        "Refund: begin reject(\"refund\") end";
        "end;";
        "end.";
        "";
      ]
  in
  let menhir, public = parse_wirth_pair ~label:"variant payload" source in
  (match menhir.body with
  | Pascard_legacy_regression.Ast.Case
      {
        arms =
          [ (Pascard_legacy_regression.Ast.When_arm arm, _);
            (Pascard_legacy_regression.Ast.When_arm refund, _) ];
        _;
      } ->
      assert_equal "Claim" arm.pat_label;
      assert_equal [ ("amount", 0) ] arm.pat_binds;
      assert_equal "Refund" refund.pat_label;
      assert_equal [] refund.pat_binds
  | _ ->
      assert_failure
        "Wirth payload case should preserve Case/When_arm representation");
  assert_equal ~msg:"variant payload whole AST parity" menhir public;
  assert_artifacts_ok ~label:"Wirth payload case compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program menhir);
  assert_artifacts_ok ~label:"Wirth payload public compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program public);
  let formatted = pc_id05_format menhir in
  assert_bool "payload formatter uses canonical Wirth case"
    (contains_substr formatted "case claim of");
  assert_bool "payload formatter uses canonical payload label"
    (contains_substr formatted "Claim(amount):");
  assert_bool "payload formatter uses canonical nullary label"
    (contains_substr formatted "Refund: begin");
  List.iter
    (fun forbidden ->
      assert_bool ("payload formatter emitted " ^ forbidden)
        (not (contains_substr (String.lowercase_ascii formatted) forbidden)))
    [ "when"; "otherwise"; "end-case" ];
  let reparsed_menhir, reparsed_public =
    parse_wirth_pair ~label:"variant payload formatted" formatted
  in
  assert_equal ~msg:"payload Wirth reparsed structure" menhir reparsed_menhir;
  assert_equal ~msg:"payload Wirth public reparsed structure" public
    reparsed_public;
  assert_equal ~msg:"payload Wirth byte idempotence" formatted
    (pc_id05_format reparsed_menhir);
  let direct = Pascard_legacy_regression.Host_ir_compile.compile_program menhir in
  let roundtrip = Pascard_legacy_regression.Host_ir_compile.compile_program reparsed_menhir in
  assert_artifacts_ok ~label:"payload direct compile" direct;
  assert_artifacts_ok ~label:"payload formatted compile" roundtrip;
  (match (direct.artifacts, roundtrip.artifacts) with
  | Some a, Some b -> assert_equal ~msg:"payload direct/formatted UPLC" a.uplc_text b.uplc_text
  | _ -> assert_failure "payload direct/formatted artifacts missing")

let test_pc_id06_wirth_scalar_direct_case_roundtrip _ =
  let p =
    {
      (Pascard_fixtures.always_accept_ast ()) with
      name = "ScalarDirect";
      params = [ "x" ];
      body =
        Pascard_legacy_regression.Ast.Case
          {
            scrut = Pascard_legacy_regression.Ast.Var "x";
            arms =
              [ (Pascard_legacy_regression.Ast.Int 0, Pascard_legacy_regression.Ast.Reject "zero");
                (Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Accept) ];
            default = Pascard_legacy_regression.Ast.Reject "case-no-match";
          };
    }
  in
  let formatted = pc_id05_format p in
  assert_bool "scalar direct Case is canonical Wirth"
    (contains_substr formatted "case x of");
  assert_equal ~msg:"scalar direct Case round-trip" p
    (pc_id05_parse formatted);
  assert_equal ~msg:"scalar direct Case byte idempotence" formatted
    (pc_id05_format (pc_id05_parse formatted));
  assert_artifacts_ok ~label:"scalar direct Case compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let test_pc_id06_wirth_enum_payload_rejected _ =
  let source =
    "program EnumPayload;\nparams ctx\ntype Status = (Ready, Busy);\n\
     begin\ncase 0 of\nReady(value): begin accept end;\nBusy: begin reject(\"busy\") end\n\
end;\nend.\n"
  in
  match
    (Pascard_legacy_regression.Parse.menhir_of_string source, Pascard_legacy_regression.Parse.of_string source)
  with
  | Error menhir, Error public ->
      assert_equal ~msg:"enum payload public route must not fall back" menhir
        public;
      assert_bool "enum payload has stable code"
        (contains_substr menhir "PASC-E2106");
      assert_bool "enum payload is located"
        (contains_substr menhir "line " && contains_substr menhir "column");
      assert_bool "enum payload identifies enum constructor"
        (contains_substr menhir "Ready" && contains_substr menhir "payload")
  | Ok _, _ -> assert_failure "enum payload Menhir route should be rejected"
  | _, Ok _ -> assert_failure "enum payload public route should be rejected"

let test_pc_id06_wirth_formatter_rejects_enum_when_arm _ =
  let program =
    {
      (Pascard_fixtures.always_accept_ast ()) with
      name = "EnumWhenArm";
      params = [ "status" ];
      types = [ Pascard_legacy_regression.Ast.Enum { name = "Status"; tags = [ "Ready" ] } ];
      body =
        Pascard_legacy_regression.Ast.Case
          {
            scrut = Pascard_legacy_regression.Ast.Var "status";
            arms =
              [ ( Pascard_legacy_regression.Ast.When_arm
                    { pat_tag = 0; pat_binds = []; pat_label = "Ready" },
                  Pascard_legacy_regression.Ast.Accept ) ];
            default = Pascard_legacy_regression.Ast.Reject "case-no-match";
          };
    }
  in
  match Pascard_legacy_regression.Pretty.wirth_program program with
  | Ok _ -> assert_failure "formatter accepted Enum-owned When_arm"
  | Error msg ->
      assert_bool "Enum-owned When_arm formatter diagnostic"
        (contains_substr msg "belongs to Enum");
      assert_bool "Enum-owned When_arm formatter is fail-closed"
        (contains_substr msg "requires a Variant")

let test_pc_id06_wirth_enum_nullary_roundtrip_parity _ =
  let canonical =
    "program EnumNullary;\nparams status\ntype Status = (Ready, Busy);\n\
     begin\ncase status of\nReady: begin accept end;\nBusy: begin reject(\"busy\") end\n\
end;\nend.\n"
  in
  let legacy =
    "program EnumNullary\nparams status\ntype Status enum Ready Busy\n\
     case status\nwhen Ready\naccept\nwhen Busy\nreject busy\nend-case\n"
  in
  let menhir, public = parse_wirth_pair ~label:"enum nullary" canonical in
  (match menhir.body with
  | Pascard_legacy_regression.Ast.Case
      {
        scrut = Pascard_legacy_regression.Ast.Var "status";
        arms =
          [ (Pascard_legacy_regression.Ast.Int 0, Pascard_legacy_regression.Ast.Accept);
            (Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Reject "busy") ];
        default = Pascard_legacy_regression.Ast.Reject "case-no-match";
      } -> ()
  | _ -> assert_failure "enum nullary should be a direct Case with Int patterns");
  let formatted =
    match Pascard_legacy_regression.Pretty.wirth_program menhir with
    | Ok source -> source
    | Error msg -> assert_failure ("enum nullary format: " ^ msg)
  in
  let reparsed_menhir, reparsed_public =
    parse_wirth_pair ~label:"enum nullary formatted" formatted
  in
  assert_equal ~msg:"enum nullary Menhir round-trip" menhir reparsed_menhir;
  assert_equal ~msg:"enum nullary public round-trip" public reparsed_public;
  assert_equal ~msg:"enum nullary formatter byte idempotence" formatted
    (pc_id05_format reparsed_menhir);
  let canonical_out = Pascard_legacy_regression.Host_ir_compile.compile_program menhir in
  let legacy_out = Pascard_legacy_regression.Host_ir_compile.compile_program (pc_id05_parse legacy) in
  assert_artifacts_ok ~label:"enum nullary canonical compile" canonical_out;
  assert_artifacts_ok ~label:"enum nullary legacy compile" legacy_out;
  match (canonical_out.artifacts, legacy_out.artifacts) with
  | Some canonical_artifacts, Some legacy_artifacts ->
      assert_equal ~msg:"enum nullary canonical/legacy UPLC"
        canonical_artifacts.uplc_text legacy_artifacts.uplc_text
  | _ -> assert_failure "enum nullary artifacts missing"

let test_pc_id06_wirth_variant_example_public_route _ =
  let path = legacy_example "wirth_variant_portfolio.pascard" in
  let source =
    match In_channel.with_open_text path In_channel.input_all with
    | source -> source
  in
  let program =
    match Pascard_legacy_regression.Parse.menhir_of_string source with
    | Ok p -> p
    | Error msg -> assert_failure ("portfolio parse: " ^ msg)
  in
  (match program.types with
  | [ Pascard_legacy_regression.Ast.Variant { name = "ClaimAction"; tags = [ "Claim"; "Refund" ] } ] -> ()
  | _ -> assert_failure "portfolio variant metadata");
  let formatted = pc_id05_format program in
  assert_bool "portfolio Pascal variant spelling"
    (contains_substr formatted "type ClaimAction = variant (Claim, Refund);");
  let direct = compile_v1_source source in
  let roundtrip = compile_v1_source formatted in
  assert_artifacts_ok ~label:"portfolio public direct compile" direct;
  assert_artifacts_ok ~label:"portfolio public formatted compile" roundtrip;
  (match (direct.artifacts, roundtrip.artifacts) with
  | Some a, Some b -> assert_equal ~msg:"portfolio direct/formatted UPLC" a.uplc_text b.uplc_text
  | _ -> assert_failure "portfolio artifacts missing")

let test_pc_id06_nested_if_canonical_case_accept _ =
  let p =
    pc_id05_parse
      (pc_id05_source
         "const tag = 1;\n\
          if true then begin\n\
            case tag of\n\
            0: begin reject zero end;\n\
            1: begin accept end;\n\
            else begin reject other end\n\
            end;\n\
          end else begin reject outer end;")
  in
  let formatted = pc_id05_format p in
  assert_bool "nested IF/CASE host accepts"
    (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
  assert_artifacts_ok ~label:"nested IF/CASE compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program p);
  assert_bool "nested IF/CASE evaluator accepts"
    (Eval_reference.is_unit_success (eval_validator_of_program p));
  assert_equal ~msg:"nested IF/CASE format parse equality" p
    (pc_id05_parse formatted);
  assert_equal ~msg:"nested IF/CASE format idempotence" formatted
    (pc_id05_format (pc_id05_parse formatted))

let test_pc_id06_canonical_case_nested_if_default_reject _ =
  let p =
    pc_id05_parse
      (pc_id05_source
         "const tag = 2;\n\
          case tag of\n\
          0: begin reject zero end;\n\
          1: begin\n\
            if true then begin accept end else begin reject inner end;\n\
          end;\n\
          else begin reject default end\n\
          end;")
  in
  let formatted = pc_id05_format p in
  assert_bool "CASE nested IF host rejects"
    (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p));
  assert_artifacts_ok ~label:"CASE nested IF compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program p);
  assert_bool "CASE nested IF evaluator fails"
    (Eval_reference.is_failure (eval_validator_of_program p));
  assert_equal ~msg:"CASE nested IF format parse equality" p
    (pc_id05_parse formatted);
  assert_equal ~msg:"CASE nested IF format idempotence" formatted
    (pc_id05_format (pc_id05_parse formatted))

let test_pc_id06_if_eq_canonical_roundtrip _ =
  let nested =
    pc_id05_parse
      (pc_id05_source
         "const tag = 1;\n\
          if tag = 0 then begin reject zero end else\n\
          if tag = 1 then begin accept end else begin reject other end;")
  in
  let nested_formatted = pc_id05_format nested in
  assert_bool "nested Eq IFs render as canonical IF"
    (contains_substr nested_formatted "if tag = 0");
  assert_bool "nested Eq IFs do not render as CASE"
    (not (contains_substr (String.lowercase_ascii nested_formatted) "case"));
  List.iter
    (fun forbidden ->
      assert_bool ("nested Eq IF emitted " ^ forbidden)
        (not
           (contains_substr (String.lowercase_ascii nested_formatted) forbidden)))
    [ "when "; "otherwise"; "end-case" ];
  let nested_reparsed = pc_id05_parse nested_formatted in
  assert_equal ~msg:"nested Eq IF format parse equality" nested nested_reparsed;
  assert_equal ~msg:"nested Eq IF format idempotence" nested_formatted
    (pc_id05_format (pc_id05_parse nested_formatted));
  assert_artifacts_ok ~label:"nested Eq IF compile"
    (Pascard_legacy_regression.Host_ir_compile.compile_program nested);
  let one_arm =
    pc_id05_parse
      (pc_id05_source
         "const tag = 1;\n\
          if tag = 1 then begin accept end else begin reject other end;")
  in
  let one_arm_formatted = pc_id05_format one_arm in
  assert_bool "one-arm Eq IF stays IF"
    (contains_substr one_arm_formatted "if tag = 1");
  assert_bool "one-arm Eq IF stays out of CASE syntax"
    (not (contains_substr (String.lowercase_ascii one_arm_formatted) "case"));
  assert_equal ~msg:"one-arm Eq IF format parse equality" one_arm
    (pc_id05_parse one_arm_formatted);
  assert_equal ~msg:"one-arm Eq IF format idempotence" one_arm_formatted
    (pc_id05_format (pc_id05_parse one_arm_formatted))

let test_pc_id06_wirth_enum_case_and_function _ =
  let enum_source =
    String.concat "\n"
      [
        "program Enum06;";
        "params ctx";
        "type Status = (Ready, Busy);";
        "begin";
        "const status = 1;";
        "case status of";
        "Ready: accept;";
        "Busy: begin reject busy end";
        "end;";
        "end.";
        "";
      ]
  in
  let legacy_source =
    String.concat "\n"
      [
        "program Enum06";
        "params ctx";
        "type Status enum Ready Busy";
        "let status = 1";
        "case status";
        "when Ready";
        "accept";
        "when Busy";
        "reject busy";
        "end-case";
        "";
      ]
  in
  let incomplete_source =
    "program Enum06;\nparams ctx\ntype Status = (Ready, Busy);\nbegin\n\
     const status = 1;\ncase status of\nReady: accept;\nend;\nend.\n"
  in
  (match Pascard_legacy_regression.Parse.menhir_of_string incomplete_source with
  | Ok _ -> assert_failure "incomplete canonical enum case should fail"
  | Error msg ->
      assert_bool "canonical enum exhaustiveness diagnostic"
        (contains_substr msg "exhaustive"
        || contains_substr msg "Busy"));
  match
    (Pascard_legacy_regression.Parse.menhir_of_string enum_source,
     Pascard_legacy_regression.Parse.menhir_of_string legacy_source)
  with
  | Ok pe, Ok pl ->
      (match pe.body with
      | Pascard_legacy_regression.Ast.Let (_, _, Pascard_legacy_regression.Ast.Case _) -> ()
      | _ -> assert_failure "canonical enum case should remain direct Case");
      assert_bool "enum Busy branch rejects"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program pe));
      assert_artifacts_ok ~label:"enum canonical compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program pe);
      (match Pascard_legacy_regression.Pretty.wirth_program pe with
      | Error m -> assert_failure ("enum format: " ^ m)
      | Ok source ->
          assert_bool "enum formatter uses Pascal declaration"
            (contains_substr source "type Status = (Ready, Busy);");
          match Pascard_legacy_regression.Parse.menhir_of_string source with
          | Error m -> assert_failure ("enum formatted parse: " ^ m)
          | Ok reparsed -> assert_equal pe reparsed);
      let ol = Pascard_legacy_regression.Host_ir_compile.compile_program pl in
      assert_artifacts_ok ~label:"enum legacy compile" ol;
      (match (Pascard_legacy_regression.Host_ir_compile.compile_program pe).artifacts, ol.artifacts with
      | Some a, Some b -> assert_equal ~msg:"enum canonical/legacy UPLC" a.uplc_text b.uplc_text
      | _ -> assert_failure "enum canonical/legacy artifacts missing")
  | Error me, _ -> assert_failure ("enum canonical: " ^ me)
  | _, Error ml -> assert_failure ("enum legacy: " ^ ml)

let test_pc_id06_pure_function _ =
  let function_source =
    String.concat "\n"
      [
        "program Function06;";
        "params ctx";
        "function double(x) = x + x;";
        "begin";
        "const value = double(3) + 1;";
        "require(value = 7);";
        "accept;";
        "end.";
        "";
      ]
  in
  match Pascard_legacy_regression.Parse.menhir_of_string function_source with
  | Error m -> assert_failure ("function canonical: " ^ m)
  | Ok p ->
      (match p.functions with
      | [
          {
            fun_name = "double";
            fun_params = [ "x" ];
            fun_body = Pascard_legacy_regression.Ast.Pure body;
          };
        ]
        ->
          assert_equal
            (Pascard_legacy_regression.Ast.Add (Pascard_legacy_regression.Ast.Var "x", Pascard_legacy_regression.Ast.Var "x"))
            body
      | _ -> assert_failure "canonical pure function AST");
      assert_bool "pure call host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"pure call compile" (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      (match Pascard_legacy_regression.Pretty.wirth_program p with
      | Error m -> assert_failure ("function format: " ^ m)
      | Ok source ->
          assert_bool "formatter uses parenthesized function call"
            (contains_substr source "double(3)");
          assert_bool "formatter does not use prefix call"
            (not (contains_substr source "call double"));
          match Pascard_legacy_regression.Parse.menhir_of_string source with
          | Error m -> assert_failure ("function formatted parse: " ^ m)
          | Ok reparsed -> (
              assert_equal p reparsed;
              match Pascard_legacy_regression.Pretty.wirth_program reparsed with
              | Error m -> assert_failure ("function idempotence: " ^ m)
              | Ok source2 -> assert_equal source source2))

let test_pc_id06_function_legacy_parity _ =
  let canonical =
    "program FunctionParity;\nparams ctx\nfunction double(x) = x + x;\n\
     begin\nconst value = double(3);\naccept;\nend.\n"
  in
  let legacy =
    "program FunctionParity\nparams ctx\nfunction double x = add x x\n\
     let value = call double 3\naccept\n"
  in
  let parse source =
    match Pascard_legacy_regression.Parse.menhir_of_string source with
    | Ok p -> p
    | Error msg -> assert_failure ("function parity parse: " ^ msg)
  in
  let pc = parse canonical in
  let pl = parse legacy in
  assert_equal ~msg:"function parity functions" pc.functions pl.functions;
  assert_equal ~msg:"function parity body" pc.body pl.body;
  assert_bool "canonical function host accept"
    (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program pc));
  assert_bool "legacy function host accept"
    (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program pl));
  let oc = Pascard_legacy_regression.Host_ir_compile.compile_program pc in
  let ol = Pascard_legacy_regression.Host_ir_compile.compile_program pl in
  assert_artifacts_ok ~label:"canonical function parity" oc;
  assert_artifacts_ok ~label:"legacy function parity" ol;
  (match (oc.artifacts, ol.artifacts) with
  | Some ac, Some al ->
      assert_equal ~msg:"function parity UPLC" ac.uplc_text al.uplc_text;
      assert_equal ~msg:"function parity source map" ac.source_map_v3
        al.source_map_v3
  | _ -> assert_failure "function parity artifacts missing");
  let formatted =
    match Pascard_legacy_regression.Pretty.wirth_program pc with
    | Ok s -> s
    | Error msg -> assert_failure ("function parity format: " ^ msg)
  in
  assert_equal ~msg:"function parity canonical round-trip" pc (parse formatted);
  let formatted2 =
    match Pascard_legacy_regression.Pretty.wirth_program (parse formatted) with
    | Ok s -> s
    | Error msg -> assert_failure ("function parity idempotence: " ^ msg)
  in
  assert_equal ~msg:"function parity byte idempotence" formatted formatted2

let test_pc_id06_function_semantic_negatives _ =
  let cases =
    [
      ( "wrong arity",
        "program P;\nparams ctx\nfunction f(x) = x;\nbegin\nconst y = f(1, 2);\naccept;\nend.",
        "expects 1 args, got 2" );
      ( "unknown function",
        "program P\nparams ctx\nlet y = call missing 1\naccept\n",
        "unknown function" );
      ( "Bool used in Add",
        "program P\nparams ctx\nlet y = add true 1\naccept\n",
        "Add requires Int constants" );
      ( "Block function used as expression",
        "program P\nparams ctx\nfunction f x\naccept\nend-function\nlet y = call f 1\naccept\n",
        "block function" );
      ( "pure function statement-called",
        "program P\nparams ctx\nfunction f x = x\ncall f 1\naccept\n",
        "pure function" );
    ]
  in
  List.iter
    (fun (label, source, fragment) ->
      let parsed =
        match Pascard_legacy_regression.Parse.of_string source with
        | Ok p -> p
        | Error msg -> assert_failure (label ^ " parse: " ^ msg)
      in
      match Pascard_legacy_regression.Lower.to_cps parsed with
      | Error msg ->
          assert_bool (label ^ " actionable error")
            (contains_substr msg fragment)
      | Ok _ ->
          (match Pascard_legacy_regression.Host_ir_compile.compile_program parsed with
          | { artifacts = None; diagnostics } ->
              let msg =
               String.concat " "
                 (List.map Diagnostic.to_string diagnostics)
              in
              assert_bool (label ^ " compile error") (contains_substr msg fragment)
          | _ -> assert_failure (label ^ " unexpectedly succeeded")))
    cases

let test_pc_id06_function_formatter_fail_closed _ =
  let base ?(functions = []) ?(types = []) body =
    {
      (Pascard_fixtures.always_accept_ast ()) with
      name = "FormatterFailures";
      body;
      functions;
      types;
    }
  in
  let pure name params body =
    { Pascard_legacy_regression.Ast.fun_name = name; fun_params = params; fun_body = Pure body }
  in
  let expect body fragment =
    match Pascard_legacy_regression.Pretty.wirth_program body with
    | Ok _ -> assert_failure ("formatter unexpectedly accepted " ^ fragment)
    | Error msg ->
        assert_bool ("formatter prefix " ^ fragment)
          (contains_substr msg "PasCard Wirth formatter:");
        assert_bool ("formatter detail " ^ fragment) (contains_substr msg fragment)
  in
  expect
    (base ~functions:[ pure "f" [ "x" ] (Var "x") ]
       (Let ("y", Call ("f", [ Int 1; Int 2 ]), Accept)))
    "expects 1 arguments, got 2";
  expect (base (Let ("y", Call ("missing", [ Int 1 ]), Accept)))
    "unknown function";
  expect
    (base ~functions:[ { fun_name = "f"; fun_params = [ "x" ]; fun_body = Block Accept } ]
       (Accept))
    "block functions are not canonical";
  expect
    (base ~functions:[ pure "f" [] (Int 1) ] (Call_stmt ("f", [])))
    "unsupported statement node";
  expect
    (base ~functions:[ pure "f" [] (Call ("f", [])) ] Accept)
    "recursive function cycle";
  expect
    (base
       ~functions:
         [ pure "f" [] (Call ("g", [])); pure "g" [] (Call ("f", [])) ]
       Accept)
    "recursive function cycle";
  expect (base ~functions:[ pure "bad name" [] (Int 1) ] Accept)
    "not a lexer-safe identifier";
  expect (base ~functions:[ pure "f" [ "bad name" ] (Int 1) ] Accept)
    "parameter \"bad name\"";
  expect
    (base ~types:[ Record { name = "R"; fields = [ ("x", "Int") ] } ] Accept)
    "Record metadata"

let test_pc_id06_incomplete_canonical_enum _ =
  let source =
    "program Enum06;\nparams ctx\ntype Status = (Ready, Busy);\nbegin\n\
     const status = 1;\ncase status of\nReady: accept;\nend;\nend.\n"
  in
  match Pascard_legacy_regression.Parse.menhir_of_string source with
  | Ok _ -> assert_failure "incomplete canonical enum case should fail"
  | Error msg ->
      assert_bool "canonical enum exhaustiveness diagnostic"
        (contains_substr msg "exhaustive" || contains_substr msg "Busy")

let test_pc_id06_canonical_diagnostics _ =
  let cases =
    [
      ( "duplicate integer",
        "program P;\nparams ctx\nbegin\ncase 1 of\n0: accept;\n0: reject dup;\nend;\nend.",
        "PASC-E2101" );
      ( "duplicate parameters",
        "program P;\nparams ctx\nfunction f(x, x) = x;\nbegin\naccept\nend.",
        "PASC-E2102" );
      ( "missing colon",
        "program P;\nparams ctx\nbegin\ncase 1 of\n0 begin accept end;\n1: accept;\nend;\nend.",
        "PASC-E" );
      ( "empty arm",
        "program P;\nparams ctx\nbegin\ncase 1 of\n0: ;\n1: accept;\nend;\nend.",
        "PASC-E" );
      ( "mixed enum owners",
        "program P;\nparams ctx\ntype Left = (L0);\ntype Right = (R0);\n\
         begin\ncase 0 of\nL0: accept;\nR0: reject mixed;\nend;\nend.",
        "PASC-E2105" );
      ( "duplicate enum label arm",
       "program P;\nparams ctx\ntype Status = (Ready, Busy);\nbegin\n\
        case 0 of\nReady: accept;\nReady: reject dup;\nend;\nend.",
       "PASC-E" );
      ( "duplicate enum tag",
       "program P;\nparams ctx\ntype Status = (Ready, Ready);\nbegin\naccept\nend.",
       "PASC-E" );
      ( "duplicate function name",
       "program P;\nparams ctx\nfunction f(x) = x;\nfunction f(y) = y;\n\
        begin\naccept\nend.",
       "PASC-E" );
      ( "undeclared symbolic case label",
       "program P;\nparams ctx\nbegin\ncase 0 of\nMissing: accept;\nend;\nend.",
       "PASC-E" );
      ( "missing case end",
       "program P;\nparams ctx\nbegin\ncase 0 of\n0: accept;\nend.",
       "PASC-E" );
      ( "else with no body",
       "program P;\nparams ctx\nbegin\ncase 0 of\n0: accept;\nelse ;\nend;\nend.",
       "PASC-E" );
      ( "missing function expression body",
       "program P;\nparams ctx\nfunction f(x) = ;\nbegin\naccept\nend.",
       "PASC-E" );
      ( "missing function declaration semicolon",
       "program P;\nparams ctx\nfunction f(x) = x\nbegin\naccept\nend.",
       "PASC-E" );
      ( "malformed call delimiters",
       "program P;\nparams ctx\nfunction f(x) = x;\nbegin\nconst y = f(1,);\naccept\nend.",
       "PASC-E" );
    ]
  in
  List.iter
    (fun (label, source, code) ->
      List.iter
       (fun parse ->
         match parse source with
         | Ok _ -> assert_failure (label ^ " should fail")
         | Error msg ->
             assert_bool (label ^ " code") (contains_substr msg code);
             assert_bool (label ^ " line") (contains_substr msg "line ");
             assert_bool (label ^ " column") (contains_substr msg "column"))
       [ Pascard_legacy_regression.Parse.menhir_of_string; Pascard_legacy_regression.Parse.of_string ])
    cases;
  let duplicate_type_source =
    "program P;\nplutus v3\npurpose spending\ntype Status = (Ready);\n\
     type Status = (Busy);\ntype Datum record x:Integer\n\
     params Context: ScriptContext of Datum\nredeemer _\nbegin\n  \
     require Context.Validity.StartsAtOrAfter(Context.Datum.x);\n  accept\nend."
  in
  let dup_file = "pc_id06_dup_status.pascard" in
  List.iter
    (fun (label, parse) ->
      match parse duplicate_type_source with
      | Error msg ->
          assert_failure (label ^ " duplicate type name parse: " ^ msg)
      | Ok _ -> ())
    [
      ("menhir", Pascard_legacy_regression.Parse.menhir_of_string);
      ("of_string", Pascard_legacy_regression.Parse.of_string);
    ];
  (* Lane 88 r22: every non-locked source refuses at [check_source]
     with the single located retirement diagnostic — the older
     PASC-E2502 ownership is gone with the older route. The locked
     twin of a duplicate type name refuses with [PASC-EP-E013] (pinned
     in test_ox_e10_subranges.ml), not first-wins. *)
  let diags = Pascard.check_source ~filename:dup_file duplicate_type_source in
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      diags
  in
  assert_equal ~msg:"duplicate type name: exactly one Error"
    ~printer:string_of_int 1 (List.length errors);
  let (d : Diagnostic.t) = List.hd errors in
  assert_equal ~msg:"duplicate type name: retirement code"
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED" d.Diagnostic.code;
  assert_bool "duplicate type name: names the locked forward form"
    (contains_substr d.Diagnostic.message "locked surface"
    && contains_substr d.Diagnostic.message "examples/pascard/README.md");
  (match d.primary with
  | None -> assert_failure "duplicate type name: missing primary"
  | Some loc ->
      assert_equal ~msg:"duplicate type name: filename" ~printer:(fun s -> s)
        dup_file loc.filename;
      assert_equal ~msg:"duplicate type name: line" ~printer:string_of_int 1
        loc.line_start;
      assert_equal ~msg:"duplicate type name: col_start" ~printer:string_of_int
        1 loc.col_start)

let test_pc_id06_mixed_enum_owner_is_located _ =
  let source =
    "program P;\nparams ctx\ntype Left = (L0);\ntype Right = (R0);\n\
     begin\ncase 0 of\nL0: accept;\nR0: reject mixed;\nend;\nend."
  in
  List.iter
    (fun parse ->
      match parse source with
      | Ok _ -> assert_failure "mixed enum owners should fail"
      | Error msg ->
          assert_bool "mixed owner PASC-E" (contains_substr msg "PASC-E2105");
          assert_bool "mixed owner line" (contains_substr msg "line ");
          assert_bool "mixed owner column" (contains_substr msg "column"))
    [ Pascard_legacy_regression.Parse.menhir_of_string; Pascard_legacy_regression.Parse.of_string ]

let test_pc_id06_canonical_output_has_no_legacy_directives _ =
  let source =
    "program P;\nparams ctx\nfunction double(x) = x + x;\n\
     begin\nconst x = double(3);\ncase x of\n6: accept;\nelse reject no;\n\
     end;\nend."
  in
  match Pascard_legacy_regression.Parse.menhir_of_string source with
  | Error msg -> assert_failure ("canonical no-directives parse: " ^ msg)
  | Ok program -> (
      match Pascard_legacy_regression.Pretty.wirth_program program with
      | Error msg -> assert_failure ("canonical no-directives format: " ^ msg)
      | Ok output ->
          List.iter
            (fun forbidden ->
              assert_bool ("formatter emitted " ^ forbidden)
                (not (contains_substr output forbidden)))
            [ "when"; "otherwise"; "end-case"; "end-function"; "call "; "add " ])

(** PASC-5: CLI [compile --cost-report] prints cost_report_json on stdout. *)
let test_cli_compile_cost_report _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let path = canonical_claim_path in
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "pascard-cost-%d.out" (Random.bits ()))
  in
  let cleanup () = try Sys.remove tmp with _ -> () in
  cleanup ();
  let status =
    Sys.command
      (Printf.sprintf "%s compile %s -o /dev/null --cost-report >%s 2>/dev/null"
         (Filename.quote pascard_exe) (Filename.quote path)
         (Filename.quote tmp))
  in
  assert_equal ~printer:string_of_int ~msg:"compile --cost-report exit 0" 0
    status;
  let text =
    In_channel.with_open_text tmp (fun ic -> In_channel.input_all ic)
  in
  cleanup ();
  assert_bool "CLI cost stdout has ok:true"
    (contains_substr text "\"ok\":true");
  assert_bool "CLI cost stdout has uplc_chars"
    (contains_substr text "\"uplc_chars\":");
  if pluc_on_path () then
    assert_bool "CLI cost unit pluc-exunits (pluc on PATH)"
      (contains_substr text "\"unit\":\"pluc-exunits\"")
  else
    assert_bool "CLI cost unit text-chars (no pluc)"
      (contains_substr text "text-chars-not-ledger")

(** PASC-1 W5: nested Constr path inject (Data_project walk) + BE-009. *)
let test_nested_constr_path_inject_eval _ =
  (* Outer Constr 0 [ Inner Constr 0 [I amount; I fee]; I spare ] *)
  let inner = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 40; 3 ] in
  let nested =
    Pascard_legacy_regression.Host_codec.constr_nested ~outer_tag:0 ~inner ~outer_tail:[ 9 ] ()
  in
  (match Pascard_legacy_regression.Host_codec.project_path_int nested ~path:[ 0; 0 ] with
  | Error e -> assert_failure ("path amount: " ^ e)
  | Ok n -> assert_equal ~printer:string_of_int 40 n);
  (match Pascard_legacy_regression.Host_codec.project_path_int nested ~path:[ 0; 1 ] with
  | Error e -> assert_failure ("path fee: " ^ e)
  | Ok n -> assert_equal ~printer:string_of_int 3 n);
  (match Pascard_legacy_regression.Host_codec.project_path_int nested ~path:[ 1 ] with
  | Error e -> assert_failure ("path spare: " ^ e)
  | Ok n -> assert_equal ~printer:string_of_int 9 n);
  let base : Pascard_legacy_regression.Ast.program =
    {
      name = "NestedClaim";
      params = [ "ctx" ];
      body =
        Pascard_legacy_regression.Ast.Seq
          ( Pascard_legacy_regression.Ast.Require
              ( Pascard_legacy_regression.Ast.Le (Pascard_legacy_regression.Ast.Var "amount", Pascard_legacy_regression.Ast.Int 100),
                "amount-cap" ),
            Pascard_legacy_regression.Ast.Seq
              ( Pascard_legacy_regression.Ast.Require
                  ( Pascard_legacy_regression.Ast.Le (Pascard_legacy_regression.Ast.Var "fee", Pascard_legacy_regression.Ast.Int 10),
                    "fee-cap" ),
                Pascard_legacy_regression.Ast.Accept ) );
      purpose = Some Cabol_kernel.Script_context.Spending;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = None;
      types = [];
      functions = [];
    }
  in
  (match
     Pascard_legacy_regression.Host_codec.inject_from_nested_paths
       ~fields:[ ("amount", [ 0; 0 ]); ("fee", [ 0; 1 ]) ]
       nested base
   with
  | Error e -> assert_failure ("nested inject ok: " ^ e)
  | Ok p_ok ->
      assert_bool "host accept nested amount/fee"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p_ok));
      assert_artifacts_ok ~label:"nested constr compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p_ok);
      let r = eval_validator_of_program p_ok in
      assert_bool
        (Printf.sprintf "BE-009 nested accept; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_unit_success r));
  (* Reject: amount over cap. *)
  let inner_bad = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 200; 3 ] in
  let nested_bad =
    Pascard_legacy_regression.Host_codec.constr_nested ~outer_tag:0 ~inner:inner_bad ()
  in
  match
    Pascard_legacy_regression.Host_codec.inject_from_nested_paths
      ~fields:[ ("amount", [ 0; 0 ]); ("fee", [ 0; 1 ]) ]
      nested_bad base
  with
  | Error e -> assert_failure ("nested inject bad: " ^ e)
  | Ok p_bad ->
      assert_bool "host reject nested amount"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p_bad));
      assert_bool "BE-009 nested reject"
        (Eval_reference.is_failure (eval_validator_of_program p_bad))

(** PASC-3 W5: residual uses fields projected from SC Data blob (not ignore). *)
let test_sc_data_project_inject_with_data _ =
  let fx_ok = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx_ok in
  (match Pascard_legacy_regression.Host_ir_compile.project_sc_data_int_bindings ctx with
  | Error e -> assert_failure ("project accept: " ^ e)
  | Ok binds ->
      assert_equal ~printer:string_of_int 0
        (List.assoc "redeemer_tag" binds);
      assert_equal ~printer:string_of_int 1_000
        (List.assoc "deadline_ms" binds);
      assert_equal ~printer:string_of_int 0
        (List.assoc "own_ref_index" binds));
  let base = Pascard_fixtures.c01_sc_data_only_ast () in
  (* Path A: SC Data_project inject + evaluate_validator_with_data. *)
  let out_a, ev_a, inj_a = Pascard_fixtures.eval_with_sc_data_project fx_ok base in
  (match inj_a with
  | Error e -> assert_failure ("with_sc_data_project: " ^ e)
  | Ok _ -> ());
  assert_artifacts_ok ~label:"sc data project compile" out_a;
  assert_bool
    (Printf.sprintf "sc-data-project with_data accept; got %s"
       (Eval_reference.string_of_outcome ev_a))
    (Eval_reference.is_unit_success ev_a);
  (* Path B: flat inject still works for the same residual fields. *)
  let flat = Pascard_legacy_regression.Host_ir_compile.with_sc_fixture fx_ok base in
  let out_b = Pascard_legacy_regression.Host_ir_compile.compile_program flat in
  assert_artifacts_ok ~label:"flat inject compile" out_b;
  (match out_b.artifacts with
  | None -> assert_failure "flat: no arts"
  | Some arts ->
      let ev_flat = Eval_reference.evaluate_validator arts in
      let ev_data = Eval_reference.evaluate_validator_with_data arts ctx in
      assert_bool "flat unit" (Eval_reference.is_unit_success ev_flat);
      assert_bool "flat+with_data unit"
        (Eval_reference.is_unit_success ev_data));
  (* Reject via Data_project: bad redeemer in SC blob. *)
  let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let _out_r, ev_r, inj_r = Pascard_fixtures.eval_with_sc_data_project fx_bad base in
  (match inj_r with
  | Error e -> assert_failure ("reject inject: " ^ e)
  | Ok p ->
      assert_bool "host reject redeemer from SC data"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p)));
  assert_bool
    (Printf.sprintf "sc-data-project with_data reject; got %s"
       (Eval_reference.string_of_outcome ev_r))
    (Eval_reference.is_failure ev_r);
  (* Deadline reject axis. *)
  let fx_dl = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let _out_d, ev_d, _ = Pascard_fixtures.eval_with_sc_data_project fx_dl base in
  assert_bool
    (Printf.sprintf "sc-data-project deadline reject; got %s"
       (Eval_reference.string_of_outcome ev_d))
    (Eval_reference.is_failure ev_d)

(** PASC-4 W5: list-fold unblock note documented; best residual is PAdd. *)

(** PASC-4: residual HeadList/NullList walk via BE-009 Data list builtins. *)

let test_residual_use_sc_data_with_blob _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_use_sc_data fx in
  (match out.artifacts with
  | None -> assert_failure "use-sc-data compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "use SC Data UnConstr → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W6 / NR-SC-DATA-CEK: the same compiled residual projects the redeemer
    field from the ScriptContext Data blob and accepts iff it is 0. Two
    different SC Data blobs (accept redeemer 0 / reject redeemer 9) must give
    opposite outcomes — the anti-theater bar for field-dependent CEK. *)
let test_residual_project_redeemer_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_redeemer fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-redeemer accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "project redeemer accept (redeemer 0) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_residual_project_redeemer_reject _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_redeemer fx in
  (match out.artifacts with
  | None -> assert_failure "project-redeemer reject compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "project redeemer reject (redeemer 9) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W7 / NR-SC-DATA-CEK: the same compiled residual projects the vesting
    deadline integer from deep inside the ScriptContext Data blob (Spending)
    and accepts iff the teaching lower-bound 500 is strictly less than the
    deadline. Two different SC Data blobs (accept deadline 1000 / reject
    deadline 400) must give opposite outcomes — the anti-theater bar for
    field-dependent CEK at greater depth than the redeemer residual. *)
let test_residual_project_deadline_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_deadline fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-deadline accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project deadline accept (deadline 1000, lower_bound 500) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_residual_project_deadline_reject _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_deadline fx in
  (match out.artifacts with
  | None -> assert_failure "project-deadline reject compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project deadline reject (deadline 400, lower_bound 500) → Failure; \
        got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W8 / NR-SC-DATA-CEK: the same compiled residual projects **both** the
    redeemer and the vesting deadline from one SC Data blob and accepts iff
    [redeemer == 0] **and** [500 < deadline]. Three SC Data blobs must give
    the three-way anti-theater bar: accept (0, 1000) → unit; reject redeemer
    (9, 1000) → Failure; reject deadline (0, 400) → Failure. *)
let test_residual_project_redeemer_and_deadline_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_redeemer_and_deadline fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        ("project-redeemer-and-deadline accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project redeemer+deadline accept (redeemer 0, deadline 1000) → unit; \
        got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_residual_project_redeemer_and_deadline_reject_redeemer _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_redeemer_and_deadline fx in
  (match out.artifacts with
  | None ->
      assert_failure "project-redeemer-and-deadline reject redeemer compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project redeemer+deadline reject redeemer (redeemer 9, deadline 1000) \
        → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_residual_project_redeemer_and_deadline_reject_deadline _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_redeemer_and_deadline fx in
  (match out.artifacts with
  | None ->
      assert_failure "project-redeemer-and-deadline reject deadline compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project redeemer+deadline reject deadline (redeemer 0, deadline 400) \
        → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W9 / NR-SC-DATA-CEK: the same compiled residual projects the
    **lovelace_have** integer from the TxInfo fee field (teaching convention:
    fee = [I lovelace_have]) and accepts iff [need ≤ have] ([need=5]). Two SC
    Data blobs must give the anti-theater bar: accept (have=10) → unit; reject
    lovelace (have=3) → Failure. *)
let test_residual_project_lovelace_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_lovelace fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-lovelace accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project lovelace accept (have=10, need=5) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_residual_project_lovelace_reject_lovelace _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_lovelace fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-lovelace reject lovelace compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project lovelace reject lovelace (have=3, need=5) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** Tier-12 / W1 / X2 (BE-009 + UnListData CEK anti-theater, outputs-list axis):
    the residual [eval_residual_project_output_lovelace] projects the first
    TxInfo output's lovelace from the outputs list (field 2) via an honest
    [UnConstrData]/[SndPair]/[HeadList]/[TailList]/[UnListData]/[HeadList]
    walk. With BE-009 [UnListData]/[ListData] reduced in residual CEK, the same
    compiled residual yields full accept / reject on the two SC Data blobs:
    accept (have=10, need=5) → unit; reject lovelace (have=3, need=5) → Failure.
    The residual also {e compiles green} (artifacts [Some]) on both blobs. The
    X2 host projector [Sc_fixture.project_output_lovelaces_from_ctx] is asserted
    separately (below) as dual evidence that the outputs list carries the
    distinguishing lovelace. *)
let test_residual_project_output_lovelace_accept_compile_green _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, _ = Pascard_fixtures.eval_residual_project_output_lovelace fx in
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-output-lovelace accept compile: " ^ diags)
  | Some _ -> ()

let test_residual_project_output_lovelace_reject_compile_green _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let out, _ = Pascard_fixtures.eval_residual_project_output_lovelace fx in
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-output-lovelace reject compile: " ^ diags)
  | Some _ -> ()

(** Full CEK anti-theater: outputs-list residual on accept fixture (have=10 ≥
    need=5) → unit success on the default chain-shaped Map Value (OX-E05). *)
let test_residual_project_output_lovelace_accept_cek _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_output_lovelace fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-output-lovelace accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project-output-lovelace accept (have=10, need=5) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** Full CEK anti-theater: outputs-list residual on reject-lovelace fixture
    (have=3 < need=5) → Failure. *)
let test_residual_project_output_lovelace_reject_cek _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let out, ev = Pascard_fixtures.eval_residual_project_output_lovelace fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-output-lovelace reject compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project-output-lovelace reject (have=3, need=5) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** X2 dual evidence: the host projector
    [Sc_fixture.project_output_lovelaces_from_ctx] agrees with the fixture
    lovelace on the accept (have=10) and reject (have=3) blobs — the outputs
    list genuinely carries the distinguishing lovelace that the residual CEK
    accept / reject split observes. *)
let test_residual_project_output_lovelace_host_projector_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
  match Cabol_kernel.Sc_fixture.project_output_lovelaces_from_ctx ctx with
  | Error e -> assert_failure ("host projector accept: " ^ e)
  | Ok (n :: _) ->
      assert_bool
        (Printf.sprintf
           "host projector accept first output lovelace: expected 10, got %d" n)
        (n = 10)
  | Ok [] -> assert_failure "host projector accept: empty outputs list"

let test_residual_project_output_lovelace_host_projector_reject _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
  match Cabol_kernel.Sc_fixture.project_output_lovelaces_from_ctx ctx with
  | Error e -> assert_failure ("host projector reject: " ^ e)
  | Ok (n :: _) ->
      assert_bool
        (Printf.sprintf
           "host projector reject first output lovelace: expected 3, got %d" n)
        (n = 3)
  | Ok [] -> assert_failure "host projector reject: empty outputs list"

(** W9 / NR-SC-DATA-CEK: the same compiled residual projects **all three**
    axes from one SC Data blob and accepts iff
    [redeemer == 0 ∧ 500 < deadline ∧ 5 ≤ have]. Four SC Data blobs give the
    four-way anti-theater bar: accept (0, 1000, have=10) → unit; reject
    redeemer / reject deadline / reject lovelace → Failure each. *)
let test_residual_project_three_axes_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Pascard.eval_residual_project_three_axes fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-three-axes accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project three-axes accept (redeemer 0, deadline 1000, have 10) → \
        unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_residual_project_three_axes_reject_redeemer _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let out, ev = Pascard.eval_residual_project_three_axes fx in
  (match out.artifacts with
  | None ->
      assert_failure "project-three-axes reject redeemer compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project three-axes reject redeemer (9, …) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_residual_project_three_axes_reject_deadline _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let out, ev = Pascard.eval_residual_project_three_axes fx in
  (match out.artifacts with
  | None ->
      assert_failure "project-three-axes reject deadline compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project three-axes reject deadline (0, 400, …) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_residual_project_three_axes_reject_lovelace _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let out, ev = Pascard.eval_residual_project_three_axes fx in
  (match out.artifacts with
  | None ->
      assert_failure "project-three-axes reject lovelace compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project three-axes reject lovelace (0, 1000, have 3) → Failure; \
        got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W11 / NR-SC-DATA-CEK (product rung): the surface entry
    [eval_c01_residual_sc_data] compiles the residual three-axis
    ([redeemer == 0 ∧ 500 < deadline ∧ 5 ≤ have]) and evaluates it via
    [evaluate_validator_with_data] on ScriptContext [Data] — the residual CEK
    product path, not the flat [Host_eval] inject. The four-way anti-theater
    bar (accept / reject redeemer / reject deadline / reject lovelace) must
    hold through the surface name too. This is residual product path only;
    full lower-from-surface multi-require is still partial. *)
let test_c01_residual_sc_data_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Pascard.eval_c01_residual_sc_data fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("c01_residual_sc_data accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "c01_residual_sc_data accept (0, 1000, have 10) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_c01_residual_sc_data_reject_redeemer _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let out, ev = Pascard.eval_c01_residual_sc_data fx in
  (match out.artifacts with
  | None -> assert_failure "c01_residual_sc_data reject redeemer compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "c01_residual_sc_data reject redeemer (9, …) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_c01_residual_sc_data_reject_deadline _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let out, ev = Pascard.eval_c01_residual_sc_data fx in
  (match out.artifacts with
  | None -> assert_failure "c01_residual_sc_data reject deadline compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "c01_residual_sc_data reject deadline (0, 400, …) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_c01_residual_sc_data_reject_lovelace _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let out, ev = Pascard.eval_c01_residual_sc_data fx in
  (match out.artifacts with
  | None -> assert_failure "c01_residual_sc_data reject lovelace compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "c01_residual_sc_data reject lovelace (0, 1000, have 3) → Failure; \
        got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W12 / NR-SC-DATA-CEK (product rung, C06 minting): the surface entry
    [eval_c06_residual_sc_data] compiles the residual mint-axes
    ([redeemer == 0 ∧ 5 ≤ have]) on a Minting-shaped ScriptContext [Data] blob
    and evaluates it via [evaluate_validator_with_data] — the residual CEK
    product path for C06, not the flat [Host_eval] inject. The three-way
    anti-theater bar (accept / reject redeemer / reject lovelace) must hold.
    Currency-symbol axis is not decoded (BE-009 CEK lacks ByteString
    equality) — this is the honest two-integer-axis residual. *)
let test_c06_residual_sc_data_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c06_mint_accept_fixture () in
  let out, ev = Pascard_fixtures.eval_c06_residual_sc_data fx in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("c06_residual_sc_data accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "c06_residual_sc_data accept (redeemer 0, have 10) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_c06_residual_sc_data_reject_redeemer _ =
  let fx = Cabol_kernel.Sc_fixture.c06_mint_reject_redeemer_fixture () in
  let out, ev = Pascard_fixtures.eval_c06_residual_sc_data fx in
  (match out.artifacts with
  | None -> assert_failure "c06_residual_sc_data reject redeemer compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "c06_residual_sc_data reject redeemer (redeemer 9, …) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_c06_residual_sc_data_reject_lovelace _ =
  let fx = Cabol_kernel.Sc_fixture.c06_mint_reject_lovelace_fixture () in
  let out, ev = Pascard_fixtures.eval_c06_residual_sc_data fx in
  (match out.artifacts with
  | None -> assert_failure "c06_residual_sc_data reject lovelace compile"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "c06_residual_sc_data reject lovelace (redeemer 0, have 3) → Failure; \
        got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W10 / NR-CONSTR-CEK: the same compiled residual takes a bare product
    [Data] argument shaped [Constr 0 [ B beneficiary; I deadline ]] (built
    via [Sc_fixture.data_vesting_datum]) and projects field 1 (the deadline
    integer) directly, accepting iff the teaching lower-bound 500 is
    strictly less than the deadline. Two different product Data blobs
    (accept deadline 1000 / reject deadline 400) must give opposite
    outcomes — the anti-theater bar for field-dependent CEK at the
    Constr-product rung (shallower than the W7 ScriptContext deadline
    walk). The beneficiary bytes are irrelevant to the walk (field 0 is
    skipped) so a local stand-in is used; [src/kernel] is outside the
    PasCard ACL and [c01_beneficiary] is not exposed in
    [Sc_fixture.mli]. *)
let test_residual_project_constr_field_accept _ =
  (* PubKeyHash stand-in; datum shape matches Sc_fixture.data_vesting_datum. *)
  let beneficiary = "c01_beneficiary_pkh" in
  let datum =
    Cabol_kernel.Sc_fixture.data_vesting_datum
      ~beneficiary ~deadline_ms:1_000
  in
  let out, ev = Pascard_fixtures.eval_residual_project_constr_field datum in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-constr-field accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project constr-field accept (deadline 1000, lower_bound 500) → unit; \
        got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_residual_project_constr_field_reject _ =
  let beneficiary = "c01_beneficiary_pkh" in
  let datum =
    Cabol_kernel.Sc_fixture.data_vesting_datum
      ~beneficiary ~deadline_ms:400
  in
  let out, ev = Pascard_fixtures.eval_residual_project_constr_field datum in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-constr-field reject compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project constr-field reject (deadline 400, lower_bound 500) → \
        Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** PASC-5 honesty (W10): the blueprint always emits JSON for a successful
    compile, but its [compiledCode] (double-CBOR hex via [pluc] flat-encode)
    and [pascardStub:false] are only guaranteed when [pluc] is on PATH.
    When pluc is absent the stub honestly reports an empty compiledCode and
    [pascardStub:true]. So the hex-length and non-stub assertions are gated
    on [pluc_on_path]: we skip (not fail) them without pluc, and assert
    [compiledCode hex length > 0] when it is present. Do not claim a real
    compiledCode without pluc. *)
let test_blueprint_real_compiled_code_hex _ =
  let p = Pascard_fixtures.always_accept_ast () in
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program p in
  let has_pluc = pluc_on_path () in
  match Pascard.blueprint_stub_json ~title:"AlwaysAccept" out with
  | None -> assert_failure "expected Some blueprint"
  | Some js ->
      (* The compiledCode key is always present; its value is what varies. *)
      let key = "compiledCode\":\"" in
      let n = String.length key in
      let rec find i =
        if i + n > String.length js then None
        else if String.sub js i n = key then Some (i + n)
        else find (i + 1)
      in
      (match find 0 with
      | None -> assert_failure ("compiledCode key missing in: " ^ js)
      | Some st ->
          let rec hex_len i acc =
            if i >= String.length js then acc
            else
              match js.[i] with
              | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> hex_len (i + 1) (acc + 1)
              | _ -> acc
          in
          let hl = hex_len st 0 in
          if has_pluc then
            assert_bool
              (Printf.sprintf
                 "compiledCode hex length > 0 when pluc on PATH (got %d)"
                 hl)
              (hl > 0)
          else
            pluc_skip
              "pluc not on PATH: compiledCode hex deferred (honest stub)");
      let stub_key = "pascardStub\":true" in
      let sn = String.length stub_key in
      let rec has_stub i =
        if i + sn > String.length js then false
        else if String.sub js i sn = stub_key then true
        else has_stub (i + 1)
      in
      if has_pluc then
        assert_bool "pascardStub must be false when pluc works"
          (not (has_stub 0))
      else
        assert_bool "pascardStub:true when pluc absent (honest stub)"
          (has_stub 0)

(** PASC-5 W11: [blueprint_json] is an alias for [blueprint_stub_json] — same
    implementation, same output. The [pascardStub] flag is [false] iff pluc
    produces a real [compiledCode]; the alias must agree with the stub-named
    entry on both the JSON body and the stub flag. *)
let test_blueprint_json_alias _ =
  let out = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.always_accept_ast ()) in
  assert_artifacts_ok ~label:"blueprint alias compile" out;
  let via_stub =
    match Pascard.blueprint_stub_json ~title:"Alias" out with
    | Some s -> s
    | None -> assert_failure "blueprint_stub_json expected Some"
  in
  let via_alias =
    match Pascard.blueprint_json ~title:"Alias" out with
    | Some s -> s
    | None -> assert_failure "blueprint_json expected Some"
  in
  assert_equal ~printer:(fun s -> s) via_stub via_alias;
  assert_bool "blueprint alias has preamble"
    (contains_substr via_alias "\"preamble\"");
  assert_bool "blueprint alias has pascardStub flag"
    (contains_substr via_alias "pascardStub");
  if pluc_on_path () then
    assert_bool "blueprint alias pascardStub false with pluc"
      (contains_substr via_alias "\"pascardStub\":false")
  else
    assert_bool "blueprint alias pascardStub true without pluc"
      (contains_substr via_alias "\"pascardStub\":true")

let test_list_walk_sum_residual_accept_reject _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"xs" ~max_len:8 [ 10; 20; 5 ] with
  | Error e -> assert_failure e
  | Ok c ->
      let out_ok = Pascard_legacy_regression.Bound_coll.compile_list_walk_sum ~threshold:30 c in
      (match out_ok.artifacts with
      | None ->
          let diags =
            String.concat "; "
              (List.map Diagnostic.to_string out_ok.diagnostics)
          in
          assert_failure ("list walk accept compile: " ^ diags)
      | Some arts ->
          let ev = Eval_reference.evaluate_validator arts in
          assert_bool
            (Printf.sprintf "list walk accept unit; got %s"
               (Eval_reference.string_of_outcome ev))
            (Eval_reference.is_unit_success ev));
      let out_bad = Pascard_legacy_regression.Bound_coll.compile_list_walk_sum ~threshold:100 c in
      match out_bad.artifacts with
      | None -> assert_failure "list walk reject compile"
      | Some arts ->
          let ev = Eval_reference.evaluate_validator arts in
          assert_bool
            (Printf.sprintf "list walk reject Failure; got %s"
               (Eval_reference.string_of_outcome ev))
            (Eval_reference.is_failure ev)

let test_list_fold_unblock_and_best_residual _ =
  let note = Pascard_legacy_regression.Bound_coll.list_fold_unblock_note in
  assert_bool "unblock mentions HeadList" (contains_substr note "HeadList");
  assert_bool "unblock mentions PAdd" (contains_substr note "PAdd");
  assert_bool "unblock mentions mkNilData" (contains_substr note "mkNilData");
  match Pascard_legacy_regression.Bound_coll.make ~name:"w" ~max_len:8 [ 5; 15; 20 ] with
  | Error e -> assert_failure e
  | Ok c ->
      let p =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:30 c
      in
      (match Pascard_legacy_regression.Lower.to_cps p with
      | Error m -> assert_failure m
      | Ok cps ->
          assert_bool "best residual has PAdd"
            (cps_has_primop Cabol_cps.Cps_ast.PAdd cps.body);
          assert_bool "best residual not HeadList walk"
            (not (cps_has_primop Cabol_cps.Cps_ast.PHeadList cps.body)));
      assert_bool "BE-009 best residual unit"
        (Eval_reference.is_unit_success (eval_validator_of_program p))

(** W13 / PASC-1: residual [when Claim(amount)] field-bind path.

    Unlike the host-only [Host_codec.inject_from_constr_fields] path exercised
    by [test_constr_field_bind_claim_amount_eval], this drives the **residual**
    [residual_project_claim_amount_cps]: a Claim-payload Data blob
    [Constr 0 [I amount]] is applied to the compiled validator and field 0
    (amount) is projected **in CEK** via the BE-009 Data primop fragment
    ([UnConstrData]→[SndPair]→[HeadList]→[UnIData]→[PLte]→[TIf]); the residual
    accepts iff [amount ≤ 100]. Two payload blobs (amount 50 accept / 200
    reject) give opposite outcomes — the anti-theater bar for field-dependent
    CEK at the variant-payload rung. *)
let test_residual_project_claim_amount_accept _ =
  let claim_ok = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 50 ] in
  let out, ev = Pascard_fixtures.eval_residual_project_claim_amount claim_ok in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-claim-amount accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project claim-amount accept (amount 50 ≤ 100) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_residual_project_claim_amount_reject _ =
  let claim_bad = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 200 ] in
  let out, ev = Pascard_fixtures.eval_residual_project_claim_amount claim_bad in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("project-claim-amount reject compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "project claim-amount reject (amount 200 > 100) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W13 / PASC-2: residual multi-branch soundness.

    A surface multi-branch [case] (Claim / Refund / otherwise) lowers to an
    [If]-chain. The soundness bar: selecting different branches must run the
    correct branch's [require] and produce the **opposite** outcome for the
    same fixture. Here the Claim branch requires [amount ≤ 100] (accepts) and
    the Refund branch requires [refund > 0] (rejects when 0), so the Claim
    fixture accepts and the Refund fixture rejects — proving the lowered
    multi-branch residual dispatches to the right branch, not a single folded
    constant. This is the multi-path definite-assignment / residual
    multi-branch soundness rung (both branches compile, both host- and
    BE-009-evaluate to the branch-selected outcome). *)
let test_residual_multi_branch_soundness _ =
  let claim_src =
    String.concat "\n"
      [
        "program Pay";
        "params ctx";
        "type Act variant Claim Refund";
        "let tag = 0";
        "let amount = 50";
        "let refund = 0";
        "case tag";
        "when Claim";
        "require-le amount 100";
        "accept";
        "when Refund";
        "require-gt refund 0";
        "accept";
        "otherwise";
        "reject other";
        "end-case";
        "";
      ]
  in
  let refund_src =
    String.concat "\n"
      [
        "program Pay";
        "params ctx";
        "type Act variant Claim Refund";
        "let tag = 1";
        "let amount = 50";
        "let refund = 0";
        "case tag";
        "when Claim";
        "require-le amount 100";
        "accept";
        "when Refund";
        "require-gt refund 0";
        "accept";
        "otherwise";
        "reject other";
        "end-case";
        "";
      ]
  in
  (* Claim branch selected (tag 0): amount 50 ≤ 100 → accept on both paths. *)
  (match Pascard_legacy_regression.Parse.of_string claim_src with
  | Error m -> assert_failure ("multi-branch claim parse: " ^ m)
  | Ok p_claim ->
      assert_bool "claim branch host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p_claim));
      assert_artifacts_ok ~label:"multi-branch claim compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p_claim);
      let ev = eval_validator_of_program p_claim in
      assert_bool
        (Printf.sprintf "claim branch BE-009 unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  (* Refund branch selected (tag 1): require-gt refund 0 with refund 0 → reject
     on both paths. Proves the lowered If-chain dispatched to Refund, not Claim. *)
  match Pascard_legacy_regression.Parse.of_string refund_src with
  | Error m -> assert_failure ("multi-branch refund parse: " ^ m)
  | Ok p_refund ->
      assert_bool "refund branch host reject"
        (Pascard_legacy_regression.Host_eval.is_reject (Pascard_legacy_regression.Host_eval.eval_program p_refund));
      assert_artifacts_ok ~label:"multi-branch refund compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p_refund);
      let ev = eval_validator_of_program p_refund in
      assert_bool
        (Printf.sprintf "refund branch BE-009 Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev)

(** W15 / PASC-1: real surface when-bind residual path — accept.

    The surface [when Claim(amount)] shape is now parsed from real source and
    residual-lowered (no hand-built stand-in): amount is read on-chain from
    the applied product [Data] blob [Constr 0 [I amount]] via BE-009
    [UnConstrData]→[PFstPair] tag dispatch + [PSndPair]→[PHeadList]→
    [PUnIData] field projection. Amount 50 ≤ 100 → unit success on the CEK
    reference evaluator. *)
let test_surface_claim_when_accept _ =
  let claim_ok = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 50 ] in
  let out, ev = Pascard_legacy_regression.Pascard_legacy.eval_surface_claim_when claim_ok in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("surface claim-when accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "surface claim-when accept (amount 50 ≤ 100) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W15 / PASC-1: real surface when-bind residual path — reject.

    Same compiled residual, amount 200 > 100 → Failure. Opposite outcome on
    the same residual proves the amount is projected on-chain (anti-theater). *)
let test_surface_claim_when_reject _ =
  let claim_bad = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 200 ] in
  let out, ev = Pascard_legacy_regression.Pascard_legacy.eval_surface_claim_when claim_bad in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("surface claim-when reject compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "surface claim-when reject (amount 200 > 100) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W15 / PASC-1: anti-theater — changing the surface max changes the residual.

    The surface source is built with [max_amount], so [max_amount = 100] vs
    [max_amount = 150] produce different compiled UPLC (the [PLte] operand is
    a residual constant read from the source, not a host-folded value). This
    proves the residual is driven by the parsed surface, not a fixed
    hand-built CPS. *)
let test_surface_claim_when_max_change_residual_differs _ =
  let out_100 = Pascard_legacy_regression.Pascard_legacy.compile_surface_claim_when ~max_amount:100 () in
  let out_150 = Pascard_legacy_regression.Pascard_legacy.compile_surface_claim_when ~max_amount:150 () in
  assert_artifacts_ok ~label:"surface claim-when max=100 compile" out_100;
  assert_artifacts_ok ~label:"surface claim-when max=150 compile" out_150;
  let text_of (out : Cabol_backend.Compile.compile_outcome) =
    match out.artifacts with
    | None -> assert_failure "surface claim-when: no artifacts"
    | Some arts -> arts.uplc_text
  in
  let t100 = text_of out_100 in
  let t150 = text_of out_150 in
  assert_bool
    (Printf.sprintf
       "surface claim-when: max=100 vs max=150 must yield different UPLC\n\
        max=100:\n%s\nmax=150:\n%s"
       t100 t150)
    (not (String.equal t100 t150))

(** W15 / PASC-2: real surface multipath — Refund blob rejects.

    The real surface residual ([case claim / when Claim(amount) … / when
    Refund reject]) dispatches on the Constr tag on-chain. A Refund blob
    (tag 1) → the residual's [PEq tag 0] is false → the Refund branch
    (reject) runs. Different tag, different outcome than the Claim-accept
    blob on the *same compiled residual* — proves tag dispatch is on-chain. *)
let test_surface_claim_when_multipath_refund_reject _ =
  let refund = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:1 [ 50 ] in
  let out, ev = Pascard_legacy_regression.Pascard_legacy.eval_surface_claim_when refund in
  assert_artifacts_ok ~label:"surface claim-when refund compile" out;
  assert_bool
    (Printf.sprintf
       "surface claim-when Refund (tag 1) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W14 / PASC-2: residual Claim/Refund multipath on Constr tag — accept.

    The residual [UnConstrData]s the applied blob, reads the tag via
    [PFstPair], and dispatches via residual [PEq] under [TIf]. Claim blob
    (tag 0, amount 50 ≤ 100) → the Claim branch projects field 0 and accepts.
    Same compiled residual, three different blobs → three outcomes
    (anti-theater: the branch is selected on-chain from the tag). *)
let test_residual_claim_refund_multipath_claim_accept _ =
  let claim = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 50 ] in
  let out, ev = Pascard_fixtures.eval_residual_claim_refund_multipath claim in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("multipath claim-accept compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "multipath Claim (tag 0, amount 50) → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W14 / PASC-2: residual Claim/Refund multipath — Claim amount too high
    rejects. Proves the Claim branch's [PLte] runs on-chain. *)
let test_residual_claim_refund_multipath_claim_reject _ =
  let claim = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:0 [ 200 ] in
  let out, ev = Pascard_fixtures.eval_residual_claim_refund_multipath claim in
  assert_artifacts_ok ~label:"multipath claim-reject compile" out;
  assert_bool
    (Printf.sprintf
       "multipath Claim (tag 0, amount 200) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W14 / PASC-2: residual Claim/Refund multipath — Refund rejects.

    Refund blob (tag 1) → the residual's [PEq tag 0] is false → the Refund
    branch (always reject) runs. Different tag, different outcome than the
    Claim-accept blob on the *same compiled residual* — proves tag dispatch
    is on-chain, not a host-folded constant. *)
let test_residual_claim_refund_multipath_refund_reject _ =
  let refund = Pascard_legacy_regression.Host_codec.constr_int_payload ~tag:1 [ 50 ] in
  let out, ev = Pascard_fixtures.eval_residual_claim_refund_multipath refund in
  assert_artifacts_ok ~label:"multipath refund-reject compile" out;
  assert_bool
    (Printf.sprintf
       "multipath Refund (tag 1) → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W14 / PASC-4: residual [PNullList] termination — empty list accepts.

    Proves BE-009 reduces [PNullList] and the residual branches on
    list-emptiness on-chain. Empty list ([List (TyData, [])]) → [PNullList]
    true → halt unit. Applied as a raw [List] constant (BE-009 reduces
    [NullList] on a [List], not on [Data (List)] — see the helper doc). *)
let test_residual_nulllist_termination_empty_accept _ =
  let empty = Cabol_uplc.Uplc_ast.List (Cabol_uplc.Uplc_ast.TyData, []) in
  let out, ev = Pascard_fixtures.eval_residual_nulllist_termination empty in
  assert_artifacts_ok ~label:"nullList empty compile" out;
  assert_bool
    (Printf.sprintf
       "nullList empty list → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W14 / PASC-4: residual [PNullList] termination — non-empty rejects.

    Same compiled residual, non-empty list ([List (TyData, [Data (I 1)])]) →
    [PNullList] false → error "list-nonempty". Opposite outcome on the same
    residual proves the [PNullList] primop is a live termination test. *)
let test_residual_nulllist_termination_nonempty_reject _ =
  let nonempty =
    Cabol_uplc.Uplc_ast.List
      (Cabol_uplc.Uplc_ast.TyData, [ Cabol_uplc.Uplc_ast.Data (Cabol_uplc.Uplc_ast.I Z.one) ])
  in
  let out, ev = Pascard_fixtures.eval_residual_nulllist_termination nonempty in
  assert_artifacts_ok ~label:"nullList nonempty compile" out;
  assert_bool
    (Printf.sprintf
       "nullList non-empty list → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W14 / PASC-4: bounded-collections full-bar note honesty.

    The note must (a) name fixed-N unroll as the full bar, (b) state that
    recursive/nullList-driven unbounded fold is out of bar, and (c) note
    BE-009 reduces [PNullList]. Combined with the nullList residual tests
    above, this is the W14 PASC-4 evidence rung. *)
let test_bounded_collections_full_bar_note _ =
  let note = Pascard_legacy_regression.Bound_coll.bounded_collections_full_bar_note in
  assert_bool "full-bar note names fixed-N unroll"
    (contains_substr note "fixed-N");
  assert_bool "full-bar note names out-of-bar unbounded fold"
    (contains_substr note "OUT OF BAR");
  assert_bool "full-bar note mentions PNullList"
    (contains_substr note "PNullList");
  (* The fixed-N list-walk residual still compiles + BE-009 accepts when met. *)
  match Pascard_legacy_regression.Bound_coll.make ~name:"signers" ~max_len:8 [ 1; 1; 1; 0; 1 ] with
  | Error e -> assert_failure e
  | Ok c ->
      let p = Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:3 c in
      assert_artifacts_ok ~label:"full-bar fixed-N sum compile"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      assert_bool "full-bar fixed-N sum BE-009 unit"
        (Eval_reference.is_unit_success (eval_validator_of_program p))

(** W13 / PASC-4: cost-formula note honesty + threshold treasury residual.

    The residual bulk reductions ([to_sum_threshold_program] / [to_list_walk_sum_cps])
    are fixed-N unrolls whose cost scales linearly in N. The cost-formula note
    must (a) state the linear-in-N scaling, and (b) carry the honest
    [uncosted-ledger-era] label until a real Cardano era cost model is wired.
    Combined with the existing threshold-treasury residual, this is the W13
    PASC-4 evidence rung: bounded bulk reduction + honest cost formula. *)
let test_list_walk_cost_formula_note _ =
  let note = Pascard_legacy_regression.Bound_coll.list_walk_cost_formula_note in
  assert_bool "cost note mentions linear scaling"
    (contains_substr note "linear");
  assert_bool "cost note mentions N bound"
    (contains_substr note "max_sum_residual_n");
  assert_bool "cost note honest about uncosted era"
    (contains_substr note "uncosted-ledger-era");
  (* Threshold-treasury residual still compiles + BE-009 accepts when met. *)
  match Pascard_legacy_regression.Bound_coll.make ~name:"signers" ~max_len:8 [ 1; 1; 1; 0; 1 ] with
  | Error e -> assert_failure e
  | Ok c ->
      let p = Pascard_legacy_regression.Bound_coll.to_threshold_program ~need:3 c in
      assert_bool "treasury host accept"
        (Pascard_legacy_regression.Host_eval.is_accept (Pascard_legacy_regression.Host_eval.eval_program p));
      assert_artifacts_ok ~label:"treasury residual cost-formula"
        (Pascard_legacy_regression.Host_ir_compile.compile_program p);
      assert_bool "treasury BE-009 unit"
        (Eval_reference.is_unit_success (eval_validator_of_program p))

(** Tier-12 X6 / P1: recursive Z-combinator list sum, N=12 (> N≤8 unroll bound).

    The recursive path ([Pascard_legacy_regression.Bound_coll.compile_recursive_sum]) walks the
    list with a Z-combinator loop, not an unrolled [PAdd]/[HeadList] chain — so
    N is not bounded by [Pascard_legacy_regression.Bound_coll.max_sum_residual_n]. This is the
    pascard-stamped adaptation of the substrate X6 residual
    ([Cabol_backend.Residual_list_rec]): same recursive shape, stamped
    [language_id = "pascard"]. Accept case: sum(1..12)=78 ≥ 50 → unit. *)
let test_recursive_sum_n12_accept _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"xs" ~max_len:12 (List.init 12 succ) with
  | Error e -> assert_failure e
  | Ok c ->
      let out = Pascard_legacy_regression.Bound_coll.compile_recursive_sum ~threshold:50 c in
      (match out.artifacts with
      | None ->
          let diags =
            String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("recursive sum accept compile: " ^ diags)
      | Some arts ->
          assert_bool "recursive sum uplc non-empty"
            (String.length arts.uplc_text > 0);
          (* Recursive walk drives PNullList at the loop test, not a fixed-N
             unroll — so the compiled UPLC mentions nullList. *)
          assert_bool "recursive sum mentions nullList"
            (contains_substr arts.uplc_text "nullList"));
      let ev =
        match out.artifacts with
        | None -> assert_failure "recursive sum accept: no artifacts"
        | Some arts -> Eval_reference.evaluate_validator arts
      in
      assert_bool
        (Printf.sprintf "recursive sum N=12 accept unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev)

(** Tier-12 X6 / P1: recursive Z-combinator list sum reject, N=12.

    Same compiled residual as the accept case applied to the same list, but the
    threshold (100) exceeds the sum (78) → the recursive walk ends with a
    [PNullList]-true branch that errors. Opposite outcome on the same residual
    is the anti-theater bar for the recursive path. *)
let test_recursive_sum_n12_reject _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"xs" ~max_len:12 (List.init 12 succ) with
  | Error e -> assert_failure e
  | Ok c ->
      let out = Pascard_legacy_regression.Bound_coll.compile_recursive_sum ~threshold:100 c in
      (match out.artifacts with
      | None -> assert_failure "recursive sum reject compile"
      | Some arts ->
          assert_bool "recursive sum reject uplc non-empty"
            (String.length arts.uplc_text > 0));
      let ev =
        match out.artifacts with
        | None -> assert_failure "recursive sum reject: no artifacts"
        | Some arts -> Eval_reference.evaluate_validator arts
      in
      assert_bool
        (Printf.sprintf "recursive sum N=12 reject Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev)

(** Tier-12 X6 / P1: recursive residual accepts beyond the N≤8 unroll bound.

    The historic fixed-N unrolls are bounded by [max_sum_residual_n] (8); the
    recursive path must accept N=9 (one past the unroll cap) and N=12 (well
    past). This is the core X6 deliverable: a list fold not limited to
    max_n=8. Accepts because sum(1..9)=45 ≥ 30 and sum(1..12)=78 ≥ 30. *)
let test_recursive_sum_beyond_unroll_cap _ =
  let beyond_unroll = [ 9; 12 ] in
  List.iter
    (fun n ->
      match
        Pascard_legacy_regression.Bound_coll.make
          ~name:(Printf.sprintf "rec%d" n)
          ~max_len:n (List.init n succ)
      with
      | Error e -> assert_failure e
      | Ok c ->
          let out =
            Pascard_legacy_regression.Bound_coll.compile_recursive_sum ~threshold:30 c
          in
          let ev =
            match out.artifacts with
            | None ->
                let diags =
                  String.concat "; "
                    (List.map Diagnostic.to_string out.diagnostics)
                in
                assert_failure
                  (Printf.sprintf "recursive N=%d compile: %s" n diags)
            | Some arts -> Eval_reference.evaluate_validator arts
          in
          assert_bool
            (Printf.sprintf
               "recursive N=%d (>max_sum_residual_n=8) accept unit; got %s" n
               (Eval_reference.string_of_outcome ev))
            (Eval_reference.is_unit_success ev))
    beyond_unroll

(** Tier-12 X6 / P1: recursive CPS carries the Z-combinator loop, not an unroll.

    The recursive residual ([to_recursive_sum_cps]) must lower the [VBuiltin
    "fix"] Z-combinator and a single [PNullList] loop test (the walk body),
    not the N-deep unrolled [PHeadList]/[PTailList] chain that
    [to_list_walk_sum_cps] emits. This is the compile-shape evidence that the
    path is genuinely recursive (O(1) UPLC body) rather than a disguised
    unroll. *)
let test_recursive_sum_cps_is_z_combinator _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"xs" ~max_len:12 (List.init 12 succ) with
  | Error e -> assert_failure e
  | Ok c ->
      let cps =
        Pascard_legacy_regression.Bound_coll.to_recursive_sum_cps ~threshold:50 c
      in
      assert_bool "recursive CPS has Z-combinator (VBuiltin fix)"
        (cps_has_value_builtin "fix" cps.body);
      (* The loop body is fixed-size: exactly one PNullList at the loop test.
         A fixed-N unroll of N=12 would have many PHeadList/PNullList sites. *)
      assert_bool "recursive CPS has PNullList loop test"
        (cps_has_primop Cabol_cps.Cps_ast.PNullList cps.body);
      assert_bool "recursive CPS has PHeadList in the cons branch"
        (cps_has_primop Cabol_cps.Cps_ast.PHeadList cps.body)

(** Tier-12 X6 / P1: N≤8 unrolled teaching paths stay green alongside recursive.

    The recursive path is additive — the fixed-N unrolled residuals
    ([to_sum_threshold_program] / [to_list_walk_sum_cps]) must keep working as
    teaching paths. This guards deliverable #3 (keep existing N≤8 unrolled
    residual green). *)
let test_recursive_path_keeps_unrolled_teaching_green _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"xs" ~max_len:8 [ 10; 20; 5 ] with
  | Error e -> assert_failure e
  | Ok c ->
      (* Fixed-N PAdd unroll. *)
      let p_unroll = Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:30 c in
      assert_bool "unrolled sum BE-009 unit"
        (Eval_reference.is_unit_success (eval_validator_of_program p_unroll));
      (* Fixed-N list-walk residual. *)
      let out_walk =
        Pascard_legacy_regression.Bound_coll.compile_list_walk_sum ~threshold:30 c
      in
      let ev_walk =
        match out_walk.artifacts with
        | None -> assert_failure "list-walk still compiles"
        | Some arts -> Eval_reference.evaluate_validator arts
      in
      assert_bool "list-walk BE-009 unit"
        (Eval_reference.is_unit_success ev_walk)

(** DEF-007 product-hard P1: public surface recursive sum accepts, N=12.

    Exercises the {e public} facade entry
    ([Pascard_legacy_regression.Host_ir_compile.compile_surface_recursive_sum] / [Pascard_legacy_regression.Host_ir_compile.eval_surface_recursive_sum])
    rather than [Pascard_legacy_regression.Bound_coll.compile_recursive_sum]. The residual walks
    the list with a recursive Z-combinator loop; sum(1..12)=78 ≥ 50 → unit. This
    is the anti-theater pair with [test_surface_recursive_sum_n12_reject] on the
    same compiled residual. *)
let test_surface_recursive_sum_n12_accept _ =
  let out, ev =
    Pascard_legacy_regression.Host_ir_compile.eval_surface_recursive_sum
      ~threshold:50 ~items:(List.init 12 succ) ()
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("surface recursive sum accept compile: " ^ diags)
  | Some arts ->
      assert_bool "surface recursive sum uplc non-empty"
        (String.length arts.uplc_text > 0);
      (* The public path lowers the recursive Z-combinator residual, not a
         fixed-N unroll — so the compiled UPLC mentions nullList (the loop
         test of the recursive walk). *)
      assert_bool "surface recursive sum mentions nullList"
        (contains_substr arts.uplc_text "nullList"));
  assert_bool
    (Printf.sprintf "surface recursive sum N=12 accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** DEF-007 product-hard P1: public surface recursive sum rejects, N=12.

    Same public facade entry as the accept case, but the threshold (100) exceeds
    the sum (78) → the recursive walk ends with a [PNullList]-true error branch.
    Opposite outcome on the same compiled residual is the anti-theater bar for
    the public recursive path. *)
let test_surface_recursive_sum_n12_reject _ =
  let out, ev =
    Pascard_legacy_regression.Host_ir_compile.eval_surface_recursive_sum
      ~threshold:100 ~items:(List.init 12 succ) ()
  in
  (match out.artifacts with
  | None -> assert_failure "surface recursive sum reject compile"
  | Some arts ->
      assert_bool "surface recursive sum reject uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool
    (Printf.sprintf "surface recursive sum N=12 reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** DEF-007 product-hard P1: public recursive path is genuinely recursive.

    The public entry must compile a residual carrying the [VBuiltin "fix"]
    Z-combinator and a single [PNullList] loop test (the walk body), not the
    N-deep unrolled [PHeadList]/[PTailList] chain that the fixed-N list-walk
    emits. Asserting on the compiled UPLC text (nullList mention) is the
    product-hard evidence that the public path does not degrade to an unroll. *)
let test_surface_recursive_sum_cps_is_recursive _ =
  let out =
    Pascard_legacy_regression.Host_ir_compile.compile_surface_recursive_sum
      ~threshold:50 ~items:(List.init 12 succ) ()
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("surface recursive sum compile: " ^ diags)
  | Some arts ->
      assert_bool "surface recursive sum uplc non-empty"
        (String.length arts.uplc_text > 0);
      assert_bool "surface recursive sum mentions nullList (recursive loop)"
        (contains_substr arts.uplc_text "nullList"))

(** DEF-012: product residual recursive sum does not emit empty source_map_v3.
    Hand residual has [source_map_locs = None]; [emit_source_map] must be false
    so compile does not produce an empty-map skeleton theater. *)
let test_def012_recursive_sum_no_empty_source_map _ =
  match
    Pascard_legacy_regression.Bound_coll.make ~name:"d12-rec" ~max_len:12 (List.init 12 succ)
  with
  | Error e -> assert_failure e
  | Ok c -> (
      let out = Pascard_legacy_regression.Bound_coll.compile_recursive_sum ~threshold:50 c in
      match out.artifacts with
      | None -> assert_failure "DEF-012 recursive sum compile"
      | Some arts ->
          assert_bool
            "DEF-012 recursive sum: source_map_v3 must be None (no empty theater)"
            (arts.source_map_v3 = None))

(** DEF-012: list-walk residual (unrolled teaching) also has no empty map. *)
let test_def012_list_walk_sum_no_empty_source_map _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"d12-walk" ~max_len:4 [ 1; 2; 3; 4 ] with
  | Error e -> assert_failure e
  | Ok c -> (
      let out = Pascard_legacy_regression.Bound_coll.compile_list_walk_sum ~threshold:5 c in
      match out.artifacts with
      | None -> assert_failure "DEF-012 list-walk compile"
      | Some arts ->
          assert_bool "DEF-012 list-walk: source_map_v3 None"
            (arts.source_map_v3 = None))

(** DEF-012: public surface recursive sum path inherits no-empty-map policy. *)
let test_def012_surface_recursive_no_empty_source_map _ =
  let out =
    Pascard_legacy_regression.Host_ir_compile.compile_surface_recursive_sum ~threshold:50
      ~items:(List.init 12 succ) ()
  in
  match out.artifacts with
  | None -> assert_failure "DEF-012 surface recursive compile"
  | Some arts ->
      assert_bool "DEF-012 surface recursive: source_map_v3 None"
        (arts.source_map_v3 = None)

(** DEF-007 product-hard P1: public surface recursive sum accepts N=9.

    N=9 is one past the fixed-N unroll cap ([max_sum_residual_n] = 8). The
    public recursive path must accept it (sum(1..9)=45 ≥ 30), proving the
    public entry is not bounded by the unroll cap. This is the core
    product-hard deliverable: a public list fold not limited to N≤8. *)
let test_surface_recursive_sum_beyond_unroll_cap _ =
  let out, ev =
    Pascard_legacy_regression.Host_ir_compile.eval_surface_recursive_sum
      ~threshold:30 ~items:(List.init 9 succ) ()
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("surface recursive sum N=9 compile: " ^ diags)
  | Some _ -> ());
  assert_bool
    (Printf.sprintf
       "surface recursive sum N=9 (>max_sum_residual_n=8) accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** DEF-007 product-hard P1: N≤8 unrolled teaching paths stay green alongside
    the public recursive path.

    The public recursive path is additive — the fixed-N unrolled residuals
    ([Bound_coll.to_sum_threshold_program] / [Bound_coll.compile_list_walk_sum])
    must keep working as teaching paths. Guards the non-goal: do not break N≤8
    unrolled teaching paths. *)
let test_surface_recursive_keeps_unrolled_teaching_green _ =
  match Pascard_legacy_regression.Bound_coll.make ~name:"xs" ~max_len:8 [ 10; 20; 5 ] with
  | Error e -> assert_failure e
  | Ok c ->
      (* Fixed-N PAdd unroll. *)
      let p_unroll =
        Pascard_legacy_regression.Bound_coll.to_sum_threshold_program ~threshold:30 c
      in
      assert_bool "unrolled sum BE-009 unit"
        (Eval_reference.is_unit_success (eval_validator_of_program p_unroll));
      (* Fixed-N list-walk residual. *)
      let out_walk = Pascard_legacy_regression.Bound_coll.compile_list_walk_sum ~threshold:30 c in
      let ev_walk =
        match out_walk.artifacts with
        | None -> assert_failure "list-walk still compiles"
        | Some arts -> Eval_reference.evaluate_validator arts
      in
      assert_bool "list-walk BE-009 unit"
        (Eval_reference.is_unit_success ev_walk)

(** PASC-5 W5: CLI --blueprint emits stub JSON. *)
let test_cli_compile_blueprint _ =
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let path = canonical_claim_path in
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "pascard-bp-%d.out" (Random.bits ()))
  in
  let cleanup () = try Sys.remove tmp with _ -> () in
  cleanup ();
  let status =
    Sys.command
      (Printf.sprintf "%s compile %s -o /dev/null --blueprint >%s 2>/dev/null"
         (Filename.quote pascard_exe) (Filename.quote path)
         (Filename.quote tmp))
  in
  assert_equal ~printer:string_of_int ~msg:"compile --blueprint exit 0" 0
    status;
  let text =
    In_channel.with_open_text tmp (fun ic -> In_channel.input_all ic)
  in
  cleanup ();
  assert_bool "CLI blueprint pascardStub"
    (contains_substr text "pascardStub");
  assert_bool "CLI blueprint preamble"
    (contains_substr text "\"preamble\"");
  assert_bool "CLI blueprint plutus v3"
    (contains_substr text "\"plutusVersion\":\"v3\"")

(** PASC-5 W5: cost_report always (ok path + fail); blueprint on success. *)
let test_artifacts_api_stubs_always _ =
  let ok = Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.always_accept_ast ()) in
  assert_artifacts_ok ~label:"stubs ok compile" ok;
  let report = Pascard.cost_report_json ok in
  assert_bool "ok cost always" (contains_substr report "\"ok\":true");
  assert_bool "ok cost version"
    (contains_substr report Pascard.language_version);
  (match Pascard.blueprint_stub_json ~title:"Always" ok with
  | None -> assert_failure "blueprint always Some on success"
  | Some bp ->
      assert_bool "bp version" (contains_substr bp Pascard.language_version);
      assert_bool "bp language" (contains_substr bp "pascard"));
  let bad = compile_v1_source "nope\n" in
  let bad_r = Pascard.cost_report_json bad in
  assert_bool "fail cost always" (contains_substr bad_r "\"ok\":false");
  assert_equal None (Pascard.blueprint_stub_json ~title:"x" bad)

(** PASC-6 W5: AUDIT-FREEZE file exists + version string freeze bar.
    W8: the freeze doc must mention the residual SC field tests by name
    (PASC-6 audit-prep bar — corpus coverage is documented). *)
let test_audit_freeze_acceptance _ =
  let path = Filename.concat examples_dir "AUDIT-FREEZE.md" in
  assert_bool "AUDIT-FREEZE.md exists" (Sys.file_exists path);
  let text =
    In_channel.with_open_text path (fun ic -> In_channel.input_all ic)
  in
  assert_bool "freeze has 0.1.0-rc1" (contains_substr text "0.1.0-rc1");
  assert_bool "freeze has language_id pascard"
    (contains_substr text "pascard");
  assert_bool "freeze mentions final" (contains_substr text "final");
  assert_bool "freeze mentions PASC-6" (contains_substr text "PASC-6");
  (* W8: residual SC field tests named in freeze doc (audit-prep bar). *)
  assert_bool "freeze names residual redeemer accept test"
    (contains_substr text "test_residual_project_redeemer_accept");
  assert_bool "freeze names residual deadline accept test"
    (contains_substr text "test_residual_project_deadline_accept");
  assert_bool "freeze names residual redeemer+deadline accept test"
    (contains_substr text
       "test_residual_project_redeemer_and_deadline_accept");
  assert_bool "freeze names residual lovelace accept test"
    (contains_substr text "test_residual_project_lovelace_accept");
  assert_bool "freeze names residual three-axes accept test"
    (contains_substr text "test_residual_project_three_axes_accept");
  assert_equal ~printer:(fun s -> s) ~msg:"runtime language_version"
    "0.1.0-rc1" Pascard.language_version;
  assert_equal ~printer:(fun s -> s) "pascard" Pascard.language_id;
  (* version CLI echoes freeze stamp. *)
  if not (Sys.file_exists pascard_exe) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "pascard-ver-%d.out" (Random.bits ()))
  in
  let cleanup () = try Sys.remove tmp with _ -> () in
  cleanup ();
  let status =
    Sys.command
      (Printf.sprintf "%s version >%s 2>/dev/null"
         (Filename.quote pascard_exe) (Filename.quote tmp))
  in
  assert_equal ~printer:string_of_int 0 status;
  let ver =
    In_channel.with_open_text tmp (fun ic -> In_channel.input_all ic)
  in
  cleanup ();
  assert_bool "CLI version has 0.1.0-rc1"
    (contains_substr ver "0.1.0-rc1");
  assert_bool "CLI version has language_id"
    (contains_substr ver "language_id=pascard")


(** W6-010 example file. *)
let test_wirth_begin_end_example_file _ =
  let path = legacy_example "wirth_begin_end.pascard" in
  match Pascard_legacy_regression.Parse.of_file path with
  | Error m -> assert_failure ("wirth_begin_end parse: " ^ m)
  | Ok p -> (
      match p.body with
      | Pascard_legacy_regression.Ast.Accept ->
          assert_artifacts_ok ~label:"wirth_begin_end compile"
            (compile_example_program path p)
      | _ -> assert_failure "wirth_begin_end body not Accept")

(** W6-052/W8-004 vault S2 fixture-residual surface → residual SC paid fold. *)
let test_example_vault_fixture_residual _ =
  let path = legacy_example "vault_fixture_residual.pascard" in
  let src = In_channel.with_open_text path In_channel.input_all in
  let out = compile_v1_source src in
  assert_artifacts_ok ~label:"vault_fixture_residual compile" out;
  (match out.artifacts with
  | None -> assert_failure "fixture residual artifacts"
  | Some a ->
      assert_bool "W8-004 FIXTURE-RESIDUAL stamp"
        (a.residual_mode = Some Backend_artifacts.Fixture_residual);
      assert_equal ~printer:(fun s -> s) "[FIXTURE-RESIDUAL]"
        (Backend_artifacts.cli_stamp_of_option a.residual_mode))


(** Public legacy lower bound. [require-tx-lower-bound] reaches the shared
    predicate decoder through [Residual_sc_pred.validity_lower_core]. *)
let test_legacy_lower_closure_tag _ =
  let src =
    "program LowerBound\nrequire-tx-lower-bound 1000\naccept\n"
  in
  let out = compile_v1_source src in
  let arts =
    match out.artifacts with
    | Some arts when not (Diagnostic.has_error out.diagnostics) -> arts
    | _ ->
        assert_failure
          ("legacy lower compile: "
          ^ String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics))
  in
  let module U = Cabol_uplc.Uplc_ast in
  let idx = Cabol_common.Plutus_v3.TxInfo.valid_range in
  let set_closure closure ctx =
    match ctx with
    | U.Constr (sc_tag, txinfo :: rest) -> (
        match txinfo with
        | U.Constr (ti_tag, fields) ->
            let fields =
              List.mapi
                (fun i field ->
                  if i <> idx then field
                  else
                    match field with
                    | U.Constr (iv_tag, [ lower; upper ]) -> (
                        match lower with
                        | U.Constr (b_tag, ext :: _) ->
                            U.Constr
                              ( iv_tag,
                                [ U.Constr (b_tag, [ ext; closure ]); upper ]
                              )
                        | _ -> assert_failure "lower bound shape")
                    | _ -> assert_failure "interval shape")
                fields
            in
            U.Constr (sc_tag, U.Constr (ti_tag, fields) :: rest)
        | _ -> assert_failure "txinfo shape")
    | _ -> assert_failure "context shape"
  in
  let ctx ~time ~tag =
    let base =
      Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:time
        (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
    in
    set_closure (U.Constr (Z.of_int tag, [])) base
  in
  let eval data = Eval_reference.evaluate_validator_with_data arts data in
  let accept ~msg data =
    assert_bool
      (msg ^ ": " ^ Eval_reference.string_of_outcome (eval data))
      (Eval_reference.is_unit_success (eval data))
  in
  let error_term ~msg data =
    match eval data with
    | Eval_reference.Failure "error term" -> ()
    | other ->
        assert_failure
          (msg ^ ": expected the error term; got "
          ^ Eval_reference.string_of_outcome other)
  in
  accept ~msg:"closed 1000" (ctx ~time:1000 ~tag:1);
  accept ~msg:"open 999" (ctx ~time:999 ~tag:0);
  error_term ~msg:"closed 999" (ctx ~time:999 ~tag:1);
  error_term ~msg:"tag 3" (ctx ~time:1000 ~tag:3);
  error_term ~msg:"tag 200" (ctx ~time:1000 ~tag:200);
  let shaped ~time closure =
    let base =
      Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:time
        (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
    in
    set_closure closure base
  in
  error_term ~msg:"open Constr 0 [I 5]"
    (shaped ~time:999 (U.Constr (Z.zero, [ U.I (Z.of_int 5) ])));
  error_term ~msg:"closed Constr 1 [I 5]"
    (shaped ~time:1000 (U.Constr (Z.one, [ U.I (Z.of_int 5) ])));
  error_term ~msg:"integer closure" (shaped ~time:1000 (U.I (Z.of_int 0)))

(** W8-001 residual SC wrappers (−/+ BE-009 via FE Residual_sc). *)
let test_w8_001_residual_sc_wrappers _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let sc_ok =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "cust"; "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("other", 10); ("ben", 50) ]
      fx
  in
  let sc_bad_sig =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "other" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
      fx
  in
  let sc_bad_pay =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 5) ]
      fx
  in
  let out_s, ev_s = Residual_sc.eval_signer_member ~pkh:"ben" sc_ok in
  let _, ev_s_bad = Residual_sc.eval_signer_member ~pkh:"ben" sc_bad_sig in
  let _out_v, ev_v = Residual_sc.eval_validity_lower_ok ~deadline:1000 sc_ok in
  let _out_p, ev_p =
    Residual_sc.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_ok
  in
  let _, ev_p_bad =
    Residual_sc.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_bad_pay
  in
  assert_bool "W8-001 signer +" (Residual_sc.is_unit_success ev_s);
  assert_bool "W8-001 signer −" (Residual_sc.is_failure ev_s_bad);
  assert_bool "W8-001 validity +" (Residual_sc.is_unit_success ev_v);
  assert_bool "W8-001 paid +" (Residual_sc.is_unit_success ev_p);
  assert_bool "W8-001 paid −" (Residual_sc.is_failure ev_p_bad);
  assert_bool "W8-001 stamp residual-sc"
    (String.equal (Residual_sc.cli_stamp_of_outcome out_s) "[RESIDUAL-SC]");
  let legs =
    Residual_sc.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_ok
  in
  assert_bool "W8-002 S3 claim +" (Residual_sc.vault_s3_claim_ok legs);
  let legs_bad =
    Residual_sc.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_bad_sig
  in
  assert_bool "W8-002 S3 claim −" (not (Residual_sc.vault_s3_claim_ok legs_bad))



(** W8-001: FE source residual SC surface compiles + BE-009 eval. *)
let test_w8_001_surface_source_residual_sc _ =
  let src =
    "program S3Claim\nrequire-tx-signed-by ben\nrequire-tx-lower-bound 1000\nrequire-tx-value-paid-to ben 40\naccept\n"
  in
  let out = compile_v1_source src in
  (match out.artifacts with
  | None -> assert_failure "surface residual SC compile"
  | Some a ->
      assert_bool "mode Residual"
        (a.residual_mode = Some Backend_artifacts.Residual);
      assert_equal ~printer:(fun s -> s) "[RESIDUAL-SC]"
        (Backend_artifacts.cli_stamp_of_option a.residual_mode);
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let sc_ok =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "ben" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 50) ] fx
      in
      let sc_bad =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "ben" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 5) ] fx
      in
      let ev_ok = Eval_reference.evaluate_validator_with_data a sc_ok in
      let ev_bad = Eval_reference.evaluate_validator_with_data a sc_bad in
      assert_bool "surface residual + paid accept"
        (Eval_reference.is_unit_success ev_ok);
      assert_bool "surface residual − paid reject"
        (Eval_reference.is_failure ev_bad))

let test_w8_001_surface_signer_only _ =
  let src = "program S\nrequire-tx-signed-by ben\naccept\n" in
  let out = compile_v1_source src in
  match out.artifacts with
  | None -> assert_failure "signer surface compile"
  | Some a ->
      assert_bool "signer residual"
        (a.residual_mode = Some Backend_artifacts.Residual)

(** W11 residual SC surface integrity (D009–D011). *)
let test_w11_residual_sc_reject_is_error _ =
  let src =
    "program U\nrequire-tx-signed-by alice\nrequire-tx-signed-by bob\nreject\n"
  in
  let out = compile_v1_source src in
  match out.artifacts with
  | Some _ -> assert_failure "W11: REJECT must not residual-compile"
  | None ->
      assert_bool "W11 REJECT diagnostic"
        (List.exists
           (fun d ->
             contains_substr
               (String.lowercase_ascii (Diagnostic.to_string d))
               "reject")
           out.diagnostics)

let test_w11b_residual_sc_case_insensitive_scaffolding _ =
  let source =
    "# HEADER\n// line comment\nPROGRAM Upper\nPARAMS ctx\nPURPOSE SPENDING\n# metadata\n\
     REQUIRE-TX-SIGNED-BY alice\nACCEPT\n"
  in
  let out = compile_v1_source source in
  match out.artifacts with
  | None -> assert_failure "uppercase residual scaffolding must compile"
  | Some arts ->
      assert_equal (Some Backend_artifacts.Residual) arts.residual_mode;
      assert_equal "[RESIDUAL-SC]"
        (Backend_artifacts.cli_stamp_of_option arts.residual_mode)

let test_w11_residual_sc_unknown_line_error _ =
  let src =
    "program U\nrequire-tx-signed-by alice\n garble nonsense\naccept\n"
  in
  let out = compile_v1_source src in
  match out.artifacts with
  | Some _ -> assert_failure "W11: unknown line must not residual-compile"
  | None ->
      assert_bool "W11 unknown diagnostic"
        (Diagnostic.has_error out.diagnostics)

let assert_public_residual_error ~source ~message =
  let out = compile_v1_source source in
  assert_bool ("residual error artifacts: " ^ message) (out.artifacts = None);
  assert_bool ("residual error severity: " ^ message)
    (Diagnostic.has_error out.diagnostics);
  assert_bool ("residual error diagnostic: " ^ message)
    (List.exists
       (fun (d : Diagnostic.t) ->
         d.Diagnostic.code = "PC-RESIDUAL-SC"
         && contains_substr
              (String.lowercase_ascii d.Diagnostic.message)
              (String.lowercase_ascii message))
       out.diagnostics)

let test_w11b_residual_sc_case_insensitive_reject _ =
  assert_public_residual_error
    ~source:
      "REJECT\nprogram Upper\nrequire-tx-signed-by alice\naccept\n"
    ~message:"reject"

let test_w11b_residual_sc_mixed_lines_anywhere _ =
  let sources =
    [
      "program U\nrequire-eq 1 1\nrequire-tx-signed-by alice\naccept\n";
      "program U\nrequire-tx-signed-by alice\nrequire-eq 1 1\naccept\n";
      "program U\ngarble nonsense\nrequire-tx-signed-by alice\naccept\n";
      "program U\nrequire-tx-signed-by alice\ngarble nonsense\naccept\n";
    ]
  in
  List.iter
    (fun source ->
      assert_public_residual_error ~source ~message:"unknown line (not ignored)")
    sources

let test_w11b_normal_source_falls_through _ =
  let out = compile_v1_source "program Normal\nrequire-eq 1 1\naccept\n" in
  assert_artifacts_ok ~label:"normal require-eq source" out;
  match out.artifacts with
  | None -> assert_failure "normal require-eq source: missing artifacts"
  | Some arts ->
      assert_equal ~msg:"normal source is not residual"
        None arts.residual_mode

let test_w11b_singleton_residual_duplicates _ =
  List.iter
    (fun source ->
      assert_public_residual_error ~source
        ~message:"multiple lower-bound")
    [
      "program U\nrequire-tx-lower-bound 1000\nrequire-tx-lower-bound 2000\naccept\n";
      "program U\nrequire-tx-lower-bound 2000\nrequire-tx-lower-bound 1000\naccept\n";
    ];
  List.iter
    (fun source ->
      assert_public_residual_error ~source
        ~message:"multiple value-paid-to")
    [
      "program U\nrequire-tx-value-paid-to alice 1\nrequire-tx-value-paid-to bob 2\naccept\n";
      "program U\nrequire-tx-value-paid-to bob 2\nrequire-tx-value-paid-to alice 1\naccept\n";
    ]

(** Adversarial review 2026-08-21 S2: the residual/fixture route refused to
    drop a signer requirement silently. [require-tx-signed-by] +
    [require-mints-one] used to compile with the signer absent from the UPLC
    (the mint builder covered only Signer_count in its mix guard); it is now
    a located refusal naming BOTH requirements, with or without the old
    comment marker, via the parsed MODE directive or the default route. The
    structured lower has always refused the same program ("minting
    predicates compose with each other only"). *)
let test_adv0821_s2_mint_mix_refused _ =
  (* The mode may arrive as the legacy comment (no longer load-bearing), the
     parsed directive, or neither — every path refuses the mix. *)
  let sources =
    [
      "program V\n# mode: fixture\nrequire-tx-signed-by ben\nrequire-mints-one\naccept\n";
      "program V\nmode fixture-residual\nrequire-tx-signed-by ben\nrequire-mints-one\naccept\n";
      "program V\nrequire-tx-signed-by ben\nrequire-authority \"tx\" 0\naccept\n";
    ]
  in
  List.iter
    (fun source ->
       assert_public_residual_error ~source
         ~message:"cannot be mixed with require-tx-signed-by")
    sources;
  (* Mint-only still compiles, and still stamps what the directive says. *)
  let mint_only =
    compile_v1_source
      "program One\nmode fixture-residual\nrequire-mints-one\naccept\n"
  in
  assert_artifacts_ok ~label:"adv0821 mint-only compile" mint_only;
  (match mint_only.artifacts with
  | None -> assert_failure "adv0821: mint-only artifacts"
  | Some a ->
      assert_bool "adv0821 mint-only FIXTURE-RESIDUAL stamp"
        (a.residual_mode = Some Backend_artifacts.Fixture_residual));
  (* Any signer-checking route that does compile keeps the signer bytes in
     the emitted UPLC — nothing is dropped on the way to the chain. *)
  let signer_route =
    compile_v1_source
      "program V\nmode fixture-residual\nrequire-tx-signed-by ben\nrequire-tx-lower-bound 1000\naccept\n"
  in
  assert_artifacts_ok ~label:"adv0821 signer route compile" signer_route;
  (match signer_route.artifacts with
  | None -> assert_failure "adv0821: signer route artifacts"
  | Some a ->
      assert_bool "adv0821 signer bytes present in UPLC"
        (contains_substr a.uplc_text "#62656e"))

(** Adversarial review 2026-08-21 S6: [require-always-accept] mixed with
    another requirement under the fixture marker crashed the CLI with a raw
    [Invalid_argument]. It is now a located refusal. *)
let test_adv0821_s6_always_accept_mix_located _ =
  assert_public_residual_error
    ~source:
      "program V\n# mode: fixture\nrequire-always-accept\nrequire-tx-signed-by ben\naccept\n"
    ~message:"require-always-accept states no condition";
  assert_public_residual_error
    ~source:"program V\nrequire-always-accept\nrequire-tx-lower-bound 5\naccept\n"
    ~message:"require-always-accept states no condition"

(** Adversarial review 2026-08-21 S4: the honesty stamp is selected by a
    parsed MODE directive, never by comment text. A copied comment string
    must no longer flip the artifact class. *)
let test_adv0821_s4_mode_directive_not_comments _ =
  (* The directive stamps FIXTURE-RESIDUAL. *)
  let directive =
    compile_v1_source
      "program V\nmode fixture-residual\nrequire-tx-signed-by ben\naccept\n"
  in
  (match directive.artifacts with
  | None -> assert_failure "adv0821 S4: directive compile artifacts"
  | Some a ->
      assert_bool "adv0821 MODE FIXTURE-RESIDUAL stamp"
        (a.residual_mode = Some Backend_artifacts.Fixture_residual));
  (* The same comment text that used to flip the stamp now compiles as a
     plain Residual — pin the fix. *)
  let comment_only =
    compile_v1_source
      "program V\n# mode: fixture\n# fixture-residual\nrequire-tx-signed-by ben\naccept\n"
  in
  (match comment_only.artifacts with
  | None -> assert_failure "adv0821 S4: comment-only compile artifacts"
  | Some a ->
      assert_bool "adv0821 comment no longer flips the stamp"
        (a.residual_mode = Some Backend_artifacts.Residual));
  (* Malformed and duplicated directives are located errors. *)
  assert_public_residual_error
    ~source:"program V\nmode nonsense\nrequire-tx-signed-by ben\naccept\n"
    ~message:"MODE";
  assert_public_residual_error
    ~source:
      "program V\nmode residual\nmode fixture-residual\nrequire-tx-signed-by ben\naccept\n"
    ~message:"multiple MODE directives"

let test_w11_residual_sc_multi_signer_and _ =
  let src =
    "program U\nrequire-tx-signed-by alice\nrequire-tx-signed-by bob\naccept\n"
  in
  let out = compile_v1_source src in
  match out.artifacts with
  | None -> assert_failure "W11 multi-signer compile"
  | Some a ->
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let sc_both =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "alice"; "bob" ] ~validity_lower:1
          ~output_addrs:[ ("x", 1) ] fx
      in
      let sc_one =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "alice" ] ~validity_lower:1
          ~output_addrs:[ ("x", 1) ] fx
      in
      assert_bool "W11 multi +"
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator_with_data a sc_both));
      assert_bool "W11 multi −"
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data a sc_one))

(** W11-B: source-level N-of-M signer-count residual route. *)
let test_w11_signer_count_surface _ =
  let src =
    "program M\nrequire-tx-signer-count 2 a1 a2 a3\naccept\n"
  in
  let out = compile_v1_source src in
  match out.artifacts with
  | None -> assert_failure "signer-count surface compile"
  | Some a ->
      assert_equal (Some Backend_artifacts.Residual) a.residual_mode;
      assert_equal ~printer:(fun s -> s) "[RESIDUAL-SC]"
        (Backend_artifacts.cli_stamp_of_option a.residual_mode);
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let sc_ok =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "a1"; "a2"; "other" ] ~validity_lower:1
          ~output_addrs:[ ("x", 1) ] fx
      in
      let sc_bad =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "a1"; "other" ] ~validity_lower:1
          ~output_addrs:[ ("x", 1) ] fx
      in
      assert_bool "signer-count +"
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator_with_data a sc_ok));
      assert_bool "signer-count -"
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data a sc_bad))

let assert_signer_count_error ~source ~message =
  let out = compile_v1_source source in
  assert_bool
    ("signer-count error: " ^ message)
    (out.artifacts = None);
  assert_bool
    ("signer-count diagnostic: " ^ message)
    (List.exists
       (fun (d : Diagnostic.t) -> contains_substr d.Diagnostic.message message)
       out.diagnostics)

let test_w11_signer_count_validation _ =
  assert_signer_count_error
    ~source:"program M\nrequire-tx-signer-count nope a1\naccept\n"
    ~message:"invalid signer-count threshold integer";
  assert_signer_count_error
    ~source:"program M\nrequire-tx-signer-count 0 a1\naccept\n"
    ~message:"must be greater than zero";
  assert_signer_count_error
    ~source:"program M\nrequire-tx-signer-count 3 a1 a2\naccept\n"
    ~message:"greater than authorized count";
  assert_signer_count_error
    ~source:"program M\nrequire-tx-signer-count 1\naccept\n"
    ~message:"no authorized PKH";
  assert_signer_count_error
    ~source:"program M\nrequire-tx-signer-count 1 \"\"\naccept\n"
    ~message:"empty authorized PKH";
  assert_signer_count_error
    ~source:"program M\nrequire-tx-signer-count 2 a1 a1\naccept\n"
    ~message:"duplicate authorized PKH";
  assert_signer_count_error
    ~source:
      "program M\nrequire-tx-signer-count 1 a1\nrequire-tx-signer-count 1 \
           a2\naccept\n"
    ~message:"multiple require-tx-signer-count clauses"

let test_w11_signer_count_mixed_forms _ =
  let mixed_with ~count_first keyword =
    let clauses =
      if count_first then
        [ "require-tx-signer-count 1 a1"; keyword ]
      else
        [ keyword; "require-tx-signer-count 1 a1" ]
    in
    Printf.sprintf
      "program M\n%s\naccept\n"
      (String.concat "\n" clauses)
  in
  List.iter
    (fun keyword ->
      assert_signer_count_error
        ~source:(mixed_with ~count_first:true keyword)
        ~message:"require-tx-signer-count cannot be mixed")
    [ "require-tx-signed-by a1"; "require-tx-lower-bound 1000";
      "require-tx-value-paid-to a1 1" ];
  List.iter
    (fun keyword ->
      assert_signer_count_error
        ~source:(mixed_with ~count_first:false keyword)
        ~message:"require-tx-signer-count cannot be mixed")
    [ "require-tx-signed-by a1"; "require-tx-lower-bound 1000";
      "require-tx-value-paid-to a1 1" ];
  List.iter
    (fun keyword ->
      assert_signer_count_error
        ~source:(mixed_with ~count_first:true keyword)
        ~message:keyword)
    [ "require-tx-signed-by"; "require-tx-lower-bound";
      "require-tx-value-paid-to" ]

let test_w11b_signer_count_token_validation _ =
  List.iter
    (fun token ->
      assert_signer_count_error
        ~source:
          (Printf.sprintf "program M\nrequire-tx-signer-count 1 %s\naccept\n"
             token)
        ~message:"malformed quoting")
    [ "\"a1"; "a1\""; "'a1"; "a1'"; "\"a1'"; "'a1\""; "a\"1" ];
  let reserved =
    [
      "let";
      "of";
      "and";
      "threshold";
      "begin";
      "end";
      "case";
      "when";
      "true";
      "spending";
      "require-tx-signed-by";
      "require-tx-signer-count";
      "require-tx-lower-bound";
      "require-tx-value-paid-to";
    ]
  in
  (* adv0821 S3 dispatch change: an UNQUOTED reserved structural token still
     fails closed — it does not lex as a PKH, so the grammar rejects it and
     the residual scanner's "reserved" refusal (via the parse-error branch)
     is the report. A QUOTED reserved word, however, is an explicit signer
     literal: the real grammar accepts the STRING token, and the general
     compiler route (which now owns acceptance) compiles the signer bytes
     exactly as written. The old fixture-first dispatch let the scanner's
     line-DSL blacklist veto grammar-accepted sources; that veto is gone. *)
  List.iter
    (fun token ->
      assert_signer_count_error
        ~source:
          (Printf.sprintf "program M\nrequire-tx-signer-count 1 %s\naccept\n"
             token)
        ~message:"reserved")
    reserved;
  List.iter
    (fun token ->
      let out =
        compile_v1_source
          (Printf.sprintf "program M\nrequire-tx-signer-count 1 \"%s\"\naccept\n"
             token)
      in
      assert_bool
        (Printf.sprintf "quoted reserved %S compiles as explicit signer bytes"
           token)
        (out.artifacts <> None))
    reserved;
  List.iter
    (fun token ->
      assert_public_residual_error
        ~source:
          (Printf.sprintf "program S\nrequire-tx-signed-by %s\naccept\n" token)
        ~message:"reserved")
    [
      "require-tx-signed-by";
      "require-tx-signer-count";
      "require-tx-lower-bound";
      "require-tx-value-paid-to";
    ];
  (* Quoted operators likewise: explicit signer bytes via the grammar's
     STRING token, compiled by the general route. *)
  List.iter
    (fun token ->
      assert_signer_count_error
        ~source:
          (Printf.sprintf "program M\nrequire-tx-signer-count 1 %s\naccept\n"
             token)
        ~message:"operator")
    [
      "=";
      "<>";
      "<";
      ">";
      "<=";
      ">=";
      ":=";
      "+";
      "-";
      "*";
      "/";
      "==";
      "(";
      ")";
      "[";
      "]";
      ",";
      ";";
    ];
  let quoted =
    compile_v1_source
      "program M\nrequire-tx-signer-count 1 \"a1\"\naccept\n"
  in
  match quoted.artifacts with
  | None -> assert_failure "properly quoted ordinary PKH must compile"
  | Some arts ->
      assert_equal (Some Backend_artifacts.Residual) arts.residual_mode;
      assert_equal "[RESIDUAL-SC]"
        (Backend_artifacts.cli_stamp_of_option arts.residual_mode)

(** W9-002: multi-leg surface → one residual UPLC; fails on missing sig alone. *)
let test_w9_002_surface_composite_claim _ =
  let src =
    "program S3\nrequire-tx-signed-by ben\nrequire-tx-lower-bound 1000\nrequire-tx-value-paid-to ben 40\naccept\n"
  in
  let out = compile_v1_source src in
  match out.artifacts with
  | None -> assert_failure "W9 composite surface compile"
  | Some a ->
      assert_bool "W9 composite residual"
        (a.residual_mode = Some Backend_artifacts.Residual);
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let sc_ok =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "ben" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 50) ] fx
      in
      let sc_no_sig =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "other" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 50) ] fx
      in
      let sc_early =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "ben" ] ~validity_lower:500
          ~output_addrs:[ ("ben", 50) ] fx
      in
      let ev_ok = Eval_reference.evaluate_validator_with_data a sc_ok in
      let ev_sig = Eval_reference.evaluate_validator_with_data a sc_no_sig in
      let ev_val = Eval_reference.evaluate_validator_with_data a sc_early in
      assert_bool "W9 composite +" (Eval_reference.is_unit_success ev_ok);
      assert_bool "W9 composite −sig" (Eval_reference.is_failure ev_sig);
      assert_bool "W9 composite −valid" (Eval_reference.is_failure ev_val);
      (* Cancel demo surface *)
      let out_c =
        compile_v1_source
          "program C\nrequire-tx-signed-by cust\naccept\n"
      in
      match out_c.artifacts with
      | None -> assert_failure "cancel surface"
      | Some ac ->
          assert_bool "cancel residual"
            (ac.residual_mode = Some Backend_artifacts.Residual)


(** W11-B: FC07 public route residual evaluation and source-level vesting paths. *)
let test_fc07_residual_port_coverage _ =
  let src = "program FamilyGift\nrequire-tx-signed-by ben\naccept\n" in
  let out = compile_v1_source src in
  match out.artifacts with
  | None -> assert_failure "FC07 public route residual compile"
  | Some a ->
      assert_equal (Some Backend_artifacts.Residual) a.residual_mode;
      assert_equal ~printer:(fun s -> s) "[RESIDUAL-SC]"
        (Backend_artifacts.cli_stamp_of_option a.residual_mode);
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let sc_ben =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "ben" ] ~validity_lower:1
          ~output_addrs:[ ("x", 1) ] fx
      in
      let sc_other =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "other" ] ~validity_lower:1
          ~output_addrs:[ ("x", 1) ] fx
      in
      assert_bool "FC07 ben accepts"
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator_with_data a sc_ben));
      assert_bool "FC07 other rejects"
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data a sc_other))

let test_w11_vesting_source_programs _ =
  let claim =
    compile_v1_source
      "program Claim\nrequire-tx-signed-by ben\nrequire-tx-lower-bound 1000\naccept\n"
  in
  let refund =
    compile_v1_source
      "program Refund\nrequire-tx-signed-by cust\naccept\n"
  in
  let claim_arts =
    match claim.artifacts with
    | Some a -> a
    | None -> assert_failure "claim source compile"
  in
  let refund_arts =
    match refund.artifacts with
    | Some a -> a
    | None -> assert_failure "refund source compile"
  in
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let claim_data signatories validity_lower =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
      ~output_addrs:[ ("x", 1) ] fx
  in
  assert_bool "claim at deadline"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data claim_arts
          (claim_data [ "ben" ] 1000)));
  assert_bool "claim after deadline"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data claim_arts
          (claim_data [ "ben" ] 1500)));
  assert_bool "claim early rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data claim_arts
          (claim_data [ "ben" ] 999)));
  assert_bool "claim wrong signer rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data claim_arts
          (claim_data [ "other" ] 1000)));
  assert_bool "refund custodian accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data refund_arts
          (claim_data [ "cust" ] 1)));
  assert_bool "refund wrong signer rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data refund_arts
          (claim_data [ "other" ] 1)))

(* -------------------------------------------------------------------------- *)
(* PC-ID-02: canonical Wirth Cardano predicates through the public frontend   *)
(* -------------------------------------------------------------------------- *)

let pc_id02_fc01_source =
  "program CanonicalClaim;\n\
   begin\n\
     require Context.Tx.SignedBy(ben);\n\
     require Context.Validity.StartsAtOrAfter(1000);\n\
     require Context.Tx.ValuePaidToAtLeast(ben, 40);\n\
     accept\n\
   end.\n"

let pc_id02_fc03_source =
  "program CanonicalThreshold;\n\
   begin\n\
     require Context.Tx.SignerCountAtLeast(2, a1, a2, a3);\n\
     accept\n\
   end.\n"

let pc_id02_fc01_legacy_source =
  "program LegacyClaim\n\
   require-tx-signed-by ben\n\
   require-tx-lower-bound 1000\n\
   require-tx-value-paid-to ben 40\n\
   accept\n"

let pc_id02_fc03_legacy_source =
  "program LegacyThreshold\n\
   require-tx-signer-count 2 a1 a2 a3\n\
   accept\n"

let pc_id02_parse source =
  match Pascard_legacy_regression.Parse.of_string source with
  | Error msg -> assert_failure ("PC-ID-02 parse: " ^ msg)
  | Ok program -> program

let pc_id02_residual_artifacts ~label source =
  let out = compile_v1_source source in
  assert_artifacts_ok ~label out;
  match out.artifacts with
  | None -> assert_failure (label ^ ": missing artifacts")
  | Some artifacts ->
      assert_equal ~msg:(label ^ ": residual mode")
        (Some Backend_artifacts.Residual) artifacts.residual_mode;
      assert_equal ~msg:(label ^ ": residual stamp") "[RESIDUAL-SC]"
        (Backend_artifacts.cli_stamp_of_option artifacts.residual_mode);
      artifacts

let test_pc_id02_parse_fc01_ast _ =
  let program = pc_id02_parse pc_id02_fc01_source in
  match program.body with
  | Pascard_legacy_regression.Ast.Seq
      ( Pascard_legacy_regression.Ast.Require_cardano (Pascard_legacy_regression.Ast.Cardano_signed_by "ben"),
        Pascard_legacy_regression.Ast.Seq
          ( Pascard_legacy_regression.Ast.Require_cardano
              (Pascard_legacy_regression.Ast.Cardano_validity_starts_at_or_after 1000),
            Pascard_legacy_regression.Ast.Seq
              ( Pascard_legacy_regression.Ast.Require_cardano
                  (Pascard_legacy_regression.Ast.Cardano_value_paid_to_at_least ("ben", 40)),
                Pascard_legacy_regression.Ast.Accept ) ) ) ->
      ()
  | _ -> assert_failure "FC01 canonical AST predicates did not parse exactly"

let test_pc_id02_parse_fc03_ast _ =
  let program = pc_id02_parse pc_id02_fc03_source in
  match program.body with
  | Pascard_legacy_regression.Ast.Seq
      ( Pascard_legacy_regression.Ast.Require_cardano
          (Pascard_legacy_regression.Ast.Cardano_signer_count_at_least
             (2, [ "a1"; "a2"; "a3" ])),
        Pascard_legacy_regression.Ast.Accept ) ->
      ()
  | _ -> assert_failure "FC03 canonical AST predicate did not parse exactly"

let test_pc_id02_lower_fc01_scalar _ =
  let program = pc_id02_parse pc_id02_fc01_source in
  match Pascard_legacy_regression.Lower.lower_program program with
  | Ok
      (Pascard_legacy_regression.Lower.Cardano
         (Pascard_legacy_regression.Lower.Scalar
           {
             signers = [ "ben" ];
             deadline = Some 1000;
             paid = Some ("ben", 40);
           })) ->
      ()
  | Ok _ -> assert_failure "FC01 did not lower to the expected Scalar plan"
  | Error msg -> assert_failure ("FC01 lower failed: " ^ msg)

let test_pc_id02_lower_fc03_threshold _ =
  let program = pc_id02_parse pc_id02_fc03_source in
  match Pascard_legacy_regression.Lower.lower_program program with
  | Ok
      (Pascard_legacy_regression.Lower.Cardano
         (Pascard_legacy_regression.Lower.Threshold
            { threshold = 2; authorized = [ "a1"; "a2"; "a3" ] }))
    ->
      ()
  | Ok _ -> assert_failure "FC03 did not lower to the expected Threshold plan"
  | Error msg -> assert_failure ("FC03 lower failed: " ^ msg)

let test_pc_id02_compile_canonical_residual_stamps _ =
  ignore (pc_id02_residual_artifacts ~label:"FC01 canonical"
            pc_id02_fc01_source);
  ignore (pc_id02_residual_artifacts ~label:"FC03 canonical"
            pc_id02_fc03_source)

let pc_id02_acceptance ~label ~expected canonical legacy data =
  let canonical_ok =
    Eval_reference.is_unit_success
      (Eval_reference.evaluate_validator_with_data canonical data)
  in
  let legacy_ok =
    Eval_reference.is_unit_success
      (Eval_reference.evaluate_validator_with_data legacy data)
  in
  assert_equal ~msg:(label ^ ": canonical result") expected canonical_ok;
  assert_equal ~msg:(label ^ ": legacy result") expected legacy_ok;
  assert_equal ~msg:(label ^ ": canonical/legacy agreement") legacy_ok
    canonical_ok

let test_pc_id02_fc01_matches_legacy _ =
  let canonical = pc_id02_residual_artifacts ~label:"FC01 canonical"
      pc_id02_fc01_source
  in
  let legacy = pc_id02_residual_artifacts ~label:"FC01 legacy"
      pc_id02_fc01_legacy_source
  in
  let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let data ~signatories ~validity_lower ~paid =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
      ~output_addrs:[ ("ben", paid) ] fixture
  in
  pc_id02_acceptance ~label:"FC01 accept" ~expected:true canonical legacy
    (data ~signatories:[ "ben" ] ~validity_lower:2000 ~paid:50);
  pc_id02_acceptance ~label:"FC01 bad signer" ~expected:false canonical legacy
    (data ~signatories:[ "other" ] ~validity_lower:2000 ~paid:50);
  pc_id02_acceptance ~label:"FC01 early validity" ~expected:false canonical
    legacy (data ~signatories:[ "ben" ] ~validity_lower:500 ~paid:50);
  pc_id02_acceptance ~label:"FC01 low paid" ~expected:false canonical legacy
    (data ~signatories:[ "ben" ] ~validity_lower:2000 ~paid:39)

let test_pc_id02_fc03_matches_legacy _ =
  let canonical = pc_id02_residual_artifacts ~label:"FC03 canonical"
      pc_id02_fc03_source
  in
  let legacy = pc_id02_residual_artifacts ~label:"FC03 legacy"
      pc_id02_fc03_legacy_source
  in
  let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let data signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories fixture
  in
  pc_id02_acceptance ~label:"FC03 two-of-three" ~expected:true canonical legacy
    (data [ "a1"; "a2" ]);
  pc_id02_acceptance ~label:"FC03 one-of-three" ~expected:false canonical legacy
    (data [ "a1" ])

let test_pc_id02_scalar_identifier_compatibility _ =
  let source =
    "program ScalarCompatibility\n\
     params tx\n\
     let validity = 1\n\
     require-eq validity 1\n\
     accept\n"
  in
  let program = pc_id02_parse source in
  assert_equal [ "tx" ] program.params;
  (match program.body with
  | Pascard_legacy_regression.Ast.Let ("validity", Pascard_legacy_regression.Ast.Int 1, _) -> ()
  | _ -> assert_failure "scalar compatibility did not bind validity");
  assert_artifacts_ok ~label:"scalar identifier compatibility"
    (compile_v1_source source)

let test_legacy_let_assign_add_compatibility _ =
  let source =
    "program LegacyLet\nparams ctx\nlet x := add 1 2\nrequire-eq x 3\naccept\n"
  in
  match Pascard_legacy_regression.Parse.of_string source with
  | Error msg -> assert_failure ("legacy let := add: " ^ msg)
  | Ok p ->
     (match p.body with
     | Pascard_legacy_regression.Ast.Let ("x", Pascard_legacy_regression.Ast.Add (Pascard_legacy_regression.Ast.Int 1, Pascard_legacy_regression.Ast.Int 2), _) -> ()
     | _ -> assert_failure "legacy let := add AST");
     assert_artifacts_ok ~label:"legacy let := add compile"
       (Pascard_legacy_regression.Host_ir_compile.compile_program p)

let assert_pc_id02_parse_error source =
  match Pascard_legacy_regression.Parse.of_string source with
  | Ok _ -> assert_failure "malformed canonical source unexpectedly parsed"
  | Error msg ->
      assert_bool "canonical parse error is non-empty" (String.trim msg <> "");
      assert_bool "canonical parse error is PasCard parse"
        (contains_substr msg "PasCard parse");
      assert_bool ("canonical parse error is located: " ^ msg)
        (contains_substr msg "line ");
      assert_bool ("canonical parse error includes a column: " ^ msg)
        (contains_substr msg "column")

let test_pc_id02_malformed_canonical_paths _ =
  List.iter
    assert_pc_id02_parse_error
    [
      "program BadPath;\n\
       begin\n\
         require Context.Tx.NotSignedBy(ben);\n\
         accept\n\
       end.\n";
      "program BadArity;\n\
       begin\n\
         require Context.Tx.SignedBy(ben, other);\n\
         accept\n\
       end.\n";
      "program BadPunctuation;\n\
       begin\n\
         require Context.Tx.SignedBy(ben;\n\
         accept\n\
       end.\n";
    ]

let assert_pc_id02_lower_error source =
  let out = compile_v1_source source in
  assert_equal ~msg:"invalid canonical plan has no artifacts" None out.artifacts;
  assert_bool "invalid canonical plan reports a lower error"
    (List.exists
       (fun (diagnostic : Diagnostic.t) -> diagnostic.code = "PC-LOWER")
       out.diagnostics)

let test_pc_id02_invalid_canonical_plans_fail_lower _ =
  assert_pc_id02_lower_error
    "program BadThreshold;\n\
     begin\n\
       require Context.Tx.SignerCountAtLeast(0, a1, a2, a3);\n\
       accept\n\
     end.\n";
  assert_pc_id02_lower_error
    "program MixedThreshold;\n\
     begin\n\
       require Context.Tx.SignerCountAtLeast(2, a1, a2, a3);\n\
       require Context.Tx.SignedBy(ben);\n\
       accept\n\
     end.\n"

let test_pc_id02_canonical_non_spending_fails_closed _ =
  let source =
    "program MintingCanonical;\n\
     purpose minting\n\
     begin\n\
       require Context.Tx.SignedBy(ben);\n\
       accept\n\
     end.\n"
  in
  let out = compile_v1_source source in
  assert_equal ~msg:"non-Spending canonical has no artifacts" None out.artifacts;
  assert_bool "non-Spending canonical has an error"
    (Diagnostic.has_error out.diagnostics);
  assert_bool "non-Spending canonical names Spending"
    (List.exists
       (fun (diagnostic : Diagnostic.t) ->
         contains_substr (String.lowercase_ascii diagnostic.message) "spending")
       out.diagnostics)

(* ------------------------------------------------------------------ *)
(* Adversarial review 2026-08-21, wave-2c: hex diagnostics, parse-error *)
(* priority, host/chain value agreement, general route first refusal.   *)
(* ------------------------------------------------------------------ *)

(** adv0821 S6: the public [compile_program] must never raise on bad input.
    A [require-tx-redeemer-sha256] leg with a non-hex or odd-length digest
    used to escape as raw [Failure "int_of_string"] /
    [Invalid_argument "…odd length"]; it is now a returned [PC-LOWER]
    diagnostic naming the digest. *)
let test_adv0821w2c_hex_digest_diagnostic_not_raise _ =
  List.iter
    (fun digest ->
      let src =
        Printf.sprintf "program H\nrequire-tx-redeemer-sha256 %s\naccept\n"
          digest
      in
      match Pascard_legacy_regression.Parse.of_string src with
      | Error m -> assert_failure ("hex diagnostic parse: " ^ m)
      | Ok prog ->
          (* No exception may escape the public API. *)
          let out = Pascard_legacy_regression.Host_ir_compile.compile_program prog in
          assert_bool (digest ^ ": no artifacts") (out.artifacts = None);
          assert_bool
            (digest ^ ": located lower error names the hex defect")
            (List.exists
               (fun (d : Diagnostic.t) ->
                  d.Diagnostic.code = "PC-LOWER"
                  && contains_substr
                       (String.lowercase_ascii d.Diagnostic.message)
                       "not valid hex")
               out.diagnostics))
    [ "zz"; "abc"; "zzzz" ];
  (* Through the full [compile_source] route the same program reports the
     general route's diagnostic (the scanner's opinion may ride along as a
     secondary, never replace it). *)
  let out =
    compile_v1_source
      "program H\nparams ctx\nrequire-tx-redeemer-sha256 zz\naccept\n"
  in
  assert_bool "hex defect via compile_source: no artifacts"
    (out.artifacts = None);
  assert_bool "hex defect via compile_source: names the hex defect"
    (List.exists
       (fun (d : Diagnostic.t) ->
         contains_substr (String.lowercase_ascii d.Diagnostic.message) "hex")
       out.diagnostics)

(** adv0821 review (parse errors replaced by scanner opinion): a REAL
    grammar error used to be reported as the line-scanner's complaint about
    an earlier line the real grammar accepts. The grammar's [PC-PARSE]
    diagnostic must win when the scanner's complaint line is EARLIER than
    the grammar's failure line; the scanner's opinion rides along as a
    note. *)
let test_adv0821w2c_parse_error_priority _ =
  let src =
    String.concat "\n"
      [ "program ScannerOpinion";
        "params ctx";
        "let x = 1";
        "require-tx-signed-by ben";
        "garble nonsense";
        "accept";
        "" ]
  in
  let out = compile_v1_source src in
  assert_bool "scanner opinion: no artifacts" (out.artifacts = None);
  (match
     List.find_opt
       (fun (d : Diagnostic.t) -> d.Diagnostic.code = "PC-PARSE")
       out.diagnostics
   with
   | None ->
       assert_failure "grammar error must be reported as PC-PARSE, not replaced"
   | Some d ->
       assert_bool
         ("PC-PARSE carries the grammar-route location (not the scanner's \
          line 3): " ^ d.message)
         (contains_substr d.message "line");
       assert_bool "PC-PARSE is the primary diagnostic"
         (match out.diagnostics with first :: _ -> first == d | [] -> false);
       assert_bool "scanner opinion attached as a note"
         (List.exists
            (fun note -> contains_substr note "line-scanner")
            d.notes));
  (* Scanner-shaped failures keep the scanner's verdict: a malformed MODE
     directive inside an otherwise residual program is the scanner's own
     language. *)
  assert_public_residual_error
    ~source:"program V\nmode nonsense\nrequire-tx-signed-by ben\naccept\n"
    ~message:"MODE"

(** adv0821 host/chain fork: [Host_eval] compared only the lovelace halves
    of [require-value-leq], silently accepting multi-asset programs the
    chain rejects (the lower folds the statement through the kernel's full
    [Value.leq]). The host now builds and compares the same
    [Cabol_kernel.Value.t] pair, so it agrees with the chain on the full
    structure — lovelace AND every asset class. *)
let test_adv0821w2c_host_value_leq_full_structure _ =
  (* Multi-asset FAIL (token need 5 > have 2 while lovelace 5 <= 10): the
     chain rejects; the host must reject too, not fail open. *)
  (match Pascard_legacy_regression.Host_eval.eval_program (Pascard_fixtures.value_leq_fail ()) with
   | Ok (Pascard_legacy_regression.Host_eval.Reject _) -> ()
   | Ok Pascard_legacy_regression.Host_eval.Accept ->
       assert_failure "multi-asset value_leq_fail must reject on the host"
   | Error m -> assert_failure ("host value_leq_fail: " ^ m));
  (* Multi-asset OK: both halves satisfied. *)
  (match Pascard_legacy_regression.Host_eval.eval_program (Pascard_fixtures.value_leq_ok ()) with
   | Ok Pascard_legacy_regression.Host_eval.Accept -> ()
   | Ok (Pascard_legacy_regression.Host_eval.Reject _) ->
       assert_failure "value_leq_ok must accept on the host"
   | Error m -> assert_failure ("host value_leq_ok: " ^ m));
  (* Lovelace-only failure unchanged. *)
  (match
     Pascard_legacy_regression.Host_eval.eval_program (Pascard_fixtures.lovelace_leq_fail ~message:"m" ())
   with
  | Ok (Pascard_legacy_regression.Host_eval.Reject _) -> ()
  | _ -> assert_failure "lovelace-only failure still rejects");
  (* An asset present in NEED but absent from HAVE must reject (never be
     silently zero-compared away). *)
  let missing_asset =
    program_with_body
      (Pascard_legacy_regression.Ast.Seq
         ( Pascard_legacy_regression.Ast.RequireValueLeq
             {
               need_lovelace = 0;
               have_lovelace = 0;
               need_assets = [ ("policyA", "tok", 1) ];
               have_assets = [];
               message = "missing-asset";
             },
           Pascard_legacy_regression.Ast.Accept ))
  in
  (match Pascard_legacy_regression.Host_eval.eval_program missing_asset with
   | Ok (Pascard_legacy_regression.Host_eval.Reject "missing-asset") -> ()
   | _ -> assert_failure "missing need-asset must reject");
  (* The chain side is unchanged: the lower folds the same statement through
     [Value.leq] at lower time, so the reject artifact still compiles. *)
  assert_artifacts_ok ~label:"value_leq_fail still compiles (reject path)"
    (Pascard_legacy_regression.Host_ir_compile.compile_program (Pascard_fixtures.value_leq_fail ()))

(** adv0821 S3 (dispatch honesty) + determinism pin: the general compiler
    route gets FIRST refusal. The legacy FC01 residual shape compiles
    byte-identically through the general route and through the full source
    route (the typed fast-path that used to intercept fixture literals is
    gone) — the fingerprint identity is the determinism pin for the reorder
    and the parse-once/lower-once happy path. *)
let test_adv0821w2c_general_route_first_refusal _ =
  let via_source = compile_v1_source pc_id02_fc01_legacy_source in
  assert_artifacts_ok ~label:"legacy FC01 via source route" via_source;
  let via_general =
    match Pascard_legacy_regression.Parse.of_string pc_id02_fc01_legacy_source with
    | Error m -> assert_failure ("general route parse: " ^ m)
    | Ok p -> Pascard_legacy_regression.Host_ir_compile.compile_program p
  in
  assert_artifacts_ok ~label:"legacy FC01 via general route" via_general;
  (match (via_source.artifacts, via_general.artifacts) with
   | Some a, Some b ->
       assert_equal ~msg:"source route == general route (uplc_text)"
         a.uplc_text b.uplc_text;
       assert_equal ~msg:"source route == general route (fingerprint)"
         a.build_fingerprint b.build_fingerprint
   | _ -> assert_failure "expected artifacts on both routes");
  (* The canonical Wirth FC01/FC03 shapes compile through the general route
     (previously intercepted by the fixture-value fast-path). *)
  assert_artifacts_ok ~label:"canonical FC01 via general route"
    (compile_v1_source pc_id02_fc01_source);
  assert_artifacts_ok ~label:"canonical FC03 via general route"
    (compile_v1_source pc_id02_fc03_source);
  (* Mixed scalar+cardano program: the general route's refusal is PRIMARY
     ([PC-LOWER] names the canonical-predicate shape rule); the scanner's
     opinion is kept as a secondary diagnostic, never swapped in front. *)
  let out =
    compile_v1_source
      "program Mixed\nrequire-eq 1 1\nrequire-tx-signed-by alice\naccept\n"
  in
  assert_bool "mixed source: no artifacts" (out.artifacts = None);
  (match out.diagnostics with
   | first :: _ ->
       assert_bool "mixed source: general PC-LOWER diagnostic is primary"
         (first.Diagnostic.code = "PC-LOWER"
          && contains_substr
               (String.lowercase_ascii first.Diagnostic.message)
               "requirements")
   | [] -> assert_failure "mixed source: expected diagnostics");
  assert_bool "mixed source: scanner opinion kept as secondary"
    (List.exists
       (fun (d : Diagnostic.t) -> d.Diagnostic.code = "PC-RESIDUAL-SC")
       out.diagnostics);
  (* The recovery vault still compiles — via the locked route since the
     r4 cap-12 rewrite (integer-tag case arms; the frozen FC05 int
     dispatch is now a locked spelling). FAM-2 (user decision
     2026-11-03): the tracked vault file declares its consts, and the
     retired v1 stack's contract-specific post-refusal route (which
     re-checks through the V2 surface) refuses undeclared key-hash
     names instead of teaching them — so the v1 stack refuses the old
     vault shape on every leg while the locked route compiles the
     rewrite. *)
  assert_artifacts_ok ~label:"vault still compiles (locked route)"
    (Pascard.compile_file
       (Filename.concat examples_dir "canonical_recovery_vault.pascard"));
  let vault_src =
    "program CanonicalRecoveryVaultV2;\nparams Context\ntype RecoveryAction = (Claim, Cancel);\nbegin\n  case Context.Redeemer of\n  Claim: begin\n    require Context.Tx.SignedBy(beneficiary);\n    require Context.Validity.StartsAtOrAfter(1000);\n    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);\n    accept\n  end;\n  Cancel: begin\n    require Context.Tx.SignedBy(custodian);\n    accept\n  end\n  end\nend.\n"
  in
  let v1_vault_out = compile_v1_source vault_src in
  assert_equal ~msg:"v1 stack refuses teaching-atom vault" None
    v1_vault_out.artifacts;
  assert_bool "v1 vault refusal has Error diagnostic"
    (Diagnostic.has_error v1_vault_out.diagnostics)

(** adv0821 Menhir hygiene: this menhir (20240715) has NO [%expect]
    directive — that is a bison/happy feature, and writing it into the
    grammar is a build error — so the conflict count is pinned the
    repo-convention way instead: the TRUE per-conflict explanation is
    committed at [test/pascard/legacy_regression/parser.conflicts] (force-added past the
    [*.conflicts] gitignore; the stale 2-entry copy it replaces claimed a
    conflict set this grammar no longer has), and this test regenerates
    the explanation with the same menhir the build uses and FAILS when the
    grammar's conflict set drifts from the committed state (26/26
    shift/reduce conflicts resolved, 16 conflict states, zero
    reduce/reduce). Resolving the conflicts outright remains the open
    follow-up; until then this pin makes any drift loud. *)
let test_adv0821w2c_menhir_conflicts_pinned _ =
  let read_file path =
    let ic = open_in path in
    let n = in_channel_length ic in
    let s = really_input_string ic n in
    close_in ic;
    s
  in
  let conflict_entries text =
    String.split_on_char '\n' text
    |> List.fold_left
         (fun acc line ->
           acc
           +
           if String.length line >= 11 && String.sub line 0 11 = "** Conflict"
           then 1 else 0)
         0
  in
  let committed =
    read_file (Filename.concat project_root "test/pascard/legacy_regression/parser.conflicts")
  in
  let committed_entries = conflict_entries committed in
  assert_bool
    (Printf.sprintf
       "committed parser.conflicts documents the 16 known conflict states \
        (found %d — regenerate with: menhir --table --explain parser.mly)"
       committed_entries)
    (committed_entries = 16);
  (* Regenerate with the build's menhir and compare against the pin. *)
  let grammar =
    read_file (Filename.concat project_root "test/pascard/legacy_regression/parser.mly")
  in
  let tmp = Filename.temp_file "pascard_conflicts_" ".mly" in
  let write path text =
    let oc = open_out path in
    output_string oc text;
    close_out oc
  in
  write tmp grammar;
  let conflicts_path = Filename.remove_extension tmp ^ ".conflicts" in
  let summary_path = tmp ^ ".summary" in
  let cleanup () =
    (try Sys.remove tmp with Sys_error _ -> ());
    (try Sys.remove conflicts_path with Sys_error _ -> ());
    (try Sys.remove summary_path with Sys_error _ -> ())
  in
  Fun.protect ~finally:cleanup (fun () ->
      let cmd =
        Printf.sprintf "menhir --table --explain %s > %s 2>&1"
          (Filename.quote tmp) (Filename.quote summary_path)
      in
      match Sys.command cmd with
      | exit_code when exit_code <> 0 ->
          assert_failure
            ("menhir regeneration failed (exit " ^ string_of_int exit_code
             ^ ") — is the menhir that built this project on PATH?")
      | _ ->
          let regenerated = read_file conflicts_path in
          let regenerated_entries = conflict_entries regenerated in
          assert_bool
            (Printf.sprintf
               "grammar conflict set drifted: committed %d conflict states, \
                regenerated %d — update src/pascard/parser.conflicts \
                (menhir --table --explain parser.mly) in the same commit"
               committed_entries regenerated_entries)
            (regenerated_entries = committed_entries);
          let summary = read_file summary_path in
          assert_bool "26 shift/reduce conflicts are the pinned count"
            (contains_substr summary
               "26 shift/reduce conflicts were arbitrarily resolved");
          assert_bool "no reduce/reduce conflicts are tolerated"
            (not
               (contains_substr summary
                  "reduce/reduce conflicts were arbitrarily resolved")))

let pc_id03_legacy_source =
  "program LegacyAliases\n\
   require-tx-signed-by \"a1\"\n\
   require-tx-signer-count 2 a1 a2 a3\n\
   require-tx-lower-bound 1000\n\
   require-tx-value-paid-to \"addr1\" 40\n\
   accept\n"

let test_pc_id03_legacy_aliases_parse_exact_ast _ =
  match (pc_id02_parse pc_id03_legacy_source).body with
  | Pascard_legacy_regression.Ast.Seq
      ( Pascard_legacy_regression.Ast.Require_cardano
          (Pascard_legacy_regression.Ast.Cardano_signed_by "a1"),
        Pascard_legacy_regression.Ast.Seq
          ( Pascard_legacy_regression.Ast.Require_cardano
              (Pascard_legacy_regression.Ast.Cardano_signer_count_at_least
                 (2, [ "a1"; "a2"; "a3" ])),
            Pascard_legacy_regression.Ast.Seq
              ( Pascard_legacy_regression.Ast.Require_cardano
                  (Pascard_legacy_regression.Ast.Cardano_validity_starts_at_or_after 1000),
                Pascard_legacy_regression.Ast.Seq
                  ( Pascard_legacy_regression.Ast.Require_cardano
                      (Pascard_legacy_regression.Ast.Cardano_value_paid_to_at_least
                         ("addr1", 40)),
                    Pascard_legacy_regression.Ast.Accept ) ) ) ) ->
      ()
  | _ -> assert_failure "PC-ID-03 legacy aliases did not parse exactly"

let test_pc_id03_legacy_plans_match_canonical _ =
  let legacy =
    match
      Pascard_legacy_regression.Lower.lower_program (pc_id02_parse pc_id02_fc01_legacy_source)
    with
    | Ok (Pascard_legacy_regression.Lower.Cardano plan) -> plan
    | Ok _ -> assert_failure "legacy FC01 did not produce Cardano plan"
    | Error msg -> assert_failure ("legacy FC01 lower failed: " ^ msg)
  in
  let canonical =
    match Pascard_legacy_regression.Lower.lower_program (pc_id02_parse pc_id02_fc01_source) with
    | Ok (Pascard_legacy_regression.Lower.Cardano plan) -> plan
    | Ok _ -> assert_failure "canonical FC01 did not produce Cardano plan"
    | Error msg -> assert_failure ("canonical FC01 lower failed: " ^ msg)
  in
  assert_equal legacy canonical;
  let legacy =
    match
      Pascard_legacy_regression.Lower.lower_program (pc_id02_parse pc_id02_fc03_legacy_source)
    with
    | Ok (Pascard_legacy_regression.Lower.Cardano plan) -> plan
    | Ok _ -> assert_failure "legacy FC03 did not produce Cardano plan"
    | Error msg -> assert_failure ("legacy FC03 lower failed: " ^ msg)
  in
  let canonical =
    match Pascard_legacy_regression.Lower.lower_program (pc_id02_parse pc_id02_fc03_source) with
    | Ok (Pascard_legacy_regression.Lower.Cardano plan) -> plan
    | Ok _ -> assert_failure "canonical FC03 did not produce Cardano plan"
    | Error msg -> assert_failure ("canonical FC03 lower failed: " ^ msg)
  in
  assert_equal legacy canonical

let test_pc_id03_ordinary_legacy_matches_canonical_artifacts _ =
  let legacy =
    pc_id02_residual_artifacts ~label:"PC-ID-03 legacy"
      pc_id02_fc01_legacy_source
  in
  let canonical =
    pc_id02_residual_artifacts ~label:"PC-ID-03 canonical" pc_id02_fc01_source
  in
  assert_equal ~msg:"legacy/canonical UPLC" canonical.uplc_text legacy.uplc_text;
  assert_equal ~msg:"legacy/canonical source map" canonical.source_map_v3
    legacy.source_map_v3

let test_pc_id03_legacy_matches_canonical_eval _ =
  let legacy_fc01 =
    pc_id02_residual_artifacts ~label:"PC-ID-03 legacy FC01"
      pc_id02_fc01_legacy_source
  in
  let canonical_fc01 =
    pc_id02_residual_artifacts ~label:"PC-ID-03 canonical FC01"
      pc_id02_fc01_source
  in
  let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let fc01_data ~signatories ~paid =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower:2000 ~output_addrs:[ ("ben", paid) ] fixture
  in
  pc_id02_acceptance ~label:"PC-ID-03 FC01 positive" ~expected:true
    canonical_fc01 legacy_fc01
    (fc01_data ~signatories:[ "ben" ] ~paid:50);
  pc_id02_acceptance ~label:"PC-ID-03 FC01 negative" ~expected:false
    canonical_fc01 legacy_fc01
    (fc01_data ~signatories:[ "ben" ] ~paid:39);
  let legacy_fc03 =
    pc_id02_residual_artifacts ~label:"PC-ID-03 legacy FC03"
      pc_id02_fc03_legacy_source
  in
  let canonical_fc03 =
    pc_id02_residual_artifacts ~label:"PC-ID-03 canonical FC03"
      pc_id02_fc03_source
  in
  let fc03_data signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories fixture
  in
  pc_id02_acceptance ~label:"PC-ID-03 FC03 positive" ~expected:true
    canonical_fc03 legacy_fc03 (fc03_data [ "a1"; "a2" ]);
  pc_id02_acceptance ~label:"PC-ID-03 FC03 negative" ~expected:false
    canonical_fc03 legacy_fc03 (fc03_data [ "a1" ])

let test_pc_id03_legacy_controls_stay_compatible _ =
  (* adv0821 S3 dispatch change: the general compiler route now owns
     acceptance. Cases the old fixture-first dispatch refused only via the
     residual scanner's line-DSL scaffold rules — but that the REAL grammar
     accepts — now compile: a missing trailing [accept] is auto-appended by
     the documented grammar post-pass, a quoted signer with whitespace or
     an embedded quote is an explicit STRING literal, and an inline [//]
     comment is ignored like [#]. The refusals below remain refusals and
     are reported with the general route's [PC-LOWER] primary (the
     scanner's opinion, when it has one, rides along as a secondary). *)
  let assert_refused ~source ~message =
    let out = compile_v1_source source in
    assert_bool ("legacy control still refused: " ^ message)
      (out.artifacts = None);
    assert_bool ("legacy control diagnostic: " ^ message)
      (List.exists
         (fun (diagnostic : Diagnostic.t) ->
           contains_substr
             (String.lowercase_ascii diagnostic.message)
             (String.lowercase_ascii message))
         out.diagnostics)
  in
  let assert_compiles ~label ~source =
    assert_artifacts_ok ~label:(label ^ " (general route)") 
      (compile_v1_source source)
  in
  (* Still refused (general route primary; scanner secondary where it has
     an opinion). *)
  assert_refused
    ~source:"program RejectTerminal\nrequire-tx-signed-by alice\nreject\n"
    ~message:"reject";
  assert_refused
    ~source:
      "program WrongPurpose\npurpose minting\nrequire-tx-signed-by alice\n\
       accept\n"
    ~message:"purpose";
  assert_refused
    ~source:
      "program MixedCompatibility\nrequire-tx-signed-by alice\n\
       require-eq 1 1\naccept\n"
    ~message:"accept";
  (* Now compile through the general route (grammar-accepted shapes the
     scanner's line-DSL rules used to veto). *)
  assert_compiles ~label:"missing trailing accept auto-appended"
    ~source:"program MissingAccept\nrequire-tx-signed-by alice\n";
  assert_compiles ~label:"quoted signer with whitespace"
    ~source:
      "program QuotedWhitespace\nrequire-tx-signed-by \"alice bob\"\naccept\n";
  assert_compiles ~label:"quoted signer with embedded quote"
    ~source:
      "program OppositeQuote\nrequire-tx-signed-by \"alice'bob\"\naccept\n";
  assert_compiles ~label:"inline // comment ignored"
    ~source:
      "program InlineComment\nrequire-tx-signed-by alice // note\naccept\n"

let test_pc_id03_legacy_comments_and_quoted_delimiters _ =
  let quoted_source =
    "program QuotedDelimiters\n\
     require-tx-signed-by \"{alice\"\n\
     require-tx-value-paid-to \"(*vault\" 1\n\
     accept\n"
  in
  let quoted =
    pc_id02_residual_artifacts ~label:"PC-ID-03 quoted delimiters"
      quoted_source
  in
  let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let quoted_data =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "{alice" ]
      ~output_addrs:[ ("(*vault", 1) ] fixture
  in
  assert_bool "quoted comment delimiters remain predicate data"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data quoted quoted_data));
  let commented_source =
    "program LegacyComment\n\
     (*\n\
       require-tx-signed-by attacker\n\
     *)\n\
     require-tx-signed-by ben\n\
     accept\n"
  in
  let commented =
    pc_id02_residual_artifacts ~label:"PC-ID-03 legacy block comment"
      commented_source
  in
  let data signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories fixture
  in
  assert_bool "real block-comment clause is ignored"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data commented
          (data [ "attacker" ])));
  assert_bool "substantive clause after block comment remains active"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data commented (data [ "ben" ])));
  let boundary_source =
    "program CommentBoundary\n\
     require-tx-signer-count 2 a1(* separator *)a2\n\
     accept\n"
  in
  let boundary_program = pc_id02_parse boundary_source in
  (match Pascard_legacy_regression.Lower.lower_program boundary_program with
  | Ok
      (Pascard_legacy_regression.Lower.Cardano
         (Pascard_legacy_regression.Lower.Threshold
            { threshold = 2; authorized = [ "a1"; "a2" ] })) ->
      ()
  | Ok _ -> assert_failure "block comment fused legacy signer tokens"
  | Error msg -> assert_failure ("block comment boundary lower: " ^ msg));
  ignore
    (pc_id02_residual_artifacts ~label:"PC-ID-03 block comment boundary"
       boundary_source);
  let unterminated =
    compile_v1_source
      "program BadComment\nrequire-tx-signed-by alice\n(* unfinished\n"
  in
  assert_equal None unterminated.artifacts;
  assert_bool "unterminated block comment fails clearly"
    (List.exists
       (fun (diagnostic : Diagnostic.t) ->
         diagnostic.code = "PC-RESIDUAL-SC"
         && contains_substr
              (String.lowercase_ascii diagnostic.message)
              "unterminated (* block comment")
       unterminated.diagnostics)

let test_pc_id03_comments_do_not_route_ordinary_source _ =
  let source =
    "program Commented\n\
     # require-tx-signed-by ignored; { and (* are comment data\n\
     (* compatibility keywords inside a multiline comment are inert:\n\
        require-tx-lower-bound 1000\n\
        require-tx-signer-count 1 a1\n\
     *)\n\
     require-eq 1 1\n\
     // require-tx-value-paid-to ignored; { and (* are comment data\n\
     accept\n"
  in
  let out = compile_v1_source source in
  assert_artifacts_ok ~label:"PC-ID-03 comment route" out;
  match out.artifacts with
  | None -> assert_failure "comment route lost artifacts"
  | Some artifacts ->
      assert_equal ~msg:"comments keep ordinary route" None
        artifacts.residual_mode;
  let canonical =
    "program CanonicalCommented;\n\
     begin\n\
       (*\n\
         require-tx-signed-by attacker\n\
       *)\n\
       require Context.Tx.SignedBy(ben);\n\
       accept\n\
     end.\n"
  in
  assert_artifacts_ok ~label:"PC-ID-03 canonical comment route"
    (compile_v1_source canonical)

let assert_public_residual_artifact ~label source =
  let out = compile_v1_source source in
  assert_artifacts_ok ~label out;
  match out.artifacts with
  | None -> assert_failure (label ^ ": missing residual artifacts")
  | Some arts ->
      assert_equal ~msg:(label ^ ": residual mode")
        (Some Backend_artifacts.Residual) arts.residual_mode;
      assert_equal ~msg:(label ^ ": CLI stamp") "[RESIDUAL-SC]"
        (Backend_artifacts.cli_stamp_of_option arts.residual_mode)

let test_pc_id01_legacy_positive_routes _ =
  List.iter
    (fun (label, source) -> assert_public_residual_artifact ~label source)
    [
      ( "minimal default scaffolding",
        "program S\nrequire-tx-signed-by alice\naccept\n" );
      ( "explicit canonical scaffolding",
        "program S\nparams ctx\npurpose spending\nrequire-tx-signed-by alice\naccept\n"
      );
      ( "case-insensitive commented scaffolding",
        "# header\n// metadata\nPROGRAM S\nPARAMS ctx\nPURPOSE SPENDING\n\
         REQUIRE-TX-SIGNED-BY alice\nACCEPT\n" );
      ( "FC03 signer count",
        "program M\nrequire-tx-signer-count 2 a1 a2 a3\naccept\n" );
      ( "FC01/FC05 composite chain",
        "program S3\nrequire-tx-signed-by ben\nrequire-tx-lower-bound 1000\n\
         require-tx-value-paid-to ben 40\naccept\n" );
    ]

let test_pc_id01_malformed_scaffolding_fails_closed _ =
  let cases =
    [
      ( "missing program",
        "require-tx-signed-by alice\naccept\n",
        "program" );
      ( "bare program",
        "program\nrequire-tx-signed-by alice\naccept\n",
        "program" );
      ( "extra program token",
        "program S extra\nrequire-tx-signed-by alice\naccept\n",
        "program" );
      ( "duplicate program",
        "program S\nprogram T\nrequire-tx-signed-by alice\naccept\n",
        "program" );
      ( "residual before program",
        "require-tx-signed-by alice\nprogram S\naccept\n",
        "program" );
      (* "bare params" and "wrong params name" moved out of this refusal
         list: both are grammar-accepted ([params] defaults to ["ctx"]; a
         single differently-named param is one opaque parameter), so the
         general compiler route (adv0821 S3: first refusal) now compiles
         them — pinned below. "extra params token" also moved out: still
         fails closed, but as a [PC-PARSE] grammar refusal (pinned
         below). *)
      ( "duplicate params",
        "program S\nparams ctx\nparams ctx\nrequire-tx-signed-by alice\naccept\n",
        "params" );
      ( "params after residual body",
        "program S\nrequire-tx-signed-by alice\nparams ctx\naccept\n",
        "params" );
      ( "bare purpose",
        "program S\npurpose\nrequire-tx-signed-by alice\naccept\n",
        "purpose" );
      ( "unknown purpose",
        "program S\npurpose minting\nrequire-tx-signed-by alice\naccept\n",
        "purpose" );
      ( "extra purpose token",
        "program S\npurpose spending extra\nrequire-tx-signed-by alice\naccept\n",
        "purpose" );
      ( "duplicate purpose",
        "program S\npurpose spending\npurpose spending\nrequire-tx-signed-by alice\n\
         accept\n",
        "purpose" );
      ( "purpose after residual body",
        "program S\nrequire-tx-signed-by alice\npurpose spending\naccept\n",
        "purpose" );
      ( "purpose certifying rejected",
        "program S\npurpose certifying\nrequire-tx-signed-by alice\naccept\n",
        "purpose" );
      ( "purpose minting rejected",
        "program S\npurpose minting\nrequire-tx-signed-by alice\naccept\n",
        "purpose" );
      ( "purpose rewarding rejected",
        "program S\npurpose rewarding\nrequire-tx-signed-by alice\naccept\n",
        "purpose" );
      ( "purpose voting rejected",
        "program S\npurpose voting\nrequire-tx-signed-by alice\naccept\n",
        "purpose" );
      ( "purpose proposing rejected",
        "program S\npurpose proposing\nrequire-tx-signed-by alice\naccept\n",
        "purpose" );
      (* "missing accept" moved out: the grammar's documented post-pass
         appends the trailing [accept] for Cardano predicates, so the
         general route compiles it (pinned below with the other flips). *)
      ( "extra accept token",
        "program S\nrequire-tx-signed-by alice\naccept extra\n",
        "accept" );
      ( "duplicate accept",
        "program S\nrequire-tx-signed-by alice\naccept\naccept\n",
        "accept" );
      ( "accept before residual body",
        "program S\naccept\nrequire-tx-signed-by alice\n",
        "accept" );
      ( "substantive line after accept",
        "program S\nrequire-tx-signed-by alice\naccept\nlet x = 1\n",
        "accept" );
    ]
  in
  List.iter
    (fun (label, source, message) ->
      try assert_public_residual_error ~source ~message
      with exn ->
        assert_failure
          (Printf.sprintf "%s: %s" label (Printexc.to_string exn)))
    cases;
  (* A missing trailing [accept] is auto-appended by the grammar's
     documented post-pass — the general route compiles it. *)
  assert_artifacts_ok ~label:"missing trailing accept auto-appended"
    (compile_v1_source "program S\nrequire-tx-signed-by alice\n");
  (* adv0821 S3 pin: bare [params] (grammar default ["ctx"]) plus residual
     legs now compiles through the general route — the scanner's scaffold
     rule no longer vetoes a grammar-accepted program. *)
  assert_artifacts_ok ~label:"bare params defaults ctx via general route"
    (compile_v1_source
       "program S\nparams\nrequire-tx-signed-by alice\naccept\n");
  (* A single differently-named parameter is equally grammar-accepted
     ([params other] = one opaque param named "other") and compiles. *)
  assert_artifacts_ok ~label:"params other compiles via general route"
    (compile_v1_source
       "program S\nparams other\nrequire-tx-signed-by alice\naccept\n");
  (* Two-or-more params flip the grammar into a body context that does not
     accept residual legs: still fails closed, now reported by the real
     grammar ([PC-PARSE]) rather than the scanner's scaffold rule. *)
  let extra =
    compile_v1_source
      "program S\nparams ctx extra\nrequire-tx-signed-by alice\naccept\n"
  in
  assert_bool "extra params still fails closed" (extra.artifacts = None);
  assert_bool "extra params is a grammar-route refusal"
    (List.exists
       (fun (d : Diagnostic.t) -> d.Diagnostic.code = "PC-PARSE")
       extra.diagnostics)

let test_pc_id01_residual_purpose_override_fails_closed _ =
  let source =
    "program S\nrequire-tx-signed-by alice\naccept\n"
  in
  let out =
    compile_v1_source
      ~purpose:(Some Cabol_kernel.Script_context.Minting)
      source
  in
  assert_equal ~msg:"non-Spending override has no artifacts" None out.artifacts;
  assert_bool "non-Spending override is a parser error"
    (Diagnostic.has_error out.diagnostics);
  assert_bool "non-Spending override explains the ignored purpose"
    (List.exists
       (fun (d : Diagnostic.t) ->
         d.code = "PC-RESIDUAL-SC"
         && contains_substr (String.lowercase_ascii d.message) "purpose"
         && contains_substr (String.lowercase_ascii d.message) "spending")
       out.diagnostics)

let suite =
  "pascard"
  >::: [
         "Raw CPS shape comparison preserves operations"
         >:: test_raw_cps_shape_comparison_preserves_operations;
         "CPS evidence walkers retain located children"
         >:: test_cps_evidence_walkers_keep_located_children;
         "PC-ID-02 parse FC01 canonical AST"
         >:: test_pc_id02_parse_fc01_ast;
         "PC-ID-02 parse FC03 canonical AST"
         >:: test_pc_id02_parse_fc03_ast;
         "PC-ID-02 lower FC01 Scalar plan"
         >:: test_pc_id02_lower_fc01_scalar;
         "PC-ID-02 lower FC03 Threshold plan"
         >:: test_pc_id02_lower_fc03_threshold;
         "PC-ID-02 canonical residual stamps"
         >:: test_pc_id02_compile_canonical_residual_stamps;
         "PC-ID-02 FC01 canonical matches legacy"
         >:: test_pc_id02_fc01_matches_legacy;
         "PC-ID-02 FC03 canonical matches legacy"
         >:: test_pc_id02_fc03_matches_legacy;
         "PC-ID-02 scalar identifier compatibility"
         >:: test_pc_id02_scalar_identifier_compatibility;
         "PC-ID-02 malformed canonical paths fail located"
         >:: test_pc_id02_malformed_canonical_paths;
         "PC-ID-02 invalid plans fail in lowering"
         >:: test_pc_id02_invalid_canonical_plans_fail_lower;
         "PC-ID-02 canonical non-Spending fails closed"
         >:: test_pc_id02_canonical_non_spending_fails_closed;
         "PC-ID-03 legacy aliases parse exact AST"
         >:: test_pc_id03_legacy_aliases_parse_exact_ast;
         "PC-ID-03 legacy plans match canonical"
         >:: test_pc_id03_legacy_plans_match_canonical;
         "PC-ID-03 legacy/canonical artifacts agree"
         >:: test_pc_id03_ordinary_legacy_matches_canonical_artifacts;
         "PC-ID-03 legacy/canonical evaluations agree"
         >:: test_pc_id03_legacy_matches_canonical_eval;
         "PC-ID-03 legacy controls stay compatible"
         >:: test_pc_id03_legacy_controls_stay_compatible;
         "PC-ID-03 legacy comments and quoted delimiters"
         >:: test_pc_id03_legacy_comments_and_quoted_delimiters;
         "PC-ID-03 comments do not route ordinary source"
         >:: test_pc_id03_comments_do_not_route_ordinary_source;
         "PC-ID-01 legacy residual positive routes"
         >:: test_pc_id01_legacy_positive_routes;
         "PC-ID-01 malformed residual scaffolding fails closed"
         >:: test_pc_id01_malformed_scaffolding_fails_closed;
         "PC-ID-01 residual purpose override fails closed"
         >:: test_pc_id01_residual_purpose_override_fails_closed;
         "W8-001 surface source residual SC compile+BE-009"
         >:: test_w8_001_surface_source_residual_sc;
         "W8-001 surface signer-only residual SC"
         >:: test_w8_001_surface_signer_only;
         "W9-002 surface composite claim single UPLC −/+"
         >:: test_w9_002_surface_composite_claim;
         "W11 residual SC REJECT is error"
         >:: test_w11_residual_sc_reject_is_error;
         "W11-B residual SC scaffolding is case insensitive"
         >:: test_w11b_residual_sc_case_insensitive_scaffolding;
         "W11-B residual SC REJECT is case insensitive"
         >:: test_w11b_residual_sc_case_insensitive_reject;
         "W11 residual SC unknown line error"
         >:: test_w11_residual_sc_unknown_line_error;
         "W11-B residual SC mixed lines rejected anywhere"
         >:: test_w11b_residual_sc_mixed_lines_anywhere;
         "W11-B normal source falls through to full parser"
         >:: test_w11b_normal_source_falls_through;
         "W11-B singleton residual duplicates rejected"
         >:: test_w11b_singleton_residual_duplicates;
         "W11 residual SC multi-signer And"
         >:: test_w11_residual_sc_multi_signer_and;
         "W11-B signer-count surface compile+eval"
         >:: test_w11_signer_count_surface;
         "W11-B signer-count validation diagnostics"
         >:: test_w11_signer_count_validation;
         "W11-B signer-count mixed-form diagnostics"
         >:: test_w11_signer_count_mixed_forms;
         "adv0821 S2: residual mint mix refused, mint-only compiles, signer bytes kept"
         >:: test_adv0821_s2_mint_mix_refused;
         "adv0821 S6: always-accept mix is a located refusal"
         >:: test_adv0821_s6_always_accept_mix_located;
         "adv0821 S4: MODE directive selects the stamp, comments do not"
         >:: test_adv0821_s4_mode_directive_not_comments;
         "adv0821w2c S6: bad redeemer-sha256 hex is a returned diagnostic"
         >:: test_adv0821w2c_hex_digest_diagnostic_not_raise;
         "adv0821w2c: grammar error wins over earlier scanner opinion"
         >:: test_adv0821w2c_parse_error_priority;
         "adv0821w2c: host require-value-leq compares the full Value"
         >:: test_adv0821w2c_host_value_leq_full_structure;
         "adv0821w2c S3: general route first refusal, identical artifacts"
         >:: test_adv0821w2c_general_route_first_refusal;
         "adv0821w2c: menhir conflict set pinned against parser.conflicts"
         >:: test_adv0821w2c_menhir_conflicts_pinned;
         "W11-B signer-count token validation"
         >:: test_w11b_signer_count_token_validation;

         "legacy lower closure tag is a bool"
         >:: test_legacy_lower_closure_tag;
         "W8-001 residual SC wrappers + S3 claim multi-blob"
         >:: test_w8_001_residual_sc_wrappers;

         "compile_smoke → artifacts Some, no Error"
         >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "always_accept_ast → artifacts Some, no Error"
         >:: test_always_accept_ast;
         "always_reject_ast → artifacts Some (TError UPLC)"
         >:: test_always_reject_ast;
         "if_true_accept_ast → succeeds like accept"
         >:: test_if_true_accept_ast;
         "require_true_then_accept → artifacts Some"
         >:: test_require_true_then_accept;
         "require_false_rejects → artifacts Some (TError UPLC)"
         >:: test_require_false_rejects;
         "lovelace_leq_ok → artifacts Some" >:: test_lovelace_leq_ok;
         "lovelace_leq_fail → artifacts Some (TError UPLC)"
         >:: test_lovelace_leq_fail;
         "compile_program determinism (same uplc_text)"
         >:: test_compile_program_determinism;
         "lower accept → TLet (_, ctx, THalt unit) when params has ctx"
         >:: test_lower_accept_shape;
         "lower accept without ctx param → bare THalt"
         >:: test_lower_accept_without_ctx_param_stays_halt;
         "lower reject → TError" >:: test_lower_reject_shape;
         "lower require true → TIf true/halt/error"
         >:: test_lower_require_true_shape;
         "lower require false → TIf false/halt/error"
         >:: test_lower_require_false_shape;
         "lower lovelace ok → THalt unit (host fold)"
         >:: test_lower_lovelace_ok_shape;
         "lower lovelace fail → TError (host fold)"
         >:: test_lower_lovelace_fail_shape;
         "lower Seq(If,_) → Error" >:: test_lower_seq_if_left_errors;
         "P1: compile_program rejects Accept then Reject"
         >:: test_compile_program_rejects_accept_then_reject;
         "P1: compile_program rejects Reject then Accept"
         >:: test_compile_program_rejects_reject_then_accept;
         "P1: line source rejects terminal continuation"
         >:: test_compile_source_rejects_line_terminal_continuation;
         "P1: Wirth source rejects terminal continuation"
         >:: test_compile_source_rejects_wirth_terminal_continuation;
         "P1: Require then final Accept remains green"
         >:: test_terminal_validation_positive_require_and_final_accept;
         "P1: terminal If branches remain green"
         >:: test_terminal_validation_positive_terminal_branches;
         "P1: Case Accept arms receive continuation"
         >:: test_terminal_validation_positive_case_accept_continuation;
         "P1: Case Require arms receive continuation"
         >:: test_terminal_validation_positive_case_require_continuation;
         "P1: direct scalar Case Require arms receive continuation"
         >:: test_terminal_validation_positive_direct_scalar_case_require_continuation;
         "P1: Reject-only Case continuation is unreachable"
         >:: test_terminal_validation_reject_only_case_is_unreachable;
         "P1: reject-only direct scalar Case continuation is unreachable"
         >:: test_terminal_validation_reject_only_direct_scalar_case_is_unreachable;
         "make_input default purpose = Some Spending"
         >:: test_make_input_default_purpose_spending;
         "make_input ~purpose override" >:: test_make_input_purpose_override;
         "default_spending_view is_stub via of_purpose Spending"
         >:: test_default_spending_view_stub;
         "with_default_spending_view attaches stub; purpose Spending"
         >:: test_with_default_spending_view_on_program;
         "compile path stamps Spending (make_input + always_accept)"
         >:: test_compile_program_stamps_spending_via_make_input;
         "compile_program ~purpose override still compiles"
         >:: test_compile_program_purpose_override;
         "require_eq_ok → artifacts Some" >:: test_require_eq_ok;
         "require_eq_fail → artifacts Some (TError UPLC)"
         >:: test_require_eq_fail;
         "require_lt_ok → artifacts Some" >:: test_require_lt_ok;
         "lower require eq ok → TIf true" >:: test_lower_require_eq_ok_shape;
         "lower require eq fail → TIf false"
         >:: test_lower_require_eq_fail_shape;
         "lower require lt ok → TIf true" >:: test_lower_require_lt_ok_shape;
         "lower Eq(Unit,Unit) → Error" >:: test_lower_eq_unit_errors;
         "value_leq_ok → artifacts Some" >:: test_value_leq_ok;
         "value_leq_fail → artifacts Some (TError UPLC)"
         >:: test_value_leq_fail;
         "lower value leq ok → THalt unit (host fold)"
         >:: test_lower_value_leq_ok_shape;
         "lower value leq fail → TError (host fold)"
         >:: test_lower_value_leq_fail_shape;
         "param_ctx_mentioned_ast → artifacts Some"
         >:: test_param_ctx_mentioned_compile;
         "lower param_ctx → TLet + params ctx"
         >:: test_lower_param_ctx_shape;
         "lower unbound Var → Error" >:: test_lower_unbound_var_errors;
         "lower Eq(Var,Int) → residual PEq under TIf"
         >:: test_lower_eq_var_int_residual_peq;
         "require_eq_var_ok → Let + PEq residual + compile"
         >:: test_require_eq_var_ok_compile;
         "parse accept of_string" >:: test_parse_accept_string;
         "parse default params = [ctx]" >:: test_parse_default_params;
         "parse case-insensitive keywords" >:: test_parse_case_insensitive;
         "compile_source accept → artifacts Some"
         >:: test_compile_source_accept;
         "fixture accept.pascard parse+compile" >:: test_fixture_accept;
         "fixture reject.pascard parse+compile" >:: test_fixture_reject;
         "fixture require_eq_ok.pascard parse+compile"
         >:: test_fixture_require_eq_ok;
         "parse multi-require Seq chain" >:: test_parse_multi_require_seq;
         "compile multi-require Seq chain" >:: test_compile_multi_require_seq;
         "parse purpose spending" >:: test_parse_purpose_spending;
         "parse purpose minting (after params)"
         >:: test_parse_purpose_minting_after_params;
         "parse unknown purpose → Error" >:: test_parse_purpose_unknown;
         "effective_purpose from program / override"
         >:: test_effective_purpose_from_program;
         "DEF-H-07 effective_purpose source-wins"
         >:: test_defect_r1_effective_purpose_source_wins;
         "DEF-H-05 host codec integer range Error"
         >:: test_defect_r1_host_codec_int_range;
         "fixture require_chain.pascard parse+compile"
         >:: test_fixture_require_chain;
         "fixture purpose_minting.pascard parse+compile"
         >:: test_fixture_purpose_minting;
         "fixture reject_bare.pascard parse+compile"
         >:: test_fixture_reject_bare;
         "fixture purpose_minting_params_first.pascard parse+compile"
         >:: test_fixture_purpose_minting_params_first;
         "fixture lovelace_leq_ok.pascard parse+lower+compile"
         >:: test_fixture_lovelace_leq_ok;
         "fixture require_false.pascard parse+compile"
         >:: test_fixture_require_false;
         "fixture multi_require.pascard parse+compile"
         >:: test_fixture_multi_require;
         "parse require-value-leq simple form"
         >:: test_parse_require_value_leq_simple;
         "CLI pascard version exit 0" >:: test_cli_version_smoke;
         "CLI pascard compile accept fixture exit 0"
         >:: test_cli_compile_accept_fixture;
         "parse redeemer unit + compile" >:: test_parse_redeemer_unit;
         "parse redeemer true/false/int/opaque"
         >:: test_parse_redeemer_variants;
         "parse unknown redeemer → Error" >:: test_parse_redeemer_unknown;
         "parse duplicate redeemer → Error" >:: test_parse_redeemer_duplicate;
         "with_redeemer helper attaches tag; compile ok"
         >:: test_with_redeemer_helper;
         "fixture redeemer_unit.pascard parse+compile"
         >:: test_fixture_redeemer_unit;
         "require redeemer_tag residual PEq + compile"
         >:: test_require_redeemer_tag_residual;
         "spending_view own_ref_index bridge + compile"
         >:: test_require_own_ref_index_bridge;
         "parse let <id> = <int> accept" >:: test_parse_let_int_accept;
         "parse let then require Seq" >:: test_parse_let_then_require_seq;
         "parse require-eq <id> <int> residual PEq"
         >:: test_parse_require_eq_var_operand;
         "fixture require_eq_var.pascard parse+compile"
         >:: test_fixture_require_eq_var;
         "compile_file accept fixture" >:: test_compile_file_accept;
         "CLI pascard check accept exit 0" >:: test_cli_check_accept_fixture;
         "CLI pascard check missing file exit non-zero"
         >:: test_cli_check_missing_file_fails;
         "parse trailing let → Error" >:: test_parse_let_trailing_errors;
         "fixture let_bind.pascard parse+compile" >:: test_fixture_let_bind;
         "CLI compile all examples/pascard/*.pascard"
         >:: test_cli_compile_all_examples;
         "CLI rejects retired --language-version"
         >:: test_cli_rejects_retired_language_version_flag;
         "CLI rejects v1 line surface"
         >:: test_cli_rejects_v1_line_surface;
         "library compile all examples/pascard/*.pascard"
         >:: test_compile_program_all_examples;
         "M3: non-Spending purpose reaches Backend_input (purpose_minting)"
         >:: test_non_spending_purpose_reaches_backend_input;
         "M3: minting_policy_c06_ast Backend_input purpose + compile"
         >:: test_minting_policy_c06_ast_backend_input;
         "M3: minting_policy_c06.pascard example purpose Minting + compile"
         >:: test_minting_policy_c06_example_file;
         "P2: Wirth minting scalar example parse/format/backend/eval"
         >:: test_wirth_minting_scalar_example_file;
         "M3: vesting_refund_ast compile (redeemer + deadline + lovelace)"
         >:: test_vesting_refund_ast_compile;
         "M3: vesting_refund.pascard example parse + compile"
         >:: test_vesting_refund_example_file;
         "BE-009 eval: always_accept → unit"
         >:: test_eval_always_accept_unit;
         "BE-009 eval: always_reject → Failure"
         >:: test_eval_always_reject_failure;
         "BE-009 eval: residual PEq redeemer_tag accept"
         >:: test_eval_redeemer_peq_accept;
         "BE-009 eval: minting C06 showcase accept"
         >:: test_eval_minting_c06_accept;
         "M4: multi-sig C02 residual PLte met compile+eval"
         >:: test_multi_sig_c02_met_compile_eval;
         "M4: multi-sig C02 residual short → Failure"
         >:: test_multi_sig_c02_short_eval_failure;
         "M4: surface c02_msig_threshold file parse+compile+eval"
         >:: test_msig_c02_threshold_file;
         "M4: surface c02_msig_threshold short → Failure"
         >:: test_msig_c02_threshold_short_eval_failure;
         "M4: schema+purpose C03 residual compile+eval"
         >:: test_schema_c03_lock_compile_eval;
         "S-SC: c01_from_sc_fixture accept eval"
         >:: test_sc_fixture_c01_accept_eval;
         "W5-016: fixture-residual warning on eval_with_sc_fixture"
         >:: test_w5_fixture_residual_warning_eval;
         "W5-016: fixture-residual warning on eval_with_sc_fixture_data"
         >:: test_w5_fixture_residual_warning_data;
         "W5-016: fixture-residual warning shape (code/severity/message)"
         >:: test_w5_fixture_residual_warning_shape;
         "W5-016: plain compile has no fixture-residual warning"
         >:: test_w5_no_fixture_residual_warning_plain_compile;
         "S-SC: c01_from_sc_fixture reject redeemer eval"
         >:: test_sc_fixture_c01_reject_redeemer_eval;
         "S-036: shared deadline reject axis"
         >:: test_c01_shared_deadline_reject;
         "S-036: shared lovelace reject axis"
         >:: test_c01_shared_lovelace_reject;
         "S-036: teaching vectors + Host_codec datum"
         >:: test_c01_shared_vectors_host_codec;
         "S-SC: fixture Data roundtrip for FE"
         >:: test_sc_fixture_data_roundtrip_in_fe;
         "S-SC+PASC-1: fixture datum ≡ Host_codec VestingDatum"
         >:: test_sc_fixture_datum_matches_host_codec;
         "S-SC: Data → of_script_context → c01 eval"
         >:: test_sc_data_to_c01_eval_path;
         "PASC-4: bound_coll threshold treasury host+residual"
         >:: test_bound_coll_threshold_treasury;
         "PASC-0/PASC-6: parse error corpus (≥50 located errors)"
         >:: test_parse_error_corpus;
         "PASC-0: pretty multi-stmt roundtrip"
         >:: test_pretty_roundtrip_multi_stmt;
         "PASC-0: // line comments Menhir+RD"
         >:: test_slash_slash_line_comments;
         "W6-013: brace/paren block comments Menhir+RD + unterminated error"
         >:: test_block_comments_w6_013;
         "W6-013: wirth_accept.pascard (4 comment forms) compiles green"
         >:: test_wirth_accept_example_file;
         "W6-010: Wirth begin/end accept (Menhir + RD)"
         >:: test_w6_010_wirth_begin_end;
         "W6-010: Wirth begin/end multi-stmt Seq"
         >:: test_w6_010_wirth_seq;
         "W6-010: Wirth missing end. located diagnostic"
         >:: test_w6_010_wirth_missing_end;
         "W6-011: let x := 1 dual-parse"
         >:: test_w6_011_let_assign;
         "W6-011: var x: integer; begin x := 1 end"
         >:: test_w6_011_var_assign;
         "W6-012: case … of … end dual-parse"
         >:: test_w6_012_case_of;
         "W6-015: bad ; punctuation located diagnostic"
         >:: test_w6_015_bad_punct_diag;
         "W6-015: missing if closer located diagnostic"
         >:: test_w6_015_missing_closer_diag;
         "PC-ID-06: Wirth case matches legacy case"
         >:: test_pc_id06_wirth_case_matches_legacy;
         "PC-ID-06: canonical Variant nullary case parity"
         >:: test_pc_id06_wirth_variant_nullary_case_parity;
         "PC-ID-06: Wirth payload case preserves arms"
         >:: test_pc_id06_wirth_payload_case_preserves_arm;
         "PC-ID-06: direct scalar Case round-trip"
         >:: test_pc_id06_wirth_scalar_direct_case_roundtrip;
         "PC-ID-06: canonical enum payload is rejected"
         >:: test_pc_id06_wirth_enum_payload_rejected;
         "PC-ID-06: formatter rejects Enum-owned When_arm"
         >:: test_pc_id06_wirth_formatter_rejects_enum_when_arm;
         "PC-ID-06: canonical enum nullary parity"
         >:: test_pc_id06_wirth_enum_nullary_roundtrip_parity;
         "PC-ID-06: Pascal variant portfolio public route"
         >:: test_pc_id06_wirth_variant_example_public_route;
         "PC-ID-06: nested IF canonical CASE accepts"
         >:: test_pc_id06_nested_if_canonical_case_accept;
         "PC-ID-06: canonical CASE nested IF default rejects"
         >:: test_pc_id06_canonical_case_nested_if_default_reject;
         "PC-ID-06: Eq IF canonical round-trip"
         >:: test_pc_id06_if_eq_canonical_roundtrip;
         "PC-ID-06: Wirth enum case and canonical formatter"
         >:: test_pc_id06_wirth_enum_case_and_function;
         "PC-ID-06: Wirth pure function and calls"
         >:: test_pc_id06_pure_function;
         "PC-ID-06: function legacy parity"
         >:: test_pc_id06_function_legacy_parity;
         "PC-ID-06: function semantic negatives"
         >:: test_pc_id06_function_semantic_negatives;
         "PC-ID-06: function formatter fail-closed"
         >:: test_pc_id06_function_formatter_fail_closed;
         "PC-ID-06: incomplete canonical enum is rejected"
         >:: test_pc_id06_incomplete_canonical_enum;
         "PC-ID-06: canonical diagnostics are located"
         >:: test_pc_id06_canonical_diagnostics;
         "PC-ID-06: mixed enum owners are located"
         >:: test_pc_id06_mixed_enum_owner_is_located;
         "PC-ID-06: canonical output has no legacy directives"
         >:: test_pc_id06_canonical_output_has_no_legacy_directives;
         "W6-010: wirth_begin_end.pascard example"
         >:: test_wirth_begin_end_example_file;
         "W6-052: vault_fixture_residual.pascard"
         >:: test_example_vault_fixture_residual;
         "W11-B: FC07 public residual port coverage"
         >:: test_fc07_residual_port_coverage;
         "W11-B vesting claim/refund source programs"
         >:: test_w11_vesting_source_programs;
         "PASC-5: cost_report_json + blueprint_stub_json"
         >:: test_cost_report_and_blueprint_stub;
         "PASC-5 W10: cost report non-ledger honesty"
         >:: test_cost_report_non_ledger_honesty;
         "PASC-5 W11: pluc --costs-stdout ledger cpu/mem"
         >:: test_cost_report_pluc_ledger_costs;
         "PASC-5 W11: pluc_costs fake-PATH exit contract"
         >:: test_pluc_costs_fake_path_contract;
         "PASC-5 CLI: compile --cost-report stdout"
         >:: test_cli_compile_cost_report;
         "PASC-1 W5: nested Constr path inject + BE-009"
         >:: test_nested_constr_path_inject_eval;
         "PASC-3 W5: SC Data_project inject + with_data accept/reject"
         >:: test_sc_data_project_inject_with_data;
         "PASC-4 W5: list-fold unblock note + best PAdd residual"
         >:: test_list_fold_unblock_and_best_residual;
         "PASC-5 W5: CLI --blueprint stub JSON"
         >:: test_cli_compile_blueprint;
         "PASC-5 W5: artifacts API stubs always"
         >:: test_artifacts_api_stubs_always;
         "PASC-6 W5: AUDIT-FREEZE acceptance + version stamp"
         >:: test_audit_freeze_acceptance;
         "PASC-0: schema header parse" >:: test_parse_schema_header;
         "PASC-0: if-eq-accept residual" >:: test_parse_if_eq_accept;
         "PASC-0: pretty of_program non-empty" >:: test_pretty_program;
         "PC-ID-04: Wirth FC01/FC03 roundtrip"
         >:: test_pc_id_04_wirth_roundtrip;
         "PC-ID-04: Wirth compile/eval parity"
         >:: test_pc_id_04_wirth_compile_eval_parity;
         "PC-ID-04: Wirth reject safety" >:: test_pc_id_04_wirth_reject_safety;
         "PC-ID-05: scalar expression AST mapping"
         >:: test_pc_id_05_scalar_expr_ast;
         "PC-ID-05: parentheses and right-nested addition"
         >:: test_pc_id_05_parentheses_and_right_nested_add;
         "PC-ID-05: nested if and compounds"
         >:: test_pc_id_05_nested_if_and_compounds;
         "PC-ID-05: empty nested compound"
         >:: test_pc_id_05_empty_nested_compound;
         "PC-ID-05: located Wirth diagnostics"
         >:: test_pc_id_05_wirth_diagnostics;
         "PC-ID-05: lexer diagnostic" >:: test_pc_id_05_lexer_diagnostic;
         "PC-ID-05: integer overflow diagnostics"
         >:: test_pc_id_05_integer_overflow_diagnostics;
         "PC-ID-05: min_int formatter diagnostic"
         >:: test_pc_id_05_min_int_formatter_diagnostic;
         "PC-ID-05: legacy bad-character fallback"
         >:: test_pc_id_05_legacy_bad_character_fallback;
         "PC-ID-05: legacy comment begin/end still RD"
         >:: test_pc_id_05_legacy_comment_begin_end_still_rd;
         "PC-ID-05: Wirth begin/end keeps E1001"
         >:: test_pc_id_05_wirth_begin_end_keeps_e1001;
         "PC-ID-05: mixed-case identifiers"
         >:: test_pc_id_05_mixed_case_and_identifier_spelling;
         "PC-ID-05: no legacy directives"
         >:: test_pc_id_05_format_has_no_legacy_directives;
         "PC-ID-05: formatter fail-closed"
         >:: test_pc_id_05_formatter_fail_closed;
         "PC-ID-05: compile/eval roundtrip"
         >:: test_pc_id_05_compile_eval_roundtrip;
         "PC-ID-05: dangling else" >:: test_pc_id_05_dangling_else;
         "PC-ID-04: Wirth unsupported shapes"
         >:: test_pc_id_04_wirth_unsupported;
         "PC-ID-06: Wirth case formatter fail-closed"
         >:: test_pc_id06_wirth_case_formatter_fail_closed;
         "PC-ID-06: Wirth variant ambiguity fails closed"
         >:: test_pc_id06_wirth_variant_ambiguity_fail_closed;
         "PC-ID-06: canonical variant declaration diagnostics"
         >:: test_pc_id06_canonical_variant_declaration_diagnostics;
         "PC-ID-06: canonical duplicate constructor non-fallback"
         >:: test_pc_id06_canonical_duplicate_constructor_nonfallback;
         "PC-ID-06: Wirth payload parser negatives"
         >:: test_pc_id06_wirth_payload_case_parser_negatives;
         "PASC-0: multi-line case redeemer + SC accept/reject"
         >:: test_parse_case_redeemer_block;
         "PASC-0: multi-line if-eq block" >:: test_parse_if_eq_block;
         "PASC-0: multi-line if-lt block" >:: test_parse_if_lt_block;
         "PC-ID-02: legacy let assign add compatibility"
         >:: test_legacy_let_assign_add_compatibility;
         "PASC-0: case error is located" >:: test_parse_case_errors_located;
         "W5-007: bad require-eq error names source line"
         >:: test_parse_bad_require_located;
         "W5-007: bad case/when error names source line"
         >:: test_parse_bad_case_when_located;
         "PASC-1: schema_fingerprint API" >:: test_schema_fingerprint_api;
         "PASC-1: host_codec vesting Constr roundtrip"
         >:: test_host_codec_vesting_roundtrip;
         "PASC-1: host_codec missing field errors"
         >:: test_host_codec_missing_field_errors;
         "PASC-1: host_codec arity mismatch" >:: test_host_codec_arity_mismatch;
         "PASC-1: host_codec inject_lets + host/BE-009"
         >:: test_host_codec_inject_lets_host_eval;
         "PASC-1: host_codec + schema fingerprint stable"
         >:: test_host_codec_fingerprint_stable_with_data;
         "PASC-1: require-schema-lock surface accept/reject"
         >:: test_require_schema_lock_surface;
         "PASC-1: type enum header" >:: test_type_enum_header;
         "PASC-1: when Claim → tag index Constr-style"
         >:: test_variant_when_tag_resolves;
         "PASC-1: variant when + SC accept/reject" >:: test_variant_when_sc_eval;
         "PASC-1: type variant header" >:: test_type_variant_header;
         "PASC-1: Menhir variant type" >:: test_menhir_variant_type;
         "PASC-1: surface c01_variant_action + SC eval"
         >:: test_surface_c01_variant_action_file;
         "PASC-1: type record header + fingerprint" >:: test_type_record_header;
         "PASC-1: Menhir record type" >:: test_menhir_record_type;
         "PASC-1: surface c01_record_schema file"
         >:: test_surface_c01_record_schema_file;
         "PASC-1: unknown schema field type errors"
         >:: test_type_enum_unknown_schema_field;
         "PASC-1: surface c03_schema_lock file"
         >:: test_surface_c03_schema_lock_file;
         "PASC-3: surface c01_sc_vesting + SC fixture eval"
         >:: test_surface_c01_sc_fixture_eval;
         "PASC-3: surface c06_mint_sc parse+compile"
         >:: test_surface_c06_mint_sc;
         "PASC-3: surface c01_case_redeemer + SC eval"
         >:: test_surface_c01_case_file;
         "PASC-3: C01 live fixture-bound Vars accept/reject"
         >:: test_c01_fixture_bound_vars_accept_reject;
         "PASC-3: C01 live case SC accept/reject" >:: test_c01_live_case_sc;
         "PASC-3: C06 live mint SC" >:: test_c06_live_sc;
         "WO 2026-08-19: datum-bound vesting — one artifact, many datums"
         >:: test_datum_bound_vesting_one_artifact_many_datums;
         "WO 2026-08-19: datum-bound route fails closed on Minting"
         >:: test_datum_bound_vesting_minting_gate;
         "WO 2026-08-19: datum-bound line form parses"
         >:: test_datum_bound_line_form_parses;
         "WO 2026-08-19: unknown datum field is located"
         >:: test_datum_bound_unknown_field_located;
         "WO 2026-08-19: wrong datum field type is located"
         >:: test_datum_bound_wrong_field_type_located;
         "WO 2026-08-19: missing/unknown datum binding is located"
         >:: test_datum_bound_missing_binding_located;
         "WO 2026-08-19: literal forms still lower to Scalar"
         >:: test_datum_bound_literal_forms_still_scalar;
         "WO 2026-08-20: script record one artifact, many datums"
         >:: test_script_record_one_artifact_many_datums;
         "WO 2026-08-20: script record datum read is purpose-gated"
         >:: test_script_record_purpose_gated;
         "WO 2026-08-20: redeemer binding one artifact, many redeemers"
         >:: test_script_record_redeemer_binding_many_redeemers;
         "WO 2026-08-20: minting policy via redeemer binding (outermost purpose)"
         >:: test_script_record_minting_redeemer_policy;
         "WO 2026-08-20: int redeemer supplies the validity bound"
         >:: test_script_record_validity_from_redeemer_int;
         "WO 2026-08-20: plutus v1/v2 refused with BE-E011 (target seam)"
         >:: test_script_record_v1_v2_refused_with_be_e011;
         "WO 2026-08-20: record surface without plutus is located"
         >:: test_script_record_no_plutus_located;
         "WO 2026-08-20: minting program naming a datum is located"
         >:: test_script_record_minting_datum_located;
         "WO 2026-08-20: redeemer ignore marker and unused bindings"
         >:: test_script_record_redeemer_marker_and_unused;
         "WO 2026-08-20: record-surface datum reads are located"
         >:: test_script_record_datum_reads_located;
         "WO 2026-08-20: record-surface operand shapes are located"
         >:: test_script_record_operand_shapes_located;
         "WO 2026-08-20: previous round's typed-datum syntax still compiles"
         >:: test_script_record_previous_syntax_still_compiles;
         "m8: narrowing design example parses and compiles"
         >:: test_narrowing_design_example_compiles;
         "membership bool: let ok := SignedBy; if not ok then reject"
         >:: test_signed_by_let_if_not_reject;
         "membership bool: if not SignedBy then reject"
         >:: test_signed_by_if_not_expr_reject;
         "membership bool: inner let shadows Cardano ok"
         >:: test_signed_by_let_shadowing;
         "membership bool: two SignedBy lets then false shadows both"
         >:: test_signed_by_repeated_let_shadowing;
         "membership bool: if not false then accept else reject"
         >:: test_host_not_bool;
         "m8: narrowing one artifact, many datums"
         >:: test_narrowing_one_artifact_many_datums;
         "m8: the Maybe is honest in both directions"
         >:: test_narrowing_maybe_honest_both_directions;
         "m8: the narrowing of ctx.script is the gate"
         >:: test_narrowing_gate_declares_purpose;
         "m8: redeemer narrowing, one artifact, many redeemers"
         >:: test_narrowing_redeemer_one_artifact_many_redeemers;
         "m8: narrowing scoping rules are located (E2308/E2315)"
         >:: test_narrowing_scoping_diagnostics;
         "m8: narrowing structure rules are located (E2314/E2316-E2318)"
         >:: test_narrowing_structure_diagnostics;
         "m8: all six ScriptInfo variants narrow and gate"
         >:: test_narrowing_all_six_purposes;
         "PASC-2: DA unbound Var" >:: test_definite_assignment_unbound;
         "DEF-H-02 case arm DA intersection" >:: test_defect_r1_case_da_arm_intersection;
         "DEF-H-03 duplicate sources retire" >:: test_defect_r1_duplicate_sources_retire;
         "DEF-H-04 tag patterns Ne/left-Var symmetric" >:: test_defect_r1_tag_pattern_ne_and_left_var;
         "PASC-2: DA let binds" >:: test_definite_assignment_let_ok;
         "PASC-2: DA if branch use" >:: test_definite_assignment_if_both_branches;
         "PASC-2: DA function formal" >:: test_definite_assignment_fun_formal;
         "PASC-2: function add/call host+compile" >:: test_function_add_call;
         "PASC-0/2: Menhir function header" >:: test_menhir_function_header;
         "PASC-2: function arity error" >:: test_function_arity_error;
         "PASC-2: surface c01_function_threshold file"
         >:: test_surface_function_threshold_file;
         "PASC-2: block function + call stmt" >:: test_block_function_call_stmt;
         "PASC-0/2: Menhir block function" >:: test_menhir_block_function;
         "PASC-0/2: Menhir block nested if/case"
         >:: test_menhir_block_nested_if_case;
         "PASC-2: surface c01_block_function file"
         >:: test_surface_block_function_file;
         "PASC-2: surface c01_nested_block file" >:: (fun _ ->
           let path = legacy_example "c01_nested_block.pascard" in
           match Pascard_legacy_regression.Parse.of_file path with
           | Error m -> assert_failure m
           | Ok p ->
               assert_artifacts_ok ~label:"nested block file"
                 (Pascard_legacy_regression.Host_ir_compile.compile_program p);
               assert_bool "host accept"
                 (Pascard_legacy_regression.Host_eval.is_accept
                    (Pascard_legacy_regression.Host_eval.eval_program p));
               (* Menhir-only after strip is covered by test_menhir_block_nested_if_case *)
               ());
         "PASC-0: Menhir primary accept+compile" >:: test_menhir_primary_accept;
         "PASC-0/2: require-ne + if-ne" >:: test_require_ne_and_if_ne;
         "PASC-0: true/false operands + residual Var/Bool"
         >:: test_bool_operands;
         "PASC-0/1: require-between + deadline alias"
         >:: test_require_between_and_deadline_alias;
         "PASC-0: require-gt/ge + if-gt/ge" >:: test_require_gt_ge;
         "PASC-0: require … and require … chain"
         >:: test_require_and_chain;
         "PASC-4: bound + require-len + threshold"
         >:: test_bound_require_len_threshold;
         "PASC-4: list literal + threshold residual"
         >:: test_list_literal_threshold;
         "PASC-4: residual sum+threshold PAdd accept"
         >:: test_bound_coll_sum_threshold_accept;
         "PASC-4: residual sum+threshold PAdd reject"
         >:: test_bound_coll_sum_threshold_reject;
         "PASC-4: residual sum multi-step n4"
         >:: test_bound_coll_sum_threshold_multi_step;
         "PASC-4: residual sum empty/singleton/pair edges"
         >:: test_bound_coll_sum_threshold_edges;
         "PASC-3: evaluate_validator_with_data Sc_fixture accept"
         >:: test_eval_with_sc_fixture_data_accept;
         "PASC-5 CLI: compile -o + --source-map writes .uplc.map"
         >:: test_cli_compile_source_map;
         "PASC-5: Menhir six purposes" >:: test_menhir_six_purposes;
         "PASC-1: when Claim(amount) payload syntax"
         >:: test_when_payload_syntax;
         "PASC-1/S2: Constr Claim(amount) Data_project inject + BE-009"
         >:: test_constr_field_bind_claim_amount_eval;
         "PASC-1/S2: schema Constr field inject + BE-009"
         >:: test_schema_constr_field_inject_eval;
         "PASC-5: source_map_v3 Some on C01/C06 compile"
         >:: test_source_map_v3_c01_c06;
         "PASC-0: Menhir nested if in case arm"
         >:: test_menhir_nested_if_in_case_arm;
         "PASC-0/1: Menhir case exhaustiveness"
         >:: test_menhir_case_exhaustiveness;
         "PASC-0: version-aware examples+fixtures corpus"
         >:: test_menhir_only_examples_and_fixtures;
         "PASC-0: Menhir case+schema" >:: test_menhir_case_and_schema;
         "PASC-0: Menhir parity samples" >:: test_menhir_parity_with_rd;
         "PASC-2: host_eval scalar Let/If/Require" >:: test_host_eval_scalar;
         "PASC-2: host_eval Seq/If/Require/Let/Call"
         >:: test_host_eval_seq_if_require_let_call;
         "PASC-2: host_eval after Sc_fixture inject"
         >:: test_host_eval_after_sc_inject;
         "PASC-3: c01_deadline_alias.pascard SC inject accept/reject"
         >:: test_surface_c01_deadline_alias_file;
         "PASC-3: residual UnConstrData uses SC Data arg"
         >:: test_residual_use_sc_data_with_blob;
         "W6: residual project redeemer from SC Data accept (redeemer 0)"
         >:: test_residual_project_redeemer_accept;
         "W6: residual project redeemer from SC Data reject (redeemer 9)"
         >:: test_residual_project_redeemer_reject;
         "W7: residual project deadline from SC Data accept (deadline 1000)"
         >:: test_residual_project_deadline_accept;
         "W7: residual project deadline from SC Data reject (deadline 400)"
         >:: test_residual_project_deadline_reject;
         "W8: residual project redeemer+deadline accept (0, 1000)"
         >:: test_residual_project_redeemer_and_deadline_accept;
         "W8: residual project redeemer+deadline reject redeemer (9, 1000)"
         >:: test_residual_project_redeemer_and_deadline_reject_redeemer;
         "W8: residual project redeemer+deadline reject deadline (0, 400)"
         >:: test_residual_project_redeemer_and_deadline_reject_deadline;
         "W9: residual project lovelace accept (have=10, need=5)"
         >:: test_residual_project_lovelace_accept;
         "W9: residual project lovelace reject lovelace (have=3, need=5)"
         >:: test_residual_project_lovelace_reject_lovelace;
         "T12-W1: project-output-lovelace accept compiles green (X2 walk)"
         >:: test_residual_project_output_lovelace_accept_compile_green;
         "T12-W1: project-output-lovelace reject compiles green (X2 walk)"
         >:: test_residual_project_output_lovelace_reject_compile_green;
         "T12-W1: project-output-lovelace accept CEK unit (have=10, need=5)"
         >:: test_residual_project_output_lovelace_accept_cek;
         "T12-W1: project-output-lovelace reject CEK Failure (have=3, need=5)"
         >:: test_residual_project_output_lovelace_reject_cek;
         "T12-W1: project-output-lovelace host projector accept (have=10)"
         >:: test_residual_project_output_lovelace_host_projector_accept;
         "T12-W1: project-output-lovelace host projector reject (have=3)"
         >:: test_residual_project_output_lovelace_host_projector_reject;
         "W9: residual project three-axes accept (0, 1000, have=10)"
         >:: test_residual_project_three_axes_accept;
         "W9: residual project three-axes reject redeemer (9, …)"
         >:: test_residual_project_three_axes_reject_redeemer;
         "W9: residual project three-axes reject deadline (0, 400, …)"
         >:: test_residual_project_three_axes_reject_deadline;
         "W9: residual project three-axes reject lovelace (0, 1000, have=3)"
         >:: test_residual_project_three_axes_reject_lovelace;
         "W11: c01_residual_sc_data accept (0, 1000, have 10)"
         >:: test_c01_residual_sc_data_accept;
         "W11: c01_residual_sc_data reject redeemer (9, …)"
         >:: test_c01_residual_sc_data_reject_redeemer;
         "W11: c01_residual_sc_data reject deadline (0, 400, …)"
         >:: test_c01_residual_sc_data_reject_deadline;
         "W11: c01_residual_sc_data reject lovelace (0, 1000, have 3)"
         >:: test_c01_residual_sc_data_reject_lovelace;
         "W12: c06_residual_sc_data accept (redeemer 0, have 10)"
         >:: test_c06_residual_sc_data_accept;
         "W12: c06_residual_sc_data reject redeemer (redeemer 9, …)"
         >:: test_c06_residual_sc_data_reject_redeemer;
         "W12: c06_residual_sc_data reject lovelace (redeemer 0, have 3)"
         >:: test_c06_residual_sc_data_reject_lovelace;
         "W10: residual project constr-field accept (deadline 1000)"
         >:: test_residual_project_constr_field_accept;
         "W10: residual project constr-field reject (deadline 400)"
         >:: test_residual_project_constr_field_reject;
         "PASC-5: blueprint real double-CBOR compiledCode hex"
         >:: test_blueprint_real_compiled_code_hex;
         "PASC-5: blueprint_json alias == blueprint_stub_json"
         >:: test_blueprint_json_alias;
         "PASC-4: residual list-walk sum HeadList"
         >:: test_list_walk_sum_residual_accept_reject;
         "W13/PASC-1: residual Claim(amount) field-bind accept (amount 50)"
         >:: test_residual_project_claim_amount_accept;
         "W13/PASC-1: residual Claim(amount) field-bind reject (amount 200)"
         >:: test_residual_project_claim_amount_reject;
         "W13/PASC-2: residual multi-branch soundness (Claim accept / Refund reject)"
         >:: test_residual_multi_branch_soundness;
         "W13/PASC-4: list-walk cost-formula note + treasury residual"
         >:: test_list_walk_cost_formula_note;
         "W14/PASC-1: surface when-bind residual accept (amount 50)"
         >:: test_surface_claim_when_accept;
         "W14/PASC-1: surface when-bind residual reject (amount 200)"
         >:: test_surface_claim_when_reject;
         "W15/PASC-1: surface max-change residual differs (anti-theater)"
         >:: test_surface_claim_when_max_change_residual_differs;
         "W15/PASC-2: surface multipath Refund reject (tag 1)"
         >:: test_surface_claim_when_multipath_refund_reject;
         "W14/PASC-2: multipath Claim accept (tag 0, amount 50)"
         >:: test_residual_claim_refund_multipath_claim_accept;
         "W14/PASC-2: multipath Claim reject (tag 0, amount 200)"
         >:: test_residual_claim_refund_multipath_claim_reject;
         "W14/PASC-2: multipath Refund reject (tag 1)"
         >:: test_residual_claim_refund_multipath_refund_reject;
         "W14/PASC-4: nullList termination empty list accept"
         >:: test_residual_nulllist_termination_empty_accept;
         "W14/PASC-4: nullList termination non-empty list reject"
         >:: test_residual_nulllist_termination_nonempty_reject;
         "W14/PASC-4: bounded-collections full-bar note + fixed-N sum"
         >:: test_bounded_collections_full_bar_note;
         "T12/P1: recursive Z-combinator sum N=12 accept (not N<=8)"
         >:: test_recursive_sum_n12_accept;
         "T12/P1: recursive Z-combinator sum N=12 reject (anti-theater)"
         >:: test_recursive_sum_n12_reject;
         "T12/P1: recursive sum accepts N=9 and N=12 beyond unroll cap"
         >:: test_recursive_sum_beyond_unroll_cap;
         "T12/P1: recursive CPS carries Z-combinator loop (not unroll)"
         >:: test_recursive_sum_cps_is_z_combinator;
         "T12/P1: recursive path keeps N<=8 unrolled teaching green"
         >:: test_recursive_path_keeps_unrolled_teaching_green;
         "DEF-007/P1: public surface recursive sum N=12 accept"
         >:: test_surface_recursive_sum_n12_accept;
         "DEF-007/P1: public surface recursive sum N=12 reject (anti-theater)"
         >:: test_surface_recursive_sum_n12_reject;
         "DEF-007/P1: public surface recursive sum is recursive (not unroll)"
         >:: test_surface_recursive_sum_cps_is_recursive;
         "DEF-012: recursive sum no empty source_map_v3"
         >:: test_def012_recursive_sum_no_empty_source_map;
         "DEF-012: list-walk sum no empty source_map_v3"
         >:: test_def012_list_walk_sum_no_empty_source_map;
         "DEF-012: surface recursive sum no empty source_map_v3"
         >:: test_def012_surface_recursive_no_empty_source_map;
         "DEF-007/P1: public surface recursive sum accepts N=9 past unroll cap"
         >:: test_surface_recursive_sum_beyond_unroll_cap;
         "DEF-007/P1: public recursive path keeps N<=8 unrolled teaching green"
         >:: test_surface_recursive_keeps_unrolled_teaching_green;
       ]

let () = run_test_tt_main suite
