(** GEN-9 — CLI usage does not require [--flagship] on product compile/plan.

    Public [cardalog compile FILE] owns lowering. [--flagship] may remain in
    argv as an optional catalog overlay and is ignored for lowering (GEN-8).
    Help must not advertise [--flagship fc01|fc03|fc05] as required on the
    product compile or plan lines. [cardalog plan FILE] of a GEN-1 [payee]/[ok]
    signer source without [--flagship] must not be a missing-flagship error.
    Parse/IO errors still fail-close. *)

open OUnit2

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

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

let with_temp_source ~prefix source k =
  let input = Filename.temp_file prefix ".clog" in
  write input source;
  Fun.protect
    ~finally:(fun () -> try Sys.remove input with Sys_error _ -> ())
    (fun () -> k input)

(* GEN-1 payee/ok signer source from test_gen1_generic_relation_ports.ml. *)
let payee_ok_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ok(X) :- payee(X), tx_signatory(X).\n"
    a1_hex

let parse_error_source = "this is not a CardaLog Horn program\n"

let gen9_cli () =
  match Sys.getenv_opt "CARDALOG_GEN9_CLI" with
  | Some path -> path
  | None -> assert_failure "CARDALOG_GEN9_CLI is not set"

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let cli = gen9_cli () in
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

let combined stdout stderr = stdout ^ stderr

let lines_of text = String.split_on_char '\n' text

let catalog_flagship_token = "--flagship fc01|fc03|fc05"

let honesty_words text =
  includes text "optional"
  || includes text "ignored for lowering"
  || includes text "catalog overlay"
  || includes text "not required"

let missing_flagship text =
  let lower = String.lowercase_ascii text in
  includes lower "missing --flagship"
  || includes lower "missing required option --flagship"
  || includes lower "requires --flagship"

let product_compile_line help =
  List.find_opt
    (fun line ->
      includes line "compile FILE"
      && not (includes line "--family-diagnostic")
      && not (includes line "--source "))
    (lines_of help)

let product_plan_line help =
  List.find_opt
    (fun line -> includes line "plan FILE" && not (includes line "--family-diagnostic"))
    (lines_of help)

let presents_required_flagship line =
  includes line catalog_flagship_token && not (honesty_words line)

let assert_help_honest ~label args =
  let status, stdout, stderr = run_cli args in
  let help = combined stdout stderr in
  assert_equal
    ~msg:(label ^ " must exit 0: stdout=" ^ stdout ^ " stderr=" ^ stderr)
    0 status;
  assert_bool (label ^ " must contain compile FILE: " ^ help)
    (includes help "compile FILE");
  (match product_compile_line help with
  | None ->
      assert_failure
        (label ^ " must have a product compile FILE line: " ^ help)
  | Some line ->
      assert_bool
        (label
       ^ " product compile line must not present --flagship fc01|fc03|fc05 as \
          required: " ^ line)
        (not (presents_required_flagship line)));
  (match product_plan_line help with
  | None ->
      assert_failure (label ^ " must have a product plan FILE line: " ^ help)
  | Some line ->
      assert_bool
        (label
       ^ " product plan line must not present --flagship fc01|fc03|fc05 as \
          required: " ^ line)
        (not (presents_required_flagship line)));
  if includes help "--flagship" then
    assert_bool
      (label
     ^ " help still mentions --flagship, so it must say optional / ignored for \
        lowering / catalog overlay: " ^ help)
      (honesty_words help)

let test_help_does_not_require_flagship _ = assert_help_honest ~label:"help" [ "help" ]

let test_long_help_does_not_require_flagship _ =
  assert_help_honest ~label:"--help" [ "--help" ]

let test_plan_without_flagship _ =
  with_temp_source ~prefix:"cardalog-gen9-plan-payee-ok-" payee_ok_source
    (fun input ->
      let status, stdout, stderr = run_cli [ "plan"; input ] in
      let text = combined stdout stderr in
      assert_bool
        ("plan FILE without --flagship must not be a missing-flagship error: \
          status=" ^ string_of_int status ^ " stdout=" ^ stdout ^ " stderr="
       ^ stderr)
        (not (missing_flagship text));
      if status = 0 then
        assert_bool
          ("plan FILE without --flagship must print a documented plan: stdout="
         ^ stdout)
          (includes stdout "cardalog.lc1a.plan.v1"
          || includes stdout "cardalog.c8.plan.v1"
          || includes stdout "bounded-auth"
          || includes stdout "\"command\": \"plan\""
          || includes stdout "plan")
      else
        assert_bool
          ("plan FILE without --flagship must be a documented bounded-auth plan \
            (not a catalog requirement): stdout=" ^ stdout ^ " stderr=" ^ stderr)
          (includes text "CLOG-LC2" || includes text "bounded-auth"
          || includes text "cardalog plan:"))

let test_compile_file_without_flagship_emits_uplc _ =
  with_temp_pair ~prefix:"cardalog-gen9-compile-payee-ok-" payee_ok_source
    (fun input output ->
      let status, stdout, stderr = run_cli [ "compile"; input; "-o"; output ] in
      assert_equal
        ~msg:
          ("CLI compile FILE -o must succeed: stdout=" ^ stdout ^ " stderr="
         ^ stderr)
        0 status;
      assert_bool "CLI compile FILE emitted UPLC" (Sys.file_exists output);
      let uplc = read output in
      assert_bool "CLI UPLC is nonempty" (String.length (String.trim uplc) > 0);
      assert_bool "CLI UPLC embeds decoded 56-hex" (includes uplc a1_hex);
      assert_bool "CLI must not require --flagship"
        (not (missing_flagship (combined stdout stderr))))

let test_compile_with_flagship_fc01_still_works _ =
  with_temp_pair ~prefix:"cardalog-gen9-flagship-payee-ok-" payee_ok_source
    (fun input output ->
      let status, stdout, stderr =
        run_cli [ "compile"; input; "--flagship"; "fc01"; "-o"; output ]
      in
      assert_equal
        ~msg:
          ("CLI --flagship fc01 must still succeed: stdout=" ^ stdout
         ^ " stderr=" ^ stderr)
        0 status;
      assert_bool "CLI --flagship emitted UPLC" (Sys.file_exists output);
      let uplc = read output in
      assert_bool "CLI --flagship UPLC is nonempty"
        (String.length (String.trim uplc) > 0);
      assert_bool "CLI --flagship UPLC embeds decoded 56-hex"
        (includes uplc a1_hex);
      assert_bool "CLI --flagship must not print missing-flagship"
        (not (missing_flagship (combined stdout stderr))))

let test_garbage_source_compile_fail_closes _ =
  with_temp_pair ~prefix:"cardalog-gen9-garbage-" parse_error_source
    (fun input output ->
      let status, stdout, stderr = run_cli [ "compile"; input; "-o"; output ] in
      assert_bool
        ("CLI garbage source must fail: stdout=" ^ stdout ^ " stderr=" ^ stderr)
        (status <> 0);
      assert_bool "garbage source must not emit UPLC"
        (not (Sys.file_exists output));
      assert_bool "garbage source must stay a parse failure"
        (includes stderr "CLOG-LC2-E-PARSE"
        || includes (String.lowercase_ascii stderr) "parse"))

let () =
  run_test_tt_main
    ("GEN-9 CLI usage does not require --flagship"
    >::: [
           "help product compile/plan lines do not require --flagship"
           >:: test_help_does_not_require_flagship;
           "--help product compile/plan lines do not require --flagship"
           >:: test_long_help_does_not_require_flagship;
           "plan FILE of GEN-1 payee/ok without --flagship is not missing-flagship"
           >:: test_plan_without_flagship;
           "compile FILE -o without --flagship still emits UPLC"
           >:: test_compile_file_without_flagship_emits_uplc;
           "compile FILE --flagship fc01 -o of the same source still works"
           >:: test_compile_with_flagship_fc01_still_works;
           "compile of garbage source exit <> 0"
           >:: test_garbage_source_compile_fail_closes;
         ])
