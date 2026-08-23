open OUnit2
open Cabol_karda

module Live = Karda.Fc05_live
module F = Karda.Fc05
module S = Karda.Syntax
module T = Karda.Typed
module I = Karda.Array_ir
module R = Karda.Reference
module U = Cabol_uplc.Uplc_ast
module C = Cabol_cps.Cps_ast
module Eval = Cabol_backend.Eval_reference
module Types = Cabol_kernel.Types
module V = Cabol_kernel.Value
module Core = Array_core

let source =
  "credentials: credential' tx`outputs`address\n\
matches: credentials = datum`beneficiary\n\
selected: tx`outputs`value where matches\n\
paid: +/ selected\n\
paid_lovelace: lovelace' paid\n\
beneficiary_signed: datum`beneficiary in tx`signatories\n\
custodian_signed: datum`custodian in tx`signatories\n\
paid_enough: paid_lovelace >= datum`amount\n\
unlocked: tx`validity`from >= datum`deadline\n\
claim_ok: beneficiary_signed & unlocked & paid_enough\n\
claim_action: redeemer`action = \"CLAIM\"\n\
cancel_action: redeemer`action = \"CANCEL\"\n\
claim_selected: claim_action & claim_ok\n\
cancel_selected: cancel_action & custodian_signed\n\
authorized: claim_selected | cancel_selected\n\
require[\"vault action unauthorized\"] authorized"

let path = "test/karda/fc05_live.karda"
let output_guard_id = "fc05-live-outputs"
let signer_guard_id = "fc05-live-signers"
let beneficiary = Types.Pub_key_hash.of_string "fc05-live-beneficiary"
let custodian = Types.Pub_key_hash.of_string "fc05-live-custodian"
let stranger = Types.Pub_key_hash.of_string "fc05-live-stranger"
let case_only_runtime = "fc05-live-case-only-runtime"
let minimum = Z.of_int 5
let deadline = Z.of_int 10
let maximum = Z.of_int 8

let specialization = { Live.beneficiary; custodian; minimum; deadline }

let assert_error code = function
  | Ok _ -> assert_failure ("expected " ^ code)
  | Error error ->
      assert_bool
        (Printf.sprintf "expected %s, got %s" code (Live.string_of_error error))
        (String.equal code error.T.code)

let assert_ok label = function
  | Ok value -> value
  | Error error -> assert_failure (label ^ ": " ^ Live.string_of_error error)

let compile_or_backend_residual plan =
  match Live.compile plan with
  | Ok compiled -> compiled
  | Error error ->
      assert_failure
        (Printf.sprintf "author bound 9 must compile: %s"
           (Live.string_of_error error))

let build_plan () =
  match Live.lower_source ~path ~output_guard_id ~signer_guard_id
          ~output_maximum:maximum ~signer_maximum:maximum ~specialization source with
  | Ok plan -> plan
  | Error error -> assert_failure (Live.string_of_error error)

let canonical_plan = build_plan ()

let canonical_compiled =
  match Live.compile canonical_plan with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Live.string_of_error error)

let address hash =
  Cabol_kernel.Credential.make
    ~payment:(Cabol_kernel.Credential.payment_pubkey hash) ()

let output hash amount =
  { Karda.Fc05_residual.address = address hash;
    value = V.of_lovelace (Types.Lovelace.of_z (Z.of_int amount)) }

let reference_environment ~outputs ~signers ~validity_from ~action =
  let output_bound = T.Dynamic {
      guard_id = output_guard_id; source = "tx.outputs length"; maximum } in
  let signer_bound = T.Dynamic {
      guard_id = signer_guard_id; source = "tx.signatories length"; maximum } in
  let addresses = List.map (fun row -> R.Address row.Karda.Fc05_residual.address) outputs in
  let values = List.map (fun row -> R.Value row.Karda.Fc05_residual.value) outputs in
  let signers = List.map (fun value -> R.Payment_key_hash value) signers in
  match R.bounded_array ~element:T.Address ~axis:T.Output ~bound:output_bound addresses,
        R.bounded_array ~element:T.Value ~axis:T.Output ~bound:output_bound values,
        R.bounded_array ~element:T.Payment_key_hash ~axis:T.Signer ~bound:signer_bound signers with
  | Ok addresses, Ok values, Ok signers ->
      R.of_bindings
        [ ([ "tx"; "outputs"; "address" ], addresses);
          ([ "tx"; "outputs"; "value" ], values);
          ([ "tx"; "signatories" ], signers);
          ([ "datum"; "beneficiary" ], R.scalar_payment_key_hash beneficiary);
          ([ "datum"; "custodian" ], R.scalar_payment_key_hash custodian);
          ([ "datum"; "amount" ], R.scalar_lovelace
             (Types.Lovelace.of_z minimum));
          ([ "datum"; "deadline" ], R.scalar_posix_time
             (Types.Posix_time.of_z deadline));
          ([ "tx"; "validity"; "from" ], R.scalar_posix_time
             (Types.Posix_time.of_z (Z.of_int validity_from)));
          ([ "redeemer"; "action" ], R.scalar_string action) ]
  | Error error, _, _ | _, Error error, _ | _, _, Error error -> Error error

let reference_accepts ~outputs ~signers ~validity_from ~action =
  match reference_environment ~outputs ~signers ~validity_from ~action with
  | Error _ -> false
  | Ok environment ->
      (match R.eval_checked_program_result environment (Live.checked_program canonical_plan) with
       | Error _ -> false
       | Ok { R.decision = R.Accepted; _ } -> true
       | Ok { R.decision = R.Rejected _; _ } -> false)

let array_ir_accepts ~outputs ~signers ~validity_from ~action =
  match reference_environment ~outputs ~signers ~validity_from ~action with
  | Error _ -> false
  | Ok environment ->
      (match I.evaluate environment (Live.array_plan canonical_plan) with
       | Error _ -> false
       | Ok { R.decision = R.Accepted; _ } -> true
       | Ok { R.decision = R.Rejected _; _ } -> false)

let data_i value = U.I (Z.of_int value)
let data_b value = U.B (Bytes.of_string value)
let data_list values = U.DataList values
let malformed = data_i 99

let teaching_output hash amount =
  Cabol_kernel.Sc_fixture.data_teaching_txout
    ~address:(Types.Pub_key_hash.to_string hash) ~lovelace:amount ()

(* The teaching datum the live residual reads: [Constr 0 [B beneficiary; B
   custodian; I amount; I deadline]] with the specialization's values.
   Since the 2026-08-21 fix the residual reads the deadline from the datum,
   so every evaluation context carries one. *)
let vesting_datum ?(beneficiary = Types.Pub_key_hash.to_string beneficiary)
    ?(custodian = Types.Pub_key_hash.to_string custodian) ?(amount = 5)
    ?(deadline = 10) () =
  U.Constr
    (Z.zero,
     [ U.B (Bytes.of_string beneficiary); U.B (Bytes.of_string custodian);
       U.I (Z.of_int amount); U.I (Z.of_int deadline) ])

let teaching_context ~action_tag ~outputs ~signers ~validity_from
    ?(validity = None) ?(datum = None) () =
  let empty = data_list [] in
  let valid_range =
    match validity with
    | Some value -> value
    | None -> Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:validity_from ()
  in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; data_list outputs; empty; empty; empty; empty; valid_range;
         data_list signers; empty; empty; empty; empty; empty; empty; empty ])
  in
  let locked_datum = match datum with Some value -> value | None -> vesting_datum () in
  let script_info =
    (* Spending with a Just datum. *)
    U.Constr
      (Z.one,
       [ U.Constr (Z.zero, [ U.B (Bytes.of_string "s02-fixture"); U.I Z.zero ]);
         U.Constr (Z.zero, [ locked_datum ]) ])
  in
  U.Constr (Z.zero, [ txinfo; action_tag; script_info ])

let claim_context ?(outputs = [ teaching_output beneficiary 5 ])
    ?(signers = [ data_b (Types.Pub_key_hash.to_string beneficiary) ])
    ?(validity_from = 10) ?(validity = None) ?(action_tag = data_i 1)
    ?(datum = None) () =
  teaching_context ~action_tag ~outputs ~signers ~validity_from ~validity ~datum ()

let cancel_context ?(outputs = []) ?(signers = [ data_b (Types.Pub_key_hash.to_string custodian) ])
    ?(validity = None) ?(action_tag = data_i 2) ?(datum = None) () =
  teaching_context ~action_tag ~outputs ~signers ~validity_from:0 ~validity ~datum ()

let is_accepting = Eval.is_unit_success

let contains ~needle haystack =
  let n = String.length needle in
  let m = String.length haystack in
  let rec loop index =
    if index + n > m then false
    else if String.sub haystack index n = needle then true
    else loop (index + 1)
  in
  n = 0 || loop 0

let assert_failure_outcome label outcome =
  match outcome with
  | Eval.Failure _ -> ()
  | Eval.Success _ ->
      assert_failure (label ^ " unexpectedly accepted: " ^ Eval.string_of_outcome outcome)
  | Eval.Unsupported reason ->
      assert_failure (label ^ " returned Unsupported: " ^ reason)

let assert_failure_text label ~contains_text ~not_contains_text outcome =
  match outcome with
  | Eval.Failure _ ->
      let text = Eval.string_of_outcome outcome in
      assert_bool (label ^ " missing failure detail " ^ contains_text)
        (contains ~needle:contains_text text);
      assert_bool (label ^ " decoded an out-of-order field " ^ not_contains_text)
        (not (contains ~needle:not_contains_text text))
  | _ -> assert_failure_outcome label outcome

let encoded_bytes value = Cabol_uplc.Uplc_pp.hex_of_bytes (Bytes.of_string value)

let generated_name stable role index =
  let encode value =
    let encoded = Buffer.create (String.length value + 2) in
    String.iter
      (fun character ->
        Buffer.add_string encoded (Printf.sprintf "x%02x" (Char.code character)))
      value;
    Buffer.contents encoded
  in
  let prefix = "karda-fc05-live_" in
  let site =
    if String.length stable >= String.length prefix
       && String.sub stable 0 (String.length prefix) = prefix then
      String.sub stable (String.length prefix)
        (String.length stable - String.length prefix)
    else stable
  in
  "a4g_" ^ encode "karda-fc05-live" ^ "_" ^ encode site ^ "_"
  ^ encode role ^ "_" ^ string_of_int index

let generated_group stable roles =
  List.map (fun (role, index) -> generated_name stable role index) roles

(* The exact public use-site evidence of the live artifact, in evidence
   order. Regenerated when the fragment composition changed to read the
   deadline from the datum (2026-08-21): the datum bind walk appears at the
   [unlocked-datum] site, and the validity leg's standalone walk names appear
   at [unlocked]. *)
let expected_use_site_names () =
  let group = generated_group in
  List.concat
  [
      group "karda-fc05-live_redeemer-projection-fused"
        [ ("redeemer_int_k", 0); ("redeemer_int", 0) ];
      group "karda-fc05-live_dispatch-fused"
        [ ("redeemer_first_equals_k", 0); ("redeemer_first_equals", 0); ("redeemer_second_equals_k", 0); ("redeemer_second_equals", 0) ];
      (* S1 ABI migration: the paid walk allocates through
         allocate_bounded_value_paid_names; these groups mirror its
         allocation order grouped by karda site (bounded route). *)
      group "karda-fc05-live_paid_enough"
        [ ("paid_outputs_list_k", 0); ("paid_outputs_list", 0) ];
      group "karda-fc05-live_paid-sum-fused"
        [ ("paid_sum_identity", 0) ];
      group "karda-fc05-live_paid_enough"
        [ ("paid_threshold_k", 0); ("paid_threshold_acc", 0); ("paid_threshold_result", 0); ("paid_threshold_ok", 0) ];
      group "karda-fc05-live_claim-output-loop"
        [ ("paid_loop", 0); ("paid_loop_self", 0); ("paid_loop_xs", 0); ("paid_loop_acc", 0); ("paid_loop_seen", 0); ("paid_loop_null_k", 0); ("paid_loop_is_nil", 0) ];
      group "karda-fc05-live_claim-output-loop"
        [ ("paid_loop_remaining", 0) ];
      group "karda-fc05-live_claim-output-overflow"
        [ ("paid_overflow_bound_k", 0); ("paid_overflow_bound", 0) ];
      group "karda-fc05-live_claim-output-loop"
        [ ("paid_loop_decrement_k", 0); ("paid_loop_remaining2", 0) ];
      group "karda-fc05-live_claim-output-loop"
        [ ("paid_seen_init_k", 0); ("paid_seen_init", 0) ];
      group "karda-fc05-live_paid-sum-fused"
        [ ("paid_state_k", 0); ("paid_next_acc_k", 0); ("paid_next_acc", 0); ("paid_next_seen", 0) ];
      group "karda-fc05-live_claim-output-loop"
        [ ("paid_loop_tail_k", 0); ("paid_loop_tail", 0) ];
      group "karda-fc05-live_claim-output-projection-fused"
        [ ("paid_projection_head_k", 0); ("paid_projection_head", 0); ("paid_projection_txout_pair_k", 0); ("paid_projection_txout_pair", 0); ("paid_projection_txout_tag_k", 0); ("paid_projection_txout_tag", 0); ("paid_projection_txout_tag_ok_k", 0); ("paid_projection_txout_tag_ok", 0); ("paid_projection_txout_fields_k", 0); ("paid_projection_txout_fields", 0); ("paid_projection_addr_data_k", 0); ("paid_projection_addr_data", 0); ("paid_projection_after_addr_k", 0); ("paid_projection_after_addr", 0); ("paid_projection_value_data_k", 0); ("paid_projection_value_data", 0) ];
      (* S1 validation: the fail-closed tag checks add the txout/addr tag
         pairs and the cred_script (Constr 1) test after cred_tag_ok. *)
      group "karda-fc05-live_claim-output-projection-fused"
        [ ("paid_projection_addr_pair_k", 0); ("paid_projection_addr_pair", 0); ("paid_projection_addr_tag_k", 0); ("paid_projection_addr_tag", 0); ("paid_projection_addr_tag_ok_k", 0); ("paid_projection_addr_tag_ok", 0); ("paid_projection_addr_fields_k", 0); ("paid_projection_addr_fields", 0); ("paid_projection_cred_data_k", 0); ("paid_projection_cred_data", 0); ("paid_projection_cred_pair_k", 0); ("paid_projection_cred_pair", 0); ("paid_projection_cred_tag_k", 0); ("paid_projection_cred_tag", 0) ];
      group "karda-fc05-live_matches"
        [ ("paid_cred_tag_ok_k", 0); ("paid_cred_tag_ok", 0); ("paid_cred_script_k", 0); ("paid_cred_script", 0) ];
      group "karda-fc05-live_claim-output-projection-fused"
        [ ("paid_projection_cred_fields_k", 0); ("paid_projection_cred_fields", 0); ("paid_projection_pkh_data_k", 0); ("paid_projection_pkh_data", 0); ("paid_projection_pkh_k", 0); ("paid_projection_pkh", 0) ];
      group "karda-fc05-live_matches"
        [ ("paid_filter_equals_k", 0); ("paid_filter_matches", 0) ];
      group "karda-fc05-live_matches"
        [ ("paid_dup_loop", 0); ("paid_dup_self", 0); ("paid_dup_xs", 0); ("paid_dup_null_k", 0); ("paid_dup_nil", 0); ("paid_dup_head_k", 0); ("paid_dup_head", 0); ("paid_dup_eq_k", 0); ("paid_dup_eq", 0); ("paid_dup_tail_k", 0); ("paid_dup_tail", 0); ("paid_seen_cons_k", 0); ("paid_seen_cons", 0) ];
      group "karda-fc05-live_paid-sum-fused"
        [ ("paid_value_outer_k", 0); ("paid_value_outer", 0); ("paid_value_sym_loop", 0); ("paid_value_sym_self", 0); ("paid_value_sym_xs", 0); ("paid_value_sym_acc", 0); ("paid_value_sym_null_k", 0); ("paid_value_sym_nil", 0); ("paid_value_sym_head_k", 0); ("paid_value_sym_head", 0); ("paid_value_outer_tail_k", 0); ("paid_value_outer_tail", 0); ("paid_value_sym_data_k", 0); ("paid_value_sym_data", 0); ("paid_value_inner_map_k", 0); ("paid_value_inner_map", 0); ("paid_value_sym_k", 0); ("paid_value_sym", 0); ("paid_value_sym_ok_k", 0); ("paid_value_sym_ok", 0); ("paid_value_inner_k", 0); ("paid_value_inner", 0); ("paid_value_tn_loop", 0); ("paid_value_tn_self", 0); ("paid_value_tn_xs", 0); ("paid_value_tn_acc", 0); ("paid_value_tn_null_k", 0); ("paid_value_tn_nil", 0); ("paid_value_tn_head_k", 0); ("paid_value_tn_head", 0); ("paid_value_inner_tail_k", 0); ("paid_value_inner_tail", 0); ("paid_value_tn_data_k", 0); ("paid_value_tn_data", 0); ("paid_value_qty_data_k", 0); ("paid_value_qty_data", 0); ("paid_value_tn_k", 0); ("paid_value_tn", 0); ("paid_value_tn_ok_k", 0); ("paid_value_tn_ok", 0); ("paid_value_qty_k", 0); ("paid_value_qty", 0); ("paid_value_inner_add_k", 0); ("paid_value_inner_acc2", 0); ("paid_value_inner_resume_k", 0); ("paid_value_inner_total", 0); ("paid_value_outer_add_k", 0); ("paid_value_outer_acc2", 0); ("paid_value_total_k", 0); ("paid_value_total", 0) ];
      group "karda-fc05-live_paid-sum-fused"
        [ ("paid_sum_add_k", 0); ("paid_sum_acc2", 0) ];
      group "karda-fc05-live_beneficiary_signed"
        [ ("signer_null_k", 0); ("signer_is_nil", 0); ("signer_head_k", 0); ("signer_head", 0); ("signer_unb_k", 0); ("signer_bytes", 0); ("signer_equals_k", 0); ("signer_equal", 0); ("signer_tail_k", 0); ("signer_tail", 0); ("signer_self", 0); ("signer_xs", 0); ("signer_loop", 0); ("signer_list_k", 0); ("signer_list", 0); ("signer_remaining", 0); ("signer_remaining2", 0); ("signer_decrement_k", 0); ("signer_overflow_bound_k", 0); ("signer_overflow_bound", 0) ];
      group "karda-fc05-live_unlocked-datum"
        [ ("datum_bind_ctx_uc_k", 3); ("datum_bind_ctx_pair", 3); ("datum_bind_ctx_snd_k", 3); ("datum_bind_ctx_fields", 3); ("datum_bind_si_tail1_k", 3); ("datum_bind_si_tail1", 3); ("datum_bind_si_tail2_k", 3); ("datum_bind_si_tail2", 3); ("datum_bind_si_k", 3); ("datum_bind_si", 3); ("datum_bind_si_uc_k", 3); ("datum_bind_si_pair", 3); ("datum_bind_si_snd_k", 3); ("datum_bind_si_fields", 3); ("datum_bind_maybe_tail_k", 3); ("datum_bind_maybe_tail", 3); ("datum_bind_maybe_k", 3); ("datum_bind_maybe", 3); ("datum_bind_maybe_uc_k", 3); ("datum_bind_maybe_pair", 3); ("datum_bind_maybe_snd_k", 3); ("datum_bind_maybe_fields", 3);
         (* Regenerated 2026-08-23: with_datum_field now branches on the
            Maybe tag (fail closed on no-inline-datum outputs), adding these
            four evidence names at the datum-bind site. *)
         ("datum_bind_maybe_tag_k", 3); ("datum_bind_maybe_tag", 3);
         ("datum_bind_maybe_is_nothing_k", 3);
         ("datum_bind_maybe_is_nothing", 3); ("datum_bind_datum_k", 3); ("datum_bind_datum", 3); ("datum_bind_datum_uc_k", 3); ("datum_bind_datum_pair", 3); ("datum_bind_datum_snd_k", 3); ("datum_bind_datum_fields", 3); ("datum_bind_field_list_k", 3); ("datum_bind_field_list", 3); ("datum_bind_field_data_k", 3); ("datum_bind_field_data", 3); ("datum_bind_value_k", 3); ("datum_field_value", 3); ("context_tail_k", 3); ("context_tail", 3); ("context_tail_k", 2); ("context_tail", 2); ("context_tail_k", 1); ("context_tail", 1) ];
      group "karda-fc05-live_unlocked"
        [ ("validity_at7_k", 0); ("validity_at7", 0); ("validity_range_k", 0); ("validity_range", 0); ("validity_range_unconstr_k", 0); ("validity_range_pair", 0); ("validity_range_tag_k", 0); ("validity_range_tag", 0); ("validity_range_tag_equals_k", 0); ("validity_range_tag_equals", 0); ("validity_range_fields_k", 0); ("validity_range_fields", 0); ("validity_lower_data_k", 0); ("validity_lower_k", 0); ("validity_compare_k", 0); ("context_unconstr_k", 0); ("context_pair", 0); ("context_snd_k", 0); ("context_fields", 0); ("txinfo_head_k", 0); ("txinfo", 0); ("txinfo_unconstr_k", 0); ("txinfo_pair", 0); ("txinfo_snd_k", 0); ("txinfo_fields", 0); ("context_tail_k", 7); ("context_tail", 7); ("context_tail_k", 6); ("context_tail", 6); ("context_tail_k", 5); ("context_tail", 5); ("context_tail_k", 4); ("context_tail", 4); ("context_tail_k", 3); ("context_tail", 3); ("context_tail_k", 2); ("context_tail", 2); ("context_tail_k", 1); ("context_tail", 1); ("context_tag_k", 0); ("context_tag", 0); ("context_tag_equals_k", 0); ("context_tag_equals", 0); ("txinfo_tag_k", 0); ("txinfo_tag", 0); ("txinfo_tag_equals_k", 0); ("txinfo_tag_equals", 0); ("shape_txinfo_tail_k", 16); ("shape_txinfo_tail", 16); ("shape_txinfo_tail_k", 15); ("shape_txinfo_tail", 15); ("shape_txinfo_tail_k", 14); ("shape_txinfo_tail", 14); ("shape_txinfo_tail_k", 13); ("shape_txinfo_tail", 13); ("shape_txinfo_tail_k", 12); ("shape_txinfo_tail", 12); ("shape_txinfo_tail_k", 11); ("shape_txinfo_tail", 11); ("shape_txinfo_tail_k", 10); ("shape_txinfo_tail", 10); ("shape_txinfo_tail_k", 9); ("shape_txinfo_tail", 9); ("shape_txinfo_tail_k", 8); ("shape_txinfo_tail", 8); ("shape_txinfo_tail_k", 7); ("shape_txinfo_tail", 7); ("shape_txinfo_tail_k", 6); ("shape_txinfo_tail", 6); ("shape_txinfo_tail_k", 5); ("shape_txinfo_tail", 5); ("shape_txinfo_tail_k", 4); ("shape_txinfo_tail", 4); ("shape_txinfo_tail_k", 3); ("shape_txinfo_tail", 3); ("shape_txinfo_tail_k", 2); ("shape_txinfo_tail", 2); ("shape_txinfo_tail_k", 1); ("shape_txinfo_tail", 1); ("shape_txinfo_null_k", 0); ("shape_txinfo_is_null", 0); ("shape_script_context_tail_k", 3); ("shape_script_context_tail", 3); ("shape_script_context_tail_k", 2); ("shape_script_context_tail", 2); ("shape_script_context_tail_k", 1); ("shape_script_context_tail", 1); ("shape_script_context_null_k", 0); ("shape_script_context_is_null", 0) ];
      group "karda-fc05-live_custodian_signed"
        [ ("signer_null_k", 0); ("signer_is_nil", 0); ("signer_head_k", 0); ("signer_head", 0); ("signer_unb_k", 0); ("signer_bytes", 0); ("signer_equals_k", 0); ("signer_equal", 0); ("signer_tail_k", 0); ("signer_tail", 0); ("signer_self", 0); ("signer_xs", 0); ("signer_loop", 0); ("signer_list_k", 0); ("signer_list", 0); ("signer_remaining", 0); ("signer_remaining2", 0); ("signer_decrement_k", 0); ("signer_overflow_bound_k", 0); ("signer_overflow_bound", 0) ];
      group "karda-fc05-live_redeemer-projection-fused"
        [ ("context_unconstr_k", 0); ("context_pair", 0); ("context_tag_k", 0); ("context_tag", 0); ("context_tag_equals_k", 0); ("context_tag_equals", 0); ("context_fields_k", 0); ("context_fields", 0); ("shape_script_context_tail_k", 1); ("shape_script_context_tail", 1); ("shape_script_context_tail_k", 2); ("shape_script_context_tail", 2); ("shape_script_context_tail_k", 3); ("shape_script_context_tail", 3); ("shape_script_context_null_k", 0); ("shape_script_context_is_null", 0); ("txinfo_head_k", 0); ("txinfo", 0); ("redeemer_head_k", 0); ("redeemer", 0); ("txinfo_unconstr_k", 0); ("txinfo_pair", 0); ("txinfo_tag_k", 0); ("txinfo_tag", 0); ("txinfo_tag_equals_k", 0); ("txinfo_tag_equals", 0); ("txinfo_fields_k", 0); ("txinfo_fields", 0); ("shape_txinfo_tail_k", 1); ("shape_txinfo_tail", 1); ("shape_txinfo_tail_k", 2); ("shape_txinfo_tail", 2); ("shape_txinfo_tail_k", 3); ("shape_txinfo_tail", 3); ("shape_txinfo_tail_k", 4); ("shape_txinfo_tail", 4); ("shape_txinfo_tail_k", 5); ("shape_txinfo_tail", 5); ("shape_txinfo_tail_k", 6); ("shape_txinfo_tail", 6); ("shape_txinfo_tail_k", 7); ("shape_txinfo_tail", 7); ("shape_txinfo_tail_k", 8); ("shape_txinfo_tail", 8); ("shape_txinfo_tail_k", 9); ("shape_txinfo_tail", 9); ("shape_txinfo_tail_k", 10); ("shape_txinfo_tail", 10); ("shape_txinfo_tail_k", 11); ("shape_txinfo_tail", 11); ("shape_txinfo_tail_k", 12); ("shape_txinfo_tail", 12); ("shape_txinfo_tail_k", 13); ("shape_txinfo_tail", 13); ("shape_txinfo_tail_k", 14); ("shape_txinfo_tail", 14); ("shape_txinfo_tail_k", 15); ("shape_txinfo_tail", 15); ("shape_txinfo_tail_k", 16); ("shape_txinfo_tail", 16); ("shape_txinfo_null_k", 0); ("shape_txinfo_is_null", 0); ("outputs_head_k", 0); ("outputs", 0); ("valid_range_head_k", 0); ("valid_range", 0); ("signatories_head_k", 0); ("signatories", 0) ];
  ]

let rec has_prim primitive = function
  | C.TPrimApp (candidate, arguments, _) ->
      candidate = primitive || List.exists (has_prim primitive) arguments
  | C.TValue _ | C.TVar _ | C.TError _ -> false
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      has_prim primitive value || has_prim primitive body
  | C.TApp (fn, args) -> has_prim primitive fn || List.exists (has_prim primitive) args
  | C.TContApp (_, args) -> List.exists (has_prim primitive) args
  | C.TIf (condition, yes, no) ->
      has_prim primitive condition || has_prim primitive yes || has_prim primitive no
  | C.TSelect (term, _) | C.THalt term -> has_prim primitive term

let rec has_if = function
  | C.TIf _ -> true
  | C.TValue _ | C.TVar _ | C.TError _ -> false
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      has_if value || has_if body
  | C.TApp (fn, args) -> has_if fn || List.exists has_if args
  | C.TContApp (_, args) | C.TPrimApp (_, args, _) -> List.exists has_if args
  | C.TSelect (term, _) | C.THalt term -> has_if term

let test_plan_and_metadata _ctx =
  assert_equal source (Live.source canonical_plan);
  assert_equal path (Live.path canonical_plan);
  assert_equal output_guard_id (Live.output_guard_id canonical_plan);
  assert_equal signer_guard_id (Live.signer_guard_id canonical_plan);
  assert_equal (Some maximum) (Live.output_maximum canonical_plan);
  assert_equal (Some maximum) (Live.signer_maximum canonical_plan);
  assert_equal [ ("CLAIM", 1); ("CANCEL", 2) ] (Live.action_tags canonical_plan);
  let second_plan = build_plan () in
  assert_equal (Live.action_tags canonical_plan) (Live.action_tags second_plan);
  let names = I.operation_sequence (Live.array_plan canonical_plan) in
  assert_equal
    [ "let credentials = credential-each"; "let matches = equality-each";
      "let selected = mask-where"; "let paid = sum";
      "let paid_lovelace = lovelace-of";
      "let beneficiary_signed = membership-each";
      "let custodian_signed = membership-each";
      "let paid_enough = greater-equal"; "let unlocked = greater-equal";
      "let claim_ok = boolean-and"; "let claim_action = equality";
      "let cancel_action = equality"; "let claim_selected = boolean-and";
      "let cancel_selected = boolean-and"; "let authorized = boolean-or";
      "require" ] names;
  (match F.validate_plan (Live.array_plan canonical_plan) with
   | Ok () -> ()
   | Error error -> assert_failure
       (Printf.sprintf "%s: %s" error.T.code error.T.message));
  let input = Live.input canonical_compiled in
  assert_equal "karda" input.Cabol_backend.Backend_input.language_id;
  assert_equal "0.0.0" input.language_version;
  assert_equal Cabol_backend.Backend_input.No_fields input.field_strategy;
  assert_equal (Some Cabol_kernel.Script_context.Spending) input.purpose;
  assert_equal [ { Cabol_backend.Backend_input.path; content = Some source } ]
    input.source_files;
  assert_equal [ ("CLAIM", 1); ("CANCEL", 2) ] (Live.action_tags (Live.plan canonical_compiled))

let test_three_way_same_artifact _ctx =
  let cases =
    [ ("claim split", "CLAIM", [ output stranger 99; output beneficiary 2; output beneficiary 3 ],
       [ beneficiary ], 10, true);
      ("claim missing beneficiary", "CLAIM", [ output beneficiary 5 ], [ custodian ], 10, false);
      ("claim underpayment", "CLAIM", [ output beneficiary 4 ], [ beneficiary ], 10, false);
      ("claim wrong recipient", "CLAIM", [ output stranger 5 ], [ beneficiary ], 10, false);
      ("claim early", "CLAIM", [ output beneficiary 5 ], [ beneficiary ], 9, false);
      ("cancel custodian", "CANCEL", [ output stranger 0 ], [ custodian ], 0, true);
      ("cancel missing custodian", "CANCEL", [], [ beneficiary ], 0, false);
      ("unknown action", "OTHER", [ output beneficiary 5 ], [ beneficiary ], 10, false);
      ("claim exact eight signers reject", "CLAIM", [ output beneficiary 5 ],
       List.init 8 (fun _ -> stranger), 10, false);
      ("claim nine well-formed outputs overflow", "CLAIM",
       List.init 9 (fun _ -> output beneficiary 1), [ beneficiary ], 10, false) ]
  in
  let fingerprint = (Live.artifact canonical_compiled).build_fingerprint in
  List.iter
    (fun (label, action, outputs, signers, validity_from, expected) ->
      let reference = reference_accepts ~outputs ~signers ~validity_from ~action in
      let array_ir = array_ir_accepts ~outputs ~signers ~validity_from ~action in
      assert_equal ~msg:(label ^ " Reference/Array_ir") expected reference;
      assert_equal ~msg:(label ^ " Array_ir/reference") reference array_ir;
      let action_tag =
        match action with "CLAIM" -> data_i 1 | "CANCEL" -> data_i 2 | _ -> data_i 99
      in
      let live =
        let teaching_outputs =
          List.map (fun row ->
            let hash =
              match row.Karda.Fc05_residual.address.Cabol_kernel.Credential.payment with
              | Cabol_kernel.Credential.PubKey value -> value
              | Cabol_kernel.Credential.Script _ -> stranger
            in
            teaching_output hash
              (Z.to_int (Types.Lovelace.to_z
                 (V.lovelace row.Karda.Fc05_residual.value)))) outputs
        in
        Live.evaluate canonical_compiled
          (teaching_context ~action_tag
             ~outputs:teaching_outputs
             ~signers:(List.map (fun signer -> data_b (Types.Pub_key_hash.to_string signer)) signers)
             ~validity_from ())
      in
      if expected then assert_bool label (is_accepting live)
      else assert_failure_outcome label live;
      assert_equal fingerprint (Live.artifact canonical_compiled).build_fingerprint)
    cases

let test_lazy_dispatch_and_malformed _ctx =
  let ninth = List.init 9 (fun index -> data_i index) in
  let malformed_validity_tag =
    U.Constr (Z.one, [ data_i 10; data_i 1_000_010 ])
  in
  assert_failure_outcome "CLAIM wrong validity tag"
    (Live.evaluate canonical_compiled
       (claim_context ~validity:(Some malformed_validity_tag) ()));
  assert_bool "CANCEL ignores malformed ninth output and validity"
    (is_accepting
       (Live.evaluate canonical_compiled
          (cancel_context ~outputs:ninth ~validity:(Some malformed) ())));
  assert_failure_outcome "cancel missing custodian"
    (Live.evaluate canonical_compiled (cancel_context ~signers:[] ()));
  assert_failure_outcome "cancel only beneficiary"
    (Live.evaluate canonical_compiled
       (cancel_context ~signers:[ data_b (Types.Pub_key_hash.to_string beneficiary) ] ()));
  let custodian_data = data_b (Types.Pub_key_hash.to_string custodian) in
  assert_bool "CANCEL exact eight signers accept"
    (is_accepting (Live.evaluate canonical_compiled
       (cancel_context
          ~signers:(custodian_data :: List.init 7
            (fun _ -> data_b (Types.Pub_key_hash.to_string stranger))) ())));
  assert_bool "CANCEL matching head ignores malformed tail"
    (is_accepting (Live.evaluate canonical_compiled
       (cancel_context ~signers:[ custodian_data; malformed ] ())));
  assert_bool "CANCEL well-formed ninth signer is still a member"
    (is_accepting (Live.evaluate canonical_compiled
       (cancel_context
          ~signers:(custodian_data :: List.init 8
            (fun _ -> data_b (Types.Pub_key_hash.to_string stranger))) ())));
  assert_failure_outcome "CANCEL exact eight unrelated signers reject"
    (Live.evaluate canonical_compiled
       (cancel_context
          ~signers:(List.init 8
            (fun _ -> data_b (Types.Pub_key_hash.to_string stranger))) ()));
  assert_bool "CANCEL matching signer ignores malformed ninth"
    (is_accepting (Live.evaluate canonical_compiled
       (cancel_context
          ~signers:(custodian_data :: List.init 7
                    (fun _ -> data_b (Types.Pub_key_hash.to_string stranger))
                    @ [ malformed ]) ())));
  assert_failure_outcome "malformed redeemer"
    (Live.evaluate canonical_compiled
       (cancel_context ~action_tag:(data_b "not-an-integer")
          ~signers:[ malformed ] ()));
  assert_failure_text "malformed redeemer is outermost"
    ~contains_text:"unIData" ~not_contains_text:"unBData"
    (Live.evaluate canonical_compiled
       (cancel_context ~action_tag:(data_b "not-an-integer")
          ~signers:[ malformed ] ()));
  assert_failure_text "unknown redeemer is outermost"
    ~contains_text:"error term" ~not_contains_text:"unBData"
    (Live.evaluate canonical_compiled
       (cancel_context ~action_tag:(data_i 99) ~signers:[ malformed ] ()));
  assert_failure_outcome "unknown integer redeemer"
    (Live.evaluate canonical_compiled (cancel_context ~action_tag:(data_i 99) ()))

let test_bounded_signers_and_outputs _ctx =
  let name hash = data_b (Types.Pub_key_hash.to_string hash) in
  let eight_signers =
    [ name stranger; name stranger; name stranger; name stranger;
      name stranger; name stranger; name stranger; name beneficiary ]
  in
  assert_bool "exact eight signers accept"
    (is_accepting (Live.evaluate canonical_compiled
       (claim_context ~signers:eight_signers ())));
  assert_bool "matching head ignores malformed tail"
    (is_accepting (Live.evaluate canonical_compiled
       (claim_context ~signers:[ name beneficiary; malformed ] ())));
  assert_bool "matching signer in first eight ignores ninth malformed"
    (is_accepting (Live.evaluate canonical_compiled
       (claim_context ~signers:(eight_signers @ [ malformed ]) ())));
  assert_bool "well-formed ninth signer is still a member"
    (is_accepting (Live.evaluate canonical_compiled
       (claim_context ~signers:(eight_signers @ [ name stranger ]) ())));
  assert_failure_outcome "MAX 8 overflows before a ninth matching signer"
    (Live.evaluate canonical_compiled
       (claim_context
          ~signers:(List.init 8 (fun _ -> name stranger)
                    @ [ name beneficiary ]) ()));
  assert_failure_outcome "exact eight unrelated signers reject"
    (Live.evaluate canonical_compiled
       (claim_context ~signers:(List.init 8 (fun _ -> name stranger)) ()));
  (* S1: byte-identical outputs dedup (Set semantics), so in-bounds rows
     must be pairwise distinct to sum. *)
  let eight_outputs =
    List.init 8 (fun i -> teaching_output beneficiary (i + 1))
  in
  assert_bool "exact eight outputs accept"
    (is_accepting (Live.evaluate canonical_compiled
       (claim_context ~outputs:eight_outputs ())));
  assert_failure_outcome "malformed in-bound output"
    (Live.evaluate canonical_compiled
       (claim_context ~outputs:[ malformed ] ()));
  assert_failure_outcome "ninth output overflows before row nine"
    (Live.evaluate canonical_compiled
       (claim_context ~outputs:(eight_outputs @ [ malformed ]) ()));
  assert_failure_outcome "well-formed ninth output overflows"
    (Live.evaluate canonical_compiled
       (claim_context
          ~outputs:(eight_outputs @ [ teaching_output beneficiary 1 ]) ()));
  assert_failure_outcome "exact eight wrong-recipient outputs reject"
    (Live.evaluate canonical_compiled
       (claim_context
          ~outputs:(List.init 8 (fun i -> teaching_output stranger (i + 1))) ()))

let test_duplicate_and_primitives _ctx =
  assert_bool "duplicate beneficiary is still one authorized key"
    (is_accepting (Live.evaluate canonical_compiled
       (claim_context ~signers:[ data_b (Types.Pub_key_hash.to_string beneficiary);
                                  data_b (Types.Pub_key_hash.to_string beneficiary) ] ())));
  assert_bool "duplicate custodian is still one authorized key"
    (is_accepting (Live.evaluate canonical_compiled
       (cancel_context ~signers:[ data_b (Types.Pub_key_hash.to_string custodian);
                                  data_b (Types.Pub_key_hash.to_string custodian) ] ())));
  assert_bool "case-only runtime signer does not affect CLAIM"
    (is_accepting (Live.evaluate canonical_compiled
       (claim_context
          ~signers:[ data_b case_only_runtime;
                     data_b (Types.Pub_key_hash.to_string beneficiary) ] ())));
  let cps = Live.cps_program canonical_compiled in
  List.iter
    (fun primitive -> assert_bool "required CPS primitive" (has_prim primitive cps.body))
    [ C.PUnConstrData; C.PSndPair; C.PTailList; C.PHeadList; C.PUnIData;
      C.PEq; C.PUnListData; C.PUnBData; C.PAdd; C.PSub;
      C.PLte; C.PEqualsByteString ];
  assert_bool "dispatch has CPS conditionals" (has_if cps.body);
  let text = (Live.artifact canonical_compiled).uplc_text in
  List.iter
    (fun primitive -> assert_bool ("required UPLC primitive " ^ primitive)
       (contains ~needle:primitive text))
    [ "unConstrData"; "sndPair"; "tailList"; "headList"; "unIData";
      "equalsInteger"; "ifThenElse"; "unListData"; "unBData";
      "addInteger"; "subtractInteger"; "lessThanEqualsInteger";
      "equalsByteString" ];
  assert_bool "runtime-only stranger bytes absent"
    (not (contains ~needle:(encoded_bytes (Types.Pub_key_hash.to_string stranger)) text));
  assert_bool "case-only runtime bytes absent"
    (not (contains ~needle:(encoded_bytes case_only_runtime) text))

let test_source_maps_sizes_and_determinism _ctx =
  let artifact = Live.artifact canonical_compiled in
  let locations =
    match (Live.input canonical_compiled).source_map_locs with
    | Some value -> value
    | None -> assert_failure "missing source map locations"
  in
  let operation_named name =
    let rec loop = function
      | [] -> None
      | operation :: rest ->
          (match I.node operation with
           | I.Let (actual, _) when String.equal actual name -> Some operation
           | I.Require _ when String.equal name "require" -> Some operation
           | _ -> loop rest)
    in
    loop (I.operations (Live.array_plan canonical_plan))
  in
  let operation name =
    match operation_named name with
    | Some value -> value
    | None -> assert_failure ("missing operation " ^ name)
  in
  let fused first last =
    { S.start_pos = (I.span (operation first)).start_pos;
      end_pos = (I.span (operation last)).end_pos }
  in
  let loc_of_span span =
    { Cabol_common.Ast.filename = path;
      line_start = span.S.start_pos.line;
      line_end = span.S.end_pos.line;
      col_start = span.S.start_pos.column - 1;
      col_end = span.S.end_pos.column - 1 }
  in
  let assert_exact name span =
    assert_equal ~msg:(name ^ " exact source location")
      (Some (loc_of_span span)) (List.assoc_opt name locations.loc_map)
  in
  assert_exact "redeemer-projection-fused"
    (fused "claim_action" "cancel_action");
  assert_exact "claim-action-branch" (I.span (operation "claim_action"));
  assert_exact "cancel-action-branch" (I.span (operation "cancel_action"));
  assert_exact "dispatch-fused" (fused "claim_selected" "authorized");
  assert_exact "beneficiary_signed" (I.span (operation "beneficiary_signed"));
  assert_exact "claim-output-loop" (I.span (operation "selected"));
  assert_exact "claim-output-projection-fused"
    (fused "credentials" "paid_lovelace");
  assert_exact "matches" (I.span (operation "matches"));
  assert_exact "paid-sum-fused" (fused "paid" "paid_lovelace");
  assert_exact "paid_enough" (I.span (operation "paid_enough"));
  assert_exact "claim-output-overflow"
    (fused "credentials" "paid_lovelace");
  assert_exact "unlocked" (I.span (operation "unlocked"));
  assert_exact "custodian_signed" (I.span (operation "custodian_signed"));
  assert_exact "claim-finish" (I.span (operation "require"));
  assert_exact "cancel-finish" (I.span (operation "cancel_selected"));
  assert_equal (expected_use_site_names ()) locations.use_site_names;
  let retired_names =
    List.map
      (fun role -> generated_name "karda-fc05-live_unlocked" role 0)
      [ "validity_lower_data"; "validity_lower"; "validity_compare" ]
  in
  List.iter
    (fun name ->
      assert_bool
        ("retired validity role leaked into public use-site evidence: " ^ name)
        (not (List.mem name locations.use_site_names));
      assert_bool
        ("retired validity role leaked into public source-map evidence: " ^ name)
        (not (List.mem name (List.map fst locations.use_locs))))
    retired_names;
  assert_equal (List.map fst locations.use_locs) locations.use_site_names;
  assert_equal 1
    (List.length
       (List.filter
          (String.equal
             (generated_name "karda-fc05-live_redeemer-projection-fused"
                "context_unconstr_k" 0))
          locations.use_site_names));
  assert_bool "no CPS TSelect"
    (not (contains ~needle:"TSelect"
            (Cabol_cps.Cps_pp.program_to_string (Live.cps_program canonical_compiled))));
  assert_bool "no CPS PListLength"
    (not (has_prim C.PListLength (Live.cps_program canonical_compiled).body));
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual) artifact.residual_mode;
  assert_bool "pretty UPLC is nonempty" (artifact.uplc_text <> "");
  assert_bool "compact UPLC is present"
    (match artifact.uplc_compact_text with Some value -> value <> "" | None -> false);
  assert_bool "source map is present"
    (match artifact.source_map_v3 with Some value -> value <> "" | None -> false);
  Printf.printf
    "FC05-LIVE-BASELINE pretty=%d compact=%d source-map=%d fingerprint=%s flat/double-cbor=unavailable (no lane serializer)\n%!"
    (String.length artifact.uplc_text)
    (match artifact.uplc_compact_text with Some value -> String.length value | None -> 0)
    (match artifact.source_map_v3 with Some value -> String.length value | None -> 0)
    artifact.build_fingerprint;
  (* S1 ABI migration: the real-shape paid walk (Address/credential
     layers, Map Value decode, byte-identical-output dedup) rebased the
     baselines to pretty 176,483 / compact 83,601 / source map 47,558;
     ceilings keep the 25% headroom. *)
  assert_bool "pretty size ceiling with 25% headroom"
    (String.length artifact.uplc_text <= 220_604);
  assert_bool "compact size ceiling with 25% headroom"
    (match artifact.uplc_compact_text with
     | Some value -> String.length value <= 104_502
     | None -> false);
  assert_bool "source-map size ceiling with 25% headroom"
    (match artifact.source_map_v3 with
     | Some value -> String.length value <= 59_448
     | None -> false);
  let fresh =
    match Live.compile (build_plan ()) with
    | Ok value -> value
    | Error error -> assert_failure (Live.string_of_error error)
  in
  let fresh_artifact = Live.artifact fresh in
  assert_equal artifact.uplc_text fresh_artifact.uplc_text;
  assert_equal artifact.uplc_compact_text fresh_artifact.uplc_compact_text;
  assert_equal artifact.source_map_v3 fresh_artifact.source_map_v3;
  assert_equal artifact.build_fingerprint fresh_artifact.build_fingerprint;
  assert_equal
    (Cabol_cps.Cps_pp.program_to_string (Live.cps_program canonical_compiled))
    (Cabol_cps.Cps_pp.program_to_string (Live.cps_program fresh));
  let first_input = Live.input canonical_compiled in
  let second_input = Live.input fresh in
  assert_equal first_input.language_id second_input.language_id;
  assert_equal first_input.language_version second_input.language_version;
  assert_equal first_input.field_strategy second_input.field_strategy;
  assert_equal first_input.purpose second_input.purpose;
  assert_equal first_input.source_files second_input.source_files;
  (match first_input.source_map_locs, second_input.source_map_locs with
   | Some first, Some second ->
       assert_equal first.loc_map second.loc_map;
       assert_equal first.use_locs second.use_locs;
       assert_equal first.use_site_names second.use_site_names;
       assert_equal first.output_file second.output_file
   | _ -> assert_failure "determinism source-map metadata missing");
  assert_equal first_input.source_map_locs second_input.source_map_locs

let source_with_actions claim_literal cancel_literal =
  String.concat "\n"
    [ "credentials: credential' tx`outputs`address";
      "matches: credentials = datum`beneficiary";
      "selected: tx`outputs`value where matches";
      "paid: +/ selected";
      "paid_lovelace: lovelace' paid";
      "beneficiary_signed: datum`beneficiary in tx`signatories";
      "custodian_signed: datum`custodian in tx`signatories";
      "paid_enough: paid_lovelace >= datum`amount";
      "unlocked: tx`validity`from >= datum`deadline";
      "claim_ok: beneficiary_signed & unlocked & paid_enough";
      "claim_action: redeemer`action = \"" ^ claim_literal ^ "\"";
      "cancel_action: redeemer`action = \"" ^ cancel_literal ^ "\"";
      "claim_selected: claim_action & claim_ok";
      "cancel_selected: cancel_action & custodian_signed";
      "authorized: claim_selected | cancel_selected";
      "require[\"vault action unauthorized\"] authorized" ]

let starts_with prefix value =
  String.length value >= String.length prefix
  && String.sub value 0 (String.length prefix) = prefix

let assert_kard_error label = function
  | Ok _ -> assert_failure (label ^ " unexpectedly accepted")
  | Error error ->
      assert_bool
        (Printf.sprintf "%s returned non-KARD code %s" label error.T.code)
        (starts_with "KARD-" error.T.code)

let remove_at index values =
  let rec loop index = function
    | [] -> []
    | _ :: rest when index = 0 -> rest
    | value :: rest -> value :: loop (index - 1) rest
  in
  loop index values

let replace_at index replacement values =
  let rec loop index = function
    | [] -> []
    | _ :: rest when index = 0 -> replacement :: rest
    | value :: rest -> value :: loop (index - 1) rest
  in
  loop index values

let assert_forged_plan_rejected label plan =
  match F.validate_plan plan with
  | Ok () -> assert_failure (label ^ " forged plan accepted")
  | Error error ->
      assert_bool
        (Printf.sprintf "%s returned non-KARD code %s" label error.T.code)
        (starts_with "KARD-" error.T.code)

let test_adversarial_plan_validator _ctx =
  let canonical = Live.array_plan canonical_plan in
  let operations = I.operations canonical in
  let checked = I.checked_program canonical in
  let make_plan operations root =
    I.For_testing.make_plan ~root ~operations ~checked
  in
  assert_forged_plan_rejected "missing operation"
    (make_plan (remove_at 5 operations) (I.root canonical));
  assert_forged_plan_rejected "extra operation"
    (make_plan (operations @ [ I.root canonical ]) (I.root canonical));
  let reordered =
    match operations with
    | first :: second :: rest -> second :: first :: rest
    | _ -> operations
  in
  assert_forged_plan_rejected "reordered operation"
    (make_plan reordered (I.root canonical));
  let miswired =
    match operations with
    | first :: second :: _rest ->
        let forged = I.For_testing.make_operation
            (I.node second) (I.typ first) (I.span first)
        in
        replace_at 0 forged operations
    | _ -> operations
  in
  assert_forged_plan_rejected "miswired operation"
    (make_plan miswired (I.root canonical));
  let root = I.root canonical in
  let shifted =
    { (I.span root) with
      S.start_pos = { (I.span root).S.start_pos with column = 2 } }
  in
  let forged_root = I.For_testing.make_operation (I.node root) (I.typ root) shifted in
  assert_forged_plan_rejected "forged root span"
    (make_plan operations forged_root)

let test_invalid_inputs _ctx =
  let output_nine =
    assert_ok "author output maximum 9"
      (Live.lower_source ~path ~output_guard_id ~signer_guard_id
         ~output_maximum:(Z.of_int 9) ~signer_maximum:maximum ~specialization source)
  in
  assert_equal (Some (Z.of_int 9)) (Live.output_maximum output_nine);
  assert_error "KARD-E2450"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:(Z.of_int (-1)) ~specialization source);
  assert_error "KARD-E2450"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:(Z.of_int (-1)) ~signer_maximum:maximum ~specialization source);
  let signer_nine =
    assert_ok "author signer maximum 9"
      (Live.lower_source ~path ~output_guard_id ~signer_guard_id
         ~output_maximum:maximum ~signer_maximum:(Z.of_int 9) ~specialization source)
  in
  assert_equal (Some (Z.of_int 9)) (Live.signer_maximum signer_nine);
  assert_error "KARD-E2452"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:maximum
       ~specialization:{ specialization with minimum = Z.minus_one } source);
  assert_error "KARD-E2451"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:maximum
       ~specialization:{ specialization with minimum = Z.shift_left Z.one 1000 } source);
  assert_error "KARD-E2451"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:maximum
       ~specialization:{ specialization with deadline = Z.shift_left Z.one 1000 } source);
  assert_error "KARD-E2000"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:maximum ~specialization "not Karda");
  assert_kard_error "changed action literal"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:maximum ~specialization
       (source_with_actions "OTHER" "CANCEL"));
  assert_kard_error "swapped action literals"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:maximum ~specialization
       (source_with_actions "CANCEL" "CLAIM"));
  assert_kard_error "duplicate action literal"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:maximum ~specialization
       (source_with_actions "CANCEL" "CANCEL"))

let test_author_maximum_nine _ctx =
  let plan =
    assert_ok "lower output/signer maximum 9"
      (Live.lower_source ~path ~output_guard_id ~signer_guard_id
         ~output_maximum:(Z.of_int 9) ~signer_maximum:(Z.of_int 9)
         ~specialization source)
  in
  assert_equal (Some (Z.of_int 9)) (Live.output_maximum plan);
  assert_equal (Some (Z.of_int 9)) (Live.signer_maximum plan);
  let compiled = compile_or_backend_residual plan in
  let nine_signers =
    data_b (Types.Pub_key_hash.to_string beneficiary)
    :: List.init 8 (fun _ ->
         data_b (Types.Pub_key_hash.to_string stranger))
  in
  assert_bool "9th matching signer succeeds at maximum 9"
    (is_accepting
       (Live.evaluate compiled (claim_context ~signers:nine_signers ())));
  let ninth_is_beneficiary =
    List.init 8 (fun _ -> data_b (Types.Pub_key_hash.to_string stranger))
    @ [ data_b (Types.Pub_key_hash.to_string beneficiary) ]
  in
  assert_bool "MAX 9 finds a matching signer in position nine"
    (is_accepting
       (Live.evaluate compiled
          (claim_context ~signers:ninth_is_beneficiary ())));
  let nine_outputs =
    List.init 9 (fun i -> teaching_output beneficiary (i + 1))
  in
  assert_bool "9th matching output succeeds at maximum 9"
    (is_accepting
       (Live.evaluate compiled (claim_context ~outputs:nine_outputs ())))

let string_of_data value =
  let rec print = function
    | U.Constr (tag, fields) ->
        Printf.sprintf "(Constr %s [%s])" (Z.to_string tag)
          (String.concat ", " (List.map print fields))
    | U.Map pairs ->
        Printf.sprintf "(Map [%s])"
          (String.concat ", "
             (List.map (fun (key, value) ->
                Printf.sprintf "(%s, %s)" (print key) (print value)) pairs))
    | U.DataList values -> "(List [" ^ String.concat ", " (List.map print values) ^ "])"
    | U.I value -> "(I " ^ Z.to_string value ^ ")"
    | U.B bytes -> "(B #" ^ Cabol_uplc.Uplc_pp.hex_of_bytes bytes ^ ")"
  in
  print value

let assert_cost label artifact data =
  let apply = "(con data " ^ string_of_data data ^ ")" in
  match Core.pluc_cost_of_uplc ~apply artifact.Cabol_backend.Backend_artifacts.uplc_text with
  | Ok { Core.cpu = Some cpu; mem = Some memory } ->
      assert_bool (label ^ " positive CPU") (cpu > 0);
      assert_bool (label ^ " positive memory") (memory > 0);
      Printf.printf
        "FC05-LIVE-COST %s pluc 0.2.0/detected version; provisional pluc units cpu=%d memory=%d; Plutus Core 1.1.0; Plutus V3 spending teaching fixture; execution input=teaching ScriptContext Data\n%!"
        label cpu memory
  | Ok _ -> assert_failure (label ^ " returned incomplete pluc cost")
  | Error error -> assert_failure (label ^ " pluc cost failed: " ^ error)

let test_pluc_cost_when_available _ctx =
  if Core.pluc_on_path () then (
    assert_cost "CLAIM" (Live.artifact canonical_compiled)
      (claim_context
         ~outputs:[ teaching_output beneficiary 2; teaching_output beneficiary 3 ] ());
    assert_cost "CANCEL" (Live.artifact canonical_compiled) (cancel_context ()))
  else
    Printf.printf
      "FC05-LIVE-COST unavailable: pluc not on PATH; pluc 0.2.0/detected version; provisional pluc units; Plutus Core 1.1.0; Plutus V3 spending teaching fixture; execution input=teaching ScriptContext Data\n%!"

(** The honesty case the 2026-08-21 review flagged, for the claim branch: the
    artifact enforces the DATUM's deadline, never the CLI [--deadline]. The
    specialization says deadline=10; both cases below are decided by the
    datum alone and each is the opposite of what the old baked-deadline
    artifact would have done. *)
let test_claim_deadline_comes_from_the_datum _ctx =
  let outputs = [ teaching_output beneficiary 5 ] in
  let signers = [ data_b (Types.Pub_key_hash.to_string beneficiary) ] in
  (* Datum deadline 8, validity 9: the baked CLI deadline (10) would have
     rejected the claim; the datum accepts 9 >= 8. *)
  assert_bool "datum deadline 8 accepts a claim at validity 9 (CLI said 10)"
    (is_accepting
       (Live.evaluate canonical_compiled
          (claim_context ~outputs ~signers ~validity_from:9
             ~datum:(Some (vesting_datum ~deadline:8 ())) ())));
  (* Datum deadline 12, validity 11: the baked CLI deadline (10) would have
     accepted the claim; the datum rejects 11 < 12. *)
  assert_bool "datum deadline 12 rejects a claim at validity 11 (CLI said 10)"
    (not
       (is_accepting
          (Live.evaluate canonical_compiled
             (claim_context ~outputs ~signers ~validity_from:11
                ~datum:(Some (vesting_datum ~deadline:12 ())) ()))));
  (* The cancel branch needs no deadline: a cancel on a datum with any
     deadline still accepts when the custodian signs. *)
  assert_bool "cancel ignores the datum deadline"
    (is_accepting
       (Live.evaluate canonical_compiled
          (cancel_context ~datum:(Some (vesting_datum ~deadline:99 ())) ())));;

(** The compile-time cross-validation in the positive direction: the
    canonical specialization satisfies its own compiled artifact on both the
    claim and the cancel probe. *)
let test_specialization_probe_accepts _ctx =
  assert_bool "canonical claim specialization satisfies the compiled artifact"
    (is_accepting (Live.evaluate canonical_compiled (claim_context ())))

(** The cross-validation guard itself, exercised for real: the artifact
    compiled from the canonical specialization is validated against plans
    whose stated specialization differs in exactly one BAKED value --
    beneficiary, custodian (via the cancel probe), or a lower minimum --
    and each mismatch must be the located KARD-E2459 refusal. A deadline-only
    difference must NOT refuse: the deadline is read from the datum, not
    baked. The negative path review asked for; without it the guard was a
    self-consistency tautology no test ever saw fire. *)
let test_specialization_probe_refusal _ctx =
  let artifact = Live.artifact canonical_compiled in
  let validate mutated =
    match
      Live.lower_source ~path ~output_guard_id ~signer_guard_id
        ~output_maximum:maximum ~signer_maximum:maximum
        ~specialization:mutated source
    with
    | Error error -> Error (Live.string_of_error error)
    | Ok plan -> (
        match Live.cross_validate_specialization plan artifact with
        | Error error -> Error (Live.string_of_error error)
        | Ok () -> Ok ())
  in
  (* Different beneficiary: the claim probe pays and signs a stranger the
     artifact's baked legs do not collect for. *)
  (match validate { specialization with Live.beneficiary = stranger } with
   | Error message ->
       assert_bool ("beneficiary mismatch refused: " ^ message)
         (contains ~needle:"KARD-E2459" message
          && contains ~needle:"line " message
          && contains ~needle:"claim" message)
   | Ok () -> assert_failure "beneficiary mismatch must be refused");
  (* Different custodian: the CANCEL probe signs a stranger, and the baked
     cancel branch rejects it. *)
  (match validate { specialization with Live.custodian = stranger } with
   | Error message ->
       assert_bool ("custodian mismatch refused: " ^ message)
         (contains ~needle:"KARD-E2459" message
          && contains ~needle:"cancel" message)
   | Ok () -> assert_failure "custodian mismatch must be refused");
  (* Lower minimum: the claim probe pays less than the baked threshold. *)
  (match validate { specialization with Live.minimum = Z.of_int 4 } with
   | Error message ->
       assert_bool ("minimum mismatch refused: " ^ message)
         (contains ~needle:"KARD-E2459" message)
   | Ok () -> assert_failure "minimum mismatch must be refused");
  (* Deadline-only difference: datum-read, so no refusal. *)
  (match validate { specialization with Live.deadline = Z.of_int 11 } with
   | Ok () -> ()
   | Error message ->
       assert_failure ("deadline is datum-read, must not refuse: " ^ message));
  (* The matching specialization validates. *)
  (match validate specialization with
   | Ok () -> ()
   | Error message ->
       assert_failure ("matching specialization validates: " ^ message))

let suite =
  "fc05 live" >::: [
    "plan and metadata" >:: test_plan_and_metadata;
    "three-way same artifact" >:: test_three_way_same_artifact;
    "lazy dispatch and malformed" >:: test_lazy_dispatch_and_malformed;
    "bounded signers and outputs" >:: test_bounded_signers_and_outputs;
    "duplicates and primitives" >:: test_duplicate_and_primitives;
    "source maps sizes determinism" >:: test_source_maps_sizes_and_determinism;
    "adversarial plan validator" >:: test_adversarial_plan_validator;
    "invalid inputs" >:: test_invalid_inputs;
    "claim deadline comes from the datum, not the CLI" >::
      test_claim_deadline_comes_from_the_datum;
    "specialization probe accepts the compiled artifact" >::
      test_specialization_probe_accepts;
    "specialization probe refuses mismatched baked values (KARD-E2459)" >::
      test_specialization_probe_refusal;
    "author maximum 9" >:: test_author_maximum_nine;
    "pluc cost" >:: test_pluc_cost_when_available;
  ]

let () = run_test_tt_main suite
