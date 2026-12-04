(** S-036 observational C01 agreement: PasCard ↔ CABOL on shared teaching vectors.

    Both sides are compiled and evaluated via [Eval_reference.evaluate_validator]
    (BE-009 residual). This is not documentation of other test names. *)

open OUnit2
open Cabol_backend

(** Locate the tree holding the CABOL fixtures.

    [Sys.argv.(0)] carries no directory under [dune test], and the cwd is the
    stanza's build directory rather than the repository root, so the old
    dirname-three-times form silently resolved to ["."]. Search upward from the
    cwd first, then from the executable, for the directory that actually holds
    the fixtures. Under [dune test] that is the build directory, which has them
    because the stanza declares the fixture tree as a dependency; run directly
    from the repository, it is the repository root. *)
let root =
  let marker = "test/family/cabol/c01_vesting_shape.cabol" in
  let rec up dir fuel =
    if fuel = 0 then None
    else if Sys.file_exists (Filename.concat dir marker) then Some dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then None else up parent (fuel - 1)
  in
  match up (Sys.getcwd ()) 12 with
  | Some dir -> dir
  | None -> (
      match up (Filename.dirname Sys.executable_name) 12 with
      | Some dir -> dir
      | None ->
          assert_failure
            (Printf.sprintf
               "cannot locate %s from cwd %s or executable %s" marker
               (Sys.getcwd ()) Sys.executable_name))

let family_cabol name = Filename.concat root (Filename.concat "test/family/cabol" name)

(** A real Spending [ScriptContext] Data argument.

    These fixtures declare a LINKAGE SECTION, so the compiler emits the V3
    preamble that destructures the context. Applying a dummy [Unit] therefore
    dies in [unConstrData] before reaching the body — which silently made the
    reject assertions pass for the wrong reason. Evaluate with real Data. *)
let accept_context () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let evaluate_with_context (arts : Backend_artifacts.t) =
  Eval_reference.evaluate_validator_with_data arts (accept_context ())

(** Compile a CABOL family fixture through the product Cardano path
    (parse → CPS → [compile_from_cps]), return artifacts. *)
let compile_cabol_file path : Backend_artifacts.t =
  match Cabol_parser.Parse.parse_and_validate_file path with
  | Cabol_parser.Parse.Error e ->
      assert_failure
        (Printf.sprintf "CABOL parse %s:%d:%d: %s" path e.line e.column
           e.message)
  | Cabol_parser.Parse.Ok program -> (
      let cps_prog =
        try Cabol_cps.Transform.transform_program program
        with Cabol_cps.Transform_error.Error err ->
          assert_failure
            (Printf.sprintf "CABOL CPS %s: %s" path
               (Cabol_cps.Transform_error.to_string err))
      in
      let field_info =
        Cabol_cps.Field_analysis.analyze_program program cps_prog
      in
      let input : Backend_input.t =
        {
          program = cps_prog;
          source_files = [ { path; content = None } ];
          field_strategy = Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None;
        }
      in
      let config =
        let c = Backend_config.default () in
        { c with language_id = "cabol"; pretty = true }
      in
      let outcome = Compile.compile_from_cps config input in
      match outcome.artifacts with
      | None ->
          let diags =
            String.concat "; "
              (List.map Diagnostic.to_string outcome.diagnostics)
          in
          assert_failure
            (Printf.sprintf "CABOL compile %s failed: %s" path diags)
      | Some arts -> arts)

let test_cabol_accept_unit_observational _ =
  let arts = compile_cabol_file (family_cabol "c01_vesting_shape.cabol") in
  let r = evaluate_with_context arts in
  assert_bool
    (Printf.sprintf "CABOL C01 accept → unit; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_unit_success r)

let test_cabol_reject_failure_observational _ =
  let arts = compile_cabol_file (family_cabol "c01_vesting_reject.cabol") in
  let r = evaluate_with_context arts in
  assert_bool
    (Printf.sprintf "CABOL C01 reject → Failure; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_failure r)

(** PasCard side: shared teaching fixtures via [eval_with_sc_fixture]. *)
let test_pascard_accept_unit_observational _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  (match out.artifacts with
  | None -> assert_failure "PasCard C01 accept compile failed"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "PasCard C01 accept → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_pascard_deadline_reject_observational _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  (match out.artifacts with
  | None -> assert_failure "PasCard deadline reject compile failed"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "PasCard deadline reject → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_pascard_lovelace_reject_observational _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let p = Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx in
  let out, ev = Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx p in
  (match out.artifacts with
  | None -> assert_failure "PasCard lovelace reject compile failed"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "PasCard lovelace reject → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** Cross-language agreement on teaching accept + deadline reject axes. *)
let test_agreement_accept_both_unit _ =
  let cabol =
    evaluate_with_context
      (compile_cabol_file (family_cabol "c01_vesting_shape.cabol"))
  in
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let _, pascard =
    Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx
      (Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx)
  in
  assert_bool "CABOL accept unit" (Eval_reference.is_unit_success cabol);
  assert_bool "PasCard accept unit" (Eval_reference.is_unit_success pascard)

let test_agreement_deadline_reject_both_fail _ =
  (* CABOL family reject uses now=2000 >= deadline=1000 (deadline axis). *)
  let cabol =
    evaluate_with_context
      (compile_cabol_file (family_cabol "c01_vesting_reject.cabol"))
  in
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let _, pascard =
    Pascard_legacy_regression.Host_ir_compile.eval_with_sc_fixture fx
      (Pascard_legacy_regression.Host_ir_compile.c01_from_sc_fixture fx)
  in
  assert_bool "CABOL deadline reject Failure"
    (Eval_reference.is_failure cabol);
  assert_bool "PasCard deadline reject Failure"
    (Eval_reference.is_failure pascard)

(** NR-SC-DATA-CEK residual path: **identical residual UPLC**, different shared
    ScriptContext **Data** blobs → opposite CEK outcomes (field-dependent).

    Uses [eval_residual_project_three_axes] (redeemer ∧ deadline ∧ lovelace)
    with [evaluate_validator_with_data] — not host flat inject. *)
let test_residual_sc_data_three_axis_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev =
    Cabol_pascard.Pascard.eval_residual_project_three_axes fx
  in
  (match out.artifacts with
  | None -> assert_failure "three-axis residual compile failed"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "three-axis accept → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_residual_sc_data_three_axis_reject_redeemer _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let _, ev =
    Cabol_pascard.Pascard.eval_residual_project_three_axes fx
  in
  assert_bool
    (Printf.sprintf "three-axis redeemer reject → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_residual_sc_data_three_axis_reject_deadline _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let _, ev =
    Cabol_pascard.Pascard.eval_residual_project_three_axes fx
  in
  assert_bool
    (Printf.sprintf "three-axis deadline reject → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_residual_sc_data_three_axis_reject_lovelace _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let _, ev =
    Cabol_pascard.Pascard.eval_residual_project_three_axes fx
  in
  assert_bool
    (Printf.sprintf "three-axis lovelace reject → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** Shared Data blob identity: accept vs reject-redeemer fixtures produce
    different binary Data; same residual program branches on that Data. *)
let test_residual_sc_data_blob_differs_by_fixture _ =
  let open Cabol_uplc.Uplc_ast in
  let d_ok =
    Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  let d_bad =
    Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture ())
  in
  assert_bool "accept and reject-redeemer Data must differ" (d_ok <> d_bad);
  (* Redeemer field is second SC field as I n *)
  match (d_ok, d_bad) with
  | Constr (_, [ _; I z0; _ ]), Constr (_, [ _; I z1; _ ]) ->
      assert_equal ~printer:Z.to_string Z.zero z0;
      assert_bool "reject redeemer ≠ 0" (not (Z.equal z1 Z.zero))
  | _ -> assert_failure "expected SC Constr [txinfo; I redeemer; scriptInfo]"

(** AdaBasic residual lovelace axis on the same shared Data fixtures. *)
let test_adabasic_residual_lovelace_shared_data _ =
  let fx_ok = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let _, ev_ok =
    Cabol_adabasic.Adabasic.Residual.eval_lovelace ~need:5 fx_ok
  in
  let _, ev_bad =
    Cabol_adabasic.Adabasic.Residual.eval_lovelace ~need:5 fx_bad
  in
  assert_bool
    (Printf.sprintf "AdaBasic residual lovelace accept; got %s"
       (Eval_reference.string_of_outcome ev_ok))
    (Eval_reference.is_unit_success ev_ok);
  assert_bool
    (Printf.sprintf "AdaBasic residual lovelace reject; got %s"
       (Eval_reference.string_of_outcome ev_bad))
    (Eval_reference.is_failure ev_bad)

(** Tier-12 X1: product CABOL residual SC C01 (language_id=cabol) via
    [Residual_c01.eval_c01] + [evaluate_validator_with_data] — not host-IF
    teaching body alone. Same residual UPLC, different Sc_fixture Data. *)
let test_cabol_residual_sc_c01_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out, ev = Residual_c01.eval_c01 ~need:5 fx in
  (match out.artifacts with
  | None -> assert_failure "CABOL residual C01 compile failed"
  | Some arts ->
      assert_bool "residual UPLC non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool
    (Printf.sprintf "CABOL residual C01 accept → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_cabol_residual_sc_c01_reject_redeemer _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let _, ev = Residual_c01.eval_c01 ~need:5 fx in
  assert_bool
    (Printf.sprintf "CABOL residual C01 redeemer reject → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_cabol_residual_sc_c01_reject_lovelace _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let _, ev = Residual_c01.eval_c01 ~need:5 fx in
  assert_bool
    (Printf.sprintf "CABOL residual C01 lovelace reject → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let suite =
  "c01-agreement"
  >::: [
         "CABOL C01 accept BE-009 unit"
         >:: test_cabol_accept_unit_observational;
         "CABOL C01 reject BE-009 Failure"
         >:: test_cabol_reject_failure_observational;
         "PasCard C01 accept BE-009 unit"
         >:: test_pascard_accept_unit_observational;
         "PasCard C01 deadline reject BE-009"
         >:: test_pascard_deadline_reject_observational;
         "PasCard C01 lovelace reject BE-009"
         >:: test_pascard_lovelace_reject_observational;
         "agreement accept both unit"
         >:: test_agreement_accept_both_unit;
         "agreement deadline reject both Failure"
         >:: test_agreement_deadline_reject_both_fail;
         "residual SC Data three-axis accept"
         >:: test_residual_sc_data_three_axis_accept;
         "residual SC Data three-axis reject redeemer"
         >:: test_residual_sc_data_three_axis_reject_redeemer;
         "residual SC Data three-axis reject deadline"
         >:: test_residual_sc_data_three_axis_reject_deadline;
         "residual SC Data three-axis reject lovelace"
         >:: test_residual_sc_data_three_axis_reject_lovelace;
         "residual SC Data blob differs by fixture"
         >:: test_residual_sc_data_blob_differs_by_fixture;
         "AdaBasic residual lovelace shared SC Data"
         >:: test_adabasic_residual_lovelace_shared_data;
         "CABOL residual SC C01 accept (X1)"
         >:: test_cabol_residual_sc_c01_accept;
         "CABOL residual SC C01 reject redeemer (X1)"
         >:: test_cabol_residual_sc_c01_reject_redeemer;
         "CABOL residual SC C01 reject lovelace (X1)"
         >:: test_cabol_residual_sc_c01_reject_lovelace;
       ]

let () = run_test_tt_main suite
