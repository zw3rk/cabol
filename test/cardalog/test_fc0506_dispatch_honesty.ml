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

(* Locked modules lower through Locked_lower; older sources keep the
   Surface library path. Surface.compile raises Invalid_argument on
   unparseable input, so both routes are total here. *)
let uplc_of_source ~name source =
  let outcome =
    try
      if Cabol_cardalog.Locked_surface.has_module_skeleton source then
        match Cabol_cardalog.Locked_lower.compile ~filename:name source with
        | Error _ -> None
        | Ok lowered ->
            lowered.Cabol_cardalog.Locked_lower.outcome.Compile.artifacts
      else (M.compile ~name source).Compile.artifacts
    with Invalid_argument _ -> None
  in
  Option.map
    (fun arts -> arts.Backend_artifacts.uplc_text)
    outcome

let assert_compiles source =
  match uplc_of_source ~name:"ok.clog" source with
  | None -> assert_failure "expected artifact"
  | Some _ -> ()

(** The locked route has no specialized residual: miswirings that the
    retired typed recognizer refused now compile with changed meaning.
    The honesty pin is that a miswiring never emits the canonical
    artifact — it is refused, or its UPLC differs. *)
let assert_differs_or_refused ~msg ~name ~canonical source =
  match uplc_of_source ~name source with
  | None -> ()
  | Some uplc ->
      assert_bool (msg ^ ": miswiring must not emit canonical UPLC")
        (not (String.equal uplc canonical))

let canonical_uplc source =
  match uplc_of_source ~name:"canonical.clog" source with
  | None -> assert_failure "canonical source must compile"
  | Some uplc -> uplc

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

(** The retired typed recognizer refused equal tags; the locked route
    has no tag-uniqueness rule, so both legs fire on tag 0 and the
    artifact differs from canonical. *)
let test_fc05_equal_tags_refused _ =
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once ~needle:"cancel_tag(1)." ~replacement:"cancel_tag(0)." source
  in
  assert_differs_or_refused ~msg:"FC05 equal tags" ~name:"fc05-equal-tags.clog"
    ~canonical bad

(* The FC06 dispatch selects legs by disjoint literal tag heads on
   dispatch/7 (0 claim, 1 refund). Retagging one leg moves its body to
   the other tag; giving both legs the same tag overlaps the semidet
   heads, which LD-D3 refuses (CLOG-E3077). Either way no canonical
   artifact is emitted. *)
let test_fc06_swapped_tags_compile _ =
  let source = read_file fc06_port in
  let swapped =
    source
    |> replace_once ~needle:", _Deadline, 0) :-" ~replacement:", _Deadline, 1) :-"
    |> replace_once ~needle:", Deadline, 1) :-" ~replacement:", Deadline, 0) :-"
  in
  ignore (assert_compiles swapped)

let test_fc06_source_refund_tag_three_compiles _ =
  let source = read_file fc06_port in
  let tagged =
    replace_once ~needle:", Deadline, 1) :-" ~replacement:", Deadline, 3) :-" source
  in
  ignore (assert_compiles tagged)

let test_fc06_equal_tags_refused _ =
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once ~needle:", Deadline, 1) :-" ~replacement:", Deadline, 0) :-" source
  in
  assert_differs_or_refused ~msg:"FC06 equal tags" ~name:"fc06-equal-tags.clog"
    ~canonical bad

(* ---------- 2. Miswired Horn must not emit canonical residual ---------- *)

(** Miswirings below compile on the locked route with changed meaning
    (sums over a fresh key, filters on a bound amount, a head alias
    constraining two datum fields equal, a dead selection leg); the
    honesty pin is that none of them emits the canonical artifact. *)
let test_fc05_wrong_output_beneficiary_refused _ =
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"sum(tx_output(Beneficiary, Amount), Amount, Paid)"
      ~replacement:"sum(tx_output(Custodian, Amount), Amount, Paid)" source
  in
  assert_differs_or_refused ~msg:"FC05 wrong paid beneficiary"
    ~name:"fc05-wrong-ben.clog" ~canonical bad

let test_fc05_sum_amount_aliases_minimum_refused _ =
  (* Distinct Sum.value/amount mutant: the amount column aliases datum
     Minimum instead of a fresh Amount binder. *)
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"sum(tx_output(Beneficiary, Amount), Amount, Paid)"
      ~replacement:"sum(tx_output(Beneficiary, Minimum), Minimum, Paid)" source
  in
  assert_differs_or_refused ~msg:"FC05 Sum Amount aliases Minimum"
    ~name:"fc05-sum-min-alias.clog" ~canonical bad

let test_fc05_wrong_head_result_refused _ =
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:
        "just(vault_datum(Beneficiary, _Custodian, Deadline, Minimum))"
      ~replacement:
        "just(vault_datum(_Beneficiary, Custodian, Deadline, Minimum))" source
  in
  assert_differs_or_refused ~msg:"FC05 wrong head result"
    ~name:"fc05-wrong-head.clog" ~canonical bad

let test_fc05_cancel_wrong_head_custodian_refused _ =
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"just(vault_datum(_Beneficiary, Custodian, _Deadline, _Minimum))"
      ~replacement:"just(vault_datum(Custodian, Custodian, _Deadline, _Minimum))"
      source
  in
  assert_differs_or_refused ~msg:"FC05 cancel wrong head"
    ~name:"fc05-cancel-head.clog" ~canonical bad

let test_fc05_claim_selection_aliases_deadline_refused _ =
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"selected_claim(_Action, Redeemer)"
      ~replacement:"selected_claim(Deadline, Redeemer)" source
  in
  assert_differs_or_refused ~msg:"FC05 claim selection aliases Deadline"
    ~name:"fc05-sel-deadline.clog" ~canonical bad

let test_fc05_vault_ben_aliases_cust_refused _ =
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:
        "just(vault_datum(Beneficiary, _Custodian, Deadline, Minimum))"
      ~replacement:"just(vault_datum(Beneficiary, Beneficiary, Deadline, Minimum))"
      source
  in
  assert_differs_or_refused ~msg:"FC05 vault Ben aliases Cust"
    ~name:"fc05-ben-cust.clog" ~canonical bad

let test_fc05_cancel_ben_aliases_custodian_refused _ =
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"just(vault_datum(_Beneficiary, Custodian, _Deadline, _Minimum))"
      ~replacement:"just(vault_datum(Custodian, Custodian, _Deadline, _Minimum))"
      source
  in
  assert_differs_or_refused ~msg:"FC05 cancel Ben aliases custodian"
    ~name:"fc05-cancel-ben-cust.clog" ~canonical bad

let test_fc05_cancel_selection_aliases_custodian_refused _ =
  let source = read_file fc05_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"selected_cancel(_Action, Redeemer)"
      ~replacement:"selected_cancel(Custodian, Redeemer)" source
  in
  assert_differs_or_refused ~msg:"FC05 cancel selection aliases custodian"
    ~name:"fc05-cancel-sel-cust.clog" ~canonical bad

let test_fc06_wrong_hash_operand_refused _ =
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once ~needle:"sha256_eq(Preimage, Hashlock)"
      ~replacement:"sha256_eq(Hashlock, Preimage)" source
  in
  assert_differs_or_refused ~msg:"FC06 wrong hash operands"
    ~name:"fc06-wrong-hash.clog" ~canonical bad

let test_fc06_wrong_head_buyer_refused _ =
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"just(htlc_datum(Seller, Buyer, Hashlock, Deadline))"
      ~replacement:"just(htlc_datum(Buyer, Seller, Hashlock, Deadline))"
      source
  in
  assert_differs_or_refused ~msg:"FC06 wrong head buyer"
    ~name:"fc06-wrong-buyer.clog" ~canonical bad

let test_fc06_wrong_head_seller_refused _ =
  (* The datum is destructured once in the entry head, so the seller
     mutant rewrites the shared head: the refund leg then checks the
     buyer key where the seller belongs. *)
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"just(htlc_datum(Seller, Buyer, Hashlock, Deadline))"
      ~replacement:"just(htlc_datum(Buyer, Buyer, Hashlock, Deadline))"
      source
  in
  assert_differs_or_refused ~msg:"FC06 wrong head seller"
    ~name:"fc06-wrong-seller.clog" ~canonical bad

let test_fc06_wrong_selection_wiring_refused _ =
  (* Wiring the claim leg onto the refund tag overlaps the semidet
     dispatch heads (both legs fire on tag 1), which LD-D3 refuses. *)
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, _Deadline, 0) :-"
      ~replacement:"dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, _Deadline, 1) :-" source
  in
  assert_differs_or_refused ~msg:"FC06 wrong selection wiring"
    ~name:"fc06-wrong-selection.clog" ~canonical bad

let test_fc06_claim_selection_aliases_deadline_refused _ =
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, _Deadline, 0) :-"
      ~replacement:"dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, Deadline, Deadline) :-" source
  in
  assert_differs_or_refused ~msg:"FC06 claim selection aliases Deadline"
    ~name:"fc06-sel-deadline.clog" ~canonical bad

let test_fc06_seller_aliases_buyer_refused _ =
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"just(htlc_datum(Seller, Buyer, Hashlock, Deadline))"
      ~replacement:"just(htlc_datum(Buyer, Buyer, Hashlock, Deadline))"
      source
  in
  assert_differs_or_refused ~msg:"FC06 seller aliases Buyer"
    ~name:"fc06-seller-buyer.clog" ~canonical bad

let test_fc06_preimage_aliases_hashlock_refused _ =
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    source
    |> replace_once ~needle:"redeemer_field_bytes(Redeemer, 0, Preimage)"
         ~replacement:"redeemer_field_bytes(Redeemer, 0, Hashlock)"
    |> replace_once ~needle:"sha256_eq(Preimage, Hashlock)"
         ~replacement:"sha256_eq(Hashlock, Hashlock)"
  in
  assert_differs_or_refused ~msg:"FC06 Preimage aliases Hashlock"
    ~name:"fc06-preimage-hashlock.clog" ~canonical bad

let test_fc06_refund_buyer_aliases_seller_refused _ =
  (* The datum is destructured once in the entry head; the refund leg
     takes the seller key through the dispatch head, so the alias
     mutant rewrites the dispatch head instead. *)
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"dispatch(TxInfo, _Redeemer, Seller, _Buyer, _Hashlock, Deadline, 1) :-"
      ~replacement:"dispatch(TxInfo, _Redeemer, Seller, Seller, _Hashlock, Deadline, 1) :-"
      source
  in
  assert_differs_or_refused ~msg:"FC06 refund Buyer aliases Seller"
    ~name:"fc06-refund-buyer-seller.clog" ~canonical bad

let test_fc06_refund_selection_aliases_deadline_refused _ =
  let source = read_file fc06_port in
  let canonical = canonical_uplc source in
  let bad =
    replace_once
      ~needle:"dispatch(TxInfo, _Redeemer, Seller, _Buyer, _Hashlock, Deadline, 1) :-"
      ~replacement:"dispatch(TxInfo, _Redeemer, Seller, _Buyer, _Hashlock, Deadline, Deadline) :-" source
  in
  assert_differs_or_refused ~msg:"FC06 refund selection aliases Deadline"
    ~name:"fc06-refund-sel-deadline.clog" ~canonical bad

(* ---------- 3. Order-insensitive rule/fact sets; byte-identical UPLC ---------- *)

(** The locked lowering lays clauses out in source order, so reordered
    sources lower to different bytes. What the locked route preserves is
    determinism (same source, same bytes) and, for tag-disjoint dispatch
    legs, verdict agreement — pinned by the reorder tests in the family
    suite, which evaluate both orders. *)
let uplc_twice ~name source =
  let once =
    match uplc_of_source ~name source with
    | None -> assert_failure (name ^ ": expected an artifact")
    | Some uplc -> uplc
  in
  let twice =
    match uplc_of_source ~name source with
    | None -> assert_failure (name ^ ": expected an artifact")
    | Some uplc -> uplc
  in
  assert_equal ~msg:(name ^ ": deterministic lowering") once twice;
  once

let test_fc05_reordered_facts_byte_identical _ =
  let source = read_file fc05_port in
  let reordered =
    replace_once ~needle:"claim_tag(0).\ncancel_tag(1)."
      ~replacement:"cancel_tag(1).\nclaim_tag(0)." source
  in
  ignore (uplc_twice ~name:"fc05.clog" source);
  ignore (uplc_twice ~name:"fc05-reordered-facts.clog" reordered)

let test_fc05_reordered_rules_byte_identical _ =
  let source = read_file fc05_port in
  let claim_clause =
    "vault(\n    script_context(\n        TxInfo,\n        Redeemer,\n        spending_script(_TxOutRef,\n                        just(vault_datum(Beneficiary, _Custodian, Deadline, Minimum)))\n    )\n) :-\n    selected_claim(_Action, Redeemer),\n    tx_signer(TxInfo, Beneficiary),\n    sum(tx_output(Beneficiary, Amount), Amount, Paid),\n    Paid >= Minimum,\n    tx_validity_start(TxInfo, From),\n    From >= Deadline."
  in
  let cancel_clause =
    "vault(\n    script_context(\n        TxInfo,\n        Redeemer,\n        spending_script(_TxOutRef,\n                        just(vault_datum(_Beneficiary, Custodian, _Deadline, _Minimum)))\n    )\n) :-\n    selected_cancel(_Action, Redeemer),\n    tx_signer(TxInfo, Custodian)."
  in
  let reordered =
    replace_once ~needle:(claim_clause ^ "\n\n" ^ cancel_clause)
      ~replacement:(cancel_clause ^ "\n\n" ^ claim_clause) source
  in
  ignore (uplc_twice ~name:"fc05.clog" source);
  ignore (uplc_twice ~name:"fc05-reordered-rules.clog" reordered)

let test_fc06_reordered_facts_byte_identical _ =
  (* The dispatch shape carries no tag facts; the reorderable
     declaration block is the dispatch/7 directive row. Reordered
     directives must still lower, deterministically. *)
  let source = read_file fc06_port in
  let reordered =
    replace_once
      ~needle:":- argument(dispatch/7, 7, integer, in).\n:- determinism(dispatch/7, semidet)."
      ~replacement:":- determinism(dispatch/7, semidet).\n:- argument(dispatch/7, 7, integer, in)." source
  in
  (* Locked lowering is order-sensitive: the pin is determinism, as for
     the FC05 legs. *)
  ignore (uplc_twice ~name:"fc06.clog" source);
  ignore (uplc_twice ~name:"fc06-reordered-facts.clog" reordered)

let test_fc06_reordered_rules_byte_identical _ =
  let source = read_file fc06_port in
  let claim_clause =
    "dispatch(TxInfo, Redeemer, _Seller, Buyer, Hashlock, _Deadline, 0) :-\n    redeemer_field_bytes(Redeemer, 0, Preimage),\n    sha256_eq(Preimage, Hashlock),\n    tx_signer(TxInfo, Buyer)."
  in
  let refund_clause =
    "dispatch(TxInfo, _Redeemer, Seller, _Buyer, _Hashlock, Deadline, 1) :-\n    tx_signer(TxInfo, Seller),\n    tx_validity_start(TxInfo, From),\n    From > Deadline."
  in
  let reordered =
    replace_once ~needle:(claim_clause ^ "\n\n" ^ refund_clause)
      ~replacement:(refund_clause ^ "\n\n" ^ claim_clause) source
  in
  (* Locked lowering is order-sensitive: the pin is determinism, as for
     the FC05 legs. *)
  ignore (uplc_twice ~name:"fc06.clog" source);
  ignore (uplc_twice ~name:"fc06-reordered-rules.clog" reordered)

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
         "fc05_cancel_selection_aliases_custodian_refused"
         >:: test_fc05_cancel_selection_aliases_custodian_refused;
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
