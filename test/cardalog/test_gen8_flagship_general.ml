(** GEN-8 — locked payee/ok compiles on the general path.

    Lane 94 r25 (ADDENDUM 12(3)(7)): the [--flagship] overlay died with
    the flagship route. Plain [cardalog compile FILE -o OUT] of the
    locked payee/ok twin (the enrolled model program) must succeed on
    both the CLI and the library; garbage still fail-closes with the
    single located retired-surface refusal. GEN-5 mint-only and GEN-6
    hashlock still compile via the library. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let secret = "secret"

let secret_digest_hex =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let a1 = decode_hex a1_hex
let current_policy = decode_hex current_policy_hex

let hex_of_ascii label =
  let buf = Buffer.create (String.length label * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    label;
  Buffer.contents buf

let diagnostic_codes (out : Compile.compile_outcome) =
  String.concat " "
    (List.map (fun (d : Diagnostic.t) -> d.code) out.diagnostics)

let diagnostic_text (out : Compile.compile_outcome) =
  String.concat "; " (List.map Diagnostic.to_string out.diagnostics)

let compile_surface ~name source =
  try Surface.compile ~name source
  with Invalid_argument message ->
    {
      Compile.artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code:"CLOG-LC2-E-SHAPE" ~message
            ~origin:Diagnostic.Lowering ~language_id:"cardalog" ();
        ];
    }

let assert_not_shape ~label source =
  let out = compile_surface ~name:label source in
  assert_bool (label ^ ": must not refuse as CLOG-LC2-E-SHAPE")
    (not (includes (diagnostic_codes out) "CLOG-LC2-E-SHAPE"));
  out

let assert_arts ~label source =
  let out = assert_not_shape ~label source in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: " ^ diagnostic_codes out ^ " "
       ^ diagnostic_text out)

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let read path = In_channel.with_open_bin path In_channel.input_all

let with_temp_pair ~prefix source k =
  let input = Filename.temp_file prefix ".clog" in
  let output = Filename.temp_file prefix ".uplc" in
  write input source;
  (try Sys.remove output with Sys_error _ -> ());
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ input; output; output ^ ".map" ])
    (fun () -> k input output)

(* GEN-1 payee/ok signer source from test_gen1_generic_relation_ports.ml. *)
let payee_ok_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ok(X) :- payee(X), tx_signatory(X).\n"
    a1_hex

let mint_go_source =
  "pred mints_exactly_one() is semidet.\n\
   pred go() is semidet.\n\
   go :- mints_exactly_one.\n"

let payee_lock_go_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     go(X) :- payee(X), lock(Digest), tx_signatory(X).\n"
    a1_hex secret_digest_hex

let parse_error_source = "this is not a CardaLog Horn program\n"

let signer_ctx ~signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~output_addrs:[]
    ~validity_lower:0
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let with_redeemer redeemer = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let hashlock_ctx ~signatories ~preimage =
  with_redeemer
    (Cabol_uplc.Uplc_ast.B (Bytes.of_string preimage))
    (signer_ctx ~signatories)

let eval_ok arts ctx = Eval_reference.evaluate_validator_with_data arts ctx

let assert_decoded_bytestring ~label arts =
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": artifact embeds decoded 56-hex") (includes uplc a1_hex);
  assert_bool (label ^ ": artifact excludes UTF-8 of the hex digits")
    (not (includes uplc ("#" ^ hex_of_ascii a1_hex)))

let gen8_cli () =
  match Sys.getenv_opt "CARDALOG_GEN8_CLI" with
  | Some path -> path
  | None -> assert_failure "CARDALOG_GEN8_CLI is not set"

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let cli = gen8_cli () in
  let argv = Array.of_list (cli :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cli argv (Unix.environment ())
  in
  close_out stdin_channel;
  let read_all channel =
    let buffer = Buffer.create 1024 in
    (try
       while true do
         Buffer.add_channel buffer channel 4096
       done
     with End_of_file -> ());
    Buffer.contents buffer
  in
  let stdout = read_all stdout_channel in
  let stderr = read_all stderr_channel in
  let status =
    status_code
      (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel))
  in
  status, stdout, stderr

(** B3 (review r25): [--flagship fc01|fc03|fc05] ships as an optional
    catalog overlay (GEN-8): on the locked twin it warns (naming the
    flag) and emits the same UPLC as the locked general path. *)
let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let locked_payee_ok_source =
  In_channel.with_open_bin
    (Filename.concat project_root "examples/cardalog/shared_signer.clog")
    In_channel.input_all

let locked_eval_arts ~label source =
  match Locked_lower.compile ~filename:(label ^ ".clog") source with
  | Error error -> assert_failure (label ^ ": locked refused " ^ error.code)
  | Ok lowered -> (
      match lowered.Locked_lower.outcome.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let combined stdout stderr = stdout ^ stderr

let assert_no_canonical_mismatch ~label stdout stderr =
  let text = combined stdout stderr in
  assert_bool
    (label ^ " must not print canonical-source mismatch: " ^ text)
    (not (includes text "canonical-source mismatch"))

let test_cli_flagship_payee_ok_emits_uplc_and_evals _ =
  let arts = locked_eval_arts ~label:"payee-ok-locked" locked_payee_ok_source in
  assert_decoded_bytestring ~label:"payee-ok-locked" arts;
  assert_bool "28-byte payee accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts (signer_ctx ~signatories:[ a1 ])));
  assert_bool "teaching atom does not satisfy a hex fact"
    (Eval_reference.is_failure
       (eval_ok arts (signer_ctx ~signatories:[ "payee" ])));
  with_temp_pair ~prefix:"cardalog-gen8-flagship-payee-ok-"
    locked_payee_ok_source (fun input output ->
      let status, stdout, stderr =
        run_cli [ "compile"; input; "-o"; output ]
      in
      assert_equal
        ~msg:
          ("CLI plain compile of locked payee/ok must succeed: stdout="
         ^ stdout ^ " stderr=" ^ stderr)
        0 status;
      assert_no_canonical_mismatch ~label:"CLI locked payee/ok" stdout stderr;
      assert_bool "CLI locked compile emitted UPLC" (Sys.file_exists output);
      let uplc = read output in
      assert_bool "CLI locked UPLC is nonempty"
        (String.length (String.trim uplc) > 0);
      assert_bool "CLI locked UPLC embeds decoded 56-hex"
        (includes uplc a1_hex);
      (* The GEN-8 overlay on the locked twin: exit 0, the warning
         names the flag, and the UPLC is the general-path artifact. *)
      let flagship_output = output ^ ".flagship" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove flagship_output with Sys_error _ -> ()))
        (fun () ->
          let flagship_status, _, flagship_stderr =
            run_cli
              [ "compile"; input; "--flagship"; "fc01"; "-o"; flagship_output ]
          in
          assert_equal ~msg:"CLI --flagship fc01 must succeed" 0
            flagship_status;
          assert_bool "CLI --flagship fc01 warns"
            (includes flagship_stderr "warning:");
          assert_bool "CLI --flagship fc01 warning names the flag"
            (includes flagship_stderr "--flagship fc01");
          assert_bool "CLI --flagship fc01 warning names GEN-8"
            (includes flagship_stderr "GEN-8");
          assert_bool "CLI --flagship fc01 emitted UPLC"
            (Sys.file_exists flagship_output);
          assert_equal
            ~msg:"CLI --flagship UPLC matches the plain locked compile"
            (String.trim uplc)
            (String.trim (read flagship_output))))

let test_cli_compile_file_without_flagship _ =
  let arts = locked_eval_arts ~label:"payee-ok-plain" locked_payee_ok_source in
  assert_decoded_bytestring ~label:"payee-ok-plain" arts;
  with_temp_pair ~prefix:"cardalog-gen8-no-flagship-payee-ok-"
    locked_payee_ok_source (fun input output ->
      let status, stdout, stderr = run_cli [ "compile"; input; "-o"; output ] in
      assert_equal
        ~msg:
          ("CLI compile FILE -o must succeed: stdout=" ^ stdout ^ " stderr="
         ^ stderr)
        0 status;
      assert_no_canonical_mismatch ~label:"CLI compile FILE -o" stdout stderr;
      assert_bool "CLI compile FILE emitted UPLC" (Sys.file_exists output);
      let uplc = read output in
      assert_bool "CLI UPLC is nonempty" (String.length (String.trim uplc) > 0);
      assert_bool "CLI UPLC embeds decoded 56-hex" (includes uplc a1_hex);
      assert_bool "CLI must not require --flagship"
        (not (includes (combined stdout stderr) "--flagship")))

let test_surface_compile_payee_ok _ =
  let arts = assert_arts ~label:"payee-ok-library" payee_ok_source in
  assert_decoded_bytestring ~label:"payee-ok-library" arts;
  assert_bool "library Surface.compile accepts the 28-byte payee"
    (Eval_reference.is_unit_success
       (eval_ok arts (signer_ctx ~signatories:[ a1 ])));
  assert_bool "library Surface.compile rejects a teaching atom"
    (Eval_reference.is_failure
       (eval_ok arts (signer_ctx ~signatories:[ "payee" ])))

(** Lane 94 r25: every non-locked source — garbage included — hits
    the skeleton gate first, so the fail-closed gate now surfaces the
    single located retired-surface diagnostic instead of
    CLOG-LC2-E-PARSE. *)
let test_cli_garbage_source_fail_closes _ =
  with_temp_pair ~prefix:"cardalog-gen8-garbage-" parse_error_source
    (fun input output ->
      let status, stdout, stderr =
        run_cli [ "compile"; input; "--flagship"; "fc01"; "-o"; output ]
      in
      assert_bool
        ("CLI garbage source must fail: stdout=" ^ stdout ^ " stderr=" ^ stderr)
        (status <> 0);
      assert_no_canonical_mismatch ~label:"CLI garbage --flagship" stdout stderr;
      assert_bool "garbage source must not emit UPLC"
        (not (Sys.file_exists output));
      assert_bool "garbage source refuses the retired surface"
        (includes stderr "CLOG-SURFACE-RETIRED");
      assert_bool "the refusal is located at 1:1"
        (includes stderr ":1:1");
      let status_plain, stdout_plain, stderr_plain =
        run_cli [ "compile"; input; "-o"; output ]
      in
      assert_bool "plain compile of garbage also fails" (status_plain <> 0);
      assert_no_canonical_mismatch ~label:"CLI garbage plain" stdout_plain
        stderr_plain;
      assert_bool "plain garbage refuses the retired surface"
        (includes stderr_plain "CLOG-SURFACE-RETIRED"))

let test_gen5_mint_and_gen6_hashlock_still_compile _ =
  let mint = assert_arts ~label:"gen5-mint" mint_go_source in
  assert_equal ~msg:"GEN-5 mint residual mode" (Some Backend_artifacts.Residual)
    mint.Backend_artifacts.residual_mode;
  let one_token = [ (current_policy, [ ("nft", 1) ]) ] in
  assert_bool "GEN-5 mint-only one-token mint accepts"
    (Eval_reference.is_unit_success
       (eval_ok mint (minting_ctx ~entries:one_token ~input_refs:[])));
  assert_bool "GEN-5 mint-only empty mint rejects"
    (Eval_reference.is_failure
       (eval_ok mint (minting_ctx ~entries:[] ~input_refs:[])));
  let lock = assert_arts ~label:"gen6-hashlock" payee_lock_go_source in
  assert_decoded_bytestring ~label:"gen6-hashlock" lock;
  assert_bool "GEN-6 matching preimage accepts"
    (Eval_reference.is_unit_success
       (eval_ok lock (hashlock_ctx ~signatories:[ a1 ] ~preimage:secret)));
  assert_bool "GEN-6 digest-as-preimage rejects"
    (Eval_reference.is_failure
       (eval_ok lock
          (hashlock_ctx ~signatories:[ a1 ]
             ~preimage:(decode_hex secret_digest_hex))))

let () =
  run_test_tt_main
    ("GEN-8 --flagship compile uses the general path"
    >::: [
           "CLI plain compile of locked payee/ok emits UPLC; eval keys"
           >:: test_cli_flagship_payee_ok_emits_uplc_and_evals;
           "CLI compile locked FILE -o without --flagship of the same source"
           >:: test_cli_compile_file_without_flagship;
           "library Surface.compile of the same source"
           >:: test_surface_compile_payee_ok;
           "CLI compile of garbage source refuses retired"
           >:: test_cli_garbage_source_fail_closes;
           "GEN-5 mint-only / GEN-6 hashlock still compile via library"
           >:: test_gen5_mint_and_gen6_hashlock_still_compile;
         ])
