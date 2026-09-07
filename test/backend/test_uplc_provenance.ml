open OUnit2

module A = Cabol_common.Ast
module C = Cabol_cps.Cps_ast
module U = Cabol_uplc.Uplc_ast
module O = Cabol_uplc.Optimize
module S = Cabol_uplc.Span_final_complete
module F = Cabol_uplc.Span_flatten_stack

let loc line col =
  A.{ filename = "provenance.cbl"; line_start = line; line_end = line;
      col_start = col; col_end = col + 1 }

let named_locs name mappings =
  List.filter_map
    (function
      | F.SourceMapping { loc; name = Some actual; _ } when actual = name ->
          Some loc
      | _ -> None)
    mappings

let render ?(loc_map = []) ?(use_locs = []) term =
  S.generate_complete ~loc_map ~use_locs ~synthetic_names:(Hashtbl.create 1)
    term

let test_codegen_retains_cps_location _ =
  let origin = loc 7 3 in
  match Cabol_uplc.Codegen_textual.generate (C.TLocated (origin, C.TValue C.VUnit)) with
  | U.TLocated (actual, U.Constant U.Unit) -> assert_equal origin actual
  | actual ->
      assert_failure
        ("located CPS origin was erased by UPLC codegen: "
        ^ Cabol_uplc.Uplc_pp.string_of_term actual)

let test_text_and_evaluation_ignore_provenance _ =
  let raw = U.Lambda (U.Name ("ctx", 1), U.Var (U.Name ("ctx", 1))) in
  let located = U.TLocated (loc 2 1, raw) in
  assert_equal
    (Cabol_uplc.Uplc_pp.string_of_program (U.mk_program raw))
    (Cabol_uplc.Uplc_pp.string_of_program (U.mk_program located));
  assert_equal
    (Cabol_uplc.Uplc_pp.string_of_program_compact (U.mk_program raw))
    (Cabol_uplc.Uplc_pp.string_of_program_compact (U.mk_program located));
  assert_bool "located unit evaluates like raw unit"
    (Cabol_backend.Eval_reference.is_unit_success
       (Cabol_backend.Eval_reference.run
          (U.mk_program (U.TLocated (loc 3 1, U.Constant U.Unit)))))

let test_exact_occurrences_survive_reorder_and_dce _ =
  let early = loc 2 1 and late = loc 8 3 and dead = loc 4 2 in
  let ctx = U.Name ("ctx", 1) and unused = U.Name ("unused", 2) in
  (* A CPS let prints its body before its value in UPLC. O1+ then deletes the
     unused value. Each retained occurrence must keep its own origin. *)
  let term =
    U.Apply
      (U.Lambda (unused, U.TLocated (late, U.Var ctx)),
       U.TLocated (early, U.Var ctx))
  in
  List.iter
    (fun level ->
      let optimized = O.optimize_at_level level term in
      let _, mappings = render optimized in
      let expected =
        match level with
        | Cabol_common.Optimization_level.O0 -> [ late; early ]
        | O1 | O2 | O3 -> [ late ]
      in
      assert_equal
        ~msg:("exact ctx origins at "
             ^ Cabol_common.Optimization_level.to_string level)
        expected (named_locs "ctx" mappings))
    [ Cabol_common.Optimization_level.O0; O1; O2; O3 ]

let test_explicit_name_policy_stays_authoritative _ =
  let explicit = loc 11 5 and derived = loc 22 7 in
  let ctx = U.Name ("ctx", 1) in
  let _, mappings =
    render ~loc_map:[ ("ctx", explicit) ] ~use_locs:[ ("ctx", explicit) ]
      (U.TLocated (derived, U.Var ctx))
  in
  assert_equal [ explicit ] (named_locs "ctx" mappings)

let suite =
  "uplc provenance"
  >::: [
         "codegen retains CPS origin" >:: test_codegen_retains_cps_location;
         "text and evaluation are transparent"
         >:: test_text_and_evaluation_ignore_provenance;
         "exact occurrences survive reorder and DCE O0..O3"
         >:: test_exact_occurrences_survive_reorder_and_dce;
         "explicit name policy remains authoritative"
         >:: test_explicit_name_policy_stays_authoritative;
       ]

let () = run_test_tt_main suite
