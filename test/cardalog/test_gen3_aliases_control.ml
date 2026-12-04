(** GEN-3 — generic paid-sum and signer+paid+validity ports.

    User-chosen fact/head names ([payee] / [go]) with the exact paid-sum or
    fc05_claim slot graph must compile. Named [shared_paid_to] /
    [beneficiary] / [fc05_claim] remain fallbacks. Extra unexplained
    predicates stay fail-closed. *)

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

(** Printable 28-byte padded payee keys (FAM-2): the sources below spell
    these as validated 56-hex; the contexts carry the same decoded bytes. *)
let ben_key = "ben" ^ String.make 25 '_'
let other_key = "other" ^ String.make 23 '_'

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

let go_paid_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred go(integer::out) is semidet.\n\
   go(Paid) :- sum(tx_output(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\", Amount), Amount, Paid), Paid >= 40.\n"

let named_paid_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\", Amount), Amount, Paid), Paid >= \
   40.\n"

let payee_go_claim_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
     pred go(integer::out, integer::out) is semidet.\n\
     payee(\"%s\").\n\
     go(Paid, Lower) :-\n\
    \  payee(Ben),\n\
    \  tx_signatory(Ben),\n\
    \  sum(tx_output(Ben, Amount), Amount, Paid),\n\
    \  Paid >= 40,\n\
    \  tx_validity_lower(Lower),\n\
    \  Lower >= 1000.\n"
    a1_hex

let named_fc05_claim_source =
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

let extra_ghost_fact_paid_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred go(integer::out) is semidet.\n\
   ghost(1).\n\
   go(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= 40.\n"

let extra_ghost_goal_paid_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred go(integer::out) is semidet.\n\
   go(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= 40, ghost(1).\n"

let paid_ctx ~outputs =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~output_addrs:outputs ~validity_lower:0
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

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
  with_temp_pair ~prefix:("cardalog-gen3-" ^ label ^ "-") source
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
            (label ^ " must not lower a named vault residual")
            (not (includes failure.Cardalog_tooling.message "fc05_claim")))

let eval_ok arts ctx = Eval_reference.evaluate_validator_with_data arts ctx

let test_go_paid_sum_compiles_and_evals_threshold _ =
  let arts = assert_arts ~label:"go-paid" go_paid_source in
  assert_bool "40 lovelace to ben accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts (paid_ctx ~outputs:[ (ben_key, 40) ])));
  assert_bool "39 lovelace to ben is below the paid threshold"
    (Eval_reference.is_failure
       (eval_ok arts (paid_ctx ~outputs:[ (ben_key, 39) ])));
  assert_bool "40 lovelace to another payee does not satisfy ben"
    (Eval_reference.is_failure
       (eval_ok arts (paid_ctx ~outputs:[ (other_key, 40) ])))

let test_payee_go_signer_paid_validity_compiles_and_evals _ =
  let arts = assert_arts ~label:"payee-go-claim" payee_go_claim_source in
  assert_decoded_bytestring ~label:"payee-go-claim" arts;
  assert_bool "signer+paid+validity accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts
          (claim_ctx ~signatories:[ a1 ] ~outputs:[ (a1, 40) ] ~lower:1000)));
  assert_bool "missing signer rejects"
    (Eval_reference.is_failure
       (eval_ok arts
          (claim_ctx ~signatories:[ "payee" ] ~outputs:[ (a1, 40) ] ~lower:1000)));
  assert_bool "paid threshold is evaluated"
    (Eval_reference.is_failure
       (eval_ok arts
          (claim_ctx ~signatories:[ a1 ] ~outputs:[ (a1, 39) ] ~lower:1000)));
  assert_bool "validity threshold is evaluated"
    (Eval_reference.is_failure
       (eval_ok arts
          (claim_ctx ~signatories:[ a1 ] ~outputs:[ (a1, 40) ] ~lower:999)))

let test_named_paid_and_fc05_claim_still_compile _ =
  let paid_arts = assert_arts ~label:"named-paid" named_paid_source in
  assert_bool "named shared_paid_to still accepts 40 to ben"
    (Eval_reference.is_unit_success
       (eval_ok paid_arts (paid_ctx ~outputs:[ (ben_key, 40) ])));
  assert_bool "named shared_paid_to still rejects 39 to ben"
    (Eval_reference.is_failure
       (eval_ok paid_arts (paid_ctx ~outputs:[ (ben_key, 39) ])));
  let claim_arts = assert_arts ~label:"named-fc05-claim" named_fc05_claim_source in
  assert_decoded_bytestring ~label:"named-fc05-claim" claim_arts;
  assert_bool "named fc05_claim still accepts"
    (Eval_reference.is_unit_success
       (eval_ok claim_arts
          (claim_ctx ~signatories:[ a1 ] ~outputs:[ (a1, 40) ] ~lower:1000)));
  assert_bool "named fc05_claim still rejects a missing signer"
    (Eval_reference.is_failure
       (eval_ok claim_arts
          (claim_ctx ~signatories:[ "ben" ] ~outputs:[ (a1, 40) ] ~lower:1000)))

let test_extra_ghost_on_generic_paid_fail_closes _ =
  assert_refused ~label:"extra-ghost-fact" extra_ghost_fact_paid_source;
  assert_refused ~label:"extra-ghost-goal" extra_ghost_goal_paid_source

let () =
  run_test_tt_main
    ("GEN-3 generic paid and signer+paid+validity ports"
    >::: [
           "go head + paid-sum body compiles; eval paid threshold"
           >:: test_go_paid_sum_compiles_and_evals_threshold;
           "payee/go signer+paid+validity compiles; eval signer+pay+time"
           >:: test_payee_go_signer_paid_validity_compiles_and_evals;
           "named shared_paid_to / fc05_claim still compile"
           >:: test_named_paid_and_fc05_claim_still_compile;
           "extra ghost predicate on generic paid graph fail-closes"
           >:: test_extra_ghost_on_generic_paid_fail_closes;
         ])
