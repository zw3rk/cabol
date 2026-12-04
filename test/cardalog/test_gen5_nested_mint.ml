(** GEN-5 — finite helper DAG unfold and minting without an FC04 catalog.

    A chain [signed] + [approved] + [ok] is three Horn rules. GEN-4
    [unfold_one_nonrecursive_helper] only inlined exactly two, so this DAG
    must unfold until one query remains. [go :- mints_exactly_one] compiles
    as Minting under a user head, without [fc04_*] / [oneshot] /
    [authority_spent]. Extra ghost and cyclic helpers stay fail-closed.
    GEN-4's single [signed] helper still compiles. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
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

let dag_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred approved(payment_key_hash::out) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     signed(X) :- tx_signatory(X).\n\
     approved(X) :- payee(X), signed(X).\n\
     ok(X) :- approved(X).\n"
    a1_hex

let gen4_helper_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     signed(X) :- tx_signatory(X).\n\
     ok(X) :- payee(X), signed(X).\n"
    a1_hex

let mint_go_source =
  "pred mints_exactly_one() is semidet.\n\
   pred go() is semidet.\n\
   go :- mints_exactly_one.\n"

let cyclic_helpers_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred approved(payment_key_hash::out) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     signed(X) :- approved(X).\n\
     approved(X) :- signed(X).\n\
     ok(X) :- approved(X).\n"
    a1_hex

let extra_ghost_fact_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred approved(payment_key_hash::out) is semidet.\n\
     pred ghost(integer::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ghost(1).\n\
     signed(X) :- tx_signatory(X).\n\
     approved(X) :- payee(X), signed(X).\n\
     ok(X) :- approved(X).\n"
    a1_hex

let spending_plus_mint_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred mints_exactly_one() is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ok(X) :- payee(X), tx_signatory(X), mints_exactly_one.\n"
    a1_hex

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

let assert_decoded_bytestring ~label arts =
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": artifact embeds decoded 56-hex") (includes uplc a1_hex);
  assert_bool (label ^ ": artifact excludes UTF-8 of the hex digits")
    (not (includes uplc ("#" ^ hex_of_ascii a1_hex)))

let assert_refused ~label source =
  let surface = compile_surface ~name:label source in
  assert_equal ~msg:(label ^ " surface publishes no artifact") None
    surface.Compile.artifacts;
  with_temp_pair ~prefix:("cardalog-gen5-" ^ label ^ "-") source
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
            (not (includes failure.Cardalog_tooling.message "fc05_claim"));
          assert_bool
            (label ^ " must not lower an FC04 catalog residual")
            (not
               (includes (String.lowercase_ascii failure.Cardalog_tooling.message)
                  "fc04")))

let test_two_level_helper_dag_compiles_and_evals_signer _ =
  let arts = assert_arts ~label:"helper-dag" dag_source in
  assert_decoded_bytestring ~label:"helper-dag" arts;
  assert_bool "28-byte payee accepts after DAG unfold"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "teaching atom does not satisfy a hex fact"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "payee" ])))

let test_mint_user_head_compiles_as_minting _ =
  assert_bool "mint source has no FC04 catalog names"
    (not
       (includes mint_go_source "fc04_"
       || includes mint_go_source "oneshot"
       || includes mint_go_source "authority_spent"));
  let arts = assert_arts ~label:"mint-go" mint_go_source in
  assert_equal ~msg:"mint residual mode" (Some Backend_artifacts.Residual)
    arts.Backend_artifacts.residual_mode;
  let uplc = String.lowercase_ascii arts.Backend_artifacts.uplc_text in
  assert_bool "mint UPLC must not bake FC04 catalog names"
    (not (includes uplc "fc04" || includes uplc "oneshot"));
  let one_token = [ (current_policy, [ ("nft", 1) ]) ] in
  assert_bool "one-token mint accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~entries:one_token ~input_refs:[])));
  assert_bool "empty mint rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~entries:[] ~input_refs:[])));
  assert_bool "quantity two rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~entries:[ (current_policy, [ ("nft", 2) ]) ]
             ~input_refs:[])));
  assert_bool "spending purpose rejects a mint residual"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])))

let test_gen4_single_signed_helper_still_compiles _ =
  let arts = assert_arts ~label:"gen4-signed" gen4_helper_source in
  assert_decoded_bytestring ~label:"gen4-signed" arts;
  assert_bool "GEN-4 single helper still accepts the payee"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "GEN-4 single helper still rejects a teaching atom"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "payee" ])))

let test_cyclic_helpers_and_extra_ghost_fail_close _ =
  assert_refused ~label:"cyclic-helpers" cyclic_helpers_source;
  assert_refused ~label:"extra-ghost-fact" extra_ghost_fact_source;
  assert_refused ~label:"spending-plus-mint" spending_plus_mint_source

let () =
  run_test_tt_main
    ("GEN-5 helper DAG unfold and minting without FC04"
    >::: [
           "two-level helper DAG compiles; eval signer"
           >:: test_two_level_helper_dag_compiles_and_evals_signer;
           "mint-only mints_exactly_one user head compiles as Minting"
           >:: test_mint_user_head_compiles_as_minting;
           "GEN-4 single signed helper still compiles"
           >:: test_gen4_single_signed_helper_still_compiles;
           "cyclic helpers / extra ghost / spending+mint fail-close"
           >:: test_cyclic_helpers_and_extra_ghost_fail_close;
         ])
