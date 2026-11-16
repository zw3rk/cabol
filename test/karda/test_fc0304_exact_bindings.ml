(** FC03/FC04 exact bindings via the public Karda Surface.compile_located route.

    FC03: exact 56-hex a1/a2/a3 → 28 bytes; threshold 2; runtime bound 8;
    duplicate runtime signers count once; >8 fails closed.

    FC04: authority TxId is exact 64×'1' → 32 bytes, index 0. Typed source
    states authority count == 1 and exactly one current-policy asset with
    quantity 1. Public compile fuses Array IR idioms via Array_live (not
    Family_policy / vector / hardcoded policy). *)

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

(** Exact typed minting idiom (same ops as the shipped port). *)
let fc04_exact_program quoted_txid =
  Printf.sprintf
    "by_txid: tx`inputs`txid = \"%s\"\n\
     by_index: tx`inputs`index = 0\n\
     authority_matches: by_txid & by_index\n\
     authority_once: (+/ int' authority_matches) = 1\n\
     under_current: tx`mint`policy = script_info`current_policy\n\
     current_asset_count: (+/ int' under_current) = 1\n\
     selected_qty: tx`mint`quantity where under_current\n\
     current_quantity: +/ selected_qty\n\
     mint_exactly_one: current_asset_count & (current_quantity = 1)\n\
     ok: authority_once & mint_exactly_one\n\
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

let test_fc04_exact_public_route _ =
  let src = read_file fc04_port_path in
  assert_bool "port carries authority TxId hex"
    (includes src authority_txid_hex);
  (* The enrolled port is the locked subset rewrite: the locked index
     projection spells [`index] with a bracket. *)
  assert_bool "port uses index 0"
    (includes src "index = 0" || includes src "`index] = 0");
  assert_bool "port has no auth-tx teaching token"
    (not (includes src "auth-tx"));
  (* The enrolled port is the locked subset rewrite: the current policy
     is the Minting narrow's currency projection. *)
  assert_bool "port states current_policy"
    (includes src "current_policy" || includes src "currencySymbol");
  assert_bool "port is not Family_policy proxy"
    (not (includes src "|/"));
  assert_bool "Family_policy declines shipped port"
    (Array_live.family_policy_declines src);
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
  assert_bool "dynamic alternate ScriptInfo policy accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:alternate_policy ~entries:alt_good
             ~input_refs:[ (authority_txid, 0) ])));
  assert_bool "wrong authority index reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:current_policy ~entries:good
             ~input_refs:[ (authority_txid, 1) ])));
  assert_bool "missing current-policy mint reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (minting_ctx ~policy:current_policy
             ~entries:[ (alternate_policy, [ ("nft", 1) ]) ]
             ~input_refs:[ (authority_txid, 0) ])));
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
  if !Surface.retirement_enabled then (

    let bad = String.make 55 '0' in
    assert_located_refusal ~label:"pkh wrong width" ~code:"KARD-SURFACE-RETIRED" ~line:1
      (fc03_program bad)
  ) else (

    let bad = String.make 55 '0' in
    assert_located_refusal ~label:"pkh wrong width" ~code:"KARD-E2501" ~line:1
      (fc03_program bad)
  )


let test_keyhash_nonhex_located _ =
  if !Surface.retirement_enabled then (

    let bad = String.make 55 '0' ^ "g" in
    assert_located_refusal ~label:"pkh nonhex" ~code:"KARD-SURFACE-RETIRED" ~line:1
      (fc03_program bad)
  ) else (

    let bad = String.make 55 '0' ^ "g" in
    assert_located_refusal ~label:"pkh nonhex" ~code:"KARD-E2501" ~line:1
      (fc03_program bad)
  )


let test_txid_wrong_width_located _ =
  if !Surface.retirement_enabled then (

    let bad = String.make 63 '1' in
    assert_located_refusal ~label:"txid wrong width" ~code:"KARD-SURFACE-RETIRED" ~line:1
      (fc04_exact_program bad)
  ) else (

    let bad = String.make 63 '1' in
    assert_located_refusal ~label:"txid wrong width" ~code:"KARD-E2502" ~line:1
      (fc04_exact_program bad)
  )


let test_txid_nonhex_located _ =
  if !Surface.retirement_enabled then (

    let bad = String.make 63 '1' ^ "g" in
    assert_located_refusal ~label:"txid nonhex" ~code:"KARD-SURFACE-RETIRED" ~line:1
      (fc04_exact_program bad)
  ) else (

    let bad = String.make 63 '1' ^ "g" in
    assert_located_refusal ~label:"txid nonhex" ~code:"KARD-E2502" ~line:1
      (fc04_exact_program bad)
  )


let fc04_named_authority_program quoted_txid =
  Printf.sprintf
    "authority_id: \"%s\"\n\
     by_txid: tx`inputs`txid = authority_id\n\
     by_index: tx`inputs`index = 0\n\
     authority_matches: by_txid & by_index\n\
     authority_once: (+/ int' authority_matches) = 1\n\
     under_current: tx`mint`policy = script_info`current_policy\n\
     current_asset_count: (+/ int' under_current) = 1\n\
     selected_qty: tx`mint`quantity where under_current\n\
     current_quantity: +/ selected_qty\n\
     mint_exactly_one: current_asset_count & (current_quantity = 1)\n\
     ok: authority_once & mint_exactly_one\n\
     require[\"one-shot mint\"] ok\n"
    quoted_txid

(** FAM-1 item 5: the named-authority idiom is a retired canonical-array
    shape — the public route refuses it (no artifacts, no eval). *)
let test_fc04_named_authority_txid_resolves _ =
  if !Surface.retirement_enabled then (

    assert_located_refusal ~label:"FC04-named-authority"
      ~code:"KARD-SURFACE-RETIRED" ~line:1
      (fc04_named_authority_program authority_txid_hex)
  ) else (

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
  )


let test_fc04_named_authority_wrong_width_located _ =
  if !Surface.retirement_enabled then (

    let bad = String.make 63 '1' in
    assert_located_refusal ~label:"named txid wrong width" ~code:"KARD-SURFACE-RETIRED"
      ~line:1
      (fc04_named_authority_program bad)
  ) else (

    let bad = String.make 63 '1' in
    assert_located_refusal ~label:"named txid wrong width" ~code:"KARD-E2502"
      ~line:1
      (fc04_named_authority_program bad)
  )


(** FAM-1 item 5: the residual-vector SIGNER route is retired — the
    56-hex decode discipline below never runs; the route refuses. *)
let test_vector_signer_56_hex_accepts_decoded_pkh _ =
  if !Surface.retirement_enabled then (

    let src = Printf.sprintf "SIGNER \"%s\"\n" a1_hex in
    assert_located_refusal ~label:"vector SIGNER 56-hex"
      ~code:"KARD-SURFACE-RETIRED" ~line:1 src
  ) else (

    let src = Printf.sprintf "SIGNER \"%s\"\n" a1_hex in
    let arts = assert_public_arts ~label:"vector SIGNER 56-hex" src in
    assert_bool "56-hex SIGNER accepts the 28-byte signatory of that hash"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts (spending_ctx [ a1 ])));
    assert_bool "56-hex SIGNER rejects a teaching-label signatory"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts
            (spending_ctx [ "ben" ])))
  )


(** − Near-digest widths are botched 56-hex attempts, not teaching labels. *)
let test_vector_signer_near_width_refuses _ =
  if !Surface.retirement_enabled then (

    assert_located_refusal ~label:"SIGNER 55-hex" ~code:"KARD-SURFACE-RETIRED" ~line:1
      (Printf.sprintf "SIGNER \"%s\"\n" (String.make 55 '0'));
    assert_located_refusal ~label:"SIGNER 57-hex" ~code:"KARD-SURFACE-RETIRED" ~line:1
      (Printf.sprintf "SIGNER \"%s\"\n" (String.make 57 '0'))
  ) else (

    assert_located_refusal ~label:"SIGNER 55-hex" ~code:"KARD-E2501" ~line:1
      (Printf.sprintf "SIGNER \"%s\"\n" (String.make 55 '0'));
    assert_located_refusal ~label:"SIGNER 57-hex" ~code:"KARD-E2501" ~line:1
      (Printf.sprintf "SIGNER \"%s\"\n" (String.make 57 '0'))
  )


(** FAM-1 item 5: retired with the vector SIGNER route (no eval). *)
let test_vector_signer_teaching_ben_unchanged _ =
  if !Surface.retirement_enabled then (

    assert_located_refusal ~label:"vector SIGNER ben"
      ~code:"KARD-SURFACE-RETIRED" ~line:1 "SIGNER \"ben\"\n"
  ) else (

    let arts = assert_public_arts ~label:"vector SIGNER ben" "SIGNER \"ben\"\n" in
    assert_bool "SIGNER ben accepts ben"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (spending_ctx [ "ben" ])));
    assert_bool "SIGNER ben rejects another label"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts
            (spending_ctx [ "cust" ])))
  )


let test_vector_signer_count_near_width_refuses _ =
  if !Surface.retirement_enabled then (

    let near = String.make 55 '0' in
    let src = Printf.sprintf "SIGNER-COUNT 1 OF \"%s\"\n" near in
    assert_located_refusal ~label:"vector SIGNER-COUNT 55-hex" ~code:"KARD-SURFACE-RETIRED"
      ~line:1 src
  ) else (

    let near = String.make 55 '0' in
    let src = Printf.sprintf "SIGNER-COUNT 1 OF \"%s\"\n" near in
    assert_located_refusal ~label:"vector SIGNER-COUNT 55-hex" ~code:"KARD-E2501"
      ~line:1 src
  )


(** FAM-1 item 5: retired with the vector PAID-TO route (no eval). *)
let paid_ctx addr amount =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~output_addrs:[ (addr, amount) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

(** − PAID-TO of an exact 56-hex PaymentKeyHash must decode to 28 bytes, so a
    ScriptContext whose output payment credential is that hash accepts. *)

let test_vector_paid_to_56_hex_accepts_decoded_pkh _ =
  if !Surface.retirement_enabled then (

    let src = Printf.sprintf "PAID-TO \"%s\" >= 1\n" a1_hex in
    assert_located_refusal ~label:"vector PAID-TO 56-hex"
      ~code:"KARD-SURFACE-RETIRED" ~line:1 src
  ) else (

    let src = Printf.sprintf "PAID-TO \"%s\" >= 1\n" a1_hex in
    let arts = assert_public_arts ~label:"vector PAID-TO 56-hex" src in
    assert_bool "56-hex PAID-TO accepts the 28-byte payment credential"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts (paid_ctx a1 1)));
    assert_bool "56-hex PAID-TO rejects a teaching-label address"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts (paid_ctx "ben" 1)))
  )


(** − Near-digest widths are botched 56-hex attempts, not teaching labels. *)
let test_vector_paid_to_near_width_refuses _ =
  if !Surface.retirement_enabled then (

    assert_located_refusal ~label:"PAID-TO 55-hex" ~code:"KARD-SURFACE-RETIRED" ~line:1
      (Printf.sprintf "PAID-TO \"%s\" >= 1\n" (String.make 55 '0'));
    assert_located_refusal ~label:"PAID-TO 57-hex" ~code:"KARD-SURFACE-RETIRED" ~line:1
      (Printf.sprintf "PAID-TO \"%s\" >= 1\n" (String.make 57 '0'))
  ) else (

    assert_located_refusal ~label:"PAID-TO 55-hex" ~code:"KARD-E2501" ~line:1
      (Printf.sprintf "PAID-TO \"%s\" >= 1\n" (String.make 55 '0'));
    assert_located_refusal ~label:"PAID-TO 57-hex" ~code:"KARD-E2501" ~line:1
      (Printf.sprintf "PAID-TO \"%s\" >= 1\n" (String.make 57 '0'))
  )


(** FAM-1 item 5: retired with the vector PAID-TO route (no eval). *)
let test_vector_paid_to_teaching_ben_unchanged _ =
  if !Surface.retirement_enabled then (

    assert_located_refusal ~label:"vector PAID-TO ben"
      ~code:"KARD-SURFACE-RETIRED" ~line:1 "PAID-TO \"ben\" >= 1\n"
  ) else (

    let arts =
      assert_public_arts ~label:"vector PAID-TO ben" "PAID-TO \"ben\" >= 1\n"
    in
    assert_bool "PAID-TO ben accepts ben"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts (paid_ctx "ben" 1)));
    assert_bool "PAID-TO ben rejects another label"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts (paid_ctx "cust" 1)))
  )


let family_paid_only addr need =
  Printf.sprintf
    "credentials: credential' tx`outputs`address\n\
     matches: credentials = \"%s\"\n\
     selected: tx`outputs`value where matches\n\
     paid: +/ selected\n\
     paid_lovelace: lovelace' paid\n\
     ok: paid_lovelace >= %d\n\
     require[\"x\"] ok\n"
    addr need

(** FAM-1 item 5: the family paid-only idiom is a retired canonical-array
    shape — the 56-hex decode below never runs; the route refuses. *)
let test_family_paid_56_hex_accepts_decoded_pkh _ =
  if !Surface.retirement_enabled then (

    let src = family_paid_only a1_hex 1 in
    assert_located_refusal ~label:"family paid 56-hex"
      ~code:"KARD-SURFACE-RETIRED" ~line:1 src
  ) else (

    let src = family_paid_only a1_hex 1 in
    let arts = assert_public_arts ~label:"family paid 56-hex" src in
    assert_bool "family 56-hex paid accepts the 28-byte payment credential"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts (paid_ctx a1 1)));
    assert_bool "family 56-hex paid rejects a teaching-label address"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts (paid_ctx "ben" 1)))
  )


let test_family_paid_near_width_refuses _ =
  if !Surface.retirement_enabled then (

    assert_located_refusal ~label:"family paid 55-hex" ~code:"KARD-SURFACE-RETIRED"
      ~line:1
      (family_paid_only (String.make 55 '0') 1);
    assert_located_refusal ~label:"family paid 57-hex" ~code:"KARD-SURFACE-RETIRED"
      ~line:1
      (family_paid_only (String.make 57 '0') 1)
  ) else (

    assert_located_refusal ~label:"family paid 55-hex" ~code:"KARD-E2501"
      ~line:1
      (family_paid_only (String.make 55 '0') 1);
    assert_located_refusal ~label:"family paid 57-hex" ~code:"KARD-E2501"
      ~line:1
      (family_paid_only (String.make 57 '0') 1)
  )


let suite =
  "fc0304-exact-bindings"
  >::: [
         "FC03 exact hex public route" >:: test_fc03_exact_hex_public_route;
         "FC04 exact public route" >:: test_fc04_exact_public_route;
         "keyhash wrong width located" >:: test_keyhash_wrong_width_located;
         "keyhash nonhex located" >:: test_keyhash_nonhex_located;
         "txid wrong width located" >:: test_txid_wrong_width_located;
         "txid nonhex located" >:: test_txid_nonhex_located;
         "FC04 named authority TxId resolves"
         >:: test_fc04_named_authority_txid_resolves;
         "FC04 named authority wrong width located"
         >:: test_fc04_named_authority_wrong_width_located;
         "vector SIGNER 56-hex accepts decoded pkh"
         >:: test_vector_signer_56_hex_accepts_decoded_pkh;
         "vector SIGNER near-width refuses"
         >:: test_vector_signer_near_width_refuses;
         "vector SIGNER teaching ben unchanged"
         >:: test_vector_signer_teaching_ben_unchanged;
         "vector SIGNER-COUNT near-width refuses"
         >:: test_vector_signer_count_near_width_refuses;
         "vector PAID-TO 56-hex accepts decoded pkh"
         >:: test_vector_paid_to_56_hex_accepts_decoded_pkh;
         "vector PAID-TO near-width refuses"
         >:: test_vector_paid_to_near_width_refuses;
         "vector PAID-TO teaching ben unchanged"
         >:: test_vector_paid_to_teaching_ben_unchanged;
         "family paid 56-hex accepts decoded pkh"
         >:: test_family_paid_56_hex_accepts_decoded_pkh;
         "family paid near-width refuses"
         >:: test_family_paid_near_width_refuses;
       ]

let () = run_test_tt_main suite
