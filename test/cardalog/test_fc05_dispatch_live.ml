open OUnit2

module P = Cabol_cardalog.Fc05_dispatch_plan
module C = Cabol_cardalog.Fc05_dispatch_cps
module S = Cabol_cardalog.Syntax
module K = Cabol_cardalog.Checked
module R = Cabol_cardalog.Reference_executor
module CR = Cabol_cardalog.Cardano_relations
module FC = Cabol_cardalog.Fact_catalog
module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture

let get_plan () =
  match P.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (P.format_error error)

let get_compiled () =
  match C.compile (get_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (C.format_error error)

let contains haystack needle =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0); true
  with Not_found -> false

let a4g_name (scope, stable_site, role, ordinal) =
  let buffer = Buffer.create (String.length scope * 3) in
  let encode text =
    String.iter
      (fun c ->
        Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code c)))
      text
  in
  encode scope;
  let scope = Buffer.contents buffer in
  Buffer.clear buffer;
  encode stable_site;
  let stable_site = Buffer.contents buffer in
  Buffer.clear buffer;
  encode role;
  let role = Buffer.contents buffer in
  "a4g_" ^ scope ^ "_" ^ stable_site ^ "_" ^ role ^ "_"
  ^ string_of_int ordinal

let expected_use_names scope rows =
  List.map
    (fun (stable_site, role, ordinal) ->
      a4g_name (scope, stable_site, role, ordinal))
    rows

let assert_s01_validity_roles scope
    (locs : Cabol_backend.Backend_input.source_map_locs) =
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  let generated role = a4g_name (scope, "c5_claim_validity", role, 0) in
  List.iter
    (fun role ->
      let name = generated role in
      assert_bool ("retired validity value role remains: " ^ name)
        (not (List.mem name locs.use_site_names)))
    [ "validity_lower_data"; "validity_lower"; "validity_compare" ];
  List.iter
    (fun role ->
      let name = generated role in
      assert_bool ("validity continuation role is missing: " ^ name)
        (List.mem name locs.use_site_names))
    [ "validity_lower_data_k"; "validity_lower_k"; "validity_compare_k" ]

let stable_names (locs : Cabol_backend.Backend_input.source_map_locs) =
  List.filter (fun (name, _) -> not (List.mem name locs.use_site_names)) locs.loc_map
  |> List.map fst


let expected_claim_use_site_names =
  expected_use_names "cardalog-c5-fc05-claim-live"
    [
      ("c5_claim_signer", "signer_null_k", 0);
      ("c5_claim_signer", "signer_is_nil", 0);
      ("c5_claim_signer", "signer_head_k", 0);
      ("c5_claim_signer", "signer_head", 0);
      ("c5_claim_signer", "signer_unb_k", 0);
      ("c5_claim_signer", "signer_bytes", 0);
      ("c5_claim_signer", "signer_equals_k", 0);
      ("c5_claim_signer", "signer_equal", 0);
      ("c5_claim_signer", "signer_tail_k", 0);
      ("c5_claim_signer", "signer_tail", 0);
      ("c5_claim_signer", "signer_self", 0);
      ("c5_claim_signer", "signer_xs", 0);
      ("c5_claim_signer", "signer_loop", 0);
      ("c5_claim_signer", "signer_list_k", 0);
      ("c5_claim_signer", "signer_list", 0);
      ("c5_claim_signer", "signer_bound_null_k", 0);
      ("c5_claim_signer", "signer_bound_is_nil", 0);
      ("c5_claim_signer", "signer_bound_tail_k", 0);
      ("c5_claim_signer", "signer_bound_tail", 0);
      ("c5_claim_signer", "signer_bound_self", 0);
      ("c5_claim_signer", "signer_bound_xs", 0);
      ("c5_claim_signer", "signer_bound_loop", 0);
      ("c5_claim_signer", "signer_bound_list_k", 0);
      ("c5_claim_signer", "signer_bound_list", 0);
      ("c5_claim_signer", "signer_remaining", 0);
      ("c5_claim_signer", "signer_remaining2", 0);
      ("c5_claim_signer", "signer_decrement_k", 0);
      ("c5_claim_signer", "signer_overflow_bound_k", 0);
      ("c5_claim_signer", "signer_overflow_bound", 0);
      (* S1 ABI migration: the paid walk allocates through
         allocate_bounded_value_paid_names (enrolled O=8 bound). *)
      ("c5_claim_paid_threshold", "paid_outputs_list_k", 0);
      ("c5_claim_paid_threshold", "paid_outputs_list", 0);
      ("c5_claim_paid_sum", "paid_sum_identity", 0);
      ("c5_claim_paid_threshold", "paid_threshold_k", 0);
      ("c5_claim_paid_threshold", "paid_threshold_acc", 0);
      ("c5_claim_paid_threshold", "paid_threshold_result", 0);
      ("c5_claim_paid_threshold", "paid_threshold_ok", 0);
      ("c5_claim_paid_loop", "paid_loop", 0);
      ("c5_claim_paid_loop", "paid_loop_self", 0);
      ("c5_claim_paid_loop", "paid_loop_xs", 0);
      ("c5_claim_paid_loop", "paid_loop_acc", 0);
      ("c5_claim_paid_loop", "paid_loop_seen", 0);
      ("c5_claim_paid_loop", "paid_loop_null_k", 0);
      ("c5_claim_paid_loop", "paid_loop_is_nil", 0);
      ("c5_claim_paid_loop", "paid_loop_remaining", 0);
      ("c5_claim_paid_overflow", "paid_overflow_bound_k", 0);
      ("c5_claim_paid_overflow", "paid_overflow_bound", 0);
      ("c5_claim_paid_loop", "paid_loop_decrement_k", 0);
      ("c5_claim_paid_loop", "paid_loop_remaining2", 0);
      ("c5_claim_paid_loop", "paid_seen_init_k", 0);
      ("c5_claim_paid_loop", "paid_seen_init", 0);
      ("c5_claim_paid_sum", "paid_state_k", 0);
      ("c5_claim_paid_sum", "paid_next_acc_k", 0);
      ("c5_claim_paid_sum", "paid_next_acc", 0);
      ("c5_claim_paid_sum", "paid_next_seen", 0);
      ("c5_claim_paid_loop", "paid_loop_tail_k", 0);
      ("c5_claim_paid_loop", "paid_loop_tail", 0);
      ("c5_claim_output_projection", "paid_projection_head_k", 0);
      ("c5_claim_output_projection", "paid_projection_head", 0);
      ("c5_claim_output_projection", "paid_projection_txout_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_pair", 0);
      (* S1 validation: the fail-closed tag checks add the txout/addr tag
         pairs and the cred_script (Constr 1) test after cred_tag_ok. *)
      ("c5_claim_output_projection", "paid_projection_txout_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag_ok_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag_ok", 0);
      ("c5_claim_output_projection", "paid_projection_txout_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_fields", 0);
      ("c5_claim_output_projection", "paid_projection_addr_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_data", 0);
      ("c5_claim_output_projection", "paid_projection_after_addr_k", 0);
      ("c5_claim_output_projection", "paid_projection_after_addr", 0);
      ("c5_claim_output_projection", "paid_projection_value_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_value_data", 0);
      ("c5_claim_output_projection", "paid_projection_addr_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_pair", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_ok_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_ok", 0);
      ("c5_claim_output_projection", "paid_projection_addr_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_fields", 0);
      ("c5_claim_output_projection", "paid_projection_cred_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_data", 0);
      ("c5_claim_output_projection", "paid_projection_cred_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_pair", 0);
      ("c5_claim_output_projection", "paid_projection_cred_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_tag", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_tag_ok_k", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_tag_ok", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_script_k", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_script", 0);
      ("c5_claim_output_projection", "paid_projection_cred_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_fields", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_data", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_k", 0);
      ("c5_claim_output_projection", "paid_projection_pkh", 0);
      ("c5_claim_beneficiary_filter", "paid_filter_equals_k", 0);
      ("c5_claim_beneficiary_filter", "paid_filter_matches", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_loop", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_self", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_xs", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_null_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_nil", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_head_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_head", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_eq_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_eq", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_tail_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_tail", 0);
      ("c5_claim_beneficiary_filter", "paid_seen_cons_k", 0);
      ("c5_claim_beneficiary_filter", "paid_seen_cons", 0);
      ("c5_claim_paid_sum", "paid_value_outer_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer", 0);
      ("c5_claim_paid_sum", "paid_value_sym_loop", 0);
      ("c5_claim_paid_sum", "paid_value_sym_self", 0);
      ("c5_claim_paid_sum", "paid_value_sym_xs", 0);
      ("c5_claim_paid_sum", "paid_value_sym_acc", 0);
      ("c5_claim_paid_sum", "paid_value_sym_null_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_nil", 0);
      ("c5_claim_paid_sum", "paid_value_sym_head_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_head", 0);
      ("c5_claim_paid_sum", "paid_value_outer_tail_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer_tail", 0);
      ("c5_claim_paid_sum", "paid_value_sym_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_data", 0);
      ("c5_claim_paid_sum", "paid_value_inner_map_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_map", 0);
      ("c5_claim_paid_sum", "paid_value_sym_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym", 0);
      ("c5_claim_paid_sum", "paid_value_sym_ok_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_ok", 0);
      ("c5_claim_paid_sum", "paid_value_inner_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner", 0);
      ("c5_claim_paid_sum", "paid_value_tn_loop", 0);
      ("c5_claim_paid_sum", "paid_value_tn_self", 0);
      ("c5_claim_paid_sum", "paid_value_tn_xs", 0);
      ("c5_claim_paid_sum", "paid_value_tn_acc", 0);
      ("c5_claim_paid_sum", "paid_value_tn_null_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_nil", 0);
      ("c5_claim_paid_sum", "paid_value_tn_head_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_head", 0);
      ("c5_claim_paid_sum", "paid_value_inner_tail_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_tail", 0);
      ("c5_claim_paid_sum", "paid_value_tn_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_data", 0);
      ("c5_claim_paid_sum", "paid_value_qty_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_qty_data", 0);
      ("c5_claim_paid_sum", "paid_value_tn_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn", 0);
      ("c5_claim_paid_sum", "paid_value_tn_ok_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_ok", 0);
      ("c5_claim_paid_sum", "paid_value_qty_k", 0);
      ("c5_claim_paid_sum", "paid_value_qty", 0);
      ("c5_claim_paid_sum", "paid_value_inner_add_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_acc2", 0);
      ("c5_claim_paid_sum", "paid_value_inner_resume_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_total", 0);
      ("c5_claim_paid_sum", "paid_value_outer_add_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer_acc2", 0);
      ("c5_claim_paid_sum", "paid_value_total_k", 0);
      ("c5_claim_paid_sum", "paid_value_total", 0);
      ("c5_claim_paid_sum", "paid_sum_add_k", 0);
      ("c5_claim_paid_sum", "paid_sum_acc2", 0);
      ("c5_claim_validity", "validity_range_unconstr_k", 0);
      ("c5_claim_validity", "validity_range_pair", 0);
      ("c5_claim_validity", "validity_range_tag_k", 0);
      ("c5_claim_validity", "validity_range_tag", 0);
      ("c5_claim_validity", "validity_range_tag_equals_k", 0);
      ("c5_claim_validity", "validity_range_tag_equals", 0);
      ("c5_claim_validity", "validity_range_fields_k", 0);
      ("c5_claim_validity", "validity_range_fields", 0);
      ("c5_claim_validity", "validity_lower_data_k", 0);
      ("c5_claim_validity", "validity_lower_k", 0);
      ("c5_claim_validity", "validity_compare_k", 0);
      ("c5_claim_signer", "context_unconstr_k", 0);
      ("c5_claim_signer", "context_pair", 0);
      ("c5_claim_signer", "context_tag_k", 0);
      ("c5_claim_signer", "context_tag", 0);
      ("c5_claim_signer", "context_tag_equals_k", 0);
      ("c5_claim_signer", "context_tag_equals", 0);
      ("c5_claim_signer", "context_fields_k", 0);
      ("c5_claim_signer", "context_fields", 0);
      ("c5_claim_signer", "shape_script_context_tail_k", 1);
      ("c5_claim_signer", "shape_script_context_tail", 1);
      ("c5_claim_signer", "shape_script_context_tail_k", 2);
      ("c5_claim_signer", "shape_script_context_tail", 2);
      ("c5_claim_signer", "shape_script_context_tail_k", 3);
      ("c5_claim_signer", "shape_script_context_tail", 3);
      ("c5_claim_signer", "shape_script_context_null_k", 0);
      ("c5_claim_signer", "shape_script_context_is_null", 0);
      ("c5_claim_signer", "txinfo_head_k", 0);
      ("c5_claim_signer", "txinfo", 0);
      ("c5_claim_signer", "redeemer_head_k", 0);
      ("c5_claim_signer", "redeemer", 0);
      ("c5_claim_signer", "txinfo_unconstr_k", 0);
      ("c5_claim_signer", "txinfo_pair", 0);
      ("c5_claim_signer", "txinfo_tag_k", 0);
      ("c5_claim_signer", "txinfo_tag", 0);
      ("c5_claim_signer", "txinfo_tag_equals_k", 0);
      ("c5_claim_signer", "txinfo_tag_equals", 0);
      ("c5_claim_signer", "txinfo_fields_k", 0);
      ("c5_claim_signer", "txinfo_fields", 0);
      ("c5_claim_signer", "shape_txinfo_tail_k", 1);
      ("c5_claim_signer", "shape_txinfo_tail", 1);
      ("c5_claim_signer", "shape_txinfo_tail_k", 2);
      ("c5_claim_signer", "shape_txinfo_tail", 2);
      ("c5_claim_signer", "shape_txinfo_tail_k", 3);
      ("c5_claim_signer", "shape_txinfo_tail", 3);
      ("c5_claim_signer", "shape_txinfo_tail_k", 4);
      ("c5_claim_signer", "shape_txinfo_tail", 4);
      ("c5_claim_signer", "shape_txinfo_tail_k", 5);
      ("c5_claim_signer", "shape_txinfo_tail", 5);
      ("c5_claim_signer", "shape_txinfo_tail_k", 6);
      ("c5_claim_signer", "shape_txinfo_tail", 6);
      ("c5_claim_signer", "shape_txinfo_tail_k", 7);
      ("c5_claim_signer", "shape_txinfo_tail", 7);
      ("c5_claim_signer", "shape_txinfo_tail_k", 8);
      ("c5_claim_signer", "shape_txinfo_tail", 8);
      ("c5_claim_signer", "shape_txinfo_tail_k", 9);
      ("c5_claim_signer", "shape_txinfo_tail", 9);
      ("c5_claim_signer", "shape_txinfo_tail_k", 10);
      ("c5_claim_signer", "shape_txinfo_tail", 10);
      ("c5_claim_signer", "shape_txinfo_tail_k", 11);
      ("c5_claim_signer", "shape_txinfo_tail", 11);
      ("c5_claim_signer", "shape_txinfo_tail_k", 12);
      ("c5_claim_signer", "shape_txinfo_tail", 12);
      ("c5_claim_signer", "shape_txinfo_tail_k", 13);
      ("c5_claim_signer", "shape_txinfo_tail", 13);
      ("c5_claim_signer", "shape_txinfo_tail_k", 14);
      ("c5_claim_signer", "shape_txinfo_tail", 14);
      ("c5_claim_signer", "shape_txinfo_tail_k", 15);
      ("c5_claim_signer", "shape_txinfo_tail", 15);
      ("c5_claim_signer", "shape_txinfo_tail_k", 16);
      ("c5_claim_signer", "shape_txinfo_tail", 16);
      ("c5_claim_signer", "shape_txinfo_null_k", 0);
      ("c5_claim_signer", "shape_txinfo_is_null", 0);
      ("c5_claim_signer", "outputs_head_k", 0);
      ("c5_claim_signer", "outputs", 0);
      ("c5_claim_signer", "valid_range_head_k", 0);
      ("c5_claim_signer", "valid_range", 0);
      ("c5_claim_signer", "signatories_head_k", 0);
      ("c5_claim_signer", "signatories", 0)
    ]


let expected_cancel_use_site_names =
  expected_use_names "cardalog-c4j-fc05-cancel-live"
    [
      ("c4j_cancel_signer", "signer_null_k", 0);
      ("c4j_cancel_signer", "signer_is_nil", 0);
      ("c4j_cancel_signer", "signer_head_k", 0);
      ("c4j_cancel_signer", "signer_head", 0);
      ("c4j_cancel_signer", "signer_unb_k", 0);
      ("c4j_cancel_signer", "signer_bytes", 0);
      ("c4j_cancel_signer", "signer_equals_k", 0);
      ("c4j_cancel_signer", "signer_equal", 0);
      ("c4j_cancel_signer", "signer_tail_k", 0);
      ("c4j_cancel_signer", "signer_tail", 0);
      ("c4j_cancel_signer", "signer_self", 0);
      ("c4j_cancel_signer", "signer_xs", 0);
      ("c4j_cancel_signer", "signer_loop", 0);
      ("c4j_cancel_signer", "signer_data_k", 0);
      ("c4j_cancel_signer", "signer_data", 0);
      ("c4j_cancel_signer", "signer_list_k", 0);
      ("c4j_cancel_signer", "signer_list", 0);
      ("c4j_cancel_signer", "context_unconstr_k", 0);
      ("c4j_cancel_signer", "context_pair", 0);
      ("c4j_cancel_signer", "context_snd_k", 0);
      ("c4j_cancel_signer", "context_fields", 0);
      ("c4j_cancel_signer", "txinfo_head_k", 0);
      ("c4j_cancel_signer", "txinfo", 0);
      ("c4j_cancel_signer", "txinfo_unconstr_k", 0);
      ("c4j_cancel_signer", "txinfo_pair", 0);
      ("c4j_cancel_signer", "txinfo_snd_k", 0);
      ("c4j_cancel_signer", "txinfo_fields", 0);
      ("c4j_cancel_signer", "context_tag_k", 0);
      ("c4j_cancel_signer", "context_tag", 0);
      ("c4j_cancel_signer", "context_tag_equals_k", 0);
      ("c4j_cancel_signer", "context_tag_equals", 0);
      ("c4j_cancel_signer", "txinfo_tag_k", 0);
      ("c4j_cancel_signer", "txinfo_tag", 0);
      ("c4j_cancel_signer", "txinfo_tag_equals_k", 0);
      ("c4j_cancel_signer", "txinfo_tag_equals", 0);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 16);
      ("c4j_cancel_signer", "shape_txinfo_tail", 16);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 15);
      ("c4j_cancel_signer", "shape_txinfo_tail", 15);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 14);
      ("c4j_cancel_signer", "shape_txinfo_tail", 14);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 13);
      ("c4j_cancel_signer", "shape_txinfo_tail", 13);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 12);
      ("c4j_cancel_signer", "shape_txinfo_tail", 12);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 11);
      ("c4j_cancel_signer", "shape_txinfo_tail", 11);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 10);
      ("c4j_cancel_signer", "shape_txinfo_tail", 10);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 9);
      ("c4j_cancel_signer", "shape_txinfo_tail", 9);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 8);
      ("c4j_cancel_signer", "shape_txinfo_tail", 8);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 7);
      ("c4j_cancel_signer", "shape_txinfo_tail", 7);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 6);
      ("c4j_cancel_signer", "shape_txinfo_tail", 6);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 5);
      ("c4j_cancel_signer", "shape_txinfo_tail", 5);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 4);
      ("c4j_cancel_signer", "shape_txinfo_tail", 4);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 3);
      ("c4j_cancel_signer", "shape_txinfo_tail", 3);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 2);
      ("c4j_cancel_signer", "shape_txinfo_tail", 2);
      ("c4j_cancel_signer", "shape_txinfo_tail_k", 1);
      ("c4j_cancel_signer", "shape_txinfo_tail", 1);
      ("c4j_cancel_signer", "shape_txinfo_null_k", 0);
      ("c4j_cancel_signer", "shape_txinfo_is_null", 0);
      ("c4j_cancel_signer", "shape_script_context_tail_k", 3);
      ("c4j_cancel_signer", "shape_script_context_tail", 3);
      ("c4j_cancel_signer", "shape_script_context_tail_k", 2);
      ("c4j_cancel_signer", "shape_script_context_tail", 2);
      ("c4j_cancel_signer", "shape_script_context_tail_k", 1);
      ("c4j_cancel_signer", "shape_script_context_tail", 1);
      ("c4j_cancel_signer", "shape_script_context_null_k", 0);
      ("c4j_cancel_signer", "shape_script_context_is_null", 0)
    ]


let expected_dispatch_use_site_names =
  expected_use_names "cardalog-c6b-fc05-dispatch-live"
    [
      ("c6b_redeemer_projection", "redeemer_int_k", 0);
      ("c6b_redeemer_projection", "redeemer_int", 0);
      ("c6b_dispatch", "redeemer_first_equals_k", 0);
      ("c6b_dispatch", "redeemer_first_equals", 0);
      ("c6b_dispatch", "redeemer_second_equals_k", 0);
      ("c6b_dispatch", "redeemer_second_equals", 0);
      ("c5_claim_signer", "signer_null_k", 0);
      ("c5_claim_signer", "signer_is_nil", 0);
      ("c5_claim_signer", "signer_head_k", 0);
      ("c5_claim_signer", "signer_head", 0);
      ("c5_claim_signer", "signer_unb_k", 0);
      ("c5_claim_signer", "signer_bytes", 0);
      ("c5_claim_signer", "signer_equals_k", 0);
      ("c5_claim_signer", "signer_equal", 0);
      ("c5_claim_signer", "signer_tail_k", 0);
      ("c5_claim_signer", "signer_tail", 0);
      ("c5_claim_signer", "signer_self", 0);
      ("c5_claim_signer", "signer_xs", 0);
      ("c5_claim_signer", "signer_loop", 0);
      ("c5_claim_signer", "signer_list_k", 0);
      ("c5_claim_signer", "signer_list", 0);
      ("c5_claim_signer", "signer_bound_null_k", 0);
      ("c5_claim_signer", "signer_bound_is_nil", 0);
      ("c5_claim_signer", "signer_bound_tail_k", 0);
      ("c5_claim_signer", "signer_bound_tail", 0);
      ("c5_claim_signer", "signer_bound_self", 0);
      ("c5_claim_signer", "signer_bound_xs", 0);
      ("c5_claim_signer", "signer_bound_loop", 0);
      ("c5_claim_signer", "signer_bound_list_k", 0);
      ("c5_claim_signer", "signer_bound_list", 0);
      ("c5_claim_signer", "signer_remaining", 0);
      ("c5_claim_signer", "signer_remaining2", 0);
      ("c5_claim_signer", "signer_decrement_k", 0);
      ("c5_claim_signer", "signer_overflow_bound_k", 0);
      ("c5_claim_signer", "signer_overflow_bound", 0);
      (* S1 ABI migration: the paid walk allocates through
         allocate_bounded_value_paid_names (enrolled O=8 bound). *)
      ("c5_claim_paid_threshold", "paid_outputs_list_k", 0);
      ("c5_claim_paid_threshold", "paid_outputs_list", 0);
      ("c5_claim_paid_sum", "paid_sum_identity", 0);
      ("c5_claim_paid_threshold", "paid_threshold_k", 0);
      ("c5_claim_paid_threshold", "paid_threshold_acc", 0);
      ("c5_claim_paid_threshold", "paid_threshold_result", 0);
      ("c5_claim_paid_threshold", "paid_threshold_ok", 0);
      ("c5_claim_paid_loop", "paid_loop", 0);
      ("c5_claim_paid_loop", "paid_loop_self", 0);
      ("c5_claim_paid_loop", "paid_loop_xs", 0);
      ("c5_claim_paid_loop", "paid_loop_acc", 0);
      ("c5_claim_paid_loop", "paid_loop_seen", 0);
      ("c5_claim_paid_loop", "paid_loop_null_k", 0);
      ("c5_claim_paid_loop", "paid_loop_is_nil", 0);
      ("c5_claim_paid_loop", "paid_loop_remaining", 0);
      ("c5_claim_paid_overflow", "paid_overflow_bound_k", 0);
      ("c5_claim_paid_overflow", "paid_overflow_bound", 0);
      ("c5_claim_paid_loop", "paid_loop_decrement_k", 0);
      ("c5_claim_paid_loop", "paid_loop_remaining2", 0);
      ("c5_claim_paid_loop", "paid_seen_init_k", 0);
      ("c5_claim_paid_loop", "paid_seen_init", 0);
      ("c5_claim_paid_sum", "paid_state_k", 0);
      ("c5_claim_paid_sum", "paid_next_acc_k", 0);
      ("c5_claim_paid_sum", "paid_next_acc", 0);
      ("c5_claim_paid_sum", "paid_next_seen", 0);
      ("c5_claim_paid_loop", "paid_loop_tail_k", 0);
      ("c5_claim_paid_loop", "paid_loop_tail", 0);
      ("c5_claim_output_projection", "paid_projection_head_k", 0);
      ("c5_claim_output_projection", "paid_projection_head", 0);
      ("c5_claim_output_projection", "paid_projection_txout_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_pair", 0);
      (* S1 validation: the fail-closed tag checks add the txout/addr tag
         pairs and the cred_script (Constr 1) test after cred_tag_ok. *)
      ("c5_claim_output_projection", "paid_projection_txout_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag_ok_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag_ok", 0);
      ("c5_claim_output_projection", "paid_projection_txout_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_fields", 0);
      ("c5_claim_output_projection", "paid_projection_addr_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_data", 0);
      ("c5_claim_output_projection", "paid_projection_after_addr_k", 0);
      ("c5_claim_output_projection", "paid_projection_after_addr", 0);
      ("c5_claim_output_projection", "paid_projection_value_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_value_data", 0);
      ("c5_claim_output_projection", "paid_projection_addr_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_pair", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_ok_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_ok", 0);
      ("c5_claim_output_projection", "paid_projection_addr_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_fields", 0);
      ("c5_claim_output_projection", "paid_projection_cred_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_data", 0);
      ("c5_claim_output_projection", "paid_projection_cred_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_pair", 0);
      ("c5_claim_output_projection", "paid_projection_cred_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_tag", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_tag_ok_k", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_tag_ok", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_script_k", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_script", 0);
      ("c5_claim_output_projection", "paid_projection_cred_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_fields", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_data", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_k", 0);
      ("c5_claim_output_projection", "paid_projection_pkh", 0);
      ("c5_claim_beneficiary_filter", "paid_filter_equals_k", 0);
      ("c5_claim_beneficiary_filter", "paid_filter_matches", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_loop", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_self", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_xs", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_null_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_nil", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_head_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_head", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_eq_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_eq", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_tail_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_tail", 0);
      ("c5_claim_beneficiary_filter", "paid_seen_cons_k", 0);
      ("c5_claim_beneficiary_filter", "paid_seen_cons", 0);
      ("c5_claim_paid_sum", "paid_value_outer_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer", 0);
      ("c5_claim_paid_sum", "paid_value_sym_loop", 0);
      ("c5_claim_paid_sum", "paid_value_sym_self", 0);
      ("c5_claim_paid_sum", "paid_value_sym_xs", 0);
      ("c5_claim_paid_sum", "paid_value_sym_acc", 0);
      ("c5_claim_paid_sum", "paid_value_sym_null_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_nil", 0);
      ("c5_claim_paid_sum", "paid_value_sym_head_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_head", 0);
      ("c5_claim_paid_sum", "paid_value_outer_tail_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer_tail", 0);
      ("c5_claim_paid_sum", "paid_value_sym_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_data", 0);
      ("c5_claim_paid_sum", "paid_value_inner_map_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_map", 0);
      ("c5_claim_paid_sum", "paid_value_sym_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym", 0);
      ("c5_claim_paid_sum", "paid_value_sym_ok_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_ok", 0);
      ("c5_claim_paid_sum", "paid_value_inner_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner", 0);
      ("c5_claim_paid_sum", "paid_value_tn_loop", 0);
      ("c5_claim_paid_sum", "paid_value_tn_self", 0);
      ("c5_claim_paid_sum", "paid_value_tn_xs", 0);
      ("c5_claim_paid_sum", "paid_value_tn_acc", 0);
      ("c5_claim_paid_sum", "paid_value_tn_null_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_nil", 0);
      ("c5_claim_paid_sum", "paid_value_tn_head_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_head", 0);
      ("c5_claim_paid_sum", "paid_value_inner_tail_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_tail", 0);
      ("c5_claim_paid_sum", "paid_value_tn_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_data", 0);
      ("c5_claim_paid_sum", "paid_value_qty_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_qty_data", 0);
      ("c5_claim_paid_sum", "paid_value_tn_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn", 0);
      ("c5_claim_paid_sum", "paid_value_tn_ok_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_ok", 0);
      ("c5_claim_paid_sum", "paid_value_qty_k", 0);
      ("c5_claim_paid_sum", "paid_value_qty", 0);
      ("c5_claim_paid_sum", "paid_value_inner_add_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_acc2", 0);
      ("c5_claim_paid_sum", "paid_value_inner_resume_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_total", 0);
      ("c5_claim_paid_sum", "paid_value_outer_add_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer_acc2", 0);
      ("c5_claim_paid_sum", "paid_value_total_k", 0);
      ("c5_claim_paid_sum", "paid_value_total", 0);
      ("c5_claim_paid_sum", "paid_sum_add_k", 0);
      ("c5_claim_paid_sum", "paid_sum_acc2", 0);
      ("c5_claim_validity", "validity_range_unconstr_k", 0);
      ("c5_claim_validity", "validity_range_pair", 0);
      ("c5_claim_validity", "validity_range_tag_k", 0);
      ("c5_claim_validity", "validity_range_tag", 0);
      ("c5_claim_validity", "validity_range_tag_equals_k", 0);
      ("c5_claim_validity", "validity_range_tag_equals", 0);
      ("c5_claim_validity", "validity_range_fields_k", 0);
      ("c5_claim_validity", "validity_range_fields", 0);
      ("c5_claim_validity", "validity_lower_data_k", 0);
      ("c5_claim_validity", "validity_lower_k", 0);
      ("c5_claim_validity", "validity_compare_k", 0);
      ("c4j_cancel_signer", "signer_null_k", 0);
      ("c4j_cancel_signer", "signer_is_nil", 0);
      ("c4j_cancel_signer", "signer_head_k", 0);
      ("c4j_cancel_signer", "signer_head", 0);
      ("c4j_cancel_signer", "signer_unb_k", 0);
      ("c4j_cancel_signer", "signer_bytes", 0);
      ("c4j_cancel_signer", "signer_equals_k", 0);
      ("c4j_cancel_signer", "signer_equal", 0);
      ("c4j_cancel_signer", "signer_tail_k", 0);
      ("c4j_cancel_signer", "signer_tail", 0);
      ("c4j_cancel_signer", "signer_self", 0);
      ("c4j_cancel_signer", "signer_xs", 0);
      ("c4j_cancel_signer", "signer_loop", 0);
      ("c4j_cancel_signer", "signer_list_k", 0);
      ("c4j_cancel_signer", "signer_list", 0);
      ("c4j_cancel_signer", "signer_bound_null_k", 0);
      ("c4j_cancel_signer", "signer_bound_is_nil", 0);
      ("c4j_cancel_signer", "signer_bound_tail_k", 0);
      ("c4j_cancel_signer", "signer_bound_tail", 0);
      ("c4j_cancel_signer", "signer_bound_self", 0);
      ("c4j_cancel_signer", "signer_bound_xs", 0);
      ("c4j_cancel_signer", "signer_bound_loop", 0);
      ("c4j_cancel_signer", "signer_bound_list_k", 0);
      ("c4j_cancel_signer", "signer_bound_list", 0);
      ("c4j_cancel_signer", "signer_remaining", 0);
      ("c4j_cancel_signer", "signer_remaining2", 0);
      ("c4j_cancel_signer", "signer_decrement_k", 0);
      ("c4j_cancel_signer", "signer_overflow_bound_k", 0);
      ("c4j_cancel_signer", "signer_overflow_bound", 0);
      ("c6b_redeemer_projection", "context_unconstr_k", 0);
      ("c6b_redeemer_projection", "context_pair", 0);
      ("c6b_redeemer_projection", "context_tag_k", 0);
      ("c6b_redeemer_projection", "context_tag", 0);
      ("c6b_redeemer_projection", "context_tag_equals_k", 0);
      ("c6b_redeemer_projection", "context_tag_equals", 0);
      ("c6b_redeemer_projection", "context_fields_k", 0);
      ("c6b_redeemer_projection", "context_fields", 0);
      ("c6b_redeemer_projection", "shape_script_context_tail_k", 1);
      ("c6b_redeemer_projection", "shape_script_context_tail", 1);
      ("c6b_redeemer_projection", "shape_script_context_tail_k", 2);
      ("c6b_redeemer_projection", "shape_script_context_tail", 2);
      ("c6b_redeemer_projection", "shape_script_context_tail_k", 3);
      ("c6b_redeemer_projection", "shape_script_context_tail", 3);
      ("c6b_redeemer_projection", "shape_script_context_null_k", 0);
      ("c6b_redeemer_projection", "shape_script_context_is_null", 0);
      ("c6b_redeemer_projection", "txinfo_head_k", 0);
      ("c6b_redeemer_projection", "txinfo", 0);
      ("c6b_redeemer_projection", "redeemer_head_k", 0);
      ("c6b_redeemer_projection", "redeemer", 0);
      ("c6b_redeemer_projection", "txinfo_unconstr_k", 0);
      ("c6b_redeemer_projection", "txinfo_pair", 0);
      ("c6b_redeemer_projection", "txinfo_tag_k", 0);
      ("c6b_redeemer_projection", "txinfo_tag", 0);
      ("c6b_redeemer_projection", "txinfo_tag_equals_k", 0);
      ("c6b_redeemer_projection", "txinfo_tag_equals", 0);
      ("c6b_redeemer_projection", "txinfo_fields_k", 0);
      ("c6b_redeemer_projection", "txinfo_fields", 0);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 1);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 1);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 2);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 2);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 3);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 3);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 4);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 4);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 5);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 5);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 6);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 6);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 7);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 7);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 8);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 8);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 9);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 9);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 10);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 10);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 11);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 11);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 12);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 12);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 13);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 13);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 14);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 14);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 15);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 15);
      ("c6b_redeemer_projection", "shape_txinfo_tail_k", 16);
      ("c6b_redeemer_projection", "shape_txinfo_tail", 16);
      ("c6b_redeemer_projection", "shape_txinfo_null_k", 0);
      ("c6b_redeemer_projection", "shape_txinfo_is_null", 0);
      ("c6b_redeemer_projection", "outputs_head_k", 0);
      ("c6b_redeemer_projection", "outputs", 0);
      ("c6b_redeemer_projection", "valid_range_head_k", 0);
      ("c6b_redeemer_projection", "valid_range", 0);
      ("c6b_redeemer_projection", "signatories_head_k", 0);
      ("c6b_redeemer_projection", "signatories", 0)
    ]

let count haystack needle =
  let regexp = Str.regexp_string needle in
  let rec loop at total =
    try
      let next = Str.search_forward regexp haystack at in
      loop (next + String.length needle) (total + 1)
    with Not_found -> total
  in
  loop 0 0

let find_predicate (plan : P.candidate) name =
  match List.find_opt
      (fun (predicate : Cabol_cardalog.Planner.predicate_plan) -> predicate.name = name)
      plan.claim.analysis.planner.predicates with
  | Some predicate -> predicate
  | None -> assert_failure ("missing predicate plan " ^ name)

let reject label candidate =
  match P.validate_and_rebuild candidate with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error error ->
      assert_equal P.canonical_filename error.span.start_pos.filename

let test_source_checker_planner_and_tags _ =
  let plan = get_plan () in
  let syntax =
    match S.parse ~filename:P.canonical_filename P.canonical_source with
    | Ok syntax -> syntax
    | Error error -> assert_failure (S.format_error error)
  in
  assert_equal P.canonical_source (S.pretty syntax);
  let checked =
    match K.check_declarative_program syntax with
    | Ok checked -> checked
    | Error error -> assert_failure (K.format_error error)
  in
  assert_equal checked plan.checked_program;
  assert_equal 10 (List.length checked);
  assert_equal [ "tx_signatory"; "tx_redeemer_int"; "claim_tag"; "cancel_tag";
                 "selected_claim"; "selected_cancel" ]
    [ plan.tx_signatory.name; plan.tx_redeemer_int.name; plan.claim_tag_decl.name;
      plan.cancel_tag_decl.name; plan.selected_claim.name; plan.selected_cancel.name ];
  List.iter
    (fun (declaration : K.declaration) -> assert_equal K.Set declaration.multiplicity)
    [ plan.tx_signatory; plan.tx_redeemer_int; plan.claim_tag_decl;
      plan.cancel_tag_decl; plan.selected_claim; plan.selected_cancel ];
  (match plan.claim_tag_fact.arguments, plan.cancel_tag_fact.arguments with
   | [ claim ], [ cancel ] ->
       assert_equal K.Integer claim.typ;
       assert_equal K.Integer cancel.typ;
       assert_equal (S.Integer_literal Z.zero) claim.source;
       assert_equal (S.Integer_literal Z.one) cancel.source
   | _ -> assert_failure "tag facts are not unary integers");
  assert_equal Z.zero plan.claim_tag;
  assert_equal Z.one plan.cancel_tag;
  assert_bool "tag values are distinct" (not (Z.equal plan.claim_tag plan.cancel_tag));
  List.iter
    (fun (name, bound, source_count, admitted) ->
      let predicate = find_predicate plan name in
      assert_equal ~printer:Z.to_string bound predicate.finite_bound;
      assert_equal ~printer:Z.to_string source_count predicate.source_occurrence_count;
      assert_equal ~printer:Z.to_string admitted predicate.admitted_count;
      assert_equal K.Set predicate.multiplicity;
      assert_equal Cabol_cardalog.Planner.Acyclic predicate.recursion)
    [ ("tx_signatory", Z.of_int 8, Z.zero, Z.zero);
      ("tx_redeemer_int", Z.one, Z.zero, Z.zero);
      ("claim_tag", Z.one, Z.one, Z.one);
      ("cancel_tag", Z.one, Z.one, Z.one);
      ("selected_claim", Z.one, Z.zero, Z.zero);
      ("selected_cancel", Z.one, Z.zero, Z.zero) ];
  let assert_schedule (association : P.association) expected =
    assert_equal expected
      (List.map (fun (goal : Cabol_cardalog.Planner.scheduled_goal) ->
         goal.source_index, goal.goal.atom.predicate, goal.binding_before,
         goal.binding_after) association.rule_plan.goals)
  in
  assert_schedule plan.claim [ (0, "tx_redeemer_int", [], [ "Action" ]);
                               (1, "claim_tag", [ "Action" ], [ "Action" ]) ];
  assert_schedule plan.cancel [ (0, "tx_redeemer_int", [], [ "Action" ]);
                               (1, "cancel_tag", [ "Action" ], [ "Action" ]) ]

let check_association (association : P.association) selected opposite tag
    (fact_span : S.span) fact_pred =
    assert_equal 1 (List.length association.final_row.values);
    assert_equal [ FC.Integer tag ] association.final_row.values;
    assert_equal 1 (List.length association.redeemer_row.values);
    assert_equal [ FC.Integer tag ] association.redeemer_row.values;
    let selected_rows =
      List.find (fun (relation : R.relation) -> relation.declaration.name = selected)
        association.reference.relations
    in
    assert_equal 1 (List.length selected_rows.rows);
    let other_rows =
      List.find (fun (relation : R.relation) -> relation.declaration.name = opposite)
        association.reference.relations
    in
    assert_equal [] other_rows.rows;
  match association.final_proof with
  | R.Rule_application { predicate; goals; _ } ->
      assert_equal selected predicate;
      assert_equal 2 (List.length goals);
      (match goals with
       | [ external_witness; source ] ->
           (match external_witness.proof with
            | R.External_typed { relation; row_id; fixture_index } ->
                assert_equal "tx_redeemer_int" relation;
                assert_equal association.redeemer_row.id row_id;
                assert_equal Z.zero fixture_index
            | _ -> assert_failure "redeemer witness is not External_typed");
           (match source.proof with
            | R.Source_fact { predicate; row_id; span } ->
                assert_equal fact_pred predicate;
                assert_equal source.row_id row_id;
                assert_equal fact_span span
            | _ -> assert_failure "tag witness is not Source_fact")
       | _ -> assert_failure "dispatch proof does not have two goals")
  | _ -> assert_failure "dispatch final proof is not a rule application"

let test_reference_association _ =
  let plan = get_plan () in
  check_association plan.claim "selected_claim" "selected_cancel" plan.claim_tag
    plan.spans.claim_fact "claim_tag";
  check_association plan.cancel "selected_cancel" "selected_claim" plan.cancel_tag
    plan.spans.cancel_fact "cancel_tag";
  assert_equal plan.checked_program plan.claim.analysis.checked_program;
  assert_equal plan.checked_program plan.cancel.analysis.checked_program;
  assert_bool "claim has typed redeemer row"
    (List.exists (fun (row : CR.typed_external_row) -> row.id = plan.claim.redeemer_row.id)
       plan.claim.analysis.redeemer_int.rows)

let test_candidate_forgery_matrix _ =
  let plan = get_plan () in
  reject "source" { plan with source = plan.source ^ "\n" };
  reject "filename" { plan with filename = "attacker.clog" };
  reject "bounds" { plan with bounds = { plan.bounds with claim_tag = Z.of_int 2 } };
  reject "claim tag" { plan with claim_tag = Z.one };
  reject "cancel tag" { plan with cancel_tag = Z.zero };
  reject "equal tags" { plan with claim_tag = plan.cancel_tag };
  reject "swapped tags" { plan with claim_tag = Z.one; cancel_tag = Z.zero };
  reject "checked program" { plan with checked_program = [] };
  reject "claim fact" { plan with claim_tag_fact = { plan.claim_tag_fact with predicate = "x" } };
  reject "cancel fact" { plan with cancel_tag_fact = { plan.cancel_tag_fact with predicate = "x" } };
  reject "claim analysis" { plan with claim = { plan.claim with analysis = plan.cancel.analysis } };
  reject "cancel analysis" { plan with cancel = { plan.cancel with analysis = plan.claim.analysis } };
  reject "claim reference" { plan with claim = { plan.claim with reference = plan.cancel.reference } };
  reject "cancel reference" { plan with cancel = { plan.cancel with reference = plan.claim.reference } };
  reject "claim schedule" { plan with claim = { plan.claim with rule_plan =
    { plan.claim.rule_plan with goals = [] } } };
  reject "cancel proof" { plan with cancel = { plan.cancel with final_proof =
    R.Source_fact { predicate = "cancel_tag"; row_id = "forged"; span = plan.spans.cancel_fact } } };
  reject "claim candidate" { plan with claim_plan =
    { plan.claim_plan with beneficiary_atom = "attacker" } };
  reject "cancel candidate" { plan with cancel_plan =
    { plan.cancel_plan with custodian_authority = "attacker" } };
  reject "association" { plan with claim = { plan.claim with final_row = plan.cancel.final_row } };
  reject "branch swap" { plan with claim = plan.cancel; cancel = plan.claim };
  let forged = { plan with spans = { plan.spans with dispatch =
    { plan.spans.dispatch with start_pos =
      { plan.spans.dispatch.start_pos with filename = "attacker.clog" } } } } in
  reject "span" forged

let expected_loc (span : S.span) =
  { Cabol_common.Ast.filename = span.start_pos.filename; line_start = span.start_pos.line;
    line_end = span.end_pos.line; col_start = max 0 (span.start_pos.column - 1);
    col_end = max 0 (span.end_pos.column - 1) }

let test_retained_branches_and_artifact _ =
  let plan = get_plan () in
  let claim_one =
    match Cabol_cardalog.Fc05_claim_cps.compile plan.claim_plan with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_cardalog.Fc05_claim_cps.format_error error)
  in
  let claim_two =
    match Cabol_cardalog.Fc05_claim_cps.compile plan.claim_plan with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_cardalog.Fc05_claim_cps.format_error error)
  in
  assert_equal (Cabol_cardalog.Fc05_claim_cps.artifacts claim_one).uplc_text
    (Cabol_cardalog.Fc05_claim_cps.artifacts claim_two).uplc_text;
  assert_equal (Cabol_cardalog.Fc05_claim_cps.artifacts claim_one).source_map
    (Cabol_cardalog.Fc05_claim_cps.artifacts claim_two).source_map;
  let cancel_one =
    match Cabol_cardalog.Fc05_cancel_cps.compile plan.cancel_plan with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_cardalog.Fc05_cancel_cps.format_error error)
  in
  let cancel_two =
    match Cabol_cardalog.Fc05_cancel_cps.compile plan.cancel_plan with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_cardalog.Fc05_cancel_cps.format_error error)
  in
  assert_equal (Cabol_cardalog.Fc05_cancel_cps.artifacts cancel_one).uplc_text
    (Cabol_cardalog.Fc05_cancel_cps.artifacts cancel_two).uplc_text;
  let claim_locs =
    match Cabol_cardalog.Fc05_claim_cps.source_map_locs claim_one with
    | Some locs -> locs
    | None -> assert_failure "missing standalone Claim source-map locations"
  in
  let cancel_locs =
    match Cabol_cardalog.Fc05_cancel_cps.source_map_locs cancel_one with
    | Some locs -> locs
    | None -> assert_failure "missing standalone Cancel source-map locations"
  in
  assert_equal expected_claim_use_site_names claim_locs.use_site_names;
  assert_s01_validity_roles "cardalog-c5-fc05-claim-live" claim_locs;
  assert_equal expected_cancel_use_site_names cancel_locs.use_site_names;
  let standalone_validity_names =
    expected_use_names "cardalog-c5-fc05-claim-live"
      [ ("c5_claim_validity", "validity_range_tag_k", 0);
        ("c5_claim_validity", "validity_range_tag", 0);
        ("c5_claim_validity", "validity_range_tag_equals_k", 0);
        ("c5_claim_validity", "validity_range_tag_equals", 0) ]
  in
  List.iter
    (fun name ->
      let expected = Some (expected_loc plan.claim_plan.spans.validity) in
      assert_equal expected (List.assoc_opt name claim_locs.use_locs);
      assert_equal expected (List.assoc_opt name claim_locs.loc_map))
    standalone_validity_names;
  let compiled = get_compiled () in
  let metadata = C.metadata compiled in
  assert_equal "CardaLog-C6b-FC05-dispatch-live" metadata.program_name;
  assert_equal [ "ctx" ] metadata.program_params;
  assert_equal
    [ (plan.filename, Some plan.source);
      (plan.claim_plan.filename, Some plan.claim_plan.source);
      (plan.cancel_plan.filename, Some plan.cancel_plan.source) ] metadata.source_files;
  assert_equal (Some Cabol_kernel.Script_context.Spending) metadata.purpose;
  assert_bool "No_fields" metadata.no_fields;
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual) metadata.residual_mode;
  let artifacts = C.artifacts compiled in
  assert_bool "map is nonempty" (artifacts.source_map <> "");
  assert_bool "map has mappings" (not (contains artifacts.source_map "\"mappings\": \"\""));
  let locs = match C.source_map_locs compiled with
    | Some locs -> locs
    | None -> assert_failure "missing source map locations"
  in
  assert_equal "fc05_dispatch_live.uplc" locs.output_file;
  List.iter
    (fun (name, span) -> assert_equal (Some (expected_loc span)) (List.assoc_opt name locs.loc_map))
    [ ("c6b_redeemer_projection", plan.spans.projection);
      ("c6b_claim_branch", plan.spans.claim_branch);
      ("c6b_cancel_branch", plan.spans.cancel_branch);
      ("c6b_dispatch", plan.spans.dispatch);
      ("c5_claim_signer", plan.claim_plan.spans.signer);
      ("c5_claim_paid_loop", plan.claim_plan.spans.paid_loop);
      ("c5_claim_output_projection", plan.claim_plan.spans.projection);
      ("c5_claim_beneficiary_filter", plan.claim_plan.spans.filter);
      ("c5_claim_paid_sum", plan.claim_plan.spans.sum);
      ("c5_claim_paid_threshold", plan.claim_plan.spans.payout_threshold);
      ("c5_claim_paid_overflow", plan.claim_plan.spans.overflow);
      ("c5_claim_validity", plan.claim_plan.spans.validity);
      ("c5_claim_finish", plan.claim_plan.spans.finish);
      ("c4j_cancel_signer", plan.cancel_plan.spans.signer_goal);
      ("c4j_finish", plan.cancel_plan.spans.head) ];
  assert_bool "generated use sites" (locs.use_site_names <> []);
  assert_bool "generated use locations" (locs.use_locs <> []);
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  assert_equal expected_dispatch_use_site_names locs.use_site_names;
  assert_s01_validity_roles "cardalog-c6b-fc05-dispatch-live" locs;
  let combined_validity_names =
    expected_use_names "cardalog-c6b-fc05-dispatch-live"
      [ ("c5_claim_validity", "validity_range_tag_k", 0);
        ("c5_claim_validity", "validity_range_tag", 0);
        ("c5_claim_validity", "validity_range_tag_equals_k", 0);
        ("c5_claim_validity", "validity_range_tag_equals", 0) ]
  in
  List.iter
    (fun name ->
      let expected = Some (expected_loc plan.claim_plan.spans.validity) in
      assert_equal expected (List.assoc_opt name locs.use_locs);
      assert_equal expected (List.assoc_opt name locs.loc_map))
    combined_validity_names;
  assert_equal
    [ "c6b_redeemer_projection"; "c6b_claim_branch"; "c6b_cancel_branch";
      "c6b_dispatch"; "c5_claim_signer"; "c5_claim_paid_loop";
      "c5_claim_output_projection"; "c5_claim_beneficiary_filter";
      "c5_claim_paid_sum"; "c5_claim_paid_threshold";
      "c5_claim_paid_overflow"; "c5_claim_validity"; "c5_claim_finish";
      "c4j_cancel_signer"; "c4j_finish" ]
    (stable_names locs);
  let lower = String.lowercase_ascii artifacts.uplc_text in
  List.iter (fun needle -> assert_bool ("missing " ^ needle) (contains lower needle))
    [ "unconstrdata"; "headlist"; "taillist"; "unidata"; "equalsinteger";
      "ifthenelse"; "equalsbytestring"; "lessthanequalsinteger" ];
  (* Shared ScriptContext shape guards add equality checks; retain the two
     dispatch-tag comparisons as a lower-bound invariant. *)
  assert_bool "dispatch has both tag comparisons"
    (count lower "(builtin equalsinteger)" >= 2);
  assert_bool "no CPS TSelect" (not (contains (C.program_text compiled) "TSelect"));
  assert_bool "no UPLC tselect" (not (contains lower "tselect"))

let context ~redeemer_int ~signatories ~outputs ~lower =
  F.to_script_context_data ~signatories ~output_addrs:outputs ~validity_lower:lower
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int; deadline_posix_ms = lower;
         lovelace_have = 0; lovelace_need = 0; datum_beneficiary = "ben" })

let replace_nth index replacement values =
  let rec loop current = function
    | [] -> []
    | _ :: rest when current = index -> replacement :: rest
    | value :: rest -> value :: loop (current + 1) rest
  in
  loop 0 values

let malformed_redeemer data =
  match data with
  | U.Constr (tag, [ txinfo; _redeemer; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string "not-an-integer"); script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let malformed_txinfo_field field value data =
  match data with
  | U.Constr (ctx_tag, [ U.Constr (tx_tag, fields); redeemer; script_info ]) ->
      U.Constr (ctx_tag,
        [ U.Constr (tx_tag, replace_nth field value fields); redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext with TxInfo"

let wrong_validity_tag data =
  match data with
  | U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; script_info ]) ->
      (match List.nth_opt fields 7 with
       | Some (U.Constr (range_tag, range_fields)) when Z.equal range_tag Z.zero ->
           U.Constr
             (context_tag,
              [ U.Constr
                  (txinfo_tag,
                   List.mapi
                     (fun index field ->
                       if index = 7 then U.Constr (Z.one, range_fields) else field)
                     fields);
                redeemer; script_info ])
       | Some (U.Constr _) -> assert_failure "validity range has unexpected teaching tag"
       | Some _ -> assert_failure "validity field is not a Constr"
       | None -> assert_failure "fixture is missing the validity field")
  | _ -> assert_failure "fixture is not a ScriptContext with TxInfo"

let malformed_context_tag data =
  match data with
  | U.Constr (_tag, fields) -> U.Constr (Z.one, fields)
  | _ -> assert_failure "fixture is not a ScriptContext"

let malformed_txinfo_tag data =
  match data with
  | U.Constr (ctx_tag, [ U.Constr (_tag, fields); redeemer; script_info ]) ->
      U.Constr (ctx_tag, [ U.Constr (Z.one, fields); redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext with TxInfo"

let malformed_outer_fields extra data =
  match data with
  | U.Constr (ctx_tag, [ txinfo; redeemer; script_info ]) when extra > 0 ->
      U.Constr (ctx_tag, [ txinfo; redeemer; script_info; U.I Z.zero ])
  | U.Constr (ctx_tag, [ txinfo; redeemer; _script_info ]) when extra < 0 ->
      U.Constr (ctx_tag, [ txinfo; redeemer ])
  | _ -> assert_failure "fixture is not a ScriptContext with three fields"

let malformed_txinfo_fields extra data =
  match data with
  | U.Constr (ctx_tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
    when extra > 0 ->
      U.Constr (ctx_tag,
        [ U.Constr (tx_tag, fields @ [ U.I Z.zero ]); redeemer; script_info ])
  | U.Constr (ctx_tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
    when extra < 0 ->
      U.Constr (ctx_tag,
        [ U.Constr (tx_tag, List.rev (List.tl (List.rev fields)));
          redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext with TxInfo"

let assert_result compiled label data expected =
  assert_equal ~msg:label expected (E.is_unit_success (C.evaluate compiled data))

let test_runtime_matrix _ =
  let compiled = get_compiled () in
  let claim_ok = context ~redeemer_int:0 ~signatories:[ "ben" ]
      ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100 in
  let cancel_ok = context ~redeemer_int:1 ~signatories:[ "cust" ]
      ~outputs:[ "other", 9 ] ~lower:0 in
  assert_result compiled "claim accepts C5 case" claim_ok true;
  assert_result compiled "cancel accepts C4j case" cancel_ok true;
  assert_result compiled "unknown integer rejects"
    (context ~redeemer_int:7 ~signatories:[ "ben" ] ~outputs:[] ~lower:100) false;
  assert_result compiled "malformed redeemer rejects" (malformed_redeemer claim_ok) false;
  assert_result compiled "wrong ScriptContext tag rejects"
    (malformed_context_tag claim_ok) false;
  assert_result compiled "wrong TxInfo tag rejects"
    (malformed_txinfo_tag claim_ok) false;
  assert_result compiled "extra outer ScriptContext field rejects"
    (malformed_outer_fields 1 claim_ok) false;
  assert_result compiled "missing outer ScriptContext field rejects"
    (malformed_outer_fields (-1) claim_ok) false;
  assert_result compiled "extra TxInfo field rejects"
    (malformed_txinfo_fields 1 claim_ok) false;
  assert_result compiled "missing TxInfo field rejects"
    (malformed_txinfo_fields (-1) claim_ok) false;
  assert_result compiled "claim missing signer rejects"
    (context ~redeemer_int:0 ~signatories:[] ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100) false;
  assert_result compiled "claim low payout rejects"
    (context ~redeemer_int:0 ~signatories:[ "ben" ] ~outputs:[ "ben", 2 ] ~lower:100) false;
  assert_result compiled "claim early validity rejects"
    (context ~redeemer_int:0 ~signatories:[ "ben" ] ~outputs:[ "ben", 2; "ben", 3 ] ~lower:99) false;
  assert_result compiled "claim wrong validity-range tag rejects"
    (wrong_validity_tag claim_ok) false;
  assert_result compiled "claim malformed signer tail after a match accepts"
    (malformed_txinfo_field 8 (U.DataList [ U.B (Bytes.of_string "ben"); U.I Z.zero ]) claim_ok) true;
  assert_result compiled "claim malformed output rejects"
    (malformed_txinfo_field 2 (U.DataList [ U.I Z.zero ]) claim_ok) false;
  assert_result compiled "claim malformed validity rejects"
    (malformed_txinfo_field 7 (U.I Z.zero) claim_ok) false;
  assert_result compiled "claim eighth signer accepts"
    (context ~redeemer_int:0
       ~signatories:[ "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "ben" ]
       ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100) true;
  assert_result compiled "claim ninth signer rejects"
    (context ~redeemer_int:0
       ~signatories:[ "ben"; "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "s8" ]
       ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100) false;
  assert_result compiled "cancel missing custodian rejects"
    (context ~redeemer_int:1 ~signatories:[] ~outputs:[] ~lower:0) false;
  assert_result compiled "cancel eighth signer accepts"
    (context ~redeemer_int:1
       ~signatories:[ "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "cust" ]
       ~outputs:[] ~lower:0) true;
  assert_result compiled "cancel ninth signer rejects"
    (context ~redeemer_int:1
       ~signatories:[ "cust"; "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "s8" ]
       ~outputs:[] ~lower:0) false;
  (* S1: byte-identical outputs dedup (Set semantics) — distinct values. *)
  let eight_outputs = List.init 8 (fun i -> "ben", i + 1) in
  let nine_outputs = List.init 9 (fun i -> "ben", i + 1) in
  assert_result compiled "claim eight outputs accept"
    (context ~redeemer_int:0 ~signatories:[ "ben" ] ~outputs:eight_outputs ~lower:100)
    true;
  assert_result compiled "claim ninth output rejects"
    (context ~redeemer_int:0 ~signatories:[ "ben" ] ~outputs:nine_outputs ~lower:100)
    false;
  assert_result compiled "cancel is lazy over over-bound claim outputs"
    (context ~redeemer_int:1 ~signatories:[ "cust" ] ~outputs:nine_outputs ~lower:0) true;
  assert_result compiled "cancel is lazy over malformed claim outputs"
    (malformed_txinfo_field 2 (U.I Z.zero) cancel_ok) true;
  assert_result compiled "cancel is lazy over malformed validity"
    (malformed_txinfo_field 7 (U.I Z.zero) cancel_ok) true;
  assert_result compiled "cancel is lazy over wrong validity-range tag"
    (wrong_validity_tag cancel_ok) true;
  assert_result compiled "claim is lazy over missing custodian"
    (context ~redeemer_int:0 ~signatories:[ "ben" ] ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100) true

let data_text data =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  |> fun text ->
  List.fold_left
    (fun text (lower, upper) -> Str.global_replace (Str.regexp_string lower) upper text)
    text
    [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
      ("(i", "(I"); ("(b", "(B") ]

let test_determinism_sizes_cost_and_explain _ =
  let compiled = get_compiled () in
  let repeated = get_compiled () in
  let first = C.artifacts compiled and second = C.artifacts repeated in
  assert_equal first.uplc_text second.uplc_text;
  assert_equal first.compact_uplc second.compact_uplc;
  assert_equal first.source_map second.source_map;
  assert_equal first.build_fingerprint second.build_fingerprint;
  assert_equal (C.program_text compiled) (C.program_text repeated);
  let sizes = C.metrics compiled in
  Printf.printf "C6b size tuple: pretty=%d compact=%d flat=" sizes.pretty_bytes sizes.compact_bytes;
  let serialized = C.serialization compiled in
  (match serialized.flat_bytes, serialized.double_cbor_bytes with
   | Some flat, Some cbor ->
       Printf.printf "%d double-cbor=%d map=%d\n%!" flat cbor sizes.source_map_bytes;
       assert_bool "flat positive" (flat > 0);
       assert_bool "double-cbor positive" (cbor > 0);
       assert_bool "double-cbor wraps flat" (cbor >= flat)
   | None, None ->
       Printf.printf "unavailable double-cbor=unavailable map=%d\n%!" sizes.source_map_bytes;
       assert_bool "honest unavailable only without pluc" (not (Cabol_cardalog.Relcore.pluc_on_path ()))
   | _ -> assert_failure "serialization availability is inconsistent");
  assert_bool "pretty ceiling" (sizes.pretty_bytes < 250000);
  assert_bool "compact ceiling" (sizes.compact_bytes < 140000);
  assert_bool "map ceiling" (sizes.source_map_bytes < 100000);
  let explanation = P.explain (C.plan compiled) in
  List.iter (fun needle -> assert_bool ("explain missing " ^ needle) (contains explanation needle))
    [ "finite typed CardaLog"; "live=ScriptContext field 1"; "no general ledger";
      "no general ScriptContext"; "no unbounded-resolution"; "no Prolog";
      "no general-ADT"; "fixtures are reference evidence" ];
  if Cabol_cardalog.Relcore.pluc_on_path () then begin
    let claim_cost = C.pluc_cost ~apply:(data_text (context ~redeemer_int:0
      ~signatories:[ "ben" ] ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100)) compiled in
    let cancel_cost = C.pluc_cost ~apply:(data_text (context ~redeemer_int:1
      ~signatories:[ "cust" ] ~outputs:[] ~lower:0)) compiled in
    let assert_cost label = function
      | Ok { Cabol_cardalog.Relcore.cpu = Some cpu; mem = Some mem } ->
          Printf.printf "C6b %s PluC cost: cpu=%d mem=%d\n%!" label cpu mem;
          assert_bool (label ^ " cpu positive") (cpu > 0);
          assert_bool (label ^ " memory positive") (mem > 0)
      | Ok _ -> assert_failure (label ^ " PluC cost missing axis")
      | Error error -> assert_failure (label ^ " PluC cost failed: " ^ error)
    in
    assert_cost "Claim" claim_cost;
    assert_cost "Cancel" cancel_cost
  end else Printf.printf "C6b PluC costs: skipped (pluc absent)\n%!"

let suite =
  "fc05_dispatch_live" >::: [
    "source checker planner tags" >:: test_source_checker_planner_and_tags;
    "reference association" >:: test_reference_association;
    "candidate forgery matrix" >:: test_candidate_forgery_matrix;
    "retained branches artifact" >:: test_retained_branches_and_artifact;
    "runtime matrix" >:: test_runtime_matrix;
    "determinism sizes cost explain" >:: test_determinism_sizes_cost_and_explain ]

let () = run_test_tt_main suite
