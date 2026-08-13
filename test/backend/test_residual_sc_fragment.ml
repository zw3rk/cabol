open OUnit2

open Cabol_backend
open Cabol_cps

module F = Residual_sc_fragment
module C = Cps_ast
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let source_file = "test/backend/test_residual_sc_fragment.ml"

let script_info_gate_hole = "__a4g_script_info_gate_hole"

let loc line col : Cabol_common.Ast.loc =
  { filename = source_file; line_start = line; line_end = line;
    col_start = col; col_end = col + 4 }

let site name line = { F.stable_name = name; loc = loc line 2 }

let scope () =
  match F.make_scope "adabasic-a4g-s1" with
  | Ok s -> s
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)

let get = function
  | Ok x -> x
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)

let fragment ?(minimum = 5) ?(max_outputs = 8) () =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "finish" 10)) in
  let paid =
    get
      (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
         ~beneficiary_credential:(Bytes.of_string "ben") ~minimum
         ~max_outputs ~loop_site:(site "paid-loop" 20)
         ~projection_site:(site "paid-projection" 21)
         ~filter_site:(site "paid-filter" 22) ~sum_site:(site "paid-sum" 23)
         ~threshold_site:(site "paid-threshold" 24)
         ~overflow_site:(site "paid-overflow" 25)
         ~reject:"paid below minimum" ~overflow_reject:"too many outputs"
         ~success:done_f)
  in
  let valid =
    get
      (F.validity_starts_at_or_after ~scope:sc ~context_var:"ctx"
         ~deadline:100 ~site:(site "validity" 30) ~reject:"too early"
         ~success:paid)
  in
  get
    (F.signer_present ~scope:sc ~context_var:"ctx"
       ~pkh:(Bytes.of_string "ben") ~site:(site "signer" 40)
       ~reject:"missing signer" ~success:valid)

let paid_fragment ?(minimum = 5) ?(max_outputs = 8) () =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "finish" 10)) in
  get
    (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
       ~beneficiary_credential:(Bytes.of_string "ben") ~minimum ~max_outputs
       ~loop_site:(site "paid-loop" 20)
       ~projection_site:(site "paid-projection" 21)
       ~filter_site:(site "paid-filter" 22) ~sum_site:(site "paid-sum" 23)
       ~threshold_site:(site "paid-threshold" 24)
       ~overflow_site:(site "paid-overflow" 25)
       ~reject:"paid below minimum" ~overflow_reject:"too many outputs"
       ~success:done_f)

let signer_count_fragment
    ?(authorized = [ "alice"; "bob"; "carol" ]) ?(threshold = 2)
    ?(max_signatories = 8) () =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "count-finish" 50)) in
  get
    (F.bounded_authorized_signer_count_at_least ~scope:sc ~context_var:"ctx"
       ~authorized:(List.map Bytes.of_string authorized) ~threshold
       ~max_signatories ~loop_site:(site "count-loop" 51)
       ~membership_site:(site "count-membership" 52)
       ~sum_site:(site "count-sum" 53)
       ~threshold_site:(site "count-threshold" 54)
       ~overflow_site:(site "count-overflow" 55)
       ~reject:"not enough authorized signers"
       ~overflow_reject:"too many signatories" ~success:done_f)

let dispatch_components () =
  let sc = scope () in
  let claim_done = get (F.unit_success ~scope:sc ~site:(site "claim-done" 80)) in
  let claim_paid =
    get
      (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
         ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:5
         ~max_outputs:8 ~loop_site:(site "claim-paid-loop" 81)
         ~projection_site:(site "claim-paid-projection" 82)
         ~filter_site:(site "claim-paid-filter" 83)
         ~sum_site:(site "claim-paid-sum" 84)
         ~threshold_site:(site "claim-paid-threshold" 85)
         ~overflow_site:(site "claim-paid-overflow" 86)
         ~reject:"claim underpaid" ~overflow_reject:"claim too many outputs"
         ~success:claim_done)
  in
  let claim_valid =
    get
      (F.validity_starts_at_or_after ~scope:sc ~context_var:"ctx"
         ~deadline:100 ~site:(site "claim-validity" 87)
         ~reject:"claim too early" ~success:claim_paid)
  in
  let claim =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx"
         ~pkh:(Bytes.of_string "ben") ~site:(site "claim-signer" 88)
         ~reject:"claim signer missing" ~success:claim_valid)
  in
  let cancel_done =
    get (F.unit_success ~scope:sc ~site:(site "cancel-done" 90))
  in
  let cancel =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx"
         ~pkh:(Bytes.of_string "cust") ~site:(site "cancel-signer" 91)
         ~reject:"cancel signer missing" ~success:cancel_done)
  in
  (sc, claim, cancel)

let signer_count_dispatch_fragment () =
  let sc = scope () in
  let branch prefix key base =
    let done_f =
      get (F.unit_success ~scope:sc ~site:(site (prefix ^ "-done") base))
    in
    get
      (F.bounded_authorized_signer_count_at_least ~scope:sc
         ~context_var:"ctx" ~authorized:[ Bytes.of_string key ] ~threshold:1
         ~max_signatories:8
         ~loop_site:(site (prefix ^ "-loop") (base + 1))
         ~membership_site:(site (prefix ^ "-membership") (base + 2))
         ~sum_site:(site (prefix ^ "-sum") (base + 3))
         ~threshold_site:(site (prefix ^ "-threshold") (base + 4))
         ~overflow_site:(site (prefix ^ "-overflow") (base + 5))
         ~reject:(prefix ^ " signer missing")
         ~overflow_reject:(prefix ^ " too many signers") ~success:done_f)
  in
  let claim = branch "count-claim" "alice" 100 in
  let cancel = branch "count-cancel" "bob" 110 in
  get
    (F.dispatch_redeemer_int ~scope:sc ~context_var:"ctx"
       ~projection_site:(site "count-dispatch-projection" 120) ~first_tag:1
       ~first_branch_site:(site "count-dispatch-claim" 121)
       ~first_branch:claim ~second_tag:2
       ~second_branch_site:(site "count-dispatch-cancel" 122)
       ~second_branch:cancel ~dispatch_site:(site "count-dispatch" 123)
       ~reject:"unknown count action")

let dispatch_fragment () =
  let sc, claim, cancel = dispatch_components () in
  get
    (F.dispatch_redeemer_int ~scope:sc ~context_var:"ctx"
       ~projection_site:(site "redeemer-projection" 70) ~first_tag:0
       ~first_branch_site:(site "claim-branch" 71) ~first_branch:claim
       ~second_tag:1 ~second_branch_site:(site "cancel-branch" 72)
       ~second_branch:cancel ~dispatch_site:(site "redeemer-dispatch" 73)
       ~reject:"unknown redeemer tag")

let program fragment =
  Cps_builder.program ~name:"A4G-S1" ~params:[ "ctx" ]
    ~body:(F.term fragment) ()

let make_input fragment locs : Backend_input.t =
  { program = program fragment;
    source_files = [ { path = source_file; content = Some "A4G-S1" } ];
    field_strategy = Backend_input.No_fields;
    language_id = "adabasic";
    language_version = "0.0.1";
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some locs }

let config () =
  let c = Backend_config.default () in
  { c with emit_source_map = true; pretty = true; validate_semantics = false }

let compile fragment locs =
  Compile.compile_from_cps (config ()) (make_input fragment locs)

let compile_term term locs =
  let input : Backend_input.t =
    { program =
        Cps_builder.program ~name:"A4G-S1-mutant" ~params:[ "ctx" ]
          ~body:term ();
      source_files = [ { path = source_file; content = Some "A4G-S1" } ];
      field_strategy = Backend_input.No_fields;
      language_id = "adabasic";
      language_version = "0.0.1";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = Some locs }
  in
  Compile.compile_from_cps (config ()) input

let compile_with_context context_var fragment locs =
  let input =
    { (make_input fragment locs) with
      program =
        Cps_builder.program ~name:"A4G-S1-capture" ~params:[ context_var ]
          ~body:(F.term fragment) () }
  in
  Compile.compile_from_cps (config ()) input

let data_i n = U.I (Z.of_int n)
let data_b s = U.B (Bytes.of_string s)
let data_list xs = U.DataList xs
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let contains ~needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  let rec at index =
    if index + needle_length > haystack_length then false
    else if String.sub haystack index needle_length = needle then true
    else at (index + 1)
  in
  needle_length = 0 || at 0

let encoded_name text =
  let b = Buffer.create (String.length text * 3) in
  String.iter
    (fun c -> Buffer.add_string b (Printf.sprintf "x%02x" (Char.code c)))
    text;
  Buffer.contents b

let generated_name site_name role index =
  Printf.sprintf "a4g_%s_%s_%s_%d" (encoded_name "adabasic-a4g-s1")
    (encoded_name site_name) (encoded_name role) index

let generated_at site_name roles =
  List.map (fun (role, index) -> generated_name site_name role index) roles

let generated_pairs site_name role_k role_v indexes =
  List.flatten
    (List.map
       (fun index ->
         [ generated_name site_name role_k index;
           generated_name site_name role_v index ])
       indexes)

let context_data ~outputs ~signatories ~lower =
  let empty = data_list [] in
  let valid = Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower () in
  let txinfo =
    data_constr 0
      [ empty; empty; data_list outputs; data_i 0; empty; empty; empty; valid;
        data_list signatories; empty; empty; empty; empty;
        empty; empty; empty ]
  in
  data_constr 0
    [ txinfo; data_i 0;
      data_constr P.ScriptInfo.spending_tag
        [ data_constr 0 []; data_constr P.Maybe.nothing_tag [] ] ]

let context_data_with_script_info ~script_info ~outputs ~signatories ~lower =
  let empty = data_list [] in
  let valid = Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower () in
  let txinfo =
    data_constr 0
      [ empty; empty; data_list outputs; data_i 0; empty; empty; empty; valid;
        data_list signatories; empty; empty; empty; empty;
        empty; empty; empty ]
  in
  data_constr 0 [ txinfo; data_i 0; script_info ]

let replace_script_info script_info = function
  | U.Constr (tag, fields) ->
      U.Constr
        (tag,
         List.mapi
           (fun index field ->
             if index = P.ScriptContext.script_info_idx then script_info
             else field)
           fields)
  | data -> data

let context_with_redeemer ~redeemer ~valid_range ~outputs ~signatories
    ~lower:_lower =
  let empty = data_list [] in
  let txinfo =
    data_constr 0
      [ empty; empty; data_list outputs; data_i 0; empty; empty; empty;
        valid_range; data_list signatories; empty; empty; empty; empty;
        empty; empty; empty ]
  in
  data_constr 0
    [ txinfo; redeemer;
      data_constr P.ScriptInfo.spending_tag
        [ data_constr 0 []; data_constr P.Maybe.nothing_tag [] ] ]

let mutate_context_fields f = function
  | U.Constr (tag, fields) -> U.Constr (tag, f fields)
  | data -> data

let mutate_txinfo_fields f =
  mutate_context_fields (function
    | txinfo :: rest -> (
        match txinfo with
        | U.Constr (tag, fields) -> U.Constr (tag, f fields) :: rest
        | _ -> txinfo :: rest)
    | fields -> fields)

let rec remove_last = function
  | [] -> []
  | [ _ ] -> []
  | head :: rest -> head :: remove_last rest

let with_outer_tag tag = function
  | U.Constr (_, fields) -> data_constr tag fields
  | data -> data

let with_txinfo_tag tag =
  mutate_context_fields (function
    | txinfo :: rest -> (
        match txinfo with
        | U.Constr (_, fields) -> data_constr tag fields :: rest
        | _ -> txinfo :: rest)
    | fields -> fields)

let context ~outputs ~signatories ~lower =
  context_data ~outputs ~signatories:(List.map data_b signatories) ~lower

let teaching_valid_range_with_fields fields = data_constr 0 fields

let context_with_validity_fields fields context =
  let validity = data_constr P.Interval.constr_tag fields in
  match context with
  | U.Constr (context_tag, context_fields)
    when Z.equal context_tag (Z.of_int P.ScriptContext.constr_tag) -> (
      match List.nth_opt context_fields P.ScriptContext.txinfo_idx with
      | Some (U.Constr (txinfo_tag, txinfo_fields))
        when Z.equal txinfo_tag (Z.of_int P.TxInfo.constr_tag) ->
          let replace index replacement values =
            List.mapi
              (fun current value -> if current = index then replacement else value)
              values
          in
          U.Constr
            ( Z.of_int P.ScriptContext.constr_tag,
              replace P.ScriptContext.txinfo_idx
                (U.Constr
                   ( Z.of_int P.TxInfo.constr_tag,
                     replace P.TxInfo.valid_range validity txinfo_fields ))
                context_fields )
      | _ -> assert_failure "canonical context has no V3 TxInfo constructor")
  | _ -> assert_failure "canonical context has no V3 ScriptContext constructor"

let output ~address ~lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout ~address ~lovelace ()

let assert_artifacts fragment output_file =
  let locs = get (F.to_source_map_locs ~output_file fragment) in
  let out = compile fragment locs in
  let arts =
    match out.artifacts with
    | Some x -> x
    | None ->
        assert_failure
          (String.concat "\n" (List.map Diagnostic.to_string out.diagnostics))
  in
  (arts, locs)

let assert_failure_eval arts ctx =
  let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool (Eval_reference.string_of_outcome outcome)
    (Eval_reference.is_failure outcome)

let assert_success_eval arts ctx =
  let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool (Eval_reference.string_of_outcome outcome)
    (Eval_reference.is_unit_success outcome)

let strict_eval arts ctx =
  match Eval_reference.evaluate_validator_with_data arts ctx with
  | Eval_reference.Success (Eval_reference.VConst U.Unit) -> `Unit
  | Eval_reference.Failure _ -> `Failure
  | Eval_reference.Success value ->
      assert_failure
        ("strict evaluator classifier: non-Unit Success: "
         ^ Eval_reference.string_of_outcome (Eval_reference.Success value))
  | Eval_reference.Unsupported reason ->
      assert_failure ("strict evaluator classifier: Unsupported: " ^ reason)

let test_s02_red_wrong_spending_tag _ =
  let fragment = paid_fragment ~minimum:0 ~max_outputs:0 () in
  let arts, _ = assert_artifacts fragment "s02-red-wrong-spending-tag.uplc" in
  let wrong_script_info = data_constr 0 [ data_i 0; data_i 0 ] in
  let context =
    context_data_with_script_info ~script_info:wrong_script_info ~outputs:[]
      ~signatories:[] ~lower:100
  in
  assert_equal `Failure (strict_eval arts context)

let test_s02_reserved_gate_hole_context _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "reserved-done" 374)) in
  let expect_context_error label result =
    match result with
    | Error e -> assert_equal "A4G-E-CONTEXT" (F.error_code e) ~msg:label
    | Ok _ -> assert_failure (label ^ " unexpectedly accepted reserved context")
  in
  let paid context_var prefix =
    F.bounded_value_paid_to_at_least ~scope:sc ~context_var
      ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0 ~max_outputs:0
      ~loop_site:(site (prefix ^ "-loop") 375)
      ~projection_site:(site (prefix ^ "-projection") 376)
      ~filter_site:(site (prefix ^ "-filter") 377)
      ~sum_site:(site (prefix ^ "-sum") 378)
      ~threshold_site:(site (prefix ^ "-threshold") 379)
      ~overflow_site:(site (prefix ^ "-overflow") 380)
      ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f
  in
  expect_context_error "wrap_context constructor"
    (paid script_info_gate_hole "reserved-wrap");
  let decoded_callback_called = ref false in
  expect_context_error "with_decoded_context"
    (F.with_decoded_context ~scope:sc ~context_var:script_info_gate_hole
       ~decoder_use_site:(site "reserved-decoder" 381)
       ~stable_projection_site:None ~reject:"reject"
       ~body:(fun _ ->
         decoded_callback_called := true;
         Ok done_f));
  assert_bool "reserved context entered decoded callback"
    (not !decoded_callback_called);
  let first = get (F.unit_success ~scope:sc ~site:(site "reserved-first" 382)) in
  let second = get (F.unit_success ~scope:sc ~site:(site "reserved-second" 383)) in
  expect_context_error "dispatch_redeemer_int"
    (F.dispatch_redeemer_int ~scope:sc ~context_var:script_info_gate_hole
       ~projection_site:(site "reserved-dispatch-projection" 384) ~first_tag:0
       ~first_branch_site:(site "reserved-dispatch-first" 385)
       ~first_branch:first ~second_tag:1
       ~second_branch_site:(site "reserved-dispatch-second" 386)
       ~second_branch:second ~dispatch_site:(site "reserved-dispatch" 387)
       ~reject:"reject");
  let compiled_fragment label context_var fragment input =
    let locs = get (F.to_source_map_locs ~output_file:(label ^ ".uplc") fragment) in
    let artifacts =
      match (compile_with_context context_var fragment locs).artifacts with
      | Some artifacts -> artifacts
      | None -> assert_failure (label ^ " did not compile")
    in
    assert_equal `Unit (strict_eval artifacts input) ~msg:(label ^ " did not evaluate");
    ()
  in
  let near_wrap context_var suffix =
    let fragment = get (paid context_var ("near-wrap-" ^ suffix)) in
    compiled_fragment ("near-wrap-" ^ suffix) context_var fragment
      (context_data ~outputs:[] ~signatories:[] ~lower:100)
  in
  let near_decoded context_var suffix =
    let fragment =
      get
        (F.with_decoded_context ~scope:sc ~context_var
           ~decoder_use_site:(site ("near-decoder-" ^ suffix) 388)
           ~stable_projection_site:None ~reject:"reject"
           ~body:(fun _ ->
             F.unit_success ~scope:sc
               ~site:(site ("near-decoded-done-" ^ suffix) 389)))
    in
    compiled_fragment ("near-decoded-" ^ suffix) context_var fragment
      (context_data ~outputs:[] ~signatories:[] ~lower:100)
  in
  let near_dispatch context_var suffix =
    let first =
      get
        (F.unit_success ~scope:sc
           ~site:(site ("near-dispatch-first-done-" ^ suffix) 390))
    in
    let second =
      get
        (F.unit_success ~scope:sc
           ~site:(site ("near-dispatch-second-done-" ^ suffix) 391))
    in
    let fragment =
      get
        (F.dispatch_redeemer_int ~scope:sc ~context_var
           ~projection_site:(site ("near-dispatch-projection-" ^ suffix) 392)
           ~first_tag:0
           ~first_branch_site:(site ("near-dispatch-first-" ^ suffix) 393)
           ~first_branch:first ~second_tag:1
           ~second_branch_site:(site ("near-dispatch-second-" ^ suffix) 394)
           ~second_branch:second
           ~dispatch_site:(site ("near-dispatch-" ^ suffix) 395)
           ~reject:"reject")
    in
    compiled_fragment ("near-dispatch-" ^ suffix) context_var fragment
      (context_with_redeemer ~redeemer:(data_i 0) ~valid_range:(data_i 99)
         ~outputs:[] ~signatories:[] ~lower:100)
  in
  List.iteri
    (fun index context_var ->
      let suffix = string_of_int index in
      near_wrap context_var suffix;
      near_decoded context_var suffix;
      near_dispatch context_var suffix)
    [ "__a4g_script_info_gate_hole_"; "_a4g_script_info_gate_hole" ]

let rec fold_term f acc = function
  | C.TValue _ | C.TVar _ | C.TError _ -> acc
  | C.TLet (_, a, b) | C.TLetCont (_, _, a, b) ->
      fold_term f (fold_term f acc a) b
  | C.TApp (a, xs) -> List.fold_left (fold_term f) (fold_term f acc a) xs
  | C.TContApp (_, xs) -> List.fold_left (fold_term f) acc xs
  | C.TPrimApp (op, xs, _) -> f op (List.fold_left (fold_term f) acc xs)
  | C.TIf (c, a, b) -> fold_term f (fold_term f (fold_term f acc c) a) b
  | C.TSelect (t, _) -> fold_term f acc t
  | C.THalt t -> fold_term f acc t

let count_prim op term =
  fold_term (fun candidate n -> if candidate = op then n + 1 else n) 0 term

let rec cps_free_vars bound = function
  | C.TValue _ | C.TError _ -> []
  | C.TVar name -> if List.mem name bound then [] else [ name ]
  | C.TLet (name, value, body) ->
      cps_free_vars bound value
      @ cps_free_vars (name :: bound) body
  | C.TLetCont (_, params, cont_body, body) ->
      let bound' = List.fold_left (fun acc name -> name :: acc) bound params in
      cps_free_vars bound' cont_body @ cps_free_vars bound body
  | C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar param; body ]) ->
      cps_free_vars (param :: bound) body
  | C.TApp (fn, args) ->
      cps_free_vars bound fn
      @ List.flatten (List.map (cps_free_vars bound) args)
  | C.TContApp (_, args) | C.TPrimApp (_, args, _) ->
      List.flatten (List.map (cps_free_vars bound) args)
  | C.TIf (condition, when_true, when_false) ->
      cps_free_vars bound condition @ cps_free_vars bound when_true
      @ cps_free_vars bound when_false
  | C.TSelect (term, _) | C.THalt term -> cps_free_vars bound term

let rec cps_free_conts bound = function
  | C.TValue _ | C.TVar _ | C.TError _ -> []
  | C.TLet (_, value, body) ->
      cps_free_conts bound value @ cps_free_conts bound body
  | C.TLetCont (name, _, cont_body, body) ->
      cps_free_conts bound cont_body
      @ cps_free_conts (name :: bound) body
  | C.TApp (fn, args) ->
      cps_free_conts bound fn
      @ List.flatten (List.map (cps_free_conts bound) args)
  | C.TContApp (name, args) ->
      (if List.mem name bound then [] else [ name ])
      @ List.flatten (List.map (cps_free_conts bound) args)
  | C.TPrimApp (_, args, continuation) ->
      (if List.mem continuation bound then [] else [ continuation ])
      @ List.flatten (List.map (cps_free_conts bound) args)
  | C.TIf (condition, when_true, when_false) ->
      cps_free_conts bound condition @ cps_free_conts bound when_true
      @ cps_free_conts bound when_false
  | C.TSelect (term, _) | C.THalt term -> cps_free_conts bound term

let rec gate_binding = function
  | C.TLet
      ( name,
        (C.TApp
           ( C.TValue (C.VBuiltin "lambda"),
             [ C.TVar _;
               C.TApp
                 (C.TValue (C.VBuiltin "lambda"), [ C.TVar _; _ ]) ] ) as gate),
        body ) -> Some (name, gate, body)
  | C.TValue _ | C.TVar _ | C.TError _ -> None
  | C.TLet (_, value, body) ->
      (match gate_binding value with Some _ as found -> found | None -> gate_binding body)
  | C.TLetCont (_, _, cont_body, body) ->
      (match gate_binding cont_body with Some _ as found -> found | None -> gate_binding body)
  | C.TApp (fn, args) ->
      (match gate_binding fn with
       | Some _ as found -> found
       | None -> List.find_map gate_binding args)
  | C.TContApp (_, args) | C.TPrimApp (_, args, _) -> List.find_map gate_binding args
  | C.TIf (condition, when_true, when_false) ->
      (match gate_binding condition with
       | Some _ as found -> found
       | None ->
           (match gate_binding when_true with
            | Some _ as found -> found
            | None -> gate_binding when_false))
  | C.TSelect (term, _) | C.THalt term -> gate_binding term

let rec gate_calls gate_name = function
  | C.TApp (C.TVar name, args) when name = gate_name ->
      1 + List.fold_left (fun n t -> n + gate_calls gate_name t) 0 args
  | C.TValue _ | C.TVar _ | C.TError _ -> 0
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      gate_calls gate_name value + gate_calls gate_name body
  | C.TApp (fn, args) ->
      gate_calls gate_name fn + List.fold_left (fun n t -> n + gate_calls gate_name t) 0 args
  | C.TContApp (_, args) | C.TPrimApp (_, args, _) ->
      List.fold_left (fun n t -> n + gate_calls gate_name t) 0 args
  | C.TIf (condition, when_true, when_false) ->
      gate_calls gate_name condition + gate_calls gate_name when_true
      + gate_calls gate_name when_false
  | C.TSelect (term, _) | C.THalt term -> gate_calls gate_name term

let rec gate_names = function
  | C.TValue _ | C.TError _ -> []
  | C.TVar name -> [ name ]
  | C.TLet (name, value, body) -> name :: gate_names value @ gate_names body
  | C.TLetCont (name, params, cont_body, body) ->
      name :: params @ gate_names cont_body @ gate_names body
  | C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar param; body ]) ->
      param :: gate_names body
  | C.TApp (fn, args) ->
      gate_names fn @ List.flatten (List.map gate_names args)
  | C.TContApp (name, args) | C.TPrimApp (_, args, name) ->
      name :: List.flatten (List.map gate_names args)
  | C.TIf (condition, when_true, when_false) ->
      gate_names condition @ gate_names when_true @ gate_names when_false
  | C.TSelect (term, _) | C.THalt term -> gate_names term

let assert_canonical_gate ~calls fragment (locs : Backend_input.source_map_locs) =
  let term = F.term fragment in
  let gate_name, gate, body =
    match gate_binding term with
    | Some value -> value
    | None -> assert_failure "closed canonical ScriptInfo gate is absent"
  in
  let gate_free_vars = List.sort_uniq String.compare (cps_free_vars [] gate) in
  let gate_free_conts = List.sort_uniq String.compare (cps_free_conts [] gate) in
  assert_equal 0 (List.length gate_free_vars);
  assert_equal 0 (List.length gate_free_conts);
  assert_equal calls (gate_calls gate_name body);
  assert_equal 3 (count_prim C.PHeadList gate);
  assert_equal 5 (count_prim C.PTailList gate);
  assert_equal 2 (count_prim C.PNullList gate);
  assert_equal 1 (count_prim C.PUnConstrData gate);
  assert_equal 1 (count_prim C.PFstPair gate);
  assert_equal 1 (count_prim C.PSndPair gate);
  assert_equal 1 (count_prim C.PEq gate);
  List.iter
    (fun name ->
      assert_bool "gate-private name leaked into source evidence"
        (not (List.mem_assoc name locs.loc_map));
      assert_bool "gate-private name leaked into use locations"
        (not (List.mem name locs.use_site_names)))
    (gate_name :: gate_names gate)

let map_first_term predicate replace term =
  let rec walk term =
    if predicate term then (replace term, true)
    else
      match term with
      | C.TValue _ | C.TVar _ | C.TError _ -> (term, false)
      | C.TLet (name, value, body) ->
          let value, changed = walk value in
          if changed then (C.TLet (name, value, body), true)
          else
            let body, changed = walk body in
            (C.TLet (name, value, body), changed)
      | C.TLetCont (name, params, cont_body, body) ->
          let cont_body, changed = walk cont_body in
          if changed then (C.TLetCont (name, params, cont_body, body), true)
          else
            let body, changed = walk body in
            (C.TLetCont (name, params, cont_body, body), changed)
      | C.TApp (fn, args) ->
          let fn, changed = walk fn in
          if changed then (C.TApp (fn, args), true)
          else
            let rec walk_args first_changed = function
              | [] -> ([], first_changed)
              | arg :: rest when first_changed ->
                  let rest, _ = walk_args true rest in
                  (arg :: rest, true)
              | arg :: rest ->
                  let arg, changed = walk arg in
                  let rest, changed' = walk_args changed rest in
                  (arg :: rest, changed || changed')
            in
            let args, changed = walk_args false args in
            (C.TApp (fn, args), changed)
      | C.TContApp (name, args) ->
          let rec walk_args first_changed = function
            | [] -> ([], first_changed)
            | arg :: rest when first_changed ->
                let rest, _ = walk_args true rest in
                (arg :: rest, true)
            | arg :: rest ->
                let arg, changed = walk arg in
                let rest, changed' = walk_args changed rest in
                (arg :: rest, changed || changed')
          in
          let args, changed = walk_args false args in
          (C.TContApp (name, args), changed)
      | C.TPrimApp (op, args, continuation) ->
          let rec walk_args first_changed = function
            | [] -> ([], first_changed)
            | arg :: rest when first_changed ->
                let rest, _ = walk_args true rest in
                (arg :: rest, true)
            | arg :: rest ->
                let arg, changed = walk arg in
                let rest, changed' = walk_args changed rest in
                (arg :: rest, changed || changed')
          in
          let args, changed = walk_args false args in
          (C.TPrimApp (op, args, continuation), changed)
      | C.TIf (condition, when_true, when_false) ->
          let condition, changed = walk condition in
          if changed then (C.TIf (condition, when_true, when_false), true)
          else
            let when_true, changed = walk when_true in
            if changed then (C.TIf (condition, when_true, when_false), true)
            else
              let when_false, changed = walk when_false in
              (C.TIf (condition, when_true, when_false), changed)
      | C.TSelect (term, field) ->
          let term, changed = walk term in
          (C.TSelect (term, field), changed)
      | C.THalt term ->
          let term, changed = walk term in
          (C.THalt term, changed)
  in
  walk term

let rebuild_closed_gate fragment gate_transform body_transform =
  match gate_binding (F.term fragment) with
  | Some (gate_name, gate, body) ->
      C.TLet (gate_name, gate_transform gate, body_transform gate_name body)
  | None -> assert_failure "closed gate missing from mutation source"

let mutate_expected_spending_tag gate =
  let mutated, changed =
    map_first_term
      (function
        | C.TPrimApp
            ( C.PEq,
              [ C.TVar _; C.TValue (C.VInt value) ], _ ) ->
            value = P.ScriptInfo.spending_tag
        | _ -> false)
      (function
        | C.TPrimApp (op, [ value; _ ], continuation) ->
            C.TPrimApp (op, [ value; C.TValue (C.VInt 0) ],
              continuation)
        | term -> term)
      gate
  in
  if not changed then assert_failure "Spending tag mutation target is missing";
  mutated

let script_null_parts = function
  | C.TLetCont
      ( null_k, [ is_null ],
        C.TIf (C.TVar tested, invoke, C.TError reject),
        C.TPrimApp (C.PNullList, [ C.TVar tail ], continuation) )
    when tested = is_null && continuation = null_k ->
      (match invoke with
       | C.TApp (C.TVar _, [ _; _ ]) -> Some (null_k, is_null, invoke, reject, tail)
       | _ -> None)
  | _ -> None

let replace_script_null_input input = function
  | C.TLetCont
      ( null_k, [ is_null ],
        C.TIf (C.TVar tested, invoke, C.TError reject),
        C.TPrimApp (C.PNullList, [ C.TVar _ ], continuation) )
    when tested = is_null && continuation = null_k ->
      C.TLetCont
        ( null_k, [ is_null ],
          C.TIf (C.TVar tested, invoke, C.TError reject),
          C.TPrimApp (C.PNullList, [ C.TVar input ], continuation) )
  | term -> term

let mutate_script_info_arity expected gate =
  let predicate =
    match expected with
    | 1 -> (function
        | C.TLetCont
            ( _, [ _ ], null_body,
              C.TPrimApp (C.PTailList, [ C.TVar _ ], _) ) ->
            Option.is_some (script_null_parts null_body)
        | _ -> false)
    | 3 -> (function
        | C.TLetCont
            ( _, [ _ ],
              C.TIf (C.TVar _, C.TApp (C.TVar _, [ _; _ ]), C.TError _),
              C.TPrimApp (C.PNullList, [ C.TVar _ ], _) ) -> true
        | _ -> false)
    | _ -> assert_failure "unsupported ScriptInfo arity mutant"
  in
  if expected = 1 then
    let mutated, changed =
      map_first_term predicate
        (function
          | C.TLetCont
              ( _, [ _ ], null_body,
                C.TPrimApp (C.PTailList, [ C.TVar tail ], _) ) ->
              replace_script_null_input tail null_body
          | term -> term)
        gate
    in
    if not changed then assert_failure "one-field mutation target is missing";
    mutated
  else
    let mutated, changed =
      map_first_term predicate
        (function
          | C.TLetCont
              ( null_k, [ is_null ],
                C.TIf (C.TVar tested, invoke, C.TError reject),
                C.TPrimApp (C.PNullList, [ C.TVar tail ], continuation) ) ->
              let extra_k = "mutant_script_tail3_k" in
              let extra = "mutant_script_tail3" in
              C.TLetCont
                ( extra_k, [ extra ],
                  replace_script_null_input extra
                    (C.TLetCont
                       (null_k, [ is_null ],
                        C.TIf (C.TVar tested, invoke, C.TError reject),
                        C.TPrimApp
                          (C.PNullList, [ C.TVar tail ], continuation))),
                  C.TPrimApp (C.PTailList, [ C.TVar tail ], extra_k) )
          | term -> term)
        gate
    in
    if not changed then assert_failure "three-field mutation target is missing";
    mutated

let mutate_callback_before_acceptance gate =
  let invoke =
    let rec find = function
      | C.TLetCont (_, _, body, rest) ->
          (match find body with Some _ as found -> found | None -> find rest)
      | C.TApp (C.TVar _, [ _; _ ]) as term -> Some term
      | C.TLet (_, value, body) ->
          (match find value with Some _ as found -> found | None -> find body)
      | C.TApp (fn, args) ->
          (match find fn with Some _ as found -> found | None -> List.find_map find args)
      | C.TContApp (_, args) | C.TPrimApp (_, args, _) -> List.find_map find args
      | C.TIf (condition, when_true, when_false) ->
          (match find condition with Some _ as found -> found
           | None ->
               (match find when_true with Some _ as found -> found
                | None -> find when_false))
      | C.TSelect (term, _) | C.THalt term -> find term
      | C.TValue _ | C.TVar _ | C.TError _ -> None
    in
    match find gate with
    | Some invoke -> invoke
    | None -> assert_failure "callback invocation target is missing"
  in
  let mutated, changed =
    map_first_term
      (function
        | C.TLetCont (_, _, _, C.TPrimApp (C.PUnConstrData, _, _)) -> true
        | _ -> false)
      (fun _ -> invoke) gate
  in
  if not changed then assert_failure "ScriptInfo decoder target is missing";
  mutated

let gate_contract_valid ~calls term =
  match gate_binding term with
  | None -> false
  | Some (gate_name, gate, body) ->
      let gate_free_vars = List.sort_uniq String.compare (cps_free_vars [] gate) in
      let gate_free_conts = List.sort_uniq String.compare (cps_free_conts [] gate) in
      let has_tag =
        let rec find = function
          | C.TPrimApp
              ( C.PEq,
                [ C.TVar _; C.TValue (C.VInt value) ], _ ) ->
              value = P.ScriptInfo.spending_tag
          | C.TValue _ | C.TVar _ | C.TError _ -> false
          | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
              find value || find body
          | C.TApp (fn, args) -> find fn || List.exists find args
          | C.TContApp (_, args) | C.TPrimApp (_, args, _) -> List.exists find args
          | C.TIf (condition, when_true, when_false) ->
              find condition || find when_true || find when_false
          | C.TSelect (term, _) | C.THalt term -> find term
        in
        find gate
      in
      gate_free_vars = [] && gate_free_conts = []
      && gate_calls gate_name body = calls
      && count_prim C.PHeadList gate = 3
      && count_prim C.PTailList gate = 5
      && count_prim C.PNullList gate = 2
      && count_prim C.PUnConstrData gate = 1
      && count_prim C.PFstPair gate = 1
      && count_prim C.PSndPair gate = 1
      && count_prim C.PEq gate = 1
      && has_tag
      && not (List.mem "__a4g_script_info_gate_hole" (cps_free_vars [] term))

let rec count_prim_containing op needle = function
  | C.TValue _ | C.TVar _ | C.TError _ -> 0
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      count_prim_containing op needle value
      + count_prim_containing op needle body
  | C.TApp (fn, args) ->
      count_prim_containing op needle fn
      + List.fold_left
          (fun count term -> count + count_prim_containing op needle term)
          0 args
  | C.TContApp (_, args) ->
      List.fold_left
        (fun count term -> count + count_prim_containing op needle term)
        0 args
  | C.TPrimApp (candidate, args, continuation) ->
      (if candidate = op && contains ~needle continuation then 1 else 0)
      + List.fold_left
          (fun count term -> count + count_prim_containing op needle term)
          0 args
  | C.TIf (condition, when_true, when_false) ->
      count_prim_containing op needle condition
      + count_prim_containing op needle when_true
      + count_prim_containing op needle when_false
  | C.TSelect (term, _) | C.THalt term ->
      count_prim_containing op needle term

let rec count_ifs = function
  | C.TIf (condition, when_true, when_false) ->
      1 + count_ifs condition + count_ifs when_true + count_ifs when_false
  | C.TValue _ | C.TVar _ | C.TError _ -> 0
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      count_ifs value + count_ifs body
  | C.TApp (fn, args) -> count_ifs fn + List.fold_left (fun n t -> n + count_ifs t) 0 args
  | C.TContApp (_, args) | C.TPrimApp (_, args, _) ->
      List.fold_left (fun n t -> n + count_ifs t) 0 args
  | C.TSelect (term, _) | C.THalt term -> count_ifs term

let rec find_cont name = function
  | C.TLetCont (candidate, params, body, rest) when candidate = name ->
      Some (params, body, rest)
  | C.TValue _ | C.TVar _ | C.TError _ -> None
  | C.TLet (_, a, b) | C.TLetCont (_, _, a, b) ->
      (match find_cont name a with Some x -> Some x | None -> find_cont name b)
  | C.TApp (a, xs) ->
      (match find_cont name a with
       | Some x -> Some x
       | None -> List.find_map (find_cont name) xs)
  | C.TContApp (_, xs) -> List.find_map (find_cont name) xs
  | C.TPrimApp (_, xs, _) -> List.find_map (find_cont name) xs
  | C.TIf (c, a, b) ->
      (match find_cont name c with
       | Some x -> Some x
       | None ->
           (match find_cont name a with Some x -> Some x | None -> find_cont name b))
  | C.TSelect (t, _) | C.THalt t -> find_cont name t

let gate_head_params gate =
  let rec collect = function
    | C.TValue _ | C.TVar _ | C.TError _ -> []
    | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
        collect value @ collect body
    | C.TApp (fn, args) -> collect fn @ List.flatten (List.map collect args)
    | C.TContApp (_, args) -> List.flatten (List.map collect args)
    | C.TPrimApp (C.PHeadList, args, continuation) ->
        let selected =
          match find_cont continuation gate with
          | Some ([ parameter ], _, _) -> [ parameter ]
          | _ -> []
        in
        selected @ List.flatten (List.map collect args)
    | C.TPrimApp (_, args, _) -> List.flatten (List.map collect args)
    | C.TIf (condition, when_true, when_false) ->
        collect condition @ collect when_true @ collect when_false
    | C.TSelect (term, _) | C.THalt term -> collect term
  in
  collect gate

let rec gate_callback_arguments = function
  | C.TApp (C.TVar _, [ C.TVar txinfo; C.TVar redeemer ]) ->
      Some (txinfo, redeemer)
  | C.TValue _ | C.TVar _ | C.TError _ -> None
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      (match gate_callback_arguments value with
       | Some _ as found -> found
       | None -> gate_callback_arguments body)
  | C.TApp (fn, args) ->
      (match gate_callback_arguments fn with
       | Some _ as found -> found
       | None -> List.find_map gate_callback_arguments args)
  | C.TContApp (_, args) | C.TPrimApp (_, args, _) ->
      List.find_map gate_callback_arguments args
  | C.TIf (condition, when_true, when_false) ->
      (match gate_callback_arguments condition with
       | Some _ as found -> found
       | None ->
           (match gate_callback_arguments when_true with
            | Some _ as found -> found
            | None -> gate_callback_arguments when_false))
  | C.TSelect (term, _) | C.THalt term -> gate_callback_arguments term

let prefix_prims_before_cont target term =
  let rec prims = function
    | C.TValue _ | C.TVar _ | C.TError _ -> []
    | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
        prims value @ prims body
    | C.TApp (fn, args) ->
        prims fn @ List.flatten (List.map prims args)
    | C.TContApp (_, args) -> List.flatten (List.map prims args)
    | C.TPrimApp (op, args, _) ->
        op :: List.flatten (List.map prims args)
    | C.TIf (condition, when_true, when_false) ->
        prims condition @ prims when_true @ prims when_false
    | C.TSelect (t, _) | C.THalt t -> prims t
  in
  let rec has_tselect = function
    | C.TSelect _ -> true
    | C.TValue _ | C.TVar _ | C.TError _ -> false
    | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
        has_tselect value || has_tselect body
    | C.TApp (fn, args) ->
        has_tselect fn || List.exists has_tselect args
    | C.TContApp (_, args) | C.TPrimApp (_, args, _) ->
        List.exists has_tselect args
    | C.TIf (condition, when_true, when_false) ->
        has_tselect condition || has_tselect when_true
        || has_tselect when_false
    | C.THalt t -> has_tselect t
  in
  let first_some first second =
    match first with Some _ -> first | None -> second
  in
  let rec walk = function
    | C.TLetCont (name, _, body, rest) ->
        let rest_ops = prims rest in
        if name = target then Some (rest_ops, has_tselect rest)
        else
          Option.map
            (fun (ops, selected) ->
              (rest_ops @ ops, has_tselect rest || selected))
            (walk body)
    | C.TLet (_, value, body) ->
        first_some (walk value) (walk body)
    | C.TApp (fn, args) ->
        first_some (walk fn) (List.find_map walk args)
    | C.TContApp (_, args) | C.TPrimApp (_, args, _) ->
        List.find_map walk args
    | C.TIf (condition, when_true, when_false) ->
        first_some (walk condition)
          (first_some (walk when_true) (walk when_false))
    | C.TSelect (t, _) | C.THalt t -> walk t
    | C.TValue _ | C.TVar _ | C.TError _ -> None
  in
  walk term

let rec find_fix = function
  | C.TApp
      ( C.TValue (C.VBuiltin "fix"),
        [ C.TApp
            ( C.TValue (C.VBuiltin "lambda"),
              [ C.TVar self;
                C.TApp
                  ( C.TValue (C.VBuiltin "lambda"),
                    [ C.TVar _;
                      C.TApp
                        ( C.TValue (C.VBuiltin "lambda"),
                          [ C.TVar _;
                            C.TApp
                              (C.TValue (C.VBuiltin "lambda"),
                               [ C.TVar _; body ]) ]) ]) ]) ]) -> Some (self, body)
  | C.TValue _ | C.TVar _ | C.TError _ -> None
  | C.TLet (_, a, b) | C.TLetCont (_, _, a, b) ->
      (match find_fix a with Some x -> Some x | None -> find_fix b)
  | C.TApp (a, xs) ->
      (match find_fix a with Some x -> Some x | None -> List.find_map find_fix xs)
  | C.TContApp (_, xs) | C.TPrimApp (_, xs, _) -> List.find_map find_fix xs
  | C.TIf (c, a, b) ->
      (match find_fix c with
       | Some x -> Some x
       | None -> (match find_fix a with Some x -> Some x | None -> find_fix b))
  | C.TSelect (t, _) | C.THalt t -> find_fix t

let rec has_three_arg_call name = function
  | C.TApp (C.TVar candidate, [ _; _; _ ]) when candidate = name -> true
  | C.TValue _ | C.TVar _ | C.TError _ -> false
  | C.TLet (_, a, b) | C.TLetCont (_, _, a, b) ->
      has_three_arg_call name a || has_three_arg_call name b
  | C.TApp (a, xs) ->
      has_three_arg_call name a || List.exists (has_three_arg_call name) xs
  | C.TContApp (_, xs) | C.TPrimApp (_, xs, _) ->
      List.exists (has_three_arg_call name) xs
  | C.TIf (c, a, b) ->
      has_three_arg_call name c || has_three_arg_call name a
      || has_three_arg_call name b
  | C.TSelect (t, _) | C.THalt t -> has_three_arg_call name t

let assert_no_tselect term =
  let rec go = function
    | C.TSelect _ -> false
    | C.TValue _ | C.TVar _ | C.TError _ -> true
    | C.TLet (_, a, b) | C.TLetCont (_, _, a, b) -> go a && go b
    | C.TApp (a, xs) -> go a && List.for_all go xs
    | C.TContApp (_, xs) -> List.for_all go xs
    | C.TPrimApp (_, xs, _) -> List.for_all go xs
    | C.TIf (c, a, b) -> go c && go a && go b
    | C.THalt t -> go t
  in
  assert_bool "No_fields fragment must not contain TSelect" (go term)

let test_validation_total _ =
  (match F.make_scope "" with
   | Error e -> assert_equal "A4G-E-SCOPE" (F.error_code e)
   | Ok _ -> assert_failure "empty scope unexpectedly accepted");
  let sc = scope () in
  let bad_site = { F.stable_name = ""; loc = loc 1 0 } in
  (match F.unit_success ~scope:sc ~site:bad_site with
   | Error e -> assert_equal "A4G-E-SITE" (F.error_code e)
   | Ok _ -> assert_failure "invalid site unexpectedly accepted");
  let done_f = get (F.unit_success ~scope:sc ~site:(site "finish" 10)) in
  let nested_tselect =
    C.TLet ("selected", C.TSelect (C.TSelect (C.TVar "ctx", "outer"), "inner"),
      C.TVar "selected")
  in
  (match F.validate_no_fields_term nested_tselect with
   | Error e -> assert_equal "A4G-E-FIELD-SELECT" (F.error_code e)
   | Ok () -> assert_failure "nested TSelect unexpectedly accepted");
  (match F.validate_no_fields_term (F.term done_f) with
   | Ok () -> ()
   | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e));
  (match
     F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
       ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:(-1)
       ~max_outputs:8 ~loop_site:(site "l-negative" 1)
       ~projection_site:(site "p-negative" 2)
       ~filter_site:(site "f-negative" 3) ~sum_site:(site "s-negative" 4)
       ~threshold_site:(site "t-negative" 5)
       ~overflow_site:(site "o-negative" 6) ~reject:"reject"
       ~overflow_reject:"overflow" ~success:done_f
   with
   | Error e -> assert_equal "A4G-E-MINIMUM" (F.error_code e)
   | Ok _ -> assert_failure "negative minimum unexpectedly accepted");
  List.iter
    (fun max_outputs ->
      match
        F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
          ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
          ~max_outputs ~loop_site:(site "l" 1) ~projection_site:(site "p" 2)
          ~filter_site:(site "f" 3) ~sum_site:(site "s" 4)
          ~threshold_site:(site "t" 5) ~overflow_site:(site "o" 6)
          ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f
      with
      | Error e -> assert_equal "A4G-E-MAX-OUTPUTS" (F.error_code e)
      | Ok _ -> assert_failure "invalid max_outputs unexpectedly accepted")
    [ -1; 9; 33 ]

let test_duplicate_names_total _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "finish" 10)) in
  let one =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx"
         ~pkh:(Bytes.of_string "ben") ~site:(site "signer" 40)
         ~reject:"missing" ~success:done_f)
  in
  match
    F.signer_present ~scope:sc ~context_var:"ctx" ~pkh:(Bytes.of_string "ben")
      ~site:(site "signer" 41) ~reject:"missing" ~success:one
  with
  | Error e -> assert_equal "A4G-E-DUPLICATE-NAME" (F.error_code e)
  | Ok _ -> assert_failure "duplicate generated names unexpectedly accepted"

let test_composed_evaluation _ =
  let arts, composed_locs = assert_artifacts (fragment ()) "a4g-s1.uplc" in
  assert_canonical_gate ~calls:3 (fragment ()) composed_locs;
  let pretty_size = String.length arts.uplc_text in
  let compact_size =
    Option.value ~default:0 (Option.map String.length arts.uplc_compact_text)
  in
  let map_size =
    Option.value ~default:0 (Option.map String.length arts.source_map_v3)
  in
  Printf.printf "A4g-S1 composed M8 sizes: %d/%d/%d\n%!"
    pretty_size compact_size map_size;
  assert_bool "composed M8 pretty size is deployable" (pretty_size <= 120_000);
  assert_bool "composed M8 compact size is deployable" (compact_size < 50_000);
  assert_bool "composed M8 map size is deployable" (map_size <= 100_000);
  List.iter
    (fun (name, line) ->
      assert_equal (Some (loc line 2)) (List.assoc_opt name composed_locs.loc_map))
    [ ("finish", 10); ("paid-loop", 20); ("paid-projection", 21);
      ("paid-filter", 22); ("paid-sum", 23); ("paid-threshold", 24);
      ("paid-overflow", 25); ("validity", 30); ("signer", 40) ];
  let empty = context ~outputs:[] ~signatories:[ "ben" ] ~lower:100 in
  let split =
    context
      ~outputs:[ output ~address:"other" ~lovelace:9;
                 output ~address:"ben" ~lovelace:2;
                 output ~address:"ben" ~lovelace:3 ]
      ~signatories:[ "ben" ] ~lower:100
  in
  assert_failure_eval arts empty;
  assert_success_eval arts split;
  assert_failure_eval arts
    (context_data
       ~outputs:[ output ~address:"ben" ~lovelace:5 ]
       ~signatories:[ data_b "ben"; data_i 7 ] ~lower:100);
  assert_failure_eval arts
    (context_data
       ~outputs:[ output ~address:"ben" ~lovelace:5 ]
       ~signatories:(List.init 9 (fun _ -> data_b "ben")) ~lower:100);
  assert_failure_eval arts
    (context ~outputs:[ output ~address:"other" ~lovelace:10 ]
       ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (context ~outputs:[ output ~address:"ben" ~lovelace:4 ]
       ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (context
       ~outputs:[ output ~address:"other" ~lovelace:9;
                  output ~address:"ben" ~lovelace:2;
                  output ~address:"ben" ~lovelace:3 ]
       ~signatories:[ "other" ] ~lower:100);
  assert_failure_eval arts
    (context
       ~outputs:[ output ~address:"other" ~lovelace:9;
                  output ~address:"ben" ~lovelace:2;
                  output ~address:"ben" ~lovelace:3 ]
       ~signatories:[ "ben" ] ~lower:99);
  let empty_paid, _ = assert_artifacts (fragment ~minimum:0 ()) "a4g-s1-empty.uplc" in
  assert_success_eval empty_paid empty;
  assert_no_tselect (F.term (fragment ()))

let test_validity_inner_arity_standalone _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "arity-done" 60)) in
  let validity =
    get
      (F.validity_starts_at_or_after ~scope:sc ~context_var:"ctx"
         ~deadline:100 ~site:(site "arity-validity" 61) ~reject:"bad range"
         ~success:done_f)
  in
  let arts, locs = assert_artifacts validity "validity-arity-standalone.uplc" in
  assert_equal (Some (loc 61 2)) (List.assoc_opt "arity-validity" locs.loc_map);
  let valid = context ~outputs:[] ~signatories:[] ~lower:100 in
  let with_range fields =
    context_with_redeemer ~redeemer:(data_b "arity")
      ~valid_range:(teaching_valid_range_with_fields fields) ~outputs:[]
      ~signatories:[] ~lower:100
  in
  assert_success_eval arts valid;
  assert_success_eval arts (with_range [ data_i 100; data_i 200 ]);
  assert_failure_eval arts (with_outer_tag 1 valid);
  assert_failure_eval arts (with_txinfo_tag 1 valid);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "arity") ~valid_range:(data_i 7)
       ~outputs:[] ~signatories:[] ~lower:100);
  assert_failure_eval arts (with_range []);
  assert_failure_eval arts (with_range [ data_i 100 ]);
  assert_failure_eval arts (with_range [ data_i 100; data_i 200; data_i 300 ])

let test_validity_inner_arity_composed _ =
  let arts, locs =
    assert_artifacts (fragment ~minimum:0 ()) "validity-arity-composed.uplc"
  in
  assert_equal (Some (loc 30 2)) (List.assoc_opt "validity" locs.loc_map);
  let outputs = [ output ~address:"other" ~lovelace:9 ] in
  let with_range fields =
    context_with_redeemer ~redeemer:(data_b "arity")
      ~valid_range:(teaching_valid_range_with_fields fields) ~outputs
      ~signatories:[ data_b "ben" ] ~lower:100
  in
  assert_success_eval arts (with_range [ data_i 100; data_i 200 ]);
  assert_failure_eval arts (with_range []);
  assert_failure_eval arts (with_range [ data_i 100 ]);
  assert_failure_eval arts (with_range [ data_i 100; data_i 200; data_i 300 ])

let test_validity_private_names _ =
  List.iter
    (fun context_var ->
      let sc = scope () in
      let done_f = get (F.unit_success ~scope:sc ~site:(site "names-done" 65)) in
      let signer =
        get
          (F.signer_present ~scope:sc ~context_var ~pkh:(Bytes.of_string "ben")
             ~site:(site "names-signer" 66) ~reject:"missing signer"
             ~success:done_f)
      in
      let validity =
        get
          (F.validity_starts_at_or_after ~scope:sc ~context_var ~deadline:100
             ~site:(site "names-validity" 67) ~reject:"too early"
             ~success:signer)
      in
      let locs = get (F.to_source_map_locs ~output_file:"names.uplc" validity) in
      let out = compile_with_context context_var validity locs in
      let arts =
        match out.artifacts with
        | Some x -> x
        | None ->
            assert_failure
              (String.concat "\n" (List.map Diagnostic.to_string out.diagnostics))
      in
      assert_success_eval arts (context ~outputs:[] ~signatories:[ "ben" ] ~lower:100);
      let compact = Option.value ~default:arts.uplc_text arts.uplc_compact_text in
      assert_bool "no underscore-prefixed private binder is emitted"
        (not (contains ~needle:"(__" compact));
      List.iter
        (fun private_name ->
          assert_bool "private name is absent from public evidence"
            (not (List.mem private_name locs.use_site_names));
          assert_bool "private name is absent from public source map"
            (not (List.mem_assoc private_name locs.loc_map)))
        [ "a4g0"; "a4g1"; "a4g2"; "a4g3"; "a4g4"; "a4g5"; "a4g6";
          "a4g7"; "a4g8" ];
      assert_bool "legal private names are emitted" (contains ~needle:"a4g" compact);
      assert_bool "no underscore-prefixed private names are emitted"
        (not (contains ~needle:"__" compact)))
    [ "a4g0"; "a4g1" ]

let test_validity_private_fallback_and_determinism _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "nested-done" 68)) in
  let inner =
    get
      (F.validity_starts_at_or_after ~scope:sc ~context_var:"ctx"
         ~deadline:100 ~site:(site "inner-validity" 69) ~reject:"inner early"
         ~success:done_f)
  in
  let outer =
    get
      (F.validity_starts_at_or_after ~scope:sc ~context_var:"ctx"
         ~deadline:100 ~site:(site "outer-validity" 70) ~reject:"outer early"
         ~success:inner)
  in
  let locs = get (F.to_source_map_locs ~output_file:"nested.uplc" outer) in
  let out1 = compile outer locs in
  let out2 = compile outer locs in
  let artifact = function
    | { Compile.artifacts = Some x; _ } -> x
    | out ->
        assert_failure
          (String.concat "\n" (List.map Diagnostic.to_string out.diagnostics))
  in
  let a1 = artifact out1 in
  let a2 = artifact out2 in
  assert_equal a1.uplc_text a2.uplc_text;
  assert_equal a1.uplc_compact_text a2.uplc_compact_text;
  let compact = Option.value ~default:a1.uplc_text a1.uplc_compact_text in
  assert_bool "fallback private binder is legal and emitted"
    (contains ~needle:"a4g9" compact)

let test_validity_peer_private_collision_controls _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "peer-done" 69)) in
  let make_peer name success =
    get
      (F.validity_starts_at_or_after ~scope:sc ~context_var:"ctx"
         ~deadline:100 ~site:(site name 70) ~reject:"peer early" ~success)
  in
  let peer_b = make_peer "peer-b" done_f in
  let peer_a = make_peer "peer-a" peer_b in
  let locs = get (F.to_source_map_locs ~output_file:"peer.uplc" peer_a) in
  let arts, _ = assert_artifacts peer_a "peer.uplc" in
  assert_canonical_gate ~calls:2 peer_a locs;
  assert_success_eval arts (context ~outputs:[] ~signatories:[] ~lower:100);
  let count_name name term =
    List.length (List.filter (( = ) name) (gate_names term))
  in
  List.iter
    (fun name ->
      assert_bool "identical peer construction lost an inner private binder"
        (count_name name (F.term peer_a) > 0);
      assert_bool "private peer name leaked into source evidence"
        (not (List.mem_assoc name locs.loc_map));
      assert_bool "private peer name leaked into use locations"
        (not (List.mem name locs.use_site_names)))
    [ "a4g0"; "a4g1"; "a4g2"; "a4g3"; "a4g4"; "a4g5"; "a4g6";
      "a4g7"; "a4g8" ];
  List.iter
    (fun index ->
      let name = "a4g" ^ string_of_int index in
      assert_bool "identical peer construction did not allocate fresh private names"
        (count_name name (F.term peer_a) > 0))
    (List.init 9 (fun index -> index + 9));
  assert_equal (List.length locs.use_site_names)
    (List.length (List.sort_uniq String.compare locs.use_site_names))

let test_paid_boundaries _ =
  let malformed = data_i 99 in
  let m0, _ = assert_artifacts (paid_fragment ~minimum:0 ~max_outputs:0 ()) "m0.uplc" in
  assert_success_eval m0 (context ~outputs:[] ~signatories:[] ~lower:100);
  assert_failure_eval m0
    (context ~outputs:[ malformed ] ~signatories:[] ~lower:100);
  let m1, _ = assert_artifacts (paid_fragment ~minimum:1 ~max_outputs:1 ()) "m1.uplc" in
  assert_success_eval m1
    (context ~outputs:[ output ~address:"ben" ~lovelace:1 ]
       ~signatories:[] ~lower:100);
  assert_failure_eval m1
    (context ~outputs:[ output ~address:"ben" ~lovelace:1; malformed ]
       ~signatories:[] ~lower:100);
  let m1_zero, _ =
    assert_artifacts (paid_fragment ~minimum:0 ~max_outputs:1 ()) "m1-zero.uplc"
  in
  assert_failure_eval m1_zero
    (context ~outputs:[ malformed ] ~signatories:[] ~lower:100);
  assert_failure_eval m1
    (context ~outputs:[ output ~address:"other" ~lovelace:10 ]
       ~signatories:[] ~lower:100);
  assert_failure_eval m1
    (context
       ~outputs:[ output ~address:"other" ~lovelace:10;
                  output ~address:"ben" ~lovelace:1 ]
       ~signatories:[] ~lower:100);
  let exact_eight = List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1) in
  let m8, _ = assert_artifacts (paid_fragment ~minimum:5 ~max_outputs:8 ()) "m8.uplc" in
  assert_success_eval m8
    (context ~outputs:exact_eight ~signatories:[] ~lower:100);
  assert_failure_eval m8
    (context ~outputs:(exact_eight @ [ malformed ]) ~signatories:[] ~lower:100)

let test_paid_shape_and_order _ =
  let paid = paid_fragment ~minimum:5 ~max_outputs:8 () in
  let term = F.term paid in
  let self, recursive_body =
    match find_fix term with
    | Some x -> x
    | None -> assert_failure "nested fix/lambda representation is missing"
  in
  assert_equal 4 (count_prim C.PNullList term);
  assert_equal 5 (count_prim C.PUnConstrData term);
  assert_equal 1 (count_prim C.PSub term);
  assert_equal 1 (count_prim C.PUnBData term);
  assert_equal 1 (count_prim C.PEqualsByteString term);
  assert_equal 1 (count_prim C.PAdd term);
  assert_equal 2 (count_prim C.PLte term);
  assert_bool "recursive body calls its actual self binder"
    (has_three_arg_call self recursive_body);
  let null_k = generated_name "paid-loop" "paid_loop_null_k" 0 in
  let _, null_body, _ =
    match find_cont null_k term with
    | Some x -> x
    | None -> assert_failure "paid null continuation missing"
  in
  match null_body with
  | C.TIf (C.TVar is_nil, _nil_branch,
           C.TLetCont (bound_k, [ bound_result ],
             C.TIf (C.TVar result, true_branch, allowed),
             C.TPrimApp (C.PLte, [ C.TVar remaining; C.TValue (C.VInt 0) ], k))) ->
      assert_equal bound_result result;
      assert_equal bound_k k;
      (match true_branch with
       | C.TError message -> assert_equal "too many outputs" message
       | _ -> assert_failure "overflow branch is not TError");
      assert_bool "null and bound variables are distinct" (is_nil <> remaining);
      assert_bool "allowed branch has head" (count_prim C.PHeadList allowed > 0);
      assert_bool "allowed branch has tail" (count_prim C.PTailList allowed > 0);
      assert_bool "allowed branch has projection" (count_prim C.PUnConstrData allowed > 0);
      assert_equal 0 (count_prim C.PHeadList true_branch);
      assert_equal 0 (count_prim C.PTailList true_branch);
      assert_equal 0 (count_prim C.PUnConstrData true_branch)
  | _ -> assert_failure "paid null continuation has the wrong CPS ordering"

let test_dispatch_validation _ =
  let sc = scope () in
  let other_scope = get (F.make_scope "other-dispatch-scope") in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "dispatch-done" 100)) in
  let second_done =
    get (F.unit_success ~scope:sc ~site:(site "dispatch-second-done" 101))
  in
  let other_done =
    get (F.unit_success ~scope:other_scope ~site:(site "other-done" 102))
  in
  let call ?(context_var = "ctx") ?(reject = "reject") ?(first_tag = 0)
      ?(second_tag = 1) ?(projection_site = site "validation-projection" 102)
      ?(first_branch_site = site "validation-first" 103)
      ?(second_branch_site = site "validation-second" 104)
      ?(dispatch_site = site "validation-dispatch" 105) ~first_branch
      ~second_branch ~scope () =
    F.dispatch_redeemer_int ~scope ~context_var ~projection_site ~first_tag
      ~first_branch_site ~first_branch ~second_tag ~second_branch_site
      ~second_branch ~dispatch_site ~reject
  in
  let expect code result =
    match result with
    | Error e -> assert_equal code (F.error_code e)
    | Ok _ -> assert_failure (code ^ " input unexpectedly accepted")
  in
  expect "A4G-E-EQUAL-TAGS"
    (call ~first_branch:done_f ~second_branch:done_f ~first_tag:7
       ~second_tag:7 ~scope:sc ());
  expect "A4G-E-CONTEXT"
    (call ~context_var:"" ~first_branch:done_f ~second_branch:done_f
       ~scope:sc ());
  expect "A4G-E-MESSAGE"
    (call ~reject:"" ~first_branch:done_f ~second_branch:done_f ~scope:sc ());
  expect "A4G-E-SITE"
    (call ~projection_site:{ F.stable_name = ""; loc = loc 106 2 }
       ~first_branch:done_f ~second_branch:done_f ~scope:sc ());
  expect "A4G-E-SCOPE-MISMATCH"
    (call ~first_branch:other_done ~second_branch:done_f ~scope:sc ());
  expect "A4G-E-SCOPE-MISMATCH"
    (call ~first_branch:done_f ~second_branch:other_done ~scope:sc ());
  let duplicate_branch_site =
    get (F.unit_success ~scope:sc ~site:(site "duplicate-branch" 107))
  in
  expect "A4G-E-DUPLICATE-NAME"
    (call ~first_branch:duplicate_branch_site
       ~second_branch:duplicate_branch_site ~scope:sc ());
  expect "A4G-E-DUPLICATE-NAME"
    (call ~first_branch_site:(site "duplicate-branch" 108)
       ~first_branch:duplicate_branch_site ~second_branch:done_f ~scope:sc ());
  expect "A4G-E-DUPLICATE-NAME"
    (call ~first_branch:done_f ~second_branch:done_f
       ~second_branch_site:(site "validation-projection" 109) ~scope:sc ());
  let colliding_context =
    Printf.sprintf "a4g_%s_%s_%s_0"
      (encoded_name "adabasic-a4g-s1")
      (encoded_name "validation-projection")
      (encoded_name "redeemer_context_unconstr_k")
  in
  expect "A4G-E-DUPLICATE-NAME"
    (call ~context_var:colliding_context ~first_branch:done_f
       ~second_branch:second_done ~scope:sc ());
  List.iter
    (fun malformed_branch ->
      match F.validate_no_fields_term malformed_branch with
      | Error e -> assert_equal "A4G-E-FIELD-SELECT" (F.error_code e)
      | Ok () -> assert_failure "branch TSelect unexpectedly accepted")
    [ C.TSelect (C.TVar "ctx", "first");
      C.TIf (C.TValue (C.VBool true), C.TVar "ok",
             C.TSelect (C.TVar "ctx", "second")) ]

let test_dispatch_shape_and_determinism _ =
  let sc = scope () in
  let first = get (F.unit_success ~scope:sc ~site:(site "shape-first-body" 110)) in
  let second = get (F.unit_success ~scope:sc ~site:(site "shape-second-body" 111)) in
  let make () =
    get
      (F.dispatch_redeemer_int ~scope:sc ~context_var:"ctx"
         ~projection_site:(site "shape-projection" 112) ~first_tag:4
         ~first_branch_site:(site "shape-first" 113) ~first_branch:first
         ~second_tag:9 ~second_branch_site:(site "shape-second" 114)
         ~second_branch:second ~dispatch_site:(site "shape-dispatch" 115)
         ~reject:"bad shape tag")
  in
  let a = make () in
  let b = make () in
  assert_equal (Cps_pp.term_to_string (F.term a))
    (Cps_pp.term_to_string (F.term b));
  assert_equal 0 (count_prim C.PListLength (F.term a));
  assert_equal 3 (count_prim C.PUnConstrData (F.term a));
  assert_equal 3 (count_prim C.PFstPair (F.term a));
  assert_equal 3 (count_prim C.PSndPair (F.term a));
  assert_equal 21 (count_prim C.PTailList (F.term a));
  assert_equal 3 (count_prim C.PHeadList (F.term a));
  assert_equal 3 (count_prim C.PNullList (F.term a));
  assert_equal 0
    (count_prim_containing C.PTailList
       (encoded_name "shape_script_context_tail_k") (F.term a));
  assert_equal 16
    (count_prim_containing C.PTailList (encoded_name "shape_txinfo_tail_k")
       (F.term a));
  assert_equal 0
    (count_prim_containing C.PNullList
       (encoded_name "shape_script_context_null_k") (F.term a));
  assert_equal 1
    (count_prim_containing C.PNullList (encoded_name "shape_txinfo_null_k")
       (F.term a));
  assert_equal 1
    (count_prim_containing C.PEq (encoded_name "context_tag_equals_k")
       (F.term a));
  assert_equal 1
    (count_prim_containing C.PEq (encoded_name "txinfo_tag_equals_k")
       (F.term a));
  assert_equal 1 (count_prim C.PUnIData (F.term a));
  assert_equal 5 (count_prim C.PEq (F.term a));
  assert_equal 8 (count_ifs (F.term a));
  let arts_for_gate, locs_for_gate = assert_artifacts a "dispatch-shape-gate.uplc" in
  assert_canonical_gate ~calls:1 a locs_for_gate;
  ignore arts_for_gate;
  assert_no_tselect (F.term a);
  let arts_a, locs_a = assert_artifacts a "dispatch-shape.uplc" in
  let arts_b, locs_b = assert_artifacts b "dispatch-shape.uplc" in
  assert_bool "compiled dispatcher decodes ScriptContext"
    (contains ~needle:"unConstrData" arts_a.uplc_text);
  assert_bool "compiled dispatcher compares integers"
    (contains ~needle:"equalsInteger" arts_a.uplc_text);
  assert_bool "compiled dispatcher has lazy conditionals"
    (contains ~needle:"ifThenElse" arts_a.uplc_text);
  assert_equal locs_a.loc_map locs_b.loc_map;
  assert_equal locs_a.use_locs locs_b.use_locs;
  assert_equal locs_a.use_site_names locs_b.use_site_names;
  assert_equal arts_a.uplc_text arts_b.uplc_text;
  assert_equal arts_a.uplc_compact_text arts_b.uplc_compact_text;
  assert_equal arts_a.source_map_v3 arts_b.source_map_v3;
  assert_equal arts_a.build_fingerprint arts_b.build_fingerprint

let test_dispatch_live_semantics_and_evidence _ =
  let fragment = dispatch_fragment () in
  let arts, locs = assert_artifacts fragment "dispatch-claim-cancel.uplc" in
  assert_canonical_gate ~calls:5 fragment locs;
  (match List.map fst locs.loc_map with
   | projection :: first_branch :: second_branch :: dispatch :: _ ->
       assert_equal "redeemer-projection" projection;
       assert_equal "claim-branch" first_branch;
       assert_equal "cancel-branch" second_branch;
       assert_equal "redeemer-dispatch" dispatch
   | _ -> assert_failure "dispatcher evidence prefix is incomplete");
  List.iter
    (fun (name, line) ->
      assert_equal (Some (loc line 2)) (List.assoc_opt name locs.loc_map))
    [ ("redeemer-projection", 70); ("claim-branch", 71);
      ("cancel-branch", 72); ("redeemer-dispatch", 73);
      ("claim-signer", 88); ("claim-paid-loop", 81);
      ("claim-paid-projection", 82); ("claim-paid-filter", 83);
      ("claim-paid-sum", 84); ("claim-paid-threshold", 85);
      ("claim-paid-overflow", 86); ("claim-validity", 87);
      ("claim-done", 80); ("cancel-signer", 91); ("cancel-done", 90) ];
  List.iter
    (fun (name, location) ->
      assert_equal (Some location) (List.assoc_opt name locs.loc_map);
      assert_bool "generated source-map name is nonempty" (name <> ""))
    locs.use_locs;
  assert_bool "source-map has generated use sites" (locs.use_locs <> []);
  assert_bool "all source-map use names are nonempty"
    (List.for_all (fun name -> name <> "") locs.use_site_names);
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  List.iter
    (fun line ->
      assert_bool "both peer branches retain generated source-map uses"
        (List.exists
           (fun (_name, location) ->
             location.Cabol_common.Ast.line_start = line)
           locs.use_locs))
    [ 88; 91 ];
  let claim_context ~outputs ~signatories ~lower =
    context_with_redeemer ~redeemer:(data_i 0)
      ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower ())
      ~outputs ~signatories:(List.map data_b signatories) ~lower
  in
  let valid_claim =
    claim_context
      ~outputs:[ output ~address:"other" ~lovelace:9;
                 output ~address:"ben" ~lovelace:2;
                 output ~address:"ben" ~lovelace:3 ]
      ~signatories:[ "ben" ] ~lower:100
  in
  let valid_cancel =
    context_with_redeemer ~redeemer:(data_i 1)
      ~outputs:(List.init 9 (fun index -> data_i index))
      ~signatories:[ data_b "cust" ] ~lower:0 ~valid_range:(data_i 99)
  in
  assert_success_eval arts valid_claim;
  assert_success_eval arts valid_cancel;
  List.iter
    (fun (label, malformed) ->
      let outcome = Eval_reference.evaluate_validator_with_data arts malformed in
      assert_bool (label ^ ": " ^ Eval_reference.string_of_outcome outcome)
        (Eval_reference.is_failure outcome))
    [ ("wrong ScriptContext constructor tag", with_outer_tag 1 valid_claim);
      ("wrong nested TxInfo constructor tag", with_txinfo_tag 1 valid_claim);
      ( "outer ScriptContext extra field",
        mutate_context_fields (fun fields -> fields @ [ data_i 99 ]) valid_claim );
      ( "outer ScriptContext missing field",
        mutate_context_fields remove_last valid_claim );
      ( "TxInfo extra field",
        mutate_txinfo_fields (fun fields -> fields @ [ data_i 99 ]) valid_claim );
      ("TxInfo missing field", mutate_txinfo_fields remove_last valid_claim) ];
  assert_failure_eval arts
    (claim_context ~outputs:[ output ~address:"ben" ~lovelace:4 ]
       ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (claim_context ~outputs:[ output ~address:"other" ~lovelace:10 ]
       ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (claim_context
       ~outputs:[ output ~address:"ben" ~lovelace:5 ] ~signatories:[] ~lower:100);
  assert_failure_eval arts
    (claim_context ~outputs:[ output ~address:"ben" ~lovelace:5 ]
       ~signatories:[ "ben" ] ~lower:99);
  assert_success_eval arts
    (claim_context
       ~outputs:(List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1))
       ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 0)
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:(List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1)
                 @ [ data_i 99 ])
       ~signatories:[ data_b "ben" ] ~lower:100);
  assert_failure_eval arts
    (claim_context ~outputs:[ data_i 99 ] ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 1)
       ~outputs:(List.init 9 (fun index -> data_i index)) ~signatories:[]
       ~lower:0 ~valid_range:(data_i 99));
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 2) ~outputs:[]
       ~signatories:[ data_b "cust" ] ~lower:100
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ()));
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed") ~outputs:[]
       ~signatories:[ data_b "cust" ] ~lower:100
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ()));
  let pretty = String.length arts.uplc_text in
  let compact = Option.value ~default:0 (Option.map String.length arts.uplc_compact_text) in
  let map = Option.value ~default:0 (Option.map String.length arts.source_map_v3) in
  Printf.printf "redeemer dispatch claim/cancel M8 sizes: %d/%d/%d\n%!"
    pretty compact map;
  assert_bool "two-branch dispatcher pretty size is deployable" (pretty <= 240_000);
  assert_bool "two-branch dispatcher compact size is deployable" (compact <= 90_000);
  assert_bool "two-branch dispatcher map size is deployable" (map <= 220_000);
  let _sc, claim, cancel = dispatch_components () in
  let claim_arts, _ = assert_artifacts claim "dispatch-claim-only.uplc" in
  let cancel_arts, _ = assert_artifacts cancel "dispatch-cancel-only.uplc" in
  let size (f : Backend_artifacts.t) =
    (String.length f.uplc_text,
     Option.value ~default:0 (Option.map String.length f.uplc_compact_text),
     Option.value ~default:0 (Option.map String.length f.source_map_v3))
  in
  let claim_pretty, claim_compact, claim_map = size claim_arts in
  let cancel_pretty, cancel_compact, cancel_map = size cancel_arts in
  Printf.printf "redeemer dispatch branches: claim=%d/%d/%d cancel=%d/%d/%d\n%!"
    claim_pretty claim_compact claim_map cancel_pretty cancel_compact cancel_map;
  assert_bool "dispatch overhead pretty remains bounded"
    (pretty <= claim_pretty + cancel_pretty + 51_000);
  assert_bool "dispatch overhead compact remains bounded"
    (compact <= claim_compact + cancel_compact + 16_000);
  assert_bool "dispatch overhead source map remains bounded"
    (map <= claim_map + cancel_map + 24_000)

let test_signer_count_validation _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "count-done" 60)) in
  let call ?(authorized = [ Bytes.of_string "alice" ]) ?(threshold = 1)
      ?(max_signatories = 8) () =
    F.bounded_authorized_signer_count_at_least ~scope:sc ~context_var:"ctx"
      ~authorized ~threshold ~max_signatories
      ~loop_site:(site "validation-loop" 61)
      ~membership_site:(site "validation-membership" 62)
      ~sum_site:(site "validation-sum" 63)
      ~threshold_site:(site "validation-threshold" 64)
      ~overflow_site:(site "validation-overflow" 65) ~reject:"reject"
      ~overflow_reject:"overflow" ~success:done_f
  in
  let expect code result =
    match result with
    | Error e -> assert_equal code (F.error_code e)
    | Ok _ -> assert_failure (code ^ " input unexpectedly accepted")
  in
  expect "A4G-E-AUTHORIZED" (call ~authorized:[] ());
  expect "A4G-E-AUTHORIZED"
    (call ~authorized:[ Bytes.empty ] ());
  expect "A4G-E-DUPLICATE-AUTHORIZED"
    (call ~authorized:[ Bytes.of_string "alice"; Bytes.of_string "alice" ] ());
  expect "A4G-E-AUTHORIZED"
    (call
       ~authorized:(List.init 9 (fun i -> Bytes.of_string (string_of_int i)))
       ());
  expect "A4G-E-THRESHOLD" (call ~threshold:0 ());
  expect "A4G-E-THRESHOLD" (call ~threshold:2 ());
  expect "A4G-E-MAX-SIGNATORIES" (call ~max_signatories:(-1) ());
  expect "A4G-E-MAX-SIGNATORIES" (call ~max_signatories:9 ())

let test_signer_count_live_semantics _ =
  let fragment = signer_count_fragment () in
  let arts, locs = assert_artifacts fragment "authorized-count.uplc" in
  List.iter
    (fun (name, line) ->
      assert_equal (Some (loc line 2)) (List.assoc_opt name locs.loc_map))
    [ ("count-finish", 50); ("count-loop", 51);
      ("count-membership", 52); ("count-sum", 53);
      ("count-threshold", 54); ("count-overflow", 55) ];
  let ctx signatories = context ~outputs:[] ~signatories ~lower:0 in
  let direct_valid = ctx [ "alice"; "bob" ] in
  assert_success_eval arts direct_valid;
  List.iter
    (fun (label, malformed) ->
      let outcome = Eval_reference.evaluate_validator_with_data arts malformed in
      assert_bool (label ^ ": " ^ Eval_reference.string_of_outcome outcome)
        (Eval_reference.is_failure outcome))
    [ ("wrong ScriptContext constructor tag", with_outer_tag 1 direct_valid);
      ("wrong nested TxInfo constructor tag", with_txinfo_tag 1 direct_valid);
      ( "outer ScriptContext extra field",
        mutate_context_fields (fun fields -> fields @ [ data_i 99 ]) direct_valid );
      ( "outer ScriptContext missing field",
        mutate_context_fields remove_last direct_valid );
      ( "TxInfo extra field",
        mutate_txinfo_fields (fun fields -> fields @ [ data_i 99 ]) direct_valid );
      ("TxInfo missing field", mutate_txinfo_fields remove_last direct_valid) ];
  assert_failure_eval arts (ctx []);
  assert_failure_eval arts (ctx [ "alice" ]);
  assert_success_eval arts (ctx [ "alice"; "bob" ]);
  assert_success_eval arts (ctx [ "bob"; "other"; "carol" ]);
  assert_failure_eval arts (ctx [ "alice"; "alice"; "other" ]);
  assert_success_eval arts (ctx [ "alice"; "alice"; "bob"; "bob" ]);
  assert_failure_eval arts (ctx [ "other"; "other" ]);
  assert_success_eval arts
    (ctx [ "alice"; "other"; "other"; "other"; "other"; "other";
           "other"; "bob" ]);
  assert_failure_eval arts
    (ctx [ "alice"; "other"; "other"; "other"; "other"; "other";
           "other"; "bob"; "carol" ]);
  assert_failure_eval arts
    (context_data ~outputs:[] ~signatories:[ data_i 7 ] ~lower:0);
  let single = signer_count_fragment ~threshold:1 () in
  let single_arts, _ = assert_artifacts single "authorized-count-one.uplc" in
  assert_success_eval single_arts (ctx [ "alice"; "other" ]);
  assert_failure_eval single_arts
    (context_data ~outputs:[]
       ~signatories:[ data_b "alice"; data_i 7 ] ~lower:0);
  let dispatched = signer_count_dispatch_fragment () in
  let dispatch_arts, _ =
    assert_artifacts dispatched "authorized-count-dispatch.uplc"
  in
  let dispatched_context signatories =
    context_with_redeemer ~redeemer:(data_i 1)
      ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:0 ())
      ~outputs:[] ~signatories ~lower:0
  in
  assert_success_eval dispatch_arts
    (dispatched_context [ data_b "alice"; data_b "other" ]);
  assert_failure_eval dispatch_arts
    (dispatched_context [ data_b "alice"; data_i 7 ]);
  let zero_bound = signer_count_fragment ~threshold:1 ~max_signatories:0 () in
  let zero_arts, _ = assert_artifacts zero_bound "authorized-count-m0.uplc" in
  assert_failure_eval zero_arts (ctx []);
  assert_failure_eval zero_arts (ctx [ "alice" ]);
  assert_no_tselect (F.term fragment)

let test_signer_count_shape_size_and_determinism _ =
  let fragment = signer_count_fragment () in
  let term = F.term fragment in
  assert_equal 0 (count_prim C.PListLength term);
  assert_equal 32 (count_prim C.PTailList term);
  assert_equal 6 (count_prim C.PNullList term);
  assert_equal 16
    (count_prim_containing C.PTailList (encoded_name "shape_txinfo_tail_k")
       term);
  assert_equal 0
    (count_prim_containing C.PTailList
       (encoded_name "shape_script_context_tail_k") term);
  assert_equal 0
    (count_prim_containing C.PNullList
       (encoded_name "shape_script_context_null_k") term);
  assert_equal 1
    (count_prim_containing C.PNullList (encoded_name "shape_txinfo_null_k")
       term);
  assert_equal 3 (count_prim C.PUnBData term);
  assert_equal 2 (count_prim C.PEqualsByteString term);
  assert_equal 1 (count_prim C.PAdd term);
  assert_equal 1 (count_prim C.PSub term);
  assert_equal 2 (count_prim C.PLte term);
  assert_equal 1 (count_prim C.PMkNilData term);
  assert_equal 3 (count_prim C.PBData term);
  assert_equal 3 (count_prim C.PMkCons term);
  let arts, locs = assert_artifacts fragment "authorized-count-shape.uplc" in
  let overflow_bound_k =
    let needle = encoded_name "signer_overflow_bound_k" in
    match
      List.find_opt
        (fun (name, location) ->
          location.Cabol_common.Ast.line_start = 55 && contains ~needle name)
        locs.use_locs
    with
    | Some (name, _) -> name
    | None -> assert_failure "attributed signer overflow continuation is absent"
  in
  (match find_cont overflow_bound_k term with
   | Some
       ( [ bound_result ],
         C.TIf
           ( C.TVar tested,
             C.TError "too many signatories",
             allowed_branch ),
         C.TPrimApp
           ( C.PLte,
             [ C.TVar _remaining; C.TValue (C.VInt 0) ],
             continuation ) ) ->
       assert_equal bound_result tested;
       assert_equal overflow_bound_k continuation;
       assert_equal 0 (count_prim C.PHeadList (C.TError "too many signatories"));
       assert_equal 0 (count_prim C.PUnBData (C.TError "too many signatories"));
       assert_bool "in-bound signer branch projects its head"
         (count_prim C.PHeadList allowed_branch > 0);
       assert_bool "in-bound signer branch validates bytes"
         (count_prim C.PUnBData allowed_branch > 0)
   | _ -> assert_failure "signer overflow is not checked before M+1 projection");
  let pretty = String.length arts.uplc_text in
  let compact =
    Option.value ~default:0 (Option.map String.length arts.uplc_compact_text)
  in
  let map =
    Option.value ~default:0 (Option.map String.length arts.source_map_v3)
  in
  Printf.printf "authorized count M3/N8 sizes: %d/%d/%d\n%!" pretty compact map;
  assert_bool "authorized count pretty size is bounded" (pretty <= 80_000);
  assert_bool "authorized count compact size is bounded" (compact <= 50_000);
  assert_bool "authorized count map size is bounded" (map <= 80_000);
  let authorized8 = List.init 8 (fun index -> "key-" ^ string_of_int index) in
  let fragment8 =
    signer_count_fragment ~authorized:authorized8 ~threshold:4 ()
  in
  let arts8, _ = assert_artifacts fragment8 "authorized-count-m8.uplc" in
  let pretty8 = String.length arts8.uplc_text in
  let compact8 =
    Option.value ~default:0 (Option.map String.length arts8.uplc_compact_text)
  in
  let map8 =
    Option.value ~default:0 (Option.map String.length arts8.source_map_v3)
  in
  Printf.printf "authorized count M8/N8 sizes: %d/%d/%d\n%!"
    pretty8 compact8 map8;
  assert_bool "M8 authorized count pretty size is bounded" (pretty8 <= 80_000);
  assert_bool "M8 authorized count compact size is bounded" (compact8 <= 50_000);
  assert_bool "M8 authorized count map size is bounded" (map8 <= 80_000);
  assert_bool "authorized-axis pretty growth is linear and bounded"
    (pretty8 <= pretty + 20_000);
  assert_bool "authorized-axis compact growth is linear and bounded"
    (compact8 <= compact + 12_000);
  assert_bool "authorized-axis map growth is linear and bounded"
    (map8 <= map + 20_000);
  assert_bool "authorized count has attributed generated names"
    (locs.use_locs <> []);
  let other = signer_count_fragment () in
  let other_locs = get (F.to_source_map_locs ~output_file:"authorized-count-shape.uplc" other) in
  let other_arts = compile other other_locs in
  let other_artifacts =
    match other_arts.artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "deterministic authorized count compile failed"
  in
  assert_equal (Cps_pp.term_to_string term)
    (Cps_pp.term_to_string (F.term other));
  assert_equal locs.loc_map other_locs.loc_map;
  assert_equal locs.use_locs other_locs.use_locs;
  assert_equal arts.uplc_text other_artifacts.uplc_text;
  assert_equal arts.uplc_compact_text other_artifacts.uplc_compact_text;
  assert_equal arts.source_map_v3 other_artifacts.source_map_v3;
  assert_equal arts.build_fingerprint other_artifacts.build_fingerprint

let uplc_nodes term =
  let rec go = function
    | U.Var _ | U.Constant _ | U.Error | U.Builtin _ -> 1
    | U.Delay t | U.Force t -> 1 + go t
    | U.Lambda (_, t) -> 1 + go t
    | U.Apply (a, b) -> 1 + go a + go b
  in
  go term

let test_sizes_attribution_and_determinism _ =
  let compile_m m =
    let composed = fragment ~minimum:0 ~max_outputs:m () in
    assert_artifacts composed (Printf.sprintf "m%d.uplc" m)
  in
  let a0, _ = compile_m 0 in
  let a1, _ = compile_m 1 in
  let a4, _ = compile_m 4 in
  let a8, l8 = compile_m 8 in
  let sizes (a : Backend_artifacts.t) =
    (String.length a.uplc_text,
     Option.value ~default:0 (Option.map String.length a.uplc_compact_text),
     Option.value ~default:0 (Option.map String.length a.source_map_v3),
     uplc_nodes a.uplc_program.term)
  in
  let p0, c0, m0, n0 = sizes a0 in
  let p1, c1, m1, n1 = sizes a1 in
  let p4, c4, m4, n4 = sizes a4 in
  let p8, c8, m8, n8 = sizes a8 in
  Printf.printf "A4g-S1 sizes: M0=%d/%d/%d M1=%d/%d/%d M4=%d/%d/%d M8=%d/%d/%d\n%!"
    p0 c0 m0 p1 c1 m1 p4 c4 m4 p8 c8 m8;
  assert_bool "pretty size is bounded" (p8 <= 120_000);
  assert_bool "compact size is bounded" (c8 < 50_000);
  assert_bool "map size is bounded" (m8 <= 100_000);
  assert_bool "pretty scaling is bounded" (p8 <= p0 + 2_000);
  assert_bool "compact scaling is bounded" (c8 <= c0 + 2_000);
  assert_bool "map scaling is bounded" (m8 <= m0 + 5_000);
  assert_bool "node scaling is bounded" (n8 <= n0 + 20);
  assert_bool "intermediate node scaling is bounded"
    (n1 <= n0 + 20 && n4 <= n0 + 20);
  assert_bool "source-map use locations are non-empty" (l8.use_locs <> []);
  List.iter
    (fun (name, loc) -> assert_equal (Some loc) (List.assoc_opt name l8.loc_map))
    l8.use_locs;
  assert_bool "overflow generated use is attributed"
    (List.exists
       (fun (name, loc) -> name <> "paid-overflow"
          && loc.Cabol_common.Ast.line_start = 25)
       l8.use_locs);
  assert_bool "source map is real"
    (match a8.source_map_v3 with
     | Some map ->
         String.length map > 0 && contains ~needle:source_file map
         && contains ~needle:"a4g_" map
     | None -> false);
  let f_a = paid_fragment ~minimum:0 ~max_outputs:8 () in
  let f_b = paid_fragment ~minimum:0 ~max_outputs:8 () in
  let la = get (F.to_source_map_locs ~output_file:"same.uplc" f_a) in
  let lb = get (F.to_source_map_locs ~output_file:"same.uplc" f_b) in
  assert_equal (Cps_pp.term_to_string (F.term f_a)) (Cps_pp.term_to_string (F.term f_b));
  assert_equal la.loc_map lb.loc_map;
  assert_equal la.use_locs lb.use_locs;
  let aa, _ = assert_artifacts f_a "same.uplc" in
  let bb, _ = assert_artifacts f_b "same.uplc" in
  assert_equal aa.uplc_text bb.uplc_text;
  assert_equal aa.uplc_compact_text bb.uplc_compact_text;
  assert_equal aa.source_map_v3 bb.source_map_v3;
  assert_equal aa.build_fingerprint bb.build_fingerprint

(* Milestone 3A: one raw outer decoder feeds the extracted predicate and
   dispatch cores.  These tests intentionally stay in this backend fixture;
   no frontend adapter is part of 3A. *)
let decoded_fragment ?(projection = None) callback =
  let sc = scope () in
  get
    (F.with_decoded_context ~scope:sc ~context_var:"ctx"
       ~decoder_use_site:(site "decoded-context" 200)
       ~stable_projection_site:projection ~reject:"malformed context"
       ~body:callback)

let test_s02_script_info_table _ =
  let canonical =
    data_constr P.ScriptInfo.spending_tag
      [ data_constr 0 []; data_constr P.Maybe.nothing_tag [] ]
  in
  let cases =
    [ ("canonical Spending", canonical, `Unit);
      ("wrong tag", data_constr 0 [ data_i 0; data_i 0 ], `Failure);
      ("zero fields", data_constr P.ScriptInfo.spending_tag [], `Failure);
      ("one field", data_constr P.ScriptInfo.spending_tag [ data_i 0 ], `Failure);
      ( "three fields",
        data_constr P.ScriptInfo.spending_tag [ data_i 0; data_i 0; data_i 0 ],
        `Failure );
      ("non-Constr", data_i 0, `Failure) ]
  in
  let routes =
    let callback =
      decoded_fragment (fun _ ->
          F.unit_success ~scope:(scope ()) ~site:(site "s02-callback" 370))
    in
    [ ("wrap_context", paid_fragment ~minimum:0 ~max_outputs:0 (),
       context_data ~outputs:[] ~signatories:[] ~lower:100, 1);
      ("with_decoded_context", callback,
       context_data ~outputs:[] ~signatories:[] ~lower:100, 1);
      ("direct claim/cancel", dispatch_fragment (),
       context_with_redeemer ~redeemer:(data_i 1) ~valid_range:(data_i 99)
         ~outputs:[] ~signatories:[ data_b "cust" ] ~lower:100, 5);
      ("composed M8", fragment (),
       context ~outputs:(List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1))
         ~signatories:[ "ben" ] ~lower:100, 3) ]
  in
  List.iter
    (fun (route, fragment, valid_context, expected_calls) ->
      let arts, locs = assert_artifacts fragment (route ^ ".uplc") in
      assert_canonical_gate ~calls:expected_calls fragment locs;
      assert_bool (route ^ ": finalized term retains a free reserved marker")
        (not (List.mem script_info_gate_hole (cps_free_vars [] (F.term fragment))));
      List.iter
        (fun (label, script_info, expected) ->
          assert_equal expected
            (strict_eval arts (replace_script_info script_info valid_context))
            ~msg:(route ^ ": " ^ label))
        cases)
    routes;
  let make_seeded_names () =
    get
      (F.with_decoded_context ~scope:(scope ()) ~context_var:"a0"
         ~decoder_use_site:(site "s02-name-collision" 371)
         ~stable_projection_site:(Some (site "a1" 372)) ~reject:"bad"
         ~body:(fun _ ->
           F.unit_success ~scope:(scope ()) ~site:(site "s02-name-done" 373)))
  in
  let seeded_a = make_seeded_names () in
  let seeded_b = make_seeded_names () in
  let seeded_locs_a =
    get (F.to_source_map_locs ~output_file:"s02-name.uplc" seeded_a)
  in
  let seeded_locs_b =
    get (F.to_source_map_locs ~output_file:"s02-name.uplc" seeded_b)
  in
  let seeded_arts_a =
    match (compile_with_context "a0" seeded_a seeded_locs_a).artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "a0/a1 callback compilation failed"
  in
  let seeded_arts_b =
    match (compile_with_context "a0" seeded_b seeded_locs_b).artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "deterministic a0/a1 callback compilation failed"
  in
  assert_canonical_gate ~calls:1 seeded_a seeded_locs_a;
  assert_equal seeded_locs_a.loc_map seeded_locs_b.loc_map;
  assert_equal seeded_locs_a.use_locs seeded_locs_b.use_locs;
  assert_equal seeded_locs_a.use_site_names seeded_locs_b.use_site_names;
  assert_equal seeded_arts_a.uplc_text seeded_arts_b.uplc_text;
  assert_equal seeded_arts_a.uplc_compact_text seeded_arts_b.uplc_compact_text;
  assert_equal seeded_arts_a.source_map_v3 seeded_arts_b.source_map_v3;
  assert_equal seeded_arts_a.build_fingerprint seeded_arts_b.build_fingerprint;
  assert_equal (Some (loc 372 2)) (List.assoc_opt "a1" seeded_locs_a.loc_map);
  assert_equal `Unit
    (strict_eval seeded_arts_a
       (context_data ~outputs:[] ~signatories:[] ~lower:100));
  let seeded_gate_name, seeded_gate, _ =
    match gate_binding (F.term seeded_a) with
    | Some value -> value
    | None -> assert_failure "seeded callback gate is missing"
  in
  List.iter
    (fun name ->
      assert_bool "seeded public name was reused by a private gate binder"
        (name <> "a0" && name <> "a1"))
    (seeded_gate_name :: gate_names seeded_gate)

let test_s02_effective_gate_mutations _ =
  let fragment = paid_fragment ~minimum:0 ~max_outputs:0 () in
  let locs = get (F.to_source_map_locs ~output_file:"s02-mutants.uplc" fragment) in
  let valid = context_data ~outputs:[] ~signatories:[] ~lower:100 in
  let wrong_tag = data_constr 0 [ data_i 0; data_i 0 ] in
  let one_field = data_constr P.ScriptInfo.spending_tag [ data_i 0 ] in
  let three_fields =
    data_constr P.ScriptInfo.spending_tag [ data_i 0; data_i 0; data_i 0 ]
  in
  let compile_mutant label term =
    match (compile_term term locs).artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure (label ^ " did not compile")
  in
  let expect_compile_rejection label term =
    match (compile_term term locs).artifacts with
    | None -> ()
    | Some _ -> assert_failure (label ^ " unexpectedly compiled")
  in
  let remove_one_gate_call term =
    let gate_name, _, _ =
      match gate_binding term with
      | Some value -> value
      | None -> assert_failure "gate-call mutant source has no gate"
    in
    let removed, changed =
      map_first_term
        (function C.TApp (C.TVar name, [ _; _ ]) -> name = gate_name | _ -> false)
        (fun _ -> C.TVar "__a4g_script_info_gate_hole")
        term
    in
    if not changed then assert_failure "gate-call mutation target is missing";
    removed
  in
  let removed = remove_one_gate_call (F.term fragment) in
  assert_bool "removed gate call was not rejected structurally"
    (not (gate_contract_valid ~calls:1 removed));
  expect_compile_rejection "reserved free gate hole" removed;
  let tag_mutant =
    rebuild_closed_gate fragment mutate_expected_spending_tag (fun _ body -> body)
  in
  assert_bool "wrong Spending tag mutant was not rejected structurally"
    (not (gate_contract_valid ~calls:1 tag_mutant));
  let tag_arts = compile_mutant "wrong Spending tag mutant" tag_mutant in
  assert_equal `Failure (strict_eval tag_arts valid);
  assert_equal `Unit
    (strict_eval tag_arts (replace_script_info wrong_tag valid));
  List.iter
    (fun (label, expected_shape, malformed_shape) ->
      let mutant =
        rebuild_closed_gate fragment
          (mutate_script_info_arity expected_shape) (fun _ body -> body)
      in
      assert_bool (label ^ " was not rejected structurally")
        (not (gate_contract_valid ~calls:1 mutant));
      let arts = compile_mutant label mutant in
      assert_equal `Failure (strict_eval arts valid);
      assert_equal `Unit
        (strict_eval arts (replace_script_info malformed_shape valid)))
    [ ("one-field ScriptInfo mutant", 1, one_field);
      ("three-field ScriptInfo mutant", 3, three_fields) ];
  let early_callback =
    rebuild_closed_gate fragment mutate_callback_before_acceptance
      (fun _ body -> body)
  in
  assert_bool "early callback mutant was not rejected structurally"
    (not (gate_contract_valid ~calls:1 early_callback));
  let early_arts = compile_mutant "early callback mutant" early_callback in
  assert_equal `Unit
    (strict_eval early_arts (replace_script_info wrong_tag valid));
  assert_equal `Unit
    (strict_eval early_arts (replace_script_info one_field valid))

let decoded_paid_fragment () =
  decoded_fragment (fun context ->
      let sc = scope () in
      let unit_success =
        get (F.unit_success ~scope:sc ~site:(site "3b-paid-success" 300))
      in
      let paid =
        get
          (F.bounded_value_paid_to_at_least_in_context ~context
             ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:5
             ~max_outputs:8 ~loop_site:(site "3b-paid-loop" 301)
             ~projection_site:(site "3b-paid-projection" 302)
             ~filter_site:(site "3b-paid-filter" 303)
             ~sum_site:(site "3b-paid-sum" 304)
             ~threshold_site:(site "3b-paid-threshold" 305)
             ~overflow_site:(site "3b-paid-overflow" 306)
             ~reject:"3b paid below minimum"
             ~overflow_reject:"3b too many outputs" ~success:unit_success)
      in
      let validity =
        get
          (F.validity_starts_at_or_after_in_context ~context ~deadline:100
             ~site:(site "3b-paid-validity" 307) ~reject:"3b too early"
             ~success:paid)
      in
      F.signer_present_in_context ~context ~pkh:(Bytes.of_string "ben")
        ~site:(site "3b-paid-signer" 308) ~reject:"3b signer missing"
        ~success:validity)

let decoded_count_dispatch_fragment () =
  decoded_fragment ~projection:(Some (site "3b-count-projection" 320))
    (fun context ->
      let sc = scope () in
      let branch prefix authorized threshold base =
        let done_f =
          get (F.unit_success ~scope:sc ~site:(site (prefix ^ "-success") base))
        in
        get
          (F.bounded_authorized_signer_count_at_least_in_context ~context
             ~authorized:(List.map Bytes.of_string authorized) ~threshold
             ~max_signatories:8 ~loop_site:(site (prefix ^ "-loop") (base + 1))
             ~membership_site:(site (prefix ^ "-membership") (base + 2))
             ~sum_site:(site (prefix ^ "-sum") (base + 3))
             ~threshold_site:(site (prefix ^ "-threshold") (base + 4))
             ~overflow_site:(site (prefix ^ "-overflow") (base + 5))
             ~reject:(prefix ^ " insufficient signers")
             ~overflow_reject:(prefix ^ " too many signers") ~success:done_f)
      in
      let claim = branch "3b-claim" [ "alice"; "bob"; "carol" ] 2 321 in
      let cancel = branch "3b-cancel" [ "custodian" ] 1 330 in
      F.dispatch_redeemer_int_in_context ~context ~first_tag:7
        ~first_branch_site:(site "3b-claim-branch" 340) ~first_branch:claim
        ~second_tag:9 ~second_branch_site:(site "3b-cancel-branch" 341)
        ~second_branch:cancel ~dispatch_site:(site "3b-count-dispatch" 342)
        ~reject:"3b unknown redeemer")

let decoded_dispatch_fragment () =
  decoded_fragment ~projection:(Some (site "decoded-projection" 201))
    (fun context ->
      let sc = scope () in
      let claim_done = get (F.unit_success ~scope:sc ~site:(site "3a-claim-done" 202)) in
      let claim_valid =
        get
          (F.validity_starts_at_or_after_in_context ~context ~deadline:100
             ~site:(site "3a-claim-validity" 203) ~reject:"claim early"
             ~success:claim_done)
      in
      let claim =
        get
          (F.signer_present_in_context ~context
             ~pkh:(Bytes.of_string "ben") ~site:(site "3a-claim-signer" 204)
             ~reject:"claim signer" ~success:claim_valid)
      in
      let cancel_done =
        get (F.unit_success ~scope:sc ~site:(site "3a-cancel-done" 205))
      in
      let cancel =
        get
          (F.signer_present_in_context ~context
             ~pkh:(Bytes.of_string "cust") ~site:(site "3a-cancel-signer" 206)
             ~reject:"cancel signer" ~success:cancel_done)
      in
      F.dispatch_redeemer_int_in_context ~context ~first_tag:0
        ~first_branch_site:(site "3a-claim-branch" 207) ~first_branch:claim
        ~second_tag:1 ~second_branch_site:(site "3a-cancel-branch" 208)
        ~second_branch:cancel ~dispatch_site:(site "3a-dispatch" 209)
        ~reject:"unknown 3A redeemer")

let decoded_signer_generated site_name =
  generated_at site_name
    [ ("signer_null_k", 0); ("signer_is_nil", 0);
      ("signer_head_k", 0); ("signer_head", 0);
      ("signer_unb_k", 0); ("signer_bytes", 0);
      ("signer_equals_k", 0); ("signer_equal", 0);
      ("signer_tail_k", 0); ("signer_tail", 0);
      ("signer_self", 0); ("signer_xs", 0);
      ("signer_remaining", 0); ("signer_found", 0);
      ("signer_bound_k", 0); ("signer_over_bound", 0);
      ("signer_next_found", 0); ("signer_decrement_k", 0);
      ("signer_remaining2", 0); ("signer_loop", 0);
      ("signer_list_k", 0); ("signer_list", 0) ]

let decoded_validity_generated () =
  generated_at "3a-claim-validity"
    [ ("validity_range_unconstr_k", 0); ("validity_range_pair", 0);
      ("validity_range_tag_k", 0); ("validity_range_tag", 0);
      ("validity_range_tag_equals_k", 0);
      ("validity_range_tag_equals", 0);
      ("validity_range_fields_k", 0); ("validity_range_fields", 0);
      ("validity_lower_data_k", 0); ("validity_lower_k", 0);
      ("validity_compare_k", 0) ]

let decoded_validity_generated_at site_name =
  generated_at site_name
    [ ("validity_range_unconstr_k", 0); ("validity_range_pair", 0);
      ("validity_range_tag_k", 0); ("validity_range_tag", 0);
      ("validity_range_tag_equals_k", 0);
      ("validity_range_tag_equals", 0);
      ("validity_range_fields_k", 0); ("validity_range_fields", 0);
      ("validity_lower_data_k", 0); ("validity_lower_k", 0);
      ("validity_compare_k", 0) ]

let paid_adapter_roles =
  [ ("paid_outputs_list_k", 0); ("paid_outputs_list", 0);
    ("paid_sum_identity", 0); ("paid_threshold_k", 0);
    ("paid_threshold_acc", 0); ("paid_threshold_result", 0);
    ("paid_threshold_ok", 0); ("paid_loop", 0);
    ("paid_loop_self", 0); ("paid_loop_xs", 0); ("paid_loop_acc", 0);
    ("paid_loop_remaining", 0); ("paid_loop_null_k", 0);
    ("paid_loop_is_nil", 0); ("paid_overflow_bound_k", 0);
    ("paid_overflow_bound_result", 0); ("paid_loop_decrement_k", 0);
    ("paid_loop_remaining2", 0); ("paid_sum_next_acc_k", 0);
    ("paid_sum_next_acc", 0); ("paid_loop_tail_k", 0);
    ("paid_loop_tail", 0); ("paid_projection_head_k", 0);
    ("paid_projection_head", 0); ("paid_projection_txout_pair_k", 0);
    ("paid_projection_txout_pair", 0); ("paid_projection_addr_fields_k", 0);
    ("paid_projection_addr_fields", 0); ("paid_projection_addr_data_k", 0);
    ("paid_projection_addr_data", 0); ("paid_projection_addr_k", 0);
    ("paid_projection_addr", 0); ("paid_projection_rest_k", 0);
    ("paid_projection_rest", 0); ("paid_projection_value_data_k", 0);
    ("paid_projection_value_data", 0); ("paid_projection_value_pair_k", 0);
    ("paid_projection_value_pair", 0); ("paid_projection_value_fields_k", 0);
    ("paid_projection_value_fields", 0); ("paid_projection_lov_data_k", 0);
    ("paid_projection_lov_data", 0); ("paid_projection_lov_k", 0);
    ("paid_projection_lov", 0); ("paid_filter_equals_k", 0);
    ("paid_filter_matches", 0); ("paid_sum_add_k", 0); ("paid_sum_acc2", 0) ]

let count_adapter_prefix_roles =
  [ ("signers_list", 0); ("authorized_threshold_k", 0);
    ("authorized_final_count", 0); ("authorized_threshold_result_k", 0);
    ("authorized_threshold_result", 0); ("authorized_loop", 0);
    ("authorized_loop_self", 0); ("authorized_loop_xs", 0);
    ("authorized_loop_count", 0); ("authorized_null_k", 0);
    ("authorized_is_nil", 0); ("authorized_head_k", 0);
    ("authorized_head_data", 0); ("authorized_unb_k", 0);
    ("authorized_key", 0); ("membership_found_k", 0);
    ("membership_found", 0); ("authorized_sum_add_k", 0);
    ("authorized_sum_incremented", 0); ("authorized_sum_next_k", 0);
    ("authorized_sum_next", 0); ("authorized_tail_runtime_k", 0);
    ("authorized_tail_runtime", 0); ("membership_loop", 0);
    ("membership_loop_self", 0); ("membership_loop_xs", 0);
    ("membership_null_k", 0); ("membership_is_nil", 0);
    ("membership_head_k", 0); ("membership_head_data", 0);
    ("membership_unb_k", 0); ("membership_actual", 0);
    ("membership_equals_k", 0); ("membership_equal", 0);
    ("membership_tail_k", 0); ("membership_tail", 0);
    ("authorized_ready_k", 0); ("authorized_list", 0) ]

let count_adapter_suffix_roles =
  [ ("signer_validate_loop", 0); ("signer_validate_self", 0);
    ("signer_validate_xs", 0); ("signer_validate_remaining", 0);
    ("signer_validate_null_k", 0); ("signer_validate_is_nil", 0);
    ("signer_overflow_bound_k", 0); ("signer_overflow_bound", 0);
    ("signer_validate_head_k", 0); ("signer_validate_head", 0);
    ("signer_validate_unb_k", 0); ("signer_validate_bytes", 0);
    ("signer_validate_equals_k", 0); ("signer_validate_equals", 0);
    ("signer_validate_tail_k", 0); ("signer_validate_tail", 0);
    ("signer_validate_decrement_k", 0); ("signer_validate_remaining2", 0);
    ("signers_list_k", 0) ]

let rec list_take n = function
  | _ when n <= 0 -> []
  | [] -> []
  | head :: rest -> head :: list_take (n - 1) rest

let rec list_drop n values =
  if n <= 0 then values
  else match values with [] -> [] | _ :: rest -> list_drop (n - 1) rest

let list_sub values start length =
  list_take length (list_drop start values)

let generated_authorized_axis site_name authorized_length =
  List.flatten
    (List.map
       (fun index ->
         generated_at site_name
           [ ("authorized_tail_k", index); ("authorized_tail", index);
             ("authorized_data_k", index); ("authorized_data", index);
             ("authorized_cons_k", index); ("authorized_cons", index) ])
       (List.init authorized_length (fun index -> index)))
  @ generated_at site_name
      [ ("authorized_nil_k", authorized_length);
        ("authorized_nil", authorized_length) ]

let paid_adapter_generated ~projection_site ~sum_site ~threshold_site ~loop_site
    ~overflow_site ~filter_site =
  let at site_name roles = generated_at site_name roles in
  at projection_site (list_sub paid_adapter_roles 0 2)
  @ at sum_site (list_sub paid_adapter_roles 2 1)
  @ at threshold_site (list_sub paid_adapter_roles 3 4)
  @ at loop_site (list_sub paid_adapter_roles 7 7)
  @ at overflow_site (list_sub paid_adapter_roles 14 2)
  @ at loop_site (list_sub paid_adapter_roles 16 2)
  @ at sum_site (list_sub paid_adapter_roles 18 2)
  @ at loop_site (list_sub paid_adapter_roles 20 2)
  @ at projection_site (list_sub paid_adapter_roles 22 22)
  @ at filter_site (list_sub paid_adapter_roles 44 2)
  @ at sum_site (list_sub paid_adapter_roles 46 2)

let count_adapter_generated ~loop_site ~membership_site ~sum_site
    ~threshold_site ~overflow_site authorized_length =
  let at site_name roles = generated_at site_name roles in
  at loop_site [ List.hd count_adapter_prefix_roles ]
  @ at threshold_site (list_sub count_adapter_prefix_roles 1 4)
  @ at loop_site (list_sub count_adapter_prefix_roles 5 3)
  @ at sum_site (list_sub count_adapter_prefix_roles 8 1)
  @ at loop_site (list_sub count_adapter_prefix_roles 9 4)
  @ at membership_site (list_sub count_adapter_prefix_roles 13 4)
  @ at sum_site (list_sub count_adapter_prefix_roles 17 4)
  @ at loop_site (list_sub count_adapter_prefix_roles 21 2)
  @ at membership_site (list_sub count_adapter_prefix_roles 23 13)
  @ at loop_site (list_sub count_adapter_prefix_roles 36 2)
  @ generated_authorized_axis loop_site authorized_length
  @ at loop_site (list_sub count_adapter_suffix_roles 0 6)
  @ at overflow_site (list_sub count_adapter_suffix_roles 6 2)
  @ at loop_site (list_sub count_adapter_suffix_roles 8 2)
  @ at membership_site (list_sub count_adapter_suffix_roles 10 4)
  @ at loop_site (list_sub count_adapter_suffix_roles 14 4)
  @ at loop_site [ List.nth count_adapter_suffix_roles 18 ]

let count_adapter_use_groups ~loop_site ~loop_line ~membership_site
    ~membership_line ~sum_site ~sum_line ~threshold_site ~threshold_line
    ~overflow_site ~overflow_line authorized_length =
  let names =
    count_adapter_generated ~loop_site ~membership_site ~sum_site
      ~threshold_site ~overflow_site authorized_length
  in
  let axis_start = 38 in
  let axis_groups =
    List.mapi
      (fun index _ ->
        ( loop_site, loop_line,
          list_sub names (axis_start + (index * 6)) 6 ))
      (List.init authorized_length (fun index -> index))
  in
  [ (loop_site, loop_line, list_sub names 0 1);
    (threshold_site, threshold_line, list_sub names 1 4);
    (loop_site, loop_line, list_sub names 5 3);
    (sum_site, sum_line, list_sub names 8 1);
    (loop_site, loop_line, list_sub names 9 4);
    (membership_site, membership_line, list_sub names 13 4);
    (sum_site, sum_line, list_sub names 17 4);
    (loop_site, loop_line, list_sub names 21 2);
    (membership_site, membership_line, list_sub names 23 13);
    (loop_site, loop_line, list_sub names 36 2) ]
  @ axis_groups
  @ [ (loop_site, loop_line,
       list_sub names (axis_start + (authorized_length * 6)) 2);
      (loop_site, loop_line,
       list_sub names (axis_start + (authorized_length * 6) + 2) 6);
      (overflow_site, overflow_line,
       list_sub names (axis_start + (authorized_length * 6) + 8) 2);
      (loop_site, loop_line,
       list_sub names (axis_start + (authorized_length * 6) + 10) 2);
      (membership_site, membership_line,
       list_sub names (axis_start + (authorized_length * 6) + 12) 4);
      (loop_site, loop_line,
       list_sub names (axis_start + (authorized_length * 6) + 16) 4);
      (loop_site, loop_line,
       list_sub names (axis_start + (authorized_length * 6) + 20) 1) ]

let expected_generated_use_locs groups =
  List.flatten
    (List.map
       (fun (_, line, names) ->
         List.map (fun name -> (name, loc line 2)) names)
       groups)

let assert_exact_names expected actual =
  let rec first_mismatch index left right =
    match left, right with
    | [], [] -> None
    | expected_name :: _, actual_name :: _ when expected_name <> actual_name ->
        Some (index, expected_name, actual_name)
    | _ :: expected_rest, _ :: actual_rest ->
        first_mismatch (index + 1) expected_rest actual_rest
    | _ -> Some (index, "<end>", "<end>")
  in
  match first_mismatch 0 expected actual with
  | None -> ()
  | Some (index, expected_name, actual_name) ->
      assert_failure
        (Printf.sprintf "generated-name mismatch at %d: expected %s, got %s"
           index expected_name actual_name)

let assert_exact_use_locs expected actual =
  let rec first_mismatch index left right =
    match left, right with
    | [], [] -> None
    | (expected_name, expected_loc) :: _,
      (actual_name, actual_loc) :: _
      when expected_name <> actual_name
           || expected_loc <> actual_loc ->
        Some (index, expected_name, actual_name)
    | _ :: expected_rest, _ :: actual_rest ->
        first_mismatch (index + 1) expected_rest actual_rest
    | _ -> Some (index, "<end>", "<end>")
  in
  match first_mismatch 0 expected actual with
  | None -> ()
  | Some (index, expected_name, actual_name) ->
      assert_failure
        (Printf.sprintf "generated-use-location mismatch at %d: expected %s, got %s"
           index expected_name actual_name)

let decoded_outer_generated () =
  generated_at "decoded-context"
    [ ("context_unconstr_k", 0); ("context_pair", 0);
      ("context_tag_k", 0); ("context_tag", 0);
      ("context_tag_equals_k", 0); ("context_tag_equals", 0);
      ("context_fields_k", 0); ("context_fields", 0) ]
  @ generated_pairs "decoded-context" "shape_script_context_tail_k"
      "shape_script_context_tail"
      (List.init (P.ScriptContext.script_info_idx + 1) (fun index -> index + 1))
  @ generated_at "decoded-context"
      [ ("shape_script_context_null_k", 0);
        ("shape_script_context_is_null", 0); ("txinfo_head_k", 0);
        ("txinfo", 0); ("redeemer_head_k", 0); ("redeemer", 0);
        ("txinfo_unconstr_k", 0); ("txinfo_pair", 0);
        ("txinfo_tag_k", 0); ("txinfo_tag", 0);
        ("txinfo_tag_equals_k", 0); ("txinfo_tag_equals", 0);
        ("txinfo_fields_k", 0); ("txinfo_fields", 0) ]
  @ generated_pairs "decoded-context" "shape_txinfo_tail_k"
      "shape_txinfo_tail"
      (List.init (P.TxInfo.treasury_donation + 1)
         (fun index -> index + 1))
  @ generated_at "decoded-context"
      [ ("shape_txinfo_null_k", 0); ("shape_txinfo_is_null", 0);
        ("outputs_head_k", 0); ("outputs", 0);
        ("valid_range_head_k", 0); ("valid_range", 0);
        ("signatories_head_k", 0); ("signatories", 0) ]

let expected_decoded_3b_paid_generated () =
  decoded_signer_generated "3b-paid-signer"
  @ decoded_validity_generated_at "3b-paid-validity"
  @ paid_adapter_generated ~projection_site:"3b-paid-projection"
      ~sum_site:"3b-paid-sum" ~threshold_site:"3b-paid-threshold"
      ~loop_site:"3b-paid-loop" ~overflow_site:"3b-paid-overflow"
      ~filter_site:"3b-paid-filter"
  @ decoded_outer_generated ()

let expected_decoded_3b_count_generated () =
  generated_at "3b-count-projection"
    [ ("redeemer_int_k", 0); ("redeemer_int", 0) ]
  @ generated_at "3b-count-dispatch"
      [ ("redeemer_first_equals_k", 0);
        ("redeemer_first_equals", 0);
        ("redeemer_second_equals_k", 0);
        ("redeemer_second_equals", 0) ]
  @ count_adapter_generated ~loop_site:"3b-claim-loop"
      ~membership_site:"3b-claim-membership" ~sum_site:"3b-claim-sum"
      ~threshold_site:"3b-claim-threshold" ~overflow_site:"3b-claim-overflow" 3
  @ count_adapter_generated ~loop_site:"3b-cancel-loop"
      ~membership_site:"3b-cancel-membership" ~sum_site:"3b-cancel-sum"
      ~threshold_site:"3b-cancel-threshold" ~overflow_site:"3b-cancel-overflow" 1
  @ decoded_outer_generated ()

let expected_decoded_3a_generated () =
  generated_at "decoded-projection"
    [ ("redeemer_int_k", 0); ("redeemer_int", 0) ]
  @ generated_at "3a-dispatch"
      [ ("redeemer_first_equals_k", 0);
        ("redeemer_first_equals", 0);
        ("redeemer_second_equals_k", 0);
        ("redeemer_second_equals", 0) ]
  @ decoded_signer_generated "3a-claim-signer"
  @ decoded_validity_generated ()
  @ decoded_signer_generated "3a-cancel-signer"
  @ decoded_outer_generated ()

let expected_decoded_3a_loc_map () =
  let stable name line = [ (name, loc line 2) ] in
  let generated names line = List.map (fun name -> (name, loc line 2)) names in
  stable "decoded-projection" 201
  @ stable "3a-claim-branch" 207
  @ stable "3a-cancel-branch" 208
  @ stable "3a-dispatch" 209
  @ generated
      (generated_at "decoded-projection"
         [ ("redeemer_int_k", 0); ("redeemer_int", 0) ])
      201
  @ generated
      (generated_at "3a-dispatch"
         [ ("redeemer_first_equals_k", 0);
           ("redeemer_first_equals", 0);
           ("redeemer_second_equals_k", 0);
           ("redeemer_second_equals", 0) ])
      209
  @ stable "3a-claim-signer" 204
  @ generated (decoded_signer_generated "3a-claim-signer") 204
  @ stable "3a-claim-validity" 203
  @ generated (decoded_validity_generated ()) 203
  @ stable "3a-claim-done" 202
  @ stable "3a-cancel-signer" 206
  @ generated (decoded_signer_generated "3a-cancel-signer") 206
  @ stable "3a-cancel-done" 205
  @ generated (decoded_outer_generated ()) 200

let test_decoded_context_3a _ =
  let fragment = decoded_dispatch_fragment () in
  let arts, locs = assert_artifacts fragment "decoded-3a.uplc" in
  let valid_range = Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 () in
  let claim =
    context_with_redeemer ~redeemer:(data_i 0) ~valid_range
      ~outputs:[ output ~address:"other" ~lovelace:1 ]
      ~signatories:[ data_b "ben" ] ~lower:100
  in
  let cancel =
    context_with_redeemer ~redeemer:(data_i 1) ~valid_range ~outputs:[]
      ~signatories:[ data_b "cust" ] ~lower:100
  in
  assert_success_eval arts claim;
  assert_success_eval arts cancel;
  let exact_two_fields = [ data_i 100; data_i 200 ] in
  assert_success_eval arts
    (context_with_validity_fields exact_two_fields claim);
  assert_success_eval arts
    (context_with_validity_fields exact_two_fields cancel);
  List.iter
    (fun fields ->
      let claim_with_shape = context_with_validity_fields fields claim in
      let cancel_with_shape = context_with_validity_fields fields cancel in
      assert_failure_eval arts claim_with_shape;
      assert_success_eval arts cancel_with_shape)
    [ []; [ data_i 100 ]; [ data_i 100; data_i 200; data_i 300 ] ];
  (* Cancel does not select the validity core, so malformed validity is
     accepted; selecting Claim must decode and reject it. *)
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range:(data_i 77)
       ~outputs:[] ~signatories:[ data_b "cust" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range ~outputs:[]
       ~signatories:[ data_b "cust"; data_i 7 ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range ~outputs:[]
       ~signatories:(data_b "cust" :: List.init 7 (fun _ -> data_b "x")
                     @ [ data_i 7 ]) ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range ~outputs:[]
       ~signatories:(data_b "cust" :: List.init 7 (fun _ -> data_b "x")
                     @ [ data_b "ninth" ]) ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 0) ~valid_range:(data_i 77)
       ~outputs:[] ~signatories:[ data_b "ben" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 9) ~valid_range ~outputs:[]
       ~signatories:[ data_b "cust" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "bad") ~valid_range ~outputs:[]
       ~signatories:[ data_b "cust" ] ~lower:100);
  List.iter
    (fun malformed -> assert_failure_eval arts malformed)
    [ with_outer_tag 1 claim;
      mutate_context_fields remove_last claim;
      mutate_context_fields (fun fs -> fs @ [ data_i 9 ]) claim;
      with_txinfo_tag 1 claim;
      mutate_txinfo_fields remove_last claim;
      mutate_txinfo_fields (fun fs -> fs @ [ data_i 9 ]) claim ];
  (* Pin the current V3 schema, then build sentinels from its exported indices
     so a decoder field-selection regression remains observable. *)
  assert_equal ~printer:string_of_int 0 P.ScriptContext.txinfo_idx;
  assert_equal ~printer:string_of_int 1 P.ScriptContext.redeemer_idx;
  assert_equal ~printer:string_of_int 2 P.TxInfo.outputs;
  assert_equal ~printer:string_of_int 7 P.TxInfo.valid_range;
  assert_equal ~printer:string_of_int 8 P.TxInfo.signatories;
  let sentinels =
    let txinfo_fields =
      List.init (P.TxInfo.treasury_donation + 1) (fun index ->
          if index = P.TxInfo.outputs then
            data_list [ output ~address:"sentinel-output" ~lovelace:1 ]
          else if index = P.TxInfo.valid_range then valid_range
          else if index = P.TxInfo.signatories then data_list [ data_b "cust" ]
          else data_list [])
    in
    let txinfo = data_constr P.TxInfo.constr_tag txinfo_fields in
    let script_info =
      data_constr P.ScriptInfo.spending_tag
        [ data_constr 0 [ data_b "sentinel-tx-id"; data_i 0 ];
          data_constr P.Maybe.nothing_tag [] ]
    in
    let context_fields =
      List.init (P.ScriptContext.script_info_idx + 1) (fun index ->
          if index = P.ScriptContext.txinfo_idx then txinfo
          else if index = P.ScriptContext.redeemer_idx then data_i 1
          else if index = P.ScriptContext.script_info_idx then script_info
          else data_list [])
    in
    data_constr P.ScriptContext.constr_tag context_fields
  in
  assert_success_eval arts sentinels;
  let expected_generated = expected_decoded_3a_generated () in
  let expected_loc_map = expected_decoded_3a_loc_map () in
  assert_equal expected_loc_map locs.loc_map;
  assert_equal expected_generated locs.use_site_names;
  assert_equal expected_generated locs.use_site_names;
  assert_equal expected_generated (List.map fst locs.use_locs);
  assert_equal
    (List.map (fun name -> (name, List.assoc name expected_loc_map))
       expected_generated)
    locs.use_locs;
  let stable_names =
    List.filter
      (fun (name, _) -> not (List.mem name locs.use_site_names))
      locs.loc_map
    |> List.map fst
  in
  assert_equal
    [ "decoded-projection"; "3a-claim-branch"; "3a-cancel-branch";
      "3a-dispatch" ]
    (List.filteri (fun index _ -> index < 4) stable_names);
  assert_bool "callback peer evidence is retained in order"
    (stable_names =
     [ "decoded-projection"; "3a-claim-branch"; "3a-cancel-branch";
       "3a-dispatch"; "3a-claim-signer"; "3a-claim-validity";
       "3a-claim-done"; "3a-cancel-signer"; "3a-cancel-done" ]);
  assert_equal 0 (count_prim C.PListLength (F.term fragment));
  assert_no_tselect (F.term fragment);
  assert_equal 1
    (count_prim_containing C.PHeadList
       (encoded_name "outputs_head_k") (F.term fragment));
  List.iter
    (fun role ->
      assert_equal 1
        (count_prim_containing C.PHeadList (encoded_name role)
           (F.term fragment)))
    [ "valid_range_head_k"; "signatories_head_k" ];
  let _, gate, _ =
    match gate_binding (F.term fragment) with
    | Some value -> value
    | None -> assert_failure "decoded 3A canonical gate is missing"
  in
  let selected = gate_head_params gate in
  assert_equal 3 (List.length selected);
  assert_equal 3 (List.length (List.sort_uniq String.compare selected));
  let txinfo, redeemer =
    match gate_callback_arguments gate with
    | Some value -> value
    | None -> assert_failure "decoded 3A gate callback boundary is missing"
  in
  assert_bool "gate does not select TxInfo for its callback"
    (List.mem txinfo selected);
  assert_bool "gate does not select redeemer for its callback"
    (List.mem redeemer selected);
  let decoder_null = generated_name "decoded-context" "shape_txinfo_null_k" 0 in
  let prefix_ops, prefix_has_tselect =
    match prefix_prims_before_cont decoder_null (F.term fragment) with
    | Some value -> value
    | None -> assert_failure "decoder-to-callback CPS boundary is missing"
  in
  let count op = List.length (List.filter (( = ) op) prefix_ops) in
  assert_equal 2 (count C.PUnConstrData);
  List.iter
    (fun op -> assert_equal 0 (count op))
    [ C.PUnIData; C.PUnListData; C.PUnBData; C.PListLength ];
  assert_bool "outer decoder prefix has no TSelect" (not prefix_has_tselect);
  assert_canonical_gate ~calls:1 fragment locs;
  Printf.printf "3A shared signer+validity dispatch sizes: %d/%d/%d\n%!"
    (String.length arts.uplc_text)
    (Option.value ~default:0 (Option.map String.length arts.uplc_compact_text))
    (Option.value ~default:0 (Option.map String.length arts.source_map_v3));
  let collision =
    Printf.sprintf "a4g_%s_%s_%s_0"
      (encoded_name "adabasic-a4g-s1") (encoded_name "collision-decoder")
      (encoded_name "context_unconstr_k")
  in
  (match
     F.with_decoded_context ~scope:(scope ()) ~context_var:"ctx"
       ~decoder_use_site:(site "collision-decoder" 210)
       ~stable_projection_site:None ~reject:"bad"
       ~body:(fun _ ->
         Ok (get (F.unit_success ~scope:(scope ()) ~site:(site collision 211))))
   with
   | Error e -> assert_equal "A4G-E-DUPLICATE-NAME" (F.error_code e)
   | Ok _ -> assert_failure "outer/callback name collision was accepted")

let test_decoded_context_3a_none_projection_collision _ =
  let sc = scope () in
  let fragment =
    get
      (F.with_decoded_context ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "same-decoder-site" 240)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun _ ->
           F.unit_success ~scope:sc ~site:(site "same-decoder-site" 241)))
  in
  let locs = get (F.to_source_map_locs ~output_file:"same.uplc" fragment) in
  assert_equal 1
    (List.length
       (List.filter (fun (name, _) -> name = "same-decoder-site") locs.loc_map));
  assert_equal []
    (List.filter (fun name -> name = "same-decoder-site") locs.use_site_names);
  assert_bool "decoder use evidence is generated-only with no projection"
    (List.exists
       (fun name ->
         String.length name > 0
         && String.sub name 0 4 = "a4g_")
       locs.use_site_names)

let test_decoded_context_3a_ownership _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "3a-owner-done" 220)) in
  let owned_inside = ref None in
  let closed_a =
    get
      (F.with_decoded_context ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3a-owner-a" 221)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun context ->
           let owned =
             get
               (F.signer_present_in_context ~context ~pkh:(Bytes.of_string "x")
                  ~site:(site "3a-owned" 222) ~reject:"missing"
                  ~success:done_f)
           in
           owned_inside := Some owned;
           Ok done_f))
  in
  let owned_a =
    match !owned_inside with
    | Some fragment -> fragment
    | None -> assert_failure "owned callback fragment was not captured"
  in
  let _ = F.term closed_a in
  (try
     let _ = F.term owned_a in
     assert_failure "owned term unexpectedly unwrapped"
   with Invalid_argument message ->
     assert_equal "A4G-E-UNWRAPPED-CONTEXT" message
   | _ -> assert_failure "owned term raised the wrong exception");
  (match F.to_source_map_locs ~output_file:"owned.uplc" owned_a with
   | Error e -> assert_equal "A4G-E-UNWRAPPED-CONTEXT" (F.error_code e)
   | Ok _ -> assert_failure "owned source map unexpectedly accepted");
  let expect_ownership result =
    match result with
    | Error e -> assert_equal "A4G-E-OWNERSHIP" (F.error_code e)
    | Ok _ -> assert_failure "foreign owned fragment was accepted"
  in
  (* An owner-None callback and an identical-owner callback both close. *)
  let none_closed =
    get
      (F.with_decoded_context ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3a-owner-none" 223)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun _ -> Ok done_f))
  in
  let _ = F.term none_closed in
  let same_owner_closed =
    get
      (F.with_decoded_context ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3a-owner-same" 224)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun context ->
           F.signer_present_in_context ~context ~pkh:(Bytes.of_string "same")
             ~site:(site "3a-owner-same-peer" 225) ~reject:"missing"
             ~success:done_f))
  in
  let _ = F.term same_owner_closed in
  (* A callback cannot return an owned fragment from a different context. *)
  expect_ownership
    (F.with_decoded_context ~scope:sc ~context_var:"ctx"
       ~decoder_use_site:(site "3a-owner-foreign-callback" 226)
       ~stable_projection_site:None ~reject:"bad"
       ~body:(fun _ -> Ok owned_a));
  (* Both dispatch entry points reject an owned peer that is not theirs. *)
  expect_ownership
    (F.with_decoded_context ~scope:sc ~context_var:"ctx"
       ~decoder_use_site:(site "3a-owner-foreign-dispatch" 227)
       ~stable_projection_site:(Some (site "3a-owner-foreign-projection" 228))
       ~reject:"bad"
       ~body:(fun context ->
         F.dispatch_redeemer_int_in_context ~context ~first_tag:0
           ~first_branch_site:(site "3a-owner-first" 229)
           ~first_branch:owned_a ~second_tag:1
           ~second_branch_site:(site "3a-owner-second" 230)
           ~second_branch:done_f ~dispatch_site:(site "3a-owner-dispatch" 231)
           ~reject:"unknown"));
  expect_ownership
    (F.dispatch_redeemer_int ~scope:sc ~context_var:"ctx"
       ~projection_site:(site "3a-owner-standalone-projection" 232)
       ~first_tag:0 ~first_branch_site:(site "3a-owner-standalone-first" 233)
       ~first_branch:owned_a ~second_tag:1
       ~second_branch_site:(site "3a-owner-standalone-second" 234)
       ~second_branch:done_f ~dispatch_site:(site "3a-owner-standalone" 235)
       ~reject:"unknown")

let test_decoded_context_3a_determinism _ =
  let a = decoded_dispatch_fragment () in
  let b = decoded_dispatch_fragment () in
  assert_equal (Cps_pp.term_to_string (F.term a)) (Cps_pp.term_to_string (F.term b));
  let la = get (F.to_source_map_locs ~output_file:"decoded-3a.uplc" a) in
  let lb = get (F.to_source_map_locs ~output_file:"decoded-3a.uplc" b) in
  assert_equal la.loc_map lb.loc_map;
  assert_equal la.use_locs lb.use_locs;
  assert_equal la.use_site_names lb.use_site_names

let required_artifact_size label kind = function
  | Some text -> String.length text
  | None -> assert_failure (label ^ " is missing " ^ kind)

let assert_size_triple_le label (arts : Backend_artifacts.t) pretty_bound
    compact_bound map_bound =
  let pretty = String.length arts.uplc_text in
  let compact = required_artifact_size label "compact artifact" arts.uplc_compact_text in
  let map = required_artifact_size label "source-map artifact" arts.source_map_v3 in
  Printf.printf "%s sizes: %d/%d/%d\n%!" label pretty compact map;
  assert_bool (label ^ " pretty budget") (pretty <= pretty_bound);
  assert_bool (label ^ " compact budget") (compact <= compact_bound);
  assert_bool (label ^ " source-map budget") (map <= map_bound)

let assert_size_triple_lt label (arts : Backend_artifacts.t) pretty_bound
    compact_bound map_bound =
  let pretty = String.length arts.uplc_text in
  let compact = required_artifact_size label "compact artifact" arts.uplc_compact_text in
  let map = required_artifact_size label "source-map artifact" arts.source_map_v3 in
  Printf.printf "%s sizes: %d/%d/%d\n%!" label pretty compact map;
  assert_bool (label ^ " pretty budget") (pretty < pretty_bound);
  assert_bool (label ^ " compact budget") (compact < compact_bound);
  assert_bool (label ^ " source-map budget") (map < map_bound)

let assert_shared_outer_decoder fragment decoder_site =
  let target = generated_name decoder_site "shape_txinfo_null_k" 0 in
  let prefix_ops, has_tselect =
    match prefix_prims_before_cont target (F.term fragment) with
    | Some value -> value
    | None -> assert_failure "decoded-context prefix boundary is missing"
  in
  let count op = List.length (List.filter (( = ) op) prefix_ops) in
  assert_equal 2 (count C.PUnConstrData);
  List.iter (fun op -> assert_equal 0 (count op))
    [ C.PUnIData; C.PUnListData; C.PUnBData; C.PListLength ];
  assert_bool "decoded-context prefix has no TSelect" (not has_tselect)

let assert_evidence_invariant fragment =
  let locs = get (F.to_source_map_locs ~output_file:"3b.uplc" fragment) in
  assert_bool "generated names are non-empty" (locs.use_site_names <> []);
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  List.iter
    (fun name -> assert_bool "generated use location is retained"
       (List.mem_assoc name locs.loc_map))
    locs.use_site_names;
  locs

let assert_artifacts_equal (first : Backend_artifacts.t)
    (second : Backend_artifacts.t) =
  assert_equal first.uplc_text second.uplc_text;
  assert_equal first.uplc_compact_text second.uplc_compact_text;
  assert_equal first.source_map_v3 second.source_map_v3;
  assert_equal first.build_fingerprint second.build_fingerprint

let test_decoded_context_3b_paid _ =
  let fragment = decoded_paid_fragment () in
  let arts, locs = assert_artifacts fragment "decoded-paid-3b.uplc" in
  assert_size_triple_le "3B paid decode-once" arts 120_000 40_000 100_000;
  let expected_generated = expected_decoded_3b_paid_generated () in
  assert_exact_names expected_generated locs.use_site_names;
  assert_exact_names expected_generated (List.map fst locs.use_locs);
  let expected_use_locs =
    expected_generated_use_locs
      [ ("3b-paid-signer", 308, decoded_signer_generated "3b-paid-signer");
        ( "3b-paid-validity", 307,
          decoded_validity_generated_at "3b-paid-validity" );
        ("3b-paid-projection", 302,
         generated_at "3b-paid-projection" (list_sub paid_adapter_roles 0 2));
        ("3b-paid-sum", 304,
         generated_at "3b-paid-sum" (list_sub paid_adapter_roles 2 1));
        ("3b-paid-threshold", 305,
         generated_at "3b-paid-threshold" (list_sub paid_adapter_roles 3 4));
        ("3b-paid-loop", 301,
         generated_at "3b-paid-loop" (list_sub paid_adapter_roles 7 7));
        ("3b-paid-overflow", 306,
         generated_at "3b-paid-overflow" (list_sub paid_adapter_roles 14 2));
        ("3b-paid-loop", 301,
         generated_at "3b-paid-loop" (list_sub paid_adapter_roles 16 2));
        ("3b-paid-sum", 304,
         generated_at "3b-paid-sum" (list_sub paid_adapter_roles 18 2));
        ("3b-paid-loop", 301,
         generated_at "3b-paid-loop" (list_sub paid_adapter_roles 20 2));
        ("3b-paid-projection", 302,
         generated_at "3b-paid-projection" (list_sub paid_adapter_roles 22 22));
        ("3b-paid-filter", 303,
         generated_at "3b-paid-filter" (list_sub paid_adapter_roles 44 2));
        ("3b-paid-sum", 304,
         generated_at "3b-paid-sum" (list_sub paid_adapter_roles 46 2));
        ("decoded-context", 200, decoded_outer_generated ()) ]
  in
  assert_exact_use_locs expected_use_locs locs.use_locs;
  assert_shared_outer_decoder fragment "decoded-context";
  assert_canonical_gate ~calls:1 fragment locs;
  assert_equal 0 (count_prim C.PListLength (F.term fragment));
  assert_no_tselect (F.term fragment);
  let locs = assert_evidence_invariant fragment in
  List.iter
    (fun name -> assert_bool "paid consumer site survives source map"
       (List.mem_assoc name locs.loc_map))
    [ "3b-paid-signer"; "3b-paid-validity"; "3b-paid-projection" ];
  let second = decoded_paid_fragment () in
  let second_arts, second_locs =
    assert_artifacts second "decoded-paid-3b.uplc"
  in
  assert_equal (Cps_pp.term_to_string (F.term fragment))
    (Cps_pp.term_to_string (F.term second));
  assert_equal locs.loc_map second_locs.loc_map;
  assert_equal locs.use_locs second_locs.use_locs;
  assert_equal locs.use_site_names second_locs.use_site_names;
  assert_artifacts_equal arts second_arts;
  let valid_outputs =
    [ output ~address:"other" ~lovelace:9;
      output ~address:"ben" ~lovelace:2;
      output ~address:"ben" ~lovelace:3 ]
  in
  let valid =
    context_with_redeemer ~redeemer:(data_b "malformed")
      ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
      ~outputs:valid_outputs ~signatories:[ data_b "ben" ] ~lower:100
  in
  assert_success_eval arts valid;
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:
         (with_outer_tag 1
            (Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ()))
       ~outputs:valid_outputs ~signatories:[ data_b "ben" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:99 ())
       ~outputs:valid_outputs ~signatories:[ data_b "ben" ] ~lower:99);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:[ output ~address:"ben" ~lovelace:4 ]
       ~signatories:[ data_b "ben" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:[ output ~address:"other" ~lovelace:8 ]
       ~signatories:[ data_b "ben" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:valid_outputs ~signatories:[] ~lower:100);
  let at_position_8 =
    List.init 7 (fun _ -> data_b "other") @ [ data_b "ben" ]
  in
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:valid_outputs ~signatories:at_position_8 ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:valid_outputs
       ~signatories:(at_position_8 @ [ data_b "ben" ]) ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:valid_outputs ~signatories:(data_b "ben" :: [ data_i 7 ])
       ~lower:100);
  let eight_outputs = List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1) in
  let eight =
    context_with_redeemer ~redeemer:(data_b "malformed")
      ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
      ~outputs:eight_outputs ~signatories:[ data_b "ben" ] ~lower:100
  in
  assert_success_eval arts eight;
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:(eight_outputs @ [ data_i 7 ])
       ~signatories:[ data_b "ben" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:[ data_i 7 ] ~signatories:[ data_b "ben" ] ~lower:100);
  let overflow_name = generated_name "3b-paid-overflow" "paid_overflow_bound_k" 0 in
  (match find_cont overflow_name (F.term fragment) with
   | Some ([ bound_result ], C.TIf (C.TVar tested, C.TError message, allowed),
           C.TPrimApp (C.PLte, [ C.TVar _; C.TValue (C.VInt 0) ], continuation)) ->
       assert_equal bound_result tested;
       assert_equal overflow_name continuation;
       assert_equal "3b too many outputs" message;
       assert_equal 0 (count_prim C.PHeadList (C.TError message));
       assert_equal 0 (count_prim C.PUnConstrData (C.TError message));
       assert_bool "paid allowed branch decodes a head"
         (count_prim C.PHeadList allowed > 0);
       assert_bool "paid allowed branch decodes a TxOut"
         (count_prim C.PUnConstrData allowed > 0)
   | _ -> assert_failure "paid overflow is not checked before head decoding");
  List.iter
    (fun name -> assert_bool "paid source site survives" (List.mem_assoc name locs.loc_map))
    [ "3b-paid-success"; "3b-paid-loop"; "3b-paid-projection";
      "3b-paid-filter"; "3b-paid-sum"; "3b-paid-threshold";
      "3b-paid-overflow"; "3b-paid-signer"; "3b-paid-validity" ];
  List.iter
    (fun malformed -> assert_failure_eval arts malformed)
    [ with_outer_tag 1 valid; mutate_context_fields remove_last valid;
      mutate_context_fields (fun fs -> fs @ [ data_i 7 ]) valid;
      with_txinfo_tag 1 valid; mutate_txinfo_fields remove_last valid;
      mutate_txinfo_fields (fun fs -> fs @ [ data_i 7 ]) valid ]

let test_decoded_context_3b_count_dispatch _ =
  let fragment = decoded_count_dispatch_fragment () in
  let arts, locs = assert_artifacts fragment "decoded-count-dispatch-3b.uplc" in
  assert_size_triple_lt "3B count dispatch decode-once" arts 150_000 80_000 100_000;
  let expected_generated = expected_decoded_3b_count_generated () in
  assert_exact_names expected_generated locs.use_site_names;
  assert_exact_names expected_generated (List.map fst locs.use_locs);
  let expected_use_locs =
    expected_generated_use_locs
      ( [ ("3b-count-projection", 320,
         generated_at "3b-count-projection"
           [ ("redeemer_int_k", 0); ("redeemer_int", 0) ]);
        ("3b-count-dispatch", 342,
         generated_at "3b-count-dispatch"
           [ ("redeemer_first_equals_k", 0);
             ("redeemer_first_equals", 0);
             ("redeemer_second_equals_k", 0);
             ("redeemer_second_equals", 0) ]); ]
      @ count_adapter_use_groups ~loop_site:"3b-claim-loop" ~loop_line:322
          ~membership_site:"3b-claim-membership" ~membership_line:323
          ~sum_site:"3b-claim-sum" ~sum_line:324
          ~threshold_site:"3b-claim-threshold" ~threshold_line:325
          ~overflow_site:"3b-claim-overflow" ~overflow_line:326 3
      @ count_adapter_use_groups ~loop_site:"3b-cancel-loop" ~loop_line:331
          ~membership_site:"3b-cancel-membership" ~membership_line:332
          ~sum_site:"3b-cancel-sum" ~sum_line:333
          ~threshold_site:"3b-cancel-threshold" ~threshold_line:334
          ~overflow_site:"3b-cancel-overflow" ~overflow_line:335 1
      @ [ ("decoded-context", 200, decoded_outer_generated ()) ] )
  in
  assert_exact_use_locs expected_use_locs locs.use_locs;
  assert_shared_outer_decoder fragment "decoded-context";
  assert_canonical_gate ~calls:1 fragment locs;
  assert_equal 0 (count_prim C.PListLength (F.term fragment));
  assert_no_tselect (F.term fragment);
  assert_equal 2 (count_prim C.PUnListData (F.term fragment));
  assert_equal 1
    (count_prim_containing C.PUnListData
       (generated_name "3b-claim-loop" "signers_list_k" 0) (F.term fragment));
  assert_equal 1
    (count_prim_containing C.PUnListData
       (generated_name "3b-cancel-loop" "signers_list_k" 0) (F.term fragment));
  let assert_count_overflow prefix =
    let overflow_name = generated_name (prefix ^ "-overflow") "signer_overflow_bound_k" 0 in
    match find_cont overflow_name (F.term fragment) with
    | Some
        ([ bound_result ], C.TIf (C.TVar tested, C.TError message, allowed),
         C.TPrimApp (C.PLte, [ C.TVar _; C.TValue (C.VInt 0) ], continuation)) ->
        assert_equal bound_result tested;
        assert_equal overflow_name continuation;
        assert_equal (prefix ^ " too many signers") message;
        assert_equal 0 (count_prim C.PHeadList (C.TError message));
        assert_equal 0 (count_prim C.PUnBData (C.TError message));
        assert_bool (prefix ^ " allowed branch decodes a head")
          (count_prim C.PHeadList allowed > 0);
        assert_bool (prefix ^ " allowed branch decodes bytes")
          (count_prim C.PUnBData allowed > 0)
    | _ -> assert_failure (prefix ^ " overflow is not checked before head decoding")
  in
  assert_count_overflow "3b-claim";
  assert_count_overflow "3b-cancel";
  ignore (assert_evidence_invariant fragment);
  List.iter
    (fun name -> assert_bool "both count peer sites survive source map"
       (List.mem_assoc name locs.loc_map))
    [ "3b-claim-loop"; "3b-claim-membership"; "3b-cancel-loop";
      "3b-cancel-membership"; "3b-claim-branch"; "3b-cancel-branch" ];
  let second = decoded_count_dispatch_fragment () in
  let second_arts, second_locs =
    assert_artifacts second "decoded-count-dispatch-3b.uplc"
  in
  assert_equal (Cps_pp.term_to_string (F.term fragment))
    (Cps_pp.term_to_string (F.term second));
  assert_equal locs.loc_map second_locs.loc_map;
  assert_equal locs.use_locs second_locs.use_locs;
  assert_equal locs.use_site_names second_locs.use_site_names;
  assert_artifacts_equal arts second_arts;
  let range = Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:0 () in
  let ctx redeemer ~outputs ~valid_range ~signatories =
    context_with_redeemer ~redeemer ~valid_range ~outputs ~signatories ~lower:0
  in
  assert_success_eval arts
    (ctx (data_i 7) ~outputs:[] ~valid_range:range
       ~signatories:[ data_b "alice"; data_b "bob" ]);
  assert_failure_eval arts
    (ctx (data_i 7) ~outputs:[] ~valid_range:range
       ~signatories:[ data_b "alice" ]);
  assert_success_eval arts
    (ctx (data_i 9) ~outputs:[] ~valid_range:range
       ~signatories:[ data_b "custodian" ]);
  assert_failure_eval arts
    (ctx (data_i 9) ~outputs:[] ~valid_range:range ~signatories:[]);
  assert_failure_eval arts
    (ctx (data_i 7) ~outputs:[] ~valid_range:range
       ~signatories:[ data_b "alice"; data_b "alice" ]);
  assert_success_eval arts
    (ctx (data_i 7) ~outputs:[] ~valid_range:range
       ~signatories:[ data_b "alice"; data_b "alice"; data_b "bob" ]);
  let at_position_8 =
    List.init 7 (fun _ -> data_b "other") @ [ data_b "custodian" ]
  in
  assert_success_eval arts
    (ctx (data_i 9) ~outputs:[] ~valid_range:range ~signatories:at_position_8);
  assert_failure_eval arts
    (ctx (data_i 9) ~outputs:[] ~valid_range:range
       ~signatories:(at_position_8 @ [ data_b "custodian" ]));
  assert_failure_eval arts
    (ctx (data_i 9) ~outputs:[] ~valid_range:range
       ~signatories:(data_b "custodian" :: [ data_i 7 ]));
  assert_success_eval arts
    (ctx (data_i 7) ~outputs:[ data_i 7 ] ~valid_range:(data_i 7)
       ~signatories:[ data_b "alice"; data_b "bob" ]);
  List.iter
    (fun redeemer ->
      assert_failure_eval arts
        (ctx redeemer ~outputs:[] ~valid_range:range
           ~signatories:[ data_b "alice"; data_b "bob" ]))
    [ data_i 8; data_b "malformed" ];
  let valid = ctx (data_i 7) ~outputs:[] ~valid_range:range
      ~signatories:[ data_b "alice"; data_b "bob" ] in
  List.iter
    (fun malformed -> assert_failure_eval arts malformed)
    [ with_outer_tag 1 valid; mutate_context_fields remove_last valid;
      mutate_context_fields (fun fs -> fs @ [ data_i 7 ]) valid;
      with_txinfo_tag 1 valid; mutate_txinfo_fields remove_last valid;
      mutate_txinfo_fields (fun fs -> fs @ [ data_i 7 ]) valid ];
  let a = decoded_count_dispatch_fragment () in
  let b = decoded_count_dispatch_fragment () in
  assert_equal (Cps_pp.term_to_string (F.term a)) (Cps_pp.term_to_string (F.term b));
  let la = get (F.to_source_map_locs ~output_file:"same-3b.uplc" a) in
  let lb = get (F.to_source_map_locs ~output_file:"same-3b.uplc" b) in
  assert_equal la.loc_map lb.loc_map;
  assert_equal la.use_locs lb.use_locs;
  assert_equal la.use_site_names lb.use_site_names

let test_decoded_context_3b_owner_adapters _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "3b-owner-done" 360)) in
  let context_a = ref None in
  let context_b = ref None in
  let owned_a = ref None in
  let make_paid context_slot fragment_slot =
    get
      (F.with_decoded_context ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3b-owner-identical-decoder" 361)
         ~stable_projection_site:None
         ~reject:"bad" ~body:(fun context ->
           context_slot := Some context;
           let owned =
             get
               (F.bounded_value_paid_to_at_least_in_context ~context
                  ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
                  ~max_outputs:0 ~loop_site:(site "3b-owner-identical-loop" 362)
                  ~projection_site:(site "3b-owner-identical-projection" 363)
                  ~filter_site:(site "3b-owner-identical-filter" 364)
                  ~sum_site:(site "3b-owner-identical-sum" 365)
                  ~threshold_site:(site "3b-owner-identical-threshold" 366)
                  ~overflow_site:(site "3b-owner-identical-overflow" 367)
                  ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f)
           in
           fragment_slot := Some owned;
           Ok done_f))
  in
  let _closed_a = make_paid context_a owned_a in
  let _closed_b = make_paid context_b (ref None) in
  let context_a = Option.get !context_a in
  let context_b = Option.get !context_b in
  let owned_a = Option.get !owned_a in
  let _closed_count_none =
    get
      (F.with_decoded_context ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3b-owner-count-none-decoder" 385)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun context ->
           F.bounded_authorized_signer_count_at_least_in_context ~context
             ~authorized:[ Bytes.of_string "alice" ] ~threshold:1
             ~max_signatories:8 ~loop_site:(site "3b-owner-count-none-loop" 386)
             ~membership_site:(site "3b-owner-count-none-membership" 387)
             ~sum_site:(site "3b-owner-count-none-sum" 388)
             ~threshold_site:(site "3b-owner-count-none-threshold" 389)
             ~overflow_site:(site "3b-owner-count-none-overflow" 390)
             ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f))
  in
  let owned_count =
    get
      (F.bounded_authorized_signer_count_at_least_in_context ~context:context_a
         ~authorized:[ Bytes.of_string "alice" ] ~threshold:1
         ~max_signatories:8 ~loop_site:(site "3b-owner-count-owned-loop" 391)
         ~membership_site:(site "3b-owner-count-owned-membership" 392)
         ~sum_site:(site "3b-owner-count-owned-sum" 393)
         ~threshold_site:(site "3b-owner-count-owned-threshold" 394)
         ~overflow_site:(site "3b-owner-count-owned-overflow" 395)
         ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f)
  in
  ignore
    (get
       (F.bounded_authorized_signer_count_at_least_in_context ~context:context_a
          ~authorized:[ Bytes.of_string "alice" ] ~threshold:1
          ~max_signatories:8 ~loop_site:(site "3b-owner-count-chain-loop" 407)
          ~membership_site:(site "3b-owner-count-chain-membership" 408)
          ~sum_site:(site "3b-owner-count-chain-sum" 409)
          ~threshold_site:(site "3b-owner-count-chain-threshold" 410)
          ~overflow_site:(site "3b-owner-count-chain-overflow" 411)
          ~reject:"reject" ~overflow_reject:"overflow" ~success:owned_count));
  let expect_ownership result =
    match result with
    | Error e -> assert_equal "A4G-E-OWNERSHIP" (F.error_code e)
    | Ok _ -> assert_failure "foreign context adapter fragment was accepted"
  in
  (* Standalone fragments and same-owner fragments are both valid downstreams. *)
  ignore
    (get
       (F.bounded_value_paid_to_at_least_in_context ~context:context_a
          ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
          ~max_outputs:0 ~loop_site:(site "3b-owner-none-loop" 368)
          ~projection_site:(site "3b-owner-none-projection" 369)
          ~filter_site:(site "3b-owner-none-filter" 370)
          ~sum_site:(site "3b-owner-none-sum" 371)
          ~threshold_site:(site "3b-owner-none-threshold" 372)
          ~overflow_site:(site "3b-owner-none-overflow" 373)
          ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f));
  ignore
    (get
       (F.bounded_value_paid_to_at_least_in_context ~context:context_a
          ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
          ~max_outputs:0 ~loop_site:(site "3b-owner-same-loop" 374)
          ~projection_site:(site "3b-owner-same-projection" 375)
          ~filter_site:(site "3b-owner-same-filter" 376)
          ~sum_site:(site "3b-owner-same-sum" 377)
          ~threshold_site:(site "3b-owner-same-threshold" 378)
          ~overflow_site:(site "3b-owner-same-overflow" 379)
          ~reject:"reject" ~overflow_reject:"overflow" ~success:owned_a));
  expect_ownership
    (F.bounded_value_paid_to_at_least_in_context ~context:context_b
       ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
       ~max_outputs:0 ~loop_site:(site "3b-owner-foreign-loop" 374)
       ~projection_site:(site "3b-owner-foreign-projection" 375)
       ~filter_site:(site "3b-owner-foreign-filter" 376)
       ~sum_site:(site "3b-owner-foreign-sum" 377)
       ~threshold_site:(site "3b-owner-foreign-threshold" 378)
       ~overflow_site:(site "3b-owner-foreign-overflow" 379)
       ~reject:"reject" ~overflow_reject:"overflow"
       ~success:owned_a);
  expect_ownership
    (F.bounded_authorized_signer_count_at_least_in_context ~context:context_b
       ~authorized:[ Bytes.of_string "alice" ] ~threshold:1 ~max_signatories:8
       ~loop_site:(site "3b-owner-count-loop" 380)
       ~membership_site:(site "3b-owner-count-membership" 381)
       ~sum_site:(site "3b-owner-count-sum" 382)
       ~threshold_site:(site "3b-owner-count-threshold" 383)
       ~overflow_site:(site "3b-owner-count-overflow" 384)
       ~reject:"reject" ~overflow_reject:"overflow"
       ~success:owned_a)
  ; expect_ownership
      (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
         ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
         ~max_outputs:0 ~loop_site:(site "3b-owner-standalone-paid-loop" 396)
         ~projection_site:(site "3b-owner-standalone-paid-projection" 397)
         ~filter_site:(site "3b-owner-standalone-paid-filter" 398)
         ~sum_site:(site "3b-owner-standalone-paid-sum" 399)
         ~threshold_site:(site "3b-owner-standalone-paid-threshold" 400)
         ~overflow_site:(site "3b-owner-standalone-paid-overflow" 401)
         ~reject:"reject" ~overflow_reject:"overflow" ~success:owned_a)
  ; expect_ownership
      (F.bounded_authorized_signer_count_at_least ~scope:sc ~context_var:"ctx"
         ~authorized:[ Bytes.of_string "alice" ] ~threshold:1
         ~max_signatories:8 ~loop_site:(site "3b-owner-standalone-count-loop" 402)
         ~membership_site:(site "3b-owner-standalone-count-membership" 403)
         ~sum_site:(site "3b-owner-standalone-count-sum" 404)
         ~threshold_site:(site "3b-owner-standalone-count-threshold" 405)
         ~overflow_site:(site "3b-owner-standalone-count-overflow" 406)
         ~reject:"reject" ~overflow_reject:"overflow" ~success:owned_count)
  ; (try
       ignore (F.term owned_a);
       assert_failure "escaped owned paid term unexpectedly unwrapped"
     with Invalid_argument message ->
       assert_equal "A4G-E-UNWRAPPED-CONTEXT" message)
  ; (match F.to_source_map_locs ~output_file:"escaped-paid.uplc" owned_a with
     | Error e -> assert_equal "A4G-E-UNWRAPPED-CONTEXT" (F.error_code e)
     | Ok _ -> assert_failure "escaped owned paid source map unexpectedly accepted")
  ; (try
       ignore (F.term owned_count);
       assert_failure "escaped owned count term unexpectedly unwrapped"
     with Invalid_argument message ->
       assert_equal "A4G-E-UNWRAPPED-CONTEXT" message)
  ; (match F.to_source_map_locs ~output_file:"escaped-count.uplc" owned_count with
     | Error e -> assert_equal "A4G-E-UNWRAPPED-CONTEXT" (F.error_code e)
     | Ok _ -> assert_failure "escaped owned count source map unexpectedly accepted")

let test_decoded_context_3b_validation _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "3b-validation-done" 390)) in
  let foreign_slot = ref None in
  let _foreign_closed =
    get
      (F.with_decoded_context ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3b-validation-foreign-decoder" 391)
         ~stable_projection_site:None ~reject:"bad context"
         ~body:(fun context ->
           let foreign =
             get
               (F.bounded_value_paid_to_at_least_in_context ~context
                  ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
                  ~max_outputs:0 ~loop_site:(site "3b-validation-foreign-loop" 392)
                  ~projection_site:(site "3b-validation-foreign-projection" 393)
                  ~filter_site:(site "3b-validation-foreign-filter" 394)
                  ~sum_site:(site "3b-validation-foreign-sum" 395)
                  ~threshold_site:(site "3b-validation-foreign-threshold" 396)
                  ~overflow_site:(site "3b-validation-foreign-overflow" 397)
                  ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f)
           in
           foreign_slot := Some foreign;
           Ok done_f))
  in
  let foreign = Option.get !foreign_slot in
  let call_paid ?(minimum = 0) ?(max_outputs = 0) ?(reject = "reject")
      ?(overflow_reject = "overflow") ?(success = done_f) () =
    F.with_decoded_context ~scope:sc ~context_var:"ctx"
      ~decoder_use_site:(site "3b-validation-decoder" 391)
      ~stable_projection_site:None ~reject:"bad context"
      ~body:(fun context ->
        F.bounded_value_paid_to_at_least_in_context ~context
          ~beneficiary_credential:(Bytes.of_string "ben") ~minimum ~max_outputs
          ~loop_site:(site "3b-validation-loop" 392)
          ~projection_site:(site "3b-validation-projection" 393)
          ~filter_site:(site "3b-validation-filter" 394)
          ~sum_site:(site "3b-validation-sum" 395)
          ~threshold_site:(site "3b-validation-threshold" 396)
          ~overflow_site:(site "3b-validation-overflow" 397)
          ~reject ~overflow_reject ~success)
  in
  let expect code result =
    match result with
    | Error e -> assert_equal code (F.error_code e)
    | Ok _ -> assert_failure (code ^ " input unexpectedly accepted")
  in
  expect "A4G-E-MINIMUM" (call_paid ~minimum:(-1) ());
  expect "A4G-E-MAX-OUTPUTS" (call_paid ~max_outputs:(-1) ());
  expect "A4G-E-MAX-OUTPUTS" (call_paid ~max_outputs:9 ());
  expect "A4G-E-MESSAGE" (call_paid ~reject:"" ());
  expect "A4G-E-MESSAGE" (call_paid ~overflow_reject:"" ());
  expect "A4G-E-MINIMUM" (call_paid ~minimum:(-1) ~success:foreign ());
  expect "A4G-E-MAX-OUTPUTS" (call_paid ~max_outputs:(-1) ~success:foreign ());
  let call_count ?(reject = "reject") ?(overflow_reject = "overflow")
      ?(success = done_f) authorized threshold max_signatories =
    F.with_decoded_context ~scope:sc ~context_var:"ctx"
      ~decoder_use_site:(site "3b-validation-count-decoder" 398)
      ~stable_projection_site:None ~reject:"bad context"
      ~body:(fun context ->
        F.bounded_authorized_signer_count_at_least_in_context ~context
          ~authorized ~threshold ~max_signatories
          ~loop_site:(site "3b-validation-count-loop" 399)
          ~membership_site:(site "3b-validation-count-membership" 400)
          ~sum_site:(site "3b-validation-count-sum" 401)
          ~threshold_site:(site "3b-validation-count-threshold" 402)
          ~overflow_site:(site "3b-validation-count-overflow" 403)
          ~reject ~overflow_reject ~success)
  in
  expect "A4G-E-AUTHORIZED" (call_count [] 1 8);
  expect "A4G-E-AUTHORIZED" (call_count [ Bytes.empty ] 1 8);
  expect "A4G-E-DUPLICATE-AUTHORIZED"
    (call_count [ Bytes.of_string "a"; Bytes.of_string "a" ] 1 8);
  expect "A4G-E-AUTHORIZED"
    (call_count
       (List.init 9 (fun index -> Bytes.of_string ("k" ^ string_of_int index)))
       1 8);
  expect "A4G-E-THRESHOLD" (call_count [ Bytes.of_string "a" ] 0 8);
  expect "A4G-E-THRESHOLD" (call_count [ Bytes.of_string "a" ] 2 8);
  expect "A4G-E-MAX-SIGNATORIES"
    (call_count [ Bytes.of_string "a" ] 1 9);
  expect "A4G-E-MAX-SIGNATORIES"
    (call_count [ Bytes.of_string "a" ] 1 (-1));
  expect "A4G-E-MESSAGE"
    (call_count ~reject:"" [ Bytes.of_string "a" ] 1 8);
  expect "A4G-E-MESSAGE"
    (call_count ~overflow_reject:"" [ Bytes.of_string "a" ] 1 8);
  expect "A4G-E-AUTHORIZED"
    (call_count ~success:foreign [] 1 8);
  expect "A4G-E-THRESHOLD"
    (call_count ~success:foreign [ Bytes.of_string "a" ] 2 8);
  expect "A4G-E-MAX-SIGNATORIES"
    (call_count ~success:foreign [ Bytes.of_string "a" ] 1 (-1))

let suite =
  "residual_sc_fragment"
  >::: [ "S-02 red wrong Spending tag" >:: test_s02_red_wrong_spending_tag;
         "validation is total" >:: test_validation_total;
         "duplicate names are total" >:: test_duplicate_names_total;
         "composed evaluation" >:: test_composed_evaluation;
         "validity inner arity standalone" >:: test_validity_inner_arity_standalone;
         "validity inner arity composed" >:: test_validity_inner_arity_composed;
         "validity private names" >:: test_validity_private_names;
         "validity private fallback and determinism"
         >:: test_validity_private_fallback_and_determinism;
         "validity peer private collision controls"
         >:: test_validity_peer_private_collision_controls;
         "paid boundaries" >:: test_paid_boundaries;
         "paid shape and ordering" >:: test_paid_shape_and_order;
         "redeemer dispatch validation" >:: test_dispatch_validation;
         "redeemer dispatch shape and determinism"
         >:: test_dispatch_shape_and_determinism;
         "redeemer dispatch live semantics and evidence"
         >:: test_dispatch_live_semantics_and_evidence;
         "signer count validation" >:: test_signer_count_validation;
         "signer count live semantics" >:: test_signer_count_live_semantics;
         "signer count shape size determinism"
         >:: test_signer_count_shape_size_and_determinism;
         "sizes attribution determinism" >:: test_sizes_attribution_and_determinism;
         "S-02 ScriptInfo table" >:: test_s02_script_info_table;
         "S-02 reserved gate-hole context" >:: test_s02_reserved_gate_hole_context;
         "S-02 effective gate mutations" >:: test_s02_effective_gate_mutations;
         "decoded context 3A" >:: test_decoded_context_3a;
         "decoded context 3A none projection collision"
         >:: test_decoded_context_3a_none_projection_collision;
         "decoded context 3A ownership" >:: test_decoded_context_3a_ownership;
         "decoded context 3A determinism" >:: test_decoded_context_3a_determinism;
         "decoded context 3B paid" >:: test_decoded_context_3b_paid;
         "decoded context 3B count dispatch"
         >:: test_decoded_context_3b_count_dispatch;
         "decoded context 3B owner adapters"
         >:: test_decoded_context_3b_owner_adapters;
         "decoded context 3B validation" >:: test_decoded_context_3b_validation ]

let () = run_test_tt_main suite
