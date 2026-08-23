open OUnit2
open Cabol_karda

module Live = Karda.Fc01_live
module S = Karda.Syntax
module T = Karda.Typed
module I = Karda.Array_ir
module R = Karda.Reference
module U = Cabol_uplc.Uplc_ast
module C = Cabol_cps.Cps_ast
module Eval = Cabol_backend.Eval_reference
module Types = Cabol_kernel.Types
module Credential = Cabol_kernel.Credential
module Value = Cabol_kernel.Value

let source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let path = "test/karda/fc01_live.karda"
let guard_id = "fc01-live-outputs"
let target_name = "fc01-live-target"
let wrong_name = "fc01-live-wrong"
let target = Types.Pub_key_hash.of_string target_name

let specialization =
  { Live.beneficiary = target; minimum = Z.of_int 5; deadline = Z.of_int 10 }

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
  match
    Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 8)
      ~specialization source
  with
  | Ok plan -> plan
  | Error error -> assert_failure (Live.string_of_error error)

let canonical_plan = build_plan ()

let canonical_compiled =
  match Live.compile canonical_plan with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Live.string_of_error error)

let contains ~needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  let rec loop index =
    if index + needle_length > haystack_length then false
    else if String.sub haystack index needle_length = needle then true
    else loop (index + 1)
  in
  needle_length = 0 || loop 0

let generated_name stable role index =
  let encode value =
    let encoded = Buffer.create (String.length value + 2) in
    String.iter
      (fun character ->
        Buffer.add_string encoded (Printf.sprintf "x%02x" (Char.code character)))
      value;
    Buffer.contents encoded
  in
  let prefix = "karda-fc01-live_" in
  let site =
    if String.length stable >= String.length prefix
       && String.sub stable 0 (String.length prefix) = prefix then
      String.sub stable (String.length prefix)
        (String.length stable - String.length prefix)
    else stable
  in
  "a4g_" ^ encode "karda-fc01-live" ^ "_" ^ encode site ^ "_"
  ^ encode role ^ "_" ^ string_of_int index

let generated_group stable named_roles =
  List.map (fun (role, index) -> generated_name stable role index) named_roles

(* The exact public use-site evidence of the live artifact, in evidence
   order. Regenerated when the fragment composition changed to read the
   deadline from the datum (2026-08-21): the datum bind walk appears at the
   [unlocked-datum] site, and the validity leg's standalone walk names appear
   at [unlocked]. *)
let expected_use_site_names () =
  let group = generated_group in
  List.concat
  [ 
      (* S1 ABI migration: the paid walk allocates through
         allocate_bounded_value_paid_names; these groups mirror its
         allocation order grouped by karda site (bounded route). *)
      group "karda-fc01-live_paid_enough"
        [ ("paid_outputs_list_k", 0); ("paid_outputs_list", 0) ];
      group "karda-fc01-live_paid-paid_lovelace"
        [ ("paid_sum_identity", 0) ];
      group "karda-fc01-live_paid_enough"
        [ ("paid_threshold_k", 0); ("paid_threshold_acc", 0); ("paid_threshold_result", 0); ("paid_threshold_ok", 0) ];
      group "karda-fc01-live_selected"
        [ ("paid_loop", 0); ("paid_loop_self", 0); ("paid_loop_xs", 0); ("paid_loop_acc", 0); ("paid_loop_seen", 0); ("paid_loop_null_k", 0); ("paid_loop_is_nil", 0) ];
      group "karda-fc01-live_selected"
        [ ("paid_loop_remaining", 0) ];
      group "karda-fc01-live_outputs-overflow"
        [ ("paid_overflow_bound_k", 0); ("paid_overflow_bound", 0) ];
      group "karda-fc01-live_selected"
        [ ("paid_loop_decrement_k", 0); ("paid_loop_remaining2", 0) ];
      group "karda-fc01-live_selected"
        [ ("paid_seen_init_k", 0); ("paid_seen_init", 0) ];
      group "karda-fc01-live_paid-paid_lovelace"
        [ ("paid_state_k", 0); ("paid_next_acc_k", 0); ("paid_next_acc", 0); ("paid_next_seen", 0) ];
      group "karda-fc01-live_selected"
        [ ("paid_loop_tail_k", 0); ("paid_loop_tail", 0) ];
      group "karda-fc01-live_projection-fused"
        [ ("paid_projection_head_k", 0); ("paid_projection_head", 0); ("paid_projection_txout_pair_k", 0); ("paid_projection_txout_pair", 0); ("paid_projection_txout_tag_k", 0); ("paid_projection_txout_tag", 0); ("paid_projection_txout_tag_ok_k", 0); ("paid_projection_txout_tag_ok", 0); ("paid_projection_txout_fields_k", 0); ("paid_projection_txout_fields", 0); ("paid_projection_addr_data_k", 0); ("paid_projection_addr_data", 0); ("paid_projection_after_addr_k", 0); ("paid_projection_after_addr", 0); ("paid_projection_value_data_k", 0); ("paid_projection_value_data", 0) ];
      (* S1 validation: the fail-closed tag checks add the txout/addr tag
         pairs and the cred_script (Constr 1) test after cred_tag_ok. *)
      group "karda-fc01-live_projection-fused"
        [ ("paid_projection_addr_pair_k", 0); ("paid_projection_addr_pair", 0); ("paid_projection_addr_tag_k", 0); ("paid_projection_addr_tag", 0); ("paid_projection_addr_tag_ok_k", 0); ("paid_projection_addr_tag_ok", 0); ("paid_projection_addr_fields_k", 0); ("paid_projection_addr_fields", 0); ("paid_projection_cred_data_k", 0); ("paid_projection_cred_data", 0); ("paid_projection_cred_pair_k", 0); ("paid_projection_cred_pair", 0); ("paid_projection_cred_tag_k", 0); ("paid_projection_cred_tag", 0) ];
      group "karda-fc01-live_matches"
        [ ("paid_cred_tag_ok_k", 0); ("paid_cred_tag_ok", 0); ("paid_cred_script_k", 0); ("paid_cred_script", 0) ];
      group "karda-fc01-live_projection-fused"
        [ ("paid_projection_cred_fields_k", 0); ("paid_projection_cred_fields", 0); ("paid_projection_pkh_data_k", 0); ("paid_projection_pkh_data", 0); ("paid_projection_pkh_k", 0); ("paid_projection_pkh", 0) ];
      group "karda-fc01-live_matches"
        [ ("paid_filter_equals_k", 0); ("paid_filter_matches", 0) ];
      group "karda-fc01-live_matches"
        [ ("paid_dup_loop", 0); ("paid_dup_self", 0); ("paid_dup_xs", 0); ("paid_dup_null_k", 0); ("paid_dup_nil", 0); ("paid_dup_head_k", 0); ("paid_dup_head", 0); ("paid_dup_eq_k", 0); ("paid_dup_eq", 0); ("paid_dup_tail_k", 0); ("paid_dup_tail", 0); ("paid_seen_cons_k", 0); ("paid_seen_cons", 0) ];
      group "karda-fc01-live_paid-paid_lovelace"
        [ ("paid_value_outer_k", 0); ("paid_value_outer", 0); ("paid_value_sym_loop", 0); ("paid_value_sym_self", 0); ("paid_value_sym_xs", 0); ("paid_value_sym_acc", 0); ("paid_value_sym_null_k", 0); ("paid_value_sym_nil", 0); ("paid_value_sym_head_k", 0); ("paid_value_sym_head", 0); ("paid_value_outer_tail_k", 0); ("paid_value_outer_tail", 0); ("paid_value_sym_data_k", 0); ("paid_value_sym_data", 0); ("paid_value_inner_map_k", 0); ("paid_value_inner_map", 0); ("paid_value_sym_k", 0); ("paid_value_sym", 0); ("paid_value_sym_ok_k", 0); ("paid_value_sym_ok", 0); ("paid_value_inner_k", 0); ("paid_value_inner", 0); ("paid_value_tn_loop", 0); ("paid_value_tn_self", 0); ("paid_value_tn_xs", 0); ("paid_value_tn_acc", 0); ("paid_value_tn_null_k", 0); ("paid_value_tn_nil", 0); ("paid_value_tn_head_k", 0); ("paid_value_tn_head", 0); ("paid_value_inner_tail_k", 0); ("paid_value_inner_tail", 0); ("paid_value_tn_data_k", 0); ("paid_value_tn_data", 0); ("paid_value_qty_data_k", 0); ("paid_value_qty_data", 0); ("paid_value_tn_k", 0); ("paid_value_tn", 0); ("paid_value_tn_ok_k", 0); ("paid_value_tn_ok", 0); ("paid_value_qty_k", 0); ("paid_value_qty", 0); ("paid_value_inner_add_k", 0); ("paid_value_inner_acc2", 0); ("paid_value_inner_resume_k", 0); ("paid_value_inner_total", 0); ("paid_value_outer_add_k", 0); ("paid_value_outer_acc2", 0); ("paid_value_total_k", 0); ("paid_value_total", 0); ("paid_sum_add_k", 0); ("paid_sum_acc2", 0) ];
      group "karda-fc01-live_unlocked-datum"
        [ ("datum_bind_ctx_uc_k", 2); ("datum_bind_ctx_pair", 2); ("datum_bind_ctx_snd_k", 2); ("datum_bind_ctx_fields", 2); ("datum_bind_si_tail1_k", 2); ("datum_bind_si_tail1", 2); ("datum_bind_si_tail2_k", 2); ("datum_bind_si_tail2", 2); ("datum_bind_si_k", 2); ("datum_bind_si", 2); ("datum_bind_si_uc_k", 2); ("datum_bind_si_pair", 2); ("datum_bind_si_snd_k", 2); ("datum_bind_si_fields", 2); ("datum_bind_maybe_tail_k", 2); ("datum_bind_maybe_tail", 2); ("datum_bind_maybe_k", 2); ("datum_bind_maybe", 2); ("datum_bind_maybe_uc_k", 2); ("datum_bind_maybe_pair", 2); ("datum_bind_maybe_snd_k", 2); ("datum_bind_maybe_fields", 2);
         (* Regenerated 2026-08-23: with_datum_field now branches on the
            Maybe tag (fail closed on no-inline-datum outputs), adding these
            four evidence names at the datum-bind site. *)
         ("datum_bind_maybe_tag_k", 2); ("datum_bind_maybe_tag", 2);
         ("datum_bind_maybe_is_nothing_k", 2);
         ("datum_bind_maybe_is_nothing", 2); ("datum_bind_datum_k", 2); ("datum_bind_datum", 2); ("datum_bind_datum_uc_k", 2); ("datum_bind_datum_pair", 2); ("datum_bind_datum_snd_k", 2); ("datum_bind_datum_fields", 2); ("datum_bind_field_list_k", 2); ("datum_bind_field_list", 2); ("datum_bind_field_data_k", 2); ("datum_bind_field_data", 2); ("datum_bind_value_k", 2); ("datum_field_value", 2); ("context_tail_k", 2); ("context_tail", 2); ("context_tail_k", 1); ("context_tail", 1) ];
      group "karda-fc01-live_unlocked"
        [ ("validity_at7_k", 0); ("validity_at7", 0); ("validity_range_k", 0); ("validity_range", 0); ("validity_range_unconstr_k", 0); ("validity_range_pair", 0); ("validity_range_tag_k", 0); ("validity_range_tag", 0); ("validity_range_tag_equals_k", 0); ("validity_range_tag_equals", 0); ("validity_range_fields_k", 0); ("validity_range_fields", 0); ("validity_lower_data_k", 0); ("validity_lower_k", 0); ("validity_compare_k", 0); ("context_unconstr_k", 0); ("context_pair", 0); ("context_snd_k", 0); ("context_fields", 0); ("txinfo_head_k", 0); ("txinfo", 0); ("txinfo_unconstr_k", 0); ("txinfo_pair", 0); ("txinfo_snd_k", 0); ("txinfo_fields", 0); ("context_tail_k", 7); ("context_tail", 7); ("context_tail_k", 6); ("context_tail", 6); ("context_tail_k", 5); ("context_tail", 5); ("context_tail_k", 4); ("context_tail", 4); ("context_tail_k", 3); ("context_tail", 3); ("context_tail_k", 2); ("context_tail", 2); ("context_tail_k", 1); ("context_tail", 1); ("context_tag_k", 0); ("context_tag", 0); ("context_tag_equals_k", 0); ("context_tag_equals", 0); ("txinfo_tag_k", 0); ("txinfo_tag", 0); ("txinfo_tag_equals_k", 0); ("txinfo_tag_equals", 0); ("shape_txinfo_tail_k", 16); ("shape_txinfo_tail", 16); ("shape_txinfo_tail_k", 15); ("shape_txinfo_tail", 15); ("shape_txinfo_tail_k", 14); ("shape_txinfo_tail", 14); ("shape_txinfo_tail_k", 13); ("shape_txinfo_tail", 13); ("shape_txinfo_tail_k", 12); ("shape_txinfo_tail", 12); ("shape_txinfo_tail_k", 11); ("shape_txinfo_tail", 11); ("shape_txinfo_tail_k", 10); ("shape_txinfo_tail", 10); ("shape_txinfo_tail_k", 9); ("shape_txinfo_tail", 9); ("shape_txinfo_tail_k", 8); ("shape_txinfo_tail", 8); ("shape_txinfo_tail_k", 7); ("shape_txinfo_tail", 7); ("shape_txinfo_tail_k", 6); ("shape_txinfo_tail", 6); ("shape_txinfo_tail_k", 5); ("shape_txinfo_tail", 5); ("shape_txinfo_tail_k", 4); ("shape_txinfo_tail", 4); ("shape_txinfo_tail_k", 3); ("shape_txinfo_tail", 3); ("shape_txinfo_tail_k", 2); ("shape_txinfo_tail", 2); ("shape_txinfo_tail_k", 1); ("shape_txinfo_tail", 1); ("shape_txinfo_null_k", 0); ("shape_txinfo_is_null", 0); ("shape_script_context_tail_k", 3); ("shape_script_context_tail", 3); ("shape_script_context_tail_k", 2); ("shape_script_context_tail", 2); ("shape_script_context_tail_k", 1); ("shape_script_context_tail", 1); ("shape_script_context_null_k", 0); ("shape_script_context_is_null", 0) ];
      group "karda-fc01-live_projection-fused"
        [ ("context_unconstr_k", 0); ("context_pair", 0); ("context_tag_k", 0); ("context_tag", 0); ("context_tag_equals_k", 0); ("context_tag_equals", 0); ("context_fields_k", 0); ("context_fields", 0); ("shape_script_context_tail_k", 1); ("shape_script_context_tail", 1); ("shape_script_context_tail_k", 2); ("shape_script_context_tail", 2); ("shape_script_context_tail_k", 3); ("shape_script_context_tail", 3); ("shape_script_context_null_k", 0); ("shape_script_context_is_null", 0); ("txinfo_head_k", 0); ("txinfo", 0); ("redeemer_head_k", 0); ("redeemer", 0); ("txinfo_unconstr_k", 0); ("txinfo_pair", 0); ("txinfo_tag_k", 0); ("txinfo_tag", 0); ("txinfo_tag_equals_k", 0); ("txinfo_tag_equals", 0); ("txinfo_fields_k", 0); ("txinfo_fields", 0); ("shape_txinfo_tail_k", 1); ("shape_txinfo_tail", 1); ("shape_txinfo_tail_k", 2); ("shape_txinfo_tail", 2); ("shape_txinfo_tail_k", 3); ("shape_txinfo_tail", 3); ("shape_txinfo_tail_k", 4); ("shape_txinfo_tail", 4); ("shape_txinfo_tail_k", 5); ("shape_txinfo_tail", 5); ("shape_txinfo_tail_k", 6); ("shape_txinfo_tail", 6); ("shape_txinfo_tail_k", 7); ("shape_txinfo_tail", 7); ("shape_txinfo_tail_k", 8); ("shape_txinfo_tail", 8); ("shape_txinfo_tail_k", 9); ("shape_txinfo_tail", 9); ("shape_txinfo_tail_k", 10); ("shape_txinfo_tail", 10); ("shape_txinfo_tail_k", 11); ("shape_txinfo_tail", 11); ("shape_txinfo_tail_k", 12); ("shape_txinfo_tail", 12); ("shape_txinfo_tail_k", 13); ("shape_txinfo_tail", 13); ("shape_txinfo_tail_k", 14); ("shape_txinfo_tail", 14); ("shape_txinfo_tail_k", 15); ("shape_txinfo_tail", 15); ("shape_txinfo_tail_k", 16); ("shape_txinfo_tail", 16); ("shape_txinfo_null_k", 0); ("shape_txinfo_is_null", 0); ("outputs_head_k", 0); ("outputs", 0); ("valid_range_head_k", 0); ("valid_range", 0); ("signatories_head_k", 0); ("signatories", 0) ];
  ]

let rec has_prim operation = function
  | C.TPrimApp (candidate, arguments, _) ->
      candidate = operation || List.exists (has_prim operation) arguments
  | C.TValue _ | C.TVar _ | C.TError _ -> false
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      has_prim operation value || has_prim operation body
  | C.TApp (function_term, arguments) ->
      has_prim operation function_term
      || List.exists (has_prim operation) arguments
  | C.TContApp (_, arguments) -> List.exists (has_prim operation) arguments
  | C.TIf (condition, when_true, when_false) ->
      has_prim operation condition || has_prim operation when_true
      || has_prim operation when_false
  | C.TSelect (term, _) | C.THalt term -> has_prim operation term

let rec has_any_if = function
  | C.TIf _ -> true
  | C.TValue _ | C.TVar _ | C.TError _ -> false
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      has_any_if value || has_any_if body
  | C.TApp (function_term, arguments) ->
      has_any_if function_term || List.exists has_any_if arguments
  | C.TContApp (_, arguments) | C.TPrimApp (_, arguments, _) ->
      List.exists has_any_if arguments
  | C.TSelect (term, _) | C.THalt term -> has_any_if term

let span_loc ~path (span : S.span) =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let dynamic_bound plan =
  match I.operations (Live.array_plan plan) with
  | credentials :: _ ->
      (match I.typ credentials with
       | T.Option_array
           (_, { T.axis = T.Output;
                bound = T.Dynamic { guard_id; source; maximum } }) ->
           (guard_id, source, maximum)
       | _ -> assert_failure "credentials did not retain a dynamic Output bound")
  | [] -> assert_failure "live plan has no operations"

let test_plan_is_canonical _ctx =
  let plan = build_plan () in
  assert_equal [ "credentials"; "matches"; "selected"; "paid";
                 "paid_lovelace"; "paid_enough"; "unlocked"; "claim_ok";
                 "require" ]
    (List.map
       (fun operation ->
         match I.node operation with
         | I.Let (name, _) -> name
         | I.Require _ -> "require"
         | _ -> "unexpected")
       (I.operations (Live.array_plan plan)));
  assert_equal (guard_id, "tx.outputs length", Z.of_int 8)
    (dynamic_bound plan);
  assert_equal specialization (Live.specialization plan);
  assert_equal source (Live.source plan);
  assert_equal path (Live.path plan);
  assert_equal (Some (Z.of_int 8)) (Live.maximum plan);
  assert_equal (Ok ()) (Karda.Fc01.validate_plan (Live.array_plan plan))

let host_address name =
  Credential.make
    ~payment:(Credential.payment_pubkey (Types.Pub_key_hash.of_string name)) ()

let host_environment ?(datum_deadline = 10) outputs lower =
  let bound =
    T.Dynamic { guard_id; source = "tx.outputs length"; maximum = Z.of_int 8 }
  in
  let addresses = List.map (fun (name, _) -> R.Address (host_address name)) outputs in
  let values =
    List.map
      (fun (_, amount) ->
        R.Value (Value.of_lovelace (Types.Lovelace.of_z (Z.of_int amount))))
      outputs
  in
  match R.bounded_array ~element:T.Address ~axis:T.Output ~bound addresses,
        R.bounded_array ~element:T.Value ~axis:T.Output ~bound values with
  | Error error, _ | _, Error error -> Error error
  | Ok address_array, Ok value_array ->
      R.of_bindings
        [ ([ "tx"; "outputs"; "address" ], address_array);
          ([ "tx"; "outputs"; "value" ], value_array);
          ([ "datum"; "beneficiary" ], R.scalar_payment_key_hash target);
          ([ "datum"; "amount" ],
           R.scalar_lovelace (Types.Lovelace.of_z (Z.of_int 5)));
          ([ "datum"; "deadline" ],
           R.scalar_posix_time (Types.Posix_time.of_z (Z.of_int datum_deadline)));
          ([ "tx"; "validity"; "from" ],
           R.scalar_posix_time (Types.Posix_time.of_z (Z.of_int lower))) ]

let reference_decision ?datum_deadline plan outputs lower =
  match host_environment ?datum_deadline outputs lower with
  | Error _ -> false
  | Ok environment ->
      (match R.eval_checked_program_result environment (Live.checked_program plan) with
       | Error _ -> false
       | Ok result ->
           (match result.R.decision with
            | R.Accepted -> true
            | R.Rejected _ -> false))

let array_ir_decision plan outputs lower =
  match host_environment outputs lower with
  | Error _ -> false
  | Ok environment ->
      (match I.evaluate environment (Live.array_plan plan) with
       | Error _ -> false
       | Ok result ->
           (match result.R.decision with
            | R.Accepted -> true
            | R.Rejected _ -> false))

(* The datum the live residual reads: [Constr 0 [B beneficiary; I amount; I
   deadline]] with the specialization's values, matching what the source's
   [datum.beneficiary / datum.amount / datum.deadline] legs describe. *)
let specialization_datum ?(beneficiary = target_name) ?(amount = 5)
    ?(deadline = 10) () =
  U.Constr
    (Z.zero,
     [ U.B (Bytes.of_string beneficiary); U.I (Z.of_int amount);
       U.I (Z.of_int deadline) ])

let data_context ?(validity = None) ?(datum = None) outputs lower =
  let empty = U.DataList [] in
  let output_data =
    U.DataList
      (List.map
         (fun (name, amount) ->
           Cabol_kernel.Sc_fixture.data_teaching_txout ~address:name
             ~lovelace:amount ())
         outputs)
  in
  let valid =
    match validity with
    | Some value -> value
    | None -> Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower ()
  in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; output_data; U.I Z.zero; empty; empty; empty; valid;
         empty; empty; empty; empty; empty; empty; empty; empty ])
  in
  (* ScriptInfo Spending with a Just datum: since the 2026-08-21 fix the
     residual reads the deadline from the datum, so every evaluation context
     must carry one. *)
  let locked_datum =
    match datum with Some value -> value | None -> specialization_datum ()
  in
  let script_info =
    U.Constr
      (Z.one,
       [ U.Constr (Z.zero, [ U.B (Bytes.of_string "s02-fixture"); U.I Z.zero ]);
         U.Constr (Z.zero, [ locked_datum ]) ])
  in
  U.Constr (Z.zero, [ txinfo; U.I Z.zero; script_info ])

let accepted outcome = Eval.is_unit_success outcome

let rec pluc_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "(Constr %s [%s])" (Z.to_string tag)
        (String.concat ", " (List.map pluc_data fields))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (key, value) ->
                Printf.sprintf "(%s, %s)" (pluc_data key) (pluc_data value))
              pairs))
  | U.DataList values -> "List [" ^ String.concat ", " (List.map pluc_data values) ^ "]"
  | U.I value -> "I " ^ Z.to_string value
  | U.B bytes -> "B #" ^ Cabol_uplc.Uplc_pp.hex_of_bytes bytes

let test_live_evaluation_matrix _ctx =
  let plan = canonical_plan in
  let compiled = canonical_compiled in
  let fingerprint = (Live.artifact compiled).build_fingerprint in
  let cases =
    [ ("split target outputs", [ (target_name, 2); (target_name, 3) ], 10, true);
      ("target below minimum", [ (target_name, 2); (target_name, 2) ], 10, false);
      ("only wrong recipient", [ (wrong_name, 99) ], 10, false);
      ("valid payment too early", [ (target_name, 5) ], 9, false);
      ("deadline equality", [ (target_name, 5) ], 10, true);
      ("empty outputs", [], 10, false);
      ("exactly eight outputs", (target_name, 2) :: (target_name, 3) ::
        List.init 6 (fun _ -> (wrong_name, 0)), 10, true);
      ("ninth output overflows before projection",
       (target_name, 2) :: (target_name, 3) ::
       List.init 6 (fun _ -> (wrong_name, 0)) @ [ (target_name, 1) ], 10, false) ]
  in
  List.iter
    (fun (label, outputs, lower, expected) ->
      let reference = reference_decision plan outputs lower in
      let array_ir = array_ir_decision plan outputs lower in
      let live = Live.evaluate compiled (data_context outputs lower) in
      assert_equal ~msg:(label ^ " Reference/Array_ir") reference array_ir;
      assert_equal ~msg:(label ^ " three-way") expected reference;
      assert_equal ~msg:(label ^ " Eval_reference") expected (accepted live);
      assert_equal ~msg:(label ^ " fingerprint") fingerprint
        (Live.artifact compiled).build_fingerprint)
    cases

let test_live_rejects_wrong_validity_tag _ctx =
  let malformed_validity =
    U.Constr (Z.one, [ U.I (Z.of_int 10); U.I (Z.of_int 1_000_010) ])
  in
  let outcome =
    Live.evaluate canonical_compiled
      (data_context ~validity:(Some malformed_validity)
         [ (target_name, 5) ] 10)
  in
  assert_bool "FC01 live rejects tag-1 teaching validRange"
    (Eval.is_failure outcome)

(** The honesty case the 2026-08-21 review flagged: the artifact enforces
    the DATUM's deadline, never the CLI [--deadline]. The specialization
    says deadline=10; both cases below are decided by the datum alone and
    each is the opposite of what the old baked-deadline artifact would have
    done. The reference evaluator (the source's own semantics) agrees in
    both directions. *)
let test_live_deadline_comes_from_the_datum _ctx =
  let paid = [ (target_name, 5) ] in
  let live datum validity =
    Live.evaluate canonical_compiled
      (data_context
         ~datum:(Some (specialization_datum ~deadline:datum ()))
         paid validity)
  in
  (* Datum 8, validity 9: the baked CLI deadline (10) would have rejected
     9 < 10; the datum accepts 9 >= 8. *)
  assert_bool "datum deadline 8 accepts at validity 9 (CLI said 10)"
    (accepted (live 8 9));
  assert_bool "reference agrees: datum 8 accepts at validity 9"
    (reference_decision ~datum_deadline:8 canonical_plan paid 9);
  (* Datum 12, validity 11: the baked CLI deadline (10) would have accepted
     11 >= 10; the datum rejects 11 < 12. *)
  assert_bool "datum deadline 12 rejects at validity 11 (CLI said 10)"
    (not (accepted (live 12 11)));
  assert_bool "reference agrees: datum 12 rejects at validity 11"
    (not (reference_decision ~datum_deadline:12 canonical_plan paid 11));
  (* A Spending context with NO datum fails closed: there is no deadline to
     compare against, so nothing is accepted by accident. *)
  let no_datum_context =
    let empty = U.DataList [] in
    U.Constr
      (Z.zero,
       [ U.Constr
           (Z.zero,
            [ empty; empty;
               U.DataList
                 [ Cabol_kernel.Sc_fixture.data_teaching_txout
                     ~address:target_name ~lovelace:5 () ];
               U.I Z.zero; empty; empty; empty;
               Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:10 ();
               empty; empty; empty; empty; empty; empty; empty; empty ]);
         U.I Z.zero;
         Cabol_kernel.Sc_fixture.data_script_info_spending_no_datum
           ~tx_id:"s02-fixture" ~index:0 ])
  in
  assert_bool "no-datum context fails closed"
    (not (accepted (Live.evaluate canonical_compiled no_datum_context)))

(** The compile-time cross-validation in the positive direction: the
    canonical specialization satisfies its own compiled artifact. *)
let test_live_specialization_probe _ctx =
  assert_bool "canonical specialization satisfies its compiled artifact"
    (accepted (Live.evaluate canonical_compiled
                 (data_context [ (target_name, 5) ] 10)))

(** The cross-validation guard itself, exercised for real: the artifact
    compiled from the canonical specialization is validated against plans
    whose stated specialization differs in exactly one BAKED value, and each
    mismatch must be the located KARD-E2429 refusal. A deadline-only
    difference must NOT refuse: the deadline is read from the datum, not
    baked, so the probe follows it. This is the negative path review asked
    for -- without it the guard was a self-consistency tautology that no
    test ever saw fire. *)
let test_live_specialization_probe_refusal _ctx =
  let artifact = Live.artifact canonical_compiled in
  let validate mutated =
    match
      Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 8)
        ~specialization:mutated source
    with
    | Error error -> Error (Live.string_of_error error)
    | Ok plan -> (
        match Live.cross_validate_specialization plan artifact with
        | Error error -> Error (Live.string_of_error error)
        | Ok () -> Ok ())
  in
  let stranger = Types.Pub_key_hash.of_string "fc01-live-stranger" in
  (* Different beneficiary: the probe pays a stranger the artifact's baked
     paid leg does not collect for. *)
  (match validate { specialization with Live.beneficiary = stranger } with
   | Error message ->
       assert_bool ("beneficiary mismatch refused: " ^ message)
         (contains ~needle:"KARD-E2429" message
          && contains ~needle:"line " message
          && contains ~needle:"probe" message)
   | Ok () -> assert_failure "beneficiary mismatch must be refused");
  (* Lower minimum: the probe pays less than the baked threshold. *)
  (match validate { specialization with Live.minimum = Z.of_int 4 } with
   | Error message ->
       assert_bool ("minimum mismatch refused: " ^ message)
         (contains ~needle:"KARD-E2429" message)
   | Ok () -> assert_failure "minimum mismatch must be refused");
  (* Higher minimum would still satisfy the baked >= 5, so it is accepted:
    the guard refuses contradictions, not every difference. *)
  (match validate { specialization with Live.minimum = Z.of_int 6 } with
   | Ok () -> ()
   | Error message ->
       assert_failure ("higher minimum is still satisfied: " ^ message));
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

let test_artifact_metadata_and_structure _ctx =
  let plan = canonical_plan in
  let compiled = canonical_compiled in
  let artifact = Live.artifact compiled in
  let input = Live.input compiled in
  let cps = Live.cps_program compiled in
  assert_equal "karda" input.Cabol_backend.Backend_input.language_id;
  assert_equal "0.0.0" input.language_version;
  assert_equal [ "ctx" ] cps.params;
  assert_equal Cabol_backend.Backend_input.No_fields input.field_strategy;
  assert_equal (Some Cabol_kernel.Script_context.Spending) input.purpose;
  assert_equal [ { Cabol_backend.Backend_input.path; content = Some source } ]
    input.source_files;
  (match input.source_map_locs with
   | None -> assert_failure "missing source map locations"
   | Some locations ->
       let expected_sites =
         [ ("selected", I.span (match I.operations (Live.array_plan plan) with
                                  _ :: _ :: selected :: _ -> selected
                                | _ -> assert_failure "selected missing"));
           ("matches", I.span (match I.operations (Live.array_plan plan) with
                                 _ :: matches :: _ -> matches
                               | _ -> assert_failure "matches missing"));
           ("paid_enough", I.span (match I.operations (Live.array_plan plan) with
                                    _ :: _ :: _ :: _ :: _ :: paid_enough :: _ ->
                                      paid_enough
                                  | _ -> assert_failure "paid_enough missing"));
           ("unlocked", I.span (match I.operations (Live.array_plan plan) with
                                  _ :: _ :: _ :: _ :: _ :: _ :: unlocked :: _ ->
                                    unlocked
                                | _ -> assert_failure "unlocked missing"));
           ("require", I.span (match List.rev (I.operations (Live.array_plan plan)) with
                                 terminal :: _ -> terminal
                               | [] -> assert_failure "require missing")) ]
       in
       List.iter
         (fun (name, span) ->
           assert_equal ~msg:(name ^ " exact site location")
             (Some (span_loc ~path span)) (List.assoc_opt name locations.loc_map))
         expected_sites;
       (match I.operations (Live.array_plan plan) with
        | credentials :: _ :: _ :: paid :: paid_lovelace :: _ ->
            let projection_span =
              { S.start_pos = (I.span credentials).start_pos;
                end_pos = (I.span paid_lovelace).end_pos }
            in
            let sum_span =
              { S.start_pos = (I.span paid).start_pos;
                end_pos = (I.span paid_lovelace).end_pos }
            in
            List.iter
              (fun (name, span) ->
                assert_equal ~msg:(name ^ " fused exact site location")
                  (Some (span_loc ~path span))
                  (List.assoc_opt name locations.loc_map))
              [ ("projection-fused", projection_span);
                ("outputs-overflow", projection_span);
                ("paid-paid_lovelace", sum_span) ]
        | _ -> assert_failure "fused source spans missing");
       assert_bool "fused projection site present"
         (Option.is_some (List.assoc_opt "projection-fused" locations.loc_map));
       assert_bool "fused sum site present"
         (Option.is_some (List.assoc_opt "paid-paid_lovelace" locations.loc_map));
       assert_bool "overflow site present"
         (Option.is_some (List.assoc_opt "outputs-overflow" locations.loc_map));
       assert_bool "nonempty source mappings" (locations.loc_map <> []);
       assert_equal
         ~printer:(fun names -> String.concat "\n" names)
         (expected_use_site_names ()) locations.use_site_names;
       let retired_names =
         List.map
           (fun role ->
             generated_name "karda-fc01-live_unlocked" role 0)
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
       assert_equal (List.map fst locations.use_locs) locations.use_site_names);
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual)
    artifact.residual_mode;
  assert_bool "pretty UPLC is nonempty" (String.length artifact.uplc_text > 0);
  assert_bool "compact UPLC is nonempty"
    (match artifact.uplc_compact_text with Some text -> text <> "" | None -> false);
  assert_bool "source map is nonempty"
    (match artifact.source_map_v3 with Some map -> map <> "" | None -> false);
  List.iter
    (fun primitive ->
      assert_bool "CPS live primitive present"
        (has_prim primitive cps.body))
    [ C.PUnConstrData; C.PUnListData; C.PUnBData; C.PUnIData; C.PHeadList;
      C.PTailList; C.PNullList; C.PEqualsByteString; C.PAdd; C.PSub; C.PLte ];
  assert_bool "CPS live If present" (has_any_if cps.body);
  let cps_text = Cabol_cps.Cps_pp.program_to_string cps in
  assert_bool "no CPS TSelect" (not (contains ~needle:"TSelect" cps_text));
  assert_bool "no CPS PListLength" (not (contains ~needle:"listLength" cps_text));
  List.iter
    (fun primitive ->
      assert_bool ("live primitive " ^ primitive)
        (contains ~needle:primitive artifact.uplc_text))
    [ "unConstrData"; "unListData"; "unBData"; "unIData"; "headList";
      "tailList"; "nullList"; "equalsByteString"; "addInteger";
      "subtractInteger"; "lessThanEqualsInteger"; "ifThenElse" ];
  assert_bool "non-specialization wrong recipient is absent"
    (not (contains ~needle:wrong_name artifact.uplc_text));
  Printf.printf
    "FC01-LIVE-BASELINE pretty=%d compact=%d source-map=%d fingerprint=%s flat/double-cbor=unavailable (no lane serializer)\n%!"
    (String.length artifact.uplc_text)
    (match artifact.uplc_compact_text with Some text -> String.length text | None -> 0)
    (match artifact.source_map_v3 with Some map -> String.length map | None -> 0)
    artifact.build_fingerprint;
  (* Ceilings rebased after the 2026-08-21 datum-read fix and again for
     the S1 ABI migration (the real-shape paid walk: Address/credential
     layers, Map Value decode, byte-identical-output dedup). New
     baselines: pretty 143115, compact 68339, source map 39329. *)
  assert_bool "pretty size ceiling with 25% headroom"
    (String.length artifact.uplc_text <= 178_894);
  assert_bool "compact size ceiling with 25% headroom"
    (match artifact.uplc_compact_text with Some text -> String.length text <= 85_424 | None -> false);
  assert_bool "source map size ceiling with 25% headroom"
    (match artifact.source_map_v3 with Some map -> String.length map <= 49_162 | None -> false)

let test_invalid_inputs_and_forged_plan _ctx =
  assert_error "KARD-E2420"
    (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int (-1))
       ~specialization source);
  let maximum_nine =
    assert_ok "author maximum 9"
      (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 9)
         ~specialization source)
  in
  assert_equal (Some (Z.of_int 9)) (Live.maximum maximum_nine);
  assert_error "KARD-E2424"
    (Live.lower_source ~path ~guard_id ~maximum:(Z.shift_left Z.one 1000)
       ~specialization source);
  assert_error "KARD-E2421"
    (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 8)
       ~specialization:{ specialization with minimum = Z.neg Z.one } source);
  let huge = Z.shift_left Z.one 1000 in
  assert_error "KARD-E2424"
    (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 8)
       ~specialization:{ specialization with deadline = huge } source);
  assert_error "KARD-E2000"
    (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 8)
       ~specialization "not canonical Karda");
  let plan = build_plan () in
  (match I.operations (Live.array_plan plan) with
   | credentials :: matches :: selected :: paid :: paid_lovelace :: paid_enough
     :: unlocked :: claim_ok :: terminal :: [] ->
       let forged =
         I.For_testing.make_plan ~root:terminal
           ~operations:[ credentials; matches; selected; paid; paid_lovelace;
                         unlocked; paid_enough; claim_ok; terminal ]
           ~checked:(I.checked_program (Live.array_plan plan))
       in
       assert_error "KARD-E2400" (Karda.Fc01.validate_plan forged)
   | _ -> assert_failure "canonical operation seam changed")

let test_author_maximum_nine _ctx =
  let plan =
    assert_ok "lower maximum 9"
      (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 9)
         ~specialization source)
  in
  assert_equal (Some (Z.of_int 9)) (Live.maximum plan);
  let compiled = compile_or_backend_residual plan in
  let nine =
    (target_name, 2) :: (target_name, 3)
    :: List.init 6 (fun _ -> (wrong_name, 0))
    @ [ (target_name, 1) ]
  in
  assert_bool "9th matching output succeeds at maximum 9"
    (accepted (Live.evaluate compiled (data_context nine 10)))

let test_deterministic_artifact _ctx =
  let first_plan = build_plan () in
  let second_plan = build_plan () in
  let compile plan =
    match Live.compile plan with
    | Ok compiled -> compiled
    | Error error -> assert_failure (Live.string_of_error error)
  in
  let first = Live.artifact (compile first_plan) in
  let second = Live.artifact (compile second_plan) in
  assert_equal first.uplc_text second.uplc_text;
  assert_equal first.uplc_compact_text second.uplc_compact_text;
  assert_equal first.source_map_v3 second.source_map_v3;
  assert_equal first.build_fingerprint second.build_fingerprint

let test_pluc_cost_when_available _ctx =
  let compiled = canonical_compiled in
  let artifact = Live.artifact compiled in
  let accepting_data = data_context [ (target_name, 2); (target_name, 3) ] 10 in
  if Array_core.pluc_on_path () then
    let apply = "(con data " ^ pluc_data accepting_data ^ ")" in
    (match
       Array_core.pluc_cost_of_uplc ~apply
         artifact.uplc_text
     with
     | Error error ->
         let uplc_file = Filename.temp_file "fc01_live_" ".uplc" in
         let out_file = Filename.temp_file "fc01_live_" ".out" in
         let channel = open_out uplc_file in
         output_string channel artifact.uplc_text;
         close_out channel;
         let command =
           Printf.sprintf "pluc --costs-stdout --arg %s %s > %s 2>&1"
             (Filename.quote apply) (Filename.quote uplc_file)
             (Filename.quote out_file)
         in
         ignore (Sys.command command);
         let diagnostic =
           let input = open_in out_file in
           let length = in_channel_length input in
           let text = really_input_string input length in
           close_in input;
           text
         in
         Sys.remove uplc_file;
         Sys.remove out_file;
         assert_failure
           ("pluc 0.2.0 cost: " ^ error ^ " / " ^ diagnostic ^ " / apply=" ^ apply)
     | Ok { Array_core.cpu = Some cpu; mem = Some memory } ->
         assert_bool "provisional pluc units CPU positive" (cpu > 0);
         assert_bool "provisional pluc units memory positive" (memory > 0);
         Printf.printf
           "FC01-LIVE-COST pluc 0.2.0/detected version; provisional pluc units cpu=%d memory=%d; Plutus Core 1.1.0; Plutus V3 spending teaching fixture; execution input=teaching ScriptContext Data\n%!"
           cpu memory
     | Ok _ -> assert_failure "pluc returned incomplete cost")
  else
    Printf.printf
      "FC01-LIVE-COST unavailable: pluc not on PATH; label=pluc 0.2.0/detected version; provisional pluc units; Plutus Core 1.1.0; Plutus V3 spending teaching fixture; execution input=teaching ScriptContext Data\n%!"

let suite =
  "fc01 live" >::: [
    "canonical plan" >:: test_plan_is_canonical;
    "live evaluation matrix" >:: test_live_evaluation_matrix;
    "deadline comes from the datum, not the CLI" >::
      test_live_deadline_comes_from_the_datum;
    "specialization probe accepts the compiled artifact" >::
      test_live_specialization_probe;
    "specialization probe refuses mismatched baked values (KARD-E2429)" >::
      test_live_specialization_probe_refusal;
    "wrong validity tag rejects" >:: test_live_rejects_wrong_validity_tag;
    "artifact metadata and structure" >:: test_artifact_metadata_and_structure;
    "invalid inputs and forged plan" >:: test_invalid_inputs_and_forged_plan;
    "author maximum 9" >:: test_author_maximum_nine;
    "deterministic artifact" >:: test_deterministic_artifact;
    "pluc cost" >:: test_pluc_cost_when_available;
  ]

let () = run_test_tt_main suite
