(** GEN-9: catalogs are not advertised as compile owners.

    Public [karda compile FILE] owns lowering. [--flagship] is an optional
    catalog overlay, not the compile owner. [plan] / [eval] of a source
    [compile FILE] accepts must not demand [--flagship].

    − [karda help] contains [compile FILE]; does not present
      [--flagship fc05] + four factory PKHs as the compile owner.
    − [karda plan FILE] of GEN-1 renamed signer+paid without [--flagship]
      exits 0 (not [missing required option --flagship]).
    − [karda eval FILE] of a source [compile FILE] accepts does not print
      [requires --flagship]. Covers renamed signer+paid AND an Fc05-classified
      vault source without factory flags.
    + [karda compile FILE -o] without [--flagship] still works.
    + [karda plan FILE --flagship fc01 …] still dispatches the catalog parser.
    − unknown [--flagship wat] still errors; tautology still KARD-E2213. *)

open OUnit2
open Cabol_backend
open Cabol_karda

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "KARDA_GEN9_CLI"

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let contains text needle =
  let rec find i =
    i + String.length needle <= String.length text
    && (String.sub text i (String.length needle) = needle || find (i + 1))
  in
  find 0

let read path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let write path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let run_cli args =
  let stdout_path = Filename.temp_file "karda-gen9-" ".stdout" in
  let stderr_path = Filename.temp_file "karda-gen9-" ".stderr" in
  let command =
    String.concat " " (List.map Filename.quote (cli :: args))
    ^ " >" ^ Filename.quote stdout_path ^ " 2>" ^ Filename.quote stderr_path
  in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove stdout_path with Sys_error _ -> ());
      (try Sys.remove stderr_path with Sys_error _ -> ()))
    (fun () ->
      let status = Sys.command command in
      status, read stdout_path, read stderr_path)

let write_source text =
  let path = Filename.temp_file "karda-gen9-source-" ".karda" in
  write path text;
  path

let output_path () =
  let path = Filename.temp_file "karda-gen9-" ".uplc" in
  Sys.remove path;
  path

let with_source text f =
  let source = write_source text in
  Fun.protect ~finally:(fun () -> try Sys.remove source with Sys_error _ -> ())
    (fun () -> f source)

let with_output f =
  if !Surface.retirement_enabled then (

    let output = output_path () in
    Fun.protect
      ~finally:(fun () -> try Sys.remove output with Sys_error _ -> ())
      (fun () -> f output)

  (* FAM-1: the non-locked routes are retired — Surface.compile_auto now
     refuses these sources with KARD-SURFACE-RETIRED instead of compiling.
     The shape phrase pins which retired surface the source drove. *)
  ) else (

    let output = output_path () in
    Fun.protect
      ~finally:(fun () -> try Sys.remove output with Sys_error _ -> ())
      (fun () -> f output)
  )

let assert_retired ~label ~path ~shape src =
  if !Surface.retirement_enabled then (

    match compile_auto ~path src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains message "KARD-SURFACE-RETIRED");
        assert_bool
          (label ^ ": expected " ^ shape ^ " retirement, got: " ^ message)
          (contains message shape)
  ) else (

    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its own legacy diagnostic, but never retires. *)
    (match compile_auto ~path src with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
         ^ message)
          (not (contains message "KARD-SURFACE-RETIRED"))))

(* FAM-1: the CLI refuses the same retired sources: non-zero exit, the
   located KARD-SURFACE-RETIRED diagnostic naming the retired shape, and
   no UPLC artifact. *)
let assert_cli_retired ~label ~shape ?(extra = []) source =
  if !Surface.retirement_enabled then (

    with_source source (fun path ->
        with_output (fun output ->
            let status, stdout, stderr =
              run_cli ([ "compile"; path ] @ extra @ [ "-o"; output ])
            in
            let err = stdout ^ stderr in
            assert_bool (label ^ ": retired route must refuse, got: " ^ err)
              (status <> 0);
            assert_bool
              (label ^ ": refusal is KARD-SURFACE-RETIRED, got: " ^ err)
              (contains err "KARD-SURFACE-RETIRED");
            assert_bool
              (label ^ ": refusal names " ^ shape ^ ", got: " ^ err)
              (contains err shape);
            assert_bool (label ^ ": retired source must not write UPLC")
              (not (Sys.file_exists output))))
  ) else (

    (* Retirement OFF: the older CLI route runs as on main — it compiles
       or refuses with a legacy diagnostic, but never retires. *)
    with_source source (fun path ->
        with_output (fun output ->
            let _status, stdout, stderr =
              run_cli ([ "compile"; path ] @ extra @ [ "-o"; output ])
            in
            let err = stdout ^ stderr in
            assert_bool
              (label
             ^ ": older CLI route must not retire with retirement OFF, got: "
             ^ err)
              (not (contains err "KARD-SURFACE-RETIRED")))))

(** Same signer+paid primitive graph as [test_gen1_family_structure]
    [renamed_signer_paid]. *)
let renamed_signer_paid =
  "creds: credential' tx`outputs`address\n\
   hits: creds = \"ben\"\n\
   chosen: tx`outputs`value where hits\n\
   summed: +/ chosen\n\
   lovelace_sum: lovelace' summed\n\
   payout_ok: lovelace_sum >= 40\n\
   keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   signer_ok: total >= 1\n\
   unlocked: tx`validity`from >= 1000\n\
   ok: signer_ok & unlocked & payout_ok\n\
   require[\"renamed claim\"] ok\n"

(** Vault-shaped source [Semantic_specialization.classify] treats as Fc05.
    Same text as [test_karda_cli_honesty.ml] [fc05_source]. *)
let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let tautology_source = "x: 1\nrequire[\"t\"] x >= 1\n"

let factory_flagship_owner =
  "[--flagship fc05]\n\
  \    [--beneficiary PKH --custodian PKH --minimum INT --deadline INT]"

let requires_flagship = "requires --flagship"
let missing_flagship = "missing required option --flagship"

let test_help_compile_file_not_flagship_owner _ =
  let status, stdout, stderr = run_cli [ "help" ] in
  let help = stdout ^ stderr in
  assert_equal ~msg:("karda help exit; stderr=" ^ stderr) 0 status;
  assert_bool ("help must contain compile FILE; got: " ^ help)
    (contains help "compile FILE");
  assert_bool
    ("help must not present --flagship fc05 + four factory PKHs as the \
      compile owner; got: " ^ help)
    (not (contains help factory_flagship_owner));
  assert_bool
    ("help must not list --custodian PKH as a compile-owner flag; got: " ^ help)
    (not (contains help "--custodian PKH"));
  assert_bool
    ("plan FILE must be valid without --flagship on the same line; got: " ^ help)
    (contains help "karda plan FILE\n");
  assert_bool
    ("audit-normalize FILE must be valid without --flagship on the same \
      line; got: " ^ help)
    (contains help "karda audit-normalize FILE\n")

let test_plan_file_without_flagship_exits_0 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the plan target drives the same retired source — plan refuses
       with the located KARD-SURFACE-RETIRED diagnostic (not a missing
       --flagship refusal). *)
    with_source renamed_signer_paid (fun source ->
        let status, stdout, stderr = run_cli [ "plan"; source ] in
        let err = stdout ^ stderr in
        assert_bool ("retired plan target refuses: " ^ err) (status <> 0);
        assert_bool ("plan refusal is KARD-SURFACE-RETIRED, got: " ^ err)
          (contains err "KARD-SURFACE-RETIRED");
        assert_bool ("plan refusal names the canonical array route, got: " ^ err)
          (contains err "canonical array route");
        assert_bool
          ("plan refusal must not be a missing --flagship refusal: " ^ err)
          (not (contains err missing_flagship)))
  ) else (

    with_source renamed_signer_paid (fun source ->
        let status, stdout, stderr = run_cli [ "plan"; source ] in
        let err = stdout ^ stderr in
        assert_equal
          ~msg:
            ("karda plan FILE without --flagship must exit 0; stderr=" ^ stderr)
          0 status;
        assert_bool ("must not require --flagship: " ^ err)
          (not (contains err missing_flagship));
        assert_bool ("general plan names the file, got: " ^ err)
          (contains err source);
        assert_bool ("general plan is route=general, got: " ^ err)
          (contains err "route=general"))
  )


let string_of_honesty_route = function
  | Karda_cli_honesty.Teaching_vector -> "Teaching_vector"
  | Karda_cli_honesty.Teaching_vector_source _ -> "Teaching_vector_source"
  | Karda_cli_honesty.Teaching_fc03 -> "Teaching_fc03"
  | Karda_cli_honesty.Teaching_fc01 _ -> "Teaching_fc01"
  | Karda_cli_honesty.Teaching_fc05 _ -> "Teaching_fc05"
  | Karda_cli_honesty.Teaching_locked _ -> "Teaching_locked"
  | Karda_cli_honesty.Teaching_locked_source _ -> "Teaching_locked_source"
  | Karda_cli_honesty.Unsupported reason -> "Unsupported " ^ reason

let assert_eval_does_not_require_flagship ~label ~must_compile src =
  with_source src (fun source ->
      if must_compile then (
        let compile_status, compile_stdout, compile_stderr =
          run_cli [ "compile"; source ]
        in
        let compile_err = compile_stdout ^ compile_stderr in
        assert_equal
          ~msg:
            (label ^ ": compile FILE must accept this source; stderr="
           ^ compile_stderr)
          0 compile_status;
        assert_bool
          (label ^ ": compile must not demand --flagship: " ^ compile_err)
          (not (contains compile_err requires_flagship)));
      let status, stdout, stderr = run_cli [ "eval"; source ] in
      let err = stdout ^ stderr in
      assert_bool
        (label ^ ": eval must not print requires --flagship; status="
        ^ string_of_int status ^ " out=" ^ err)
        (not (contains err requires_flagship));
      assert_bool
        (label ^ ": eval must not refuse as a missing catalog flag; out=" ^ err)
        (not (contains err missing_flagship)))

let test_eval_renamed_signer_paid_does_not_require_flagship _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: compile refuses the retired source and eval surfaces the same
       retirement — never a requires --flagship refusal. *)
    with_source renamed_signer_paid (fun source ->
        let compile_status, compile_stdout, compile_stderr =
          run_cli [ "compile"; source ]
        in
        let compile_err = compile_stdout ^ compile_stderr in
        assert_bool
          ("compile must refuse the retired source: " ^ compile_err)
          (compile_status <> 0);
        assert_bool
          ("compile refusal is KARD-SURFACE-RETIRED, got: " ^ compile_err)
          (contains compile_err "KARD-SURFACE-RETIRED");
        assert_bool
          ("compile refusal names the canonical array route, got: " ^ compile_err)
          (contains compile_err "canonical array route");
        let status, stdout, stderr = run_cli [ "eval"; source ] in
        let err = stdout ^ stderr in
        assert_bool ("eval must refuse the retired source: " ^ err)
          (status <> 0);
        assert_bool ("eval refusal is KARD-SURFACE-RETIRED, got: " ^ err)
          (contains err "KARD-SURFACE-RETIRED");
        assert_bool ("eval refusal names the canonical array route, got: " ^ err)
          (contains err "canonical array route");
        assert_bool
          ("eval refusal must not print requires --flagship: " ^ err)
          (not (contains err requires_flagship));
        assert_bool
          ("eval refusal must not be a missing --flagship refusal: " ^ err)
          (not (contains err missing_flagship)))
  ) else (

    assert_eval_does_not_require_flagship ~label:"renamed-signer-paid"
      ~must_compile:true renamed_signer_paid
  )


let test_eval_fc05_source_does_not_require_flagship _ =
  assert_eval_does_not_require_flagship ~label:"fc05-classified-vault"
    ~must_compile:false fc05_source

let test_classify_route_without_spec_is_teaching_vector _ =
  (match Karda_cli_honesty.classify_route fc05_source with
   | Karda_cli_honesty.Teaching_vector -> ()
   | route ->
       assert_failure
         ("Fc05 without specialization must use Teaching_vector, got "
        ^ string_of_honesty_route route));
  let fc01_source =
    "credentials: credential' tx`outputs`address\n\
     matches: credentials = datum`beneficiary\n\
     selected: tx`outputs`value where matches\n\
     paid: +/ selected\n\
     paid_lovelace: lovelace' paid\n\
     paid_enough: paid_lovelace >= datum`amount\n\
     unlocked: tx`validity`from >= datum`deadline\n\
     claim_ok: paid_enough & unlocked\n\
     require[\"vesting claim failed\"] claim_ok"
  in
  (match Karda_cli_honesty.classify_route fc01_source with
   | Karda_cli_honesty.Teaching_vector -> ()
   | route ->
       assert_failure
         ("Fc01 without specialization must use Teaching_vector, got "
        ^ string_of_honesty_route route));
  let fc05_spec =
    { Fc05_live.beneficiary =
        Cabol_kernel.Types.Pub_key_hash.of_string "honesty-ben";
      custodian = Cabol_kernel.Types.Pub_key_hash.of_string "honesty-cus";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  (match
     Karda_cli_honesty.classify_route ~fc05_specialization:fc05_spec fc05_source
   with
   | Karda_cli_honesty.Teaching_fc05 spec ->
       assert_equal ~msg:"supplied Fc05 spec is retained" fc05_spec spec
   | route ->
       assert_failure
         ("Fc05 with specialization must stay Teaching_fc05, got "
        ^ string_of_honesty_route route))

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let with_terminal_newline text =
  if String.length text > 0 && text.[String.length text - 1] = '\n' then text
  else text ^ "\n"

let test_cli_compile_file_o_without_flagship _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the public compile FILE -o seam refuses the retired source
       with the located KARD-SURFACE-RETIRED diagnostic, no UPLC. *)
    assert_cli_retired ~label:"gen9-cli-renamed-signer-paid"
      ~shape:"canonical array route" renamed_signer_paid
  ) else (

    with_source renamed_signer_paid (fun source ->
        with_output (fun output ->
            let status, stdout, stderr =
              run_cli [ "compile"; source; "-o"; output ]
            in
            let err = stdout ^ stderr in
            assert_equal ~msg:("public compile FILE -o stderr: " ^ stderr) 0
              status;
            assert_bool ("must not demand factory flags: " ^ err)
              (not (contains err "requires --beneficiary"));
            assert_bool ("must not require --flagship: " ^ err)
              (not (contains err "--flagship fc05 is required"));
            let arts =
              artifacts_of ~label:"gen9-cli-renamed-signer-paid"
                (compile_auto ~path:source renamed_signer_paid)
            in
            assert_bool "CLI wrote UPLC" (Sys.file_exists output);
            let cli_uplc = read output in
            assert_bool "CLI UPLC is non-empty" (String.length cli_uplc > 0);
            assert_equal ~msg:"CLI UPLC matches compile_auto"
              (with_terminal_newline arts.uplc_text)
              (with_terminal_newline cli_uplc)))
  )


let test_plan_flagship_still_catalog_parser _ =
  with_source renamed_signer_paid (fun source ->
      let status, stdout, stderr =
        run_cli [ "plan"; source; "--flagship"; "fc01" ]
      in
      let err = stdout ^ stderr in
      assert_bool
        ("catalog overlay still requires the catalog group, got: " ^ err)
        (status <> 0);
      assert_bool ("catalog parser must still run, got: " ^ err)
        (contains err "missing required option --guard-id");
      assert_bool ("must not take the general plan path, got: " ^ err)
        (not (contains err "route=general")))

let test_tautology_still_e2213 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the tautology source is retired before leg diagnostics run —
       the library, compile, and plan seams all refuse with
       KARD-SURFACE-RETIRED (not the old KARD-E2213 leg diagnostic, and
       never a missing --flagship refusal). *)
    assert_retired ~label:"gen9-tautology-library"
      ~path:"test/karda/gen9-positive.karda" ~shape:"canonical array route"
      tautology_source;
    assert_cli_retired ~label:"gen9-tautology-cli"
      ~shape:"canonical array route" tautology_source;
    with_source tautology_source (fun source ->
        with_output (fun output ->
            let plan_status, plan_stdout, plan_stderr =
              run_cli [ "plan"; source ]
            in
            let plan_err = plan_stdout ^ plan_stderr in
            assert_bool ("plan tautology should fail: " ^ plan_err)
              (plan_status <> 0);
            assert_bool
              ("plan tautology refuses with KARD-SURFACE-RETIRED, got: "
             ^ plan_err)
              (contains plan_err "KARD-SURFACE-RETIRED");
            assert_bool
              ("plan tautology refusal names the canonical array route, got: "
             ^ plan_err)
              (contains plan_err "canonical array route");
            assert_bool
              ("plan tautology must not be a missing --flagship refusal: "
             ^ plan_err)
              (not (contains plan_err missing_flagship));
            assert_bool "plan tautology must not write UPLC"
              (not (Sys.file_exists output))))
  ) else (

    (match
       compile_auto ~path:"test/karda/gen9-positive.karda" tautology_source
     with
     | Ok _ -> assert_failure "well-typed x >= 1 must fail closed"
     | Error message ->
         assert_bool ("library expected KARD-E2213, got: " ^ message)
           (contains message "KARD-E2213");
         assert_bool "library keeps the canonical unsupported message"
           (contains message
              "canonical lowering through Surface.compile_auto is not yet supported"));
    with_source tautology_source (fun source ->
        with_output (fun output ->
            let status, stdout, stderr =
              run_cli [ "compile"; source; "-o"; output ]
            in
            let err = stdout ^ stderr in
            assert_bool ("CLI tautology should fail: " ^ err) (status <> 0);
            assert_bool ("CLI expected KARD-E2213, got: " ^ err)
              (contains err "KARD-E2213");
            assert_bool "CLI tautology must not write UPLC"
              (not (Sys.file_exists output));
            let plan_status, plan_stdout, plan_stderr =
              run_cli [ "plan"; source ]
            in
            let plan_err = plan_stdout ^ plan_stderr in
            assert_bool ("plan tautology should fail: " ^ plan_err)
              (plan_status <> 0);
            assert_bool ("plan tautology still KARD-E2213, got: " ^ plan_err)
              (contains plan_err "KARD-E2213");
            assert_bool
              ("plan tautology must not be a missing --flagship refusal: "
             ^ plan_err)
              (not (contains plan_err missing_flagship))))
  )


let test_unknown_flagship_still_errors _ =
  if !Surface.retirement_enabled then (

    with_source renamed_signer_paid (fun source ->
        with_output (fun output ->
            let status, stdout, stderr =
              run_cli
                [ "compile"; source; "--flagship"; "wat"; "-o"; output ]
            in
            let err = stdout ^ stderr in
            assert_equal ~msg:("unknown flagship stderr: " ^ stderr) 1 status;
            assert_equal ~msg:"unknown flagship stdout" "" stdout;
            assert_bool ("unknown flagship names the value, got: " ^ err)
              (contains stderr "unknown flagship \"wat\"");
            assert_bool "unknown flagship must not write UPLC"
              (not (Sys.file_exists output))))
  ) else (

    with_source renamed_signer_paid (fun source ->
        with_output (fun output ->
            let status, stdout, stderr =
              run_cli
                [ "compile"; source; "--flagship"; "wat"; "-o"; output ]
            in
            let err = stdout ^ stderr in
            assert_equal ~msg:("unknown flagship stderr: " ^ stderr) 1 status;
            assert_equal ~msg:"unknown flagship stdout" "" stdout;
            assert_bool ("unknown flagship names the value, got: " ^ err)
              (contains stderr "unknown flagship \"wat\"");
            assert_bool "unknown flagship must not write UPLC"
              (not (Sys.file_exists output))))
  )


let suite =
  "karda_gen9_cli_honesty"
  >::: [
         "help contains compile FILE; flagship is not the compile owner"
         >:: test_help_compile_file_not_flagship_owner;
         "plan FILE without --flagship exits 0"
         >:: test_plan_file_without_flagship_exits_0;
         "eval renamed signer+paid does not require --flagship"
         >:: test_eval_renamed_signer_paid_does_not_require_flagship;
         "eval Fc05-classified vault does not require --flagship"
         >:: test_eval_fc05_source_does_not_require_flagship;
         "classify_route without spec is Teaching_vector"
         >:: test_classify_route_without_spec_is_teaching_vector;
         "CLI compile FILE -o without --flagship still works"
         >:: test_cli_compile_file_o_without_flagship;
         "plan --flagship fc01 still uses the catalog parser"
         >:: test_plan_flagship_still_catalog_parser;
         "tautology still KARD-E2213" >:: test_tautology_still_e2213;
         "unknown --flagship still errors" >:: test_unknown_flagship_still_errors;
       ]

let () = run_test_tt_main suite
