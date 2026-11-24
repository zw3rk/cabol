(* M27 (2026-09-12 defect campaign) — fixture builders out of the public CMI.

   The private [Product_compile] monolith mixed the product route with a
   ~1,500-line teaching-fixture library, all of it re-exported through the
   public [Pascard] CMI. The fixture builders live in the non-installed
   test-support library [pascard_fixture_support] (module
   [Pascard_fixtures]); the host-IR compile entries they call moved in
   lane 88 r26 to the non-installed [pascard_legacy_regression] library
   (module [Host_ir_compile]) when the retired host-IR surface left the
   installed cabol.pascard library. The public CMI shrank accordingly.

   Tests (test law +/−/R):
   + m27_pos_fixtures_still_exercised — the moved fixtures still work end
     to end through the test-only host-IR entries.
   − m27_neg_removed_names_refuse — a client that references a removed
     fixture name against the {e installed} cabol.pascard fails to compile
     (the refusal is the compile failure); the mli census pins the removed
     names as gone from the public interface.
   R reg_M27_public_surface — the public-surface census (mli keeps the
     product surface; the route owner no longer defines the fixtures) plus
     the carve-out pins: the fixture names still consumed by the
     controller-owned family suite ([c01_from_sc_fixture],
     [eval_with_sc_fixture]) still work end to end through the test-only
     [Host_ir_compile] entries (family suite links the test library). *)

open OUnit2

module P = Cabol_pascard.Pascard
module HP = Pascard_legacy_regression.Host_ir_compile

let removed_names =
  [ "always_accept_ast"; "always_reject_ast"; "if_true_accept_ast";
    "require_true_then_accept"; "require_false_rejects"; "lovelace_leq_ok";
    "lovelace_leq_fail"; "require_eq_ok"; "require_eq_fail"; "require_lt_ok";
    "value_leq_ok"; "value_leq_fail"; "param_ctx_mentioned_ast";
    "require_redeemer_tag_ast"; "require_own_ref_index_ast";
    "require_eq_var_ok"; "vesting_refund_ast"; "minting_policy_c06_ast";
    "multi_sig_threshold_c02_ast"; "schema_purpose_lock_c03_ast";
    "c01_sc_data_only_ast"; "eval_with_sc_fixture_data";
    "eval_with_sc_data_project"; "eval_residual_use_sc_data";
    "eval_residual_project_redeemer"; "eval_residual_project_deadline";
    "eval_residual_project_redeemer_and_deadline";
    "eval_residual_project_lovelace";
    "compile_residual_project_output_lovelace";
    "eval_residual_project_output_lovelace"; "eval_c06_residual_sc_data";
    "eval_residual_project_constr_field"; "eval_residual_project_claim_amount";
    "eval_residual_claim_refund_multipath";
    "eval_residual_nulllist_termination";
    (* Lane 88 r26: retired host-IR entries, gone from the public mli. *)
    "compile_program"; "compile_program_with_source";
    "compile_program_with_source_located"; "with_sc_fixture";
    "fixture_residual_warning_code"; "has_fixture_residual_warning";
    "project_sc_data_int_bindings"; "c01_from_sc_fixture";
    "eval_with_sc_fixture"; "compile_surface_recursive_sum";
    "eval_surface_recursive_sum" ]

(* Lane 88 r26: the host-IR compile/fixture entries left the public
   interface with the retired surface (they live on in the test-only
   [Host_ir_compile]); the mli keeps the locked product surface. *)
let kept_names =
  [ "compile_source"; "check_source"; "check_file"; "compile_file";
    "residual_project_three_axes_cps";
    "compile_residual_project_three_axes"; "eval_residual_project_three_axes";
    "eval_c01_residual_sc_data"; "pluc_costs"; "cost_report_json";
    "blueprint_stub_json"; "blueprint_json" ]

let mli_text =
  match Sys.getenv_opt "PASCARD_M27_MLI" with
  | Some p when Sys.file_exists p -> (
      let ic = open_in_bin p in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic)))
  | Some p -> failwith ("PASCARD_M27_MLI set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_M27_MLI unset — run via @test/pascard/runtest (injected \
         test stanza)"

let impl_text =
  match Sys.getenv_opt "PASCARD_M27_IMPL" with
  | Some p when Sys.file_exists p -> (
      let ic = open_in_bin p in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic)))
  | Some p -> failwith ("PASCARD_M27_IMPL set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_M27_IMPL unset — run via @test/pascard/runtest (injected \
         test stanza)"

let contains_word ~word text =
  let n = String.length word in
  let is_word_char c =
    match c with
    | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
    | _ -> false
  in
  let rec go i =
    if i + n > String.length text then false
    else if String.sub text i n = word then
      let before_ok =
        i = 0 || (not (is_word_char text.[i - 1]))
      in
      let j = i + n in
      let after_ok = j >= String.length text || (not (is_word_char text.[j])) in
      (before_ok && after_ok) || go (i + 1)
    else go (i + 1)
  in
  go 0

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let install_pascard_lib =
  Filename.concat project_root "_build/install/default/lib/cabol/pascard"

let install_root = Filename.concat project_root "_build/install/default/lib"

(* Compile [src] with ocamlfind against the installed package only.
   Returns (exit_code, combined_output). *)
let ocamlfind_compile ~src ~out_exe =
  let stdout_path = Filename.temp_file "m27_probe_out_" ".txt" in
  let stderr_path = Filename.temp_file "m27_probe_err_" ".txt" in
  let findlib_path_file = Filename.temp_file "m27_probe_findlib_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path; findlib_path_file ])
    (fun () ->
      ignore
        (Sys.command
           (Printf.sprintf "ocamlfind printconf path > %s 2>/dev/null"
              (Filename.quote findlib_path_file)));
      let ic = open_in findlib_path_file in
      let findlib_path =
        let rec loop acc =
          match input_line ic with
          | line -> loop (line :: acc)
          | exception End_of_file -> List.rev acc
        in
        String.concat ":" (loop [])
      in
      close_in ic;
      let status =
        Sys.command
          (Printf.sprintf
             "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.pascard \
              -linkpkg -o %s %s >%s 2>%s"
             (Filename.quote install_root)
             (Filename.quote (String.trim findlib_path))
             (Filename.quote out_exe) (Filename.quote src)
             (Filename.quote stdout_path)
             (Filename.quote stderr_path))
      in
      let read path =
        let ic = open_in_bin path in
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      (status, read stdout_path ^ read stderr_path))

let test_m27_pos_fixtures_still_exercised _ =
  let prog = Pascard_fixtures.always_accept_ast () in
  let out = HP.compile_program prog in
  (match out.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "fixture compile lost artifacts"
  | Some _ ->
      assert_bool "fixture compile has no error diagnostics"
        (not
           (Cabol_backend.Diagnostic.has_error
              out.Cabol_backend.Compile.diagnostics)));
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out2, _ev = Pascard_fixtures.eval_residual_use_sc_data fx in
  assert_bool "residual fixture compiles"
    (match out2.Cabol_backend.Compile.artifacts with
    | Some _ -> true
    | None -> false)

let m27_neg_census () =
  List.iter
    (fun n ->
      assert_bool
        (Printf.sprintf "mli must not advertise val %s" n)
        (not (contains_word ~word:("val " ^ n) mli_text)))
    removed_names

let m27_neg_installed_probe () =
  let src = Filename.temp_file "m27_removed_client_" ".ml" in
  let oc = open_out_bin src in
  output_string oc
    {|let () =
  let _f = Cabol_pascard.Pascard.always_accept_ast in
  Printf.printf "unreachable\n"
|};
  close_out oc;
  let out_exe = Filename.temp_file "m27_removed_client_" ".exe" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ src; out_exe ])
    (fun () ->
      let status, output = ocamlfind_compile ~src ~out_exe in
      match status with
      | 0 ->
          assert_failure
            "removed fixture name still compiles against installed CMI"
      | _ ->
          assert_bool
            ("refusal should name the removed value, got: " ^ output)
            (contains_word ~word:"always_accept_ast" output))

let test_m27_neg_removed_names_refuse _ =
  m27_neg_census ();
  (* Installed-CMI refusal: when the install tree is present (this lane's
     documented environmental gate, same as the installed-client probes),
     compiling a client that references a removed name must FAIL. *)
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_pascard_lib "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  m27_neg_installed_probe ()

let test_reg_M27_public_surface _ =
  List.iter
    (fun n ->
      assert_bool
        (Printf.sprintf "mli must keep val %s" n)
        (contains_word ~word:("val " ^ n) mli_text))
    kept_names;
  List.iter
    (fun n ->
      assert_bool
        (Printf.sprintf "route owner must not define %s" n)
        (not (contains_word ~word:("let " ^ n) impl_text)))
    [ "always_accept_ast"; "vesting_refund_ast";
      "eval_residual_nulllist_termination";
      "compile_residual_project_output_lovelace" ];
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let prog = HP.c01_from_sc_fixture fx in
  let out, _ev = HP.eval_with_sc_fixture fx prog in
  assert_bool "test-only host-IR fixture still compiles"
    (match out.Cabol_backend.Compile.artifacts with
    | Some _ -> true
    | None -> false)

let () =
  run_test_tt_main
    ("test-m27-fixture-cmi"
    >::: [
           "m27_pos_fixtures_still_exercised"
           >:: test_m27_pos_fixtures_still_exercised;
           "m27_neg_removed_names_refuse" >:: test_m27_neg_removed_names_refuse;
           "reg_M27_public_surface" >:: test_reg_M27_public_surface;
         ])
