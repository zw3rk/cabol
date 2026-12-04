(** GEN-6 — generic sha256+signer without an FC06 catalog.

    User-chosen fact/head names ([payee] / [lock] / [go]) with the exact FC06
    claim slot graph must compile. The residual hashes live redeemer bytes
    (W10-D004): a matching preimage accepts, and supplying the digest itself
    as the preimage rejects. Named [buyer] / [hashlock] / [fc06_claim] remain
    a fallback. Extra paid/validity must not be stolen as hashlock-only.
    GEN-5 mint-only still compiles. Extra ghost and malformed digests
    fail-close. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let secret = "secret"

let secret_digest_hex =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let open_sesame_digest_hex =
  "d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7"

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
let secret_digest = decode_hex secret_digest_hex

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

let named_fc06_claim_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred buyer(payment_key_hash::in) is semidet.\n\
     pred hashlock(string::in) is semidet.\n\
     pred fc06_claim(payment_key_hash::out) is semidet.\n\
     buyer(\"%s\").\n\
     hashlock(\"%s\").\n\
     fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer).\n"
    a1_hex open_sesame_digest_hex

let mint_go_source =
  "pred mints_exactly_one() is semidet.\n\
   pred go() is semidet.\n\
   go :- mints_exactly_one.\n"

let extra_ghost_fact_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred ghost(integer::in) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     ghost(1).\n\
     go(X) :- payee(X), lock(Digest), tx_signatory(X).\n"
    a1_hex secret_digest_hex

let extra_ghost_goal_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred ghost(payment_key_hash::in) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     go(X) :- payee(X), lock(Digest), tx_signatory(X), ghost(X).\n"
    a1_hex secret_digest_hex

let extra_paid_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
     pred go(integer::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     go(Paid) :- payee(X), lock(Digest), tx_signatory(X), \
     sum(tx_output(X, Amount), Amount, Paid), Paid >= 5.\n"
    a1_hex secret_digest_hex

let extra_validity_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     pred go(integer::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     go(Lower) :- payee(X), lock(Digest), tx_signatory(X), \
     tx_validity_lower(Lower), Lower >= 1000.\n"
    a1_hex secret_digest_hex

let spending_plus_mint_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred mints_exactly_one() is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     go(X) :- payee(X), lock(Digest), tx_signatory(X), mints_exactly_one.\n"
    a1_hex secret_digest_hex

let odd_hex_digest_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"abc\").\n\
     go(X) :- payee(X), lock(Digest), tx_signatory(X).\n"
    a1_hex

let non_hex_digest_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"not-hex\").\n\
     go(X) :- payee(X), lock(Digest), tx_signatory(X).\n"
    a1_hex

let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"
let current_policy = decode_hex current_policy_hex

let signer_ctx ~signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~output_addrs:[]
    ~validity_lower:0
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let with_redeemer redeemer = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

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

let eval_ok arts ctx = Eval_reference.evaluate_validator_with_data arts ctx

let hashlock_ctx ~signatories ~preimage =
  with_redeemer
    (Cabol_uplc.Uplc_ast.B (Bytes.of_string preimage))
    (signer_ctx ~signatories)

let assert_decoded_bytestring ~label arts =
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": artifact embeds decoded 56-hex") (includes uplc a1_hex);
  assert_bool (label ^ ": artifact excludes UTF-8 of the hex digits")
    (not (includes uplc ("#" ^ hex_of_ascii a1_hex)))

let assert_refused ~label source =
  let surface = compile_surface ~name:label source in
  assert_equal ~msg:(label ^ " surface publishes no artifact") None
    surface.Compile.artifacts;
  with_temp_pair ~prefix:("cardalog-gen6-" ^ label ^ "-") source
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
            (label ^ " must not lower a named FC06 catalog residual")
            (not
               (includes (String.lowercase_ascii failure.Cardalog_tooling.message)
                  "fc06_claim")))

let test_payee_lock_go_compiles_and_evals_preimage _ =
  assert_bool "generic source has no FC06 catalog names"
    (not
       (includes payee_lock_go_source "buyer"
       || includes payee_lock_go_source "hashlock"
       || includes payee_lock_go_source "fc06_claim"));
  let arts = assert_arts ~label:"payee-lock-go" payee_lock_go_source in
  assert_decoded_bytestring ~label:"payee-lock-go" arts;
  assert_bool "matching ASCII secret preimage accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts (hashlock_ctx ~signatories:[ a1 ] ~preimage:secret)));
  assert_bool "W10-D004 digest-as-preimage rejects"
    (Eval_reference.is_failure
       (eval_ok arts
          (hashlock_ctx ~signatories:[ a1 ] ~preimage:secret_digest)));
  assert_bool "wrong preimage bytes reject"
    (Eval_reference.is_failure
       (eval_ok arts (hashlock_ctx ~signatories:[ a1 ] ~preimage:"guess")));
  assert_bool "missing signer rejects"
    (Eval_reference.is_failure
       (eval_ok arts (hashlock_ctx ~signatories:[ "payee" ] ~preimage:secret)))

let test_named_fc06_claim_still_compiles _ =
  let arts = assert_arts ~label:"named-fc06-claim" named_fc06_claim_source in
  assert_decoded_bytestring ~label:"named-fc06-claim" arts;
  assert_bool "named fc06_claim matching preimage accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts
          (hashlock_ctx ~signatories:[ a1 ] ~preimage:"open-sesame")));
  assert_bool "named fc06_claim digest-as-preimage rejects"
    (Eval_reference.is_failure
       (eval_ok arts
          (hashlock_ctx ~signatories:[ a1 ]
             ~preimage:(decode_hex open_sesame_digest_hex))));
  assert_bool "named fc06_claim missing signer rejects"
    (Eval_reference.is_failure
       (eval_ok arts
          (hashlock_ctx ~signatories:[ "buyer" ] ~preimage:"open-sesame")))

let test_gen5_mint_only_still_compiles _ =
  let arts = assert_arts ~label:"mint-go" mint_go_source in
  assert_equal ~msg:"mint residual mode" (Some Backend_artifacts.Residual)
    arts.Backend_artifacts.residual_mode;
  let one_token = [ (current_policy, [ ("nft", 1) ]) ] in
  assert_bool "GEN-5 mint-only one-token mint accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts (minting_ctx ~entries:one_token ~input_refs:[])));
  assert_bool "GEN-5 mint-only empty mint rejects"
    (Eval_reference.is_failure
       (eval_ok arts (minting_ctx ~entries:[] ~input_refs:[])))

let test_extra_ghost_malformed_and_stolen_legs_fail_close _ =
  assert_refused ~label:"extra-ghost-fact" extra_ghost_fact_source;
  assert_refused ~label:"extra-ghost-goal" extra_ghost_goal_source;
  assert_refused ~label:"extra-paid" extra_paid_source;
  assert_refused ~label:"extra-validity" extra_validity_source;
  assert_refused ~label:"spending-plus-mint" spending_plus_mint_source;
  let odd = compile_surface ~name:"odd-hex" odd_hex_digest_source in
  assert_equal ~msg:"odd hex publishes no artifact" None odd.Compile.artifacts;
  assert_bool
    ("odd hex must be CLOG-E2780, got " ^ diagnostic_codes odd)
    (includes (diagnostic_codes odd) "CLOG-E2780");
  let bad = compile_surface ~name:"non-hex" non_hex_digest_source in
  assert_equal ~msg:"non-hex publishes no artifact" None bad.Compile.artifacts;
  assert_bool
    ("non-hex must be CLOG-E2780, got " ^ diagnostic_codes bad)
    (includes (diagnostic_codes bad) "CLOG-E2780")

let () =
  run_test_tt_main
    ("GEN-6 generic sha256+signer without FC06 names"
    >::: [
           "payee/lock/go compiles; eval preimage vs digest-as-preimage"
           >:: test_payee_lock_go_compiles_and_evals_preimage;
           "named fc06_claim/buyer/hashlock still compiles"
           >:: test_named_fc06_claim_still_compiles;
           "GEN-5 mint-only mints_exactly_one still compiles"
           >:: test_gen5_mint_only_still_compiles;
           "extra ghost / malformed digest / extra paid-validity fail-close"
           >:: test_extra_ghost_malformed_and_stolen_legs_fail_close;
         ])
