(* GEN-9 — CLI speech matches the locked surface. Public
   [pascard compile FILE] owns lowering. There is no [--flagship]
   catalog overlay.

   Characterization (usage already honest in [pascard_main]):
   − [pascard help] / [--help] / [-h] exit 0; combined stdout+stderr
     contains [compile FILE]; does not contain [--flagship].
   + CLI compile of a locked always-accept source still emits UPLC
     (non-empty file). The retired GEN-6 Sha256-only source retires at
     the product route (no locked hashing primitive).
   − [pascard compile] of garbage source exits non-zero and writes no UPLC.

   These assertions would have been red on a lying usage string. *)

open OUnit2

(* Locked always-accept vehicle: the retired Sha256 source has no locked
   equivalent, so CLI honesty is pinned on the forward surface. *)
let locked_accept_source =
  {|program AnyLock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  accept
end.
|}

let garbage_source = "this is not a PasCard program\n"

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

let cli = required "PASCARD_GEN9_CLI"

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
  let path = Filename.temp_file "pascard-gen9-source-" ".pascard" in
  write path text;
  path

let output_path () =
  let path = Filename.temp_file "pascard-gen9-" ".uplc" in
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

(* − help / --help / -h: exit 0, advertise compile FILE, never --flagship. *)
let test_help_usage_honesty _ =
  assert_bool "GEN-9 CLI binary exists" (Sys.file_exists cli);
  List.iter
    (fun args ->
      let label = String.concat " " ("pascard" :: args) in
      let status, stdout, stderr = run_cli args in
      let combined = stdout ^ stderr in
      assert_equal
        ~msg:
          (label ^ " must exit 0: stdout=" ^ stdout ^ " stderr=" ^ stderr)
        0 status;
      assert_bool
        (label ^ " usage must contain compile FILE:\n" ^ combined)
        (contains combined "compile FILE");
      assert_bool
        (label ^ " usage must not mention --flagship:\n" ^ combined)
        (not (contains combined "--flagship")))
    [ [ "help" ]; [ "--help" ]; [ "-h" ] ]

(* + CLI compile of the locked source still emits non-empty UPLC. *)
let test_cli_compile_sha256_emits_uplc _ =
  with_source locked_accept_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_equal
            ~msg:
              ("CLI compile FILE -o must succeed: stdout=" ^ stdout
             ^ " stderr=" ^ stderr)
            0 status;
          assert_bool
            ("CLI compile FILE must not mention --flagship: " ^ err)
            (not (contains err "--flagship"));
          assert_bool ("CLI compile FILE emitted UPLC: " ^ err)
            (Sys.file_exists output);
          let cli_uplc = read output in
          assert_bool "CLI UPLC is non-empty"
            (String.length (String.trim cli_uplc) > 0)))

(* − garbage source: exit ≠ 0; no UPLC written. *)
let test_garbage_cli_source_fails_without_uplc _ =
  with_source garbage_source (fun source ->
      with_output (fun output ->
          let sentinel = "SENTINEL-UPLC-UNCHANGED\n" in
          write output sentinel;
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          assert_bool
            ("garbage CLI compile must fail: stdout=" ^ stdout ^ " stderr="
           ^ stderr)
            (status <> 0);
          assert_bool "garbage compile must not emit UPLC"
            ( (not (Sys.file_exists output))
            || String.equal (read output) sentinel );
          assert_bool "garbage compile must not leave a .map"
            (not (Sys.file_exists (output ^ ".map")))))

let suite =
  "gen9-cli-honesty"
  >::: [ "pascard help/--help/-h advertise compile FILE, not --flagship"
         >:: test_help_usage_honesty;
         "CLI compile FILE -o locked still emits non-empty UPLC"
         >:: test_cli_compile_sha256_emits_uplc;
         "garbage CLI source exit <> 0 and publishes no UPLC"
         >:: test_garbage_cli_source_fails_without_uplc ]

let () = run_test_tt_main suite
