(** Backend fixtures (BE-006, BE-010, BE-011).

    - [Mock]: deterministic fake success / BE-E010 for caller tests.
    - Real [Compile.compile_from_cps]: C00 hand CPS, BE-E010, determinism,
      outcome invariant (artifacts=None iff Error). *)

open OUnit2
open Cabol_cps
open Cabol_backend

(* -------------------------------------------------------------------------- *)
(* CPS / input builders                                                       *)
(* -------------------------------------------------------------------------- *)

(** C00 always-accept: halt with unit (no field access). Via [Cps_builder]. *)
let c00_accept_program : Cps_ast.program = Cps_builder.c00_accept ()

(** C00 always-reject: explicit error term. Via [Cps_builder]. *)
let c00_reject_program : Cps_ast.program = Cps_builder.c00_reject ()

(** Program containing [TSelect] — must hard-fail under [No_fields] (BE-E010).

    Body uses raw [Cps_ast.TSelect]: [Cps_builder] has no select constructor
    under the No_fields contract (BE-E010 is defence-in-depth for this case). *)
let tselect_program : Cps_ast.program =
  Cps_builder.program ~name:"BE-E010-probe" ~params:[ "record" ]
    ~body:
      (Cps_ast.THalt (Cps_ast.TSelect (Cps_ast.TVar "record", "SOME-FIELD")))
    ()

let make_input ?(field_strategy = Backend_input.No_fields)
    ?(language_id = "cabol") ?(language_version = "0.0.0")
    ?(purpose = None) (program : Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy;
    language_id;
    language_version;
    purpose;
    source_map_locs = None;
  }

let default_config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    deterministic_seed = "test-seed";
    compiler_version = "test";
    emit_source_map = false;
  }

(* -------------------------------------------------------------------------- *)
(* Invariant helper (BE-006)                                                  *)
(* -------------------------------------------------------------------------- *)

(** [artifacts = None] iff diagnostics contain ≥1 Error-severity entry. *)
let assert_outcome_invariant ?(label = "outcome")
    (outcome : Compile.compile_outcome) : unit =
  let has_err = Diagnostic.has_error outcome.diagnostics in
  let arts_none = outcome.artifacts = None in
  if arts_none <> has_err then
    assert_failure
      (Printf.sprintf
         "%s: invariant violated — artifacts=%s has_error=%b (expected \
          artifacts=None iff Error present); diags=[%s]"
         label
         (match outcome.artifacts with None -> "None" | Some _ -> "Some")
         has_err
         (String.concat "; "
            (List.map Diagnostic.to_string outcome.diagnostics)))

let diagnostic_codes (diags : Diagnostic.t list) : string list =
  List.map (fun (d : Diagnostic.t) -> d.code) diags

let assert_has_code ~msg codes expected =
  if not (List.mem expected codes) then
    assert_failure
      (Printf.sprintf "%s: expected code %s in [%s]" msg expected
         (String.concat ", " codes))

(* -------------------------------------------------------------------------- *)
(* Mock tests (always green)                                                  *)
(* -------------------------------------------------------------------------- *)

let test_mock_c00_accept_success _ =
  let config = default_config () in
  let input = make_input c00_accept_program in
  let out = Mock.compile_from_cps config input in
  assert_outcome_invariant ~label:"mock C00 accept" out;
  (match out.artifacts with
  | None -> assert_failure "mock C00 accept: expected Some artifacts"
  | Some arts ->
      assert_bool "mock uplc_text non-empty" (String.length arts.uplc_text > 0);
      assert_bool "mock fingerprint non-empty"
        (String.length arts.build_fingerprint > 0));
  assert_bool "mock success may only have non-Error diags"
    (not (Diagnostic.has_error out.diagnostics))

let test_mock_c00_reject_still_succeeds_as_fake _ =
  (* Mock does not evaluate; reject program still yields synthetic success
     unless BE-E010 applies. Real compile may differ once B lands. *)
  let config = default_config () in
  let input = make_input c00_reject_program in
  let out = Mock.compile_from_cps config input in
  assert_outcome_invariant ~label:"mock C00 reject" out;
  assert_bool "mock reject program still synthetic success"
    (out.artifacts <> None)

let test_mock_be_e010 _ =
  let config = default_config () in
  let input = make_input ~field_strategy:No_fields tselect_program in
  let out = Mock.compile_from_cps config input in
  assert_outcome_invariant ~label:"mock BE-E010" out;
  assert_equal ~msg:"artifacts must be None on BE-E010" None out.artifacts;
  assert_has_code ~msg:"mock BE-E010" (diagnostic_codes out.diagnostics)
    "BE-E010";
  assert_bool "must have Error severity" (Diagnostic.has_error out.diagnostics)

let test_mock_determinism _ =
  let config = default_config () in
  let input = make_input c00_accept_program in
  let a = Mock.compile_from_cps config input in
  let b = Mock.compile_from_cps config input in
  assert_outcome_invariant ~label:"mock det A" a;
  assert_outcome_invariant ~label:"mock det B" b;
  assert_equal ~msg:"diagnostic codes sequence"
    (diagnostic_codes a.diagnostics)
    (diagnostic_codes b.diagnostics);
  match (a.artifacts, b.artifacts) with
  | Some aa, Some bb ->
      assert_equal ~printer:(fun s -> s) ~msg:"uplc_text identical" aa.uplc_text
        bb.uplc_text;
      assert_equal ~printer:(fun s -> s) ~msg:"fingerprint identical"
        aa.build_fingerprint bb.build_fingerprint;
      assert_equal ~msg:"source_map_v3 identical" aa.source_map_v3
        bb.source_map_v3
  | _ -> assert_failure "mock determinism: both calls must succeed"

let test_mock_interleaved_determinism _ =
  (* Two distinct programs interleaved — each stream stays deterministic. *)
  let config = default_config () in
  let i1 = make_input c00_accept_program in
  let i2 = make_input { c00_accept_program with name = "C00-ACCEPT-B" } in
  let a1 = Mock.compile_from_cps config i1 in
  let b1 = Mock.compile_from_cps config i2 in
  let a2 = Mock.compile_from_cps config i1 in
  let b2 = Mock.compile_from_cps config i2 in
  (match (a1.artifacts, a2.artifacts) with
  | Some x, Some y ->
      assert_equal ~printer:(fun s -> s) x.uplc_text y.uplc_text
  | _ -> assert_failure "interleaved A");
  match (b1.artifacts, b2.artifacts) with
  | Some x, Some y ->
      assert_equal ~printer:(fun s -> s) x.uplc_text y.uplc_text
  | _ -> assert_failure "interleaved B"

(* -------------------------------------------------------------------------- *)
(* Real Compile tests (red until Phase B)                                     *)
(* -------------------------------------------------------------------------- *)

let test_compile_invariant_on_current_outcome _ =
  (* Even the Phase A stub must obey the outcome invariant. *)
  let config = default_config () in
  let input = make_input c00_accept_program in
  let out = Compile.compile_from_cps config input in
  assert_outcome_invariant ~label:"real compile (stub or B)" out

let test_compile_be_e010 _ =
  let config = default_config () in
  let input = make_input ~field_strategy:No_fields tselect_program in
  let out = Compile.compile_from_cps config input in
  assert_outcome_invariant ~label:"real BE-E010" out;
  assert_equal ~msg:"artifacts=None on BE-E010" None out.artifacts;
  assert_has_code ~msg:"real Compile must emit BE-E010 once Phase B lands"
    (diagnostic_codes out.diagnostics) "BE-E010"

let test_compile_c00_accept _ =
  let config = default_config () in
  let input = make_input c00_accept_program in
  let out = Compile.compile_from_cps config input in
  assert_outcome_invariant ~label:"real C00 accept" out;
  (match out.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf
           "C00 accept: expected Some artifacts once Phase B lands; diags=[%s]"
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some arts ->
      assert_bool "C00 uplc_text non-empty" (String.length arts.uplc_text > 0));
  assert_bool "C00 accept must not carry Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_compile_determinism _ =
  let config = default_config () in
  let input = make_input c00_accept_program in
  let a = Compile.compile_from_cps config input in
  let b = Compile.compile_from_cps config input in
  assert_outcome_invariant ~label:"real det A" a;
  assert_outcome_invariant ~label:"real det B" b;
  assert_equal ~msg:"diagnostic codes sequence identical"
    (diagnostic_codes a.diagnostics)
    (diagnostic_codes b.diagnostics);
  match (a.artifacts, b.artifacts) with
  | Some aa, Some bb ->
      assert_equal ~printer:(fun s -> s) ~msg:"uplc_text identical" aa.uplc_text
        bb.uplc_text;
      assert_equal ~msg:"source_map_v3 identical" aa.source_map_v3
        bb.source_map_v3;
      assert_equal ~printer:(fun s -> s) ~msg:"fingerprint identical"
        aa.build_fingerprint bb.build_fingerprint
  | None, None ->
      assert_failure
        (Printf.sprintf
           "determinism: expected success artifacts for C00; diags=[%s]"
           (String.concat "; "
              (List.map Diagnostic.to_string a.diagnostics)))
  | _ -> assert_failure "determinism: asymmetric artifacts across identical calls"

(* -------------------------------------------------------------------------- *)
(* Suite                                                                      *)
(* -------------------------------------------------------------------------- *)

let suite =
  "backend"
  >::: [
         "mock: C00 accept success" >:: test_mock_c00_accept_success;
         "mock: C00 reject synthetic success"
         >:: test_mock_c00_reject_still_succeeds_as_fake;
         "mock: BE-E010 TSelect under No_fields" >:: test_mock_be_e010;
         "mock: determinism same input×2" >:: test_mock_determinism;
         "mock: interleaved determinism" >:: test_mock_interleaved_determinism;
         "compile: outcome invariant holds"
         >:: test_compile_invariant_on_current_outcome;
         "compile: BE-E010 TSelect under No_fields" >:: test_compile_be_e010;
         "compile: C00 accept hand CPS" >:: test_compile_c00_accept;
         "compile: determinism same input×2" >:: test_compile_determinism;
       ]

let () = run_test_tt_main suite
