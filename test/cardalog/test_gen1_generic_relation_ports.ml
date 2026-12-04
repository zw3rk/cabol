(** GEN-1 — generic Cardano-relation ports before named FC heads.

    User-chosen fact/head names ([payee] / [ok]) with an exact [tx_signatory]
    body must compile as signer-present. Public typed compile must not demand
    [beneficiary] / [fc05_claim] / [hashlock]. Extra unexplained predicates
    stay fail-closed. A signer+paid extra leg is a legal GEN-3 conjunction:
    it must compile as signer+paid and evaluate the paid threshold, never as
    signer-only that ignores paid. A hashlock extra leg is a legal GEN-6
    sha256+signer slot graph: it must compile and hash live redeemer bytes,
    never as signer-only that ignores the digest. *)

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

let payee_ok_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ok(X) :- payee(X), tx_signatory(X).\n"
    a1_hex

let fc05_claim_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred beneficiary(payment_key_hash::in) is semidet.\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
     pred fc05_claim(integer::out, integer::out) is semidet.\n\
     beneficiary(\"%s\").\n\
     fc05_claim(Paid, Lower) :-\n\
    \  beneficiary(Ben),\n\
    \  tx_signatory(Ben),\n\
    \  sum(tx_output(Ben, Amount), Amount, Paid),\n\
    \  Paid >= 40,\n\
    \  tx_validity_lower(Lower),\n\
    \  Lower >= 1000.\n"
    a1_hex

let extra_fact_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred ghost(integer::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ghost(1).\n\
     ok(X) :- payee(X), tx_signatory(X).\n"
    a1_hex

let extra_goal_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred ghost(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ok(X) :- payee(X), tx_signatory(X), ghost(X).\n"
    a1_hex

let open_sesame_digest_hex =
  "d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7"

let extra_hashlock_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred hashlock(string::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     hashlock(\"%s\").\n\
     ok(X) :- payee(X), hashlock(Digest), tx_signatory(X).\n"
    a1_hex open_sesame_digest_hex

let extra_paid_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
     pred ok(integer::out) is semidet.\n\
     payee(\"%s\").\n\
     ok(Paid) :- payee(X), tx_signatory(X), sum(tx_output(X, Amount), Amount, \
     Paid), Paid >= 5.\n"
    a1_hex

let signer_ctx ~signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~output_addrs:[]
    ~validity_lower:0
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let with_redeemer redeemer = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let hashlock_ctx ~signatories ~preimage =
  with_redeemer
    (Cabol_uplc.Uplc_ast.B (Bytes.of_string preimage))
    (signer_ctx ~signatories)

let claim_ctx ~signatories ~outputs ~lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~output_addrs:outputs ~validity_lower:lower
    (Cabol_kernel.Sc_fixture.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = lower;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "ben";
       })

let assert_decoded_bytestring ~label arts =
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": artifact embeds decoded 56-hex") (includes uplc a1_hex);
  assert_bool (label ^ ": artifact excludes UTF-8 of the hex digits")
    (not (includes uplc ("#" ^ hex_of_ascii a1_hex)))

let assert_refused ~label source =
  let surface = compile_surface ~name:label source in
  assert_equal ~msg:(label ^ " surface publishes no artifact") None
    surface.Compile.artifacts;
  with_temp_pair ~prefix:("cardalog-gen1-" ^ label ^ "-") source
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

let test_payee_ok_compiles_as_signer_present _ =
  let arts = assert_arts ~label:"payee-ok" payee_ok_source in
  assert_decoded_bytestring ~label:"payee-ok" arts;
  assert_bool "28-byte payee accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "teaching atom does not satisfy a hex fact"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "payee" ])))

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the typed payee/ok route is
    retired. The locked twin is the enrolled model program
    [examples/cardalog/shared_signer.clog]: same verdicts (28-byte
    member accepts, teaching atom rejects) through the locked library
    route and the product CLI. *)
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

let cardalog_exe =
  Filename.concat project_root
    "_build/default/src/cardalog/cardalog_main.exe"

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let run_cli args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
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
    match
      Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel)
    with
    | Unix.WEXITED code -> code
    | Unix.WSIGNALED signal -> 128 + signal
    | Unix.WSTOPPED signal -> 128 + signal
  in
  (stdout, stderr, status)

let locked_arts ~label path source =
  match Locked_lower.compile ~filename:path source with
  | Error error -> assert_failure (label ^ ": locked refused " ^ error.code)
  | Ok lowered -> (
      match lowered.Locked_lower.outcome.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let test_payee_ok_public_typed_compile _ =
  skip_if
    (not (Sys.file_exists cardalog_exe))
    "cardalog_main.exe not built";
  let path =
    Filename.concat project_root "examples/cardalog/shared_signer.clog"
  in
  let source = read_file path in
  let arts = locked_arts ~label:"payee-ok-locked" path source in
  assert_bool "public compile embeds decoded 56-hex"
    (includes arts.Backend_artifacts.uplc_text a1_hex);
  assert_bool "28-byte member accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "teaching atom does not satisfy the enrolled key"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "payee" ])));
  let output = Filename.temp_file "cardalog-gen1-locked-" ".uplc" in
  (try Sys.remove output with Sys_error _ -> ());
  Fun.protect
    ~finally:(fun () -> (try Sys.remove output with Sys_error _ -> ()))
    (fun () ->
      let _stdout, stderr, status = run_cli [ "compile"; path; "-o"; output ] in
      assert_equal ~msg:("CLI compile locked must succeed: " ^ stderr) 0
        status;
      assert_bool "CLI emitted nonempty UPLC"
        (Sys.file_exists output
        && (let channel = open_in_bin output in
            Fun.protect
              ~finally:(fun () -> close_in_noerr channel)
              (fun () -> in_channel_length channel > 0))))

let test_named_fc05_claim_still_compiles _ =
  let arts = assert_arts ~label:"fc05-claim" fc05_claim_source in
  assert_decoded_bytestring ~label:"fc05-claim" arts;
  assert_bool "named fc05_claim still accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (claim_ctx ~signatories:[ a1 ] ~outputs:[ (a1, 40) ] ~lower:1000)));
  assert_bool "named fc05_claim still rejects a missing signer"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (claim_ctx ~signatories:[ "ben" ] ~outputs:[ (a1, 40) ] ~lower:1000)))

let test_extra_unexplained_predicates_fail_closed _ =
  assert_refused ~label:"extra-fact" extra_fact_source;
  assert_refused ~label:"extra-goal" extra_goal_source

let test_extra_hashlock_compiles_as_sha256_signer _ =
  let arts = assert_arts ~label:"extra-hashlock" extra_hashlock_source in
  assert_decoded_bytestring ~label:"extra-hashlock" arts;
  assert_bool "sha256+signer matching preimage accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (hashlock_ctx ~signatories:[ a1 ] ~preimage:"open-sesame")));
  assert_bool "sha256+signer digest-as-preimage rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (hashlock_ctx ~signatories:[ a1 ]
             ~preimage:(decode_hex open_sesame_digest_hex))));
  assert_bool "sha256+signer missing signer rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (hashlock_ctx ~signatories:[ "payee" ] ~preimage:"open-sesame")))

let test_extra_paid_compiles_as_signer_paid _ =
  let arts = assert_arts ~label:"extra-paid" extra_paid_source in
  assert_decoded_bytestring ~label:"extra-paid" arts;
  assert_bool "signer+paid accepts at the paid threshold"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (claim_ctx ~signatories:[ a1 ] ~outputs:[ (a1, 5) ] ~lower:0)));
  assert_bool "signer+paid rejects below the paid threshold"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (claim_ctx ~signatories:[ a1 ] ~outputs:[ (a1, 4) ] ~lower:0)));
  assert_bool "signer+paid rejects a missing signer"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (claim_ctx ~signatories:[ "payee" ] ~outputs:[ (a1, 5) ] ~lower:0)))

let () =
  run_test_tt_main
    ("GEN-1 generic relation ports"
    >::: [
           "payee/ok + tx_signatory compiles; 28-byte compare"
           >:: test_payee_ok_compiles_as_signer_present;
           "public typed compile admits payee/ok"
           >:: test_payee_ok_public_typed_compile;
           "named beneficiary/fc05_claim still compiles"
           >:: test_named_fc05_claim_still_compiles;
           "extra unexplained predicates fail closed"
           >:: test_extra_unexplained_predicates_fail_closed;
           "extra hashlock compiles as sha256+signer; eval preimage"
           >:: test_extra_hashlock_compiles_as_sha256_signer;
           "extra paid compiles as signer+paid; eval paid threshold"
           >:: test_extra_paid_compiles_as_signer_paid;
         ])
