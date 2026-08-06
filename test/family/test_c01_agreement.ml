(** S-036 observational C01 agreement: PasCard ↔ CABOL on shared teaching vectors.

    Both sides are compiled and evaluated via [Eval_reference.evaluate_validator]
    (BE-009 residual). This is not documentation of other test names. *)

open OUnit2
open Cabol_backend

let root =
  (* test/family → repo root *)
  Filename.dirname (Filename.dirname (Filename.dirname Sys.argv.(0)))
  |> fun p ->
  (* Prefer CWD when running under dune (cwd = project root). *)
  if Sys.file_exists "test/family/cabol/c01_vesting_shape.cabol" then "."
  else p

let family_cabol name = Filename.concat root (Filename.concat "test/family/cabol" name)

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
  let r = Eval_reference.evaluate_validator arts in
  assert_bool
    (Printf.sprintf "CABOL C01 accept → unit; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_unit_success r)

let test_cabol_reject_failure_observational _ =
  let arts = compile_cabol_file (family_cabol "c01_vesting_reject.cabol") in
  let r = Eval_reference.evaluate_validator arts in
  assert_bool
    (Printf.sprintf "CABOL C01 reject → Failure; got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_failure r)

(** PasCard side: shared teaching fixtures via [eval_with_sc_fixture]. *)
let test_pascard_accept_unit_observational _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let p = Cabol_pascard.Pascard.c01_from_sc_fixture fx in
  let out, ev = Cabol_pascard.Pascard.eval_with_sc_fixture fx p in
  (match out.artifacts with
  | None -> assert_failure "PasCard C01 accept compile failed"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "PasCard C01 accept → unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let test_pascard_deadline_reject_observational _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let p = Cabol_pascard.Pascard.c01_from_sc_fixture fx in
  let out, ev = Cabol_pascard.Pascard.eval_with_sc_fixture fx p in
  (match out.artifacts with
  | None -> assert_failure "PasCard deadline reject compile failed"
  | Some _ -> ());
  assert_bool
    (Printf.sprintf "PasCard deadline reject → Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_pascard_lovelace_reject_observational _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let p = Cabol_pascard.Pascard.c01_from_sc_fixture fx in
  let out, ev = Cabol_pascard.Pascard.eval_with_sc_fixture fx p in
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
    Eval_reference.evaluate_validator
      (compile_cabol_file (family_cabol "c01_vesting_shape.cabol"))
  in
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let _, pascard =
    Cabol_pascard.Pascard.eval_with_sc_fixture fx
      (Cabol_pascard.Pascard.c01_from_sc_fixture fx)
  in
  assert_bool "CABOL accept unit" (Eval_reference.is_unit_success cabol);
  assert_bool "PasCard accept unit" (Eval_reference.is_unit_success pascard)

let test_agreement_deadline_reject_both_fail _ =
  (* CABOL family reject uses now=2000 >= deadline=1000 (deadline axis). *)
  let cabol =
    Eval_reference.evaluate_validator
      (compile_cabol_file (family_cabol "c01_vesting_reject.cabol"))
  in
  let fx = Cabol_kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let _, pascard =
    Cabol_pascard.Pascard.eval_with_sc_fixture fx
      (Cabol_pascard.Pascard.c01_from_sc_fixture fx)
  in
  assert_bool "CABOL deadline reject Failure"
    (Eval_reference.is_failure cabol);
  assert_bool "PasCard deadline reject Failure"
    (Eval_reference.is_failure pascard)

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
       ]

let () = run_test_tt_main suite
