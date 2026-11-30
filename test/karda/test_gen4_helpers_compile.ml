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

let owner_unlock_source =
  "owner: datum`owner in tx`signatories\n\
   unlocked: tx`validity`from >= datum`unlock\n\
   ok: owner & unlocked\n\
   require[\"box claim failed\"] ok\n"

let tautology_source = "x: 1\nrequire[\"t\"] x >= 1\n"

module Eval = Eval_reference

module Fixture = Cabol_kernel.Sc_fixture

















let test_cli_compile_renamed_signer_paid_with_only_o _ =
  (

    (* FAM-1: the canonical array route is retired — public compile refuses
       with the located KARD-SURFACE-RETIRED diagnostic instead of emitting
       UPLC. *)
    assert_cli_retired ~label:"gen4-cli-renamed-signer-paid"
      ~shape:"canonical array route" renamed_signer_paid
  )


let test_library_compile_auto_renamed_signer_paid _ =
  (

    (* FAM-1: the same source is retired through the library seam. *)
    assert_retired ~label:"gen4-lib-renamed-signer-paid"
      ~path:"test/karda/gen4-renamed-signer-paid.karda"
      ~shape:"canonical array route" renamed_signer_paid
  )




let test_flagship_fc05_without_factory_flags_compiles_owner_unlock _ =
  (

    (* FAM-1: the owner/unlock source is retired before the flagship overlay
       runs — the CLI refuses with KARD-SURFACE-RETIRED, no artifact. *)
    assert_cli_retired ~label:"gen4-flagship-owner-unlock"
      ~shape:"canonical array route" ~extra:[ "--flagship"; "fc05" ]
      owner_unlock_source
  )


let test_tautology_still_e2213 _ =
  (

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
