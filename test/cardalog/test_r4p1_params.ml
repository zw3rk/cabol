(* R4-P1 lane L (residual-closure 2026-10-05) — the CLG-28 cardalog
   parameter spelling on the SUB-PARAM-1 seam.

   Every semantic claim here is evaluated at VALUE LEVEL through the real
   compile invocation (Surface.compile → Relcore.compile_residual_param_
   threshold → Compile.compile_from_cps → Apply_params) and the in-tree
   reference evaluator (Eval_reference): the sidecar value IS the applied
   instance's comparison bound, so flipping the deployment value flips the
   verdict. The CLI claims run through
   Cardalog_tooling.compile_bounded_auth_structured — the exact entry
   cardalog_main calls — asserting the located BE-PARAM-* codes and the
   route-boundary refusals. The locked-surface claims run through
   Locked_surface.check_program (the base `cardalog check` route's own
   checker).

   Shared law: SUB-PARAM-1 (STYLE-GUIDE.md) — leading binders, sidecar-only
   values, applied-instance-only deployable, hash-after-apply, DATA ONLY,
   FAM-2 unchanged. Register: CLG-28 (proposed). *)

open OUnit2

module B = Cabol_backend
module A = Cabol_backend.Apply_params
module T = Cabol_cardalog.Cardalog_tooling

(* ------------------------------------------------------------------ *)
(* Sources and helpers                                                 *)

let param_src = "payment(10).\npayment(20).\nPARAM min_total/1.\n"

let fixed_src = "payment(10).\npayment(20).\nTHRESHOLD 25.\n"

let declared_param_names source =
  match Cabol_cardalog.Surface.parse source with
  | Ok prog ->
      List.filter_map
        (function Cabol_cardalog.Surface.Param { name; _ } -> Some name | _ -> None)
        prog
  | Error e -> assert_failure (Cabol_cardalog.Surface.parse_error_message e)

let write_temp prefix contents =
  let path = Filename.temp_file prefix ".tmp" in
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc;
  path

let delete_temp path =
  try Sys.remove path with Sys_error _ -> ()

let read_whole path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic;
  s

(* Bind a real sidecar FILE through the substrate contract, exactly as the
   CLI edge does. *)
let bind_sidecar declared json =
  let path = write_temp "r4p1l_sidecar_" json in
  let text = read_whole path in
  let result = A.parse_and_bind ~declared ~path ~text in
  delete_temp path;
  match result with
  | Ok params -> params
  | Error diagnostics ->
      assert_failure
        ("sidecar bind failed: "
        ^ String.concat "; "
            (List.map B.Diagnostic.to_string diagnostics))

let compile_param_program ?json () =
  let declared = declared_param_names param_src in
  let params =
    match json with
    | Some json -> bind_sidecar declared json
    | None -> []
  in
  Cabol_cardalog.Surface.compile ~name:"r4p1l-params-test" ~script_params:params
    param_src

let artifact_of outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        ("compile produced no artifact: "
        ^ String.concat "; "
            (List.map B.Diagnostic.to_string outcome.Cabol_backend.Compile.diagnostics))

let diagnostic_codes outcome =
  List.map (fun (d : B.Diagnostic.t) -> d.code) outcome.Cabol_backend.Compile.diagnostics

let has_code outcome code = List.mem code (diagnostic_codes outcome)

let contains_substring haystack needle =
  let n = String.length needle and m = String.length haystack in
  let rec go i =
    i + n <= m && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let uplc_int n = Cabol_uplc.Uplc_ast.I (Z.of_int n)

(* ------------------------------------------------------------------ *)
(* 1. Applied-instance value semantics (the carrier)                   *)

let sidecar_25 = {|{"params":[{"name":"min_total","data":"1819"}]}|}

let sidecar_31 = {|{"params":[{"name":"min_total","data":"181f"}]}|}

let compile_applied_25 () =
  artifact_of (compile_param_program ~json:sidecar_25 ())

let test_applied_instance_accepts_deployed_threshold _ =
  (* min_total = 25 (CBOR 0x1819): sum 10+20 = 30 >= 25 -> accept. *)
  let applied = compile_applied_25 () in
  match B.Eval_reference.evaluate_validator applied with
  | B.Eval_reference.Success _ -> ()
  | B.Eval_reference.Failure message ->
      assert_failure ("applied instance at min_total=25 must accept: " ^ message)
  | B.Eval_reference.Unsupported message ->
      assert_failure ("reference evaluator unsupported: " ^ message)

let test_applied_instance_rejects_other_threshold _ =
  (* min_total = 31 (CBOR 0x181f): sum 30 < 31 -> reject. The SAME program,
     a DIFFERENT deployment value decides the opposite verdict. The
     evaluator collapses error halts to "error term" (eval_reference.ml
     Step_fail); the located rejection message lives in the artifact. *)
  let applied = artifact_of (compile_param_program ~json:sidecar_31 ()) in
  assert_bool "the applied instance differs from the 25-instance"
    (applied.B.Backend_artifacts.uplc_text
     <> (compile_applied_25 ()).B.Backend_artifacts.uplc_text);
  match B.Eval_reference.evaluate_validator applied with
  | B.Eval_reference.Failure _ -> ()
  | B.Eval_reference.Success _ ->
      assert_failure "min_total=31 must reject (sum 30 < 31)"
  | B.Eval_reference.Unsupported message ->
      assert_failure ("reference evaluator unsupported: " ^ message)

let test_binder_order_law_be_param_binder _ =
  (* A caller-supplied declaration naming a DIFFERENT parameter than the
     program's leading binder reaches Compile's binder-order law and is
     refused BE-PARAM-BINDER (defense-in-depth; the CLI edge binds names
     from the same parse, so it can never hit this). *)
  let params =
    [ { B.Backend_config.sp_name = "other_name";
        B.Backend_config.sp_data = Some (uplc_int 25) } ]
  in
  let outcome =
    Cabol_cardalog.Surface.compile ~name:"r4p1l-binder-order" ~script_params:params
      param_src
  in
  assert_bool "expected BE-PARAM-BINDER" (has_code outcome "BE-PARAM-BINDER");
  assert_bool "binder refusal leaves no artifact"
    (outcome.Cabol_backend.Compile.artifacts = None)

(* ------------------------------------------------------------------ *)
(* 2. Audit form (declared, unvalued)                                  *)

let test_declared_unvalued_compiles_audit_form _ =
  let outcome = compile_param_program () in
  let arts = artifact_of outcome in
  assert_bool "audit compile carries the BE-PARAM-AUDIT warning"
    (has_code outcome "BE-PARAM-AUDIT");
  let info =
    match arts.B.Backend_artifacts.script_params_info with
    | Some info -> info
    | None -> assert_failure "audit artifact must stamp script_params_info"
  in
  assert_equal ~msg:"audit mode" "audit"
    (B.Backend_artifacts.string_of_params_mode info.B.Backend_artifacts.params_mode);
  assert_equal ~msg:"audit names" [ "min_total" ]
    info.B.Backend_artifacts.params_names;
  (* The audit artifact keeps the curried form: the leading parameter binder
     is still there (the applied instance has only ctx). *)
  assert_bool "audit form keeps the curried parameter binder"
    (contains_substring arts.B.Backend_artifacts.uplc_text "lam min_total")

(* ------------------------------------------------------------------ *)
(* 3. Determinism + hash-after-apply                                   *)

let golden_dir =
  match Sys.getenv_opt "CABOL_R4P1L_GOLDEN_DIR" with
  | Some dir -> dir
  | None -> "../golden/params"

let read_golden name = read_whole (Filename.concat golden_dir name)

let write_golden name content =
  let path = Filename.concat golden_dir name in
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc;
  ignore path

let update_goldens = Sys.getenv_opt "CABOL_R4P1L_GOLDEN_UPDATE" <> None

let test_determinism_same_sidecar_byte_identical _ =
  let a = compile_applied_25 () and b = compile_applied_25 () in
  assert_equal ~msg:"applied instance is byte-identical for the same sidecar"
    a.B.Backend_artifacts.uplc_text b.B.Backend_artifacts.uplc_text;
  assert_equal ~msg:"build fingerprint (hash-after-apply) is stable"
    a.B.Backend_artifacts.build_fingerprint b.B.Backend_artifacts.build_fingerprint;
  let info = Option.get a.B.Backend_artifacts.script_params_info in
  let info_b = Option.get b.B.Backend_artifacts.script_params_info in
  assert_equal ~msg:"params digest is stable"
    info.B.Backend_artifacts.params_digest info_b.B.Backend_artifacts.params_digest;
  assert_equal ~msg:"applied mode" "applied"
    (B.Backend_artifacts.string_of_params_mode info.B.Backend_artifacts.params_mode)

let test_different_value_different_hashes _ =
  let a = artifact_of (compile_param_program ~json:sidecar_25 ()) in
  let b = artifact_of (compile_param_program ~json:sidecar_31 ()) in
  assert_bool "different sidecar values change the applied instance bytes"
    (a.B.Backend_artifacts.uplc_text <> b.B.Backend_artifacts.uplc_text);
  assert_bool "different sidecar values change the deployment hash"
    (a.B.Backend_artifacts.build_fingerprint <> b.B.Backend_artifacts.build_fingerprint);
  let da =
    (Option.get a.B.Backend_artifacts.script_params_info).B.Backend_artifacts.params_digest
  in
  let db =
    (Option.get b.B.Backend_artifacts.script_params_info).B.Backend_artifacts.params_digest
  in
  assert_bool "different sidecar values change the params digest" (da <> db)

let test_committed_golden_instance _ =
  let applied = compile_applied_25 () in
  if update_goldens then (
    write_golden "cardalog_min_total_25.uplc" applied.B.Backend_artifacts.uplc_text;
    write_golden "cardalog_min_total_25.sidecar.json" sidecar_25)
  else
    assert_equal ~msg:"committed golden applied instance (cross-run bytes)"
      (read_golden "cardalog_min_total_25.uplc")
      applied.B.Backend_artifacts.uplc_text

let test_golden_sidecar_binds_to_the_committed_instance _ =
  (* The committed sidecar IS the deployment input of the committed golden:
     bind it from its own file text and recompile. *)
  let sidecar_text = read_golden "cardalog_min_total_25.sidecar.json" in
  let params = bind_sidecar (declared_param_names param_src) sidecar_text in
  let outcome =
    Cabol_cardalog.Surface.compile ~name:"r4p1l-golden-rebind" ~script_params:params
      param_src
  in
  let arts = artifact_of outcome in
  assert_equal ~msg:"rebinding the committed sidecar reproduces the golden bytes"
    (read_golden "cardalog_min_total_25.uplc") arts.B.Backend_artifacts.uplc_text

(* ------------------------------------------------------------------ *)
(* 4. Envelope + additive-only                                         *)

let test_envelope_records_digest_and_names _ =
  let applied = compile_applied_25 () in
  let info = Option.get applied.B.Backend_artifacts.script_params_info in
  assert_equal ~msg:"envelope names" [ "min_total" ]
    info.B.Backend_artifacts.params_names;
  let params = bind_sidecar [ "min_total" ] sidecar_25 in
  assert_equal ~msg:"envelope digest = Apply_params.digest of the bound values"
    (A.digest params) info.B.Backend_artifacts.params_digest

let test_additive_only_no_param_program_unchanged _ =
  (* A program without PARAM compiles byte-identically whether the caller
     passes script_params explicitly or not. *)
  let without = Cabol_cardalog.Surface.compile ~name:"r4p1l-additive" fixed_src in
  let with_empty =
    Cabol_cardalog.Surface.compile ~name:"r4p1l-additive" ~script_params:[] fixed_src
  in
  let a = artifact_of without and b = artifact_of with_empty in
  assert_equal a.B.Backend_artifacts.uplc_text b.B.Backend_artifacts.uplc_text;
  assert_bool "no params -> no script_params_info"
    (b.B.Backend_artifacts.script_params_info = None)

let test_fixed_threshold_policy_unchanged _ =
  let prog =
    match Cabol_cardalog.Surface.parse fixed_src with
    | Ok prog -> prog
    | Error e -> assert_failure (Cabol_cardalog.Surface.parse_error_message e)
  in
  match Cabol_cardalog.Surface.resolve prog with
  | Ok policy ->
      assert_equal ~msg:"fixed threshold resolves as before" 25
        policy.Cabol_cardalog.Surface.threshold;
      assert_bool "fixed threshold has no param"
        (policy.Cabol_cardalog.Surface.threshold_param = None)
  | Error e -> assert_failure (Cabol_cardalog.Surface.parse_error_message e)

(* ------------------------------------------------------------------ *)
(* 5. Located spelling refusals                                        *)

let parse_err src =
  match Cabol_cardalog.Surface.parse src with
  | Error e -> e
  | Ok _ -> assert_failure ("expected a parse refusal: " ^ src)

let compile_err ~label src =
  try
    let _ = Cabol_cardalog.Surface.compile ~name:label src in
    assert_failure ("expected a compile refusal: " ^ src)
  with Invalid_argument message -> message

let test_param_arity_must_be_one _ =
  let e = parse_err "payment(10).\nPARAM pair/2.\n" in
  assert_bool "unary law names the arity"
    (contains_substring e.Cabol_cardalog.Surface.msg "unary");
  assert_equal ~msg:"located at the PARAM line" 2 e.Cabol_cardalog.Surface.line

let test_param_name_must_be_valid _ =
  let e = parse_err "payment(10).\nPARAM 9bad/1.\n" in
  assert_bool "invalid name refused"
    (contains_substring e.Cabol_cardalog.Surface.msg "invalid parameter name")

let test_duplicate_param_refused _ =
  let msg =
    compile_err ~label:"r4p1l-dup-param"
      "payment(10).\nPARAM min_total/1.\nPARAM other/1.\n"
  in
  assert_bool "second param refused (the route consumes exactly one)"
    (contains_substring msg "exactly one declared parameter")

let test_param_threshold_conflict_refused _ =
  let msg =
    compile_err ~label:"r4p1l-param-thr"
      "payment(10).\nTHRESHOLD 25.\nPARAM min_total/1.\n"
  in
  assert_bool "two bounds refuse" (contains_substring msg "conflicts with")

let test_param_forbid_conflict_refused _ =
  let msg =
    compile_err ~label:"r4p1l-param-forbid"
      "payment(10).\nFORBID payment.\nPARAM min_total/1.\n"
  in
  assert_bool "param + FORBID refuse" (contains_substring msg "conflicts with")

let test_param_rule_conflict_refused _ =
  let msg =
    compile_err ~label:"r4p1l-param-rule"
      "payment(10).\nRULE ok(X) :- payment(X).\nTHRESHOLD 5.\nPARAM min_total/1.\n"
  in
  assert_bool "param + RULE refuse" (contains_substring msg "conflicts with")

let test_param_needs_a_predicate _ =
  (* A PARAM-bound program still needs the sum relation (FACT/PREDICATE). *)
  let msg = compile_err ~label:"r4p1l-param-nofact" "PARAM min_total/1.\n" in
  assert_bool "no-relation refusal kept" (contains_substring msg "no predicate")

let test_data_only_channel_carries_data _ =
  (* DATA ONLY: the sidecar channel carries Plutus Data, not host
     integers. The integer value binds and is substituted into the
     applied instance as a [con data] constant. (A bytes value no longer
     compiles: see the BE-PARAM-TYPE test below.) *)
  let params =
    bind_sidecar [ "min_total" ] {|{"params":[{"name":"min_total","data":"1819"}]}|}
  in
  let outcome =
    Cabol_cardalog.Surface.compile ~name:"r4p1l-data-only" ~script_params:params
      param_src
  in
  let arts = artifact_of outcome in
  assert_bool "integer Data value substituted into the instance"
    (contains_substring arts.B.Backend_artifacts.uplc_text "con data")

(* Ruling of 2026-10-13: CardaLog reads every parameter as an integer
   (PLte (unIData param) sum), so a bound value that is not integer Data is
   BE-PARAM-TYPE and no artifact. This seam receives already-bound values,
   so the diagnostic carries no sidecar location. *)
let test_non_integer_value_is_refused _ =
  List.iter
    (fun (what, hex, described) ->
      let params =
        bind_sidecar [ "min_total" ]
          (Printf.sprintf {|{"params":[{"name":"min_total","data":"%s"}]}|} hex)
      in
      let outcome =
        Cabol_cardalog.Surface.compile ~name:"r4p1l-param-type"
          ~script_params:params param_src
      in
      assert_bool (what ^ ": no artifact") (outcome.B.Compile.artifacts = None);
      match outcome.B.Compile.diagnostics with
      | [ d ] ->
          assert_equal ~msg:(what ^ ": code") "BE-PARAM-TYPE"
            d.B.Diagnostic.code ~printer:(fun s -> s);
          assert_equal ~msg:(what ^ ": message")
            (Printf.sprintf
               "parameter 'min_total' must be an integer (CardaLog reads \
                every parameter as an integer), but the sidecar value is %s"
               described)
            d.B.Diagnostic.message ~printer:(fun s -> s)
      | ds ->
          assert_failure
            (Printf.sprintf "%s: expected one error, got %d" what
               (List.length ds)))
    [ ("bytes", "4100", "a byte string"); ("list", "80", "a list");
      ("map", "a0", "a map") ]

(* ------------------------------------------------------------------ *)
(* 6. CLI surfacing (through Cardalog_tooling.compile_bounded_auth_    *)
(*    structured — the exact entry cardalog_main calls)                *)
(*                                                                     *)
(* Lane 94 r25: the locked_module builder lives in section 7 below;   *)
(* the locked-module constructors the CLI cells need are defined here *)
(* (OCaml compiles top-down) and reused by section 7.                  *)

let locked_module_here ?(param_directive = ":- param(fee_pkh/1).") ?(extra = "") ?(claim =
    "claim(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(d(D))))) :-\n    fee_pkh(Required),\n    tx_signer(TxInfo, Required),\n    D > 0.") name
  =
  Printf.sprintf
    ":- module(%s, [claim/1]).\n:- use_module(cardano_plutus_v3).\n:- plutus(v3).\n:- export_validator(claim/1).\n%s\n%s\n%s\n"
    name param_directive extra claim

(* Lane 94 r25: the locked no-param module the CLI sidecar cells run on
   (probed: cardalog check exits 0). *)
let locked_noparam () =
  locked_module_here "r4p1l_cli_noparam" ~param_directive:""
    ~claim:
      "claim(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-\n\
      \    tx_signer(TxInfo, Key)."

(* ------------------------------------------------------------------ *)

let cli_compile ?params_sidecar ~input_file () =
  match T.compile_bounded_auth_structured ~params_sidecar ~input_file with
  | Ok _ -> None
  | Error failure -> Some failure

let cli_compile_file ?(source = "payment(10).\npayment(20).\n") ?sidecar_json () =
  let input_file = write_temp "r4p1l_cli_src_" source in
  let sidecar = Option.map (write_temp "r4p1l_cli_sidecar_") sidecar_json in
  let result = cli_compile ?params_sidecar:sidecar ~input_file () in
  delete_temp input_file;
  (match sidecar with Some path -> delete_temp path | None -> ());
  result

(* Lane 94 r25 (ADDENDUM 12(3)(7)): the CLI param cells ran on
   non-locked sources, so the retirement gate fired before sidecar
   binding. They now run on locked modules (the sidecar contract is
   route-independent); only the A6 canonical-PARAM cell pins the
   retirement itself. [locked_noparam] is defined after the
   [locked_module] helper below. *)

let test_cli_be_param_arity_for_program_without_params _ =
  match cli_compile_file ~source:(locked_noparam ()) ~sidecar_json:sidecar_25 () with
  | Some failure ->
      assert_equal ~msg:"CLI surfaces BE-PARAM-ARITY" "BE-PARAM-ARITY" failure.code;
      assert_bool "count refusal is final" (failure.phase = T.Phase_parse)
  | None -> assert_failure "expected the CLI compile to refuse the sidecar"

let test_cli_be_param_sidecar_malformed_json _ =
  match cli_compile_file ~source:(locked_noparam ()) ~sidecar_json:"{not json" () with
  | Some failure ->
      assert_equal ~msg:"CLI surfaces BE-PARAM-SIDECAR" "BE-PARAM-SIDECAR" failure.code
  | None -> assert_failure "expected the CLI compile to refuse the malformed sidecar"

let test_cli_be_param_data_bad_cbor _ =
  match
    cli_compile_file ~source:(locked_noparam ())
      ~sidecar_json:{|{"params":[{"name":"x","data":"zz"}]}|} ()
  with
  | Some failure ->
      assert_equal ~msg:"CLI surfaces BE-PARAM-DATA" "BE-PARAM-DATA" failure.code
  | None -> assert_failure "expected the CLI compile to refuse the non-Data value"

let test_cli_be_param_name_unknown_on_compiling_program _ =
  (* The locked no-param module compiles clean (probed: cardalog check
     exit 0); a sidecar entry for a ghost name is refused at the CLI edge. *)
  match
    cli_compile_file
      ~source:(locked_noparam ())
      ~sidecar_json:{|{"params":[{"name":"ghost","data":"01"}]}|}
      ()
  with
  | Some failure ->
      assert_bool
        (Printf.sprintf "expected BE-PARAM-ARITY/NAME, got %s" failure.code)
        (failure.code = "BE-PARAM-ARITY" || failure.code = "BE-PARAM-NAME")
  | None -> assert_failure "expected the CLI compile to refuse the unknown name"

let test_cli_canonical_param_route_refusal _ =
  (* Lane 94 r25: CLOG-CANONICAL-PARAM no longer exists in src/; the old
     PARAM spelling is a non-locked source and retires at 1:1. The A6
     posture itself survives on the locked :- param audit cells. *)
  match cli_compile_file ~source:param_src ~sidecar_json:sidecar_25 () with
  | Some failure ->
      assert_equal ~msg:"retired PARAM spelling code" "CLOG-SURFACE-RETIRED" failure.code;
      assert_equal ~msg:"refusal located at 1:1" 1
        failure.span.Cabol_cardalog.Syntax.start_pos.Cabol_cardalog.Syntax.line;
      assert_bool "no artifact on refusal"
        (failure.phase = T.Phase_parse)
  | None ->
      assert_failure "canonical PARAM sources must not compile through the CLI"

let test_cli_empty_sidecar_is_a_noop _ =
  match
    cli_compile_file ~source:(locked_noparam ()) ~sidecar_json:{|{"params":[]}|} ()
  with
  | None -> ()
  | Some failure ->
      assert_failure ("empty sidecar must be a no-op, got: " ^ failure.code)

(* ------------------------------------------------------------------ *)
(* 7. Locked surface: :- param(name/1). on the check route             *)

(* Lane 94 r25: lifted to section 6 as [locked_module_here] (the CLI
   cells run on locked modules); this alias keeps section 7 unchanged. *)
let locked_module = locked_module_here

let check_module source =
  Cabol_cardalog.Locked_surface.check_program ~filename:"r4p1l-locked.clog" source

let test_locked_check_admits_param_fact _ =
  let source = locked_module "r4p1l_locked_param" in
  match check_module source with
  | Ok summary ->
      assert_equal ~msg:"declared_params in the check summary" [ "fee_pkh/1" ]
        summary.Cabol_cardalog.Locked_surface.declared_params;
      let manifest =
        Cabol_cardalog.Locked_surface.manifest_json ~input_file:"r4p1l-locked.clog"
          ~source summary
      in
      assert_bool "manifest carries declared_params"
        (contains_substring manifest "\"declared_params\":[\"fee_pkh/1\"]")
  | Error error -> assert_failure ("locked param module must check: " ^ error.message)

let test_locked_param_call_binds_variable _ =
  (* fee_pkh(Required) binds Required (an Out reading of the deployment
     value); the call types by use across the file. *)
  match check_module (locked_module "r4p1l_locked_bind") with
  | Ok _ -> ()
  | Error error -> assert_failure ("param call must type by use: " ^ error.message)

let test_locked_param_arity_must_be_unary _ =
  match
    check_module
      (locked_module ~param_directive:":- param(fee/2)." "r4p1l_locked_arity")
  with
  | Ok _ -> assert_failure "non-unary param must refuse"
  | Error error ->
      assert_equal ~msg:"unary law code" "CLOG-LC2-E-PARSE" error.code;
      assert_bool "unary law message" (contains_substring error.message "unary")

let test_locked_param_source_clause_refused _ =
  let source =
    locked_module "r4p1l_locked_clause"
      ~param_directive:":- param(fee/1)."
      ~extra:"fee(42)."
      ~claim:
        "claim(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(d(D))))) :-\n    D > 0.\n"
  in
  match check_module source with
  | Ok _ -> assert_failure "a source clause must not define a deployment fact"
  | Error error ->
      assert_equal ~msg:"deployment-fact clause law" "CLOG-E3023" error.code

let test_locked_param_reserved_relation_refused _ =
  match
    check_module
      (locked_module ~param_directive:":- param(tx_signer/1)." "r4p1l_locked_res")
  with
  | Ok _ -> assert_failure "imported relations cannot be re-declared as params"
  | Error error -> assert_equal ~msg:"reservation law" "CLOG-E3022" error.code

let test_locked_param_duplicate_refused _ =
  let source =
    locked_module "r4p1l_locked_dup"
      ~param_directive:":- param(fee_pkh/1).\n:- param(fee_pkh/1)."
  in
  match check_module source with
  | Ok _ -> assert_failure "duplicate param must refuse"
  | Error error -> assert_equal ~msg:"duplicate param" "CLOG-E3022" error.code

let test_locked_param_predicate_collision_refused _ =
  let source =
    locked_module "r4p1l_locked_coll"
      ~param_directive:
        ":- param(fee_pkh/1).\n:- predicate(fee_pkh/1).\n:- argument(fee_pkh/1, 1, payment_key_hash, in).\n:- determinism(fee_pkh/1, semidet)."
  in
  match check_module source with
  | Ok _ -> assert_failure "param + predicate declaration must collide"
  | Error error ->
      assert_bool
        (Printf.sprintf "expected a directive-class refusal, got %s" error.code)
        (error.code = "CLOG-E3022" || error.code = "CLOG-E3006")

let test_locked_param_module_compiles_on_public_route _ =
  (* ADDENDUM 6(4) (user decision 2026-11-17, lane 91 r9): `:- param(p/n)`
     compiles on the locked route (R4-P1, CLG-28); without a sidecar the
     public route serves the curried audit form. CLG-25 "does not lower"
     is superseded for param modules. *)
  let source =
    locked_module "r4p1l_locked_route_ok"
      ~extra:":- argument(fee_pkh/1, 1, payment_key_hash, out)."
      ~claim:
        "claim(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, \
         just(_D)))) :-\n\
        \    fee_pkh(Required),\n\
        \    tx_signer(TxInfo, Required)."
  in
  let input_file = write_temp "r4p1l_locked_route_ok_" source in
  let result = cli_compile ?params_sidecar:None ~input_file () in
  delete_temp input_file;
  match result with
  | None -> ()
  | Some failure ->
      assert_failure ("locked param module must compile, got: " ^ failure.code)

let test_locked_body_error_surfaces_located _ =
  (* The r4p1l_locked_route fixture calls the undeclared `d/1`: the public
     route lowers locked modules now, so the body error surfaces located
     (CLOG-E3103) instead of the old CLOG-LOCKED-ROUTE boundary. *)
  let input_file =
    write_temp "r4p1l_locked_route_" (locked_module "r4p1l_locked_route")
  in
  let result = cli_compile ?params_sidecar:None ~input_file () in
  delete_temp input_file;
  match result with
  | Some failure ->
      assert_equal ~msg:"locked body error surfaces" "CLOG-E3103" failure.code
  | None -> assert_failure "undeclared d/1 must refuse"

(* ------------------------------------------------------------------ *)

let suite =
  "R4P1L cardalog parameter spelling (CLG-28, SUB-PARAM-1)"
  >::: [
         "applied instance accepts at the deployed threshold"
         >:: test_applied_instance_accepts_deployed_threshold;
         "applied instance rejects another deployed threshold"
         >:: test_applied_instance_rejects_other_threshold;
         "binder-order law refuses a mismatched declaration (BE-PARAM-BINDER)"
         >:: test_binder_order_law_be_param_binder;
         "declared-unvalued compiles the curried audit form + BE-PARAM-AUDIT"
         >:: test_declared_unvalued_compiles_audit_form;
         "same sidecar = byte-identical applied artifact (determinism)"
         >:: test_determinism_same_sidecar_byte_identical;
         "different sidecar = different instance, deployment hash, digest"
         >:: test_different_value_different_hashes;
         "committed golden applied instance (cross-run bytes)"
         >:: test_committed_golden_instance;
         "rebinding the committed sidecar reproduces the golden bytes"
         >:: test_golden_sidecar_binds_to_the_committed_instance;
         "envelope records names + substrate digest"
         >:: test_envelope_records_digest_and_names;
         "additive-only: no-PARAM program compiles identically"
         >:: test_additive_only_no_param_program_unchanged;
         "fixed THRESHOLD policies resolve unchanged"
         >:: test_fixed_threshold_policy_unchanged;
         "PARAM arity must be one (located)"
         >:: test_param_arity_must_be_one;
         "PARAM name must be a valid identifier (located)"
         >:: test_param_name_must_be_valid;
         "second PARAM refused (one slot)"
         >:: test_duplicate_param_refused;
         "PARAM + THRESHOLD conflict refused"
         >:: test_param_threshold_conflict_refused;
         "PARAM + FORBID conflict refused"
         >:: test_param_forbid_conflict_refused;
         "PARAM + RULE conflict refused"
         >:: test_param_rule_conflict_refused;
         "PARAM without a relation refuses"
         >:: test_param_needs_a_predicate;
         "DATA ONLY: integer values ride the channel as Data"
         >:: test_data_only_channel_carries_data;
         "a non-integer value is refused (BE-PARAM-TYPE)"
         >:: test_non_integer_value_is_refused;
         "CLI: BE-PARAM-ARITY for a program without declared params"
         >:: test_cli_be_param_arity_for_program_without_params;
         "CLI: BE-PARAM-SIDECAR for malformed JSON"
         >:: test_cli_be_param_sidecar_malformed_json;
         "CLI: BE-PARAM-DATA for non-Data hex"
         >:: test_cli_be_param_data_bad_cbor;
         "CLI: unknown sidecar name refused on a compiling program"
         >:: test_cli_be_param_name_unknown_on_compiling_program;
         "CLI: canonical PARAM sources refuse at the route boundary (A6)"
         >:: test_cli_canonical_param_route_refusal;
         "CLI: empty sidecar is a no-op"
         >:: test_cli_empty_sidecar_is_a_noop;
         "locked: check admits :- param(name/1). + declared_params"
         >:: test_locked_check_admits_param_fact;
         "locked: param call binds its variable (types by use)"
         >:: test_locked_param_call_binds_variable;
         "locked: non-unary param refuses (located)"
         >:: test_locked_param_arity_must_be_unary;
         "locked: a source clause defining a param refuses (CLOG-E3023)"
         >:: test_locked_param_source_clause_refused;
         "locked: imported relation cannot be a param (CLOG-E3022)"
         >:: test_locked_param_reserved_relation_refused;
         "locked: duplicate param refuses (CLOG-E3022)"
         >:: test_locked_param_duplicate_refused;
         "locked: param + predicate declaration collide"
         >:: test_locked_param_predicate_collision_refused;
         "locked: param module compiles on the public route (ADDENDUM 6(4))"
         >:: test_locked_param_module_compiles_on_public_route;
         "locked: body error surfaces located (CLOG-E3103)"
         >:: test_locked_body_error_surfaces_located;
       ]

let () = run_test_tt_main suite
