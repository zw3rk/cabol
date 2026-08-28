(** FC03/FC04 exact bindings via the public Karda Surface.compile_located route.

    FC03: exact 56-hex a1/a2/a3 → 28 bytes; threshold 2; runtime bound 8;
    duplicate runtime signers count once; >8 fails closed.

    FC04: authority TxId is exact 64×'1' → 32 bytes, index 0. Mint-by-current
    ScriptInfo policy cannot be expressed in normal typed Karda (schema only
    has [tx.mint.quantity]); the port documents that verified blocker. The
    residual artifact remains ScriptInfo-dynamic for the quantity proxy.
    FC04 remains unqualified. *)

open OUnit2
open Cabol_karda
open Cabol_backend

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2_hex = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let a3_hex = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let authority_txid_hex = String.make 64 '1'
let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"
let alternate_policy_hex = String.make 56 'a'

let project_root =
  let rec find dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then failwith "project root"
      else find parent
  in
  find (Sys.getcwd ())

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
let a2 = decode_hex a2_hex
let a3 = decode_hex a3_hex
let authority_txid = decode_hex authority_txid_hex
let current_policy = decode_hex current_policy_hex
let alternate_policy = decode_hex alternate_policy_hex

let hex_of_ascii label =
  let buf = Buffer.create (String.length label * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    label;
  Buffer.contents buf

let read_file path =
  let channel = open_in_bin path in
  let length = in_channel_length channel in
  let contents = really_input_string channel length in
  close_in channel;
  contents

let fc03_port_path =
  Filename.concat project_root
    "examples/family/contracts/FC03-multisig-threshold/karda/port.karda"

let fc04_port_path =
  Filename.concat project_root
    "examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda"

let assert_public_arts ~label src =
  let out = Surface.compile_located ~path:label src in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": public compile failed: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string out.Compile.diagnostics))

let spending_ctx signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower:0
    ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx ~policy ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

(** Exact-code located refusal: one Error with [code], primary on [line].
    No message/56/64 fallback — a different parser error must not green this. *)
let assert_located_refusal ~label ~code ~line src =
  let out = Surface.compile_located ~path:label src in
  assert_equal ~msg:(label ^ ": no artifacts") None out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      out.diagnostics
  in
  (match errors with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": diagnostic code") code
         diag.Diagnostic.code;
       (match diag.Diagnostic.primary with
        | None -> assert_failure (label ^ ": diagnostic missing primary span")
        | Some loc ->
            assert_equal ~msg:(label ^ ": primary line") line
              loc.Diagnostic.line_start)
   | [] ->
       assert_failure
         (label ^ ": missing Error diagnostic among "
         ^ String.concat "; "
             (List.map Diagnostic.to_string out.diagnostics))
   | many ->
       assert_failure
         (label ^ ": expected exactly one Error, got "
         ^ string_of_int (List.length many) ^ ": "
         ^ String.concat "; " (List.map Diagnostic.to_string many)))

let fc03_program quoted_member =
  Printf.sprintf
    "authorized: [\"%s\"]\n\
     signed: authorized in tx`signatories\n\
     flags: int' signed\n\
     count: +/ flags\n\
     enough: count >= 1\n\
     require[\"one authorized signer\"] enough\n"
    quoted_member

(** Canonical typed family-policy FC04 shape (same bindings as port.karda). *)
let fc04_authority_program quoted_txid =
  Printf.sprintf
    "by_txid: tx`inputs`txid = \"%s\"\n\
     by_index: tx`inputs`index = 0\n\
     authority: by_txid & by_index\n\
     spent: |/ authority\n\
     minted: +/ tx`mint`quantity\n\
     one: minted = 1\n\
     ok: one & spent\n\
     require[\"one-shot mint\"] ok\n"
    quoted_txid

let test_fc03_exact_hex_public_route _ =
  let src = read_file fc03_port_path in
  assert_bool "port carries a1 hex" (includes src a1_hex);
  assert_bool "port carries a2 hex" (includes src a2_hex);
  assert_bool "port carries a3 hex" (includes src a3_hex);
  assert_bool "port has no teaching array a1/a2/a3"
    (not (includes src "[\"a1\"; \"a2\"; \"a3\"]"));
  let arts = assert_public_arts ~label:"FC03" src in
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool "artifact embeds decoded a1 hex" (includes uplc a1_hex);
  assert_bool "artifact embeds decoded a2 hex" (includes uplc a2_hex);
  assert_bool "artifact embeds decoded a3 hex" (includes uplc a3_hex);
  assert_bool "artifact excludes ASCII a1"
    (not (includes uplc ("#" ^ hex_of_ascii "a1")));
  assert_bool "artifact excludes ASCII a2"
    (not (includes uplc ("#" ^ hex_of_ascii "a2")));
  assert_bool "artifact excludes ASCII a3"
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

let test_fc04_authority_exact_hex_and_blocker _ =
  let src = read_file fc04_port_path in
  assert_bool "port carries authority TxId hex"
    (includes src authority_txid_hex);
  assert_bool "port uses index 0" (includes src "index = 0");
  assert_bool "port has no auth-tx teaching token"
    (not (includes src "auth-tx"));
  assert_bool "port documents typed mint blocker"
    (includes src "VERIFIED BLOCKER");
  let arts = assert_public_arts ~label:"FC04" src in
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool "artifact embeds decoded authority TxId hex"
    (includes uplc authority_txid_hex);
  assert_bool "artifact excludes ASCII auth-tx"
    (not (includes uplc ("#" ^ hex_of_ascii "auth-tx")));
  assert_bool "artifact has no hardcoded current-policy digest"
    (not (includes uplc current_policy_hex));
  assert_bool "artifact has no hardcoded alternate-policy digest"
    (not (includes uplc alternate_policy_hex));
  let good = [ (current_policy, [ ("nft", 1) ]) ] in
  let alt_good = [ (alternate_policy, [ ("nft", 1) ]) ] in
  assert_bool "authority+mint-one accept"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:current_policy ~entries:good
             ~input_refs:[ (authority_txid, 0) ])));
  assert_bool "dynamic alternate ScriptInfo policy accepts (residual proxy)"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:alternate_policy ~entries:alt_good
             ~input_refs:[ (authority_txid, 0) ])));
  assert_bool "wrong authority index reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:current_policy ~entries:good
             ~input_refs:[ (authority_txid, 1) ])));
  assert_bool "mint quantity 2 reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:current_policy
             ~entries:[ (current_policy, [ ("nft", 2) ]) ]
             ~input_refs:[ (authority_txid, 0) ])));
  assert_bool "missing authority reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:current_policy ~entries:good ~input_refs:[])));
  assert_bool "wrong purpose (spending) reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx [ a1 ])))

let test_keyhash_wrong_width_located _ =
  let bad = String.make 55 '0' in
  assert_located_refusal ~label:"pkh wrong width" ~code:"KARD-E2501" ~line:1
    (fc03_program bad)

let test_keyhash_nonhex_located _ =
  let bad = String.make 55 '0' ^ "g" in
  assert_located_refusal ~label:"pkh nonhex" ~code:"KARD-E2501" ~line:1
    (fc03_program bad)

let test_txid_wrong_width_located _ =
  let bad = String.make 63 '1' in
  assert_located_refusal ~label:"txid wrong width" ~code:"KARD-E2502" ~line:1
    (fc04_authority_program bad)

let test_txid_nonhex_located _ =
  let bad = String.make 63 '1' ^ "g" in
  assert_located_refusal ~label:"txid nonhex" ~code:"KARD-E2502" ~line:1
    (fc04_authority_program bad)

(** Named TxId RHS remains valid: [authority_id: "..."; by_txid: … = authority_id].
    Decode still uses the resolved literal's own span. *)
let fc04_named_authority_program quoted_txid =
  Printf.sprintf
    "authority_id: \"%s\"\n\
     by_txid: tx`inputs`txid = authority_id\n\
     by_index: tx`inputs`index = 0\n\
     authority: by_txid & by_index\n\
     spent: |/ authority\n\
     minted: +/ tx`mint`quantity\n\
     one: minted = 1\n\
     ok: one & spent\n\
     require[\"one-shot mint\"] ok\n"
    quoted_txid

let test_fc04_named_authority_txid_resolves _ =
  let arts =
    assert_public_arts ~label:"FC04-named-authority"
      (fc04_named_authority_program authority_txid_hex)
  in
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool "named authority embeds decoded TxId hex"
    (includes uplc authority_txid_hex);
  assert_bool "named authority accepts one-shot mint"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:current_policy
             ~entries:[ (current_policy, [ ("nft", 1) ]) ]
             ~input_refs:[ (authority_txid, 0) ])))

let test_fc04_named_authority_wrong_width_located _ =
  let bad = String.make 63 '1' in
  assert_located_refusal ~label:"named txid wrong width" ~code:"KARD-E2502"
    ~line:1
    (fc04_named_authority_program bad)

(** Near-width hex on the legacy vector SIGNER-COUNT path must stay teaching —
    decode is scoped to FC03 residual authorized / FC04 family authority only. *)
let test_vector_signer_count_keeps_near_width_teaching _ =
  let near = String.make 55 '0' in
  let src = Printf.sprintf "SIGNER-COUNT 1 OF \"%s\"\n" near in
  let out = Surface.compile_located ~path:"vector-teaching-near-width" src in
  match out.Compile.artifacts with
  | Some _ -> ()
  | None ->
      assert_failure
        ("vector SIGNER-COUNT must keep near-width teaching; got "
        ^ String.concat "; "
            (List.map Diagnostic.to_string out.Compile.diagnostics))

let suite =
  "fc0304-exact-bindings"
  >::: [
         "FC03 exact hex public route" >:: test_fc03_exact_hex_public_route;
         "FC04 authority exact hex + typed mint blocker"
         >:: test_fc04_authority_exact_hex_and_blocker;
         "keyhash wrong width located" >:: test_keyhash_wrong_width_located;
         "keyhash nonhex located" >:: test_keyhash_nonhex_located;
         "txid wrong width located" >:: test_txid_wrong_width_located;
         "txid nonhex located" >:: test_txid_nonhex_located;
         "FC04 named authority TxId resolves"
         >:: test_fc04_named_authority_txid_resolves;
         "FC04 named authority wrong width located"
         >:: test_fc04_named_authority_wrong_width_located;
         "vector SIGNER-COUNT keeps near-width teaching"
         >:: test_vector_signer_count_keeps_near_width_teaching;
       ]

let () = run_test_tt_main suite
