(* Lane 99 r21 (ADDENDUM 13(6)): R1 always-accept scripts keep compiling,
   with a located compile WARNING [ABAS-W2406]
   "this script accepts every transaction (no purpose declared)".

   The warning fires exactly on the always-accept set: a validator that
   declares no purpose (R1) and whose body reads no context and is
   unconditionally accepting (no REQUIRE, no REJECT on any path) — i.e.
   the shapes the pure route lowers to an argument-ignoring artifact:
   - `VALIDATOR Main` + bare `ACCEPT`
   - the same with an unused `CONTEXT ... AS SCRIPTCONTEXT` declaration
   - the same with `PARAMETER` bindings (curried accept artifact)
   in either TARGET spelling — and the R2 twin: `ANY CONTEXT Ctx` with
   an unconditionally accepting body (lane 99 r25, controller ruling
   under ADDENDUM 15: a purpose-agnostic script whose body accepts
   unconditionally lowers to accept-everything for every well-formed
   ledger transaction, so it warns like R1).
   It fires on `compile`, on `check` and at every -O level; exit stays 0
   and the artifact is byte-identical to the unwarned build. REJECT,
   REQUIRE-guarded (R1 or R2) and purposeful bodies stay silent. *)

open OUnit2

module Cli = Cabol_adabasic.Adabasic_canonical_cli
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Ctx = Ep_purpose_context

let warning_code = "ABAS-W2406"

let warning_text = "this script accepts every transaction (no purpose declared)"

let r1_accept =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let r1_accept_context_decl =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nCONTEXT Ctx AS SCRIPTCONTEXT\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let r1_accept_params =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nPARAMETER X AS INTEGER\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let r1_accept_dotted =
  "CONTRACT T\nTARGET Cardano.PlutusV3\nVALIDATOR Main\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let r1_reject =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nREJECT \"no\"\nEND VALIDATOR\nEND CONTRACT\n"

let r1_require =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nREQUIRE 1 = 1\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let r1_div_literal =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nCOMPUTE B AS Integer = 100 / 2\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let r1_div_param =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nPARAMETER X AS INTEGER\nCOMPUTE B AS Integer = 100 / X\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let r2_accept =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nANY CONTEXT Ctx\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let r2_require =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nANY CONTEXT Ctx\nREQUIRE Ctx.ValidityStart >= 1790000000\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let spending_accept =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let certifying_accept =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main CERTIFYING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let minting_accept =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main MINTING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let compile ~filename source = Cli.compile_source ~filename source

let compile_o1 ~filename source =
  Cli.compile_source_with
    ~requested_optimization:Cabol_common.Optimization_level.O1 ~filename
    source

let warnings outcome =
  List.filter
    (fun (d : Diagnostic.t) ->
      d.Diagnostic.severity = Diagnostic.Warning
      && String.equal d.Diagnostic.code warning_code)
    outcome.Compile.diagnostics

let assert_warns ~label ~filename ~line ~column source =
  let check level outcome =
    (match outcome.Compile.artifacts with
    | None ->
        assert_failure
          (label ^ " " ^ level ^ ": expected an artifact, diagnostics: "
          ^ String.concat "; "
              (List.map Diagnostic.to_string outcome.Compile.diagnostics))
    | Some _ -> ());
    (match warnings outcome with
    | [ warning ] ->
        assert_equal ~msg:(label ^ " " ^ level ^ ": text")
          ~printer:(fun x -> x) warning_text warning.Diagnostic.message;
        (match warning.Diagnostic.primary with
        | None -> assert_failure (label ^ " " ^ level ^ ": unlocated warning")
        | Some loc ->
            assert_equal ~msg:(label ^ " " ^ level ^ ": file")
              ~printer:(fun x -> x) filename loc.Diagnostic.filename;
            assert_equal ~msg:(label ^ " " ^ level ^ ": line")
              ~printer:string_of_int line loc.Diagnostic.line_start;
            assert_equal ~msg:(label ^ " " ^ level ^ ": column")
              ~printer:string_of_int column loc.Diagnostic.col_start)
    | _ ->
        assert_failure
          (label ^ " " ^ level ^ ": expected exactly one " ^ warning_code))
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

let assert_silent ~label ~filename source =
  let check level outcome =
    assert_equal ~msg:(label ^ " " ^ level ^ ": no " ^ warning_code)
      ~printer:string_of_int 0
      (List.length (warnings outcome))
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

let test_bare_accept_warns _ =
  assert_warns ~label:"bare ACCEPT" ~filename:"r21.abas" ~line:3 ~column:1
    r1_accept

let test_context_decl_warns _ =
  assert_warns ~label:"unused CONTEXT" ~filename:"r21.abas" ~line:3 ~column:1
    r1_accept_context_decl

let test_params_warn _ =
  assert_warns ~label:"PARAMETER ACCEPT" ~filename:"r21.abas" ~line:3
    ~column:1 r1_accept_params

let test_dotted_target_warns _ =
  assert_warns ~label:"dotted TARGET" ~filename:"r21.abas" ~line:3 ~column:1
    r1_accept_dotted

let test_reject_silent _ =
  (* Compiles (always rejects) but never accepts: no warning. *)
  let outcome = compile ~filename:"r21.abas" r1_reject in
  (match outcome.Compile.artifacts with
  | None -> assert_failure "REJECT body did not compile"
  | Some _ -> ());
  assert_silent ~label:"REJECT" ~filename:"r21.abas" r1_reject

let test_require_silent _ =
  assert_silent ~label:"REQUIRE ACCEPT" ~filename:"r21.abas" r1_require

let test_div_literal_warns _ =
  (* Total pure binding: still accepts every transaction. *)
  assert_warns ~label:"literal division" ~filename:"r21.abas" ~line:3
    ~column:1 r1_div_literal

let test_div_param_silent _ =
  (* A zero parameter rejects at runtime: conditional, so silent. *)
  let outcome = compile ~filename:"r21.abas" r1_div_param in
  (match outcome.Compile.artifacts with
  | None -> assert_failure "param division body did not compile"
  | Some _ -> ());
  assert_silent ~label:"param division" ~filename:"r21.abas" r1_div_param

let test_r2_accept_warns _ =
  (* Lane 99 r25 (controller ruling under ADDENDUM 15): a purpose-agnostic
     script whose body accepts unconditionally warns like R1. *)
  assert_warns ~label:"R2 ANY ACCEPT" ~filename:"r21.abas" ~line:3
    ~column:1 r2_accept

let test_r2_require_silent _ =
  (* A guarded R2 body is conditional: no warning, artifact kept. *)
  let outcome = compile ~filename:"r21.abas" r2_require in
  (match outcome.Compile.artifacts with
  | None -> assert_failure "R2 REQUIRE body did not compile"
  | Some _ -> ());
  assert_silent ~label:"R2 ANY REQUIRE" ~filename:"r21.abas" r2_require

let test_spending_silent _ =
  assert_silent ~label:"SPENDING ACCEPT" ~filename:"r21.abas" spending_accept

let test_certifying_silent _ =
  assert_silent ~label:"CERTIFYING ACCEPT" ~filename:"r21.abas"
    certifying_accept

let test_minting_refused _ =
  (* MINTING + bare ACCEPT is the ABAS-E2402 refusal, not an accept: silent. *)
  let outcome = compile ~filename:"r21.abas" minting_accept in
  assert_equal ~msg:"MINTING ACCEPT has no artifact" None
    (Option.map (fun _ -> ()) outcome.Compile.artifacts);
  assert_silent ~label:"MINTING ACCEPT" ~filename:"r21.abas" minting_accept

let test_rendered_line _ =
  (* The exact stderr line `compile` and `check` print. *)
  let outcome = compile ~filename:"r21.abas" r1_accept in
  (match warnings outcome with
  | [ warning ] ->
      assert_equal ~msg:"rendered warning line" ~printer:(fun x -> x)
        ("r21.abas:3:1: warning: [" ^ warning_code ^ "] " ^ warning_text)
        (Diagnostic.to_string warning)
  | _ -> assert_failure "expected exactly one ABAS-W2406")

let test_artifact_ignores_argument _ =
  (* The warned artifact still accepts any argument (unit here; the matrix
     lives in test_ep_m1_purpose). *)
  let outcome = compile ~filename:"r21.abas" r1_accept in
  (match outcome.Compile.artifacts with
  | None -> assert_failure "R1 ACCEPT did not compile"
  | Some arts ->
      let text = arts.Cabol_backend.Backend_artifacts.uplc_text in
      assert_equal ~msg:"R1 artifact" ~printer:(fun x -> x)
        "(program 1.1.0 (lam ctx_0\n  (con unit ())))" text;
      (match
         Cabol_backend.Eval_reference.evaluate_validator_with_data arts
           (Cabol_uplc.Uplc_ast.Constr (Z.zero, []))
       with
      | Cabol_backend.Eval_reference.Success _ -> ()
      | Cabol_backend.Eval_reference.Failure message ->
          assert_failure ("R1 artifact rejected unit: " ^ message)
      | Cabol_backend.Eval_reference.Unsupported message ->
          assert_failure ("R1 artifact unsupported: " ^ message)))

(* CLI-spawned cells: the warning reaches stderr on `compile`, `check`
   and every -O level with exit 0 and byte-identical artifacts. *)

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

(* Absolute: cases change the working directory. *)
let absolute path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

let cli = absolute (required "ADABASIC_R21_CLI")

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  Buffer.contents buffer

let run_cli args =
  let argv = Array.of_list (cli :: args) in
  let out_c, in_c, err_c =
    Unix.open_process_args_full cli argv (Unix.environment ())
  in
  close_out in_c;
  let stdout = read_all out_c in
  let stderr = read_all err_c in
  let status = status_code (Unix.close_process_full (out_c, in_c, err_c)) in
  (status, stdout, stderr)

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let write path text =
  Out_channel.with_open_bin path (fun c -> output_string c text)

let read path = In_channel.with_open_bin path In_channel.input_all

let with_dir f =
  let dir = Filename.temp_dir "adabasic-r21-" "" in
  let cwd = Sys.getcwd () in
  Fun.protect
    ~finally:(fun () ->
      Sys.chdir cwd;
      Array.iter
        (fun name ->
          try Sys.remove (Filename.concat dir name) with Sys_error _ -> ())
        (try Sys.readdir dir with Sys_error _ -> [||]);
      try Sys.rmdir dir with Sys_error _ -> ())
    (fun () -> f dir)

(* Approved-pluc proofs: the warned R1 artifact accepts any argument -
   unit data, a spending ScriptContext and a minting ScriptContext.
   Rendering follows test_r18_txid_slot (pp_data plus the Constr/List/
   Map/I/B case fixups pluc parses). *)

let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let write_temp_file ~suffix text =
  let path = Filename.temp_file "r21-r1-warning" suffix in
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text);
  path

let data_text data =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  |> fun text ->
  List.fold_left
    (fun text (lower, upper) ->
      Str.global_replace (Str.regexp_string lower) upper text)
    text
    [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
      ("(i", "(I"); ("(b", "(B") ]

let run_pluc uplc_text data =
  let uplc_path = write_temp_file ~suffix:".uplc" uplc_text in
  let out_path = Filename.temp_file "r21-pluc" ".stdout" in
  let err_path = Filename.temp_file "r21-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      (try Unix.close out_fd with Unix.Unix_error _ -> ());
      (try Unix.close err_fd with Unix.Unix_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let pid =
        Unix.create_process pluc_bin
          [| pluc_bin; "--timeout"; "25"; uplc_path; "--arg"; data_text data |]
          Unix.stdin out_fd err_fd
      in
      (try Unix.close out_fd with Unix.Unix_error _ -> ());
      (try Unix.close err_fd with Unix.Unix_error _ -> ());
      let _, status = Unix.waitpid [] pid in
      let read path =
        let ic = open_in_bin path in
        Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
            really_input_string ic (in_channel_length ic))
      in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read out_path, read err_path))

let assert_pluc_accept ~label uplc_text data =
  let code, stdout, stderr = run_pluc uplc_text data in
  assert_equal ~msg:(label ^ ": pluc exit, out=" ^ stdout ^ " err=" ^ stderr)
    0 code;
  assert_bool
    (label ^ ": pluc returns unit, got: " ^ stdout)
    (let flat = String.concat " " (String.split_on_char '\n' stdout) in
     let flat = String.concat "" (String.split_on_char ' ' flat) in
     let has_unit =
       let needle = "(conunit())" in
       let n = String.length needle in
       let rec loop i =
         i + n <= String.length flat
         && (String.sub flat i n = needle || loop (i + 1))
       in
       loop 0
     in
     has_unit)

let pluc_uplc_text () =
  let outcome = compile ~filename:"r21.abas" r1_accept in
  match outcome.Compile.artifacts with
  | None -> assert_failure "R1 ACCEPT did not compile"
  | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text

let test_pluc_accepts_unit _ =
  assert_pluc_accept ~label:"pluc unit" (pluc_uplc_text ())
    (Cabol_uplc.Uplc_ast.Constr (Z.zero, []))

let test_pluc_accepts_spending _ =
  assert_pluc_accept ~label:"pluc spending" (pluc_uplc_text ())
    (Ctx.spending_data ())

let test_pluc_accepts_minting _ =
  assert_pluc_accept ~label:"pluc minting" (pluc_uplc_text ())
    (Ctx.minting_data ())

(* Lane 99 r25: the warned R2 artifact accepts every well-formed ledger
   transaction on the pinned pluc — the unit argument, every purpose
   ScriptInfo (plus an unknown-tag one, which no purpose check inspects),
   and contexts whose contents vary (signatories, outputs, mint entries)
   — so the body never inspects ctx beyond the envelope. *)

let pluc_r2_uplc_text () =
  let outcome = compile ~filename:"r21.abas" r2_accept in
  match outcome.Compile.artifacts with
  | None -> assert_failure "R2 ACCEPT did not compile"
  | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text

let assert_pluc_reject ~label uplc_text data =
  let code, stdout, stderr = run_pluc uplc_text data in
  assert_equal
    ~msg:(label ^ ": pluc exit, out=" ^ stdout ^ " err=" ^ stderr)
    6 code

let test_r2_pluc_rejects_bare_unit _ =
  (* The envelope decode stays: a non-ScriptContext argument rejects.
     Accept-everything is scoped to well-formed ledger transactions. *)
  assert_pluc_reject ~label:"R2 pluc bare unit" (pluc_r2_uplc_text ())
    (Cabol_uplc.Uplc_ast.Constr (Z.zero, []))

let test_r2_pluc_accepts_all_purposes _ =
  List.iter
    (fun purpose ->
      assert_pluc_accept
        ~label:("R2 pluc " ^ Ctx.purpose_name purpose)
        (pluc_r2_uplc_text ())
        (Ctx.context_of_purpose purpose))
    Ctx.known_purposes

let test_r2_pluc_accepts_unknown_tag _ =
  assert_pluc_accept ~label:"R2 pluc unknown ScriptInfo tag"
    (pluc_r2_uplc_text ()) (Ctx.malformed_context ())

let test_r2_pluc_accepts_varied_contents _ =
  let uplc = pluc_r2_uplc_text () in
  assert_pluc_accept ~label:"R2 pluc spending with signatories" uplc
    (Ctx.spending_data ~signatories:[ "alice"; "bob" ]
       ~outputs:[ ("carol", 100) ]
       ());
  assert_pluc_accept ~label:"R2 pluc minting with entries" uplc
    (Ctx.minting_data ~entries:[ (Ctx.policy, [ ("tok", 7) ]) ] ())

let expected_line name = name ^ ":3:1: warning: [" ^ warning_code ^ "] " ^ warning_text

let test_cli_compile_warns _ =
  with_dir (fun dir ->
      Sys.chdir dir;
      write "r1.abas" r1_accept;
      let status, _, stderr = run_cli [ "compile"; "r1.abas"; "-o"; "r1.uplc" ] in
      assert_equal ~msg:("compile status: " ^ stderr) 0 status;
      assert_bool
        ("compile stderr carries the warning, got: " ^ stderr)
        (contains stderr (expected_line "r1.abas"));
      assert_equal ~msg:"R1 artifact bytes" ~printer:(fun x -> x)
        "(program 1.1.0 (lam ctx_0\n  (con unit ())))\n"
        (read "r1.uplc"))

let test_cli_check_warns _ =
  with_dir (fun dir ->
      Sys.chdir dir;
      write "r1.abas" r1_accept;
      let status, stdout, stderr = run_cli [ "check"; "r1.abas" ] in
      assert_equal ~msg:("check status: " ^ stderr) 0 status;
      assert_equal ~msg:"check stdout" "ok: r1.abas\n" stdout;
      assert_bool
        ("check stderr carries the warning, got: " ^ stderr)
        (contains stderr (expected_line "r1.abas")))

let test_cli_all_levels _ =
  with_dir (fun dir ->
      Sys.chdir dir;
      write "r1.abas" r1_accept;
      let artifacts =
        List.map
          (fun level ->
            let out = Printf.sprintf "r1_o%s.uplc" level in
            let status, _, stderr =
              run_cli [ "compile"; "-O"; level; "r1.abas"; "-o"; out ]
            in
            assert_equal
              ~msg:("compile -O " ^ level ^ " status: " ^ stderr)
              0 status;
            assert_bool
              ("compile -O " ^ level ^ " warns, got: " ^ stderr)
              (contains stderr (expected_line "r1.abas"));
            read out)
          [ "0"; "1"; "2"; "3" ]
      in
      List.iter
        (fun artifact ->
          assert_equal ~msg:"artifact identical across -O levels"
            ~printer:(fun x -> x) (List.hd artifacts) artifact)
        artifacts)

let test_cli_purposeful_silent _ =
  with_dir (fun dir ->
      Sys.chdir dir;
      write "sp.abas" spending_accept;
      let status, _, stderr =
        run_cli [ "compile"; "sp.abas"; "-o"; "sp.uplc" ]
      in
      assert_equal ~msg:("compile status: " ^ stderr) 0 status;
      assert_bool
        ("purposeful compile stays silent, got: " ^ stderr)
        (not (contains stderr warning_code)))

let test_cli_r2_warns _ =
  (* Lane 99 r25: the R2 unconditional-accept warns on the CLI too, on
     both `compile` and `check`, with exit 0 and an artifact. *)
  with_dir (fun dir ->
      Sys.chdir dir;
      write "r2.abas" r2_accept;
      let status, _, stderr =
        run_cli [ "compile"; "r2.abas"; "-o"; "r2.uplc" ]
      in
      assert_equal ~msg:("R2 compile status: " ^ stderr) 0 status;
      assert_bool
        ("R2 compile stderr carries the warning, got: " ^ stderr)
        (contains stderr (expected_line "r2.abas"));
      assert_bool "R2 artifact written" (Sys.file_exists "r2.uplc");
      let check_status, check_stdout, check_stderr =
        run_cli [ "check"; "r2.abas" ]
      in
      assert_equal ~msg:("R2 check status: " ^ check_stderr) 0 check_status;
      assert_equal ~msg:"R2 check stdout" "ok: r2.abas\n" check_stdout;
      assert_bool
        ("R2 check stderr carries the warning, got: " ^ check_stderr)
        (contains check_stderr (expected_line "r2.abas")))

let suite =
  "r21-r1-warning"
  >::: [
         "bare ACCEPT warns" >:: test_bare_accept_warns;
         "unused CONTEXT warns" >:: test_context_decl_warns;
         "PARAMETER ACCEPT warns" >:: test_params_warn;
         "dotted TARGET warns" >:: test_dotted_target_warns;
         "REJECT silent" >:: test_reject_silent;
         "REQUIRE silent" >:: test_require_silent;
         "literal division warns" >:: test_div_literal_warns;
         "param division silent" >:: test_div_param_silent;
         "R2 ANY ACCEPT warns" >:: test_r2_accept_warns;
         "R2 ANY REQUIRE silent" >:: test_r2_require_silent;
         "SPENDING silent" >:: test_spending_silent;
         "CERTIFYING silent" >:: test_certifying_silent;
         "MINTING refused silent" >:: test_minting_refused;
         "rendered line" >:: test_rendered_line;
         "artifact ignores argument" >:: test_artifact_ignores_argument;
         "pluc accepts unit" >:: test_pluc_accepts_unit;
         "pluc accepts spending ctx" >:: test_pluc_accepts_spending;
         "pluc accepts minting ctx" >:: test_pluc_accepts_minting;
         "R2 pluc rejects bare unit" >:: test_r2_pluc_rejects_bare_unit;
         "R2 pluc accepts all purposes" >:: test_r2_pluc_accepts_all_purposes;
         "R2 pluc accepts unknown tag" >:: test_r2_pluc_accepts_unknown_tag;
         "R2 pluc accepts varied contents" >:: test_r2_pluc_accepts_varied_contents;
         "CLI compile warns" >:: test_cli_compile_warns;
         "CLI check warns" >:: test_cli_check_warns;
         "CLI all -O warn, artifacts identical" >:: test_cli_all_levels;
         "CLI purposeful silent" >:: test_cli_purposeful_silent;
         "CLI R2 warns" >:: test_cli_r2_warns;
       ]

let () = run_test_tt_main suite
