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

(* FAM-1: the canonical/vector routes are retired — Surface.compile_located
   now reports KARD-SURFACE-RETIRED with no artifacts instead of compiling.
   The retired shape phrase pins which surface the source drove. *)
let assert_retired_located ~label ~shape src =
  let out = Surface.compile_located ~path:label src in
  assert_equal ~msg:(label ^ ": retired route must not emit artifacts")
    None out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      out.diagnostics
  in
  (match errors with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": diagnostic code") "KARD-SURFACE-RETIRED"
         diag.Diagnostic.code;
       assert_bool
         (label ^ ": expected " ^ shape ^ ", got: "
         ^ Diagnostic.to_string diag)
         (includes (Diagnostic.to_string diag) shape)
   | _ ->
       assert_failure
         (label ^ ": expected exactly one Error, got "
         ^ string_of_int (List.length errors) ^ ": "
         ^ String.concat "; "
             (List.map Diagnostic.to_string out.diagnostics)))

(* FAM-1: every located refusal on these routes is now the retirement —
   the retired shape phrase and its line pin which surface the source
   drove. *)
let assert_retired_refusal ~label ~shape ~line src =
  let out = Surface.compile_located ~path:label src in
  assert_equal ~msg:(label ^ ": no artifacts") None out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      out.diagnostics
  in
  (match errors with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": diagnostic code") "KARD-SURFACE-RETIRED"
         diag.Diagnostic.code;
       (match diag.Diagnostic.primary with
        | None -> assert_failure (label ^ ": diagnostic missing primary span")
        | Some loc ->
            assert_equal ~msg:(label ^ ": primary line") line
              loc.Diagnostic.line_start);
       assert_bool
         (label ^ ": expected " ^ shape ^ ", got: "
         ^ Diagnostic.to_string diag)
         (includes (Diagnostic.to_string diag) shape)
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
  (* FAM-1: the exact-binding route is retired — the port now refuses. *)
  assert_retired_located ~label:"FC03" ~shape:"retired canonical array route"
    src

let test_fc04_exact_public_route _ =
  let src = read_file fc04_port_path in
  assert_bool "port carries authority TxId hex"
    (includes src authority_txid_hex);
  assert_bool "port uses index 0" (includes src "index = 0");
  assert_bool "port has no auth-tx teaching token"
    (not (includes src "auth-tx"));
  assert_bool "port states current_policy"
    (includes src "current_policy");
  assert_bool "port is not Family_policy proxy"
    (not (includes src "|/"));
  assert_bool "Family_policy declines shipped port"
    (Array_live.family_policy_declines src);
  (* FAM-1: the exact-binding route is retired — the port now refuses. *)
  assert_retired_located ~label:"FC04" ~shape:"retired canonical array route"
    src

let test_keyhash_wrong_width_located _ =
  let bad = String.make 55 '0' in
  assert_retired_refusal ~label:"pkh wrong width"
    ~shape:"retired canonical array route" ~line:1 (fc03_program bad)

let test_keyhash_nonhex_located _ =
  let bad = String.make 55 '0' ^ "g" in
  assert_retired_refusal ~label:"pkh nonhex"
    ~shape:"retired canonical array route" ~line:1 (fc03_program bad)

let test_txid_wrong_width_located _ =
  let bad = String.make 63 '1' in
  assert_retired_refusal ~label:"txid wrong width"
    ~shape:"retired canonical array route" ~line:1 (fc04_exact_program bad)

let test_txid_nonhex_located _ =
  let bad = String.make 63 '1' ^ "g" in
  assert_retired_refusal ~label:"txid nonhex"
    ~shape:"retired canonical array route" ~line:1 (fc04_exact_program bad)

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

let test_fc04_named_authority_txid_resolves _ =
  (* FAM-1: the named-authority route is retired — the source now refuses. *)
  assert_retired_located ~label:"FC04-named-authority"
    ~shape:"retired canonical array route"
    (fc04_named_authority_program authority_txid_hex)

let test_fc04_named_authority_wrong_width_located _ =
  let bad = String.make 63 '1' in
  assert_retired_refusal ~label:"named txid wrong width"
    ~shape:"retired canonical array route" ~line:1
    (fc04_named_authority_program bad)

(** − SIGNER of an exact 56-hex PaymentKeyHash must decode to 28 bytes, so a
    ScriptContext whose signatory is that hash accepts. Passing the raw hex
    string through the residual builder compares against the 56-char text. *)
let test_vector_signer_56_hex_accepts_decoded_pkh _ =
  let src = Printf.sprintf "SIGNER \"%s\"\n" a1_hex in
  (* FAM-1: the vector route is retired — the leg now refuses. *)
  assert_retired_located ~label:"vector SIGNER 56-hex"
    ~shape:"retired residual-vector route" src

(** − Near-digest widths are botched 56-hex attempts, not teaching labels. *)
let test_vector_signer_near_width_refuses _ =
  assert_retired_refusal ~label:"SIGNER 55-hex"
    ~shape:"retired residual-vector route" ~line:1
    (Printf.sprintf "SIGNER \"%s\"\n" (String.make 55 '0'));
  assert_retired_refusal ~label:"SIGNER 57-hex"
    ~shape:"retired residual-vector route" ~line:1
    (Printf.sprintf "SIGNER \"%s\"\n" (String.make 57 '0'))

(** + Teaching short labels stay unchanged. *)
let test_vector_signer_teaching_ben_unchanged _ =
  (* FAM-1: the vector route is retired — the leg now refuses. *)
  assert_retired_located ~label:"vector SIGNER ben"
    ~shape:"retired residual-vector route" "SIGNER \"ben\"\n"

let test_vector_signer_count_near_width_refuses _ =
  let near = String.make 55 '0' in
  let src = Printf.sprintf "SIGNER-COUNT 1 OF \"%s\"\n" near in
  assert_retired_refusal ~label:"vector SIGNER-COUNT 55-hex"
    ~shape:"retired residual-vector route" ~line:1 src

(** − PAID-TO of an exact 56-hex PaymentKeyHash must decode to 28 bytes, so a
    ScriptContext whose output payment credential is that hash accepts. *)
let test_vector_paid_to_56_hex_accepts_decoded_pkh _ =
  let src = Printf.sprintf "PAID-TO \"%s\" >= 1\n" a1_hex in
  (* FAM-1: the vector route is retired — the leg now refuses. *)
  assert_retired_located ~label:"vector PAID-TO 56-hex"
    ~shape:"retired residual-vector route" src

(** − Near-digest widths are botched 56-hex attempts, not teaching labels. *)
let test_vector_paid_to_near_width_refuses _ =
  assert_retired_refusal ~label:"PAID-TO 55-hex"
    ~shape:"retired residual-vector route" ~line:1
    (Printf.sprintf "PAID-TO \"%s\" >= 1\n" (String.make 55 '0'));
  assert_retired_refusal ~label:"PAID-TO 57-hex"
    ~shape:"retired residual-vector route" ~line:1
    (Printf.sprintf "PAID-TO \"%s\" >= 1\n" (String.make 57 '0'))

(** + Teaching short labels stay unchanged. *)
let test_vector_paid_to_teaching_ben_unchanged _ =
  (* FAM-1: the vector route is retired — the leg now refuses. *)
  assert_retired_located ~label:"vector PAID-TO ben"
    ~shape:"retired residual-vector route" "PAID-TO \"ben\" >= 1\n"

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

(** − Family paid-only uses the same 56-hex → 28-byte decode as PAID-TO. *)
let test_family_paid_56_hex_accepts_decoded_pkh _ =
  let src = family_paid_only a1_hex 1 in
  (* FAM-1: the canonical route is retired — the source now refuses. *)
  assert_retired_located ~label:"family paid 56-hex"
    ~shape:"retired canonical array route" src

let test_family_paid_near_width_refuses _ =
  assert_retired_refusal ~label:"family paid 55-hex"
    ~shape:"retired canonical array route" ~line:1
    (family_paid_only (String.make 55 '0') 1);
  assert_retired_refusal ~label:"family paid 57-hex"
    ~shape:"retired canonical array route" ~line:1
    (family_paid_only (String.make 57 '0') 1)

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
