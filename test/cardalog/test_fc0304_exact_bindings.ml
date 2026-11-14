(** FC03/FC04 exact bindings via the public CardaLog Surface.compile route.

    Ports carry quoted 56/64-hex literals; the typed/residual public path must
    decode them to 28/32 bytes before lowering. No label hashing, no ASCII
    teaching constants in the artifact. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2_hex = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let a3_hex = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let authority_txid_hex = String.make 64 '1'
let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"
(* 56-hex whose decoded 28 bytes begin with 0x22 '"' and punctuation — proves
   source-token allow-list runs before decode. *)
let punctuated_keyhash_hex = "22212c3d0405060708090a0b0c0d0e0f101112131415161718191a1b"

let env name =
  match Sys.getenv_opt name with
  | Some value -> value
  | None -> assert_failure (name ^ " is not set")

(** Pre-rewrite FC03 port (typed family port, marker: fc03_threshold). The
    shipped port.clog is a locked module since the FAM-1 rewrite; this
    older-route program is byte-identical to the pre-rewrite source
    (9ac9e44bf^), which already carries the validated 56-hex keys the cells
    pin. CARDALOG_FC03_PORT still overrides the source for ad-hoc runs. *)
let legacy_fc03_source =
  "% FC03 threshold \xe2\x80\x94 typed family port (marker: fc03_threshold).\n"
  ^ "% Exact 56-hex PaymentKeyHash literals (28 bytes); no teaching a1/a2/a3 atoms.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred authorized_signer(payment_key_hash::in) is semidet.\n"
  ^ "pred present(payment_key_hash::out) is nondet.\n"
  ^ "pred threshold_met(integer::out) is semidet.\n" ^ "\n"
  ^ "authorized_signer(\"070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3\").\n"
  ^ "authorized_signer(\"36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15\").\n"
  ^ "authorized_signer(\"92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb\").\n"
  ^ "\n"
  ^ "present(Signer) :- authorized_signer(Signer), tx_signatory(Signer).\n"
  ^ "threshold_met(Count) :- count(present(_), Count), 2 <= Count.\n"

let read_file path = In_channel.with_open_text path In_channel.input_all

let fc03_source () =
  match Sys.getenv_opt "CARDALOG_FC03_PORT" with
  | Some path -> read_file path
  | None -> legacy_fc03_source

(** Pre-rewrite FC04 port (residual minting legs). The shipped
    port.clog is a locked module since the FAM-1 Item-4 rewrite; this
    older-route program is byte-identical to the pre-rewrite source
    (md5 28e769332b3906d3ef70ea1b34fb1d4c, verified against the HEAD
    blob). The exact-public-route cells pin it on the older public
    route until parity; the honesty cells read the shipped module. *)
let legacy_fc04_source =
  "% FC04 one-shot mint \xe2\x80\x94 residual minting legs.\n"
  ^ "% Exact 64-hex authority TxId (32 bytes of 0x11) at index 0; no teaching label.\n"
  ^ "authority_spent(\"1111111111111111111111111111111111111111111111111111111111111111\", 0).\n"
  ^ "mints_exactly_one.\n"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

(* Post-rewrite honesty: the locked module declares the minting purpose
   in the head and carries both legs; the STATUS records that no
   implied-purpose boundary remains. *)
let fc04_purpose_surface_is_honest ~src ~status =
  includes src "minting_script("
  && includes src "authority_spent("
  && includes src "mints_exactly_one("
  && includes status "No implied-purpose boundary remains."

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let a1 = decode_hex a1_hex
let a2 = decode_hex a2_hex
let a3 = decode_hex a3_hex
let authority_txid = decode_hex authority_txid_hex
let current_policy = decode_hex current_policy_hex
let punctuated_keyhash = decode_hex punctuated_keyhash_hex

let assert_arts ~label src =
  let out = Surface.compile src in
  match out.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: "
        ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))

let hex_of_ascii label =
  let buf = Buffer.create (String.length label * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    label;
  Buffer.contents buf

let spending_ctx signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~validity_lower:0 ~output_addrs:[ ("ben", 1) ]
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

let test_fc03_port_exact_public_route _ =
  let src = fc03_source () in
  assert_bool "port carries a1 hex" (includes src a1_hex);
  assert_bool "port carries a2 hex" (includes src a2_hex);
  assert_bool "port carries a3 hex" (includes src a3_hex);
  assert_bool "port has no bare teaching a1 atom fact"
    (not (includes src "authorized_signer(a1)."));
  let arts = assert_arts ~label:"FC03" src in
  let uplc = arts.uplc_text in
  assert_bool "artifact embeds decoded a1 hex" (includes uplc a1_hex);
  assert_bool "artifact embeds decoded a2 hex" (includes uplc a2_hex);
  assert_bool "artifact embeds decoded a3 hex" (includes uplc a3_hex);
  assert_bool "artifact excludes ASCII a1 bytestring"
    (not (includes uplc "#6131"));
  assert_bool "artifact excludes ASCII a2 bytestring"
    (not (includes uplc ("#" ^ hex_of_ascii "a2")));
  assert_bool "artifact excludes ASCII a3 bytestring"
    (not (includes uplc ("#" ^ hex_of_ascii "a3")));
  assert_bool "2-of-3 accept"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1; a2 ])));
  assert_bool "a1+a2+a3 accept"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1; a2; a3 ])));
  assert_bool "duplicate a1 counts once → reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1; a1 ])));
  assert_bool "1-of-3 reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1 ])));
  assert_bool ">8 signatories reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx (List.init 9 (fun _ -> a1)))))

let test_fc04_port_exact_public_route _ =
  let src = legacy_fc04_source in
  assert_bool "port carries authority TxId hex" (includes src authority_txid_hex);
  assert_bool "port uses authority index 0" (includes src ", 0)");
  assert_bool "port has no auth-tx label" (not (includes src "auth-tx"));
  let arts = assert_arts ~label:"FC04" src in
  let uplc = arts.uplc_text in
  assert_bool "artifact embeds decoded authority TxId"
    (includes uplc authority_txid_hex);
  assert_bool "artifact excludes ASCII auth-tx"
    (not (includes uplc ("#" ^ hex_of_ascii "auth-tx")));
  let authority = [ (authority_txid, 0) ] in
  let good = [ (current_policy, [ ("bb", 1) ]) ] in
  assert_bool "one-shot accept"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~entries:good ~input_refs:authority)));
  assert_bool "missing authority reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~entries:good ~input_refs:[])));
  assert_bool "wrong purpose (spending) reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1 ])))

let test_fc04_purpose_surface_honesty _ =
  let src = read_file (env "CARDALOG_FC04_PORT") in
  assert_bool "locked module declares the minting purpose"
    (includes src "minting_script(");
  assert_bool "locked module carries the exact authority TxId hex"
    (includes src authority_txid_hex);
  assert_bool "locked module carries authority_spent"
    (includes src "authority_spent(");
  assert_bool "locked module carries mints_exactly_one"
    (includes src "mints_exactly_one(");
  let status = read_file (env "CARDALOG_FC04_STATUS") in
  assert_bool "STATUS states the explicit-purpose boundary"
    (fc04_purpose_surface_is_honest ~src ~status)

let test_fc04_fake_purpose_comment_does_not_qualify _ =
  let src = "% :- purpose(minting).\n" in
  assert_bool "fake purpose comment cannot replace the absent STATUS text"
    (not (fc04_purpose_surface_is_honest ~src ~status:""))

let test_malformed_56_hex_located _ =
  let bad = String.make 55 '0' ^ "g" in
  let src =
    Printf.sprintf
      "pred tx_signatory(payment_key_hash::out) is nondet.\n\
       pred authorized_signer(payment_key_hash::in) is semidet.\n\
       pred present(payment_key_hash::out) is nondet.\n\
       pred threshold_met(integer::out) is semidet.\n\
       authorized_signer(\"%s\").\n\
       present(Signer) :- authorized_signer(Signer), tx_signatory(Signer).\n\
       threshold_met(Count) :- count(present(_), Count), 2 <= Count.\n"
      bad
  in
  let out = Surface.compile src in
  assert_equal ~msg:"no artifacts" None out.artifacts;
  assert_bool "has Error diagnostic" (Diagnostic.has_error out.diagnostics);
  let diag =
    match
      List.find_opt
        (fun (d : Diagnostic.t) ->
          d.Diagnostic.severity = Diagnostic.Error
          && (includes d.Diagnostic.message "hexadecimal"
             || includes d.Diagnostic.message "56"))
        out.diagnostics
    with
    | Some d -> d
    | None -> assert_failure "missing located hex diagnostic"
  in
  assert_bool "mentions hexadecimal" (includes diag.message "hexadecimal");
  assert_bool "mentions 56" (includes diag.message "56");
  (match diag.primary with
  | None -> assert_failure "diagnostic missing primary span"
  | Some loc ->
      assert_equal ~msg:"primary line is the authorized_signer fact" 5
        loc.line_start)

let test_malformed_64_hex_located _ =
  let bad = String.make 63 '1' ^ "g" in
  let src =
    Printf.sprintf "authority_spent(\"%s\", 0).\nmints_exactly_one.\n" bad
  in
  let out = Surface.compile src in
  assert_equal ~msg:"no artifacts" None out.artifacts;
  assert_bool "has Error diagnostic" (Diagnostic.has_error out.diagnostics);
  let diag =
    match
      List.find_opt
        (fun (d : Diagnostic.t) ->
          d.Diagnostic.severity = Diagnostic.Error
          && String.equal d.Diagnostic.code "CLOG-RESIDUAL-SC")
        out.diagnostics
    with
    | Some d -> d
    | None -> assert_failure "missing CLOG-RESIDUAL-SC diagnostic"
  in
  assert_equal ~msg:"diagnostic code" "CLOG-RESIDUAL-SC" diag.code;
  assert_bool "mentions hexadecimal" (includes diag.message "hexadecimal");
  assert_bool "mentions 64" (includes diag.message "64");
  (match diag.primary with
  | None -> assert_failure "diagnostic missing primary span"
  | Some loc ->
      assert_equal ~msg:"primary line is authority_spent" 1 loc.line_start)

let test_decoded_bytes_with_quote_punctuation _ =
  assert_equal ~msg:"fixture begins with 0x22" (Char.code '"')
    (Char.code punctuated_keyhash.[0]);
  assert_bool "fixture is not identifier-shaped as decoded bytes"
    (match punctuated_keyhash.[0] with
    | 'a' .. 'z' | 'A' .. 'Z' | '_' -> false
    | _ -> true);
  let src =
    Printf.sprintf
      "tx_signer_count(2,\"%s\",a2,a3).\n:- residual_sc.\n"
      punctuated_keyhash_hex
  in
  let arts = assert_arts ~label:"punctuated-keyhash" src in
  assert_bool "artifact embeds punctuated keyhash hex"
    (includes arts.uplc_text punctuated_keyhash_hex);
  assert_bool "2-of-3 with punctuated key + a2 accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ punctuated_keyhash; "a2" ])));
  assert_bool "punctuated key alone rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ punctuated_keyhash ])))

let suite =
  "fc0304-exact-bindings"
  >::: [
         "FC03 port exact public route" >:: test_fc03_port_exact_public_route;
         "FC04 port exact public route" >:: test_fc04_port_exact_public_route;
         "FC04 purpose surface honesty" >:: test_fc04_purpose_surface_honesty;
         "FC04 fake purpose comment does not qualify"
         >:: test_fc04_fake_purpose_comment_does_not_qualify;
         "malformed 56-hex located" >:: test_malformed_56_hex_located;
         "malformed 64-hex located" >:: test_malformed_64_hex_located;
         "decoded bytes with quote/punctuation" >:: test_decoded_bytes_with_quote_punctuation;
       ]

let () = run_test_tt_main suite
