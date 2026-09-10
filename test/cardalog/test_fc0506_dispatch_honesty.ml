(* Review follow-up (red-first): semantic honesty for FC05/FC06 Constr ports.
   Source claim/cancel/refund tags (distinct integers; not frozen 0/1);
   refuse miswired Horn / illicit variable aliases that the specialized
   residual ignores; order-insensitive unique rule/fact sets.
   Env: CARDALOG_FC05_PORT / CARDALOG_FC06_PORT. *)

open OUnit2
open Cabol_backend

module M = Cabol_cardalog.Surface

let read_file path = In_channel.with_open_text path In_channel.input_all

let port_path env_var rel =
  match Sys.getenv_opt env_var with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let fc05_port =
  port_path "CARDALOG_FC05_PORT"
    "examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog"

let fc06_port =
  port_path "CARDALOG_FC06_PORT"
    "examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog"

let replace_once ~needle ~replacement haystack =
  match
    try Some (Str.search_forward (Str.regexp_string needle) haystack 0)
    with Not_found -> None
  with
  | None -> assert_failure ("needle not found: " ^ needle)
  | Some at ->
      String.sub haystack 0 at ^ replacement
      ^ String.sub haystack (at + String.length needle)
          (String.length haystack - at - String.length needle)

let compile_source ~name source =
  M.compile ~name source

let assert_refused ~msg ~name source =
  let out = compile_source ~name source in
  match out.Compile.artifacts with
  | Some _ -> assert_failure (msg ^ ": expected no artifact")
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure (msg ^ ": expected a diagnostic")
      | d :: _ -> (
          assert_bool (msg ^ ": message") (String.length d.message > 0);
          match d.primary with
          | None -> assert_failure (msg ^ ": expected primary location")
          | Some loc ->
              assert_bool (msg ^ ": line") (loc.line_start > 0);
              assert_equal ~msg:(msg ^ ": filename") name loc.filename))

let assert_compiles source =
  let out = compile_source ~name:"ok.clog" source in
  match out.Compile.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "expected artifact: %s"
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some arts -> arts

(* ---------- 1. Source Constr tags (distinct; not frozen 0/1) ---------- *)

let test_fc05_swapped_tags_compile _ =
  let source = read_file fc05_port in
  let swapped =
    source
    |> replace_once ~needle:"claim_tag(0)." ~replacement:"claim_tag(1)."
    |> replace_once ~needle:"cancel_tag(1)." ~replacement:"cancel_tag(0)."
  in
  ignore (assert_compiles swapped)

let test_fc05_source_claim_tag_two_compiles _ =
  let source = read_file fc05_port in
  let tagged =
    replace_once ~needle:"claim_tag(0)." ~replacement:"claim_tag(2)." source
  in
  ignore (assert_compiles tagged)

let test_fc05_equal_tags_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once ~needle:"cancel_tag(1)." ~replacement:"cancel_tag(0)." source
  in
  assert_refused ~msg:"FC05 equal tags" ~name:"fc05-equal-tags.clog" bad

let test_fc06_swapped_tags_compile _ =
  let source = read_file fc06_port in
  let swapped =
    source
    |> replace_once ~needle:"claim_tag(0)." ~replacement:"claim_tag(1)."
    |> replace_once ~needle:"refund_tag(1)." ~replacement:"refund_tag(0)."
  in
  ignore (assert_compiles swapped)

let test_fc06_source_refund_tag_three_compiles _ =
  let source = read_file fc06_port in
  let tagged =
    replace_once ~needle:"refund_tag(1)." ~replacement:"refund_tag(3)." source
  in
  ignore (assert_compiles tagged)

let test_fc06_equal_tags_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once ~needle:"refund_tag(1)." ~replacement:"refund_tag(0)." source
  in
  assert_refused ~msg:"FC06 equal tags" ~name:"fc06-equal-tags.clog" bad

(* ---------- 2. Miswired Horn must not emit canonical residual ---------- *)

let test_fc05_wrong_output_beneficiary_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"sum(tx_output(Ben, Amount), Amount, Paid)"
      ~replacement:"sum(tx_output(Cust, Amount), Amount, Paid)" source
  in
  assert_refused ~msg:"FC05 wrong paid beneficiary" ~name:"fc05-wrong-ben.clog"
    bad

let test_fc05_sum_amount_aliases_minimum_refused _ =
  (* Distinct Sum.value/amount mutant: lovelace column aliases datum Minimum
     instead of a fresh Amount binder. Currently compiles; residual ignores
     the Horn equality. *)
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:"sum(tx_output(Ben, Amount), Amount, Paid)"
      ~replacement:"sum(tx_output(Ben, Minimum), Minimum, Paid)" source
  in
  assert_refused ~msg:"FC05 Sum Amount aliases Minimum"
    ~name:"fc05-sum-min-alias.clog" bad

let test_fc05_wrong_head_result_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once ~needle:"fc05_claim(Paid, Lower)"
      ~replacement:"fc05_claim(Wrong, Lower)" source
  in
  assert_refused ~msg:"FC05 wrong head result" ~name:"fc05-wrong-head.clog" bad

let test_fc05_cancel_wrong_head_custodian_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once ~needle:"fc05_cancel(Pkh)" ~replacement:"fc05_cancel(Ben)"
      source
  in
  assert_refused ~msg:"FC05 cancel wrong head" ~name:"fc05-cancel-head.clog" bad

let test_fc05_claim_selection_aliases_deadline_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:
        "fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, \
Cust, Deadline, Minimum)"
      ~replacement:
        "fc05_claim(Paid, Lower) :- selected_claim(Deadline), vault_datum(Ben, \
Cust, Deadline, Minimum)" source
  in
  assert_refused ~msg:"FC05 claim selection aliases Deadline"
    ~name:"fc05-sel-deadline.clog" bad

let test_fc05_vault_ben_aliases_cust_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:
        "fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, \
Cust, Deadline, Minimum), tx_signatory(Ben)"
      ~replacement:
        "fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, \
Ben, Deadline, Minimum), tx_signatory(Ben)" source
  in
  assert_refused ~msg:"FC05 vault Ben aliases Cust" ~name:"fc05-ben-cust.clog"
    bad

let test_fc05_cancel_ben_aliases_custodian_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:
        "fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, \
Deadline, Minimum), tx_signatory(Pkh)."
      ~replacement:
        "fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Pkh, Pkh, \
Deadline, Minimum), tx_signatory(Pkh)." source
  in
  assert_refused ~msg:"FC05 cancel Ben aliases custodian"
    ~name:"fc05-cancel-ben-cust.clog" bad

let test_fc05_cancel_selection_aliases_deadline_refused _ =
  let source = read_file fc05_port in
  let bad =
    replace_once
      ~needle:
        "fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, \
Deadline, Minimum), tx_signatory(Pkh)."
      ~replacement:
        "fc05_cancel(Pkh) :- selected_cancel(Deadline), vault_datum(Ben, Pkh, \
Deadline, Minimum), tx_signatory(Pkh)." source
  in
  assert_refused ~msg:"FC05 cancel selection aliases Deadline"
    ~name:"fc05-cancel-sel-deadline.clog" bad

let test_fc06_wrong_hash_operand_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once ~needle:"sha256_eq(Preimage, Hashlock)"
      ~replacement:"sha256_eq(Hashlock, Preimage)" source
  in
  assert_refused ~msg:"FC06 wrong hash operands" ~name:"fc06-wrong-hash.clog"
    bad

let test_fc06_wrong_head_buyer_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once ~needle:"fc06_claim(Buyer)" ~replacement:"fc06_claim(Seller)"
      source
  in
  assert_refused ~msg:"FC06 wrong head buyer" ~name:"fc06-wrong-buyer.clog" bad

let test_fc06_wrong_head_seller_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once ~needle:"fc06_refund(Seller)" ~replacement:"fc06_refund(Buyer)"
      source
  in
  assert_refused ~msg:"FC06 wrong head seller" ~name:"fc06-wrong-seller.clog"
    bad

let test_fc06_wrong_selection_wiring_refused _ =
  (* Claim body must call selected_claim/1 with one variable; wiring the
     cancel/refund selector into the claim rule is refused. *)
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:"fc06_claim(Buyer) :- selected_claim(Action),"
      ~replacement:"fc06_claim(Buyer) :- selected_refund(Action)," source
  in
  assert_refused ~msg:"FC06 wrong selection wiring"
    ~name:"fc06-wrong-selection.clog" bad

let test_fc06_claim_selection_aliases_deadline_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:
        "fc06_claim(Buyer) :- selected_claim(Action), claim_preimage(Preimage), \
htlc_datum(Seller, Buyer, Hashlock, Deadline)"
      ~replacement:
        "fc06_claim(Buyer) :- selected_claim(Deadline), claim_preimage(Preimage), \
htlc_datum(Seller, Buyer, Hashlock, Deadline)" source
  in
  assert_refused ~msg:"FC06 claim selection aliases Deadline"
    ~name:"fc06-sel-deadline.clog" bad

let test_fc06_seller_aliases_buyer_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:
        "htlc_datum(Seller, Buyer, Hashlock, Deadline), sha256_eq(Preimage, \
Hashlock), tx_signatory(Buyer)."
      ~replacement:
        "htlc_datum(Buyer, Buyer, Hashlock, Deadline), sha256_eq(Preimage, \
Hashlock), tx_signatory(Buyer)." source
  in
  assert_refused ~msg:"FC06 seller aliases Buyer" ~name:"fc06-seller-buyer.clog"
    bad

let test_fc06_preimage_aliases_hashlock_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:
        "claim_preimage(Preimage), htlc_datum(Seller, Buyer, Hashlock, \
Deadline), sha256_eq(Preimage, Hashlock)"
      ~replacement:
        "claim_preimage(Hashlock), htlc_datum(Seller, Buyer, Hashlock, \
Deadline), sha256_eq(Hashlock, Hashlock)" source
  in
  assert_refused ~msg:"FC06 Preimage aliases Hashlock"
    ~name:"fc06-preimage-hashlock.clog" bad

let test_fc06_refund_buyer_aliases_seller_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:
        "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, \
Buyer, Hashlock, Deadline), tx_signatory(Seller)"
      ~replacement:
        "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, \
Seller, Hashlock, Deadline), tx_signatory(Seller)" source
  in
  assert_refused ~msg:"FC06 refund Buyer aliases Seller"
    ~name:"fc06-refund-buyer-seller.clog" bad

let test_fc06_refund_selection_aliases_deadline_refused _ =
  let source = read_file fc06_port in
  let bad =
    replace_once
      ~needle:
        "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, \
Buyer, Hashlock, Deadline)"
      ~replacement:
        "fc06_refund(Seller) :- selected_refund(Deadline), htlc_datum(Seller, \
Buyer, Hashlock, Deadline)" source
  in
  assert_refused ~msg:"FC06 refund selection aliases Deadline"
    ~name:"fc06-refund-sel-deadline.clog" bad

(* ---------- 3. Order-insensitive rule/fact sets; byte-identical UPLC ---------- *)

let test_fc05_reordered_facts_byte_identical _ =
  let source = read_file fc05_port in
  let reordered =
    replace_once ~needle:"claim_tag(0).\ncancel_tag(1)."
      ~replacement:"cancel_tag(1).\nclaim_tag(0)." source
  in
  let a = assert_compiles source in
  let b = assert_compiles reordered in
  assert_equal ~msg:"FC05 reordered facts → identical UPLC" a.uplc_text
    b.uplc_text

let test_fc05_reordered_rules_byte_identical _ =
  let source = read_file fc05_port in
  let rules_block =
    "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
     selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
     fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, Cust, \
Deadline, Minimum), tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, \
Paid), Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline.\n\
     fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, \
Deadline, Minimum), tx_signatory(Pkh)."
  in
  let reordered_rules =
    "fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, \
Deadline, Minimum), tx_signatory(Pkh).\n\
     fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, Cust, \
Deadline, Minimum), tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, \
Paid), Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline.\n\
     selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
     selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action)."
  in
  let reordered =
    replace_once ~needle:rules_block ~replacement:reordered_rules source
  in
  let a = assert_compiles source in
  let b = assert_compiles reordered in
  assert_equal ~msg:"FC05 reordered rules → identical UPLC" a.uplc_text
    b.uplc_text

let test_fc06_reordered_facts_byte_identical _ =
  let source = read_file fc06_port in
  let reordered =
    replace_once ~needle:"claim_tag(0).\nrefund_tag(1)."
      ~replacement:"refund_tag(1).\nclaim_tag(0)." source
  in
  let a = assert_compiles source in
  let b = assert_compiles reordered in
  assert_equal ~msg:"FC06 reordered facts → identical UPLC" a.uplc_text
    b.uplc_text

let test_fc06_reordered_rules_byte_identical _ =
  let source = read_file fc06_port in
  let rules_block =
    "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
     selected_refund(Action) :- tx_redeemer_constr(Action), refund_tag(Action).\n\
     fc06_claim(Buyer) :- selected_claim(Action), claim_preimage(Preimage), \
htlc_datum(Seller, Buyer, Hashlock, Deadline), sha256_eq(Preimage, Hashlock), \
tx_signatory(Buyer).\n\
     fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, Buyer, \
Hashlock, Deadline), tx_signatory(Seller), tx_validity_strict_after(Deadline)."
  in
  let reordered_rules =
    "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, Buyer, \
Hashlock, Deadline), tx_signatory(Seller), tx_validity_strict_after(Deadline).\n\
     fc06_claim(Buyer) :- selected_claim(Action), claim_preimage(Preimage), \
htlc_datum(Seller, Buyer, Hashlock, Deadline), sha256_eq(Preimage, Hashlock), \
tx_signatory(Buyer).\n\
     selected_refund(Action) :- tx_redeemer_constr(Action), refund_tag(Action).\n\
     selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action)."
  in
  let reordered =
    replace_once ~needle:rules_block ~replacement:reordered_rules source
  in
  let a = assert_compiles source in
  let b = assert_compiles reordered in
  assert_equal ~msg:"FC06 reordered rules → identical UPLC" a.uplc_text
    b.uplc_text

let suite =
  "cardalog_fc0506_dispatch_honesty"
  >::: [ "fc05_swapped_tags_compile" >:: test_fc05_swapped_tags_compile;
         "fc05_source_claim_tag_two_compiles"
         >:: test_fc05_source_claim_tag_two_compiles;
         "fc05_equal_tags_refused" >:: test_fc05_equal_tags_refused;
         "fc06_swapped_tags_compile" >:: test_fc06_swapped_tags_compile;
         "fc06_source_refund_tag_three_compiles"
         >:: test_fc06_source_refund_tag_three_compiles;
         "fc06_equal_tags_refused" >:: test_fc06_equal_tags_refused;
         "fc05_wrong_output_beneficiary_refused"
         >:: test_fc05_wrong_output_beneficiary_refused;
         "fc05_sum_amount_aliases_minimum_refused"
         >:: test_fc05_sum_amount_aliases_minimum_refused;
         "fc05_wrong_head_result_refused" >:: test_fc05_wrong_head_result_refused;
         "fc05_cancel_wrong_head_custodian_refused"
         >:: test_fc05_cancel_wrong_head_custodian_refused;
         "fc05_claim_selection_aliases_deadline_refused"
         >:: test_fc05_claim_selection_aliases_deadline_refused;
         "fc05_vault_ben_aliases_cust_refused"
         >:: test_fc05_vault_ben_aliases_cust_refused;
         "fc05_cancel_ben_aliases_custodian_refused"
         >:: test_fc05_cancel_ben_aliases_custodian_refused;
         "fc05_cancel_selection_aliases_deadline_refused"
         >:: test_fc05_cancel_selection_aliases_deadline_refused;
         "fc06_wrong_hash_operand_refused"
         >:: test_fc06_wrong_hash_operand_refused;
         "fc06_wrong_head_buyer_refused" >:: test_fc06_wrong_head_buyer_refused;
         "fc06_wrong_head_seller_refused" >:: test_fc06_wrong_head_seller_refused;
         "fc06_wrong_selection_wiring_refused"
         >:: test_fc06_wrong_selection_wiring_refused;
         "fc06_claim_selection_aliases_deadline_refused"
         >:: test_fc06_claim_selection_aliases_deadline_refused;
         "fc06_seller_aliases_buyer_refused"
         >:: test_fc06_seller_aliases_buyer_refused;
         "fc06_preimage_aliases_hashlock_refused"
         >:: test_fc06_preimage_aliases_hashlock_refused;
         "fc06_refund_buyer_aliases_seller_refused"
         >:: test_fc06_refund_buyer_aliases_seller_refused;
         "fc06_refund_selection_aliases_deadline_refused"
         >:: test_fc06_refund_selection_aliases_deadline_refused;
         "fc05_reordered_facts_byte_identical"
         >:: test_fc05_reordered_facts_byte_identical;
         "fc05_reordered_rules_byte_identical"
         >:: test_fc05_reordered_rules_byte_identical;
         "fc06_reordered_facts_byte_identical"
         >:: test_fc06_reordered_facts_byte_identical;
         "fc06_reordered_rules_byte_identical"
         >:: test_fc06_reordered_rules_byte_identical ]

let () = run_test_tt_main suite
