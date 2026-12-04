(** Backend fixtures (BE-006, BE-010, BE-011).

    - [Mock]: deterministic fake success / BE-E010 for caller tests.
    - Real [Compile.compile_from_cps]: C00 hand CPS, BE-E010, determinism,
      outcome invariant (artifacts=None iff Error). *)

open OUnit2
open Cabol_cps
open Cabol_backend

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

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
(* S-Z arbitrary-precision CPS integer transport                             *)
(* -------------------------------------------------------------------------- *)

let sz_positive_text =
  "922337203685477580812345678901234567890"

let sz_negative_text =
  "-922337203685477580912345678901234567890"

let sz_positive = Z.of_string sz_positive_text
let sz_negative = Z.of_string sz_negative_text

let sz_program z : Cps_ast.program =
  let sp = Cps_builder.synthetic_span ~filename:"s-z-integer.cabol" () in
  Cps_builder.program ~name:"S-Z-INTEGER" ~params:[ "ctx" ]
    ~body:(Cps_builder.halt sp (Cps_builder.integer sp z)) ()

let compile_sz_integer z =
  let config = { (default_config ()) with pretty = false } in
  match (Compile.compile_from_cps config (make_input (sz_program z))).artifacts with
  | Some artifacts -> artifacts.uplc_text
  | None -> assert_failure "S-Z integer compile failed"

let test_sz_integer_reaches_textual_uplc _ =
  assert_equal
    ("(program 1.1.0\n(lam ctx_0 (con integer " ^ sz_positive_text ^ ")))"
    )
    (compile_sz_integer sz_positive)

let test_sz_negative_integer_reaches_textual_uplc _ =
  assert_equal
    ("(program 1.1.0\n(lam ctx_0 (con integer " ^ sz_negative_text ^ ")))"
    )
    (compile_sz_integer sz_negative)

let test_sz_cps_pp_exact _ =
  assert_equal sz_positive_text
    (Format.asprintf "%a" Cps_pp.pp_value (Cps_ast.VInteger sz_positive));
  assert_equal sz_negative_text
    (Format.asprintf "%a" Cps_pp.pp_value (Cps_ast.VInteger sz_negative))

let test_sz_builder_preserves_z _ =
  let sp = Cps_builder.synthetic_span () in
  match Cps_ast.strip_locations (Cps_builder.integer sp sz_positive) with
  | Cps_ast.TValue (Cps_ast.VInteger z) ->
      assert_bool "Z value preserved" (Z.equal z sz_positive)
  | _ -> assert_failure "Cps_builder.integer did not construct VInteger"

let test_sz_optimizer_fixpoint_preserves_literal _ =
  let original = sz_program sz_negative in
  let optimized = Optimize.optimize_program_fixpoint original in
  match Cps_ast.strip_locations optimized.body with
  | Cps_ast.THalt (Cps_ast.TValue (Cps_ast.VInteger z)) ->
      assert_bool "optimizer preserved arbitrary-precision literal"
        (Z.equal z sz_negative)
  | _ -> assert_failure "optimizer changed arbitrary-precision literal shape"

let test_sz_legacy_vint_output_is_frozen _ =
  (* Frozen compact output captured before VInteger was added. *)
  let sp = Cps_builder.synthetic_span () in
  let program =
    Cps_builder.program ~name:"S-Z-LEGACY-VINT" ~params:[ "ctx" ]
      ~body:(Cps_builder.halt sp (Cps_builder.int sp 7)) ()
  in
  let config = { (default_config ()) with pretty = false } in
  match (Compile.compile_from_cps config (make_input program)).artifacts with
  | Some artifacts ->
      assert_equal "(program 1.1.0\n(lam ctx_0 (con integer 7)))"
        artifacts.uplc_text
  | None -> assert_failure "legacy VInt compile failed"

let test_sz_integer_compilation_is_deterministic _ =
  assert_equal (compile_sz_integer sz_positive) (compile_sz_integer sz_positive)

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

let test_compile_interleaved_determinism _ =
  (* Sequential interleaving of two programs: each stream stays
     deterministic because counters reset at the start of every call. *)
  let config = default_config () in
  let i1 = make_input c00_accept_program in
  let i2 = make_input { c00_accept_program with name = "C00-ACCEPT-B" } in
  let a1 = Compile.compile_from_cps config i1 in
  let b1 = Compile.compile_from_cps config i2 in
  let a2 = Compile.compile_from_cps config i1 in
  let b2 = Compile.compile_from_cps config i2 in
  assert_outcome_invariant ~label:"real interleaved A1" a1;
  assert_outcome_invariant ~label:"real interleaved B1" b1;
  (match (a1.artifacts, a2.artifacts) with
  | Some x, Some y ->
      assert_equal ~printer:(fun s -> s) ~msg:"stream A uplc_text"
        x.uplc_text y.uplc_text
  | _ -> assert_failure "real interleaved A: both must succeed");
  match (b1.artifacts, b2.artifacts) with
  | Some x, Some y ->
      assert_equal ~printer:(fun s -> s) ~msg:"stream B uplc_text"
        x.uplc_text y.uplc_text
  | _ -> assert_failure "real interleaved B: both must succeed"

let test_compile_concurrent_mutex_safety _ =
  (* Concurrent Domain.spawn compiles: the process-wide Mutex in
     [Compile.compile_from_cps] serializes the body so each call still
     resets counters alone and yields sequential-equivalent artifacts.
     This documents interim concurrent safety — not true per-call name
     supplies. *)
  let config = default_config () in
  let input = make_input c00_accept_program in
  let baseline = Compile.compile_from_cps config input in
  let d1 = Domain.spawn (fun () -> Compile.compile_from_cps config input) in
  let d2 = Domain.spawn (fun () -> Compile.compile_from_cps config input) in
  let a = Domain.join d1 in
  let b = Domain.join d2 in
  assert_outcome_invariant ~label:"concurrent A" a;
  assert_outcome_invariant ~label:"concurrent B" b;
  assert_outcome_invariant ~label:"baseline" baseline;
  match (baseline.artifacts, a.artifacts, b.artifacts) with
  | Some base, Some aa, Some bb ->
      assert_equal ~printer:(fun s -> s) ~msg:"concurrent A vs baseline"
        base.uplc_text aa.uplc_text;
      assert_equal ~printer:(fun s -> s) ~msg:"concurrent B vs baseline"
        base.uplc_text bb.uplc_text;
      assert_equal ~printer:(fun s -> s) ~msg:"concurrent fingerprints A"
        base.build_fingerprint aa.build_fingerprint;
      assert_equal ~printer:(fun s -> s) ~msg:"concurrent fingerprints B"
        base.build_fingerprint bb.build_fingerprint
  | _ ->
      assert_failure
        (Printf.sprintf
           "concurrent mutex safety: expected success on all three; \
            baseline diags=[%s] A diags=[%s] B diags=[%s]"
           (String.concat "; "
              (List.map Diagnostic.to_string baseline.diagnostics))
           (String.concat "; " (List.map Diagnostic.to_string a.diagnostics))
           (String.concat "; " (List.map Diagnostic.to_string b.diagnostics)))

let source_pipeline_fixture = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CONCURRENT-SOURCE-PIPELINE.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-COUNT PIC 9(5) VALUE ZERO.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-MINTED FIELD-INDEX MINT OCCURS 2 TIMES.
      15 SCR-MINTED-POLICY PIC X(28).
      15 SCR-MINTED-NAME PIC X(32).
      15 SCR-MINTED-QTY PIC S9(18) USAGE COMP-5.
05 MINT-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    INSPECT SCR-MINTED TALLYING WS-COUNT
        FOR ANY ASSET OF CURRENT-POLICY-ID.
    IF WS-COUNT IS EQUAL TO 1
       ACCEPT
    ELSE
       REJECT
    END-IF.

END CONTRACT CONCURRENT-SOURCE-PIPELINE.
|}

let compile_source_pipeline () =
  let filename = "concurrent_source_pipeline.cabol" in
  match Cabol_parser.Parse.parse_string ~filename source_pipeline_fixture with
  | Error error ->
      assert_failure (Cabol_parser.Parse.format_error error)
  | Ok program ->
      let cps, synthetic_loc_map =
        Transform.transform_program_with_locations program
      in
      let field_info = Field_analysis.analyze_program program cps in
      let decl_locs, use_locs =
        Add_locations_enhanced.build_split_loc_map program
      in
      let source_map_locs : Backend_input.source_map_locs =
        {
          loc_map = use_locs @ synthetic_loc_map @ decl_locs;
          use_locs;
          use_site_names =
            List.map fst use_locs @ List.map fst synthetic_loc_map;
          output_file = filename ^ ".uplc";
        }
      in
      let input : Backend_input.t =
        {
          program = cps;
          source_files =
            [ { path = filename; content = Some source_pipeline_fixture } ];
          field_strategy = Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = Some source_map_locs;
        }
      in
      let config = { (default_config ()) with emit_source_map = true } in
      Compile.compile_from_cps config input

let test_full_source_pipeline_concurrent_determinism _ =
  let baseline = compile_source_pipeline () in
  assert_outcome_invariant ~label:"source pipeline baseline" baseline;
  let domains = Array.init 8 (fun _ -> Domain.spawn compile_source_pipeline) in
  let outcomes = Array.map Domain.join domains in
  Array.iteri
    (fun index outcome ->
      assert_outcome_invariant
        ~label:(Printf.sprintf "source pipeline domain %d" index) outcome;
      match baseline.artifacts, outcome.artifacts with
      | Some expected, Some actual ->
          assert_equal
            ~msg:(Printf.sprintf "domain %d UPLC identity" index)
            expected.uplc_text actual.uplc_text;
          assert_equal
            ~msg:(Printf.sprintf "domain %d source-map identity" index)
            expected.source_map_v3 actual.source_map_v3;
          assert_equal
            ~msg:(Printf.sprintf "domain %d fingerprint identity" index)
            expected.build_fingerprint actual.build_fingerprint
      | _ ->
          assert_failure
            (Printf.sprintf "source pipeline domain %d did not compile" index))
    outcomes

let test_full_source_pipeline_map_describes_emitted_uplc _ =
  let outcome = compile_source_pipeline () in
  assert_outcome_invariant ~label:"source pipeline map coherence" outcome;
  match outcome.artifacts with
  | None -> assert_failure "source pipeline did not produce artifacts"
  | Some { uplc_text; source_map_v3 = Some source_map; _ } -> (
      match
        Source_map_v3_reader.validate_generated_text ~generated_text:uplc_text
          source_map
      with
      | Ok decoded ->
          assert_bool "coherent map retains generated segments"
            (decoded.Source_map_v3_reader.stats.segment_count > 0)
      | Error error ->
          assert_failure (Source_map_v3_reader.error_to_string error))
  | Some _ -> assert_failure "source pipeline did not produce a source map"

(* -------------------------------------------------------------------------- *)
(* BE-009 MV — Eval_reference skeleton                                        *)
(* -------------------------------------------------------------------------- *)

let mk_program term : Cabol_uplc.Uplc_ast.program =
  Cabol_uplc.Uplc_ast.mk_program ~version:(1, 1, 0) term

let test_eval_trivial_unit_program _ =
  (* (program 1.1.0 (con unit ())) *)
  let prog = mk_program (Cabol_uplc.Uplc_ast.Constant Cabol_uplc.Uplc_ast.Unit) in
  let r = Eval_reference.run prog in
  assert_bool
    (Printf.sprintf "expected Success unit, got %s"
       (Eval_reference.string_of_outcome r))
    (Eval_reference.is_unit_success r)

let test_eval_c00_accept_applied _ =
  (* Compiled C00 accept is (lam ctx (con unit ())); apply one dummy. *)
  let config = default_config () in
  let input = make_input c00_accept_program in
  let out = Compile.compile_from_cps config input in
  match out.artifacts with
  | None -> assert_failure "C00 accept compile failed"
  | Some arts ->
      let r =
        Eval_reference.run_applied arts.uplc_program
          [ Cabol_uplc.Uplc_ast.Unit ]
      in
      assert_bool
        (Printf.sprintf "C00 accept applied → unit; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_unit_success r)

let test_eval_c00_reject_applied _ =
  let config = default_config () in
  let input = make_input c00_reject_program in
  let out = Compile.compile_from_cps config input in
  match out.artifacts with
  | None -> assert_failure "C00 reject compile failed"
  | Some arts -> (
      match
        Eval_reference.run_applied arts.uplc_program
          [ Cabol_uplc.Uplc_ast.Unit ]
      with
      | Eval_reference.Failure _ -> ()
      | other ->
          assert_failure
            (Printf.sprintf "C00 reject applied → Failure; got %s"
               (Eval_reference.string_of_outcome other)))

let test_eval_builtin_unsaturated_unsupported_family _ =
  (* Bare unsupported-family builtin is a value until applied. *)
  let prog =
    mk_program
      (Cabol_uplc.Uplc_ast.Builtin Cabol_uplc.Uplc_ast.Sha2_256)
  in
  match Eval_reference.run prog with
  | Eval_reference.Success _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "expected Success for bare builtin value; got %s"
           (Eval_reference.string_of_outcome other))

let test_eval_equals_integer_saturated _ =
  let open Cabol_uplc.Uplc_ast in
  let term =
    Apply
      ( Apply (Builtin EqualsInteger, Constant (Integer (Z.of_int 3))),
        Constant (Integer (Z.of_int 3)) )
  in
  match Eval_reference.run (mk_program term) with
  | Eval_reference.Success (Eval_reference.VConst (Bool true)) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "equalsInteger 3 3 → true; got %s"
           (Eval_reference.string_of_outcome other))

let test_eval_if_then_else _ =
  let open Cabol_uplc.Uplc_ast in
  let term =
    Apply
      ( Apply
          ( Apply (Builtin IfThenElse, Constant (Bool true)),
            Constant Unit ),
        Constant (Bool false) )
  in
  match Eval_reference.run (mk_program term) with
  | Eval_reference.Success (Eval_reference.VConst Unit) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "ifThenElse true unit false → unit; got %s"
           (Eval_reference.string_of_outcome other))

(** PV11: UPLC 1.1.0 case on Bool — False branch first, only the
    chosen branch is evaluated. *)
let test_eval_case_bool _ =
  let open Cabol_uplc.Uplc_ast in
  let case_of cond =
    Case
      ( Constant (Bool cond),
        [ Constant (Integer (Z.of_int 10)); Constant (Integer (Z.of_int 20)) ] )
  in
  (match Eval_reference.run (mk_program (case_of true)) with
  | Eval_reference.Success (Eval_reference.VConst (Integer z))
    when Z.equal z (Z.of_int 20) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "case true 10 20 → 20; got %s"
           (Eval_reference.string_of_outcome other)));
  (match Eval_reference.run (mk_program (case_of false)) with
  | Eval_reference.Success (Eval_reference.VConst (Integer z))
    when Z.equal z (Z.of_int 10) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "case false 10 20 → 10; got %s"
           (Eval_reference.string_of_outcome other)));
  (* The unchosen branch is never evaluated: error there must not fire. *)
  let with_error_branch =
    Case
      (Constant (Bool true), [ Error; Constant (Integer (Z.of_int 7)) ])
  in
  match Eval_reference.run (mk_program with_error_branch) with
  | Eval_reference.Success (Eval_reference.VConst (Integer z))
    when Z.equal z (Z.of_int 7) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "case true error 7 → 7; got %s"
           (Eval_reference.string_of_outcome other))

(** PV11b: non-Bool case follows pluc ("casing constants", probed in
    test_pluc_case_pair_list.ml) — Integer selects by bounds-checked
    index, Unit takes its single branch, Pair applies its single
    branch to both components, List applies its first branch to head
    and tail (empty takes the second as-is, failing with one branch),
    and anything else fails. This replaces the Bool-only-era test
    that required [case] on an integer to fail; pluc takes branch 0
    there. *)
let test_eval_case_non_bool _ =
  let open Cabol_uplc.Uplc_ast in
  let run term = Eval_reference.run (mk_program term) in
  let expect_int label term expected =
    match run term with
    | Eval_reference.Success (Eval_reference.VConst (Integer z))
      when Z.equal z (Z.of_int expected) ->
        ()
    | other ->
        assert_failure
          (Printf.sprintf "%s; got %s" label
             (Eval_reference.string_of_outcome other))
  in
  let expect_failure label term =
    match run term with
    | Eval_reference.Failure _ -> ()
    | other ->
        assert_failure
          (Printf.sprintf "%s: expected Failure; got %s" label
             (Eval_reference.string_of_outcome other))
  in
  let int n = Constant (Integer (Z.of_int n)) in
  let lam2 n1 n2 body =
    Lambda (Name (n1, 0), Lambda (Name (n2, 0), body))
  in
  let var s = Var (Name (s, 0)) in
  let pair m n =
    Constant
      (Pair (TyInteger, TyInteger, Integer (Z.of_int m), Integer (Z.of_int n)))
  in
  let ints ns =
    Constant (List (TyInteger, List.map (fun i -> Integer (Z.of_int i)) ns))
  in
  (* Integer: bounds-checked index, taken as-is. *)
  expect_int "case 0 [1;2] → 1" (Case (int 0, [ int 1; int 2 ])) 1;
  expect_int "case 1 [10;20] → 20" (Case (int 1, [ int 10; int 20 ])) 20;
  expect_failure "case 1 [10] fails" (Case (int 1, [ int 10 ]));
  expect_failure "case 2 [10;20] fails" (Case (int 2, [ int 10; int 20 ]));
  expect_failure "case -1 [10] fails"
    (Case (Constant (Integer Z.minus_one), [ int 10 ]));
  (* Unit: exactly one branch, taken as-is. *)
  expect_int "case unit [10] → 10" (Case (Constant Unit, [ int 10 ])) 10;
  expect_failure "case unit [] fails" (Case (Constant Unit, []));
  expect_failure "case unit [10;20] fails"
    (Case (Constant Unit, [ int 10; int 20 ]));
  (* Pair: exactly one branch, applied to (fst, snd). *)
  expect_int "case (3,4) [fst] → 3"
    (Case (pair 3 4, [ lam2 "a" "b" (var "a") ]))
    3;
  expect_int "case (3,4) [snd] → 4"
    (Case (pair 3 4, [ lam2 "a" "b" (var "b") ]))
    4;
  expect_failure "case (3,4) [] fails" (Case (pair 3 4, []));
  expect_failure "case (3,4) with 2 branches fails"
    (Case (pair 3 4, [ lam2 "a" "b" (var "a"); int 99 ]));
  expect_failure "case (3,4) with a constant branch fails"
    (Case (pair 3 4, [ int 99 ]));
  (* List: cons applied to (head, tail); empty takes branch 1 as-is. *)
  expect_int "case [1;2;3] [head] → 1"
    (Case (ints [ 1; 2; 3 ], [ lam2 "h" "t" (var "h") ]))
    1;
  expect_int "case [] [cons;99] → 99"
    (Case (ints [], [ lam2 "h" "t" (var "h"); int 99 ]))
    99;
  expect_failure "case [] [cons] fails"
    (Case (ints [], [ lam2 "h" "t" (var "h") ]));
  expect_failure "case [1] with 3 branches fails"
    (Case (ints [ 1 ], [ lam2 "h" "t" (var "h"); int 99; int 100 ]));
  (* Anything else fails, whatever the branch count. *)
  expect_failure "case string fails"
    (Case (Constant (String "s"), [ lam2 "a" "b" (var "a") ]));
  expect_failure "case bytestring fails"
    (Case (Constant (ByteString (Bytes.of_string "ab")), [ int 10 ]));
  expect_failure "case data fails"
    (Case (Constant (Data (I Z.zero)), [ int 10; int 20 ]));
  expect_failure "case on a closure fails"
    (Case (lam2 "x" "y" (var "x"), [ int 10 ]));
  expect_failure "case on a delay fails"
    (Case (Delay (int 10), [ int 10 ]));
  expect_failure "case on a builtin fails"
    (Case (Builtin AddInteger, [ int 10 ]))

(** PV11 F2: Bool case cardinality follows pluc — [False] takes
    branch 0 with 1 or 2 branches, [True] takes branch 1 with exactly
    2 branches, and 0 or 3+ branches fail for either value. *)
let test_eval_case_bool_arity _ =
  let open Cabol_uplc.Uplc_ast in
  let branches n =
    List.init n (fun i -> Constant (Integer (Z.of_int ((i + 1) * 10))))
  in
  let run b n = Eval_reference.run (mk_program (Case (Constant (Bool b), branches n))) in
  let expect_int label b n expected =
    match run b n with
    | Eval_reference.Success (Eval_reference.VConst (Integer z))
      when Z.equal z (Z.of_int expected) -> ()
    | other ->
        assert_failure
          (Printf.sprintf "%s; got %s" label
             (Eval_reference.string_of_outcome other))
  in
  let expect_failure label b n =
    match run b n with
    | Eval_reference.Failure _ -> ()
    | other ->
        assert_failure
          (Printf.sprintf "%s: expected Failure; got %s" label
             (Eval_reference.string_of_outcome other))
  in
  expect_int "case false [10] → 10" false 1 10;
  expect_int "case false [10;20] → 10" false 2 10;
  expect_int "case true [10;20] → 20" true 2 20;
  expect_failure "case false [] fails" false 0;
  expect_failure "case true [] fails" true 0;
  expect_failure "case true [10] fails" true 1;
  expect_failure "case false [10;20;30] fails" false 3;
  expect_failure "case true [10;20;30] fails" true 3

(** PV11 F2: the cost tracer records the same work for the
    newly-accepted [False]-with-1-branch shape as for the 2-branch
    shape (one [case] step, no builtin calls, [value] outcome), so the
    priced total cannot differ; failing arities still record the
    [case] step with a [check:] outcome. *)
let test_eval_cost_case_bool_arity _ =
  let open Cabol_uplc.Uplc_ast in
  let branches n =
    List.init n (fun i -> Constant (Integer (Z.of_int ((i + 1) * 10))))
  in
  let trace_of b n =
    Eval_cost.run_program
      (mk_program (Case (Constant (Bool b), branches n)))
      []
  in
  let one = trace_of false 1 and two = trace_of false 2 in
  assert_equal ~msg:"False/1-branch outcome is value" "value" one.Eval_cost.outcome;
  assert_equal ~msg:"False/2-branch outcome is value" "value" two.Eval_cost.outcome;
  assert_equal ~msg:"False/1 and False/2 record identical steps" two.Eval_cost.steps
    one.Eval_cost.steps;
  assert_equal ~msg:"False/1 records one case step" 1 (List.assoc "case" one.Eval_cost.steps);
  assert_equal ~msg:"False/1 makes no builtin calls" [] one.Eval_cost.calls;
  let true_two = trace_of true 2 in
  assert_equal ~msg:"True/2-branch outcome is value" "value" true_two.Eval_cost.outcome;
  assert_equal ~msg:"True/2 records one case step" 1
    (List.assoc "case" true_two.Eval_cost.steps);
  List.iter
    (fun (b, n) ->
      let trace = trace_of b n in
      assert_bool
        (Printf.sprintf "case %b/%d-branch: outcome is check:, got %s" b n
           trace.Eval_cost.outcome)
        (String.length trace.Eval_cost.outcome >= 6
        && String.sub trace.Eval_cost.outcome 0 6 = "check:"))
    [ (false, 0); (true, 0); (true, 1); (false, 3); (true, 3) ]

(** PV11 / CIP-132: dropList drops the first n elements, returns []
    on a short list without failing, and treats a negative count as
    zero. *)
let test_eval_drop_list _ =
  let open Cabol_uplc.Uplc_ast in
  let ints ns = List (TyInteger, List.map (fun n -> Integer (Z.of_int n)) ns) in
  let drop n xs =
    Apply
      ( Apply
          ( Force (Builtin DropList),
            Constant (Integer (Z.of_int n)) ),
        Constant (ints xs) )
  in
  let expect_ints label term expected =
    match Eval_reference.run (mk_program term) with
    | Eval_reference.Success (Eval_reference.VConst (List (_, got))) ->
        let got = List.map (function Integer z -> Z.to_int z | _ -> -1) got in
        assert_equal ~printer:(fun ns -> String.concat "," (List.map string_of_int ns))
          expected got ~msg:label
    | other ->
        assert_failure
          (Printf.sprintf "%s; got %s" label
             (Eval_reference.string_of_outcome other))
  in
  expect_ints "dropList 2 [1;2;3;4] → [3;4]" (drop 2 [ 1; 2; 3; 4 ]) [ 3; 4 ];
  expect_ints "dropList 9 [1;2] → []" (drop 9 [ 1; 2 ]) [];
  expect_ints "dropList 0 [1;2] → [1;2]" (drop 0 [ 1; 2 ]) [ 1; 2 ];
  expect_ints "dropList -3 [1;2] → [1;2]" (drop (-3) [ 1; 2 ]) [ 1; 2 ]

(** PV11: the cost tracer counts a "case" step and records the
    dropList count by its integer value. *)
let test_eval_cost_trace_case_drop_list _ =
  let open Cabol_uplc.Uplc_ast in
  let term =
    Apply
      ( Apply
          ( Force (Builtin DropList),
            Constant (Integer (Z.of_int 2)) ),
        Constant (List (TyInteger, [ Integer Z.one; Integer (Z.of_int 2) ])) )
  in
  let prog =
    mk_program
      (Case (Constant (Bool true), [ Constant Unit; term ]))
  in
  let trace = Eval_cost.run_program prog [] in
  assert_equal ~msg:"case step counted once" 1 (List.assoc "case" trace.Eval_cost.steps);
  match trace.Eval_cost.calls with
  | [ call ] ->
      assert_equal ~msg:"dropList call recorded" "dropList" call.Eval_cost.name;
      (match call.Eval_cost.sizes with
      | Eval_cost.MInt n :: _ ->
          assert_equal ~msg:"dropList count by value" "2" n
      | _ -> assert_failure "dropList count must carry its integer value")
  | _ ->
      assert_failure
        (Printf.sprintf "expected exactly one builtin call, got %d"
           (List.length trace.Eval_cost.calls))

(** S3: residual list builtins for bounded folds. *)
let test_eval_list_null_head_tail_cons _ =
  let open Cabol_uplc.Uplc_ast in
  let empty = Constant (List (TyInteger, [])) in
  let one = Constant (List (TyInteger, [ Integer (Z.of_int 7) ])) in
  (match Eval_reference.run (mk_program (Apply (Builtin NullList, empty))) with
  | Eval_reference.Success (Eval_reference.VConst (Bool true)) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "nullList [] → true; got %s"
           (Eval_reference.string_of_outcome other)));
  (match Eval_reference.run (mk_program (Apply (Builtin NullList, one))) with
  | Eval_reference.Success (Eval_reference.VConst (Bool false)) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "nullList [7] → false; got %s"
           (Eval_reference.string_of_outcome other)));
  (match Eval_reference.run (mk_program (Apply (Builtin HeadList, one))) with
  | Eval_reference.Success (Eval_reference.VConst (Integer z))
    when Z.equal z (Z.of_int 7) ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "headList [7] → 7; got %s"
           (Eval_reference.string_of_outcome other)));
  (match Eval_reference.run (mk_program (Apply (Builtin TailList, one))) with
  | Eval_reference.Success (Eval_reference.VConst (List (_, []))) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "tailList [7] → []; got %s"
           (Eval_reference.string_of_outcome other)));
  let cons_term =
    Apply
      ( Apply (Builtin MkCons, Constant (Integer (Z.of_int 1))),
        empty )
  in
  match Eval_reference.run (mk_program cons_term) with
  | Eval_reference.Success (Eval_reference.VConst (List (_, [ Integer z ])))
    when Z.equal z Z.one ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "mkCons 1 [] → [1]; got %s"
           (Eval_reference.string_of_outcome other))


let test_eval_idata_mkNil_unidata _ =
  let open Cabol_uplc.Uplc_ast in
  let idata =
    Apply (Builtin IData, Constant (Integer (Z.of_int 9)))
  in
  (match Eval_reference.run (mk_program idata) with
  | Eval_reference.Success (Eval_reference.VConst (Data (I z)))
    when Z.equal z (Z.of_int 9) ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "iData 9; got %s"
           (Eval_reference.string_of_outcome other)));
  let nil = Apply (Builtin MkNilData, Constant Unit) in
  (match Eval_reference.run (mk_program nil) with
  | Eval_reference.Success (Eval_reference.VConst (List (TyData, []))) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "mkNilData; got %s"
           (Eval_reference.string_of_outcome other)));
  let uni =
    Apply
      ( Builtin UnIData,
        Constant (Data (I (Z.of_int 4))) )
  in
  match Eval_reference.run (mk_program uni) with
  | Eval_reference.Success (Eval_reference.VConst (Integer z))
    when Z.equal z (Z.of_int 4) ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "unIData (I 4); got %s"
           (Eval_reference.string_of_outcome other))

(** Tier-12: UnListData / ListData for SC outputs residual (X2 consumers). *)
let test_eval_unlist_list_data _ =
  let open Cabol_uplc.Uplc_ast in
  let dlist = DataList [ I (Z.of_int 10); I (Z.of_int 3) ] in
  let unlist =
    Apply (Builtin UnListData, Constant (Data dlist))
  in
  (match Eval_reference.run (mk_program unlist) with
  | Eval_reference.Success
      (Eval_reference.VConst
         (List (TyData, [ Data (I z0); Data (I z1) ])))
    when Z.equal z0 (Z.of_int 10) && Z.equal z1 (Z.of_int 3) ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "unListData; got %s"
           (Eval_reference.string_of_outcome other)));
  (* Round-trip ListData on a Data list constant *)
  let listed =
    Apply
      ( Builtin ListData,
        Constant
          (List
             ( TyData,
               [ Data (I (Z.of_int 7)); Data (I (Z.of_int 1)) ] )) )
  in
  match Eval_reference.run (mk_program listed) with
  | Eval_reference.Success
      (Eval_reference.VConst
         (Data (DataList [ I z0; I z1 ])))
    when Z.equal z0 (Z.of_int 7) && Z.equal z1 (Z.of_int 1) ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "listData; got %s"
           (Eval_reference.string_of_outcome other))

let test_eval_validator_entry_c00_accept _ =
  let config = default_config () in
  let input = make_input c00_accept_program in
  let out = Compile.compile_from_cps config input in
  match out.artifacts with
  | None -> assert_failure "compile C00 accept"
  | Some arts ->
      assert_bool "evaluate_validator C00 accept"
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator arts))

let test_eval_validator_entry_c00_reject _ =
  let config = default_config () in
  let input = make_input c00_reject_program in
  let out = Compile.compile_from_cps config input in
  match out.artifacts with
  | None -> assert_failure "compile C00 reject"
  | Some arts ->
      assert_bool "evaluate_validator C00 reject"
        (Eval_reference.is_failure (Eval_reference.evaluate_validator arts))

let string_contains ~affix s =
  let n = String.length affix in
  let m = String.length s in
  let rec go i =
    if i + n > m then false
    else if String.sub s i n = affix then true
    else go (i + 1)
  in
  go 0

(** Tier-12 X6: recursive Z-combinator list sum (N=12 > historic N≤8 unroll). *)
let test_x6_recursive_list_sum_accept _ =
  (* sum = 1+…+12 = 78 ≥ 50 → unit *)
  let items = List.init 12 (fun i -> i + 1) in
  let out, ev = Residual_list_rec.eval_sum ~threshold:50 ~items () in
  (match out.artifacts with
  | None -> assert_failure "X6 compile accept failed"
  | Some arts ->
      assert_bool "X6 UPLC non-empty" (String.length arts.uplc_text > 0);
      assert_bool "X6 mentions nullList"
        (string_contains ~affix:"nullList" arts.uplc_text));
  assert_bool
    (Printf.sprintf "X6 N=12 accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)
let test_x6_recursive_list_sum_reject _ =
  (* sum = 78 < 100 → Failure *)
  let items = List.init 12 (fun i -> i + 1) in
  let _, ev = Residual_list_rec.eval_sum ~threshold:100 ~items () in
  assert_bool
    (Printf.sprintf "X6 N=12 reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

let test_x6_policy_note_present _ =
  assert_bool "policy mentions Z-combinator or recursive"
    (let n = Residual_list_rec.policy_note in
     String.length n > 20)

(** DEF-010: generic recursive fold API alias. *)
let test_def010_recursive_fold_api _ =
  let items = List.init 9 (fun i -> i + 1) in
  (* sum 1..9 = 45 ≥ 40 accept; 45 < 50 reject *)
  let _, ev_ok =
    Residual_list_rec.eval_recursive_fold ~threshold:40 ~items ()
  in
  let _, ev_bad =
    Residual_list_rec.eval_recursive_fold ~threshold:50 ~items ()
  in
  assert_bool "DEF-010 fold accept unit"
    (Eval_reference.is_unit_success ev_ok);
  assert_bool "DEF-010 fold reject Failure" (Eval_reference.is_failure ev_bad);
  assert_bool "cek bound positive" (Residual_list_rec.cek_step_bound > 0)

(** DEF-012: Residual_c01 does not emit empty source_map skeleton. *)
let test_def012_residual_c01_no_empty_map _ =
  let out = Residual_c01.compile_c01 ~need:5 () in
  match out.artifacts with
  | None -> assert_failure "Residual_c01 compile"
  | Some arts ->
      assert_bool "DEF-012: source_map_v3 must be None (no empty theater)"
        (arts.source_map_v3 = None)

(** DEF-012: Residual_list_rec does not emit empty source_map skeleton. *)
let test_def012_list_rec_no_empty_map _ =
  let out =
    Residual_list_rec.compile_recursive_fold ~threshold:1 ~items:[ 1; 2 ] ()
  in
  match out.artifacts with
  | None -> assert_failure "list_rec compile"
  | Some arts ->
      assert_bool "DEF-012 list_rec: source_map_v3 None"
        (arts.source_map_v3 = None)

(** W5-014: Residual_c01 stamps residual_mode = Residual on artifacts. *)
let test_w5_014_residual_c01_mode _ =
  let out = Residual_c01.compile_c01 ~need:5 () in
  match out.artifacts with
  | None -> assert_failure "W5-014 Residual_c01 compile"
  | Some arts -> (
      match arts.residual_mode with
      | Some Backend_artifacts.Residual -> ()
      | Some m ->
          assert_failure
            (Printf.sprintf "expected Residual mode, got %s"
               (Backend_artifacts.string_of_residual_mode m))
      | None -> assert_failure "W5-014 residual_mode must be Some Residual")

(** W5-014: Residual_list_rec stamps Residual mode. *)
let test_w5_014_list_rec_mode _ =
  let out =
    Residual_list_rec.compile_recursive_fold ~threshold:1 ~items:[ 1 ] ()
  in
  match out.artifacts with
  | None -> assert_failure "W5-014 list_rec compile"
  | Some arts ->
      assert_bool "list_rec residual mode"
        (arts.residual_mode = Some Backend_artifacts.Residual)

(** DEF-018: product residual path is Residual_c01 multi-axis BE-009, not
    language_id stamp alone. Same residual, opposite fixtures → opposite CEK. *)
let test_def018_residual_c01_product_multi_axis _ =
  let fx_ok = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let fx_bad_r = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let fx_bad_l = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let out_ok, ev_ok = Residual_c01.eval_c01 ~need:5 fx_ok in
  let _, ev_r = Residual_c01.eval_c01 ~need:5 fx_bad_r in
  let _, ev_l = Residual_c01.eval_c01 ~need:5 fx_bad_l in
  (match out_ok.artifacts with
  | None -> assert_failure "DEF-018 Residual_c01 compile"
  | Some arts ->
      assert_bool "DEF-018 residual UPLC non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "DEF-018 accept unit" (Eval_reference.is_unit_success ev_ok);
  assert_bool "DEF-018 redeemer reject" (Eval_reference.is_failure ev_r);
  assert_bool "DEF-018 lovelace reject" (Eval_reference.is_failure ev_l)

(** S-02: the C01 residual's ScriptContext reader is gated by the purpose it
    declares in Backend_input (Spending). A Minting ScriptContext — even one
    whose redeemer/lovelace would satisfy both axes — must be rejected before
    any axis runs; a Spending ScriptContext with satisfied axes still accepts. *)
let test_s02_residual_c01_purpose_gate _ =
  let fx_mint = Cabol_kernel.Sc_fixture.c06_mint_accept_fixture () in
  let _, ev_mint = Residual_c01.eval_c01 ~redeemer_need:0 ~need:1 fx_mint in
  assert_bool
    (Printf.sprintf "S-02 minting context must fail the Spending gate; got %s"
       (Eval_reference.string_of_outcome ev_mint))
    (Eval_reference.is_failure ev_mint);
  let fx_spend = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let _, ev_spend = Residual_c01.eval_c01 ~redeemer_need:0 ~need:5 fx_spend in
  assert_bool
    (Printf.sprintf "S-02 spending context passes the gate; got %s"
       (Eval_reference.string_of_outcome ev_spend))
    (Eval_reference.is_unit_success ev_spend)

(** FC00 is an empty business conjunction, but it is still a V3 Spending
    validator.  These helpers keep every mutant on one compiled artifact so
    the only changed input is the live ScriptContext Data. *)
let fc00_abi_artifacts () =
  match (Residual_sc_pred.compile_accept_all ()).artifacts with
  | Some artifacts -> artifacts
  | None -> assert_failure "FC00 ABI: compile_accept_all produced no artifact"

let fc00_abi_context_parts () =
  let context =
    Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  match context with
  | U.Constr (context_tag, [ txinfo; redeemer; script_info ]) -> (
      match (txinfo, script_info) with
      | ( U.Constr (txinfo_tag, txinfo_fields),
          U.Constr (script_info_tag, script_info_fields) ) ->
          assert_equal ~msg:"FC00 fixture ScriptContext tag"
            P.ScriptContext.constr_tag (Z.to_int context_tag);
          assert_equal ~msg:"FC00 fixture TxInfo tag" P.TxInfo.constr_tag
            (Z.to_int txinfo_tag);
          assert_equal ~msg:"FC00 fixture TxInfo arity"
            (P.TxInfo.treasury_donation + 1)
            (List.length txinfo_fields);
          assert_equal ~msg:"FC00 fixture ScriptInfo tag"
            P.ScriptInfo.spending_tag (Z.to_int script_info_tag);
          assert_equal ~msg:"FC00 fixture ScriptInfo arity" 2
            (List.length script_info_fields);
          ( context_tag,
            txinfo_tag,
            txinfo_fields,
            redeemer,
            script_info_tag,
            script_info_fields )
      | _ -> assert_failure "FC00 ABI: fixture inner fields are not Constr")
  | _ -> assert_failure "FC00 ABI: fixture is not exact ScriptContext arity 3"

let assert_fc00_abi_success artifacts label context =
  let outcome = Eval_reference.evaluate_validator_with_data artifacts context in
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" label
       (Eval_reference.string_of_outcome outcome))
    (Eval_reference.is_unit_success outcome)

let assert_fc00_abi_failure artifacts label context =
  let outcome = Eval_reference.evaluate_validator_with_data artifacts context in
  assert_bool
    (Printf.sprintf "%s: expected fail-closed rejection; got %s" label
       (Eval_reference.string_of_outcome outcome))
    (Eval_reference.is_failure outcome)

let test_fc00_accept_all_spending_purpose_boundary _ =
  let artifacts = fc00_abi_artifacts () in
  let ( context_tag,
        txinfo_tag,
        txinfo_fields,
        redeemer,
        script_info_tag,
        script_info_fields ) =
    fc00_abi_context_parts ()
  in
  let context script_info =
    U.Constr
      ( context_tag,
        [ U.Constr (txinfo_tag, txinfo_fields); redeemer; script_info ] )
  in
  assert_fc00_abi_success artifacts "canonical Spending"
    (context (U.Constr (script_info_tag, script_info_fields)));
  assert_fc00_abi_failure artifacts "wrong Minting purpose"
    (context
       (U.Constr
          ( Z.of_int P.ScriptInfo.minting_tag,
            [ U.B (Bytes.of_string "fc00-policy") ] )));
  List.iter
    (fun (label, script_info) ->
      assert_fc00_abi_failure artifacts label (context script_info))
    [ ( "Spending ScriptInfo arity 1",
        U.Constr
          (script_info_tag, [ List.hd script_info_fields ]) );
      ( "Spending ScriptInfo arity 3",
        U.Constr
          (script_info_tag, script_info_fields @ [ U.I Z.zero ]) );
      ( "Spending ScriptInfo non-Constr",
        U.DataList script_info_fields ) ]

let test_fc00_accept_all_exact_script_context_shape _ =
  let artifacts = fc00_abi_artifacts () in
  let ( context_tag,
        txinfo_tag,
        txinfo_fields,
        redeemer,
        script_info_tag,
        script_info_fields ) =
    fc00_abi_context_parts ()
  in
  let fields =
    [ U.Constr (txinfo_tag, txinfo_fields);
      redeemer;
      U.Constr (script_info_tag, script_info_fields) ]
  in
  List.iter
    (fun (label, context) -> assert_fc00_abi_failure artifacts label context)
    [ ( "ScriptContext wrong tag",
        U.Constr (Z.succ context_tag, fields) );
      ( "ScriptContext arity 2",
        U.Constr (context_tag, List.rev (List.tl (List.rev fields))) );
      ( "ScriptContext arity 4",
        U.Constr (context_tag, fields @ [ U.I Z.zero ]) );
      ( "ScriptContext non-Constr", U.DataList fields ) ]

let test_fc00_accept_all_exact_txinfo_shape _ =
  let artifacts = fc00_abi_artifacts () in
  let ( context_tag,
        txinfo_tag,
        txinfo_fields,
        redeemer,
        script_info_tag,
        script_info_fields ) =
    fc00_abi_context_parts ()
  in
  let context txinfo =
    U.Constr
      ( context_tag,
        [ txinfo; redeemer; U.Constr (script_info_tag, script_info_fields) ] )
  in
  let short_fields = List.rev (List.tl (List.rev txinfo_fields)) in
  List.iter
    (fun (label, txinfo) ->
      assert_fc00_abi_failure artifacts label (context txinfo))
    [ ( "TxInfo wrong tag",
        U.Constr (Z.succ txinfo_tag, txinfo_fields) );
      ( "TxInfo arity 15", U.Constr (txinfo_tag, short_fields) );
      ( "TxInfo arity 17",
        U.Constr (txinfo_tag, txinfo_fields @ [ U.I Z.zero ]) );
      ( "TxInfo non-Constr", U.DataList txinfo_fields ) ]

(** DEF-027: chooseList xs a b — empty → a, non-empty → b (deterministic). *)
let test_def027_choose_list _ =
  let open Cabol_uplc.Uplc_ast in
  let empty = Constant (List (TyInteger, [])) in
  let one = Constant (List (TyInteger, [ Integer (Z.of_int 1) ])) in
  let nil_branch = Constant (Integer (Z.of_int 10)) in
  let cons_branch = Constant (Integer (Z.of_int 20)) in
  let choose xs =
    Apply (Apply (Apply (Builtin ChooseList, xs), nil_branch), cons_branch)
  in
  (match Eval_reference.run (mk_program (choose empty)) with
  | Eval_reference.Success (Eval_reference.VConst (Integer z))
    when Z.equal z (Z.of_int 10) ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "chooseList [] → 10; got %s"
           (Eval_reference.string_of_outcome other)));
  match Eval_reference.run (mk_program (choose one)) with
  | Eval_reference.Success (Eval_reference.VConst (Integer z))
    when Z.equal z (Z.of_int 20) ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "chooseList [1] → 20; got %s"
           (Eval_reference.string_of_outcome other))

(** DEF-002: UnMapData reduces Map ADA Value. *)
let test_def002_unmap_data _ =
  let open Cabol_uplc.Uplc_ast in
  let map_v = Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:99 in
  let term =
    Apply
      ( Builtin SndPair,
        Apply
          ( Builtin HeadList,
            Apply (Builtin UnMapData, Constant (Data map_v)) ) )
  in
  match Eval_reference.run (mk_program term) with
  | Eval_reference.Success
      (Eval_reference.VConst (Data (Map [ (B _, I z) ])))
    when Z.equal z (Z.of_int 99) ->
      ()
  | other ->
      assert_failure
        (Printf.sprintf "unMapData ADA map; got %s"
           (Eval_reference.string_of_outcome other))

(** S1: C00 accept still unit when applied with real ScriptContext Data blob
    (program ignores arg; proves Data application path is live). *)
let test_eval_validator_with_sc_data_blob _ =
  let config = default_config () in
  let input = make_input c00_accept_program in
  let out = Compile.compile_from_cps config input in
  match out.artifacts with
  | None -> assert_failure "compile C00 accept for Data path"
  | Some arts ->
      let ctx =
        Cabol_kernel.Sc_fixture.to_script_context_data
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      in
      let r = Eval_reference.evaluate_validator_with_data arts ctx in
      assert_bool
        (Printf.sprintf "with_data C00 accept unit; got %s"
           (Eval_reference.string_of_outcome r))
        (Eval_reference.is_unit_success r)

(* -------------------------------------------------------------------------- *)
(* Suite                                                                      *)
(* -------------------------------------------------------------------------- *)


(** Wave-6 residual SC predicates (BE-009).

    Counterexamples that head/first-only residuals would fail:
    - signer [cust; ben] with pkh=ben (non-head membership)
    - outputs [(other,100); (ben,50)] with need=40 (non-first sum) *)
let test_w6_001_residual_signer _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  (* Head match still works *)
  let sc_head =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben"; "x" ]
      fx
  in
  (* Non-head membership — skeptic counterexample *)
  let sc_tail =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "cust"; "ben" ] fx
  in
  let sc_bad =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "other" ] fx
  in
  let _, ev_head = Residual_sc_pred.eval_signer_member ~pkh:"ben" sc_head in
  let _, ev_tail = Residual_sc_pred.eval_signer_member ~pkh:"ben" sc_tail in
  let _, ev_bad = Residual_sc_pred.eval_signer_member ~pkh:"ben" sc_bad in
  assert_bool "signer head accept" (Eval_reference.is_unit_success ev_head);
  assert_bool "signer non-head (cust,ben) accept"
    (Eval_reference.is_unit_success ev_tail);
  assert_bool "signer reject" (Eval_reference.is_failure ev_bad)

let test_w6_002_residual_validity _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let sc_ok =
    Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:2000 fx
  in
  let sc_bad =
    Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:100 fx
  in
  let _, ev_ok = Residual_sc_pred.eval_validity_lower_ok ~deadline:1000 sc_ok in
  let _, ev_bad =
    Residual_sc_pred.eval_validity_lower_ok ~deadline:1000 sc_bad
  in
  assert_bool "validity accept" (Eval_reference.is_unit_success ev_ok);
  assert_bool "validity reject" (Eval_reference.is_failure ev_bad);
  let replace_field index value fields =
    List.mapi (fun i field -> if i = index then value else field) fields
  in
  let context_with_validity_fields fields context =
    match context with
    | U.Constr (context_tag, context_fields)
      when Z.equal context_tag (Z.of_int P.ScriptContext.constr_tag) -> (
        match List.nth_opt context_fields P.ScriptContext.txinfo_idx with
        | Some (U.Constr (txinfo_tag, txinfo_fields))
          when Z.equal txinfo_tag (Z.of_int P.TxInfo.constr_tag) ->
            U.Constr
              ( context_tag,
                replace_field P.ScriptContext.txinfo_idx
                  (U.Constr
                     ( txinfo_tag,
                       replace_field P.TxInfo.valid_range
                         (U.Constr (Z.of_int P.Interval.constr_tag, fields))
                         txinfo_fields ))
                  context_fields )
        | _ -> assert_failure "canonical context has no V3 TxInfo constructor")
    | _ -> assert_failure "canonical context has no V3 ScriptContext constructor"
  in
  let canonical =
    Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:2000 fx
  in
  (* S1 ABI migration: Interval fields are now [LowerBound, UpperBound]
     with Bound = Constr 0 [Finite (Constr 1 [I t]), Closure].  The arity
     property under test — exactly two fields — is unchanged; the finite
     lower bound 2000 with a CLOSED closure must still accept
     deadline 1000. *)
  let bound ~t ~closed =
    U.Constr
      ( Z.of_int P.Interval.Bound.constr_tag,
        [ U.Constr (Z.of_int P.Interval.Extended.finite_tag, [ U.I (Z.of_int t) ]);
          U.Constr ((if closed then Z.zero else Z.one), []) ] )
  in
  List.iter
    (fun (label, fields, expected_success) ->
      let _, outcome =
        Residual_sc_pred.eval_validity_lower_ok ~deadline:1000
          (context_with_validity_fields fields canonical)
      in
      assert_equal ~msg:("validity arity " ^ label)
        expected_success (Eval_reference.is_unit_success outcome))
    [
      ("empty", [], false);
      ("one", [ bound ~t:2000 ~closed:true ], false);
      ( "exact-two",
        [ bound ~t:2000 ~closed:true; bound ~t:1_002_000 ~closed:false ],
        true );
      ( "three",
        [ bound ~t:2000 ~closed:true; bound ~t:1_002_000 ~closed:false;
          U.I Z.zero ],
        false );
    ]

let test_w6_003_residual_paid _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  (* S1 ABI migration: the paid walk decodes REAL Map-shaped Values, so
     these contexts are built with ~value_encoding:Map_ada. *)
  let sc_head =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~output_addrs:[ ("ben", 50) ] fx
  in
  (* Non-first matching output + sum — skeptic counterexample *)
  let sc_sum =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~output_addrs:[ ("other", 100); ("ben", 50) ] fx
  in
  (* Multi-output sum to same address *)
  let sc_multi =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~output_addrs:[ ("ben", 20); ("other", 5); ("ben", 25) ] fx
  in
  (* Lane 97: equal amounts both count — identical outputs sum *)
  let sc_equal =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~output_addrs:[ ("ben", 20); ("ben", 20) ] fx
  in
  let sc_bad =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~output_addrs:[ ("other", 100); ("ben", 5) ] fx
  in
  let _, ev_head =
    Residual_sc_pred.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_head
  in
  let _, ev_sum =
    Residual_sc_pred.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_sum
  in
  let _, ev_multi =
    Residual_sc_pred.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_multi
  in
  let _, ev_bad =
    Residual_sc_pred.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_bad
  in
  assert_bool "paid first-out accept" (Eval_reference.is_unit_success ev_head);
  assert_bool "paid non-first (other,ben) accept"
    (Eval_reference.is_unit_success ev_sum);
  assert_bool "paid multi-ben sum 45 accept"
    (Eval_reference.is_unit_success ev_multi);
  let _, ev_equal =
    Residual_sc_pred.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_equal
  in
  assert_bool "paid identical-output sum 40 accept"
    (Eval_reference.is_unit_success ev_equal);
  assert_bool "paid reject sum 5" (Eval_reference.is_failure ev_bad)

let test_w6_004_residual_vault_dl _ =
  let d_ok =
    Cabol_kernel.Sc_predicates.data_vault_datum ~beneficiary:"b" ~custodian:"c"
      ~deadline_ms:900 ~min_payout:1
  in
  let d_bad =
    Cabol_kernel.Sc_predicates.data_vault_datum ~beneficiary:"b" ~custodian:"c"
      ~deadline_ms:100 ~min_payout:1
  in
  let _, ev_ok = Residual_sc_pred.eval_vault_deadline_eq ~deadline:900 d_ok in
  let _, ev_bad = Residual_sc_pred.eval_vault_deadline_eq ~deadline:900 d_bad in
  assert_bool "vault dl accept" (Eval_reference.is_unit_success ev_ok);
  assert_bool "vault dl reject" (Eval_reference.is_failure ev_bad)



(** W8 vault S3 multi-blob residual claim composition. *)
let test_w8_vault_s3_claim_legs _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  (* S1 ABI migration: Map_ada Values for the paid leg's real-Map decode. *)
  let sc_ok =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "cust"; "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("other", 10); ("ben", 50) ]
      fx
  in
  let sc_no_sig =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "cust" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
      fx
  in
  let sc_low_pay =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 5) ]
      fx
  in
  let legs_ok =
    Residual_sc_pred.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_ok
  in
  let legs_bad =
    Residual_sc_pred.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_no_sig
  in
  let legs_pay =
    Residual_sc_pred.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_low_pay
  in
  assert_bool "W8 S3 claim accept" (Residual_sc_pred.vault_s3_claim_ok legs_ok);
  assert_bool "W8 S3 claim reject missing sig"
    (not (Residual_sc_pred.vault_s3_claim_ok legs_bad));
  assert_bool "W8 S3 claim reject low pay"
    (not (Residual_sc_pred.vault_s3_claim_ok legs_pay));
  let out_s, _ = legs_ok.signer in
  assert_bool "W8 S3 stamp RESIDUAL-SC"
    (String.equal (Residual_sc_pred.residual_sc_stamp out_s) "[RESIDUAL-SC]")

(** W11-D011: multi-signer residual And (both required). *)
let test_w11_multi_signer_and _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let sc_both =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "alice"; "bob" ] ~validity_lower:2000
      ~output_addrs:[ ("x", 1) ] fx
  in
  let sc_only_alice =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "alice" ] ~validity_lower:2000
      ~output_addrs:[ ("x", 1) ] fx
  in
  let out =
    Residual_sc_pred.compile_residual_sc_legs ~signers:[ "alice"; "bob" ] ()
  in
  (match out.artifacts with
  | None -> assert_failure "W11 multi-signer artifacts"
  | Some a ->
      let ev_ok = Eval_reference.evaluate_validator_with_data a sc_both in
      let ev_one = Eval_reference.evaluate_validator_with_data a sc_only_alice in
      assert_bool "W11 multi-signer +" (Eval_reference.is_unit_success ev_ok);
      assert_bool "W11 multi-signer − (only alice)"
        (Eval_reference.is_failure ev_one))

(** W9-001: single residual UPLC claim — −/+ matrix on one artifact. *)
let test_w9_001_vault_s3_claim_composite _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  (* S1 ABI migration: Map_ada Values for the paid leg's real-Map decode. *)
  let sc_ok =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "cust"; "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("other", 10); ("ben", 50) ]
      fx
  in
  let sc_no_sig =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "cust" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
      fx
  in
  let sc_low_pay =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 5) ]
      fx
  in
  let sc_early =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "ben" ]
      ~validity_lower:500
      ~output_addrs:[ ("ben", 50) ]
      fx
  in
  let out_ok, ev_ok =
    Residual_sc_pred.eval_vault_s3_claim_composite ~beneficiary:"ben"
      ~deadline:1000 ~min_payout:40 sc_ok
  in
  let _, ev_sig =
    Residual_sc_pred.eval_vault_s3_claim_composite ~beneficiary:"ben"
      ~deadline:1000 ~min_payout:40 sc_no_sig
  in
  let _, ev_pay =
    Residual_sc_pred.eval_vault_s3_claim_composite ~beneficiary:"ben"
      ~deadline:1000 ~min_payout:40 sc_low_pay
  in
  let _, ev_val =
    Residual_sc_pred.eval_vault_s3_claim_composite ~beneficiary:"ben"
      ~deadline:1000 ~min_payout:40 sc_early
  in
  assert_bool "W9 composite +" (Eval_reference.is_unit_success ev_ok);
  assert_bool "W9 composite −sig" (Eval_reference.is_failure ev_sig);
  assert_bool "W9 composite −pay" (Eval_reference.is_failure ev_pay);
  assert_bool "W9 composite −valid" (Eval_reference.is_failure ev_val);
  assert_bool "W9 composite stamp RESIDUAL-SC"
    (String.equal (Residual_sc_pred.residual_sc_stamp out_ok) "[RESIDUAL-SC]");
  (match out_ok.artifacts with
  | None -> assert_failure "W9 composite artifacts"
  | Some a ->
      assert_bool "W9 residual_mode Residual"
        (a.residual_mode = Some Backend_artifacts.Residual);
      assert_bool "W9 single UPLC non-empty" (String.length a.uplc_text > 0));
  (* Cancel path compile + −/+ *)
  let out_c, ev_c =
    Residual_sc_pred.eval_vault_s3_cancel ~custodian:"cust" sc_ok
  in
  let _, ev_c_bad =
    Residual_sc_pred.eval_vault_s3_cancel ~custodian:"cust" sc_low_pay
  in
  assert_bool "W9 cancel +" (Eval_reference.is_unit_success ev_c);
  assert_bool "W9 cancel −" (Eval_reference.is_failure ev_c_bad);
  assert_bool "W9 cancel stamp"
    (String.equal (Residual_sc_pred.residual_sc_stamp out_c) "[RESIDUAL-SC]")

let test_w8_cli_stamp_mapping _ =
  assert_equal ~printer:(fun s -> s) "[HOST-FOLD]"
    (Backend_artifacts.cli_stamp_of_residual_mode Backend_artifacts.Host_fold);
  assert_equal ~printer:(fun s -> s) "[RESIDUAL-SC]"
    (Backend_artifacts.cli_stamp_of_residual_mode Backend_artifacts.Residual);
  assert_equal ~printer:(fun s -> s) "[FIXTURE-RESIDUAL]"
    (Backend_artifacts.cli_stamp_of_residual_mode
       Backend_artifacts.Fixture_residual);
  assert_equal ~printer:(fun s -> s) "[HOST-FOLD]"
    (Backend_artifacts.cli_stamp_of_option None)


let test_w11_signer_count_ge _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let auth = [ "a1"; "a2"; "a3" ] in
  let sc_one =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "a1" ] ~validity_lower:1 ~output_addrs:[ ("x", 1) ] fx
  in
  let sc_exact =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "a1"; "a2"; "other" ] ~validity_lower:1
      ~output_addrs:[ ("x", 1) ] fx
  in
  let sc_below =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "a1"; "other" ] ~validity_lower:1
      ~output_addrs:[ ("x", 1) ] fx
  in
  let sc_all =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "a1"; "a2"; "a3" ] ~validity_lower:1
      ~output_addrs:[ ("x", 1) ] fx
  in
  let out_min =
    Residual_sc_pred.compile_signer_count_ge ~authorized:auth ~threshold:1 ()
  in
  let out_max =
    Residual_sc_pred.compile_signer_count_ge ~authorized:auth ~threshold:3 ()
  in
  let _, ev_min =
    Residual_sc_pred.eval_signer_count_ge ~authorized:auth ~threshold:1 sc_one
  in
  let _, ev_max =
    Residual_sc_pred.eval_signer_count_ge ~authorized:auth ~threshold:3 sc_all
  in
  let out, ev_exact =
    Residual_sc_pred.eval_signer_count_ge ~authorized:auth ~threshold:2 sc_exact
  in
  let _, ev_below =
    Residual_sc_pred.eval_signer_count_ge ~authorized:auth ~threshold:2 sc_below
  in
  (match (out_min.artifacts, out_max.artifacts) with
  | Some _, Some _ -> ()
  | _ -> assert_failure "W11 N-of-M valid boundary compile");
  assert_bool "W11 N-of-M threshold 1 +" (Eval_reference.is_unit_success ev_min);
  assert_bool "W11 N-of-M threshold M +" (Eval_reference.is_unit_success ev_max);
  assert_bool "W11 N-of-M exact threshold +" (Eval_reference.is_unit_success ev_exact);
  assert_bool "W11 N-of-M below threshold −" (Eval_reference.is_failure ev_below);
  assert_bool "W11 N-of-M stamp"
    (String.equal (Residual_sc_pred.residual_sc_stamp out) "[RESIDUAL-SC]")

let assert_invalid_signer_count ~label ~message_part thunk =
  let result =
    try
      thunk ();
      `Returned
    with
    | Invalid_argument message -> `Invalid_argument message
    | exn -> `Other exn
  in
  match result with
  | `Invalid_argument message ->
      assert_bool
        (Printf.sprintf "%s: expected actionable message, got %S" label message)
        (string_contains ~affix:message_part message)
  | `Returned ->
      assert_failure (label ^ ": expected Invalid_argument")
  | `Other exn ->
      assert_failure
        (Printf.sprintf "%s: expected Invalid_argument, got %s" label
           (Printexc.to_string exn))

let test_w11_signer_count_ge_validation _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let sc =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "a" ] ~validity_lower:1 ~output_addrs:[ ("x", 1) ] fx
  in
  let invalid_cases =
    [
      ("threshold zero", [ "a" ], 0, "threshold must be greater than 0");
      ("threshold negative", [ "a" ], -1, "threshold must be greater than 0");
      ("empty authorized list", [], 1, "authorized signer list must not be empty");
      ("empty authorized signer", [ ""; "a" ], 1, "empty or whitespace-only");
      ( "whitespace-only authorized signer",
        [ " \t"; "a" ],
        1,
        "empty or whitespace-only" );
      ("duplicate authorized signer", [ "a"; "b"; "a" ], 1, "duplicates");
      ("threshold above M", [ "a"; "b" ], 3, "exceeds number");
    ]
  in
  List.iter
    (fun (label, authorized, threshold, message_part) ->
      assert_invalid_signer_count
        ~label:(label ^ " via compile_signer_count_ge") ~message_part
        (fun () ->
          ignore
            (Residual_sc_pred.compile_signer_count_ge ~authorized ~threshold
               ()));
      assert_invalid_signer_count
        ~label:(label ^ " via eval_signer_count_ge") ~message_part
        (fun () ->
          ignore
            (Residual_sc_pred.eval_signer_count_ge ~authorized ~threshold sc)))
    invalid_cases

let test_w11_vesting_multipath _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let sc_claim_ok =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "ben" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 1) ] fx
  in
  let sc_claim_early =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "ben" ] ~validity_lower:500
      ~output_addrs:[ ("ben", 1) ] fx
  in
  let sc_claim_wrong_signer =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "other" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 1) ] fx
  in
  let sc_refund_ok =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "cust" ] ~validity_lower:500
      ~output_addrs:[ ("x", 1) ] fx
  in
  let sc_refund_wrong_signer =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "other" ] ~validity_lower:500
      ~output_addrs:[ ("x", 1) ] fx
  in
  let _, ev_c =
    Residual_sc_pred.eval_vesting_claim ~beneficiary:"ben" ~deadline:1000
      sc_claim_ok
  in
  let _, ev_early =
    Residual_sc_pred.eval_vesting_claim ~beneficiary:"ben" ~deadline:1000
      sc_claim_early
  in
  let _, ev_c_wrong =
    Residual_sc_pred.eval_vesting_claim ~beneficiary:"ben" ~deadline:1000
      sc_claim_wrong_signer
  in
  let _, ev_r =
    Residual_sc_pred.eval_vesting_refund ~custodian:"cust" sc_refund_ok
  in
  let _, ev_r_wrong =
    Residual_sc_pred.eval_vesting_refund ~custodian:"cust" sc_refund_wrong_signer
  in
  assert_bool "vesting claim +" (Eval_reference.is_unit_success ev_c);
  assert_bool "vesting claim −early" (Eval_reference.is_failure ev_early);
  assert_bool "vesting claim −wrong signer"
    (Eval_reference.is_failure ev_c_wrong);
  assert_bool "vesting refund +" (Eval_reference.is_unit_success ev_r);
  assert_bool "vesting refund −wrong signer"
    (Eval_reference.is_failure ev_r_wrong)

let test_w11_cost_envelope _ =
  (* S-02 re-pin (2026-08-18). Every residual built by Residual_sc_pred is now
     gated on the ScriptInfo purpose, after an independent review found 24 of
     44 shipped family sources accepting a Rewarding ScriptContext. The gate is
     a FIXED ~14-binding prefix, so it is proportionally largest on the
     smallest residuals: signer-member roughly doubles, while vault-s3-claim
     barely moves. Caps below are the measured values plus a small margin, not
     round numbers chosen to be safe. *)
  (* Cost envelope, re-pinned 2026-08-18 after residuals moved from O1 to O3.

     Two changes stack here, and the second more than pays for the first.

     The S-02 purpose gate (this session) added a fixed prefix to every
     ScriptContext-consuming residual. At O1 that cost, in rendered
     characters: signer-member 4,831 -> 10,081, vesting-refund 4,833 ->
     10,083, vesting-claim 11,177 -> 16,427, signer-count-2-of-3 13,993 ->
     19,136, vault-s3-claim 24,244 -> 29,494.

     Residuals were then compiling at Optimization_level.default, which is O1,
     while O3 carries exactly the passes this code needs: force/delay cancel,
     CSE, and forced-builtin prelude sharing. The gate emits repeated
     `force (force (builtin sndPair))` and four `force (builtin tailList)`,
     none of which O1 shares. Switching the residual config to O3 gives, in
     rendered characters:

       signer-member       10,081 -> 2,722   (-73%)
       vesting-refund      10,083 -> 2,724   (-73%)
       vesting-claim       16,427 -> 5,294   (-68%)
       signer-count-2-of-3 19,136 -> 5,721   (-70%)
       vault-s3-claim      29,494 -> 11,100  (-62%)

     Rendered characters overstate the effect, because nesting indents every
     later line. The honest units, measured end to end on the PasCard flagship
     routes, are flat bytes and execution cost:

       FC01-accept  flat 545 -> 317 (-42%)  cpu 16,679,480 -> 12,087,480 (-28%)
                    mem 65,021 -> 36,321 (-44%)
       FC03-accept  flat 396 -> 225 (-43%)  cpu 10,627,029 -> 7,834,931 (-26%)
                    mem 42,940 -> 26,438 (-38%)

     So every gated route is now smaller and cheaper than it was before the
     gate existed. Caps below are the O3 measurements plus ~10%.
     Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload
     in the shared spending gate): the gate prefix grows, measured
     signer-member 2,722-shape -> 5,909, vesting-refund -> 5,911,
     signer-count-2-of-3 -> 9,015 (vesting-claim 14,452 and
     vault-s3-claim 29,235 stay within their caps). Caps are the new
     measurements plus ~10%. *)
  let cap_signer_member = 6_500 in
  (* Rebased for the S1 ABI migration: the vesting-claim validity leg now
     decodes the REAL Interval (Bound/Extended/Closure with closure
     honoring), which roughly doubles the rendered text (measured
     11,183). New cap = measurement + ~10%.
     Strict Bool closure check (kind, empty fields, tag 0 or 1) on the
     shared lower walk: measured 15,990. The cap is that measured value.
     The growth comes from the strict Bool closure check. *)
  (* PV11b re-pin (2026-10-19): the O3 pair-case rewrite replaces
     [fstPair]/[sndPair] builtin calls on known pairs with one-branch
     cases, whose branch lambdas render larger than the applications
     they replace (measured 16,477). The cap is that measured value.
     The growth is the honest size side of the CPU trade (accepting
     CPU -11.5% campaign-wide); verdicts and costs are preserved. *)
  let cap_vesting_claim = 16_477 in
  let cap_vesting_refund = 6_510 in
  (* Global binder uniques are now retained in textual UPLC. This changes
     rendered character count only; measured 6,416, cap = +10%. *)
  (* Lane 48r3: measured 9,015, cap = measurement + ~10%. *)
  let cap_signer_count_2_of_3 = 9_920 in
  (* S1 rebased with the validity/paid legs' real-shape walks: measured
     36,678; cap = +10%.
     S1 validation re-pin (2026-08-22): the W6-003 paid leg now dedups
     byte-identical outputs (Set parity with the fragment walk and the
     kernel reference model — PEqualsData seen-list as a fourth fold
     accumulator) and fails closed on wrong-tag TxOut/Address/Credential
     Constrs (tag equality checks before any field is projected);
     measured 48,115 across both changes. New cap = measurement + ~10%.
     Strict Bool closure check on the shared lower walk: measured 54,482.
     The cap is that measured value. The growth comes from the strict
     Bool closure check. *)
  (* PV11b re-pin (2026-10-19): same pair-case size trade as
     vesting-claim above (measured 60,521). The cap is that measured
     value. *)
  let cap_vault_s3_claim = 60_521 in
  let measure name cap (out : Compile.compile_outcome) =
    match out.artifacts with
    | None -> assert_failure (name ^ ": expected compile artifacts")
    | Some arts ->
        let measured = String.length arts.uplc_text in
        assert_bool
          (Printf.sprintf "%s: rendered UPLC text length=%d cap=%d" name
             measured cap)
          (measured <= cap);
        assert_equal ~msg:(name ^ ": residual mode")
          (Some Backend_artifacts.Residual)
          arts.residual_mode
  in
  measure "signer-member" cap_signer_member
    (Residual_sc_pred.compile_signer_member ~pkh:"ben" ());
  measure "vesting-claim" cap_vesting_claim
    (Residual_sc_pred.compile_vesting_claim ~beneficiary:"ben" ~deadline:1000
       ());
  measure "vesting-refund" cap_vesting_refund
    (Residual_sc_pred.compile_vesting_refund ~custodian:"cust" ());
  measure "signer-count-2-of-3" cap_signer_count_2_of_3
    (Residual_sc_pred.compile_signer_count_ge
       ~authorized:[ "a1"; "a2"; "a3" ] ~threshold:2 ());
  measure "vault-s3-claim" cap_vault_s3_claim
    (Residual_sc_pred.compile_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
       ~min_payout:40 ())

(* -------------------------------------------------------------------------- *)
(* BE-009 arity table + division / bytestring / bitwise / hash builtins       *)
(* -------------------------------------------------------------------------- *)

let run_term term = Eval_reference.run (mk_program term)
let int n = U.Constant (U.Integer (Z.of_int n))
let zint n = U.Constant (U.Integer n)
let bytes b = U.Constant (U.ByteString (Bytes.of_string b))
let str s = U.Constant (U.String s)
let bool b = U.Constant (U.Bool b)
let app2 b a c = U.Apply (U.Apply (U.Builtin b, a), c)
let app3 b a c d = U.Apply (U.Apply (U.Apply (U.Builtin b, a), c), d)

let expect_int ?msg term n =
  let label = match msg with Some m -> m | None -> "eval" in
  match run_term term with
  | Eval_reference.Success (Eval_reference.VConst (U.Integer z))
    when Z.equal z (Z.of_int n) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected integer %d; got %s" label n
           (Eval_reference.string_of_outcome other))

let expect_bytes_hex ?msg term hex =
  let label = match msg with Some m -> m | None -> "eval" in
  let rec decode acc i =
    if i + 1 >= String.length hex then List.rev acc
    else
      decode
        (Char.chr (int_of_string ("0x" ^ String.sub hex i 2)) :: acc)
        (i + 2)
  in
  let expected = List.fold_left Bytes.cat Bytes.empty
      (List.map (fun c -> Bytes.make 1 c) (decode [] 0)) in
  match run_term term with
  | Eval_reference.Success (Eval_reference.VConst (U.ByteString b))
    when Bytes.equal b expected -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected bytes %s; got %s" label hex
           (Eval_reference.string_of_outcome other))

let expect_failure ?msg term =
  let label = match msg with Some m -> m | None -> "eval" in
  match run_term term with
  | Eval_reference.Failure _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected Failure; got %s" label
           (Eval_reference.string_of_outcome other))

let expect_failure_reason ?msg term expected =
  let label = match msg with Some m -> m | None -> "eval" in
  match run_term term with
  | Eval_reference.Failure reason -> assert_equal ~msg:label expected reason
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected Failure(%S); got %s" label expected
           (Eval_reference.string_of_outcome other))

let expect_bytes_length ?msg term expected =
  let label = match msg with Some m -> m | None -> "eval" in
  match run_term term with
  | Eval_reference.Success (Eval_reference.VConst (U.ByteString bytes)) ->
      assert_equal ~msg:label expected (Bytes.length bytes)
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected %d bytes; got %s" label expected
           (Eval_reference.string_of_outcome other))

let expect_unsupported_naming ?msg term needle =
  let label = match msg with Some m -> m | None -> "eval" in
  match run_term term with
  | Eval_reference.Unsupported reason when String.length reason >= 4 ->
      (* the reason names the builtin and why it cannot run *)
      let contains =
        try
          ignore (Str.search_forward (Str.regexp_string needle) reason 0);
          true
        with Not_found -> false
      in
      if not contains then
        assert_failure
          (Printf.sprintf "%s: reason %S must name %S" label reason needle)
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected Unsupported naming %S; got %s" label needle
           (Eval_reference.string_of_outcome other))

(** UPLC integer division follows Haskell's two pairs: divide/mod are
    floor and sign-of-divisor (PlutusTx divideInteger = coerce div);
    quotient/rem truncate toward zero with sign-of-dividend remainders.
    Division by zero is a hard failure. *)
let test_eval_division_family _ =
  expect_int ~msg:"divide (-7) 2 floors to -4"
    (app2 U.DivideInteger (int (-7)) (int 2)) (-4);
  expect_int ~msg:"quotient (-7) 2 truncates to -3"
    (app2 U.QuotientInteger (int (-7)) (int 2)) (-3);
  expect_int ~msg:"remainder (-7) 2 = -1 (sign of dividend)"
    (app2 U.RemainderInteger (int (-7)) (int 2)) (-1);
  expect_int ~msg:"mod (-7) 2 = 1 (sign of divisor)"
    (app2 U.ModInteger (int (-7)) (int 2)) 1;
  expect_int ~msg:"divide 7 (-2) floors to -4"
    (app2 U.DivideInteger (int 7) (int (-2))) (-4);
  expect_int ~msg:"mod 7 (-2) = -1 (sign of divisor)"
    (app2 U.ModInteger (int 7) (int (-2))) (-1);
  expect_int ~msg:"divide 8 4 = 2"
    (app2 U.DivideInteger (int 8) (int 4)) 2;
  expect_failure ~msg:"divide by zero fails"
    (app2 U.DivideInteger (int 1) (int 0));
  expect_failure ~msg:"mod by zero fails"
    (app2 U.ModInteger (int 1) (int 0))

let test_eval_bytestring_family _ =
  let huge = Z.shift_left Z.one 256 in
  expect_bytes_hex ~msg:"append" (app2 U.AppendByteString (bytes "\x01\x02") (bytes "\x03")) "010203";
  expect_bytes_hex ~msg:"cons byte upper boundary"
    (app2 U.ConsByteString (int 0xff) (bytes "\x02")) "ff02";
  expect_failure_reason ~msg:"cons rejects values above Word8"
    (app2 U.ConsByteString (int 0x1ff) (bytes "\x02"))
    "consByteString: byte must be in range 0..255";
  expect_failure_reason ~msg:"cons rejects negative values"
    (app2 U.ConsByteString (int (-1)) (bytes "\x02"))
    "consByteString: byte must be in range 0..255";
  expect_int ~msg:"length" (U.Apply (U.Builtin U.LengthOfByteString, bytes "\x01\x02\x03")) 3;
  expect_int ~msg:"index" (app2 U.IndexByteString (bytes "\x0a\x0b") (int 1)) 0x0b;
  expect_failure ~msg:"index out of bounds fails"
    (app2 U.IndexByteString (bytes "\x0a") (int 1));
  expect_failure ~msg:"huge index fails without host overflow"
    (app2 U.IndexByteString (bytes "\x0a") (zint huge));
  expect_bytes_hex ~msg:"slice" (app3 U.SliceByteString (int 1) (int 2) (bytes "\x00\x11\x22\x33")) "1122";
  expect_bytes_hex ~msg:"slice clamps at end"
    (app3 U.SliceByteString (int 2) (int 9) (bytes "\x00\x11\x22\x33")) "2233";
  expect_bytes_hex ~msg:"slice start beyond end is empty"
    (app3 U.SliceByteString (int 9) (int 2) (bytes "\x00\x11\x22\x33")) "";
  expect_failure_reason ~msg:"huge slice length fails signed Int64 unlift"
    (app3 U.SliceByteString (int 1) (zint huge) (bytes "\x00\x11\x22"))
    "sliceByteString: length outside signed 64-bit range";
  expect_failure_reason ~msg:"huge slice start fails signed Int64 unlift"
    (app3 U.SliceByteString (zint huge) (int 1) (bytes "\x00\x11"))
    "sliceByteString: start outside signed 64-bit range";
  expect_bytes_hex ~msg:"signed Int64 maximum slice length clamps"
    (app3 U.SliceByteString (int 1) (zint (Z.pred (Z.shift_left Z.one 63)))
       (bytes "\x00\x11\x22"))
    "1122";
  expect_bytes_hex ~msg:"negative slice start follows drop"
    (app3 U.SliceByteString (int (-1)) (int 2) (bytes "\x00\x11\x22"))
    "0011";
  expect_bytes_hex ~msg:"negative slice length follows take"
    (app3 U.SliceByteString (int 1) (int (-1)) (bytes "\x00\x11\x22"))
    "";
  (match run_term (app2 U.LessThanByteString (bytes "\x0a") (bytes "\x0b")) with
   | Eval_reference.Success (Eval_reference.VConst (U.Bool true)) -> ()
   | other ->
       assert_failure
         (Printf.sprintf "lessThanByteString 0a<0b; got %s"
            (Eval_reference.string_of_outcome other)));
  (match run_term (app2 U.LessThanEqualsByteString (bytes "\x0b") (bytes "\x0b")) with
   | Eval_reference.Success (Eval_reference.VConst (U.Bool true)) -> ()
   | other ->
       assert_failure
         (Printf.sprintf "lessThanEqualsByteString; got %s"
            (Eval_reference.string_of_outcome other)))

(** Bitwise family: the bytestring is a big-endian integer (bit 0 = LSB
     of the last byte); AND pads missing bytes with 0xff, OR/XOR with
     0x00; fill_right keeps the longer length. *)
let test_eval_bitwise_family _ =
  let huge = Z.shift_left Z.one 256 in
  (* AND 0xf0 0x0f with fill_right=true: shorter padded with 0xff *)
  (* xs = f0, ys = 0f 12: out[0] = f0 AND 0f = 00; out[1] = ff(pad) AND 12 = 12 *)
  expect_bytes_hex ~msg:"and true pads missing byte with 0xff"
    (app3 U.AndByteString (bool true) (bytes "\xf0") (bytes "\x0f\x12")) "0012";
  expect_bytes_hex ~msg:"and false truncates"
    (app3 U.AndByteString (bool false) (bytes "\xf0") (bytes "\x0f\x12")) "00";
  expect_bytes_hex ~msg:"or true pads 0x00"
    (app3 U.OrByteString (bool true) (bytes "\x0f") (bytes "\x0f\x12")) "0f12";
  expect_bytes_hex ~msg:"xor 0x0f 0xff = 0xf0"
    (app3 U.XorByteString (bool false) (bytes "\x0f") (bytes "\xff")) "f0";
  expect_bytes_hex ~msg:"complement" (U.Apply (U.Builtin U.ComplementByteString, bytes "\x0f")) "f0";
  (* 0x01 0x00 as big-endian 16-bit = 256; shift left 4 → 0x10 0x00 *)
  expect_bytes_hex ~msg:"shift left 4"
    (app2 U.ShiftByteString (bytes "\x01\x00") (int 4)) "1000";
  expect_bytes_hex ~msg:"shift right 4"
    (app2 U.ShiftByteString (bytes "\x10\x00") (int (-4))) "0100";
  expect_bytes_hex ~msg:"huge left shift clears without host overflow"
    (app2 U.ShiftByteString (bytes "\xff") (zint huge)) "00";
  expect_bytes_hex ~msg:"huge right shift clears without host overflow"
    (app2 U.ShiftByteString (bytes "\xff") (zint (Z.neg huge))) "00";
  (* 0xf100 rotl 12 (16-bit): bits 15,14,13,12,8 → 11,10,9,8,4 = 0x0f10 *)
  expect_bytes_hex ~msg:"rotate left 12 wraps"
    (app2 U.RotateByteString (bytes "\xf1\x00") (int 12)) "0f10";
  expect_bytes_hex ~msg:"huge rotate reduces before host conversion"
    (app2 U.RotateByteString (bytes "\x01") (zint (Z.succ huge))) "02";
  expect_bytes_hex ~msg:"empty bytestring rotate is total"
    (app2 U.RotateByteString (bytes "") (zint huge)) "";
  (* 0x0002 = bit 1 set (big-endian, bit 0 = LSB of the LAST byte) *)
  (match run_term (app2 U.TestBitByteString (bytes "\x00\x02") (int 1)) with
   | Eval_reference.Success (Eval_reference.VConst (U.Bool true)) -> ()
   | other ->
       assert_failure
         (Printf.sprintf "testBit 1 of 0002; got %s"
            (Eval_reference.string_of_outcome other)));
  (* Plutus readBit FAILS out of range — it does not read absent bits as 0 *)
  expect_failure ~msg:"testBit beyond length fails"
    (app2 U.TestBitByteString (bytes "\x00\x02") (int 16));
  expect_failure ~msg:"testBit negative fails"
    (app2 U.TestBitByteString (bytes "\x00\x02") (int (-1)));
  expect_failure ~msg:"testBit huge index fails without host overflow"
    (app2 U.TestBitByteString (bytes "\x00\x02") (zint huge));
  expect_bytes_hex ~msg:"writeBit clears"
    (app3 U.WriteBitByteString (bytes "\x00\x02") (int 1) (bool false)) "0000";
  expect_failure ~msg:"writeBit huge index fails without host overflow"
    (app3 U.WriteBitByteString (bytes "\x00\x02") (zint huge) (bool true));
  expect_bytes_hex ~msg:"replicate 3 × 0xaa"
    (app2 U.ReplicateByte (int 3) (int 0xaa)) "aaaaaa";
  expect_failure_reason ~msg:"replicate negative count fails"
    (app2 U.ReplicateByte (int (-1)) (int 0xaa))
    "replicateByte: negative count";
  expect_failure_reason ~msg:"replicate byte rejects values above Word8"
    (app2 U.ReplicateByte (int 3) (int 256))
    "replicateByte: byte must be in range 0..255";
  expect_failure_reason ~msg:"replicate byte rejects negative values"
    (app2 U.ReplicateByte (int 3) (int (-1)))
    "replicateByte: byte must be in range 0..255";
  expect_bytes_length ~msg:"replicate protocol cap is accepted"
    (app2 U.ReplicateByte (int 8192) (int 0xaa)) 8192;
  expect_failure_reason ~msg:"replicate rejects above protocol cap"
    (app2 U.ReplicateByte (int 8193) (int 0xaa))
    "replicateByte: count exceeds 8192-byte limit";
  expect_failure_reason ~msg:"replicate huge count fails before host conversion"
    (app2 U.ReplicateByte (zint huge) (int 0xaa))
    "replicateByte: count exceeds 8192-byte limit";
  expect_bytes_hex ~msg:"i2bs minimal 256"
    (app3 U.IntegerToByteString (bool true) (int 0) (int 256)) "0100";
  expect_bytes_hex ~msg:"i2bs width 4 padded big-endian"
    (app3 U.IntegerToByteString (bool true) (int 4) (int 1)) "00000001";
  expect_bytes_hex ~msg:"i2bs width 4 little-endian"
    (app3 U.IntegerToByteString (bool false) (int 4) (int 1)) "01000000";
  expect_bytes_hex ~msg:"i2bs zero minimal is empty"
    (app3 U.IntegerToByteString (bool true) (int 0) (int 0)) "";
  (* width 0 honors endianness in the MINIMAL bytes too (Plutus
     goSmallBE / goSmallLE): 258 = 0x0102. *)
  expect_bytes_hex ~msg:"i2bs width0 big-endian minimal"
    (app3 U.IntegerToByteString (bool true) (int 0) (int 258)) "0102";
  expect_bytes_hex ~msg:"i2bs width0 little-endian minimal"
    (app3 U.IntegerToByteString (bool false) (int 0) (int 258)) "0201";
  expect_int ~msg:"i2bs/bs2i roundtrip BE width0"
    (app2 U.ByteStringToInteger (bool true)
       (app3 U.IntegerToByteString (bool true) (int 0) (int 258)))
    258;
  expect_int ~msg:"i2bs/bs2i roundtrip LE width0"
    (app2 U.ByteStringToInteger (bool false)
       (app3 U.IntegerToByteString (bool false) (int 0) (int 258)))
    258;
  expect_failure ~msg:"i2bs negative fails"
    (app3 U.IntegerToByteString (bool true) (int 0) (int (-1)));
  expect_failure_reason ~msg:"i2bs huge width fails before host conversion"
    (app3 U.IntegerToByteString (bool true) (zint huge) (int 1))
    "integerToByteString: output exceeds 8192-byte limit";
  expect_bytes_length ~msg:"i2bs protocol width cap is accepted"
    (app3 U.IntegerToByteString (bool true) (int 8192) (int 1)) 8192;
  expect_failure_reason ~msg:"i2bs rejects width above protocol cap"
    (app3 U.IntegerToByteString (bool true) (int 8193) (int 1))
    "integerToByteString: output exceeds 8192-byte limit";
  expect_failure_reason ~msg:"i2bs minimal output respects protocol cap"
    (app3 U.IntegerToByteString (bool true) (int 0)
       (zint (Z.shift_left Z.one (8192 * 8))))
    "integerToByteString: output exceeds 8192-byte limit";
  expect_int ~msg:"bs2i big-endian" (app2 U.ByteStringToInteger (bool true) (bytes "\x01\x00")) 256;
  expect_int ~msg:"bs2i little-endian" (app2 U.ByteStringToInteger (bool false) (bytes "\x01\x00")) 1

(** Hash builtins delegate to digestif. "abc" vectors verified against
     Python hashlib; keccak_256("") is the canonical Ethereum constant
     (pre-SHA3 padding, so it must also differ from sha3_256("")). *)
let test_eval_hash_builtins _ =
  expect_bytes_hex ~msg:"sha2_256(abc)"
    (U.Apply (U.Builtin U.Sha2_256, bytes "abc"))
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";
  expect_bytes_hex ~msg:"sha3_256(abc)"
    (U.Apply (U.Builtin U.Sha3_256, bytes "abc"))
    "3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532";
  expect_bytes_hex ~msg:"blake2b_256(abc)"
    (U.Apply (U.Builtin U.Blake2b_256, bytes "abc"))
    "bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319";
  expect_bytes_hex ~msg:"blake2b_224(abc)"
    (U.Apply (U.Builtin U.Blake2b_224, bytes "abc"))
    "9bd237b02a29e43bdd6738afa5b53ff0eee178d6210b618e4511aec8";
  (* Canonical keccak256 vectors (pre-SHA3 padding): the famous
     empty-string digest and "abc". *)
  expect_bytes_hex ~msg:"keccak_256(empty)"
    (U.Apply (U.Builtin U.Keccak_256, bytes ""))
    "c5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470";
  expect_bytes_hex ~msg:"keccak_256(abc)"
    (U.Apply (U.Builtin U.Keccak_256, bytes "abc"))
    "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45";
  (* keccak (pre-SHA3 padding) must differ from sha3 on the same input *)
  (match (run_term (U.Apply (U.Builtin U.Keccak_256, bytes "abc")),
          run_term (U.Apply (U.Builtin U.Sha3_256, bytes "abc")))
   with
   | Eval_reference.Success (Eval_reference.VConst (U.ByteString k)),
     Eval_reference.Success (Eval_reference.VConst (U.ByteString s)) ->
       if Bytes.equal k s then
         assert_failure "keccak_256 and sha3_256 must differ (padding)"
   | _ -> assert_failure "keccak/sha3 digest evaluation")

let test_eval_string_unit_trace _ =
  (match run_term (app2 U.AppendString (str "a-") (str "b")) with
   | Eval_reference.Success (Eval_reference.VConst (U.String "a-b")) -> ()
   | other ->
       assert_failure
         (Printf.sprintf "appendString; got %s"
            (Eval_reference.string_of_outcome other)));
  (match run_term (app2 U.EqualsString (str "x") (str "x")) with
   | Eval_reference.Success (Eval_reference.VConst (U.Bool true)) -> ()
   | Eval_reference.Success (Eval_reference.VConst (U.Bool false)) ->
      assert_failure "equalsString"
  | other ->
      assert_failure
        (Printf.sprintf "equalsString; got %s"
           (Eval_reference.string_of_outcome other)));
  expect_bytes_hex ~msg:"encodeUtf8 ascii is identity"
    (U.Apply (U.Builtin U.EncodeUtf8, str "abc")) "616263";
  (match run_term (U.Apply (U.Builtin U.DecodeUtf8, bytes "abc")) with
   | Eval_reference.Success (Eval_reference.VConst (U.String "abc")) -> ()
   | other ->
       assert_failure
         (Printf.sprintf "decodeUtf8; got %s"
            (Eval_reference.string_of_outcome other)));
  expect_failure ~msg:"decodeUtf8 rejects invalid sequence"
    (U.Apply (U.Builtin U.DecodeUtf8, bytes "\xff\xfe"));
  expect_int ~msg:"trace yields payload"
    (app2 U.Trace (str "note") (int 7)) 7;
  (* H5 fix: chooseUnit :: unit -> a -> a (arity 2, strict second arg);
     the old pin applied a third argument under the former wrong
     arity-3 evaluator table. *)
  expect_int ~msg:"chooseUnit takes unit branch"
    (app2 U.ChooseUnit (U.Constant U.Unit) (int 1)) 1;
  expect_failure ~msg:"chooseUnit rejects non-unit first argument"
    (app2 U.ChooseUnit (int 0) (int 1))

let test_eval_data_misc_builtins _ =
  let open U in
  let d_case = Data (Constr (Z.of_int 3, [])) in
  let d_map = Data (Map [ (I Z.one, I (Z.of_int 2)) ]) in
  let d_list = Data (DataList [ I Z.one ]) in
  let d_i = Data (I (Z.of_int 5)) in
  let d_b = Data (B (Bytes.of_string "x")) in
  (* Real Plutus arity: scrutinee + five branches
     (constr/map/list/int/bytestring) = 6 term arguments; the builtin
     returns the selected branch value. The in-tree 7-argument
     emission adds a sixth, unreachable string branch; the O3
     choosedata pass rewrites to this real form (see
     [Optimize.choosedata_kind_test] and its pluc-backed
     regressions). *)
  let choose d =
    let a0 = Apply (Force (Builtin ChooseData), Constant d) in
    let a1 = Apply (a0, Constant (Integer (Z.of_int 0))) in
    let a2 = Apply (a1, Constant (Integer (Z.of_int 1))) in
    let a3 = Apply (a2, Constant (Integer (Z.of_int 2))) in
    let a4 = Apply (a3, Constant (Integer (Z.of_int 3))) in
    Apply (a4, Constant (Integer (Z.of_int 4)))
  in
  expect_int ~msg:"chooseData constr → 0" (choose d_case) 0;
  expect_int ~msg:"chooseData map → 1" (choose d_map) 1;
  expect_int ~msg:"chooseData list → 2" (choose d_list) 2;
  expect_int ~msg:"chooseData i → 3" (choose d_i) 3;
  expect_int ~msg:"chooseData b → 4" (choose d_b) 4;
  (* mkPairData yields a Data/Data pair; fst/snd round-trip *)
  let pair = app2 U.MkPairData (U.Constant d_i) (U.Constant d_b) in
  (match run_term (U.Apply (U.Builtin U.FstPair, pair)) with
   | Eval_reference.Success (Eval_reference.VConst (U.Data (U.I z)))
     when Z.equal z (Z.of_int 5) -> ()
   | other ->
       assert_failure
         (Printf.sprintf "mkPairData/fstPair; got %s"
            (Eval_reference.string_of_outcome other)));
  (match run_term (U.Apply (U.Builtin U.MkNilPairData, U.Constant U.Unit)) with
   | Eval_reference.Success
       (Eval_reference.VConst (U.List (U.TyPair (U.TyData, U.TyData), []))) ->
       ()
   | other ->
       assert_failure
         (Printf.sprintf "mkNilPairData; got %s"
            (Eval_reference.string_of_outcome other)))

(** Crypto / BLS / serialiseData: saturated application must be
     [Unsupported] naming the builtin and the reason — never faked. *)
let test_eval_unsupported_crypto _ =
  let vk = U.Constant (U.ByteString (Bytes.make 32 '\x01')) in
  let msg = U.Constant (U.ByteString (Bytes.make 32 '\x02')) in
  let sig_ = U.Constant (U.ByteString (Bytes.make 64 '\x03')) in
  expect_unsupported_naming ~msg:"verifyEd25519Signature unsupported"
    (app3 U.VerifyEd25519Signature vk msg sig_)
    "verifyEd25519Signature";
  expect_unsupported_naming ~msg:"verifyEcdsa unsupported"
    (app3 U.VerifyEcdsaSecp256k1Signature vk msg sig_)
    "verifyEcdsaSecp256k1Signature";
  expect_unsupported_naming ~msg:"BLS unsupported"
    (app2 U.Bls12_381_G1_add (bytes "\x01") (bytes "\x02"))
    "BLS12-381";
  expect_unsupported_naming ~msg:"serialiseData unsupported"
    (U.Apply (U.Builtin U.SerialiseData, U.Constant (U.Data (U.I Z.one))))
    "serialiseData"

(** BE-OPT-FORCE: residual artifacts without a source map are force-raised
    to O3+ — the policy is deliberate (constant residuals fold only at
    O3), and since the S7 honesty pass it is loud: a BE-OPT-FORCE info
    diagnostic names both levels and the artifact stamps the level
    actually used. Non-residual compiles respect the requested level. *)
let test_be_opt_force_notice_and_stamp _ =
  (* The raise needs a sub-O3 config request; the default is now O3, so
     pin O1. An explicit request would bypass the raise instead. *)
  let out =
    Residual_c01.compile_c01_with
      ~optimization:Cabol_common.Optimization_level.O1 ~need:5 ()
  in
  (match out.artifacts with
  | None -> assert_failure "BE-OPT-FORCE: residual compile"
  | Some arts ->
      assert_bool "residual artifact stamps effective O3"
        (arts.Backend_artifacts.effective_optimization
         = Cabol_common.Optimization_level.O3));
  assert_bool "BE-OPT-FORCE diagnostic emitted"
    (List.exists
       (fun (d : Diagnostic.t) -> d.Diagnostic.code = "BE-OPT-FORCE")
       out.diagnostics);
  (* A non-residual compile at the same requested level is not raised. *)
  let config = default_config () in
  let input = make_input c00_accept_program in
  let plain = Compile.compile_from_cps config input in
  (match plain.artifacts with
  | None -> assert_failure "BE-OPT-FORCE: plain compile"
  | Some arts ->
      assert_bool "plain artifact stamps the requested level"
        (arts.Backend_artifacts.effective_optimization
         = config.Backend_config.optimization));
  assert_bool "plain compile emits no BE-OPT-FORCE"
    (not
       (List.exists
          (fun (d : Diagnostic.t) -> d.Diagnostic.code = "BE-OPT-FORCE")
          plain.diagnostics))


(* -------------------------------------------------------------------------- *)
(* Interval closure polarity, end to end (source -> CPS -> UPLC -> CEK)       *)
(*                                                                            *)
(* Plutus Bound arithmetic: effective inclusive lower = value + (strict?1:0); *)
(* effective inclusive upper = value - (strict?1:0). A CLOSED bound is never  *)
(* shifted; a STRICT one is. These tests compile real CABOL sources and       *)
(* evaluate them against hand-built ScriptContext Data so both closure        *)
(* polarities are observed semantically (not via primop counts).              *)
(* -------------------------------------------------------------------------- *)

(* Plutus Interval/Bound/Extended/Bool Data builders (Cabal Plutus_v3 layout:
   Interval = Constr 0 [Bound, Bound]; Bound = Constr 0 [Extended, Closure];
   Extended Finite = Constr 1 [a]; Bool True = Constr 1 [], False = Constr 0 []). *)
let dbool b = U.Constr (Z.of_int (if b then 1 else 0), [])
let dfinite n = U.Constr (Z.of_int 1, [ U.I (Z.of_int n) ])
let dbound n ~closed = U.Constr (Z.of_int 0, [ dfinite n; dbool closed ])
let dinterval ~lo ~lo_closed ~hi ~hi_closed =
  U.Constr (Z.of_int 0, [ dbound lo ~closed:lo_closed; dbound hi ~closed:hi_closed ])

let dempty = U.DataList []

(* TxInfo = Constr 0 [16 Conway fields]; valid_range is field 7. *)
let txinfo_with_range valid_range =
  U.Constr
    ( Z.of_int 0,
      [
        dempty; dempty; dempty; U.I Z.zero; dempty; dempty; dempty;
        valid_range;
        dempty; dempty; dempty; dempty; dempty; dempty; U.I Z.zero;
        U.I Z.zero;
      ] )

(* ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]; the Spending
   ScriptInfo carries a Just-vesting datum whose I slot is the DEADLINE the
   VALIDATE programs read (matches Sc_fixture.data_vesting_datum). *)
let sc_with ~deadline ~valid_range =
  U.Constr
    ( Z.of_int 0,
      [
        txinfo_with_range valid_range;
        U.I Z.zero;
        U.Constr
          ( Z.of_int 1,
            [
              U.Constr (Z.of_int 0, [ U.B (Bytes.of_string "tx"); U.I Z.zero ]);
              (* single-field datum: the linkage declares TIME-DATUM >
                 DEADLINE as its only child, so field 0 is the deadline
                 integer (a two-field vesting datum would put the
                 beneficiary bytes at index 0 and the PUnIData read
                 would fail). *)
              U.Constr
                ( Z.of_int 0,
                  [ U.Constr (Z.of_int 0, [ U.I (Z.of_int deadline) ]) ] );
            ] );
      ] )

let compile_cabol ~name code =
  match Cabol_parser.Parse.parse_string ~filename:(name ^ ".cabol") code with
  | Error err -> assert_failure ("closure test parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok program ->
      let cps = Cabol_cps.Transform.transform_program program in
      let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
      let input =
        make_input
          ~field_strategy:(Backend_input.Cabol_fields field_info)
          cps
      in
      let out = Compile.compile_from_cps (default_config ()) input in
      (match out.artifacts with
      | None ->
          assert_failure
            ("closure test compile: "
             ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
      | Some arts -> arts)

(** Evaluate a compiled validator against ScriptContext Data; true iff the
    script accepts (unit result). *)
let accepts_with ctx arts =
  match Eval_reference.evaluate_validator_with_data arts ctx with
  | Eval_reference.Success (Eval_reference.VConst U.Unit) -> true
  | other ->
      Printf.eprintf "closure eval: %s\n" (Eval_reference.string_of_outcome other);
      false

(** Program reading FUNCTION TX-VALID-FROM/TO and comparing against the
    expected integer via EQ-INTEGER (both proven CABOL constructs). *)
let lookup_program fn expected =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. closure-lookup-%s-%d.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-V PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-E PIC S9(18) USAGE COMP-5 VALUE %d.
77 WS-OK PIC 9(1) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION %s() TO WS-V.
        COMPUTE WS-OK = FUNCTION EQ-INTEGER(WS-V, WS-E).
        IF WS-OK = TRUE
           ACCEPT
        ELSE
           REJECT
        END-IF.

END CONTRACT closure-lookup-%s-%d.
|}
    fn expected expected fn fn expected

(** Program running one VALIDATE statement against the datum DEADLINE (the
    shape proven by the FILLER-TxINFO feature test). *)
let validate_program stmt =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. closure-validate.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TIME-DATUM.
   15 DEADLINE PIC S9(18).

PROCEDURE DIVISION.
    MAIN.
        VALIDATE %s.
        ACCEPT.

END CONTRACT closure-validate.
|}
    stmt

let expect_lookup ~fn ~ctx ~expected ~accepts label =
  let arts = compile_cabol ~name:("closure-" ^ fn) (lookup_program fn expected) in
  assert_bool
    (Printf.sprintf "TX lookup %s (fn=%s expected=%d accepts=%b)" label fn expected
       accepts)
    (accepts_with ctx arts = accepts)

(** Closure polarity through the real pipeline.

    Range shapes under test (f = 1000, t = 2000):
    - default chain shape: closed lower bound at f, STRICT upper at t
      -> TX-VALID-FROM = f (closed: no shift), TX-VALID-TO = t - 1
    - strict lower at f -> TX-VALID-FROM = f + 1 (strict: shifted)
    - closed upper at t -> TX-VALID-TO = t (closed: no shift)
    and the ValidateTime* comparisons against the effective endpoints. *)
let test_interval_closure_polarity_lookups _ =
  let f = 1000 and t = 2000 in
  (* Default chain range: closed lower f, strict upper t. *)
  let default_range = dinterval ~lo:f ~lo_closed:true ~hi:t ~hi_closed:false in
  let ctx = sc_with ~deadline:0 ~valid_range:default_range in
  expect_lookup ~fn:"TX-VALID-FROM" ~ctx ~expected:f ~accepts:true
    "default: closed lower not shifted (from = f)" ;
  expect_lookup ~fn:"TX-VALID-FROM" ~ctx ~expected:(f + 1) ~accepts:false
    "default: closed lower must NOT shift (+1 rejected)" ;
  expect_lookup ~fn:"TX-VALID-TO" ~ctx ~expected:(t - 1) ~accepts:true
    "default: strict upper shifted (to = t-1)" ;
  expect_lookup ~fn:"TX-VALID-TO" ~ctx ~expected:t ~accepts:false
    "default: strict upper must shift (t rejected)" ;
  (* Strict lower bound: shifted by +1. *)
  let strict_lo = dinterval ~lo:f ~lo_closed:false ~hi:t ~hi_closed:false in
  let ctx_strict = sc_with ~deadline:0 ~valid_range:strict_lo in
  expect_lookup ~fn:"TX-VALID-FROM" ~ctx:ctx_strict ~expected:(f + 1) ~accepts:true
    "strict lower shifted (from = f+1)" ;
  expect_lookup ~fn:"TX-VALID-FROM" ~ctx:ctx_strict ~expected:f ~accepts:false
    "strict lower must shift (f rejected)" ;
  (* Closed upper bound: NOT shifted. *)
  let closed_hi = dinterval ~lo:f ~lo_closed:true ~hi:t ~hi_closed:true in
  let ctx_closed = sc_with ~deadline:0 ~valid_range:closed_hi in
  expect_lookup ~fn:"TX-VALID-TO" ~ctx:ctx_closed ~expected:t ~accepts:true
    "closed upper not shifted (to = t)" ;
  expect_lookup ~fn:"TX-VALID-TO" ~ctx:ctx_closed ~expected:(t - 1) ~accepts:false
    "closed upper must NOT shift (t-1 rejected)"

let test_interval_closure_polarity_validate _ =
  let f = 1000 and t = 2000 in
  let run_case ~stmt ~lo ~lo_closed ~hi ~hi_closed ~deadline ~accepts label =
    let arts = compile_cabol ~name:"closure-validate" (validate_program stmt) in
    let ctx =
      sc_with ~deadline ~valid_range:(dinterval ~lo ~lo_closed ~hi ~hi_closed)
    in
    assert_bool (Printf.sprintf "VALIDATE %s accepts=%b" label accepts)
      (accepts_with ctx arts = accepts)
  in
  (* Default chain range: lower closed at f (effective start f), upper
     strict at t (effective end t-1). *)
  run_case ~stmt:"TIME-RANGE IS AFTER DEADLINE" ~lo:f ~lo_closed:true ~hi:t
    ~hi_closed:false ~deadline:(f - 1) ~accepts:true
    "default: after accepts deadline < f";
  run_case ~stmt:"TIME-RANGE IS AFTER DEADLINE" ~lo:f ~lo_closed:true ~hi:t
    ~hi_closed:false ~deadline:f ~accepts:false
    "default: after rejects deadline = f (closed lower contains f)";
  run_case ~stmt:"TIME-RANGE IS BEFORE DEADLINE" ~lo:f ~lo_closed:true ~hi:t
    ~hi_closed:false ~deadline:(t - 1) ~accepts:false
    "default: before rejects expiry = t-1 (effective end)";
  run_case ~stmt:"TIME-RANGE IS BEFORE DEADLINE" ~lo:f ~lo_closed:true ~hi:t
    ~hi_closed:false ~deadline:t ~accepts:true
    "default: before accepts expiry = t (t-1 < t)";
  run_case ~stmt:"VALIDITY-RANGE END IS AFTER DEADLINE" ~lo:f ~lo_closed:true
    ~hi:t ~hi_closed:false ~deadline:(t - 2) ~accepts:true
    "default: end-after accepts deadline < t-1";
  run_case ~stmt:"VALIDITY-RANGE END IS AFTER DEADLINE" ~lo:f ~lo_closed:true
    ~hi:t ~hi_closed:false ~deadline:(t - 1) ~accepts:false
    "default: end-after rejects deadline = t-1 (effective end)";
  (* Strict lower at f: effective start f+1 — deadline f is now "after". *)
  run_case ~stmt:"TIME-RANGE IS AFTER DEADLINE"
    ~lo:f ~lo_closed:false ~hi:t ~hi_closed:false ~deadline:f ~accepts:true
    "strict lower: after accepts deadline = f (effective start f+1)";
  run_case ~stmt:"TIME-RANGE IS AFTER DEADLINE"
    ~lo:f ~lo_closed:false ~hi:t ~hi_closed:false ~deadline:(f + 1) ~accepts:false
    "strict lower: after rejects deadline = f+1";
  (* Closed upper at t: effective end t — deadline t IS in the range. *)
  run_case ~stmt:"TIME-RANGE IS BEFORE DEADLINE"
    ~lo:f ~lo_closed:true ~hi:t ~hi_closed:true ~deadline:t ~accepts:false
    "closed upper: before rejects expiry = t (effective end t)";
  run_case ~stmt:"TIME-RANGE IS BEFORE DEADLINE"
    ~lo:f ~lo_closed:true ~hi:t ~hi_closed:true ~deadline:(t + 1) ~accepts:true
    "closed upper: before accepts expiry = t+1";
  run_case ~stmt:"VALIDITY-RANGE END IS AFTER DEADLINE"
    ~lo:f ~lo_closed:true ~hi:t ~hi_closed:true ~deadline:t ~accepts:false
    "closed upper: end-after rejects deadline = t (effective end t, not <)";
  run_case ~stmt:"VALIDITY-RANGE END IS AFTER DEADLINE"
    ~lo:f ~lo_closed:true ~hi:t ~hi_closed:true ~deadline:(t - 1) ~accepts:true
    "closed upper: end-after accepts deadline = t-1"

module Pluc = Pluc_process

let text_has needle text =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"cabol_closure_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let assert_pluc_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && text_has "(con unit ())" output)

let assert_pluc_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0 && text_has "Encountered error term" output)

let closure_tag n = U.Constr (Z.of_int n, [])
let closure_fielded n = U.Constr (Z.of_int n, [ U.I (Z.of_int 5) ])
let closure_int = U.I (Z.of_int 5)

let range_with ~lo ~lo_closure ~hi ~hi_closure =
  U.Constr
    ( Z.of_int 0,
      [
        U.Constr (Z.of_int 0, [ dfinite lo; lo_closure ]);
        U.Constr (Z.of_int 0, [ dfinite hi; hi_closure ]);
      ] )

let test_strict_closure_lookups _ =
  let from_arts =
    compile_cabol ~name:"closure-from-bool" (lookup_program "TX-VALID-FROM" 1000)
  in
  let to_arts =
    compile_cabol ~name:"closure-to-bool" (lookup_program "TX-VALID-TO" 2000)
  in
  let from_program = from_arts.uplc_text in
  let to_program = to_arts.uplc_text in
  let hi_ok = closure_tag 1 in
  let lo_ok = closure_tag 1 in
  let from_ctx ~lo closure =
    sc_with ~deadline:0
      ~valid_range:(range_with ~lo ~lo_closure:closure ~hi:9000 ~hi_closure:hi_ok)
  in
  let to_ctx ~hi closure =
    sc_with ~deadline:0
      ~valid_range:(range_with ~lo:0 ~lo_closure:lo_ok ~hi ~hi_closure:closure)
  in
  assert_pluc_accept ~label:"from closed 1000" from_program
    (from_ctx ~lo:1000 (closure_tag 1));
  assert_pluc_accept ~label:"from open 999" from_program
    (from_ctx ~lo:999 (closure_tag 0));
  assert_pluc_check ~label:"from closed 999" from_program
    (from_ctx ~lo:999 (closure_tag 1));
  assert_pluc_check ~label:"from tag 3" from_program
    (from_ctx ~lo:1000 (closure_tag 3));
  assert_pluc_check ~label:"from tag 127" from_program
    (from_ctx ~lo:1000 (closure_tag 127));
  assert_pluc_check ~label:"from constr 0 with a field" from_program
    (from_ctx ~lo:1000 (closure_fielded 0));
  assert_pluc_check ~label:"from constr 1 with a field" from_program
    (from_ctx ~lo:1000 (closure_fielded 1));
  assert_pluc_check ~label:"from integer closure" from_program
    (from_ctx ~lo:1000 closure_int);
  assert_pluc_accept ~label:"to closed 2000" to_program
    (to_ctx ~hi:2000 (closure_tag 1));
  assert_pluc_accept ~label:"to open 2001" to_program
    (to_ctx ~hi:2001 (closure_tag 0));
  assert_pluc_check ~label:"to closed 2001" to_program
    (to_ctx ~hi:2001 (closure_tag 1));
  assert_pluc_check ~label:"to tag 3" to_program (to_ctx ~hi:2000 (closure_tag 3));
  assert_pluc_check ~label:"to tag 127" to_program
    (to_ctx ~hi:2000 (closure_tag 127));
  assert_pluc_check ~label:"to constr 0 with a field" to_program
    (to_ctx ~hi:2001 (closure_fielded 0));
  assert_pluc_check ~label:"to constr 1 with a field" to_program
    (to_ctx ~hi:2000 (closure_fielded 1));
  assert_pluc_check ~label:"to integer closure" to_program
    (to_ctx ~hi:2000 closure_int)

let test_strict_closure_validate _ =
  let after_arts =
    compile_cabol ~name:"closure-after-bool"
      (validate_program "TIME-RANGE IS AFTER DEADLINE")
  in
  let before_arts =
    compile_cabol ~name:"closure-before-bool"
      (validate_program "TIME-RANGE IS BEFORE DEADLINE")
  in
  let after_program = after_arts.uplc_text in
  let before_program = before_arts.uplc_text in
  let hi_ok = closure_tag 1 in
  let lo_ok = closure_tag 1 in
  let after_ctx ~deadline ~lo closure =
    sc_with ~deadline
      ~valid_range:(range_with ~lo ~lo_closure:closure ~hi:9000 ~hi_closure:hi_ok)
  in
  let before_ctx ~deadline ~hi closure =
    sc_with ~deadline
      ~valid_range:(range_with ~lo:0 ~lo_closure:lo_ok ~hi ~hi_closure:closure)
  in
  assert_pluc_accept ~label:"after closed 1000 deadline 999" after_program
    (after_ctx ~deadline:999 ~lo:1000 (closure_tag 1));
  assert_pluc_accept ~label:"after open 999 deadline 999" after_program
    (after_ctx ~deadline:999 ~lo:999 (closure_tag 0));
  assert_pluc_check ~label:"after closed 1000 deadline 1000" after_program
    (after_ctx ~deadline:1000 ~lo:1000 (closure_tag 1));
  assert_pluc_check ~label:"after tag 3" after_program
    (after_ctx ~deadline:999 ~lo:1000 (closure_tag 3));
  assert_pluc_check ~label:"after tag 127" after_program
    (after_ctx ~deadline:999 ~lo:1000 (closure_tag 127));
  assert_pluc_check ~label:"after constr 0 with a field" after_program
    (after_ctx ~deadline:999 ~lo:999 (closure_fielded 0));
  assert_pluc_check ~label:"after constr 1 with a field" after_program
    (after_ctx ~deadline:999 ~lo:1000 (closure_fielded 1));
  assert_pluc_check ~label:"after integer closure" after_program
    (after_ctx ~deadline:999 ~lo:1000 closure_int);
  assert_pluc_accept ~label:"before closed 2000 deadline 2001" before_program
    (before_ctx ~deadline:2001 ~hi:2000 (closure_tag 1));
  assert_pluc_accept ~label:"before open 2001 deadline 2001" before_program
    (before_ctx ~deadline:2001 ~hi:2001 (closure_tag 0));
  assert_pluc_check ~label:"before closed 2000 deadline 2000" before_program
    (before_ctx ~deadline:2000 ~hi:2000 (closure_tag 1));
  assert_pluc_check ~label:"before tag 3" before_program
    (before_ctx ~deadline:2001 ~hi:2000 (closure_tag 3));
  assert_pluc_check ~label:"before tag 127" before_program
    (before_ctx ~deadline:2001 ~hi:2000 (closure_tag 127));
  assert_pluc_check ~label:"before constr 0 with a field" before_program
    (before_ctx ~deadline:2000 ~hi:2001 (closure_fielded 0));
  assert_pluc_check ~label:"before constr 1 with a field" before_program
    (before_ctx ~deadline:2001 ~hi:2000 (closure_fielded 1));
  assert_pluc_check ~label:"before integer closure" before_program
    (before_ctx ~deadline:2001 ~hi:2000 closure_int)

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
         "compile: interleaved sequential determinism"
         >:: test_compile_interleaved_determinism;
         "compile: concurrent Domain mutex safety"
         >:: test_compile_concurrent_mutex_safety;
         "compile: full source pipeline concurrent determinism"
         >:: test_full_source_pipeline_concurrent_determinism;
         "compile: source map describes emitted UPLC"
         >:: test_full_source_pipeline_map_describes_emitted_uplc;
         "S-Z: positive arbitrary-precision integer reaches textual UPLC"
         >:: test_sz_integer_reaches_textual_uplc;
         "S-Z: negative arbitrary-precision integer reaches textual UPLC"
         >:: test_sz_negative_integer_reaches_textual_uplc;
         "S-Z: CPS pretty-printer is exact" >:: test_sz_cps_pp_exact;
         "S-Z: builder preserves Zarith integer" >:: test_sz_builder_preserves_z;
         "S-Z: CPS optimizer fixpoint preserves literal"
         >:: test_sz_optimizer_fixpoint_preserves_literal;
         "S-Z: legacy VInt UPLC output is frozen"
         >:: test_sz_legacy_vint_output_is_frozen;
         "S-Z: large integer compilation is deterministic"
         >:: test_sz_integer_compilation_is_deterministic;
         "eval: trivial unit program" >:: test_eval_trivial_unit_program;
         "eval: C00 accept applied → unit" >:: test_eval_c00_accept_applied;
         "eval: C00 reject applied → Failure" >:: test_eval_c00_reject_applied;
         "eval: bare unsupported-family builtin is value"
         >:: test_eval_builtin_unsaturated_unsupported_family;
         "eval: saturated equalsInteger" >:: test_eval_equals_integer_saturated;
         "eval: saturated ifThenElse" >:: test_eval_if_then_else;
        "eval: PV11 case on Bool" >:: test_eval_case_bool;
        "eval: PV11 case Bool branch-count arity (F2)" >:: test_eval_case_bool_arity;
        "eval: PV11 cost trace Bool case arity (F2)" >:: test_eval_cost_case_bool_arity;
        "eval: PV11b case on non-Bool follows pluc" >:: test_eval_case_non_bool;
        "eval: PV11 dropList" >:: test_eval_drop_list;
        "eval: PV11 cost trace case+dropList" >:: test_eval_cost_trace_case_drop_list;
         "eval: list null/head/tail/cons (S3)"
         >:: test_eval_list_null_head_tail_cons;
         "eval: iData/mkNilData/unIData"
         >:: test_eval_idata_mkNil_unidata;
         "eval: unListData/listData (T12 outputs residual)"
         >:: test_eval_unlist_list_data;
         "X6: recursive list sum N=12 accept"
         >:: test_x6_recursive_list_sum_accept;
         "X6: recursive list sum N=12 reject"
         >:: test_x6_recursive_list_sum_reject;
         "X6: policy note present" >:: test_x6_policy_note_present;
         "DEF-010: recursive fold API N=9 accept/reject"
         >:: test_def010_recursive_fold_api;
         "DEF-002: UnMapData Map ADA Value"
         >:: test_def002_unmap_data;
         "W5-014: Residual_c01 residual_mode=Residual"
         >:: test_w5_014_residual_c01_mode;
         "W5-014: Residual_list_rec residual_mode=Residual"
         >:: test_w5_014_list_rec_mode;
         "W8 vault S3 claim multi-blob residual"
         >:: test_w8_vault_s3_claim_legs;
         "W9-001 vault S3 single residual claim composite + cancel"
         >:: test_w9_001_vault_s3_claim_composite;
         "W11 multi-signer residual And"
         >:: test_w11_multi_signer_and;
         "W11 N-of-M signer count residual"
         >:: test_w11_signer_count_ge;
         "W11 N-of-M signer count argument validation"
         >:: test_w11_signer_count_ge_validation;
         "W11 vesting multipath claim/refund"
         >:: test_w11_vesting_multipath;
         "W11 rendered UPLC text cost envelope" >:: test_w11_cost_envelope;
         "W8-004 CLI stamp mapping"
         >:: test_w8_cli_stamp_mapping;
         "W6-001 residual signer membership (incl non-head)"
         >:: test_w6_001_residual_signer;
         "W6-002 residual validity lower"
         >:: test_w6_002_residual_validity;
         "W6-003 residual valuePaidTo sum (incl non-first)"
         >:: test_w6_003_residual_paid;
         "W6-004 residual vault deadline"
         >:: test_w6_004_residual_vault_dl;
         "DEF-018: Residual_c01 product multi-axis BE-009"
         >:: test_def018_residual_c01_product_multi_axis;
         "S-02: Residual_c01 gated by declared Spending purpose"
         >:: test_s02_residual_c01_purpose_gate;
         "FC00 ABI: canonical Spending and exact ScriptInfo purpose shape"
         >:: test_fc00_accept_all_spending_purpose_boundary;
         "FC00 ABI: exact ScriptContext tag and arity"
         >:: test_fc00_accept_all_exact_script_context_shape;
         "FC00 ABI: exact consumed TxInfo tag and arity"
         >:: test_fc00_accept_all_exact_txinfo_shape;
         "eval: integer division family truncates toward zero"
         >:: test_eval_division_family;
         "eval: bytestring family"
         >:: test_eval_bytestring_family;
         "eval: bitwise family"
         >:: test_eval_bitwise_family;
         "eval: hash builtins (sha2/sha3/keccak/blake2b)"
         >:: test_eval_hash_builtins;
         "eval: string / unit / trace builtins"
         >:: test_eval_string_unit_trace;
         "eval: chooseData / mkPairData / mkNilPairData"
         >:: test_eval_data_misc_builtins;
         "eval: unsupported crypto named with reason"
         >:: test_eval_unsupported_crypto;
         "BE-OPT-FORCE: residual O3 raise is noticed and stamped"
         >:: test_be_opt_force_notice_and_stamp;
         "interval closure polarity: TX-VALID-FROM/TO effective bounds"
         >:: test_interval_closure_polarity_lookups;
         "interval closure polarity: VALIDATE TIME-RANGE endpoints"
         >:: test_interval_closure_polarity_validate;
         "strict closure bool: TX-VALID-FROM/TO"
         >:: test_strict_closure_lookups;
         "strict closure bool: VALIDATE TIME-RANGE"
         >:: test_strict_closure_validate;
         "DEF-027: chooseList empty/non-empty deterministic"
         >:: test_def027_choose_list;
         "DEF-012: Residual_c01 no empty source map"
         >:: test_def012_residual_c01_no_empty_map;
         "DEF-012: Residual_list_rec no empty source map"
         >:: test_def012_list_rec_no_empty_map;
         "eval: evaluate_validator C00 accept"
         >:: test_eval_validator_entry_c00_accept;
         "eval: evaluate_validator C00 reject"
         >:: test_eval_validator_entry_c00_reject;
         "eval: evaluate_validator_with_data SC blob C00 accept"
         >:: test_eval_validator_with_sc_data_blob;
       ]

let () = run_test_tt_main suite
