(* WO-OX-PASCARD-PURPOSE-LEGS-P0 — purpose coherence and conjunctive teaching
   legs. Public compile must stamp source purpose on the runtime guard and
   retain every checked require in source order (or refuse with one located
   unsupported-teaching-lowering diagnostic and no artifacts). *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module Diag = Cabol_backend.Diagnostic
module OL = Cabol_common.Optimization_level

let pkh_alice = "alice"
let pkh_bob = "bob"
let pkh_ben = "ben"

(* FAM-2 (user decision 2026-11-03): sources that pin a fixed signer or a
   fixed paid-to party must declare it as a const spelling a frozen 28-byte
   key. [key_ben] reuses the family frozen ben credential; [key_alice] is a
   clearly synthetic frozen key. Fixture vectors that must match carry the
   decoded keys; non-matching negatives keep short names as arbitrary bytes. *)
let frozen_ben_hex =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let frozen_alice_hex =
  "a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1"
let frozen_carol_hex =
  "c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2"

let compile src = Cabol_pascard.Pascard.compile_source src

let arts_of ~label src =
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | Some a -> a
  | None ->
      assert_failure
        (label ^ ": expected artifacts; diagnostics="
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let spending_ctx ?(signatories = [ pkh_alice ]) ?(validity_lower = 0)
    ?(outputs = [ (pkh_ben, 40) ]) ?(redeemer_bytes = "") () =
  let base =
    Fx.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
      (Fx.c01_accept_fixture ())
  in
  if redeemer_bytes = "" then base
  else
    match base with
    | Cabol_uplc.Uplc_ast.Constr (tag, [ txinfo; _; script_info ]) ->
        Cabol_uplc.Uplc_ast.Constr
          ( tag,
            [
              txinfo;
              Cabol_uplc.Uplc_ast.B (Bytes.of_string redeemer_bytes);
              script_info;
            ] )
    | data -> data

let minting_ctx ?(policy = String.make 28 'p') ?(entries = [])
    ?(input_refs = []) () =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries) ~input_refs
    (Fx.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex: " ^ hex)

let key_ben = decode_hex frozen_ben_hex
let key_alice = decode_hex frozen_alice_hex
let key_carol = decode_hex frozen_carol_hex

let assert_unit ~label arts data =
  let ev = Eval.evaluate_validator_with_data arts data in
  assert_bool
    (label ^ ": expected unit success; got " ^ Eval.string_of_outcome ev)
    (Eval.is_unit_success ev)

let assert_fail ~label arts data =
  let ev = Eval.evaluate_validator_with_data arts data in
  assert_bool
    (label ^ ": expected failure; got " ^ Eval.string_of_outcome ev)
    (Eval.is_failure ev)

(** Distinct from PASC-P5-E020 (extra/default case arm). *)
let unsupported_code = "PASC-P5-E022"

let unsupported_message =
  "unsupported teaching lowering: this checked require combination has no \
   correct residual lowerer"

let assert_exact_unsupported ~label ~line ~col_start ~col_end src =
  let dir = Filename.temp_dir "purpose_legs_" "" in
  let src_path = Filename.concat dir "prog.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  let map = uplc ^ ".map" in
  let sentinel_uplc = "SENTINEL-UPLC-UNCHANGED\n" in
  let sentinel_map = "SENTINEL-MAP-UNCHANGED\n" in
  let write path data =
    let oc = open_out_bin path in
    output_string oc data;
    close_out oc
  in
  write src_path src;
  write uplc sentinel_uplc;
  write map sentinel_map;
  let out = Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path in
  assert_equal ~msg:(label ^ ": artifacts=None") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun d -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one error") 1 (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": unsupported code") unsupported_code d.Diag.code;
  assert_equal ~msg:(label ^ ": unsupported message") unsupported_message
    d.Diag.message;
  (match d.Diag.primary with
  | None -> assert_failure (label ^ ": missing primary span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": start line") line loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": end line") line loc.Diag.line_end;
      assert_equal ~msg:(label ^ ": start column") col_start loc.Diag.col_start;
      assert_equal ~msg:(label ^ ": end column") col_end loc.Diag.col_end);
  let read path =
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let data = really_input_string ic len in
    close_in ic;
    data
  in
  assert_equal ~msg:(label ^ ": uplc sentinel preserved") sentinel_uplc
    (read uplc);
  assert_equal ~msg:(label ^ ": map sentinel preserved") sentinel_map (read map)

(* —— 1. Minting purpose must not emit a Spending guard —— *)

let minting_accept_source =
  {|program MintAccept;
params Context
purpose minting
begin
  accept
end.|}

let test_minting_purpose_not_spending_guard _ =
  let arts = arts_of ~label:"minting accept" minting_accept_source in
  assert_fail ~label:"minting accept rejects Spending context" arts
    (spending_ctx ());
  assert_unit ~label:"minting accept accepts Minting context" arts
    (minting_ctx ())

(* —— 2. Two validity legs: both load-bearing; independent first/second mutants —— *)

let two_validity_source ~d1 ~d2 =
  Printf.sprintf
    {|program TwoValidity;
params Context
begin
  require Context.Validity.StartsAtOrAfter(%d);
  require Context.Validity.StartsAtOrAfter(%d);
  accept
end.|}
    d1 d2

let test_two_validity_conjunction _ =
  let src = two_validity_source ~d1:1000 ~d2:2000 in
  let arts = arts_of ~label:"two validity" src in
  assert_fail ~label:"validity between bounds fails" arts
    (spending_ctx ~validity_lower:1500 ());
  assert_fail ~label:"validity meets first only" arts
    (spending_ctx ~validity_lower:1000 ());
  assert_unit ~label:"validity meets both" arts
    (spending_ctx ~validity_lower:2000 ());
  let mutant_first =
    arts_of ~label:"validity mutant first" (two_validity_source ~d1:500 ~d2:2000)
  in
  assert_bool "mutating first validity changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  assert_unit ~label:"mutant first still needs 2000" mutant_first
    (spending_ctx ~validity_lower:2000 ());
  assert_fail ~label:"mutant first rejects 1500" mutant_first
    (spending_ctx ~validity_lower:1500 ());
  let mutant_second =
    arts_of ~label:"validity mutant second"
      (two_validity_source ~d1:1000 ~d2:3000)
  in
  assert_bool "mutating second validity changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text);
  assert_fail ~label:"mutant second rejects 2000" mutant_second
    (spending_ctx ~validity_lower:2000 ());
  let deleted =
    arts_of ~label:"validity delete second"
      {|program OneValidity;
params Context
begin
  require Context.Validity.StartsAtOrAfter(1000);
  accept
end.|}
  in
  assert_bool "deleting second validity changes UPLC"
    (arts.Arts.uplc_text <> deleted.Arts.uplc_text);
  assert_unit ~label:"deleted second accepts 1500" deleted
    (spending_ctx ~validity_lower:1500 ())

(* —— 2b. Installed-shaped public compile_legs: exact find_map RED ——
   Old V2_teaching.compile_legs used List.find_map on Validity and kept only
   the first deadline (1000). Retained eval at lower=1500 would then wrongly
   accept. Compositional bridge must keep both legs. *)

let test_public_compile_legs_two_validity_no_find_map _ =
  let module T = Cabol_pascard.V2_teaching in
  let out = T.compile_legs [ T.Validity 1000; T.Validity 2000 ] in
  let arts =
    match out.Cabol_backend.Compile.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          ("public compile_legs two Validity: expected artifacts; diagnostics="
          ^ String.concat "; "
              (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))
  in
  assert_fail
    ~label:"public compile_legs rejects Spending lower=1500 (second Validity)"
    arts
    (spending_ctx ~validity_lower:1500 ());
  assert_fail
    ~label:"public compile_legs rejects lower=1000 (meets first only)" arts
    (spending_ctx ~validity_lower:1000 ());
  assert_unit ~label:"public compile_legs accepts Spending lower=2000" arts
    (spending_ctx ~validity_lower:2000 ())

(* —— 3. Two paid legs —— *)

(* FAM-2: the two paid-to parties are declared consts spelling frozen keys;
   the const block holds the hex so the vectors below carry the same bytes. *)
let two_paid_source ~a1 ~n1 ~a2 ~n2 =
  Printf.sprintf
    {|program TwoPaid;
params Context
const ben: PaymentKeyHash = "%s";
const carol: PaymentKeyHash = "%s";
begin
  require Context.Tx.ValuePaidToAtLeast(%s, %d);
  require Context.Tx.ValuePaidToAtLeast(%s, %d);
  accept
end.|}
    frozen_ben_hex frozen_carol_hex a1 n1 a2 n2

let test_two_paid_conjunction _ =
  let src = two_paid_source ~a1:"ben" ~n1:40 ~a2:"carol" ~n2:10 in
  let arts = arts_of ~label:"two paid" src in
  assert_fail ~label:"paid missing carol" arts
    (spending_ctx ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"paid missing ben" arts
    (spending_ctx ~outputs:[ (key_carol, 10) ] ());
  assert_unit ~label:"paid both" arts
    (spending_ctx ~outputs:[ (key_ben, 40); (key_carol, 10) ] ());
  let mutant_first =
    arts_of ~label:"paid mutant first"
      (two_paid_source ~a1:"ben" ~n1:99 ~a2:"carol" ~n2:10)
  in
  assert_bool "mutating first paid changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  let mutant_second =
    arts_of ~label:"paid mutant second"
      (two_paid_source ~a1:"ben" ~n1:40 ~a2:"carol" ~n2:99)
  in
  assert_bool "mutating second paid changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text)

(* —— 4. Two message legs: distinct so a single-leg keep cannot look green —— *)

let two_message_source ~m1 ~m2 =
  Printf.sprintf
    {|program TwoMessage;
params Context
begin
  require Context.Redeemer.Message("%s");
  require Context.Redeemer.Message("%s");
  accept
end.|}
    m1 m2

let test_two_message_conjunction _ =
  (* Distinct messages: honest conjunction cannot accept either alone.
     First-leg-only would wrongly accept m1 and ignore m2. *)
  let src = two_message_source ~m1:"alpha" ~m2:"beta" in
  let arts = arts_of ~label:"two message" src in
  assert_fail ~label:"message alpha alone must fail" arts
    (spending_ctx ~redeemer_bytes:"alpha" ());
  assert_fail ~label:"message beta alone must fail" arts
    (spending_ctx ~redeemer_bytes:"beta" ());
  let mutant_first =
    arts_of ~label:"message mutant first"
      (two_message_source ~m1:"ALPHA" ~m2:"beta")
  in
  assert_bool "mutating first message changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  let mutant_second =
    arts_of ~label:"message mutant second"
      (two_message_source ~m1:"alpha" ~m2:"BETA")
  in
  assert_bool "mutating second message changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text);
  (* Redundant identical legs must still not collapse to a single require. *)
  let twin = two_message_source ~m1:"hello" ~m2:"hello" in
  let twin_arts = arts_of ~label:"twin message" twin in
  let single =
    arts_of ~label:"single message"
      {|program OneMessage;
params Context
begin
  require Context.Redeemer.Message("hello");
  accept
end.|}
  in
  assert_bool "two identical message legs must not collapse to one"
    (twin_arts.Arts.uplc_text <> single.Arts.uplc_text)

(* —— 5. Two SHA-256 legs —— *)

let digest_a =
  "7ea8727d5f5a31d138a09da8f037ec2233bf224c66a27f79aa350aaa1eec1ebf"
let digest_b =
  "769dd0c7de94c9d1d3f1f9ee05c94761c8be536afec78e2bc85213574cf006e9"
let preimage_a = "preimage-a"
let preimage_b = "preimage-b"

let two_sha256_source ~h1 ~h2 =
  Printf.sprintf
    {|program TwoSha256;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  require Context.Redeemer.Sha256("%s");
  accept
end.|}
    h1 h2

let test_two_sha256_conjunction _ =
  let src = two_sha256_source ~h1:digest_a ~h2:digest_b in
  let arts = arts_of ~label:"two sha256" src in
  assert_fail ~label:"sha256 preimage-a alone must fail" arts
    (spending_ctx ~redeemer_bytes:preimage_a ());
  assert_fail ~label:"sha256 preimage-b alone must fail" arts
    (spending_ctx ~redeemer_bytes:preimage_b ());
  let mutant_first =
    arts_of ~label:"sha256 mutant first"
      (two_sha256_source ~h1:digest_b ~h2:digest_b)
  in
  assert_bool "mutating first sha256 changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  let mutant_second =
    arts_of ~label:"sha256 mutant second"
      (two_sha256_source ~h1:digest_a ~h2:digest_a)
  in
  assert_bool "mutating second sha256 changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text);
  let twin = two_sha256_source ~h1:digest_a ~h2:digest_a in
  let twin_arts = arts_of ~label:"twin sha256" twin in
  let single =
    arts_of ~label:"single sha256"
      (Printf.sprintf
         {|program OneSha256;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  accept
end.|}
         digest_a)
  in
  assert_bool "two identical sha256 legs must not collapse to one"
    (twin_arts.Arts.uplc_text <> single.Arts.uplc_text);
  assert_unit ~label:"twin identical sha256 accepts matching preimage"
    twin_arts
    (spending_ctx ~redeemer_bytes:preimage_a ())

(* —— 6. Two authority legs —— *)

let txid_a_hex = String.make 64 'a'
let txid_b_hex = String.make 64 'b'
let txid_a = decode_hex txid_a_hex
let txid_b = decode_hex txid_b_hex

let two_authority_source ~tx1 ~ix1 ~tx2 ~ix2 =
  Printf.sprintf
    {|program TwoAuthority;
params Context
purpose minting
begin
  require Context.Tx.AuthoritySpent("%s", %d);
  require Context.Tx.AuthoritySpent("%s", %d);
  accept
end.|}
    tx1 ix1 tx2 ix2

let test_two_authority_conjunction _ =
  let src =
    two_authority_source ~tx1:txid_a_hex ~ix1:0 ~tx2:txid_b_hex ~ix2:1
  in
  let arts = arts_of ~label:"two authority" src in
  let policy = String.make 28 'p' in
  let both =
    minting_ctx ~policy ~input_refs:[ (txid_a, 0); (txid_b, 1) ] ()
  in
  let only_first = minting_ctx ~policy ~input_refs:[ (txid_a, 0) ] () in
  assert_unit ~label:"both authorities present" arts both;
  assert_fail ~label:"missing second authority" arts only_first;
  assert_fail ~label:"authority program rejects Spending" arts (spending_ctx ());
  let mutant_first =
    arts_of ~label:"authority mutant first"
      (two_authority_source ~tx1:txid_a_hex ~ix1:9 ~tx2:txid_b_hex ~ix2:1)
  in
  assert_bool "mutating first authority changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  let mutant_second =
    arts_of ~label:"authority mutant second"
      (two_authority_source ~tx1:txid_a_hex ~ix1:0 ~tx2:txid_b_hex ~ix2:2)
  in
  assert_bool "mutating second authority changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text)

(* —— 7. Mixed legs (signer ∧ validity ∧ paid) —— *)

(* FAM-2: the fixed signer and the fixed paid-to party are declared consts
   spelling frozen keys; the const block holds the hex so the vectors below
   carry the same decoded bytes. *)
let mixed_source =
  Printf.sprintf
    {|program MixedLegs;
params Context
const alice: PaymentKeyHash = "%s";
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(alice);
  require Context.Validity.StartsAtOrAfter(1000);
  require Context.Tx.ValuePaidToAtLeast(ben, 40);
  accept
end.|}
    frozen_alice_hex frozen_ben_hex

let test_mixed_legs_preserve_all _ =
  let arts = arts_of ~label:"mixed" mixed_source in
  assert_fail ~label:"mixed missing signer" arts
    (spending_ctx ~signatories:[ pkh_bob ] ~validity_lower:1000
       ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"mixed missing validity" arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:0
       ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"mixed missing paid" arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:1000
       ~outputs:[ (key_ben, 1) ] ());
  assert_unit ~label:"mixed all ok" arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:1000
       ~outputs:[ (key_ben, 40) ] ())

(* —— 8. Datum shortcut (teaching Datum.* fields) —— *)

let datum_shortcut_source =
  {|program DatumShortcut;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

let test_datum_shortcut_keeps_both_legs _ =
  let arts = arts_of ~label:"datum shortcut" datum_shortcut_source in
  let fx =
    Fx.Spending
      {
        tx_id = "datum-short";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = pkh_ben;
      }
  in
  let good =
    Fx.to_script_context_data ~signatories:[ pkh_ben ] ~validity_lower:1000 fx
  in
  let bad_signer =
    Fx.to_script_context_data ~signatories:[ pkh_alice ] ~validity_lower:1000 fx
  in
  let bad_time =
    Fx.to_script_context_data ~signatories:[ pkh_ben ] ~validity_lower:0 fx
  in
  assert_unit ~label:"datum both legs ok" arts good;
  assert_fail ~label:"datum signer leg load-bearing" arts bad_signer;
  assert_fail ~label:"datum validity leg load-bearing" arts bad_time;
  (* Backend_input.purpose is metadata only — Guard_spending must reject a
     well-formed Minting ScriptContext. *)
  assert_fail ~label:"datum shortcut rejects Minting context" arts
    (minting_ctx ())

(* Unknown Signer_datum field must not compile as the beneficiary shortcut. *)
let datum_unknown_signer_source =
  {|program DatumUnknownSigner;
params Context
purpose spending
type VaultDatum record
  custodian: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.custodian);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* Line 9: "  require Context.Tx.SignedBy(Datum.custodian);"
   (program/params/purpose/record/begin precede it)
   len=47 → columns 3..47 inclusive, exclusive end 48. *)
let test_datum_unknown_signer_field_e022 _ =
  assert_exact_unsupported ~label:"unknown Datum signer field"
    ~line:9 ~col_start:3 ~col_end:48 datum_unknown_signer_source

(* Extra duplicate Validity_datum must not collapse into one Datum_bound. *)
let datum_duplicate_validity_source =
  {|program DatumDupValidity;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* Line 11: second deadline require (extra datum leg after the exact pair).
   len=59 → columns 3..59 inclusive, exclusive end 60. *)
let test_datum_duplicate_validity_e022 _ =
  assert_exact_unsupported ~label:"duplicate Datum.deadline validity"
    ~line:11 ~col_start:3 ~col_end:60 datum_duplicate_validity_source

(* N1 (user decision 2026-11-03): field spelling is not a new leg — this
   flat datum-signer-plus-validity body over the declared unlock_time
   field compiles on the shared composition path (CU-041 is the same
   shape). The admission test lives beside the other datum-composition
   tests below (test_datum_unlock_time_validity_admits). *)
let datum_unlock_time_validity_source =
  {|program DatumUnknownValidity;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  unlock_time: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.unlock_time);
  accept
end.|}

(* —— 9. Deliberate unsupported: literal StartsAfter (FC06-only) —— *)

let starts_after_literal_source =
  {|program BadStartsAfter;
params Context
begin
  require Context.Validity.StartsAfter(1000);
  accept
end.|}

(* Line 4: "  require Context.Validity.StartsAfter(1000);"
   1-based columns 3..45 inclusive → exclusive end column 46. *)
let test_starts_after_literal_unsupported _ =
  assert_exact_unsupported ~label:"StartsAfter literal"
    ~line:4 ~col_start:3 ~col_end:46 starts_after_literal_source

(* —— 10. Accept must be terminal (located E012, not E022) —— *)

let accept_not_terminal_code = "PASC-P5-E012"

let accept_not_terminal_message = "accept must be the final statement"

(* FAM-2: the fixed signer is a declared const spelling a frozen key. *)
let after_accept_source =
  {|program AfterAccept;
params Context
const alice: PaymentKeyHash = "a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1";
begin
  accept
  require Context.Tx.SignedBy(alice);
end.|}

(* Line 6: "  require Context.Tx.SignedBy(alice);"
   len=37 → columns 3..37 inclusive, exclusive end 38. *)
let assert_located_accept_not_terminal ~label ~via out =
  assert_equal ~msg:(label ^ ": artifacts=None (" ^ via ^ ")") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun d -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one error (" ^ via ^ ")") 1
    (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": code (" ^ via ^ ")") accept_not_terminal_code
    d.Diag.code;
  assert_bool (label ^ ": not E022 (" ^ via ^ ")")
    (d.Diag.code <> unsupported_code);
  assert_equal ~msg:(label ^ ": message (" ^ via ^ ")")
    accept_not_terminal_message d.Diag.message;
  match d.Diag.primary with
  | None -> assert_failure (label ^ ": missing primary span (" ^ via ^ ")")
  | Some loc ->
      assert_equal ~msg:(label ^ ": start line (" ^ via ^ ")") 6
        loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": end line (" ^ via ^ ")") 6 loc.Diag.line_end;
      assert_equal ~msg:(label ^ ": start column (" ^ via ^ ")") 3
        loc.Diag.col_start;
      assert_equal ~msg:(label ^ ": end column (" ^ via ^ ")") 38
        loc.Diag.col_end

let read_bin path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let data = really_input_string ic len in
  close_in ic;
  data

let write_bin path data =
  let oc = open_out_bin path in
  output_string oc data;
  close_out oc

let pascard_cli () =
  match Sys.getenv_opt "PASCARD_PURPOSE_CLI" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let root = Filename.dirname (Filename.dirname (Sys.getcwd ())) in
      let candidate =
        Filename.concat root "_build/default/src/pascard/pascard_main.exe"
      in
      if Sys.file_exists candidate then candidate
      else "_build/default/src/pascard/pascard_main.exe"

let test_accept_not_followed_by_require _ =
  let dir = Filename.temp_dir "purpose_after_accept_" "" in
  let src_path = Filename.concat dir "AfterAccept.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  let map = uplc ^ ".map" in
  let sentinel_uplc = "SENTINEL-UPLC-UNCHANGED\n" in
  let sentinel_map = "SENTINEL-MAP-UNCHANGED\n" in
  write_bin src_path after_accept_source;
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let file_out =
    Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path
  in
  assert_located_accept_not_terminal ~label:"after-accept file"
    ~via:"compile_file" file_out;
  assert_equal ~msg:"after-accept file: uplc sentinel" sentinel_uplc
    (read_bin uplc);
  assert_equal ~msg:"after-accept file: map sentinel" sentinel_map
    (read_bin map);
  (* Reset sentinels before CLI so a partial write is observable. *)
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let cli = pascard_cli () in
  if not (Sys.file_exists cli) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let cmd =
    Printf.sprintf "%s compile %s -o %s --source-map >/dev/null 2>&1"
      (Filename.quote cli) (Filename.quote src_path) (Filename.quote uplc)
  in
  let status = Sys.command cmd in
  assert_bool "after-accept CLI: non-zero exit" (status <> 0);
  assert_equal ~msg:"after-accept CLI: uplc sentinel" sentinel_uplc
    (read_bin uplc);
  assert_equal ~msg:"after-accept CLI: map sentinel" sentinel_map (read_bin map)

(* Nested case-arm bodies are statement lists too — accept must stay terminal
   inside Cancel (and any nested list), not only at program.body. *)
let nested_case_after_accept_source =
  {|program NestedAfterAccept;
params Context
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(beneficiary);
    require Context.Validity.StartsAtOrAfter(1000);
    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);
    accept
  end;
  Cancel: begin
    accept
    require Context.Tx.SignedBy(custodian);
  end
  end
end.|}

(* Line 14: "    require Context.Tx.SignedBy(custodian);"
   4-space indent → columns 5..43 inclusive, exclusive end 44. *)
let assert_located_accept_not_terminal_at ~label ~via ~line ~col_start ~col_end
    out =
  assert_equal ~msg:(label ^ ": artifacts=None (" ^ via ^ ")") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun d -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  let e012 =
    List.filter
      (fun d ->
        String.equal d.Diag.code accept_not_terminal_code
        && String.equal d.Diag.message accept_not_terminal_message)
      errors
  in
  assert_equal ~msg:(label ^ ": exactly one located E012 (" ^ via ^ ")") 1
    (List.length e012);
  let d = List.hd e012 in
  assert_bool (label ^ ": not E022 (" ^ via ^ ")")
    (d.Diag.code <> unsupported_code);
  match d.Diag.primary with
  | None -> assert_failure (label ^ ": missing primary span (" ^ via ^ ")")
  | Some loc ->
      assert_equal ~msg:(label ^ ": start line (" ^ via ^ ")") line
        loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": end line (" ^ via ^ ")") line
        loc.Diag.line_end;
      assert_equal ~msg:(label ^ ": start column (" ^ via ^ ")") col_start
        loc.Diag.col_start;
      assert_equal ~msg:(label ^ ": end column (" ^ via ^ ")") col_end
        loc.Diag.col_end

let test_nested_case_arm_accept_not_terminal _ =
  let dir = Filename.temp_dir "purpose_nested_accept_" "" in
  let src_path = Filename.concat dir "NestedAfterAccept.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  let map = uplc ^ ".map" in
  let sentinel_uplc = "SENTINEL-UPLC-UNCHANGED\n" in
  let sentinel_map = "SENTINEL-MAP-UNCHANGED\n" in
  write_bin src_path nested_case_after_accept_source;
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let file_out =
    Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path
  in
  assert_located_accept_not_terminal_at ~label:"nested case-arm"
    ~via:"compile_file" ~line:14 ~col_start:5 ~col_end:44 file_out;
  assert_equal ~msg:"nested case-arm file: uplc sentinel" sentinel_uplc
    (read_bin uplc);
  assert_equal ~msg:"nested case-arm file: map sentinel" sentinel_map
    (read_bin map);
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let cli = pascard_cli () in
  if not (Sys.file_exists cli) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let cmd =
    Printf.sprintf "%s compile %s -o %s --source-map >/dev/null 2>&1"
      (Filename.quote cli) (Filename.quote src_path) (Filename.quote uplc)
  in
  let status = Sys.command cmd in
  assert_bool "nested case-arm CLI: non-zero exit" (status <> 0);
  assert_equal ~msg:"nested case-arm CLI: uplc sentinel" sentinel_uplc
    (read_bin uplc);
  assert_equal ~msg:"nested case-arm CLI: map sentinel" sentinel_map
    (read_bin map)

(* —— 11. Law 7: teaching source maps, purpose API, CLI atomic publish —— *)

module Envelope = Cabol_pascard.Flagship_envelope
module V2 = Cabol_pascard.Canonical_v2
module Smr = Cabol_backend.Source_map_v3_reader

let teaching_map_source =
  {|program TeachMap;
params Context
purpose minting
begin
  accept
end.|}

let datum_shortcut_map_source = datum_shortcut_source

(** Public residual always-accept line form: compiles with artifacts but no
    source_map_v3 (distinct from the v2 teaching route under law 7). *)
let mapless_public_line_source = "program S\nrequire-always-accept\naccept\n"

let map_sources_json text =
  match Yojson.Safe.from_string text with
  | exception Yojson.Json_error msg ->
      assert_failure ("source map JSON: " ^ msg)
  | json -> (
      match Yojson.Safe.Util.member "sources" json with
      | `List [ `String s ] -> s
      | other ->
          assert_failure
            ("expected single sources entry; got "
            ^ Yojson.Safe.to_string other))

let assert_map_matches_uplc ~label ~uplc_text map_text =
  match
    Smr.validate_generated_text ~empty_policy:Smr.Require_nonempty
      ~generated_text:uplc_text map_text
  with
  | Error err ->
      assert_failure
        (label ^ ": validate_generated_text: " ^ Smr.error_to_string err)
  | Ok _ -> ()

let assert_teaching_source_map ~label ~src_path ~filename arts =
  match arts.Arts.source_map_v3 with
  | None -> assert_failure (label ^ ": missing source_map_v3")
  | Some map_text ->
      assert_map_matches_uplc ~label ~uplc_text:arts.Arts.uplc_text map_text;
      (match Envelope.validate_source_map_v3 map_text with
      | Error message ->
          assert_failure (label ^ ": envelope schema: " ^ message)
      | Ok metrics ->
          assert_bool (label ^ ": map has VLQ segments")
            (metrics.Envelope.decoded_vlq_segments > 0));
      let sources_entry = map_sources_json map_text in
      assert_bool
        (label ^ ": map sources use actual input filename (got "
       ^ sources_entry ^ ")")
        (String.equal sources_entry filename
        || String.equal sources_entry (Filename.basename filename)
        || String.equal sources_entry src_path
        || Filename.check_suffix sources_entry (Filename.basename filename))

(* —— PROGRAM provenance: must pin program declaration (L1 → line0=0), not PURPOSE ——
   teaching_map_source: L1 program / L3 purpose minting. Span_final maps PROGRAM
   from loc_table [_program]; without honest program.span evidence it wrongly
   inherits the purpose site. *)

let test_teaching_program_mapping_at_declaration_not_purpose _ =
  let dir = Filename.temp_dir "purpose_program_map_" "" in
  let src_path = Filename.concat dir "TeachMap.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  write_bin src_path teaching_map_source;
  let out = Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path in
  match out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("PROGRAM map: no artifacts; "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))
  | Some arts -> (
      assert_teaching_source_map ~label:"PROGRAM provenance map" ~src_path
        ~filename:src_path arts;
      let map_text = Option.get arts.Arts.source_map_v3 in
      match Smr.decode ~empty_policy:Smr.Require_nonempty map_text with
      | Error err ->
          assert_failure ("PROGRAM map decode: " ^ Smr.error_to_string err)
      | Ok decoded ->
          let program_mappings =
            List.filter
              (fun (m : Smr.named_mapping) -> String.equal m.Smr.name "PROGRAM")
              decoded.Smr.named_mappings
          in
          assert_bool "named PROGRAM mapping present"
            (program_mappings <> []);
          List.iter
            (fun (m : Smr.named_mapping) ->
              assert_equal
                ~msg:
                  (Printf.sprintf
                     "PROGRAM original_line must be 0 (program decl), got %d \
                      (purpose minting would be line0=2)"
                     m.Smr.original_line)
                0 m.Smr.original_line;
              assert_bool "PROGRAM must not sit on purpose line (line0=2)"
                (m.Smr.original_line <> 2))
            program_mappings)

(* —— Fixed Signer + Validity_datum(deadline) — FC01-shaped composition —— *)

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_signer_datum_deadline_source =
  {|program FixedSignerDatumDeadline;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

let test_fixed_signer_plus_validity_datum _ =
  let arts =
    arts_of ~label:"fixed signer + datum deadline"
      fixed_signer_datum_deadline_source
  in
  (* Portfolio sc() keeps c01_beneficiary_pkh in the datum; the fixed signer
     is [ben], independent of the datum beneficiary field. *)
  let fx =
    Fx.Spending
      {
        tx_id = "fixed-ddl";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = "c01_beneficiary_pkh";
      }
  in
  let good =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:1000 fx
  in
  let bad_signer =
    Fx.to_script_context_data ~signatories:[ pkh_alice ] ~validity_lower:1000 fx
  in
  let bad_time =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:0 fx
  in
  assert_unit ~label:"fixed+datum both legs ok" arts good;
  assert_fail ~label:"fixed signer leg load-bearing" arts bad_signer;
  assert_fail ~label:"datum deadline leg load-bearing" arts bad_time;
  assert_fail ~label:"fixed+datum rejects Minting" arts (minting_ctx ());
  let dir = Filename.temp_dir "fixed_signer_map_" "" in
  let src_path = Filename.concat dir "FixedSignerDatumDeadline.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  write_bin src_path fixed_signer_datum_deadline_source;
  let out = Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path in
  match out.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "fixed+datum map: expected artifacts"
  | Some map_arts ->
      assert_teaching_source_map ~label:"fixed+datum map" ~src_path
        ~filename:src_path map_arts;
      let map_text = Option.get map_arts.Arts.source_map_v3 in
      match Smr.decode ~empty_policy:Smr.Require_nonempty map_text with
      | Error err ->
          assert_failure ("fixed+datum decode: " ^ Smr.error_to_string err)
      | Ok decoded ->
          let has_named ~stable ~line0 ~col0 =
            List.exists
              (fun (m : Smr.named_mapping) ->
                (String.equal m.Smr.name stable
                ||
                let needle =
                  let buf = Buffer.create 32 in
                  String.iter
                    (fun c -> Printf.bprintf buf "x%02x" (Char.code c))
                    stable;
                  Buffer.contents buf
                in
                match String.split_on_char '_' m.Smr.name with
                | "a4g" :: _ :: encoded_site :: _ ->
                    String.equal encoded_site needle
                | _ -> false)
                && m.Smr.original_line = line0
                && m.Smr.original_column = col0)
              decoded.Smr.named_mappings
          in
          (* L10 SignedBy(ben); L11 StartsAtOrAfter(Datum.deadline) — Ast col 3. *)
          assert_bool "teaching.signer a4g at fixed SignedBy (L10C3)"
            (has_named ~stable:"teaching.signer.L10C3" ~line0:9 ~col0:3);
          assert_bool "datum-deadline at Validity_datum REQUIRE (L11C3)"
            (has_named ~stable:"datum-deadline" ~line0:10 ~col0:3)

(* —— Fixed Signer + Validity_datum: source order must survive lowering ——
   Partitioned lowering wraps deadline outside every signer, so Signer→deadline
   and deadline→Signer collapse to the same residual. Compositional fold over
   retained located legs in source order must emit distinct UPLC for the two
   orders (runtime conjunction alone is not a sufficient check). *)

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_deadline_then_signer_source =
  {|program FixedDeadlineThenSigner;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  require Context.Tx.SignedBy(ben);
  accept
end.|}

let test_fixed_signer_deadline_source_order_emitted _ =
  let arts_signer_first =
    arts_of ~label:"Signer then Datum.deadline"
      fixed_signer_datum_deadline_source
  in
  let arts_deadline_first =
    arts_of ~label:"Datum.deadline then Signer" fixed_deadline_then_signer_source
  in
  let fx =
    Fx.Spending
      {
        tx_id = "order-ddl";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = "c01_beneficiary_pkh";
      }
  in
  let good =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:1000 fx
  in
  let bad_signer =
    Fx.to_script_context_data ~signatories:[ pkh_alice ] ~validity_lower:1000 fx
  in
  let bad_time =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:0 fx
  in
  let encode_site text =
    let buffer = Buffer.create (String.length text * 3) in
    String.iter
      (fun c -> Printf.bprintf buffer "x%02x" (Char.code c))
      text;
    Buffer.contents buffer
  in
  let first_names_index arts ~site_substr =
    match arts.Arts.source_map_v3 with
    | None -> assert_failure "order: missing source_map_v3"
    | Some map_text -> (
        match Yojson.Safe.from_string map_text with
        | exception Yojson.Json_error msg ->
            assert_failure ("order map json: " ^ msg)
        | json ->
            let names =
              match Yojson.Safe.Util.member "names" json with
              | `List xs ->
                  List.map
                    (function
                      | `String s -> s
                      | _ -> assert_failure "order: non-string names entry")
                    xs
              | _ -> assert_failure "order: missing names array"
            in
            let needle = encode_site site_substr in
            let rec loop i = function
              | [] -> None
              | name :: rest ->
                  if contains name needle then Some i else loop (i + 1) rest
            and contains hay needle =
              let n = String.length needle in
              let len = String.length hay in
              let rec go i =
                if i + n > len then false
                else if String.sub hay i n = needle then true
                else go (i + 1)
              in
              go 0
            in
            loop 0 names)
  in
  (* Partitioned lowering wraps deadline outside signers, so datum-deadline
     binders are emitted before teaching.signer even for Signer-then-deadline
     source. Compositional fold must put the first source leg's site first. *)
  let signer_idx =
    first_names_index arts_signer_first ~site_substr:"teaching.signer"
  in
  let deadline_idx =
    first_names_index arts_signer_first ~site_substr:"datum-deadline"
  in
  (match (signer_idx, deadline_idx) with
  | Some s, Some d ->
      assert_bool
        (Printf.sprintf
           "Signer-then-deadline: teaching.signer names idx %d must precede \
            datum-deadline idx %d"
           s d)
        (s < d)
  | _ ->
      assert_failure
        (Printf.sprintf
           "Signer-then-deadline missing site names (signer=%s deadline=%s)"
           (match signer_idx with None -> "none" | Some i -> string_of_int i)
           (match deadline_idx with None -> "none" | Some i -> string_of_int i)));
  let df_deadline_idx =
    first_names_index arts_deadline_first ~site_substr:"datum-deadline"
  in
  let df_signer_idx =
    first_names_index arts_deadline_first ~site_substr:"teaching.signer"
  in
  (match (df_deadline_idx, df_signer_idx) with
  | Some d, Some s ->
      assert_bool
        (Printf.sprintf
           "deadline-then-Signer: datum-deadline names idx %d must precede \
            teaching.signer idx %d"
           d s)
        (d < s)
  | _ -> assert_failure "deadline-then-Signer missing site names");
  assert_bool
    "Signer-then-deadline vs deadline-then-Signer must emit distinct UPLC"
    (arts_signer_first.Arts.uplc_text <> arts_deadline_first.Arts.uplc_text);
  assert_unit ~label:"signer-first both ok" arts_signer_first good;
  assert_fail ~label:"signer-first signer load-bearing" arts_signer_first
    bad_signer;
  assert_fail ~label:"signer-first deadline load-bearing" arts_signer_first
    bad_time;
  assert_unit ~label:"deadline-first both ok" arts_deadline_first good;
  assert_fail ~label:"deadline-first signer load-bearing" arts_deadline_first
    bad_signer;
  assert_fail ~label:"deadline-first deadline load-bearing" arts_deadline_first
    bad_time

(* —— Fixed Signer + bad Validity_datum: E022 must cite the invalid datum REQUIRE ——
   datum_refusal_span currently assumes a Signer_datum beneficiary prefix, so
   fixed Signer + duplicate Validity_datum can point at the valid signer.
   N1 (user decision 2026-11-03): the unlock_time spellings below are
   admitted flat compositions (field spelling is not a new leg); their
   admission tests sit with the datum-composition tests. *)

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_signer_unlock_time_validity_source =
  {|program FixedSignerUnknownValidity;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  unlock_time: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.unlock_time);
  accept
end.|}

(* N1 (user decision 2026-11-03): field spelling is not a new leg — this
   flat signer-plus-validity body over the declared unlock_time field
   compiles on the shared composition path (CU-041 is the same shape
   with lockUntil spelled for its source). The admission test lives
   beside the other datum-composition tests below
   (test_fixed_signer_unlock_time_validity_admits). *)

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_signer_duplicate_validity_source =
  {|program FixedSignerDupValidity;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* L12 second deadline require (extra after the accepted pair shape). *)
let test_fixed_signer_duplicate_validity_e022_at_extra _ =
  assert_exact_unsupported
    ~label:"fixed Signer + duplicate Datum.deadline"
    ~line:12 ~col_start:3 ~col_end:60 fixed_signer_duplicate_validity_source

(* —— General E022 ownership: first combination-breaking leg, not the valid Signer —— *)

(* FAM-2: the fixed signer/party are declared consts spelling the frozen ben key. *)
let fixed_signer_deadline_then_paid_source =
  {|program FixedSignerDeadlinePaid;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  require Context.Tx.ValuePaidToAtLeast(ben, 40);
  accept
end.|}

(* L12 Paid REQUIRE: len=49 → columns 3..49 inclusive, exclusive end 50. *)
let test_fixed_signer_deadline_paid_e022_at_paid _ =
  assert_exact_unsupported
    ~label:"fixed Signer+deadline then Paid"
    ~line:12 ~col_start:3 ~col_end:50 fixed_signer_deadline_then_paid_source

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_signer_then_signer_datum_deadline_source =
  {|program FixedSignerPlusSignerDatum;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* L11 conflicting Signer_datum REQUIRE: len=49 → columns 3..49 inclusive, exclusive end 50. *)
let test_fixed_signer_then_signer_datum_e022_at_signer_datum _ =
  assert_exact_unsupported
    ~label:"fixed Signer then Signer_datum+deadline"
    ~line:11 ~col_start:3 ~col_end:50 fixed_signer_then_signer_datum_deadline_source

(* Unlowerable Redeemer.Sha256 digest must keep a located E022 on the REQUIRE.
   Odd-length hex fails hex_bytes inside wrap_leg; that must not become a
   primary-less unsupported_outcome. *)
let bad_redeemer_sha256_source =
  {|program BadSha256;
params Context
purpose spending
begin
  require Context.Redeemer.Sha256("x");
  accept
end.|}

(* L5 Sha256 REQUIRE: len=39 → columns 3..39 inclusive, exclusive end 40. *)
let test_bad_redeemer_sha256_e022_at_require _ =
  assert_exact_unsupported ~label:"Redeemer.Sha256 odd hex"
    ~line:5 ~col_start:3 ~col_end:40 bad_redeemer_sha256_source

let test_teaching_source_map_filename_and_uplc _ =
  let dir = Filename.temp_dir "purpose_teach_map_" "" in
  let src_path = Filename.concat dir "TeachMap.pascard" in
  let uplc = Filename.concat dir "TeachMap.uplc" in
  write_bin src_path teaching_map_source;
  let out =
    Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path
  in
  (match out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("teaching map: no artifacts; "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))
  | Some arts ->
      assert_teaching_source_map ~label:"teaching minting map" ~src_path
        ~filename:src_path arts;
      assert_bool "teaching map: pretty UPLC non-empty"
        (String.length arts.Arts.uplc_text > 0));
  (* Datum shortcut must also publish real provenance, not the fake
     pascard-datum-bound.pascard theater. *)
  let datum_path = Filename.concat dir "DatumShortcut.pascard" in
  let datum_uplc = Filename.concat dir "DatumShortcut.uplc" in
  write_bin datum_path datum_shortcut_map_source;
  let datum_out =
    Cabol_pascard.Pascard.compile_file ~output_file:datum_uplc datum_path
  in
  match datum_out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("datum shortcut map: no artifacts; "
        ^ String.concat "; "
            (List.map Diag.to_string
               datum_out.Cabol_backend.Compile.diagnostics))
  | Some arts ->
      assert_teaching_source_map ~label:"datum shortcut map" ~src_path:datum_path
        ~filename:datum_path arts;
      let map_text = Option.get arts.Arts.source_map_v3 in
      assert_bool "datum map must not cite fake datum-bound filename"
        (not
           (String.equal (map_sources_json map_text)
              "pascard-datum-bound.pascard"));
      (* Stable-name-specific provenance: fragment sites emit as the stable
         name and/or a4g_<scope>_<encoded-site>_… binders; Purpose_gate uses
         zN pinned to the purpose site. Coordinates are Source Map v3
         zero-based. *)
      (match Smr.decode ~empty_policy:Smr.Require_nonempty map_text with
      | Error err ->
          assert_failure
            ("datum shortcut decode: " ^ Smr.error_to_string err)
      | Ok decoded ->
          let encoded_component_is_valid text =
            let is_lower_hex c =
              (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
            in
            let rec loop index =
              if index = String.length text then String.length text > 0
              else if text.[index] <> 'x' || index + 2 >= String.length text then
                false
              else if
                (not (is_lower_hex text.[index + 1]))
                || not (is_lower_hex text.[index + 2])
              then false
              else loop (index + 3)
            in
            loop 0
          in
          let encoded_source_name text =
            let buffer = Buffer.create (String.length text * 3) in
            String.iter
              (fun c -> Printf.bprintf buffer "x%02x" (Char.code c))
              text;
            Buffer.contents buffer
          in
          let name_matches mapping_name stable_name =
            String.equal mapping_name stable_name
            ||
            match String.split_on_char '_' mapping_name with
            | [ "a4g"; encoded_scope; encoded_site; encoded_role; index ] ->
                encoded_component_is_valid encoded_scope
                && encoded_component_is_valid encoded_site
                && String.equal encoded_site (encoded_source_name stable_name)
                && encoded_component_is_valid encoded_role
                && String.length index > 0
                && String.for_all
                     (fun c -> c >= '0' && c <= '9')
                     index
            | _ -> false
          in
          let is_purpose_gate_name name =
            String.length name >= 2
            && name.[0] = 'z'
            && String.for_all
                 (fun c -> c >= '0' && c <= '9')
                 (String.sub name 1 (String.length name - 1))
          in
          let has_named ~stable ~line0 ~col0 =
            List.exists
              (fun (m : Smr.named_mapping) ->
                name_matches m.Smr.name stable
                && m.Smr.original_line = line0
                && m.Smr.original_column = col0)
              decoded.Smr.named_mappings
          in
          let has_purpose_in mappings ~line0 ~col0 =
            List.exists
              (fun (m : Smr.named_mapping) ->
                (name_matches m.Smr.name "purpose" || is_purpose_gate_name m.Smr.name)
                && m.Smr.original_line = line0
                && m.Smr.original_column = col0)
              mappings
          in
          (* L3 purpose → Ast col 1; L9/L10 requires → Ast col 3.
             Writer stores Ast.col_start as original_column (not col-1).
             Declared-purpose routes have no unique retained ACCEPT binder —
             do not assert an ACCEPT named mapping. *)
          assert_bool "datum-beneficiary at signer REQUIRE (L9C3)"
            (has_named ~stable:"datum-beneficiary" ~line0:8 ~col0:3);
          assert_bool "signer-bound at signer REQUIRE (L9C3)"
            (has_named ~stable:"signer-bound" ~line0:8 ~col0:3);
          assert_bool "datum-deadline at validity REQUIRE (L10C3)"
            (has_named ~stable:"datum-deadline" ~line0:9 ~col0:3);
          assert_bool "validity-bound at validity REQUIRE (L10C3)"
            (has_named ~stable:"validity-bound" ~line0:9 ~col0:3);
          (* lane 33 beta2 (2026-10-26): single-use redex inlined at O3; intent asserted by position/count; positions and decode counts verified unchanged against CABOL_DEBUG_UPLC_DISABLE=beta2. *)
          List.iter
            (fun level ->
              let lvl_uplc =
                Filename.concat dir
                  ("DatumShortcut-" ^ OL.to_string level ^ ".uplc")
              in
              let lvl_out =
                Cabol_pascard.Pascard.compile_file_with
                  ~requested_optimization:level ~output_file:lvl_uplc datum_path
              in
              let lvl_arts =
                match lvl_out.Cabol_backend.Compile.artifacts with
                | Some a -> a
                | None ->
                    assert_failure
                      ("purpose guard " ^ OL.to_string level ^ ": no artifacts; "
                      ^ String.concat "; "
                          (List.map Diag.to_string
                             lvl_out.Cabol_backend.Compile.diagnostics))
              in
              let lvl_map = Option.get lvl_arts.Arts.source_map_v3 in
              (match
                 Smr.validate_generated_text
                   ~empty_policy:Smr.Require_nonempty
                   ~generated_text:lvl_arts.Arts.uplc_text lvl_map
               with
              | Error err ->
                  assert_failure
                    ("purpose guard " ^ OL.to_string level ^ " map validate: "
                    ^ Smr.error_to_string err)
              | Ok _ -> ());
              let lvl_decoded =
                match
                  Smr.decode ~empty_policy:Smr.Require_nonempty lvl_map
                with
                | Error err ->
                    assert_failure
                      ("purpose guard " ^ OL.to_string level ^ " decode: "
                      ^ Smr.error_to_string err)
                | Ok d -> d
              in
              match level with
              | OL.O0 | OL.O1 | OL.O2 ->
                  assert_bool
                    ("purpose guard at PURPOSE keyword (L3C1) "
                    ^ OL.to_string level)
                    (has_purpose_in lvl_decoded.Smr.named_mappings ~line0:2
                       ~col0:1)
              | OL.O3 ->
                  assert_equal
                    ~msg:"purpose route explicit O3 reproduces default"
                    arts.Arts.uplc_text lvl_arts.Arts.uplc_text;
                  let at_purpose =
                    List.filter
                      (fun (m : Smr.named_mapping) ->
                        m.Smr.original_line = 2 && m.Smr.original_column = 1)
                      lvl_decoded.Smr.named_mappings
                  in
                  (* Lane 48r2 (null-proven tag gate + S3 canonical
                     payload gate): purpose-site mappings 23 -> 27.
                     Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3
                     always-payload on the teaching route): purpose-site
                     mappings 27 -> 43.
                     Lane 61 (checked datum walk + payload gate on the
                     datum-bound route): purpose-site mappings 43 -> 52;
                     the map still validates and every new mapping
                     resolves to the real purpose site.
                     Lane 63 (2026-11-10): the lane-61 gates move into the
                     route's own decode (no separate pre-walk), so the
                     fused guard binders inherit the purpose-site span and
                     purpose-site mappings 52 -> 251. This is off-chain
                     sourcemap growth only: the map still validates, every
                     mapping still resolves to the real purpose site (the
                     fused gate discharges the purpose leg at that site),
                     and the on-chain program shrinks (no fee rise anywhere
                     in the survey/matrix; 16 programs fall). The test
                     asserts the exact count so any future drift is
                     visible; flagged in the lane-63 report for reviewer
                     sign-off. *)
                  assert_equal ~msg:"purpose site still maps at O3"
                    ~printer:string_of_int 251
                    (List.length at_purpose))
            [ OL.O0; OL.O1; OL.O2; OL.O3 ])

let test_source_purpose_authoritative_over_api _ =
  (* Declared minting must win over API Spending. *)
  let declared =
    V2.compile_source
      ~purpose:(Some Cabol_kernel.Script_context.Spending)
      ~filename:"SrcMint.pascard" minting_accept_source
  in
  (match declared.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "declared minting: expected artifacts"
  | Some arts ->
      assert_fail ~label:"declared minting rejects Spending despite API"
        arts (spending_ctx ());
      assert_unit ~label:"declared minting accepts Minting" arts
        (minting_ctx ()));
  (* Omitted source purpose may be filled by API Minting. *)
  let omitted_src =
    {|program ApiFillMint;
params Context
begin
  accept
end.|}
  in
  let filled =
    V2.compile_source
      ~purpose:(Some Cabol_kernel.Script_context.Minting)
      ~filename:"ApiFillMint.pascard" omitted_src
  in
  match filled.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "API-filled minting: expected artifacts"
  | Some arts ->
      assert_fail ~label:"API-filled minting rejects Spending" arts
        (spending_ctx ());
      assert_unit ~label:"API-filled minting accepts Minting" arts
        (minting_ctx ())

let run_pascard_cli ~cli ~args ~stdout_path ~stderr_path =
  let cmd =
    Printf.sprintf "%s %s >%s 2>%s" (Filename.quote cli)
      (String.concat " " (List.map Filename.quote args))
      (Filename.quote stdout_path) (Filename.quote stderr_path)
  in
  Sys.command cmd

module Atomic = Pascard_cli_support.Cli_atomic_publish

(** Injected-[fs_ops] mutants: allocation / backup-2 / publish-2 each return
    [Error] exactly once with destinations preserved and no leftover temps. *)
let test_atomic_publish_injected_failures _ =
  let base = Atomic.default_ops in
  let dir = Filename.temp_dir "atomic_pub_mut_" "" in
  let uplc = Filename.concat dir "pair.uplc" in
  let map = uplc ^ ".map" in
  let sentinel_uplc = "ORIG-UPLC\n" in
  let sentinel_map = "ORIG-MAP\n" in
  let leftover_temps () =
    let contains hay needle =
      let n = String.length needle in
      let len = String.length hay in
      let rec loop i =
        if i + n > len then false
        else if String.sub hay i n = needle then true
        else loop (i + 1)
      in
      loop 0
    in
    Array.to_list (Sys.readdir dir)
    |> List.filter (fun name ->
           let lower = String.lowercase_ascii name in
           contains lower "pascard-stage-" || contains lower "pascard-bak-")
  in
  let assert_preserved ~label =
    assert_equal ~msg:(label ^ ": uplc preserved") sentinel_uplc (read_bin uplc);
    assert_equal ~msg:(label ^ ": map preserved") sentinel_map (read_bin map);
    assert_equal ~msg:(label ^ ": no leftover stage/bak") [] (leftover_temps ())
  in
  (* —— Allocation failure on the 3rd unique_path: prior temps released —— *)
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let alloc_n = ref 0 in
  let alloc_ops =
    {
      base with
      unique_path =
        (fun ~dir ~prefix ->
          incr alloc_n;
          if !alloc_n = 3 then
            raise (Sys_error "injected: unique_path allocation failure")
          else base.unique_path ~dir ~prefix);
    }
  in
  (match
     Atomic.publish_uplc_map_pair ~ops:alloc_ops ~uplc_path:uplc
       ~uplc_text:"NEW-UPLC\n" ~map_json:"NEW-MAP\n" ()
   with
  | Ok () -> assert_failure "allocation mutant: expected Error"
  | Error msg ->
      assert_bool "allocation mutant: message mentions injected"
        (try
           ignore (Str.search_forward (Str.regexp_string "injected") msg 0);
           true
         with Not_found -> false));
  assert_preserved ~label:"allocation mutant";
  assert_equal ~msg:"allocation mutant: stopped at 3rd reserve" 3 !alloc_n;
  (* —— Backup-2 rename failure after UPLC was moved aside —— *)
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let rename_n = ref 0 in
  let bak2_ops =
    {
      base with
      rename =
        (fun src dst ->
          incr rename_n;
          (* take_backup calls: (1) uplc→bak, (2) map→bak — fail the second. *)
          if !rename_n = 2 then
            raise (Sys_error "injected: backup-2 rename failure")
          else base.rename src dst);
    }
  in
  (match
     Atomic.publish_uplc_map_pair ~ops:bak2_ops ~uplc_path:uplc
       ~uplc_text:"NEW-UPLC\n" ~map_json:"NEW-MAP\n" ()
   with
  | Ok () -> assert_failure "backup-2 mutant: expected Error"
  | Error msg ->
      assert_bool "backup-2 mutant: message mentions injected"
        (try
           ignore (Str.search_forward (Str.regexp_string "backup-2") msg 0);
           true
         with Not_found -> false));
  assert_preserved ~label:"backup-2 mutant";
  (* —— Publish-2 rename failure after UPLC published —— *)
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let pub_rename_n = ref 0 in
  let pub2_ops =
    {
      base with
      rename =
        (fun src dst ->
          incr pub_rename_n;
          (* (1) uplc bak, (2) map bak, (3) stage→uplc, (4) stage→map — fail 4. *)
          if !pub_rename_n = 4 then
            raise (Sys_error "injected: publish-2 rename failure")
          else base.rename src dst);
    }
  in
  (match
     Atomic.publish_uplc_map_pair ~ops:pub2_ops ~uplc_path:uplc
       ~uplc_text:"NEW-UPLC\n" ~map_json:"NEW-MAP\n" ()
   with
  | Ok () -> assert_failure "publish-2 mutant: expected Error"
  | Error msg ->
      assert_bool "publish-2 mutant: message mentions injected"
        (try
           ignore (Str.search_forward (Str.regexp_string "publish-2") msg 0);
           true
         with Not_found -> false));
  assert_preserved ~label:"publish-2 mutant"

let test_cli_source_map_atomic_publish _ =
  let dir = Filename.temp_dir "purpose_cli_map_" "" in
  let src_path = Filename.concat dir "TeachMap.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  let map = uplc ^ ".map" in
  let stdout_path = Filename.concat dir "stdout.txt" in
  let stderr_path = Filename.concat dir "stderr.txt" in
  let sentinel_uplc = "SENTINEL-UPLC-UNCHANGED\n" in
  let sentinel_map = "SENTINEL-MAP-UNCHANGED\n" in
  let cli = pascard_cli () in
  if not (Sys.file_exists cli) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  (* —— Success path: teaching --source-map writes UPLC+map together —— *)
  write_bin src_path teaching_map_source;
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  write_bin stdout_path "";
  write_bin stderr_path "";
  let status =
    run_pascard_cli ~cli
      ~args:[ "compile"; src_path; "-o"; uplc; "--source-map" ]
      ~stdout_path ~stderr_path
  in
  assert_equal ~msg:"CLI teaching --source-map exit 0" 0 status;
  let uplc_text = read_bin uplc in
  let map_text = read_bin map in
  assert_bool "CLI wrote UPLC (not sentinel)" (uplc_text <> sentinel_uplc);
  assert_bool "CLI wrote map (not sentinel)" (map_text <> sentinel_map);
  assert_map_matches_uplc ~label:"CLI teaching pair" ~uplc_text map_text;
  (match Envelope.validate_source_map_v3 (String.trim map_text) with
  | Error message -> assert_failure ("CLI map envelope: " ^ message)
  | Ok metrics ->
      assert_bool "CLI map has segments"
        (metrics.Envelope.decoded_vlq_segments > 0));
  (* —— Failure atomicity: real CLI against a proven public mapless route ——
     (legacy Wirth always_accept is not currently accepted by compile_file;
      the residual always-accept line form is the lasting mapless public
      route: artifacts present, source_map_v3=None.) *)
  let mapless_src = Filename.concat dir "MaplessAccept.pascard" in
  let mapless_uplc = Filename.concat dir "mapless.uplc" in
  let mapless_map = mapless_uplc ^ ".map" in
  write_bin mapless_src mapless_public_line_source;
  let pre =
    Cabol_pascard.Pascard.compile_file ~output_file:mapless_uplc mapless_src
  in
  assert_bool "retired mapless line DSL is a public v2 error"
    (Diag.has_error pre.Cabol_backend.Compile.diagnostics);
  assert_equal ~msg:"retired mapless line DSL has no public artifacts" None
    pre.Cabol_backend.Compile.artifacts;
  write_bin mapless_uplc sentinel_uplc;
  write_bin mapless_map sentinel_map;
  write_bin stdout_path "STALE-STDOUT\n";
  write_bin stderr_path "";
  let fail_status =
    run_pascard_cli ~cli
      ~args:[ "compile"; mapless_src; "-o"; mapless_uplc; "--source-map" ]
      ~stdout_path ~stderr_path
  in
  assert_bool "CLI mapless --source-map: nonzero exit" (fail_status <> 0);
  assert_equal ~msg:"CLI mapless: success stdout empty (no stamp/ok)" ""
    (read_bin stdout_path);
  assert_equal ~msg:"CLI mapless: uplc sentinel preserved" sentinel_uplc
    (read_bin mapless_uplc);
  assert_equal ~msg:"CLI mapless: map sentinel preserved" sentinel_map
    (read_bin mapless_map);
  (* —— Map I/O failure: .map path is a directory; stage/rollback must keep
     existing UPLC/map sentinels and leave success stdout empty. —— *)
  let io_src = Filename.concat dir "IoFail.pascard" in
  let io_uplc = Filename.concat dir "iofail.uplc" in
  let io_map = io_uplc ^ ".map" in
  write_bin io_src teaching_map_source;
  write_bin io_uplc sentinel_uplc;
  (try Unix.mkdir io_map 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  assert_bool "map destination is a directory" (Sys.is_directory io_map);
  write_bin stdout_path "STALE-STDOUT\n";
  write_bin stderr_path "";
  let io_status =
    run_pascard_cli ~cli
      ~args:[ "compile"; io_src; "-o"; io_uplc; "--source-map" ]
      ~stdout_path ~stderr_path
  in
  assert_bool "CLI map-dir --source-map: nonzero exit" (io_status <> 0);
  assert_equal ~msg:"CLI map-dir: success stdout empty" "" (read_bin stdout_path);
  assert_equal ~msg:"CLI map-dir: uplc sentinel preserved" sentinel_uplc
    (read_bin io_uplc);
  assert_bool "CLI map-dir: map path still a directory" (Sys.is_directory io_map);
  (* —— Law 6: diagnostic failures keep stdout empty for every stub combo —— *)
  let bad_src = Filename.concat dir "StartsAfterLiteral.pascard" in
  write_bin bad_src
    {|program BadStartsAfter;
params Context
begin
  require Context.Validity.StartsAfter(1);
  accept
end.|};
  let run_fail_silent ~label args =
    let bad_uplc = Filename.concat dir (label ^ ".uplc") in
    let bad_map = bad_uplc ^ ".map" in
    write_bin bad_uplc sentinel_uplc;
    write_bin bad_map sentinel_map;
    write_bin stdout_path "STALE-STDOUT\n";
    write_bin stderr_path "";
    let status =
      run_pascard_cli ~cli
        ~args:("compile" :: bad_src :: "-o" :: bad_uplc :: args)
        ~stdout_path ~stderr_path
    in
    assert_bool (label ^ ": nonzero exit") (status <> 0);
    assert_equal ~msg:(label ^ ": stdout empty") "" (read_bin stdout_path);
    assert_equal ~msg:(label ^ ": uplc sentinel") sentinel_uplc
      (read_bin bad_uplc);
    assert_equal ~msg:(label ^ ": map sentinel") sentinel_map (read_bin bad_map)
  in
  run_fail_silent ~label:"cost-report" [ "--cost-report" ];
  run_fail_silent ~label:"blueprint" [ "--blueprint" ];
  run_fail_silent ~label:"cost+blueprint" [ "--cost-report"; "--blueprint" ];
  run_fail_silent ~label:"source-map" [ "--source-map" ];
  run_fail_silent ~label:"source-map+cost"
    [ "--source-map"; "--cost-report" ];
  (* Unique stage/backup temps must not linger after success or rollback. *)
  let leftover_stage_or_bak =
    let contains hay needle =
      let n = String.length needle in
      let len = String.length hay in
      let rec loop i =
        if i + n > len then false
        else if String.sub hay i n = needle then true
        else loop (i + 1)
      in
      loop 0
    in
    Array.to_list (Sys.readdir dir)
    |> List.filter (fun name ->
           let lower = String.lowercase_ascii name in
           Filename.check_suffix lower ".pascard-stage"
           || Filename.check_suffix lower ".pascard-bak"
           || contains lower "pascard-stage-"
           || contains lower "pascard-bak-")
  in
  assert_equal ~msg:"CLI left no stage/bak temps" [] leftover_stage_or_bak

(* —— 8c. DEF-H-01 (decision D-6): datum shortcut indices resolve from the
   declared record, not hardcoded 0/1 —— *)

let datum_swapped_record_source =
  {|program DatumSwapped;
params Context
purpose spending
type VestingDatum record
  deadline: Integer;
  beneficiary: PaymentKeyHash;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

let datum_extra_field_source =
  {|program DatumExtraField;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  extra: Integer;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

module U = Cabol_uplc.Uplc_ast

(** Rebuild the spending ScriptContext with a datum whose fields are laid out
    exactly as [fields] (the fixture helper always encodes
    [Constr 0 [B beneficiary; I deadline]]). *)
let datum_ctx_with_fields fields ~signatories ~validity_lower =
  let base =
    Fx.to_script_context_data ~signatories ~validity_lower
      ~output_addrs:[ (pkh_ben, 40) ]
      (Fx.Spending
         {
           tx_id = "datum-indices";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 1000;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary = pkh_ben;
         })
  in
  match base with
  | U.Constr
      ( ctx_tag,
        [ txinfo; redeemer;
          U.Constr (si_tag, [ out_ref; U.Constr (_just_tag, [ _ ]) ]) ] ) ->
      U.Constr
        ( ctx_tag,
          [
            txinfo;
            redeemer;
            U.Constr
              ( si_tag,
                [ out_ref; U.Constr (Z.zero, [ U.Constr (Z.zero, fields) ]) ] );
          ] )
  | _ -> assert_failure "fixture: expected spending ScriptContext shape"

let test_datum_swapped_record_reads_declared_indices _ =
  let arts = arts_of ~label:"datum swapped record" datum_swapped_record_source in
  (* Record order (deadline; beneficiary): field 0 is the Integer deadline,
     field 1 the PaymentKeyHash beneficiary. *)
  let fields deadline beneficiary =
    [ U.I (Z.of_int deadline); U.B (Bytes.of_string beneficiary) ]
  in
  assert_unit ~label:"swapped record accepts the intended datum shape" arts
    (datum_ctx_with_fields (fields 1000 pkh_ben) ~signatories:[ pkh_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"swapped record rejects wrong beneficiary bytes" arts
    (datum_ctx_with_fields (fields 1000 pkh_alice) ~signatories:[ pkh_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"swapped record rejects before the real deadline" arts
    (datum_ctx_with_fields (fields 2000 pkh_ben) ~signatories:[ pkh_ben ]
       ~validity_lower:1000)

let test_datum_extra_field_reads_real_deadline _ =
  let arts = arts_of ~label:"datum extra field" datum_extra_field_source in
  (* 3-field record: deadline lives at index 2; the middle [extra] field must
     never be read as the deadline (the old hardcode read index 1 → fail-open
     whenever extra satisfied the validity gate). *)
  let fields deadline extra beneficiary =
    [
      U.B (Bytes.of_string beneficiary);
      U.I (Z.of_int extra);
      U.I (Z.of_int deadline);
    ]
  in
  assert_fail ~label:"extra field never substitutes for the deadline" arts
    (datum_ctx_with_fields (fields 1000 500 pkh_ben) ~signatories:[ pkh_ben ]
       ~validity_lower:500);
  assert_unit ~label:"real deadline field gates acceptance" arts
    (datum_ctx_with_fields (fields 1000 500 pkh_ben) ~signatories:[ pkh_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"wrong signer still rejected with extra field" arts
    (datum_ctx_with_fields (fields 1000 500 pkh_alice) ~signatories:[ pkh_ben ]
       ~validity_lower:1000)

(* N1 (user decision 2026-11-03): field spelling is not a new leg. These
   two flat signer-plus-validity bodies over the declared unlock_time
   field compile on the shared composition path (CU-041/CU-050 are the
   same shapes with lockUntil/for_how_long spelled for their sources);
   the pre-N1 suite pinned them as E022 refusals. *)
let test_fixed_signer_unlock_time_validity_admits _ =
  let arts =
    arts_of ~label:"fixed signer + datum unlock_time"
      fixed_signer_unlock_time_validity_source
  in
  assert_unit ~label:"signer + bound met accepts" arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:1000);
  assert_fail ~label:"below bound rejects" arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:999);
  assert_fail ~label:"wrong key rejects" arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_alice ] ~validity_lower:1000)

let test_datum_unlock_time_validity_admits _ =
  let arts =
    arts_of ~label:"datum signer + datum unlock_time"
      datum_unlock_time_validity_source
  in
  assert_unit ~label:"signer + bound met accepts" arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:1000);
  assert_fail ~label:"below bound rejects" arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:999);
  assert_fail ~label:"wrong key rejects" arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_alice ] ~validity_lower:1000)

let test_datum_shortcut_check_agrees_with_compile _ =
  (* pascard check and pascard compile must agree on the exact shortcut:
     both admit when the declared record resolves both fields. *)
  let diags = Cabol_pascard.Canonical_v2.check_source datum_swapped_record_source in
  assert_equal ~msg:"check admits swapped-order record (no diagnostics)" []
    diags;
  let out = Cabol_pascard.Pascard.compile_source datum_swapped_record_source in
  assert_bool "compile produces artifacts for swapped-order record"
    (match out.Cabol_backend.Compile.artifacts with Some _ -> true | None -> false)

let test_datum_shortcut_without_unique_record_refused _ =
  (* D-6 backstop: with no unique declared record the shortcut must refuse
     with a located diagnostic instead of assuming indices 0/1. *)
  let parsed =
    match Cabol_pascard.Canonical_v2.parse datum_swapped_record_source with
    | Ok parsed -> parsed
    | Error error ->
        assert_failure
          ("parse should succeed: "
          ^ Cabol_pascard.Surface_bridge.error_to_string error)
  in
  let typed_bare =
    {
      parsed.Cabol_pascard.Canonical_v2.typed with
      Cabol_pascard.V2_teaching.P.records = [];
    }
  in
  let diags =
    Cabol_pascard.Canonical_v2.check_typed ~source:datum_swapped_record_source
      typed_bare
  in
  assert_bool
    "check refuses the datum shortcut without a declared record"
    (List.exists
       (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
       diags);
  let out =
    Cabol_pascard.Canonical_v2.compile_typed ~source:datum_swapped_record_source
      typed_bare
  in
  assert_equal ~msg:"compile refuses without a declared record" None
    out.Cabol_backend.Compile.artifacts

let suite =
  "pascard-purpose-leg-truth"
  >::: [
         "minting purpose rejects Spending / accepts Minting"
         >:: test_minting_purpose_not_spending_guard;
         "two validity legs conjunction" >:: test_two_validity_conjunction;
         "public compile_legs two Validity no find_map"
         >:: test_public_compile_legs_two_validity_no_find_map;
         "two paid legs conjunction" >:: test_two_paid_conjunction;
         "two message legs conjunction" >:: test_two_message_conjunction;
         "two sha256 legs conjunction" >:: test_two_sha256_conjunction;
         "two authority legs conjunction" >:: test_two_authority_conjunction;
         "mixed signer/validity/paid preserve all"
         >:: test_mixed_legs_preserve_all;
         "fixed Signer + Validity_datum deadline composition"
         >:: test_fixed_signer_plus_validity_datum;
         "fixed Signer/deadline source order survives lowering"
         >:: test_fixed_signer_deadline_source_order_emitted;
         "fixed Signer + datum unlock_time validity admits"
         >:: test_fixed_signer_unlock_time_validity_admits;
         "fixed Signer + duplicate Validity_datum E022 at extra REQUIRE"
         >:: test_fixed_signer_duplicate_validity_e022_at_extra;
         "fixed Signer+deadline then Paid E022 at Paid REQUIRE"
         >:: test_fixed_signer_deadline_paid_e022_at_paid;
         "fixed Signer then Signer_datum E022 at Signer_datum REQUIRE"
         >:: test_fixed_signer_then_signer_datum_e022_at_signer_datum;
         "Redeemer.Sha256 odd hex E022 at REQUIRE with primary"
         >:: test_bad_redeemer_sha256_e022_at_require;
         "datum shortcut keeps both legs"
         >:: test_datum_shortcut_keeps_both_legs;
         "unknown Datum signer field is exact E022"
         >:: test_datum_unknown_signer_field_e022;
         "duplicate Datum.deadline validity is exact E022"
         >:: test_datum_duplicate_validity_e022;
         "datum unlock_time validity admits"
         >:: test_datum_unlock_time_validity_admits;
         "DEF-H-01 swapped-order record reads declared indices"
         >:: test_datum_swapped_record_reads_declared_indices;
         "DEF-H-01 extra field never substitutes for deadline"
         >:: test_datum_extra_field_reads_real_deadline;
         "DEF-H-01 check and compile agree on exact shortcut"
         >:: test_datum_shortcut_check_agrees_with_compile;
         "DEF-H-01 shortcut without unique record is refused"
         >:: test_datum_shortcut_without_unique_record_refused;
         "StartsAfter literal is exact unsupported E022"
         >:: test_starts_after_literal_unsupported;
         "accept-not-terminal is located E012 with file/CLI atomicity"
         >:: test_accept_not_followed_by_require;
         "nested case-arm accept-not-terminal is located E012"
         >:: test_nested_case_arm_accept_not_terminal;
         "teaching --source-map uses real filename and validates"
         >:: test_teaching_source_map_filename_and_uplc;
         "PROGRAM maps to program declaration line0=0 not purpose"
         >:: test_teaching_program_mapping_at_declaration_not_purpose;
         "source purpose authoritative; API fills omitted only"
         >:: test_source_purpose_authoritative_over_api;
         "atomic publish injected allocation/backup-2/publish-2"
         >:: test_atomic_publish_injected_failures;
         "CLI --source-map atomic publish / refuse without map"
         >:: test_cli_source_map_atomic_publish;
       ]

let () = run_test_tt_main suite
