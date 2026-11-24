(** GEN-9 — CLI usage does not require [--flagship] on product compile.

    Lane 94 r25 (ADDENDUM 12(3)(7)): the flagship route is retired.
    Public [cardalog compile FILE] owns lowering of the locked twin.
    Help must not advertise [--flagship fc01|fc03|fc05] as required on the
    product compile lines. [cardalog plan FILE] has no locked entry and
    pins the recorded-gap refusal. Garbage still fail-closes. *)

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

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the typed payee/ok route is
    retired. Compile cells move to the locked twin (the enrolled model
    program); the [plan] cell has no locked entry and becomes a
    recorded-gap refusal pin (see lode/GAPS.md). *)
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

(** Lane 94 r25: RECORDED GAP — [cardalog plan] has no locked entry
    (locked modules refuse [plan] with CLOG-LOCKED-ROUTE; non-locked
    sources refuse with located CLOG-SURFACE-RETIRED, no artifact).
    General planning from a [.clog] policy is unavailable until a locked
    plan route lands. See lode/GAPS.md. *)
let test_plan_without_flagship _ =
  with_temp_source ~prefix:"cardalog-gen9-plan-payee-ok-" payee_ok_source
    (fun input ->
      let status, stdout, stderr = run_cli [ "plan"; input ] in
      let text = combined stdout stderr in
      assert_equal
        ~msg:
          ("plan of a non-locked source refuses retired: stdout=" ^ stdout
         ^ " stderr=" ^ stderr)
        1 status;
      assert_bool "plan refuses with CLOG-SURFACE-RETIRED"
        (includes text "CLOG-SURFACE-RETIRED");
      assert_bool "the refusal is located at 1:1" (includes text ":1:1"))

let test_compile_file_without_flagship_emits_uplc _ =
  with_temp_pair ~prefix:"cardalog-gen9-compile-payee-ok-"
    locked_payee_ok_source (fun input output ->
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

(* B3 (review r25): the GEN-8 overlay ships, so compiling the locked
   source WITH --flagship fc01 must still work (exit 0, real UPLC),
   announcing the overlay loudly rather than requiring it. *)
let test_compile_with_flagship_fc01_still_works _ =
  with_temp_pair ~prefix:"cardalog-gen9-flagship-payee-ok-"
    locked_payee_ok_source (fun input output ->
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
      assert_bool "CLI --flagship announces the GEN-8 overlay"
        (includes stderr "GEN-8");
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
      assert_bool "garbage source refuses the retired surface"
        (includes stderr "CLOG-SURFACE-RETIRED");
      assert_bool "the refusal is located at 1:1"
        (includes stderr ":1:1"))

let () =
  run_test_tt_main
    ("GEN-9 CLI usage does not require --flagship"
    >::: [
           "help product compile/plan lines do not require --flagship"
           >:: test_help_does_not_require_flagship;
           "--help product compile/plan lines do not require --flagship"
           >:: test_long_help_does_not_require_flagship;
           "plan of a non-locked source refuses retired (recorded gap)"
           >:: test_plan_without_flagship;
           "compile locked FILE -o without --flagship still emits UPLC"
           >:: test_compile_file_without_flagship_emits_uplc;
           "compile of the locked source with --flagship fc01 still works"
           >:: test_compile_with_flagship_fc01_still_works;
           "compile of garbage source refuses retired"
           >:: test_garbage_source_compile_fail_closes;
         ])
