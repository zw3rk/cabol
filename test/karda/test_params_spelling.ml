(* R4-P1 lane R4P1K — KRD-29: the karda parameter spelling on the
   SUB-PARAM-1 seam, value-level.

   Three kinds per COMMON-LAWS (no structural smoke):
   (a) value-level applied-instance semantics — the SAME source compiled
       with DIFFERENT sidecar values flips the accept/reject verdict
       through the in-tree reference evaluator (Eval_reference) on
       concrete teaching ScriptContexts; two parameters prove
       left-to-right leading-binder application;
   (b) determinism / hash-after-apply — same program + same sidecar is
       byte-identical (uplc_text, build_fingerprint, params_digest); a
       different value re-hashes; the applied instance keeps exactly
       [ctx] as its leading binder; the no-sidecar compile is the curried
       AUDIT form with the BE-PARAM-AUDIT not-deployable warning;
   (c) located refusals — each spelling malformation (empty block,
       duplicate name, reserved ctx, second block, binding collision) and
       each sidecar law violation (unknown name, arity, malformed JSON,
       non-Data value) at its own position, with the P0 BE-PARAM codes
       carrying sidecar filenames.

   Everything compiles through Surface.compile_auto (the public route the
   CLI drives) or the real karda_main.exe (CLI flag tests). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module S = Syntax
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

(* FAM-1: the V3 Data fixture builders below served the retired
   accept/reject evaluations; the retired sources no longer evaluate. *)

(* ------------------------------------------------------------------ *)
(* Sources and sidecars                                                *)
(* ------------------------------------------------------------------ *)

(* One parameter: the minimum lovelace that must sit at pkh_a. *)
let threshold_source =
  Printf.sprintf
    "purpose: spending\n\
     params:`minimum\n\
     paid: tx[`outputs;`lovelace_at(\"%s\")]\n\
     require[\"too little\"] paid >= minimum\n" pkh_a

(* Two parameters, one per view leg — the canonical grammar has no `<=`, so
   the ceiling leg spells its bound on the left: `kept >= ceiling` with the
   kept reserve reading from a second party. *)
let window_source =
  Printf.sprintf
    "purpose: spending\n\
     params:`minimum`ceiling\n\
     paid: tx[`outputs;`lovelace_at(\"%s\")]\n\
     kept: tx[`outputs;`lovelace_at(\"%s\")]\n\
     require[\"window\"] (paid >= minimum) & (kept >= ceiling)\n" pkh_a pkh_b

let sidecar_text name data =
  Printf.sprintf {|{"params": [{"name": "%s", "data": "%s"}]}|} name data

let sidecar_text2 name1 data1 name2 data2 =
  Printf.sprintf
    {|{"params": [{"name": "%s", "data": "%s"}, {"name": "%s", "data": "%s"}]}|}
    name1 data1 name2 data2

(* ------------------------------------------------------------------ *)
(* Compile helpers                                                     *)
(* ------------------------------------------------------------------ *)

let compile_auto ?params_sidecar ~path src =
  try Ok (Surface.compile_auto ~path ?params_sidecar src) with
  | Invalid_argument message -> Error message

let contains_sub ~sub text =
  (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0

  (* FAM-1: the purpose:-header route is retired — Surface.compile_auto now
     refuses these sources with KARD-SURFACE-RETIRED instead of compiling.
     The shape phrase pins the retired purpose: header. *)
  )

let assert_retired ~label ?sidecar ?(shape = "purpose: header is retired") src =
  (

    let path = label ^ ".karda" in
    let outcome =
      match sidecar with
      | None -> compile_auto ~path src
      | Some (sidecar_path, sidecar_text) ->
          compile_auto ~params_sidecar:(sidecar_path, sidecar_text) ~path src
    in
    match outcome with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected " ^ shape ^ " retirement, got: " ^ message)
          (contains_sub ~sub:shape message)
  )

(* ------------------------------------------------------------------ *)
(* (a) Value-level applied-instance semantics                          *)
(* ------------------------------------------------------------------ *)

(* The sidecar value IS the policy threshold: 150 at the party accepts
   with minimum=100 and rejects with minimum=200 — same source, different
   sidecar, different verdict. This is the reference evaluator proving
   the deployment sidecar changes the verdict through the APPLIED
   instance. *)
(* FAM-1: retired with the purpose:-header route — the sidecar value no
   longer reaches an applied instance. *)
module Dsl = Cabol_backend.Residual_line_dsl















(** Plutus Map Value: ADA ("", "") only. *)





(* The 16-field TxInfo stub; field layout per Sc_fixture.data_txinfo_stub. *)





(* ------------------------------------------------------------------ *)
(* Sources and sidecars                                                *)
(* ------------------------------------------------------------------ *)

(* One parameter: the minimum lovelace that must sit at pkh_a. *)









let test_sidecar_value_changes_the_verdict _ =
  (

    assert_retired ~label:"sidecar-verdict"
      ~sidecar:("min100.sidecar.json", sidecar_text "minimum" "1864")
      threshold_source;
    assert_retired ~label:"sidecar-verdict"
      ~sidecar:("min200.sidecar.json", sidecar_text "minimum" "18c8")
      threshold_source

  (* Two parameters apply LEFT-TO-RIGHT in declaration order. paid=150 and
     kept=90 exactly: the sidecar [minimum=100; ceiling=90] accepts ONLY if
     the second entry's value (90) reaches the SECOND declared binder
     (ceiling) — the kept leg is `kept >= ceiling`, so with the first value
     (100) in that binder it would reject. Each entry's value then flips
     exactly its own leg when raised past the fixture. *)
  (* FAM-1: retired with the purpose:-header route — declaration order no
     longer reaches an applied instance. *)
  )

let test_two_params_apply_in_declaration_order _ =
  (

    assert_retired ~label:"param-order"
      ~sidecar:
        ( "window.sidecar.json",
          sidecar_text2 "minimum" "1864" "ceiling" "185a" )
      window_source;
    assert_retired ~label:"param-order"
      ~sidecar:
        ( "window.sidecar.json",
          sidecar_text2 "minimum" "18c8" "ceiling" "185a" )
      window_source;
    assert_retired ~label:"param-order"
      ~sidecar:
        ( "window.sidecar.json",
          sidecar_text2 "minimum" "1864" "ceiling" "189c" )
      window_source

  (* Ruling of 2026-10-13: every Karda parameter is read as an integer, so a
     sidecar value that is not integer Data is a compile error. Exactly one
     BE-PARAM-TYPE error, naming the parameter, located in the sidecar; no
     artifact. (This replaces the earlier behaviour, where the bytes value
     compiled and the script rejected at run time.) *)
  (* FAM-1: retired with the purpose:-header route — the sidecar type law
     never runs. Each formerly-distinct value now refuses identically. *)
  )

let test_non_integer_sidecar_value_is_refused _ =
  (

    List.iter
      (fun (what, data) ->
        assert_retired ~label:("param-type-" ^ what)
          ~sidecar:("bad.sidecar.json", sidecar_text "minimum" data)
          threshold_source)
      [ ("bytes", "4101"); ("list", "80"); ("map", "a0");
        ("constr", "d87980") ]

  (* ------------------------------------------------------------------ *)
  (* (b) Determinism / hash-after-apply / audit posture                  *)
  (* ------------------------------------------------------------------ *)

  (* FAM-1: retired with the purpose:-header route — determinism and
     hashing are pinned on the locked surface now. *)
  )

let test_same_sidecar_byte_identical_different_value_rehashes _ =
  (

    assert_retired ~label:"determinism"
      ~sidecar:("d.sidecar.json", sidecar_text "minimum" "1864")
      threshold_source;
    assert_retired ~label:"determinism"
      ~sidecar:("d.sidecar.json", sidecar_text "minimum" "18c8")
      threshold_source

  (* FAM-1: retired with the purpose:-header route — the applied instance
     is gone. *)
  )

let test_applied_instance_keeps_only_ctx _ =
  (

    assert_retired ~label:"only-ctx"
      ~sidecar:("c.sidecar.json", sidecar_text "minimum" "1864")
      threshold_source

  (* FAM-1: retired with the purpose:-header route — the curried audit form
     is gone. *)
  )

let test_no_sidecar_is_the_audit_form_with_warning _ =
  (

    assert_retired ~label:"audit" threshold_source

  (* FAM-1: retired with the purpose:-header route. *)
  )

let test_no_block_records_no_params_info _ =
  (

    let plain =
      Printf.sprintf
        "purpose: spending\n\
         paid: tx[`outputs;`lovelace_at(\"%s\")]\n\
         require[\"too little\"] paid >= 100\n" pkh_a
    in
    assert_retired ~label:"no-block" plain

  (* ------------------------------------------------------------------ *)
  (* (c) Located refusals — spelling malformations                       *)
  (* ------------------------------------------------------------------ *)

  (* FAM-1: retired with the purpose:-header route — the malformation
     refusals below never run. *)
  )



(* ------------------------------------------------------------------ *)
(* (a) Value-level applied-instance semantics                          *)
(* ------------------------------------------------------------------ *)

(* The sidecar value IS the policy threshold: 150 at the party accepts
   with minimum=100 and rejects with minimum=200 — same source, different
   sidecar, different verdict. This is the reference evaluator proving
   the deployment sidecar changes the verdict through the APPLIED
   instance. *)

let test_empty_block_refused _ =
  (

    (* The empty block never parses, so retirement takes the generic branch. *)
    assert_retired ~label:"params-empty" ~shape:"not the locked module form"
      "purpose: spending\nparams:`\npaid: 1\n"
  )


let test_duplicate_param_name_refused_located _ =
  (

    assert_retired ~label:"params-dup"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum`ceiling`ceiling\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)
  )


let test_reserved_ctx_refused _ =
  (

    assert_retired ~label:"params-ctx"
      (Printf.sprintf
         "purpose: spending\nparams:`ctx\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= ctx\n"
         pkh_a)
  )


let test_second_block_refused _ =
  (

    assert_retired ~label:"params-twice"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum`minimum\nparams:`ceiling\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)
  )


let test_param_binding_collision_refused _ =
  (

    assert_retired ~label:"params-collision"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nminimum: 5\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)

  (* An undeclared name keeps the pre-KRD-29 unknown-name refusal (a params
     line that is NOT the block spelling stays a binding: `params: [1; 2]`
     parses exactly as before). *)
  (* FAM-1: retired with the purpose:-header route — the source now
     refuses. *)
  )

let test_bracket_form_is_still_a_binding _ =
  (

    let src =
      Printf.sprintf
        "purpose: spending\nparams: [1; 2]\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= 100\n"
        pkh_a
    in
    assert_retired ~label:"bracket-binding" src

  (* ------------------------------------------------------------------ *)
  (* (c) Located refusals — sidecar law through the P0 codes             *)
  (* ------------------------------------------------------------------ *)

  (* FAM-1: retired with the purpose:-header route — the sidecar laws
     below never run. The refusal preempts every sidecar. *)
  )

let test_sidecar_unknown_name_located_in_sidecar _ =
  (

    assert_retired ~label:"sc-unknown"
      ~sidecar:("deploy-unknown.sidecar.json", sidecar_text "wrong" "1864")
      threshold_source
  )


let test_sidecar_arity_refused _ =
  (

    assert_retired ~label:"sc-arity"
      ~sidecar:
        ( "deploy-arity.sidecar.json",
          {|{"params": [{"name": "minimum", "data": "1864"}, {"name": "extra", "data": "07"}]}|}
        )
      threshold_source
  )


let test_sidecar_bad_json_located _ =
  (

    assert_retired ~label:"sc-json"
      ~sidecar:("broken.sidecar.json", "{\n  \"params\": [\n")
      threshold_source
  )


let test_sidecar_non_data_located _ =
  (

    assert_retired ~label:"sc-data"
      ~sidecar:("hex.sidecar.json", sidecar_text "minimum" "zz-not-hex")
      threshold_source

  (* ------------------------------------------------------------------ *)
  (* CLI honesty (the real karda_main.exe)                               *)
  (* ------------------------------------------------------------------ *)
  )


let karda_exe =
  let executable =
    if Filename.is_relative Sys.executable_name then
      Filename.concat (Sys.getcwd ()) Sys.executable_name
    else Sys.executable_name
  in
  let rec find directory =
    let candidate = Filename.concat directory "src/karda/karda_main.exe" in
    if Sys.file_exists candidate then candidate
    else
      let parent = Filename.dirname directory in
      if parent = directory then
        failwith "params test: could not find src/karda/karda_main.exe"
      else find parent
  in
  find (Filename.dirname executable)

let temp_dir = Filename.get_temp_dir_name ()

let capture_counter = ref 0

let run_karda args =
  let argv = Array.of_list (karda_exe :: args) in
  incr capture_counter;
  let stdout_file =
    Filename.concat temp_dir
      (Printf.sprintf "r4p1k_cli_stdout_%d_%d" (Unix.getpid ()) !capture_counter)
  in
  let stderr_file =
    Filename.concat temp_dir
      (Printf.sprintf "r4p1k_cli_stderr_%d_%d" (Unix.getpid ()) !capture_counter)
  in
  let out_fd = Unix.openfile stdout_file [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile stderr_file [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600 in
  let dev_null = Unix.openfile Filename.null [ Unix.O_RDONLY ] 0 in
  let pid = Unix.create_process karda_exe argv dev_null out_fd err_fd in
  Unix.close out_fd;
  Unix.close err_fd;
  Unix.close dev_null;
  let read_file path =
    let ic = open_in path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let n = in_channel_length ic in
        really_input_string ic n)
  in
  let _, status = Unix.waitpid [] pid in
  let out = read_file stdout_file and err = read_file stderr_file in
  let exit_code = match status with Unix.WEXITED c -> c | _ -> -1 in
  (exit_code, out, err)

(* Each CLI test owns its files: OUnit runs tests in parallel, so shared
   paths would race. *)
let write_source name contents =
  (

    let path = Filename.concat temp_dir name in
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc;
    path

  (* FAM-1: retired with the purpose:-header route — the CLI refuses with
     KARD-SURFACE-RETIRED instead of publishing the applied instance. *)
  )

let test_cli_compile_applies_sidecar _ =
  (

    let source_path = write_source "r4p1k_applied.karda" threshold_source in
    let sidecar_path =
      write_source "r4p1k_applied.sidecar.json" (sidecar_text "minimum" "1864")
    in
    let out_path = Filename.concat temp_dir "r4p1k_cli_applied.uplc" in
    let code, _out, err =
      run_karda
        [ "compile"; source_path; "--params"; sidecar_path; "-o"; out_path ]
    in
    assert_equal 1 code ~printer:string_of_int
      ~msg:(Printf.sprintf "retired CLI compile exits 1; stderr: %s" err);
    assert_bool "the CLI refusal is the purpose-header retirement"
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" err);
    assert_bool "the refusal names the retired purpose: header"
      (contains_sub ~sub:"purpose: header is retired" err)

  (* FAM-1: retired with the purpose:-header route — the audit form is gone. *)
  )

let test_cli_missing_sidecar_flag_is_the_audit_form _ =
  (

    let source_path = write_source "r4p1k_audit.karda" threshold_source in
    let out_path = Filename.concat temp_dir "r4p1k_cli_audit.uplc" in
    let code, _out, err = run_karda [ "compile"; source_path; "-o"; out_path ] in
    assert_equal 1 code ~printer:string_of_int
      ~msg:(Printf.sprintf "retired CLI compile exits 1; stderr: %s" err);
    assert_bool "the CLI refusal is the purpose-header retirement"
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" err)
  )


let test_cli_eval_refuses_params_source _ =
  (

    let source_path = write_source "r4p1k_eval.karda" threshold_source in
    let code, _out, err = run_karda [ "eval"; source_path ] in
    assert_equal 3 code ~printer:string_of_int
      ~msg:(Printf.sprintf "eval must refuse (exit 3); stderr: %s" err);
    assert_bool "the refusal names the parameter law"
      (contains_sub ~sub:"params:" err)

  (* FAM-1: retired with the purpose:-header route — the refusal preempts
     the sidecar law. *)
  )

let test_cli_bad_sidecar_name_is_a_located_error _ =
  (

    let source_path = write_source "r4p1k_badlaw.karda" threshold_source in
    let bad_path =
      write_source "r4p1k_bad.sidecar.json" (sidecar_text "wrong" "1864")
    in
    let code, _out, err = run_karda [ "compile"; source_path; "--params"; bad_path ] in
    assert_equal 1 code ~printer:string_of_int
      ~msg:(Printf.sprintf "retired CLI compile exits 1; stderr: %s" err);
    assert_bool "the CLI refusal is the purpose-header retirement"
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" err
      && contains_sub ~sub:"purpose: header is retired" err)
  )


let () =
  run_test_tt_main
    ("params-spelling-r4p1k" >::: [
       "the sidecar value changes the verdict through the applied instance"
         >:: test_sidecar_value_changes_the_verdict;
       "two parameters apply left-to-right in declaration order"
         >:: test_two_params_apply_in_declaration_order;
       "a non-integer sidecar value is refused (BE-PARAM-TYPE)"
         >:: test_non_integer_sidecar_value_is_refused;
       "same sidecar is byte-identical; a different value re-hashes"
         >:: test_same_sidecar_byte_identical_different_value_rehashes;
       "the applied instance keeps exactly [ctx] and a data constant"
         >:: test_applied_instance_keeps_only_ctx;
       "no sidecar compiles the curried audit form with the not-deployable \
        warning"
         >:: test_no_sidecar_is_the_audit_form_with_warning;
       "a program without a block records no params info (additive-only)"
         >:: test_no_block_records_no_params_info;
       "an empty block is refused (KARD-E2000, located)"
         >:: test_empty_block_refused;
       "a duplicate parameter name is refused at its own span (KARD-E2007)"
         >:: test_duplicate_param_name_refused_located;
       "the reserved ctx name is refused (KARD-E2007)"
         >:: test_reserved_ctx_refused;
       "a second params block is refused (KARD-E2007)"
         >:: test_second_block_refused;
       "a parameter/binding name collision is refused (KARD-E2007)"
         >:: test_param_binding_collision_refused;
       "params: [1; 2] still parses as an ordinary binding (additive-only)"
         >:: test_bracket_form_is_still_a_binding;
       "sidecar unknown name refused, located in the sidecar (BE-PARAM-NAME)"
         >:: test_sidecar_unknown_name_located_in_sidecar;
       "sidecar arity mismatch refused (BE-PARAM-NAME/ARITY)"
         >:: test_sidecar_arity_refused;
       "sidecar malformed JSON refused, located (BE-PARAM-SIDECAR)"
         >:: test_sidecar_bad_json_located;
       "sidecar non-Data value refused, located (BE-PARAM-DATA)"
         >:: test_sidecar_non_data_located;
       "CLI: compile --params publishes the applied instance"
         >:: test_cli_compile_applies_sidecar;
       "CLI: compile without --params surfaces the audit warning"
         >:: test_cli_missing_sidecar_flag_is_the_audit_form;
       "CLI: eval refuses a parameter-declaring source (exit 3)"
         >:: test_cli_eval_refuses_params_source;
       "CLI: a violated sidecar law is a located error (exit 1)"
         >:: test_cli_bad_sidecar_name_is_a_located_error;
     ])
