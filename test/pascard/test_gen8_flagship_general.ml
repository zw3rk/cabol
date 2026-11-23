(* GEN-8 — CLI compile FILE is the library; PasCard has no --flagship
   (Lane 88 r22).

   The GEN-6 Sha256-only source and the GEN-7 purpose-accept source are
   older-route programs, so the CLI and the library retire them with
   located 1:1 [PASC-SURFACE-RETIRED] naming the locked surface, and
   publish no UPLC. Canonical_v2.flagship / Flagship_envelope are not
   the compile owner. Malformed CLI source exits non-zero and publishes
   no UPLC. *)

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

let compile_source src = Pascard.compile_source src

(* Fixture data is never evaluated on the refusal path (the source check
   fails first); a fixed context keeps the call shape. *)
let spending_ctx () =
  Fx.to_script_context_data ~signatories:[ "ben" ] ~validity_lower:0
    ~output_addrs:[ ("ben", 40) ] (Fx.c01_accept_fixture ())

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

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

(* Lane 88 r22: [src] is an older-route program. The library route
   refuses it with exactly the single located retirement diagnostic
   and no artifact. *)
let retired_code = "PASC-SURFACE-RETIRED"

let retired_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let assert_library_retired ~label src =
  let out = compile_source src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) retired_code
    d.Diag.code;
  assert_equal ~msg:(label ^ ": message") ~printer:(fun s -> s)
    retired_message d.Diag.message;
  (match d.Diag.primary with
  | None -> assert_failure (label ^ ": retirement unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line_start") 1 loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": line_end") 1 loc.Diag.line_end;
      assert_equal ~msg:(label ^ ": col_start") 1 loc.Diag.col_start;
      assert_equal ~msg:(label ^ ": col_end") 2 loc.Diag.col_end)

(* Lane 88 r22: [pascard compile FILE -o OUT] of an older-route source
   refuses — nonzero exit, no UPLC or .map artifact, and the stderr
   carries [PASC-SURFACE-RETIRED] at :1:1: naming the locked form. *)
let assert_cli_retired ~label src =
  assert_bool "GEN-8 CLI binary exists" (Sys.file_exists cli);
  with_source src (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_bool
            (label ^ ": CLI compile of a retired source must refuse: stdout="
           ^ stdout ^ " stderr=" ^ stderr)
            (status <> 0);
          assert_bool (label ^ ": CLI retired code, got: " ^ err)
            (contains err "[PASC-SURFACE-RETIRED]");
          assert_bool (label ^ ": CLI retired located at 1:1, got: " ^ err)
            (contains err ":1:1:");
          assert_bool (label ^ ": CLI retired names the locked form, got: " ^ err)
            (contains err "locked surface");
          assert_bool (label ^ ": CLI retired publishes no UPLC")
            (not (Sys.file_exists output))))

(* − CLI compile of the retired sha256 source refuses exactly like
   the library: no artifact, one retirement diagnostic, no UPLC. *)
let test_cli_compile_sha256_matches_compile_source _ =
  assert_library_retired ~label:"library Sha256-only AnyLock"
    sha256_only_source;
  assert_cli_retired ~label:"CLI sha256" sha256_only_source;
  (* compile_file is the same library route: it retires too. *)
  with_source sha256_only_source (fun source ->
      with_output (fun output ->
          let file_out = Pascard.compile_file ~output_file:output source in
          assert_equal ~msg:"compile_file: no artifacts" None
            file_out.Compile.artifacts;
          let errors =
            List.filter
              (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
              file_out.Compile.diagnostics
          in
          assert_equal ~msg:"compile_file: exactly one Error"
            ~printer:string_of_int 1 (List.length errors);
          assert_equal ~msg:"compile_file: the retirement diagnostic"
            ~printer:(fun s -> s) retired_code (List.hd errors).Diag.code))

(* + library compile_source of the same source retires. *)
let test_library_compile_source_sha256 _ =
  assert_library_retired ~label:"library compile_source Sha256-only"
    sha256_only_source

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
      ~fixture_data:(spending_ctx ())
  with
  | Ok _ ->
      assert_failure
        "Flagship_envelope.measure must refuse GEN-6 sha256 as Fc01"
  | Error message ->
      assert_bool
        ("Flagship_envelope must demand its canonical source, got: " ^ message)
        (contains message "canonical source"
        || contains message "exact canonical")

(* + GEN-7 purpose certifying + accept retires via the library. *)
let test_gen7_certifying_accept_still_compiles _ =
  assert_library_retired ~label:"GEN-7 purpose certifying + accept"
    certifying_accept_source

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
  >::: [ "CLI compile FILE -o sha256 retires like compile_source"
         >:: test_cli_compile_sha256_matches_compile_source;
         "library compile_source of sha256 retires"
         >:: test_library_compile_source_sha256;
         "Canonical_v2.flagship / Flagship_envelope are not the owner"
         >:: test_flagship_is_not_compile_owner;
         "GEN-7 purpose certifying + accept retires via library"
         >:: test_gen7_certifying_accept_still_compiles;
         "malformed CLI source exit <> 0 and publishes no UPLC"
         >:: test_malformed_cli_source_fails_without_uplc;
         "pascard compile has no --flagship flag"
         >:: test_compile_has_no_flagship_flag ]

let () = run_test_tt_main suite
