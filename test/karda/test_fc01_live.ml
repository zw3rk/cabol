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
  "credentials: credential' tx.outputs.address\n\
   matches: credentials = datum.beneficiary\n\
   selected: tx.outputs.value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum.amount\n\
   unlocked: tx.validity.from >= datum.deadline\n\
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

let roles names = List.map (fun name -> name, 0) names

let alternating base indices =
  List.concat
    (List.map
       (fun index -> [ base ^ "_k", index; base, index ]) indices)

let expected_use_site_names () =
  let group stable names =
    List.map (fun (role, index) -> generated_name stable role index) names
  in
  List.concat
    [ group "karda-fc01-live_projection-fused"
        (roles [ "paid_outputs_list_k"; "paid_outputs_list" ]);
      group "karda-fc01-live_paid-paid_lovelace" (roles [ "paid_sum_identity" ]);
      group "karda-fc01-live_paid_enough"
        (roles [ "paid_threshold_k"; "paid_threshold_acc";
                 "paid_threshold_result"; "paid_threshold_ok" ]);
      group "karda-fc01-live_selected"
        (roles [ "paid_loop"; "paid_loop_self"; "paid_loop_xs";
                 "paid_loop_acc"; "paid_loop_remaining";
                 "paid_loop_null_k"; "paid_loop_is_nil" ]);
      group "karda-fc01-live_outputs-overflow"
        (roles [ "paid_overflow_bound_k"; "paid_overflow_bound_result" ]);
      group "karda-fc01-live_selected"
        (roles [ "paid_loop_decrement_k"; "paid_loop_remaining2" ]);
      group "karda-fc01-live_paid-paid_lovelace"
        (roles [ "paid_sum_next_acc_k"; "paid_sum_next_acc" ]);
      group "karda-fc01-live_selected"
        (roles [ "paid_loop_tail_k"; "paid_loop_tail" ]);
      group "karda-fc01-live_projection-fused"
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
      group "karda-fc01-live_matches"
        (roles [ "paid_filter_equals_k"; "paid_filter_matches" ]);
      group "karda-fc01-live_paid-paid_lovelace"
        (roles [ "paid_sum_add_k"; "paid_sum_acc2" ]);
      group "karda-fc01-live_unlocked"
        (roles [ "validity_range_unconstr_k"; "validity_range_pair";
                 "validity_range_tag_k"; "validity_range_tag";
                 "validity_range_tag_equals_k"; "validity_range_tag_equals";
                 "validity_range_fields_k"; "validity_range_fields";
                 "validity_lower_data_k"; "validity_lower_k";
                 "validity_compare_k" ]);
      group "karda-fc01-live_projection-fused"
        (roles [ "context_unconstr_k"; "context_pair"; "context_tag_k";
                 "context_tag"; "context_tag_equals_k"; "context_tag_equals";
                 "context_fields_k"; "context_fields" ]
         @ alternating "shape_script_context_tail" [ 1; 2; 3 ]
         @ roles [ "shape_script_context_null_k"; "shape_script_context_is_null" ]
         @ roles [ "txinfo_head_k"; "txinfo"; "redeemer_head_k"; "redeemer";
                   "txinfo_unconstr_k"; "txinfo_pair"; "txinfo_tag_k";
                   "txinfo_tag"; "txinfo_tag_equals_k"; "txinfo_tag_equals";
                   "txinfo_fields_k"; "txinfo_fields" ]
         @ alternating "shape_txinfo_tail"
             [ 1; 2; 3; 4; 5; 6; 7; 8; 9; 10; 11; 12; 13; 14; 15; 16 ]
         @ roles [ "shape_txinfo_null_k"; "shape_txinfo_is_null" ]
         @ roles [ "outputs_head_k"; "outputs"; "valid_range_head_k";
                   "valid_range"; "signatories_head_k"; "signatories" ]) ]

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
  assert_equal (Z.of_int 8) (Live.maximum plan);
  assert_equal (Ok ()) (Karda.Fc01.validate_plan (Live.array_plan plan))

let host_address name =
  Credential.make
    ~payment:(Credential.payment_pubkey (Types.Pub_key_hash.of_string name)) ()

let host_environment outputs lower =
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
           R.scalar_posix_time (Types.Posix_time.of_z (Z.of_int 10)));
          ([ "tx"; "validity"; "from" ],
           R.scalar_posix_time (Types.Posix_time.of_z (Z.of_int lower))) ]

let reference_decision plan outputs lower =
  match host_environment outputs lower with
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

(** Canonical Conway Spending ScriptInfo = [Constr 1 [TxOutRef; Maybe Datum]].

    Derived from the shipped [Cabol_kernel.Sc_fixture] Spending helper so field 2
    cannot drift from the kernel's exact two-field shape. FC01 reads TxInfo
    outputs, not this ScriptInfo datum, so its content only needs the correct
    shape to clear the S-02 ScriptInfo gate. *)
let canonical_spending_script_info () =
  let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  match Cabol_kernel.Sc_fixture.to_script_context_data fixture with
  | U.Constr (_, [ _txinfo; _redeemer; script_info ]) -> script_info
  | _ -> assert false

(** Replace only field 2 (ScriptInfo) of a [Constr 0] ScriptContext, keeping
    TxInfo, redeemer, and the outer shape unchanged. *)
let replace_script_info script_info = function
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert false

(** Five malformed ScriptInfo shapes derived from the canonical positive one.
    Each differs from canonical ONLY in field 2: a non-[Constr] value; Spending
    tag 1 with arity 0/1/3; or Minting tag 0 carrying the two canonical payload
    fields. *)
let malformed_script_infos () =
  let out_ref, maybe_datum =
    match canonical_spending_script_info () with
    | U.Constr (tag, [ r; md ]) when Z.equal tag Z.one -> (r, md)
    | _ -> assert false
  in
  [ ("non-Constr ScriptInfo", U.I (Z.of_int 7));
    ("Minting tag 0 arity 2 (canonical payload)",
     U.Constr (Z.zero, [ out_ref; maybe_datum ]));
    ("Spending tag 1 arity 0", U.Constr (Z.one, []));
    ("Spending tag 1 arity 1", U.Constr (Z.one, [ out_ref ]));
    ("Spending tag 1 arity 3",
     U.Constr (Z.one, [ out_ref; maybe_datum; maybe_datum ])) ]

let data_context ?(validity = None) outputs lower =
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
  U.Constr (Z.zero, [ txinfo; U.I Z.zero; canonical_spending_script_info () ])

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
      (* Strict S-02 classification: accept is exactly Success Unit, reject is an
         actual Failure (never Unsupported or non-Unit success). *)
      (if expected then assert_bool (label ^ " Eval_reference accept") (accepted live)
       else
         match live with
         | Eval.Failure _ -> ()
         | Eval.Success _ ->
             assert_failure (label ^ " Eval_reference reject returned Success")
         | Eval.Unsupported reason ->
             assert_failure
               (label ^ " Eval_reference reject returned Unsupported: " ^ reason));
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

let test_strict_malformed_script_info _ctx =
  let positive = data_context [ (target_name, 5) ] 10 in
  assert_bool "FC01 canonical positive ScriptContext accepts (Success Unit)"
    (accepted (Live.evaluate canonical_compiled positive));
  List.iter
    (fun (label, bad_script_info) ->
      let outcome =
        Live.evaluate canonical_compiled
          (replace_script_info bad_script_info positive)
      in
      (* Strict rejection: actual Failure, never Unsupported or non-Unit success. *)
      assert_bool ("FC01 " ^ label) (Eval.is_failure outcome))
    (malformed_script_infos ())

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
       assert_equal (expected_use_site_names ()) locations.use_site_names;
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
  assert_bool "pretty size ceiling with 25%% headroom"
    (String.length artifact.uplc_text <= 72295);
  assert_bool "compact size ceiling with 25%% headroom"
    (match artifact.uplc_compact_text with Some text -> String.length text <= 44010 | None -> false);
  assert_bool "source map size ceiling with 25%% headroom"
    (match artifact.source_map_v3 with Some map -> String.length map <= 27094 | None -> false)

let test_invalid_inputs_and_forged_plan _ctx =
  assert_error "KARD-E2420"
    (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int (-1))
       ~specialization source);
  assert_error "KARD-E2420"
    (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 9)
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
    "wrong validity tag rejects" >:: test_live_rejects_wrong_validity_tag;
    "strict malformed ScriptInfo" >:: test_strict_malformed_script_info;
    "artifact metadata and structure" >:: test_artifact_metadata_and_structure;
    "invalid inputs and forged plan" >:: test_invalid_inputs_and_forged_plan;
    "deterministic artifact" >:: test_deterministic_artifact;
    "pluc cost" >:: test_pluc_cost_when_available;
  ]

let () = run_test_tt_main suite
