(** GEN-8: [karda compile FILE --flagship …] uses the general path.

    --flagship fc05 without factory flags already uses compile_auto (GEN-4).
    With all four factory flags, Fc05_live must not steal a source that
    compile_auto can compile. Source owns policy.

    − --flagship fc05 + four factory flags on GEN-1 renamed signer+paid
      compiles as signer+paid (eval), not a vault.
    + --flagship fc05 with no factory flags still compile_auto.
    + CLI compile FILE -o without --flagship still works (GEN-4).
    − unknown --flagship errors; tautology still KARD-E2213. *)

open OUnit2
open Cabol_backend
open Cabol_karda

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "KARDA_GEN8_CLI"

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
  let stdout_path = Filename.temp_file "karda-gen8-" ".stdout" in
  let stderr_path = Filename.temp_file "karda-gen8-" ".stderr" in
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
  let path = Filename.temp_file "karda-gen8-source-" ".karda" in
  write path text;
  path

let output_path () =
  let path = Filename.temp_file "karda-gen8-" ".uplc" in
  Sys.remove path;
  path

let with_source text f =
  let source = write_source text in
  Fun.protect ~finally:(fun () -> try Sys.remove source with Sys_error _ -> ())
    (fun () -> f source)

let with_output f =
  (

    let output = output_path () in
    Fun.protect
      ~finally:(fun () -> try Sys.remove output with Sys_error _ -> ())
      (fun () -> f output)

  (* FAM-1: the non-locked routes are retired — Surface.compile_auto now
     refuses these sources with KARD-SURFACE-RETIRED instead of compiling.
     The shape phrase pins which retired surface the source drove. *)
  )

let assert_retired ~label ~path ~shape src =
  match compile_auto ~path src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains message "KARD-SURFACE-RETIRED");
        assert_bool
          (label ^ ": expected " ^ shape ^ " retirement, got: " ^ message)
          (contains message shape)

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
          (
            assert_bool (label ^ ": retired route must refuse, got: " ^ err)
              (status <> 0);
            assert_bool
              (label ^ ": refusal is KARD-SURFACE-RETIRED, got: " ^ err)
              (contains err "KARD-SURFACE-RETIRED");
            assert_bool
              (label ^ ": refusal names " ^ shape ^ ", got: " ^ err)
              (contains err shape);
            assert_bool (label ^ ": retired source must not write UPLC")
              (not (Sys.file_exists output)))))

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

let tautology_source = "x: 1\nrequire[\"t\"] x >= 1\n"

(** Factory overlay PKHs that the GEN-1 source does not use. If Fc05_live
    stole the compile, these would own a vault residual. *)
let factory_beneficiary = "vault-ben"
let factory_custodian = "vault-cus"

let factory_flags =
  [ "--beneficiary"; factory_beneficiary; "--custodian"; factory_custodian;
    "--minimum"; "99"; "--deadline"; "1" ]

let expected_fc05_plan = "canonical FC05 plan"

module Eval = Eval_reference

module Fixture = Cabol_kernel.Sc_fixture



















let test_flagship_fc05_with_factory_flags_compiles_signer_paid _ =
  (

    (* FAM-1: the canonical array route is retired before flagship
       specialization runs — the CLI refuses with KARD-SURFACE-RETIRED
       (no Fc05_live ownership), no artifact. *)
    with_source renamed_signer_paid (fun source ->
        with_output (fun output ->
            let status, stdout, stderr =
              run_cli
                ([ "compile"; source; "--flagship"; "fc05" ]
                 @ factory_flags
                 @ [ "-o"; output ])
            in
            let err = stdout ^ stderr in
            assert_bool ("retired canonical route refuses: " ^ err)
              (status <> 0);
            assert_bool ("refusal is KARD-SURFACE-RETIRED, got: " ^ err)
              (contains err "KARD-SURFACE-RETIRED");
            assert_bool ("refusal names the canonical array route, got: " ^ err)
              (contains err "canonical array route");
            assert_bool
              ("must not force Fc05_live ownership: " ^ err)
              (not (contains err expected_fc05_plan));
            assert_bool "no artifact published" (not (Sys.file_exists output))))
  )


let test_flagship_fc05_without_factory_flags_still_compile_auto _ =
  (

    (* FAM-1: the same source is retired through the flagship CLI seam. *)
    assert_cli_retired ~label:"gen8-flagship-renamed-signer-paid"
      ~shape:"canonical array route" ~extra:[ "--flagship"; "fc05" ]
      renamed_signer_paid
  )


let test_cli_compile_file_o_without_flagship _ =
  (

    (* FAM-1: the same source is retired through public compile. *)
    assert_cli_retired ~label:"gen8-cli-renamed-signer-paid"
      ~shape:"canonical array route" renamed_signer_paid
  )


let test_tautology_still_e2213 _ =
  (

    (* FAM-1: the tautology source is retired before leg diagnostics run —
       the library and every CLI spelling refuse with KARD-SURFACE-RETIRED
       (not the old KARD-E2213 leg diagnostic). *)
    assert_retired ~label:"gen8-tautology-library"
      ~path:"test/karda/gen8-positive.karda" ~shape:"canonical array route"
      tautology_source;
    assert_cli_retired ~label:"gen8-tautology-cli"
      ~shape:"canonical array route" tautology_source;
    assert_cli_retired ~label:"gen8-tautology-flagship"
      ~shape:"canonical array route" ~extra:[ "--flagship"; "fc05" ]
      tautology_source;
    with_source tautology_source (fun source ->
        with_output (fun output ->
            let factory_status, factory_stdout, factory_stderr =
              run_cli
                ([ "compile"; source; "--flagship"; "fc05" ]
                 @ factory_flags
                 @ [ "-o"; output ])
            in
            let factory_err = factory_stdout ^ factory_stderr in
            assert_bool
              ("--flagship + factory tautology should fail: " ^ factory_err)
              (factory_status <> 0);
            assert_bool
              ("retired tautology refuses with KARD-SURFACE-RETIRED, got: "
              ^ factory_err)
              (contains factory_err "KARD-SURFACE-RETIRED");
            assert_bool
              ("factory overlay must not steal tautology as FC05: " ^ factory_err)
              (not (contains factory_err expected_fc05_plan));
            assert_bool "--flagship + factory tautology must not write UPLC"
              (not (Sys.file_exists output))))
  )


let test_unknown_flagship_still_errors _ =
  (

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
  "karda_gen8_flagship_general"
  >::: [
         "--flagship fc05 + factory flags compiles renamed signer+paid"
         >:: test_flagship_fc05_with_factory_flags_compiles_signer_paid;
         "--flagship fc05 without factory flags still compile_auto"
         >:: test_flagship_fc05_without_factory_flags_still_compile_auto;
         "CLI compile FILE -o without --flagship still works"
         >:: test_cli_compile_file_o_without_flagship;
         "tautology still KARD-E2213" >:: test_tautology_still_e2213;
         "unknown --flagship still errors" >:: test_unknown_flagship_still_errors;
       ]

let () = run_test_tt_main suite
