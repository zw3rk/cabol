(** GEN-4: public [karda compile FILE] owns the product path.

    Karda has no function syntax. The helper analog is CLI compile of a
    source that already states its policy, without [--flagship] or factory
    PKH/int flags.

    − CLI compile of GEN-1 renamed signer+paid with only [-o] emits UPLC;
      eval accepts/rejects as GEN-1.
    + library [compile_auto] of the same source still works.
    + [--flagship fc05] without factory flags on a GEN-2 owner/unlock
      source compiles via [compile_auto] (optional overlay).
    − tautology [x: 1; require["t"] x >= 1] still KARD-E2213.
    − unknown [--flagship] value still errors. *)

open OUnit2
open Cabol_backend
open Cabol_karda

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "KARDA_GEN4_CLI"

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
  let stdout_path = Filename.temp_file "karda-gen4-" ".stdout" in
  let stderr_path = Filename.temp_file "karda-gen4-" ".stderr" in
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
  let path = Filename.temp_file "karda-gen4-source-" ".karda" in
  write path text;
  path

let output_path () =
  let path = Filename.temp_file "karda-gen4-" ".uplc" in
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
  if !Surface.retirement_enabled then
    match compile_auto ~path src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains message "KARD-SURFACE-RETIRED");
        assert_bool
          (label ^ ": expected " ^ shape ^ " retirement, got: " ^ message)
          (contains message shape)
  else
    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its legacy diagnostic, but never retires. *)
    (match compile_auto ~path src with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ message)
          (not (contains message "KARD-SURFACE-RETIRED")))

(* FAM-1: the CLI refuses the same retired sources: non-zero exit, the
   located KARD-SURFACE-RETIRED diagnostic naming the retired shape, and
   no UPLC artifact. *)
let assert_cli_retired ~label ~shape ?(extra = []) source =
  with_source source (fun path ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli ([ "compile"; path ] @ extra @ [ "-o"; output ])
          in
          let err = stdout ^ stderr in
          if !Surface.retirement_enabled then (
            assert_bool (label ^ ": retired route must refuse, got: " ^ err)
              (status <> 0);
            assert_bool
              (label ^ ": refusal is KARD-SURFACE-RETIRED, got: " ^ err)
              (contains err "KARD-SURFACE-RETIRED");
            assert_bool
              (label ^ ": refusal names " ^ shape ^ ", got: " ^ err)
              (contains err shape);
            assert_bool (label ^ ": retired source must not write UPLC")
              (not (Sys.file_exists output)))
          else
            (* Retirement OFF: the older route compiles through the CLI as on
               main — exit zero, artifact written, no retirement text. *)
            (assert_equal ~msg:(label ^ ": older route CLI exit")
               ~printer:string_of_int 0 status;
             assert_bool
               (label ^ ": older route CLI must write UPLC with retirement OFF")
               (Sys.file_exists output);
             assert_bool
               (label ^ ": older route CLI must not retire with retirement OFF")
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

let owner_unlock_source =
  "owner: datum`owner in tx`signatories\n\
   unlocked: tx`validity`from >= datum`unlock\n\
   ok: owner & unlocked\n\
   require[\"box claim failed\"] ok\n"

let tautology_source = "x: 1\nrequire[\"t\"] x >= 1\n"

module Eval = Eval_reference

module Fixture = Cabol_kernel.Sc_fixture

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

let spending ?(signatories = []) ?(output_addrs = []) ?(validity_lower = 0) ()
    =
  Fixture.to_script_context_data ~signatories ~output_addrs ~validity_lower
    (Fixture.c01_accept_fixture ())

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let assert_cli_uplc_matches_auto ~label ~path src output =
  let arts = artifacts_of ~label (compile_auto ~path src) in
  assert_bool (label ^ ": CLI wrote UPLC") (Sys.file_exists output);
  let cli_uplc = read output in
  assert_bool (label ^ ": CLI UPLC is non-empty") (String.length cli_uplc > 0);
  assert_equal ~msg:(label ^ ": CLI UPLC matches compile_auto")
    (with_terminal_newline arts.uplc_text) (with_terminal_newline cli_uplc);
  arts

let factory_flag_demand = "requires --beneficiary"

let test_cli_compile_renamed_signer_paid_with_only_o _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the canonical array route is retired — public compile refuses
       with the located KARD-SURFACE-RETIRED diagnostic instead of emitting
       UPLC. *)
    assert_cli_retired ~label:"gen4-cli-renamed-signer-paid"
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
              (not (contains err factory_flag_demand));
            assert_bool ("must not require --flagship: " ^ err)
              (not (contains err "--flagship fc05 is required"));
            let arts =
              assert_cli_uplc_matches_auto
                ~label:"gen4-cli-renamed-signer-paid" ~path:source
                renamed_signer_paid output
            in
            assert_accept ~label:"ben signed + 40 lovelace after deadline" arts
              (spending ~signatories:[ "ben" ] ~output_addrs:[ ("ben", 40) ]
                 ~validity_lower:1000 ());
            assert_reject ~label:"missing signer" arts
              (spending ~signatories:[ "other" ] ~output_addrs:[ ("ben", 40) ]
                 ~validity_lower:1000 ());
            assert_reject ~label:"underpayment" arts
              (spending ~signatories:[ "ben" ] ~output_addrs:[ ("ben", 1) ]
                 ~validity_lower:1000 ());
            assert_reject ~label:"too early" arts
              (spending ~signatories:[ "ben" ] ~output_addrs:[ ("ben", 40) ]
                 ~validity_lower:999 ())))
  )


let test_library_compile_auto_renamed_signer_paid _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the same source is retired through the library seam. *)
    assert_retired ~label:"gen4-lib-renamed-signer-paid"
      ~path:"test/karda/gen4-renamed-signer-paid.karda"
      ~shape:"canonical array route" renamed_signer_paid
  ) else (

    let arts =
      artifacts_of ~label:"gen4-lib-renamed-signer-paid"
        (compile_auto ~path:"test/karda/gen4-renamed-signer-paid.karda"
           renamed_signer_paid)
    in
    assert_accept ~label:"library ben signed + paid" arts
      (spending ~signatories:[ "ben" ] ~output_addrs:[ ("ben", 40) ]
         ~validity_lower:1000 ());
    assert_reject ~label:"library unsigned" arts
      (spending ~signatories:[ "other" ] ~output_addrs:[ ("ben", 40) ]
         ~validity_lower:1000 ())
  )


let box_context ~owner ~unlock ~signatories ~validity_lower =
  Fixture.to_script_context_data ~signatories ~validity_lower
    (Fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = unlock; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = owner })

let test_flagship_fc05_without_factory_flags_compiles_owner_unlock _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the owner/unlock source is retired before the flagship overlay
       runs — the CLI refuses with KARD-SURFACE-RETIRED, no artifact. *)
    assert_cli_retired ~label:"gen4-flagship-owner-unlock"
      ~shape:"canonical array route" ~extra:[ "--flagship"; "fc05" ]
      owner_unlock_source
  ) else (

    with_source owner_unlock_source (fun source ->
        with_output (fun output ->
            let status, stdout, stderr =
              run_cli
                [ "compile"; source; "--flagship"; "fc05"; "-o"; output ]
            in
            let err = stdout ^ stderr in
            assert_equal
              ~msg:
                ("--flagship fc05 without factory flags should compile via \
                  compile_auto; stderr=" ^ stderr)
              0 status;
            assert_bool
              ("optional overlay must not say factory flags are required: " ^ err)
              (not (contains err factory_flag_demand));
            assert_bool ("must not be a missing-catalog refusal: " ^ err)
              (not (contains err "KARD-E2213"));
            let arts =
              assert_cli_uplc_matches_auto
                ~label:"gen4-flagship-owner-unlock" ~path:source
                owner_unlock_source output
            in
            assert_accept ~label:"matching signer + validity_lower >= unlock"
              arts
              (box_context ~owner:"alice" ~unlock:1000
                 ~signatories:[ "alice" ] ~validity_lower:2000);
            assert_reject ~label:"wrong signer" arts
              (box_context ~owner:"alice" ~unlock:1000 ~signatories:[ "bob" ]
                 ~validity_lower:2000);
            assert_reject ~label:"early time" arts
              (box_context ~owner:"alice" ~unlock:1000
                 ~signatories:[ "alice" ] ~validity_lower:999)))
  )


let test_tautology_still_e2213 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the tautology source is retired before leg diagnostics run —
       both the library and the CLI refuse with KARD-SURFACE-RETIRED (not
       the old KARD-E2213 leg diagnostic). *)
    assert_retired ~label:"gen4-tautology-library"
      ~path:"test/karda/gen4-positive.karda" ~shape:"canonical array route"
      tautology_source;
    assert_cli_retired ~label:"gen4-tautology-cli"
      ~shape:"canonical array route" tautology_source;
    assert_cli_retired ~label:"gen4-tautology-flagship"
      ~shape:"canonical array route" ~extra:[ "--flagship"; "fc05" ]
      tautology_source
  ) else (

    (match
       compile_auto ~path:"test/karda/gen4-positive.karda" tautology_source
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
            let flag_status, flag_stdout, flag_stderr =
              run_cli
                [ "compile"; source; "--flagship"; "fc05"; "-o"; output ]
            in
            let flag_err = flag_stdout ^ flag_stderr in
            assert_bool
              ("--flagship fc05 tautology should fail: " ^ flag_err)
              (flag_status <> 0);
            assert_bool
              ("--flagship overlay must not demand factory flags on a source \
                public compile already refuses: " ^ flag_err)
              (not (contains flag_err factory_flag_demand));
            assert_bool
              ("--flagship tautology still KARD-E2213, got: " ^ flag_err)
              (contains flag_err "KARD-E2213");
            assert_bool "--flagship tautology must not write UPLC"
              (not (Sys.file_exists output))))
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
  "karda_gen4_helpers_compile"
  >::: [
         "CLI compile FILE -o renamed signer+paid"
         >:: test_cli_compile_renamed_signer_paid_with_only_o;
         "library compile_auto renamed signer+paid"
         >:: test_library_compile_auto_renamed_signer_paid;
         "--flagship fc05 without factory flags compiles owner/unlock"
         >:: test_flagship_fc05_without_factory_flags_compiles_owner_unlock;
         "tautology still KARD-E2213" >:: test_tautology_still_e2213;
         "unknown --flagship still errors" >:: test_unknown_flagship_still_errors;
       ]

let () = run_test_tt_main suite
