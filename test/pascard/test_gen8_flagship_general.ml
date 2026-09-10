(* GEN-8 — CLI compile FILE is the library; PasCard has no --flagship.

   [pascard compile FILE -o OUT.uplc] of the GEN-6 Sha256-only source emits
   the same UPLC as [Pascard.compile_source]. Eval agrees (secret preimage
   accepts; other bytes reject). Canonical_v2.flagship / Flagship_envelope
   are not the compile owner. Malformed CLI source exits non-zero and
   publishes no UPLC. GEN-7 purpose-accept still compiles via the library. *)

open OUnit2

module Pascard = Cabol_pascard.Pascard
module Canonical = Cabol_pascard.Canonical_v2
module Envelope = Cabol_pascard.Flagship_envelope
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Diag = Cabol_backend.Diagnostic
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

(* SHA-256 of ASCII "secret" — same fixture as [test_gen6_hashlock]. *)
let secret_preimage = "secret"

let secret_digest =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let sha256_only_source =
  Printf.sprintf
    {|program AnyLock;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  accept
end.
|}
    secret_digest

let certifying_accept_source =
  {|program AnyCert;
params Context
purpose certifying;
begin
  accept
end.
|}

let malformed_source = "this is not a PasCard program\n"

let pkh_ben = "ben"

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let compile_source src = Pascard.compile_source src

let compile_ok label src =
  let out = compile_source src in
  match out.Compile.artifacts with
  | Some artifact when not (Diag.has_error out.Compile.diagnostics) -> artifact
  | _ ->
      assert_failure
        (label ^ " did not compile: " ^ diagnostics_text out.Compile.diagnostics)

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let with_terminal_newline text =
  if String.length text > 0 && text.[String.length text - 1] = '\n' then text
  else text ^ "\n"

let spending_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0)
    ?(outputs = [ (pkh_ben, 40) ]) ?(redeemer_bytes = "") () =
  let base =
    Fx.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
      (Fx.c01_accept_fixture ())
  in
  if redeemer_bytes = "" then base
  else
    match base with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr
          (tag, [ txinfo; U.B (Bytes.of_string redeemer_bytes); script_info ])
    | data -> data

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let assert_sha256_eval ~label artifact =
  accept artifact (label ^ ": secret preimage accepts")
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject artifact (label ^ ": other bytes reject")
    (spending_ctx ~redeemer_bytes:"other" ());
  reject artifact (label ^ ": empty redeemer rejects")
    (spending_ctx ~redeemer_bytes:"" ())

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "PASCARD_GEN8_CLI"

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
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

let write path text =
  Out_channel.with_open_bin path (fun channel -> output_string channel text)

let read path = In_channel.with_open_bin path In_channel.input_all

let write_source text =
  let path = Filename.temp_file "pascard-gen8-source-" ".pascard" in
  write path text;
  path

let output_path () =
  let path = Filename.temp_file "pascard-gen8-" ".uplc" in
  Sys.remove path;
  path

let with_source text f =
  let source = write_source text in
  Fun.protect ~finally:(fun () -> try Sys.remove source with Sys_error _ -> ())
    (fun () -> f source)

let with_output f =
  let output = output_path () in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ output; output ^ ".map" ])
    (fun () -> f output)

let assert_cli_not_flagship ~label stdout stderr =
  let err = stdout ^ stderr in
  assert_bool (label ^ " must not require --flagship: " ^ err)
    (not (contains err "--flagship"));
  assert_bool (label ^ " must not be a canonical-source mismatch: " ^ err)
    (not (contains err "canonical-source mismatch"));
  assert_bool (label ^ " must not name Flagship_envelope: " ^ err)
    (not (contains err "Flagship_envelope"))

let uplc_head text =
  let n = min 96 (String.length text) in
  Printf.sprintf "len=%d head=%S" (String.length text) (String.sub text 0 n)

(* − CLI compile of sha256 source with only -o emits UPLC matching
   compile_source; eval agrees. *)
let test_cli_compile_sha256_matches_compile_source _ =
  assert_bool "GEN-8 CLI binary exists" (Sys.file_exists cli);
  let lib = compile_ok "library Sha256-only AnyLock" sha256_only_source in
  assert_equal ~msg:"library Sha256-only residual mode" (Some Arts.Residual)
    lib.Arts.residual_mode;
  assert_bool "library Sha256-only produced UPLC"
    (String.length lib.Arts.uplc_text > 0);
  with_source sha256_only_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_equal
            ~msg:("CLI compile FILE -o must succeed: stdout=" ^ stdout
           ^ " stderr=" ^ stderr)
            0 status;
          assert_cli_not_flagship ~label:"CLI sha256" stdout stderr;
          assert_bool ("CLI compile FILE emitted UPLC: " ^ err)
            (Sys.file_exists output);
          let cli_uplc = read output in
          assert_bool "CLI UPLC is non-empty"
            (String.length (String.trim cli_uplc) > 0);
          assert_equal ~msg:"CLI UPLC matches Pascard.compile_source"
            ~printer:uplc_head
            (with_terminal_newline lib.Arts.uplc_text)
            (with_terminal_newline cli_uplc);
          assert_sha256_eval ~label:"library compile_source" lib;
          let file_out = Pascard.compile_file ~output_file:output source in
          (match file_out.Compile.artifacts with
          | Some file_arts ->
              assert_sha256_eval ~label:"compile_file same path" file_arts
          | None ->
              assert_failure
                ("compile_file of CLI source failed: "
               ^ diagnostics_text file_out.Compile.diagnostics))))

(* + library compile_source of the same source still works. *)
let test_library_compile_source_sha256 _ =
  let compiled =
    compile_ok "library compile_source Sha256-only" sha256_only_source
  in
  assert_equal ~msg:"library residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_sha256_eval ~label:"library compile_source" compiled

(* Canonical_v2.flagship / Flagship_envelope are not the compile owner. *)
let test_flagship_is_not_compile_owner _ =
  (match Canonical.parse sha256_only_source with
  | Error err ->
      assert_failure
        ("sha256-only must parse on Canonical_v2: "
       ^ Cabol_pascard.Surface_bridge.error_to_string err)
  | Ok parsed -> (
      match Canonical.flagship parsed.typed with
      | Ok flag ->
          assert_failure
            ("sha256-only must not be a Canonical_v2.flagship shape, got "
           ^
           match flag with Canonical.Fc01 -> "Fc01" | Canonical.Fc03 -> "Fc03")
      | Error _ -> ()));
  match
    Envelope.measure ~flagship:Envelope.Fc01 ~scenario:"gen8-sha256"
      ~expected:Envelope.Accept ~source:sha256_only_source
      ~fixture_data:(spending_ctx ~redeemer_bytes:secret_preimage ())
  with
  | Ok _ ->
      assert_failure
        "Flagship_envelope.measure must refuse GEN-6 sha256 as Fc01"
  | Error message ->
      assert_bool
        ("Flagship_envelope must demand its canonical source, got: " ^ message)
        (contains message "canonical source"
        || contains message "exact canonical")

(* + GEN-7 purpose certifying + accept still compiles via the library. *)
let test_gen7_certifying_accept_still_compiles _ =
  let compiled =
    compile_ok "GEN-7 purpose certifying + accept" certifying_accept_source
  in
  assert_equal ~msg:"GEN-7 certifying residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "GEN-7 certifying produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  let certifying =
    match Fx.to_script_context_data (Fx.c01_accept_fixture ()) with
    | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
        let script_info =
          U.Constr
            ( Z.of_int Cabol_common.Plutus_v3.ScriptInfo.certifying_tag,
              [ U.I Z.zero;
                U.Constr
                  ( Z.zero,
                    [ U.Constr (Z.zero, [ U.B (Bytes.of_string "cert-cred") ]) ]
                  ) ] )
        in
        U.Constr (tag, [ txinfo; redeemer; script_info ])
    | _ -> assert_failure "spending fixture is not a ScriptContext Constr"
  in
  accept compiled "certifying ScriptInfo accepts" certifying;
  reject compiled "spending context rejects certifying residual"
    (spending_ctx ())

(* − malformed source CLI exit ≠ 0; no UPLC. *)
let test_malformed_cli_source_fails_without_uplc _ =
  with_source malformed_source (fun source ->
      with_output (fun output ->
          let sentinel = "SENTINEL-UPLC-UNCHANGED\n" in
          write output sentinel;
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          assert_bool
            ("malformed CLI compile must fail: stdout=" ^ stdout ^ " stderr="
           ^ stderr)
            (status <> 0);
          assert_bool "malformed compile must not emit UPLC"
            ( (not (Sys.file_exists output))
            || String.equal (read output) sentinel );
          assert_bool "malformed compile must not leave a .map"
            (not (Sys.file_exists (output ^ ".map")))))

(* No --flagship overlay on pascard compile. *)
let test_compile_has_no_flagship_flag _ =
  let help_status, help_stdout, help_stderr = run_cli [ "help" ] in
  assert_equal ~msg:("pascard help must succeed: " ^ help_stderr) 0 help_status;
  let help = help_stdout ^ help_stderr in
  assert_bool ("pascard help must not list --flagship:\n" ^ help)
    (not (contains help "--flagship"));
  with_source sha256_only_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli
              [ "compile"; source; "--flagship"; "fc01"; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_bool
            ("--flagship must be unknown: stdout=" ^ stdout ^ " stderr="
           ^ stderr)
            (status <> 0);
          assert_bool ("unknown --flagship names the flag: " ^ err)
            (contains err "--flagship" || contains err "unknown flag");
          assert_bool "--flagship must not emit UPLC"
            (not (Sys.file_exists output))))

let suite =
  "gen8-flagship-general"
  >::: [ "CLI compile FILE -o sha256 matches compile_source; eval agrees"
         >:: test_cli_compile_sha256_matches_compile_source;
         "library compile_source of sha256 still works"
         >:: test_library_compile_source_sha256;
         "Canonical_v2.flagship / Flagship_envelope are not the owner"
         >:: test_flagship_is_not_compile_owner;
         "GEN-7 purpose certifying + accept still compiles via library"
         >:: test_gen7_certifying_accept_still_compiles;
         "malformed CLI source exit <> 0 and publishes no UPLC"
         >:: test_malformed_cli_source_fails_without_uplc;
         "pascard compile has no --flagship flag"
         >:: test_compile_has_no_flagship_flag ]

let () = run_test_tt_main suite
