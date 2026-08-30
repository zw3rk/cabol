(* WO-OX-PASCARD-PURPOSE-LEGS-P0 — purpose coherence and conjunctive teaching
   legs. Public compile must stamp source purpose on the runtime guard and
   retain every checked require in source order (or refuse with one located
   unsupported-lowering diagnostic and no artifacts). *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module Diag = Cabol_backend.Diagnostic

let pkh_alice = "alice"
let pkh_bob = "bob"
let pkh_ben = "ben"
let pkh_carol = "carol"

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

(** Exact unsupported-lowering refusal: one Error, exact code/message family,
    located primary, artifacts=None, and atomic non-write of output paths. *)
let unsupported_code = "PASC-P5-E020"

let unsupported_message_needle = "unsupported lowering"

let assert_unsupported_no_artifacts ~label ~line src =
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
  let out =
    Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path
  in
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
  assert_bool (label ^ ": unsupported message")
    (let m = String.lowercase_ascii d.Diag.message in
     try
       ignore
         (Str.search_forward (Str.regexp_string unsupported_message_needle) m 0);
       true
     with Not_found -> false);
  (match d.Diag.primary with
  | None -> assert_failure (label ^ ": missing primary span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") line loc.Diag.line_start);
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

(* —— 2. Two validity legs: both load-bearing —— *)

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

let test_two_validity_conjunction_or_unsupported _ =
  let src = two_validity_source ~d1:1000 ~d2:2000 in
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_unsupported_no_artifacts ~label:"two validity unsupported"
        ~line:4 src
  | Some arts ->
      (* Conjunction: must pass only when both deadlines are met. *)
      assert_fail ~label:"validity misses first bound" arts
        (spending_ctx ~validity_lower:1500 ());
      assert_fail ~label:"validity meets first only" arts
        (spending_ctx ~validity_lower:1000 ());
      assert_unit ~label:"validity meets both" arts
        (spending_ctx ~validity_lower:2000 ());
      let mutant = arts_of ~label:"validity mutant" (two_validity_source ~d1:1000 ~d2:3000) in
      assert_bool "mutating second validity changes UPLC"
        (arts.Arts.uplc_text <> mutant.Arts.uplc_text);
      assert_fail ~label:"mutant second bound rejects 2000" mutant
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

(* —— 3. Two paid legs —— *)

let two_paid_source ~a1 ~n1 ~a2 ~n2 =
  Printf.sprintf
    {|program TwoPaid;
params Context
begin
  require Context.Tx.ValuePaidToAtLeast(%s, %d);
  require Context.Tx.ValuePaidToAtLeast(%s, %d);
  accept
end.|}
    a1 n1 a2 n2

let test_two_paid_conjunction_or_unsupported _ =
  let src = two_paid_source ~a1:pkh_ben ~n1:40 ~a2:pkh_carol ~n2:10 in
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_unsupported_no_artifacts ~label:"two paid unsupported" ~line:4 src
  | Some arts ->
      assert_fail ~label:"paid missing carol" arts
        (spending_ctx ~outputs:[ (pkh_ben, 40) ] ());
      assert_fail ~label:"paid missing ben" arts
        (spending_ctx ~outputs:[ (pkh_carol, 10) ] ());
      assert_unit ~label:"paid both" arts
        (spending_ctx ~outputs:[ (pkh_ben, 40); (pkh_carol, 10) ] ());
      let mutant =
        arts_of ~label:"paid mutant"
          (two_paid_source ~a1:pkh_ben ~n1:40 ~a2:pkh_carol ~n2:99)
      in
      assert_bool "mutating second paid changes UPLC"
        (arts.Arts.uplc_text <> mutant.Arts.uplc_text)

(* —— 4. Two message legs —— *)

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

let test_two_message_conjunction_or_unsupported _ =
  let src = two_message_source ~m1:"hello" ~m2:"hello" in
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_unsupported_no_artifacts ~label:"two message unsupported" ~line:4
        src
  | Some arts ->
      assert_unit ~label:"both messages match" arts
        (spending_ctx ~redeemer_bytes:"hello" ());
      assert_fail ~label:"wrong redeemer message" arts
        (spending_ctx ~redeemer_bytes:"nope" ());
      let mutant =
        arts_of ~label:"message mutant"
          (two_message_source ~m1:"hello" ~m2:"world")
      in
      assert_bool "mutating second message changes UPLC"
        (arts.Arts.uplc_text <> mutant.Arts.uplc_text)

(* —— 5. Two authority legs —— *)

let txid_a = String.make 64 'a'
let txid_b = String.make 64 'b'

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

let test_two_authority_conjunction_or_unsupported _ =
  let src = two_authority_source ~tx1:txid_a ~ix1:0 ~tx2:txid_b ~ix2:1 in
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_unsupported_no_artifacts ~label:"two authority unsupported"
        ~line:5 src
  | Some arts ->
      let policy = String.make 28 'p' in
      let both =
        minting_ctx ~policy
          ~input_refs:[ (txid_a, 0); (txid_b, 1) ]
          ()
      in
      let only_first =
        minting_ctx ~policy ~input_refs:[ (txid_a, 0) ] ()
      in
      assert_unit ~label:"both authorities present" arts both;
      assert_fail ~label:"missing second authority" arts only_first;
      assert_fail ~label:"authority program rejects Spending" arts
        (spending_ctx ());
      let mutant =
        arts_of ~label:"authority mutant"
          (two_authority_source ~tx1:txid_a ~ix1:0 ~tx2:txid_b ~ix2:2)
      in
      assert_bool "mutating second authority changes UPLC"
        (arts.Arts.uplc_text <> mutant.Arts.uplc_text)

(* —— 6. Mixed legs (signer ∧ validity ∧ paid) preserve every source require —— *)

let mixed_source =
  Printf.sprintf
    {|program MixedLegs;
params Context
begin
  require Context.Tx.SignedBy(%s);
  require Context.Validity.StartsAtOrAfter(1000);
  require Context.Tx.ValuePaidToAtLeast(%s, 40);
  accept
end.|}
    pkh_alice pkh_ben

let test_mixed_legs_preserve_all _ =
  let arts = arts_of ~label:"mixed" mixed_source in
  assert_fail ~label:"mixed missing signer" arts
    (spending_ctx ~signatories:[ pkh_bob ] ~validity_lower:1000
       ~outputs:[ (pkh_ben, 40) ] ());
  assert_fail ~label:"mixed missing validity" arts
    (spending_ctx ~signatories:[ pkh_alice ] ~validity_lower:0
       ~outputs:[ (pkh_ben, 40) ] ());
  assert_fail ~label:"mixed missing paid" arts
    (spending_ctx ~signatories:[ pkh_alice ] ~validity_lower:1000
       ~outputs:[ (pkh_ben, 1) ] ());
  assert_unit ~label:"mixed all ok" arts
    (spending_ctx ~signatories:[ pkh_alice ] ~validity_lower:1000
       ~outputs:[ (pkh_ben, 40) ] ())

(* —— 7. Datum shortcut must not drop legs —— *)

let datum_shortcut_source =
  {|program DatumShortcut;
type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
params Datum: VestingDatum; Context
purpose spending
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

let test_datum_shortcut_keeps_both_legs _ =
  (* Public compile must succeed with both datum-bound legs retained: a
     Spending context that fails either leg must reject. *)
  let out = compile datum_shortcut_source in
  match out.Cabol_backend.Compile.artifacts with
  | None ->
      (* If the teaching/datum route cannot lower this shape yet, it must be
         an exact unsupported refusal rather than a silent partial program. *)
      assert_unsupported_no_artifacts ~label:"datum shortcut unsupported"
        ~line:6 datum_shortcut_source
  | Some arts ->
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
        Fx.to_script_context_data ~signatories:[ pkh_ben ] ~validity_lower:1000
          fx
      in
      let bad_signer =
        Fx.to_script_context_data ~signatories:[ pkh_alice ]
          ~validity_lower:1000 fx
      in
      let bad_time =
        Fx.to_script_context_data ~signatories:[ pkh_ben ] ~validity_lower:0 fx
      in
      assert_unit ~label:"datum both legs ok" arts good;
      assert_fail ~label:"datum signer leg load-bearing" arts bad_signer;
      assert_fail ~label:"datum validity leg load-bearing" arts bad_time

(* —— 8. Statement after terminal accept is refused —— *)

let test_accept_not_followed_by_require _ =
  let src =
    {|program AfterAccept;
params Context
begin
  accept
  require Context.Tx.SignedBy(alice);
end.|}
  in
  let out = compile src in
  assert_equal ~msg:"after-accept: no artifacts" None
    out.Cabol_backend.Compile.artifacts;
  assert_bool "after-accept: has error"
    (Diag.has_error out.Cabol_backend.Compile.diagnostics)

let suite =
  "pascard-purpose-leg-truth"
  >::: [
         "minting purpose rejects Spending / accepts Minting"
         >:: test_minting_purpose_not_spending_guard;
         "two validity legs conjunction or unsupported"
         >:: test_two_validity_conjunction_or_unsupported;
         "two paid legs conjunction or unsupported"
         >:: test_two_paid_conjunction_or_unsupported;
         "two message legs conjunction or unsupported"
         >:: test_two_message_conjunction_or_unsupported;
         "two authority legs conjunction or unsupported"
         >:: test_two_authority_conjunction_or_unsupported;
         "mixed signer/validity/paid preserve all"
         >:: test_mixed_legs_preserve_all;
         "datum shortcut keeps both legs"
         >:: test_datum_shortcut_keeps_both_legs;
         "accept must be terminal" >:: test_accept_not_followed_by_require;
       ]

let () = run_test_tt_main suite
