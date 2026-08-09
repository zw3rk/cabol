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
  "credentials: credential' tx.outputs.address\n\
matches: credentials = datum.beneficiary\n\
selected: tx.outputs.value where matches\n\
paid: +/ selected\n\
paid_lovelace: lovelace' paid\n\
beneficiary_signed: datum.beneficiary in tx.signatories\n\
custodian_signed: datum.custodian in tx.signatories\n\
paid_enough: paid_lovelace >= datum.amount\n\
unlocked: tx.validity.from >= datum.deadline\n\
claim_ok: beneficiary_signed & unlocked & paid_enough\n\
claim_action: redeemer.action = \"CLAIM\"\n\
cancel_action: redeemer.action = \"CANCEL\"\n\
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

let teaching_context ~action_tag ~outputs ~signers ~validity_from ?(validity = None) () =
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
  U.Constr (Z.zero, [ txinfo; action_tag; U.Constr (Z.zero, []) ])

let claim_context ?(outputs = [ teaching_output beneficiary 5 ])
    ?(signers = [ data_b (Types.Pub_key_hash.to_string beneficiary) ])
    ?(validity_from = 10) ?(action_tag = data_i 1) () =
  teaching_context ~action_tag ~outputs ~signers ~validity_from ()

let cancel_context ?(outputs = []) ?(signers = [ data_b (Types.Pub_key_hash.to_string custodian) ])
    ?(validity = None) ?(action_tag = data_i 2) () =
  teaching_context ~action_tag ~outputs ~signers ~validity_from:0 ~validity ()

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

let roles names = List.map (fun name -> (name, 0)) names

let alternating base indices =
  List.concat
    (List.map
       (fun index -> [ (base ^ "_k", index); (base, index) ]) indices)

let expected_use_site_names () =
  let group = generated_group in
  List.concat
    [ group "karda-fc05-live_redeemer-projection-fused"
        (roles [ "redeemer_context_unconstr_k"; "redeemer_context_pair";
                 "redeemer_context_tag_k"; "redeemer_context_tag";
                 "redeemer_context_tag_equals_k"; "redeemer_context_tag_equals";
                 "redeemer_context_fields_k"; "redeemer_context_fields";
                 "redeemer_txinfo_k"; "redeemer_txinfo";
                 "redeemer_txinfo_unconstr_k"; "redeemer_txinfo_pair";
                 "redeemer_txinfo_tag_k"; "redeemer_txinfo_tag";
                 "redeemer_txinfo_tag_equals_k"; "redeemer_txinfo_tag_equals";
                 "redeemer_txinfo_fields_k"; "redeemer_txinfo_fields";
                 "redeemer_tail_k"; "redeemer_tail"; "redeemer_head_k";
                 "redeemer_data"; "redeemer_int_k"; "redeemer_int" ]);
      group "karda-fc05-live_dispatch-fused"
        (roles [ "redeemer_first_equals_k"; "redeemer_first_equals";
                 "redeemer_second_equals_k"; "redeemer_second_equals" ]);
      group "karda-fc05-live_redeemer-projection-fused"
        (alternating "shape_txinfo_tail" [ 16; 15; 14; 13; 12; 11; 10; 9;
                                             8; 7; 6; 5; 4; 3; 2; 1 ]
         @ roles [ "shape_txinfo_null_k"; "shape_txinfo_is_null" ]
         @ alternating "shape_script_context_tail" [ 3; 2; 1 ]
         @ roles [ "shape_script_context_null_k";
                  "shape_script_context_is_null" ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "signers_list" ]);
      group "karda-fc05-live_claim-beneficiary-signer-threshold"
        (roles [ "authorized_threshold_k"; "authorized_final_count";
                 "authorized_threshold_result_k"; "authorized_threshold_result" ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "authorized_loop"; "authorized_loop_self"; "authorized_loop_xs" ]);
      group "karda-fc05-live_claim-beneficiary-signer-sum"
        (roles [ "authorized_loop_count" ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "authorized_null_k"; "authorized_is_nil";
                 "authorized_head_k"; "authorized_head_data" ]);
      group "karda-fc05-live_beneficiary_signed"
        (roles [ "authorized_unb_k"; "authorized_key" ]);
      group "karda-fc05-live_beneficiary_signed"
        (roles [ "membership_found_k"; "membership_found" ]);
      group "karda-fc05-live_claim-beneficiary-signer-sum"
        (roles [ "authorized_sum_add_k"; "authorized_sum_incremented";
                 "authorized_sum_next_k"; "authorized_sum_next" ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "authorized_tail_runtime_k"; "authorized_tail_runtime" ]);
      group "karda-fc05-live_beneficiary_signed"
        (roles [ "membership_loop"; "membership_loop_self"; "membership_loop_xs";
                 "membership_null_k"; "membership_is_nil"; "membership_head_k";
                 "membership_head_data"; "membership_unb_k"; "membership_actual";
                 "membership_equals_k"; "membership_equal"; "membership_tail_k";
                 "membership_tail" ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "authorized_ready_k"; "authorized_list"; "authorized_tail_k";
                 "authorized_tail"; "authorized_data_k"; "authorized_data";
                 "authorized_cons_k"; "authorized_cons" ]
               @ [ ("authorized_nil_k", 1); ("authorized_nil", 1) ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "signer_validate_loop"; "signer_validate_self";
                 "signer_validate_xs"; "signer_validate_remaining";
                 "signer_validate_null_k"; "signer_validate_is_nil" ]);
      group "karda-fc05-live_claim-signer-overflow"
        (roles [ "signer_overflow_bound_k"; "signer_overflow_bound" ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "signer_validate_head_k"; "signer_validate_head" ]);
      group "karda-fc05-live_beneficiary_signed"
        (roles [ "signer_validate_unb_k"; "signer_validate_bytes" ]);
      group "karda-fc05-live_beneficiary_signed"
        (roles [ "signer_validate_equals_k"; "signer_validate_equals" ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "signer_validate_tail_k"; "signer_validate_tail";
                 "signer_validate_decrement_k"; "signer_validate_remaining2" ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "signers_at8_k"; "signers_at8"; "signers_data_k";
                 "signers_data"; "signers_list_k"; "context_unconstr_k";
                 "context_pair"; "context_snd_k"; "context_fields";
                 "txinfo_head_k"; "txinfo"; "txinfo_unconstr_k";
                 "txinfo_pair"; "txinfo_snd_k"; "txinfo_fields" ]
               @ alternating "context_tail" [ 8; 7; 6; 5; 4; 3; 2; 1 ]);
      group "karda-fc05-live_claim-beneficiary-signer"
        (roles [ "context_tag_k"; "context_tag"; "context_tag_equals_k";
                 "context_tag_equals"; "txinfo_tag_k"; "txinfo_tag";
                 "txinfo_tag_equals_k"; "txinfo_tag_equals" ]
         @ alternating "shape_txinfo_tail" [ 16; 15; 14; 13; 12; 11; 10; 9;
                                             8; 7; 6; 5; 4; 3; 2; 1 ]
         @ roles [ "shape_txinfo_null_k"; "shape_txinfo_is_null" ]
         @ alternating "shape_script_context_tail" [ 3; 2; 1 ]
         @ roles [ "shape_script_context_null_k";
                  "shape_script_context_is_null" ]);
      group "karda-fc05-live_claim-output-loop"
        (roles [ "paid_outputs_at2_k"; "paid_outputs_at2" ]);
      group "karda-fc05-live_claim-output-projection-fused"
        (roles [ "paid_outputs_data_k"; "paid_outputs_data";
                 "paid_outputs_list_k"; "paid_outputs_list" ]);
      group "karda-fc05-live_paid-sum-fused" (roles [ "paid_sum_identity" ]);
      group "karda-fc05-live_paid_enough"
        (roles [ "paid_threshold_k"; "paid_threshold_acc";
                 "paid_threshold_result"; "paid_threshold_ok" ]);
      group "karda-fc05-live_claim-output-loop"
        (roles [ "paid_loop"; "paid_loop_self"; "paid_loop_xs";
                 "paid_loop_acc"; "paid_loop_remaining"; "paid_loop_null_k";
                 "paid_loop_is_nil" ]);
      group "karda-fc05-live_claim-output-overflow"
        (roles [ "paid_overflow_bound_k"; "paid_overflow_bound_result" ]);
      group "karda-fc05-live_claim-output-loop"
        (roles [ "paid_loop_decrement_k"; "paid_loop_remaining2" ]);
      group "karda-fc05-live_paid-sum-fused"
        (roles [ "paid_sum_next_acc_k"; "paid_sum_next_acc" ]);
      group "karda-fc05-live_claim-output-loop"
        (roles [ "paid_loop_tail_k"; "paid_loop_tail" ]);
      group "karda-fc05-live_claim-output-projection-fused"
        (roles [ "paid_projection_head_k"; "paid_projection_head";
                 "paid_projection_txout_pair_k"; "paid_projection_txout_pair";
                 "paid_projection_addr_fields_k"; "paid_projection_addr_fields";
                 "paid_projection_addr_data_k"; "paid_projection_addr_data";
                 "paid_projection_addr_k"; "paid_projection_addr";
                 "paid_projection_rest_k"; "paid_projection_rest";
                 "paid_projection_value_data_k"; "paid_projection_value_data";
                 "paid_projection_value_pair_k"; "paid_projection_value_pair";
                 "paid_projection_value_fields_k"; "paid_projection_value_fields";
                 "paid_projection_lov_data_k"; "paid_projection_lov_data";
                 "paid_projection_lov_k"; "paid_projection_lov" ]);
      group "karda-fc05-live_matches"
        (roles [ "paid_filter_equals_k"; "paid_filter_matches" ]);
      group "karda-fc05-live_paid-sum-fused"
        (roles [ "paid_sum_add_k"; "paid_sum_acc2" ]);
      group "karda-fc05-live_claim-output-loop"
        (roles [ "context_unconstr_k"; "context_pair"; "context_snd_k";
                 "context_fields"; "txinfo_head_k"; "txinfo";
                 "txinfo_unconstr_k"; "txinfo_pair"; "txinfo_snd_k";
                 "txinfo_fields" ] @ alternating "context_tail" [ 2; 1 ]);
      group "karda-fc05-live_claim-output-loop"
        (roles [ "context_tag_k"; "context_tag"; "context_tag_equals_k";
                 "context_tag_equals"; "txinfo_tag_k"; "txinfo_tag";
                 "txinfo_tag_equals_k"; "txinfo_tag_equals" ]
         @ alternating "shape_txinfo_tail" [ 16; 15; 14; 13; 12; 11; 10; 9;
                                             8; 7; 6; 5; 4; 3; 2; 1 ]
         @ roles [ "shape_txinfo_null_k"; "shape_txinfo_is_null" ]
         @ alternating "shape_script_context_tail" [ 3; 2; 1 ]
         @ roles [ "shape_script_context_null_k";
                  "shape_script_context_is_null" ]);
      group "karda-fc05-live_unlocked"
        (roles [ "validity_at7_k"; "validity_at7"; "validity_range_k";
                 "validity_range"; "validity_range_unconstr_k";
                 "validity_range_pair"; "validity_range_fields_k";
                 "validity_range_fields"; "validity_lower_data_k";
                 "validity_lower_data"; "validity_lower_k"; "validity_lower";
                 "validity_compare_k"; "validity_compare";
                 "context_unconstr_k"; "context_pair"; "context_snd_k";
                 "context_fields"; "txinfo_head_k"; "txinfo";
                 "txinfo_unconstr_k"; "txinfo_pair"; "txinfo_snd_k";
                 "txinfo_fields" ] @ alternating "context_tail" [ 7; 6; 5; 4; 3; 2; 1 ]);
      group "karda-fc05-live_unlocked"
        (roles [ "context_tag_k"; "context_tag"; "context_tag_equals_k";
                 "context_tag_equals"; "txinfo_tag_k"; "txinfo_tag";
                 "txinfo_tag_equals_k"; "txinfo_tag_equals" ]
         @ alternating "shape_txinfo_tail" [ 16; 15; 14; 13; 12; 11; 10; 9;
                                             8; 7; 6; 5; 4; 3; 2; 1 ]
         @ roles [ "shape_txinfo_null_k"; "shape_txinfo_is_null" ]
         @ alternating "shape_script_context_tail" [ 3; 2; 1 ]
         @ roles [ "shape_script_context_null_k";
                  "shape_script_context_is_null" ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "signers_list" ]);
      group "karda-fc05-live_cancel-custodian-signer-threshold"
        (roles [ "authorized_threshold_k"; "authorized_final_count";
                 "authorized_threshold_result_k"; "authorized_threshold_result" ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "authorized_loop"; "authorized_loop_self"; "authorized_loop_xs" ]);
      group "karda-fc05-live_cancel-custodian-signer-sum"
        (roles [ "authorized_loop_count" ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "authorized_null_k"; "authorized_is_nil";
                 "authorized_head_k"; "authorized_head_data" ]);
      group "karda-fc05-live_custodian_signed"
        (roles [ "authorized_unb_k"; "authorized_key";
                 "membership_found_k"; "membership_found" ]);
      group "karda-fc05-live_cancel-custodian-signer-sum"
        (roles [ "authorized_sum_add_k"; "authorized_sum_incremented";
                 "authorized_sum_next_k"; "authorized_sum_next" ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "authorized_tail_runtime_k"; "authorized_tail_runtime" ]);
      group "karda-fc05-live_custodian_signed"
        (roles [ "membership_loop"; "membership_loop_self"; "membership_loop_xs";
                 "membership_null_k"; "membership_is_nil"; "membership_head_k";
                 "membership_head_data"; "membership_unb_k"; "membership_actual";
                 "membership_equals_k"; "membership_equal"; "membership_tail_k";
                 "membership_tail" ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "authorized_ready_k"; "authorized_list"; "authorized_tail_k";
                 "authorized_tail"; "authorized_data_k"; "authorized_data";
                 "authorized_cons_k"; "authorized_cons" ]
               @ [ ("authorized_nil_k", 1); ("authorized_nil", 1) ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "signer_validate_loop"; "signer_validate_self";
                 "signer_validate_xs"; "signer_validate_remaining";
                 "signer_validate_null_k"; "signer_validate_is_nil" ]);
      group "karda-fc05-live_cancel-signer-overflow"
        (roles [ "signer_overflow_bound_k"; "signer_overflow_bound" ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "signer_validate_head_k"; "signer_validate_head" ]);
      group "karda-fc05-live_custodian_signed"
        (roles [ "signer_validate_unb_k"; "signer_validate_bytes" ]);
      group "karda-fc05-live_custodian_signed"
        (roles [ "signer_validate_equals_k"; "signer_validate_equals" ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "signer_validate_tail_k"; "signer_validate_tail";
                 "signer_validate_decrement_k"; "signer_validate_remaining2";
                 "signers_at8_k"; "signers_at8"; "signers_data_k";
                 "signers_data"; "signers_list_k"; "context_unconstr_k";
                 "context_pair"; "context_snd_k"; "context_fields";
                 "txinfo_head_k"; "txinfo"; "txinfo_unconstr_k";
                 "txinfo_pair"; "txinfo_snd_k"; "txinfo_fields" ]
               @ alternating "context_tail" [ 8; 7; 6; 5; 4; 3; 2; 1 ]);
      group "karda-fc05-live_cancel-custodian-signer"
        (roles [ "context_tag_k"; "context_tag"; "context_tag_equals_k";
                 "context_tag_equals"; "txinfo_tag_k"; "txinfo_tag";
                 "txinfo_tag_equals_k"; "txinfo_tag_equals" ]
         @ alternating "shape_txinfo_tail" [ 16; 15; 14; 13; 12; 11; 10; 9;
                                             8; 7; 6; 5; 4; 3; 2; 1 ]
         @ roles [ "shape_txinfo_null_k"; "shape_txinfo_is_null" ]
         @ alternating "shape_script_context_tail" [ 3; 2; 1 ]
         @ roles [ "shape_script_context_null_k";
                  "shape_script_context_is_null" ]) ]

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
  assert_equal maximum (Live.output_maximum canonical_plan);
  assert_equal maximum (Live.signer_maximum canonical_plan);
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
      ("claim nine well-formed signers overflow", "CLAIM", [ output beneficiary 5 ],
       beneficiary :: List.init 8 (fun _ -> stranger), 10, false);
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
  assert_failure_outcome "CANCEL malformed in-bound signer"
    (Live.evaluate canonical_compiled
       (cancel_context ~signers:[ custodian_data; malformed ] ()));
  assert_failure_outcome "CANCEL well-formed ninth signer overflows"
    (Live.evaluate canonical_compiled
       (cancel_context
          ~signers:(custodian_data :: List.init 8
            (fun _ -> data_b (Types.Pub_key_hash.to_string stranger))) ()));
  assert_failure_outcome "CANCEL exact eight unrelated signers reject"
    (Live.evaluate canonical_compiled
       (cancel_context
          ~signers:(List.init 8
            (fun _ -> data_b (Types.Pub_key_hash.to_string stranger))) ()));
  assert_failure_outcome "CANCEL malformed ninth signer overflows before decode"
    (Live.evaluate canonical_compiled
       (cancel_context
          ~signers:(custodian_data :: List.init 7
                    (fun _ -> data_b (Types.Pub_key_hash.to_string stranger))
                    @ [ malformed ]) ()));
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
  assert_failure_outcome "malformed in-bound signer"
    (Live.evaluate canonical_compiled
       (claim_context ~signers:[ name beneficiary; malformed ] ()));
  assert_failure_outcome "ninth signer overflows before row nine"
    (Live.evaluate canonical_compiled
       (claim_context ~signers:(eight_signers @ [ malformed ]) ()));
  assert_failure_outcome "well-formed ninth signer overflows"
    (Live.evaluate canonical_compiled
       (claim_context ~signers:(eight_signers @ [ name stranger ]) ()));
  assert_failure_outcome "exact eight unrelated signers reject"
    (Live.evaluate canonical_compiled
       (claim_context ~signers:(List.init 8 (fun _ -> name stranger)) ()));
  let eight_outputs = List.init 8 (fun _ -> teaching_output beneficiary 1) in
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
          ~outputs:(List.init 8 (fun _ -> teaching_output stranger 1)) ()))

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
  List.iter
    (fun name -> assert_exact name (I.span (operation "beneficiary_signed")))
    [ "claim-beneficiary-signer"; "beneficiary_signed";
      "claim-beneficiary-signer-sum"; "claim-beneficiary-signer-threshold";
      "claim-signer-overflow" ];
  assert_exact "claim-output-loop" (I.span (operation "selected"));
  assert_exact "claim-output-projection-fused"
    (fused "credentials" "paid_lovelace");
  assert_exact "matches" (I.span (operation "matches"));
  assert_exact "paid-sum-fused" (fused "paid" "paid_lovelace");
  assert_exact "paid_enough" (I.span (operation "paid_enough"));
  assert_exact "claim-output-overflow"
    (fused "credentials" "paid_lovelace");
  assert_exact "unlocked" (I.span (operation "unlocked"));
  List.iter
    (fun name -> assert_exact name (I.span (operation "custodian_signed")))
    [ "cancel-custodian-signer"; "custodian_signed";
      "cancel-custodian-signer-sum"; "cancel-custodian-signer-threshold";
      "cancel-signer-overflow" ];
  assert_exact "claim-finish" (I.span (operation "require"));
  assert_exact "cancel-finish" (I.span (operation "cancel_selected"));
  assert_equal (expected_use_site_names ()) locations.use_site_names;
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
  assert_bool "pretty size ceiling with 25% headroom"
    (String.length artifact.uplc_text <= 333214);
  assert_bool "compact size ceiling with 25% headroom"
    (match artifact.uplc_compact_text with
     | Some value -> String.length value <= 163344
     | None -> false);
  assert_bool "source-map size ceiling with 25% headroom"
    (match artifact.source_map_v3 with
     | Some value -> String.length value <= 90220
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
    [ "credentials: credential' tx.outputs.address";
      "matches: credentials = datum.beneficiary";
      "selected: tx.outputs.value where matches";
      "paid: +/ selected";
      "paid_lovelace: lovelace' paid";
      "beneficiary_signed: datum.beneficiary in tx.signatories";
      "custodian_signed: datum.custodian in tx.signatories";
      "paid_enough: paid_lovelace >= datum.amount";
      "unlocked: tx.validity.from >= datum.deadline";
      "claim_ok: beneficiary_signed & unlocked & paid_enough";
      "claim_action: redeemer.action = \"" ^ claim_literal ^ "\"";
      "cancel_action: redeemer.action = \"" ^ cancel_literal ^ "\"";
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
  assert_error "KARD-E2450"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:(Z.of_int 9) ~signer_maximum:maximum ~specialization source);
  assert_error "KARD-E2450"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:(Z.of_int (-1)) ~specialization source);
  assert_error "KARD-E2450"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:(Z.of_int (-1)) ~signer_maximum:maximum ~specialization source);
  assert_error "KARD-E2450"
    (Live.lower_source ~path ~output_guard_id ~signer_guard_id
       ~output_maximum:maximum ~signer_maximum:(Z.of_int 9) ~specialization source);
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
    "pluc cost" >:: test_pluc_cost_when_available;
  ]

let () = run_test_tt_main suite
