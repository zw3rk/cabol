(** GEN-4 — unfold one non-recursive helper; public compile FILE owns the product.

    [signed(X) :- tx_signatory(X)] used by [ok] must inline into the query body
    so [Surface.compile] produces artifacts and evaluates the signer. CLI
    [cardalog compile FILE -o OUT] (no [--flagship]) must compile that source
    the same way. Recursive helpers and extra ghost predicates fail-close.
    GEN-3 paid-sum [go] without a helper still compiles. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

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

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let a1 = decode_hex a1_hex

(** Printable 28-byte padded payee key (FAM-2): the go-paid source spells it
    as validated 56-hex; the contexts carry the same decoded bytes. *)
let ben_key = "ben" ^ String.make 25 '_'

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

let helper_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     signed(X) :- tx_signatory(X).\n\
     ok(X) :- payee(X), signed(X).\n"
    a1_hex

let go_paid_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred go(integer::out) is semidet.\n\
   go(Paid) :- sum(tx_output(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\", Amount), Amount, Paid), Paid >= 40.\n"

let recursive_helper_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     signed(X) :- signed(X).\n\
     ok(X) :- payee(X), signed(X).\n"
    a1_hex

let extra_ghost_fact_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred ghost(integer::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ghost(1).\n\
     signed(X) :- tx_signatory(X).\n\
     ok(X) :- payee(X), signed(X).\n"
    a1_hex

let extra_ghost_goal_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred ghost(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     signed(X) :- tx_signatory(X).\n\
     ok(X) :- payee(X), signed(X), ghost(X).\n"
    a1_hex

let parse_error_source = "this is not a CardaLog Horn program\n"

let signer_ctx ~signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~output_addrs:[]
    ~validity_lower:0
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let paid_ctx ~outputs =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~output_addrs:outputs ~validity_lower:0
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let assert_decoded_bytestring ~label arts =
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": artifact embeds decoded 56-hex") (includes uplc a1_hex);
  assert_bool (label ^ ": artifact excludes UTF-8 of the hex digits")
    (not (includes uplc ("#" ^ hex_of_ascii a1_hex)))

let assert_refused ~label source =
  let surface = compile_surface ~name:label source in
  assert_equal ~msg:(label ^ " surface publishes no artifact") None
    surface.Compile.artifacts;
  with_temp_pair ~prefix:("cardalog-gen4-" ^ label ^ "-") source
    (fun input output ->
      match
        Cardalog_tooling.compile_public_structured ~input_file:input
          ~output_file:output
      with
      | Ok _ -> assert_failure (label ^ " public compile unexpectedly succeeded")
      | Error failure ->
          assert_bool (label ^ " public compile must not emit UPLC")
            (not (Sys.file_exists output));
          assert_bool
            (label ^ " must not lower a vault residual")
            (not (includes failure.Cardalog_tooling.message "fc05_claim")))

let gen4_cli () =
  match Sys.getenv_opt "CARDALOG_GEN4_CLI" with
  | Some path -> path
  | None -> assert_failure "CARDALOG_GEN4_CLI is not set"

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let cli = gen4_cli () in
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

let test_helper_signed_ok_compiles_and_evals_signer _ =
  let arts = assert_arts ~label:"helper-signed-ok" helper_source in
  assert_decoded_bytestring ~label:"helper-signed-ok" arts;
  assert_bool "28-byte payee accepts after helper unfold"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "teaching atom does not satisfy a hex fact"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "payee" ])))

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the typed helper route is
    retired. The helper *policy* (signer-gated allow-list) moves to a
    locked module: the [signed/2] helper threads [TxInfo] (locked
    [tx_signer/2] takes [(tx_info, key)]) and [payee] is called after
    [signed] binds [X], satisfying the [in]-mode flow per LD-D3. *)
let helper_locked_source =
  ":- module(helper_signer, [ok/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   \n\
   :- plutus(v3).\n\
   :- export_validator(ok/1).\n\
   :- traversal_bound(tx_signer/2, signatories_of(1)).\n\
   :- predicate(payee/1).\n\
   :- argument(payee/1, 1, payment_key_hash, in).\n\
   :- determinism(payee/1, semidet).\n\
   :- predicate(signed/2).\n\
   :- argument(signed/2, 1, tx_info, in).\n\
   :- argument(signed/2, 2, payment_key_hash, out).\n\
   :- determinism(signed/2, semidet).\n\
   \n\
   payee(pkh('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3')).\n\
   \n\
   signed(TxInfo, X) :- tx_signer(TxInfo, X).\n\
   \n\
   ok(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-\n\
       signed(TxInfo, X),\n\
       payee(X).\n"

let locked_arts ~label source =
  match Locked_lower.compile ~filename:(label ^ ".clog") source with
  | Error error -> assert_failure (label ^ ": locked refused " ^ error.code)
  | Ok lowered -> (
      match lowered.Locked_lower.outcome.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let test_cli_compile_file_owns_helper_source _ =
  with_temp_pair ~prefix:"cardalog-gen4-cli-locked-" helper_locked_source
    (fun input output ->
      write input helper_locked_source;
      let status, stdout, stderr =
        run_cli [ "compile"; input; "-o"; output ]
      in
      assert_equal
        ~msg:("CLI compile locked helper must succeed: stdout=" ^ stdout
       ^ " stderr=" ^ stderr)
        0 status;
      assert_bool "CLI compile FILE emitted UPLC" (Sys.file_exists output);
      let uplc = read output in
      assert_bool "CLI UPLC is nonempty" (String.length (String.trim uplc) > 0);
      assert_bool "CLI UPLC embeds decoded 56-hex" (includes uplc a1_hex);
      assert_bool "CLI must not require --flagship"
        (not (includes (stdout ^ stderr) "--flagship")));
  let arts = locked_arts ~label:"helper-locked" helper_locked_source in
  assert_bool "28-byte payee accepts after helper unfold"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "teaching atom rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "payee" ])))

let test_go_paid_sum_without_helper_still_compiles _ =
  let arts = assert_arts ~label:"go-paid" go_paid_source in
  assert_bool "40 lovelace to ben accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (paid_ctx ~outputs:[ (ben_key, 40) ])));
  assert_bool "39 lovelace to ben is below the paid threshold"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (paid_ctx ~outputs:[ (ben_key, 39) ])))

let test_recursive_helper_and_extra_ghost_fail_close _ =
  assert_refused ~label:"recursive-helper" recursive_helper_source;
  assert_refused ~label:"extra-ghost-fact" extra_ghost_fact_source;
  assert_refused ~label:"extra-ghost-goal" extra_ghost_goal_source

let test_cli_does_not_swallow_parse_errors _ =
  with_temp_pair ~prefix:"cardalog-gen4-cli-parse-" parse_error_source
    (fun input output ->
      let status, stdout, stderr =
        run_cli [ "compile"; input; "-o"; output ]
      in
      assert_bool
        ("CLI parse error must fail: stdout=" ^ stdout ^ " stderr=" ^ stderr)
        (status <> 0);
      assert_bool "parse error must not emit UPLC" (not (Sys.file_exists output));
      assert_bool "parse error must stay a parse failure"
        (includes stderr "CLOG-LC2-E-PARSE"
        || includes (String.lowercase_ascii stderr) "parse"))

let () =
  run_test_tt_main
    ("GEN-4 helper unfold and compile FILE"
    >::: [
           "signed helper + ok compiles; eval signer"
           >:: test_helper_signed_ok_compiles_and_evals_signer;
           "CLI compile FILE -o owns helper source (no --flagship)"
           >:: test_cli_compile_file_owns_helper_source;
           "GEN-3 go paid-sum without helper still compiles"
           >:: test_go_paid_sum_without_helper_still_compiles;
           "recursive helper / extra ghost fail-close"
           >:: test_recursive_helper_and_extra_ghost_fail_close;
           "CLI compile FILE does not swallow parse errors"
           >:: test_cli_does_not_swallow_parse_errors;
         ])
