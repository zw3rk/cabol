open OUnit2

open Cabol_backend
open Cabol_cps

module F = Residual_sc_fragment
module C = Cps_ast
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let source_file = "test/backend/test_residual_sc_fragment.ml"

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
      (* S-02: a canonical Spending ScriptInfo. This used to be the malformed
         [Constr 0 []], which the finalized route now rejects on purpose. *)
      data_constr P.ScriptInfo.spending_tag
        [ data_constr 0 [ data_b "a4g-tx-id"; data_i 0 ];
          data_constr P.Maybe.nothing_tag [] ] ]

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
        [ data_constr 0 [ data_b "a4g-tx-id"; data_i 0 ];
          data_constr P.Maybe.nothing_tag [] ] ]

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

(* S1 ABI migration: Interval fields are [LowerBound, UpperBound] with
   Bound = Constr 0 [Extended, Closure] and Finite = Constr 1 [I t]; the
   canonical chain default closures are lower-closed / upper-strict. *)
let real_bound ~t ~closed =
  data_constr P.Interval.Bound.constr_tag
    [ data_constr P.Interval.Extended.finite_tag [ data_i t ];
      data_constr (if closed then 0 else 1) [] ]

let real_interval_fields ~lower ~upper =
  [ real_bound ~t:lower ~closed:true; real_bound ~t:upper ~closed:false ]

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

let rec fold_term f acc = function
  | C.TLocated (_, term) -> fold_term f acc term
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

let rec count_prim_containing op needle = function
  | C.TLocated (_, term) -> count_prim_containing op needle term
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
  | C.TLocated (_, term) -> count_ifs term
  | C.TIf (condition, when_true, when_false) ->
      1 + count_ifs condition + count_ifs when_true + count_ifs when_false
  | C.TValue _ | C.TVar _ | C.TError _ -> 0
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      count_ifs value + count_ifs body
  | C.TApp (fn, args) -> count_ifs fn + List.fold_left (fun n t -> n + count_ifs t) 0 args
  | C.TContApp (_, args) | C.TPrimApp (_, args, _) ->
      List.fold_left (fun n t -> n + count_ifs t) 0 args
  | C.TSelect (term, _) | C.THalt term -> count_ifs term

let[@warning "-32"] rec find_prim op = function
  | C.TLocated (_, term) -> find_prim op term
  | C.TPrimApp (candidate, args, k) when candidate = op -> Some (args, k)
  | C.TValue _ | C.TVar _ | C.TError _ -> None
  | C.TLet (_, a, b) | C.TLetCont (_, _, a, b) ->
      (match find_prim op a with Some x -> Some x | None -> find_prim op b)
  | C.TApp (a, xs) ->
      (match find_prim op a with
       | Some x -> Some x
       | None -> List.find_map (find_prim op) xs)
  | C.TContApp (_, xs) -> List.find_map (find_prim op) xs
  | C.TPrimApp (_, xs, _) -> List.find_map (find_prim op) xs
  | C.TIf (c, a, b) ->
      (match find_prim op c with
       | Some x -> Some x
       | None ->
           (match find_prim op a with Some x -> Some x | None -> find_prim op b))
  | C.TSelect (t, _) | C.THalt t -> find_prim op t

let rec find_cont name = function
  | C.TLocated (_, term) -> find_cont name term
  | C.TLetCont (candidate, params, body, rest) when candidate = name ->
      (* Ordering assertions inspect semantic structure; source wrappers are
         checked separately by the exact-location suites. *)
      Some (params, C.strip_locations body, C.strip_locations rest)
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

let prefix_prims_before_cont target term =
  let rec prims = function
    | C.TLocated (_, term) -> prims term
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
    | C.TLocated (_, term) -> has_tselect term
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
    | C.TLocated (_, term) -> walk term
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
  | C.TLocated (_, term) -> find_fix term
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
  | C.TLocated (_, term) -> has_three_arg_call name term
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
    | C.TLocated (_, term) -> go term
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
    [ -1 ];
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
      | Ok _ -> ()
      | Error e ->
          assert_failure
            (Printf.sprintf "max_outputs %d should be accepted: %s"
               max_outputs (F.error_message e)))
    [ 9; 33 ];
  (match
     F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
       ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
       ?max_outputs:None ~loop_site:(site "l" 1) ~projection_site:(site "p" 2)
       ~filter_site:(site "f" 3) ~sum_site:(site "s" 4)
       ~threshold_site:(site "t" 5) ~overflow_site:(site "o" 6)
       ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f
   with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("omitted max_outputs should be accepted: " ^ F.error_message e));
  (match
     F.validity_starts_after_bound ~scope:sc ~context_var:"ctx"
       ~deadline_var:"" ~site:(site "strict-invalid-bound" 7)
       ~reject:"too early" ~success:done_f
   with
   | Error e -> assert_equal "A4G-E-CONTEXT" (F.error_code e)
   | Ok _ -> assert_failure "empty strict deadline binder unexpectedly accepted")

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

(* ------------------------------------------------------------------ *)
(* S-02: the finalized Spending route must validate ScriptInfo.        *)
(* ------------------------------------------------------------------ *)

(** Replace ScriptContext field 2 (ScriptInfo) with [script_info]. *)
let with_script_info script_info =
  mutate_context_fields (fun fields ->
      List.mapi
        (fun index field ->
          if index = P.ScriptContext.script_info_idx then script_info else field)
        fields)

(** Canonical Spending ScriptInfo: [Constr 1 [TxOutRef; Maybe Datum]]. *)
let canonical_spending_script_info () =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ data_b "s02-tx-id"; data_i 0 ];
      data_constr P.Maybe.nothing_tag [] ]

(** S-02: a finalized Spending route must accept canonical Spending and reject
    every other ScriptInfo shape. Before the guard existed the route never
    looked at field 2 at all, so a Minting context reached the business logic
    and was accepted — the fail-open this pins shut. *)
let test_s02_script_info_purpose_boundary _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "s02-finish" 10)) in
  let fragment =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx"
         ~pkh:(Bytes.of_string "ben") ~site:(site "s02-signer" 11)
         ~reject:"missing signer" ~success:done_f)
  in
  let arts, _ = assert_artifacts fragment "s02-purpose.uplc" in
  let base = context ~outputs:[] ~signatories:[ "ben" ] ~lower:0 in
  (* Canonical Spending still accepts, so the guard is not a blanket reject. *)
  assert_success_eval arts
    (with_script_info (canonical_spending_script_info ()) base);
  (* An arbitrary but well-formed Spending payload stays accepted: the guard
     checks the purpose and arity, not the payload contents. *)
  assert_success_eval arts
    (with_script_info
       (data_constr P.ScriptInfo.spending_tag
          [ data_i 12345; data_list [ data_b "unused" ] ])
       base);
  List.iter
    (fun (label, script_info) ->
      let ctx = with_script_info script_info base in
      let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
      assert_bool
        (label ^ ": expected rejection, got "
        ^ Eval_reference.string_of_outcome outcome)
        (Eval_reference.is_failure outcome))
    [ ("Minting purpose",
       data_constr P.ScriptInfo.minting_tag [ data_b "policy" ]);
      ("unknown high tag", data_constr 7 [ data_i 0; data_i 1 ]);
      ("Spending arity 0", data_constr P.ScriptInfo.spending_tag []);
      ("Spending arity 1",
       data_constr P.ScriptInfo.spending_tag [ data_i 0 ]);
      ("Spending arity 3",
       data_constr P.ScriptInfo.spending_tag
         [ data_i 0; data_i 1; data_i 2 ]);
      ("non-constructor integer", data_i 3);
      ("non-constructor bytes", data_b "not-a-constr");
      ("non-constructor list", data_list [ data_i 0 ]) ]

(** Canonical Minting ScriptInfo: [Constr 0 [CurrencySymbol]]. *)
let minting_script_info policy =
  data_constr P.ScriptInfo.minting_tag [ data_b policy ]

let minting_fragment ~policy =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "mint-finish" 20)) in
  get
    (F.minting_policy_is ~scope:sc ~context_var:"ctx"
       ~policy:(Bytes.of_string policy) ~site:(site "mint-policy" 21)
       ~reject:"wrong minting policy" ~success:done_f)

(** W10-D003 / S-02 Minting. The purpose boundary must hold in both
    directions: a Minting route rejects a Spending context just as the
    Spending routes reject a Minting one. *)
let test_s02_minting_purpose_and_policy _ =
  let arts, _ = assert_artifacts (minting_fragment ~policy:"policy-a") "mint.uplc" in
  let base = context ~outputs:[] ~signatories:[ "ben" ] ~lower:0 in
  let with_si si = with_script_info si base in
  (* The declared policy accepts. *)
  assert_success_eval arts (with_si (minting_script_info "policy-a"));
  List.iter
    (fun (label, script_info) ->
      let outcome =
        Eval_reference.evaluate_validator_with_data arts (with_si script_info)
      in
      assert_bool
        (label ^ ": expected rejection, got "
        ^ Eval_reference.string_of_outcome outcome)
        (Eval_reference.is_failure outcome))
    [ (* Policy identity: exact CurrencySymbol bytes, not a prefix or length. *)
      ("different policy", minting_script_info "policy-b");
      ("policy prefix", minting_script_info "policy-");
      ("empty policy", minting_script_info "");
      (* Purpose separation, the other direction from the Spending gate. *)
      ("Spending purpose", canonical_spending_script_info ());
      ("unknown high tag", data_constr 7 [ data_b "policy-a" ]);
      (* Minting arity: exactly one field. *)
      ("Minting arity 0", data_constr P.ScriptInfo.minting_tag []);
      ("Minting arity 2",
       data_constr P.ScriptInfo.minting_tag
         [ data_b "policy-a"; data_i 1 ]);
      (* Non-constructor ScriptInfo. *)
      ("non-constructor integer", data_i 3);
      ("non-constructor bytes", data_b "policy-a");
      ("non-constructor list", data_list [ data_b "policy-a" ]) ]

(** R4 requires the Minting stage to carry its own measured cap rather than
    inheriting the Spending budget. These are the measured values plus a small
    headroom, so drift is caught rather than absorbed. *)
let test_s02_minting_sizes _ =
  let arts, _ =
    assert_artifacts (minting_fragment ~policy:"policy-a") "mint-sizes.uplc"
  in
  let pretty = String.length arts.uplc_text in
  let compact =
    Option.value ~default:0 (Option.map String.length arts.uplc_compact_text)
  in
  let map =
    Option.value ~default:0 (Option.map String.length arts.source_map_v3)
  in
  Printf.printf "S-02 minting policy sizes: %d/%d/%d\n%!" pretty compact map;
  assert_bool "minting pretty is positive" (pretty > 0);
  (* Measured 2026-08-17: 5,075 / 3,973 / 3,240. Capped just above so drift is
     caught rather than absorbed. *)
  assert_bool "minting pretty cap" (pretty <= 5_600);
  assert_bool "minting compact cap" (compact <= 4_400);
  assert_bool "minting map cap" (map <= 3_600)

(** The Minting route must not be satisfiable by any Spending context, and the
    Spending route must not be satisfiable by any Minting context. Proving both
    against the same two contexts is what makes this a separation, rather than
    two independent checks that happen to pass. *)
let test_s02_purposes_are_mutually_exclusive _ =
  let minting_arts, _ =
    assert_artifacts (minting_fragment ~policy:"policy-a") "mint-x.uplc"
  in
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "x-finish" 30)) in
  let spending_arts, _ =
    assert_artifacts
      (get
         (F.signer_present ~scope:sc ~context_var:"ctx"
            ~pkh:(Bytes.of_string "ben") ~site:(site "x-signer" 31)
            ~reject:"missing signer" ~success:done_f))
      "spend-x.uplc"
  in
  let base = context ~outputs:[] ~signatories:[ "ben" ] ~lower:0 in
  let spending_ctx = with_script_info (canonical_spending_script_info ()) base in
  let minting_ctx = with_script_info (minting_script_info "policy-a") base in
  assert_success_eval spending_arts spending_ctx;
  assert_success_eval minting_arts minting_ctx;
  assert_failure_eval spending_arts minting_ctx;
  assert_failure_eval minting_arts spending_ctx

(** A Minting context whose mint Value is exactly [entries]. *)
let minting_context ~policy ~entries =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = policy; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

let one_token_fragment ~max_policies =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "mint1-finish" 40)) in
  get
    (F.minting_exactly_one_token ~scope:sc ~context_var:"ctx" ~max_policies
       ?ti_fields_var:None
       ~site:(site "mint1" 41) ~reject:"not a one-token mint" ?fail_term:None
       ~success:done_f)

(** W10-D003 / FC04 mint leg. The policy comes from ScriptInfo, so the check is
    about this script's own CurrencySymbol; unrelated policies are skipped. *)
let test_s02_minting_exactly_one_token _ =
  let arts, _ = assert_artifacts (one_token_fragment ~max_policies:8) "mint1.uplc" in
  let ctx entries = minting_context ~policy:"pol" ~entries in
  (* Exactly one token name under our policy, quantity one. *)
  assert_success_eval arts (ctx [ ("pol", [ ("nft", 1) ]) ]);
  (* Unrelated policies are allowed, before and after ours, and do not shadow
     it: a residual that matched on position rather than key would fail here. *)
  assert_success_eval arts
    (ctx [ ("other", [ ("junk", 5) ]); ("pol", [ ("nft", 1) ]) ]);
  assert_success_eval arts
    (ctx [ ("pol", [ ("nft", 1) ]); ("other", [ ("junk", 5) ]) ]);
  assert_success_eval arts
    (ctx [ ("a", [ ("x", 2) ]); ("pol", [ ("nft", 1) ]); ("z", [ ("y", 3) ]) ]);
  List.iter
    (fun (label, entries) ->
      let outcome = Eval_reference.evaluate_validator_with_data arts (ctx entries) in
      assert_bool
        (label ^ ": expected rejection, got "
        ^ Eval_reference.string_of_outcome outcome)
        (Eval_reference.is_failure outcome))
    [ ("our policy absent", [ ("other", [ ("nft", 1) ]) ]);
      ("empty mint", []);
      ("quantity two", [ ("pol", [ ("nft", 2) ]) ]);
      ("quantity zero", [ ("pol", [ ("nft", 0) ]) ]);
      ("negative quantity (burn)", [ ("pol", [ ("nft", -1) ]) ]);
      ("two token names", [ ("pol", [ ("nft", 1); ("second", 1) ]) ]);
      ("no token names", [ ("pol", []) ]);
      (* Duplicate entries for our own policy are malformed, not merged. *)
      ("our policy twice", [ ("pol", [ ("nft", 1) ]); ("pol", [ ("nft", 1) ]) ]) ]

(** The bound rejects rather than truncating: an over-long mint Value must not
    be silently accepted by walking only the first entries. *)
let test_s02_minting_bound_rejects _ =
  let arts, _ = assert_artifacts (one_token_fragment ~max_policies:2) "mint1-bound.uplc" in
  let ctx entries = minting_context ~policy:"pol" ~entries in
  assert_success_eval arts (ctx [ ("a", [ ("x", 1) ]); ("pol", [ ("nft", 1) ]) ]);
  let outcome =
    Eval_reference.evaluate_validator_with_data arts
      (ctx [ ("a", [ ("x", 1) ]); ("b", [ ("y", 1) ]); ("pol", [ ("nft", 1) ]) ])
  in
  assert_bool
    ("over the bound must reject, got " ^ Eval_reference.string_of_outcome outcome)
    (Eval_reference.is_failure outcome)

(** The mint leg is still purpose-gated: a Spending context cannot reach it. *)
let test_s02_minting_one_token_is_purpose_gated _ =
  let arts, _ = assert_artifacts (one_token_fragment ~max_policies:8) "mint1-gate.uplc" in
  let spending =
    with_script_info (canonical_spending_script_info ())
      (context ~outputs:[] ~signatories:[ "ben" ] ~lower:0)
  in
  assert_failure_eval arts spending

let minting_context_full ~policy ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = policy; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

(** The composed FC04 one-shot policy: the authority reference is consumed
    exactly once, and under our own policy exactly one token is minted at
    quantity one. Composition is the point -- each leg is a separate fragment
    and the success continuation chains them into one residual. *)
let one_shot_fragment () =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "oneshot-finish" 50)) in
  let mint_leg =
    get
      (F.minting_exactly_one_token ~scope:sc ~context_var:"ctx" ~max_policies:8
         ?ti_fields_var:None
         ~site:(site "oneshot-mint" 51) ~reject:"not a one-token mint" ?fail_term:None
         ~success:done_f)
  in
  get
    (F.minting_authority_input_spent ~scope:sc ~context_var:"ctx"
       ~tx_id:(Bytes.of_string "auth-tx") ~index:1 ~max_inputs:8
       ?ti_fields_var:None
       ~site:(site "oneshot-authority" 52) ~reject:"authority not spent once" ?fail_term:None
       ~success:mint_leg)

let test_s02_minting_one_shot _ =
  let arts, _ = assert_artifacts (one_shot_fragment ()) "oneshot.uplc" in
  let ctx ~entries ~input_refs =
    minting_context_full ~policy:"pol" ~entries ~input_refs
  in
  let good_mint = [ ("pol", [ ("nft", 1) ]) ] in
  let authority = [ ("other-tx", 0); ("auth-tx", 1) ] in
  (* Both legs satisfied. *)
  assert_success_eval arts (ctx ~entries:good_mint ~input_refs:authority);
  List.iter
    (fun (label, entries, input_refs) ->
      let outcome =
        Eval_reference.evaluate_validator_with_data arts (ctx ~entries ~input_refs)
      in
      assert_bool
        (label ^ ": expected rejection, got "
        ^ Eval_reference.string_of_outcome outcome)
        (Eval_reference.is_failure outcome))
    [ (* Authority leg. *)
      ("authority absent", good_mint, [ ("other-tx", 0) ]);
      ("authority wrong tx id", good_mint, [ ("nope-tx", 1) ]);
      ("authority wrong index", good_mint, [ ("auth-tx", 2) ]);
      ("authority twice", good_mint, [ ("auth-tx", 1); ("auth-tx", 1) ]);
      ("no inputs at all", good_mint, []);
      (* Mint leg, with the authority satisfied, so the rejection is the mint. *)
      ("authority ok but two tokens",
       [ ("pol", [ ("nft", 1); ("other", 1) ]) ], authority);
      ("authority ok but quantity two", [ ("pol", [ ("nft", 2) ]) ], authority);
      ("authority ok but wrong policy", [ ("nope", [ ("nft", 1) ]) ], authority) ]

(** One-shot is still purpose-gated: a Spending context cannot reach either
    leg, so a Spending transaction cannot drive the minting policy. *)
let test_s02_one_shot_is_purpose_gated _ =
  let arts, _ = assert_artifacts (one_shot_fragment ()) "oneshot-gate.uplc" in
  assert_failure_eval arts
    (with_script_info (canonical_spending_script_info ())
       (context ~outputs:[] ~signatories:[ "ben" ] ~lower:0))

(** Substrate-only clean-break counterfactuals (not public FE artifact proof).

    Exact 56-hex PaymentKeyHash / 64-hex TxId normalize to 28/32 bytes; shared
    fragments evaluated against Sc_fixture. Labels are never hashed. *)

let exact_pkh hex =
  match Residual_line_dsl.normalize_source_keyhash ~line:1 hex with
  | Ok value -> value
  | Error (message, line) ->
      assert_failure
        (Printf.sprintf "keyhash normalize line %d: %s" line message)

let exact_txid hex =
  match Residual_line_dsl.normalize_source_txid ~line:1 hex with
  | Ok value -> value
  | Error (message, line) ->
      assert_failure
        (Printf.sprintf "TxId normalize line %d: %s" line message)

let fc03_a1 =
  exact_pkh "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let fc03_a2 =
  exact_pkh "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let fc03_a3 =
  exact_pkh "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let fc03_other =
  exact_pkh "865a8e2ab14d2dc3b6f68e244b03af75c9bdaa6e0d62b8ae57ca0458"
let fc04_authority_txid = exact_txid (String.make 64 '1')
(* Ledger-shaped current policy bytes (ScriptInfo CurrencySymbol stand-in).
    Never compiled into the residual as a policy constant — only supplied via
    Minting ScriptInfo / mint map keys in Sc_fixture. *)
let fc04_current_policy =
  exact_pkh "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"
let fc04_unrelated_policy = exact_pkh (String.make 56 'd')
let fc04_wrong_policy = exact_pkh (String.make 56 'f')

let test_fc03_exact_binding_substrate_only _ =
  assert_equal ~printer:string_of_int 28 (String.length fc03_a1);
  assert_equal ~printer:string_of_int 28 (String.length fc03_a2);
  assert_equal ~printer:string_of_int 28 (String.length fc03_a3);
  assert_equal ~printer:string_of_int 28 (String.length fc03_other);
  let fragment =
    signer_count_fragment
      ~authorized:[ fc03_a1; fc03_a2; fc03_a3 ]
      ~threshold:2 ~max_signatories:8 ()
  in
  let arts, _ = assert_artifacts fragment "fc03-exact-substrate.uplc" in
  let ctx signatories = context ~outputs:[] ~signatories ~lower:0 in
  assert_success_eval arts (ctx [ fc03_a1; fc03_a2 ]);
  assert_success_eval arts (ctx [ fc03_a1; fc03_a1; fc03_a2 ]);
  assert_success_eval arts (ctx [ fc03_a1; fc03_a2; fc03_other ]);
  assert_failure_eval arts (ctx [ fc03_a1; fc03_a1 ]);
  assert_failure_eval arts (ctx [ fc03_a1; fc03_other ]);
  assert_failure_eval arts (ctx [ fc03_a1 ]);
  assert_failure_eval arts (ctx []);
  assert_failure_eval arts
    (ctx
       [ fc03_a1; fc03_a1; fc03_a1; fc03_a1; fc03_a1; fc03_a1; fc03_a1; fc03_a1;
         fc03_a1 ])

let one_shot_exact_fragment () =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "exact-finish" 70)) in
  let mint_leg =
    get
      (F.minting_exactly_one_token ~scope:sc ~context_var:"ctx" ~max_policies:8
         ?ti_fields_var:None
         ~site:(site "exact-mint" 71) ~reject:"not a one-token mint" ?fail_term:None
         ~success:done_f)
  in
  get
    (F.minting_authority_input_spent ~scope:sc ~context_var:"ctx"
       ~tx_id:(Bytes.of_string fc04_authority_txid) ~index:0 ~max_inputs:8
       ?ti_fields_var:None
       ~site:(site "exact-authority" 72) ~reject:"authority not spent once" ?fail_term:None
       ~success:mint_leg)

let test_fc04_exact_binding_substrate_only _ =
  assert_equal ~printer:string_of_int 32 (String.length fc04_authority_txid);
  assert_equal ~printer:string_of_int 28 (String.length fc04_current_policy);
  let arts, _ = assert_artifacts (one_shot_exact_fragment ()) "fc04-exact-substrate.uplc" in
  (* Policy bytes come only from Minting ScriptInfo / mint keys (dynamic). *)
  let policy = fc04_current_policy in
  let ctx ~entries ~input_refs =
    minting_context_full ~policy ~entries ~input_refs
  in
  let authority = [ (fc04_authority_txid, 0) ] in
  let good = [ (policy, [ ("bb", 1) ]) ] in
  assert_success_eval arts (ctx ~entries:good ~input_refs:authority);
  assert_success_eval arts
    (ctx ~entries:[ (policy, [ ("cc", 1) ]) ] ~input_refs:authority);
  assert_success_eval arts
    (ctx
       ~entries:
         [ (policy, [ ("bb", 1) ]); (fc04_unrelated_policy, [ ("ee", 2) ]) ]
       ~input_refs:authority);
  assert_failure_eval arts (ctx ~entries:good ~input_refs:[]);
  assert_failure_eval arts
    (ctx ~entries:good
       ~input_refs:[ (fc04_authority_txid, 0); (fc04_authority_txid, 0) ]);
  assert_failure_eval arts
    (ctx ~entries:[ (policy, [ ("bb", 1); ("cc", 0) ]) ] ~input_refs:authority);
  assert_failure_eval arts
    (ctx ~entries:[ (policy, [ ("bb", 0) ]) ] ~input_refs:authority);
  assert_failure_eval arts
    (ctx ~entries:[ (policy, [ ("bb", 2) ]) ] ~input_refs:authority);
  assert_failure_eval arts
    (ctx ~entries:[ (policy, [ ("bb", -1) ]) ] ~input_refs:authority);
  assert_failure_eval arts
    (ctx ~entries:[ (fc04_wrong_policy, [ ("bb", 1) ]) ] ~input_refs:authority)

(** W10-D001 / FC02: exact redeemer message equality, composed with the signer
    leg so the fragment states "message ok AND owner signed". *)
let fc02_fragment ~message ~pkh =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "fc02-finish" 60)) in
  let signer =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx" ~pkh:(Bytes.of_string pkh)
         ~site:(site "fc02-signer" 61) ~reject:"owner did not sign"
         ~success:done_f)
  in
  get
    (F.redeemer_message_is ~scope:sc ~context_var:"ctx"
       ~message:(Bytes.of_string message) ~site:(site "fc02-message" 62)
       ~reject:"wrong redeemer message" ~success:signer)

let test_fc02_redeemer_message _ =
  let arts, _ =
    assert_artifacts (fc02_fragment ~message:"Hello, World!" ~pkh:"owner")
      "fc02.uplc"
  in
  let ctx ~redeemer ~signatories =
    with_script_info (canonical_spending_script_info ())
      (mutate_context_fields
         (fun fields ->
           List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
         (context ~outputs:[] ~signatories ~lower:0))
  in
  let hello = data_b "Hello, World!" in
  assert_success_eval arts (ctx ~redeemer:hello ~signatories:[ "owner" ]);
  List.iter
    (fun (label, redeemer, signatories) ->
      let outcome =
        Eval_reference.evaluate_validator_with_data arts
          (ctx ~redeemer ~signatories)
      in
      assert_bool
        (label ^ ": expected rejection, got "
        ^ Eval_reference.string_of_outcome outcome)
        (Eval_reference.is_failure outcome))
    [ (* Both conjuncts are load-bearing, each isolated from the other. *)
      ("message ok but owner absent", hello, [ "other" ]);
      ("owner signed but message missing bang", data_b "Hello, World", [ "owner" ]);
      ("trailing NUL", data_b "Hello, World!\000", [ "owner" ]);
      ("leading space", data_b " Hello, World!", [ "owner" ]);
      ("empty message", data_b "", [ "owner" ]);
      ("wrong message", data_b "Goodbye", [ "owner" ]);
      (* A redeemer that is not a byte string at all. *)
      ("integer redeemer", data_i 0, [ "owner" ]);
      ("constr redeemer", data_constr 0 [], [ "owner" ]);
      ("list redeemer", data_list [ data_b "Hello, World!" ], [ "owner" ]) ]

(** W10-D004 / FC06: the hashlock opens only for a preimage whose sha256 is the
    frozen digest, and the buyer must also have signed.

    The expected digest is computed here with the same library the evaluator
    uses, so this pins that the residual hashes on chain rather than matching a
    constant pasted into the test. *)
let sha256_bytes value =
  let hex = Cabol_common.Sha256.hex_bytes value in
  let out = Bytes.create (String.length hex / 2) in
  String.iteri
    (fun index _ ->
      if index mod 2 = 0 then
        Bytes.set out (index / 2)
          (Char.chr (int_of_string ("0x" ^ String.sub hex index 2))))
    hex;
  out

let fc06_fragment ~digest ~pkh =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "fc06-finish" 70)) in
  let signer =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx" ~pkh:(Bytes.of_string pkh)
         ~site:(site "fc06-signer" 71) ~reject:"buyer did not sign"
         ~success:done_f)
  in
  get
    (F.redeemer_hash_is ~scope:sc ~context_var:"ctx" ~digest
       ~site:(site "fc06-hashlock" 72) ~reject:"preimage does not open the lock"
       ~success:signer)

let test_fc06_hashlock _ =
  let preimage = Bytes.of_string "open-sesame" in
  let digest = sha256_bytes preimage in
  let arts, _ = assert_artifacts (fc06_fragment ~digest ~pkh:"buyer") "fc06.uplc" in
  let ctx ~redeemer ~signatories =
    with_script_info (canonical_spending_script_info ())
      (mutate_context_fields
         (fun fields -> List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
         (context ~outputs:[] ~signatories ~lower:0))
  in
  let as_data b = U.B b in
  assert_success_eval arts
    (ctx ~redeemer:(as_data preimage) ~signatories:[ "buyer" ]);
  List.iter
    (fun (label, redeemer, signatories) ->
      let outcome =
        Eval_reference.evaluate_validator_with_data arts (ctx ~redeemer ~signatories)
      in
      assert_bool
        (label ^ ": expected rejection, got "
        ^ Eval_reference.string_of_outcome outcome)
        (Eval_reference.is_failure outcome))
    [ (* Both conjuncts isolated. *)
      ("right preimage but buyer absent", as_data preimage, [ "other" ]);
      ("wrong preimage", as_data (Bytes.of_string "guess"), [ "buyer" ]);
      ("empty preimage", as_data Bytes.empty, [ "buyer" ]);
      ("preimage with a trailing byte",
       as_data (Bytes.of_string "open-sesame!"), [ "buyer" ]);
      (* Supplying the digest itself must not open the lock: the residual
         hashes its input rather than comparing it directly. *)
      ("digest supplied as preimage", as_data digest, [ "buyer" ]);
      ("non-bytes redeemer", data_i 0, [ "buyer" ]) ]

(** W10-D008 / W9-004: the deadline comes from the datum, not from the source.

    The decisive property is that ONE compiled program follows the datum: the
    same artifact must accept and reject purely according to the deadline the
    locked output carries. A compiled-in constant cannot do that. *)
let test_fc01_datum_deadline _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "d008-finish" 80)) in
  let fragment =
    get
      (F.validity_lower_at_least_datum_deadline ~scope:sc ~context_var:"ctx"
         ~site:(site "d008-deadline" 81) ~reject:"before the datum deadline"
         ~success:done_f)
  in
  let arts, _ = assert_artifacts fragment "d008.uplc" in
  (* Spending ScriptInfo carrying a vesting datum with the given deadline. *)
  let ctx ~deadline ~lower =
    let script_info =
      data_constr P.ScriptInfo.spending_tag
        [ data_constr 0 [ data_b "d008-tx"; data_i 0 ];
          data_constr P.Maybe.just_tag
            [ data_constr 0 [ data_b "ben"; data_i deadline ] ] ]
    in
    with_script_info script_info
      (context ~outputs:[] ~signatories:[ "ben" ] ~lower)
  in
  (* One artifact, two datums: the decision follows the datum. *)
  assert_success_eval arts (ctx ~deadline:1000 ~lower:1000);
  assert_success_eval arts (ctx ~deadline:1000 ~lower:5000);
  assert_failure_eval arts (ctx ~deadline:1000 ~lower:999);
  (* Raising the datum deadline alone flips the same lower bound to a reject,
     which a source constant could not express. *)
  assert_success_eval arts (ctx ~deadline:500 ~lower:600);
  assert_failure_eval arts (ctx ~deadline:900 ~lower:600);
  (* Boundary is inclusive at the datum deadline. *)
  assert_success_eval arts (ctx ~deadline:42 ~lower:42);
  assert_failure_eval arts (ctx ~deadline:43 ~lower:42)

let test_composed_evaluation _ =
  let arts, composed_locs = assert_artifacts (fragment ()) "a4g-s1.uplc" in
  let pretty_size = String.length arts.uplc_text in
  let compact_size =
    Option.value ~default:0 (Option.map String.length arts.uplc_compact_text)
  in
  let map_size =
    Option.value ~default:0 (Option.map String.length arts.source_map_v3)
  in
  Printf.printf "A4g-S1 composed M8 sizes: %d/%d/%d\n%!"
    pretty_size compact_size map_size;
  (* S1 ABI migration: the real-shape walks (Address/credential layers,
     nested Map Value decode, byte-identical-output dedup) grew the composed
     artifact from ~50k to a measured 344,491/113,549/50,455
     (pretty/compact/map).
     Strict Bool closure check on the shared lower walk: measured
     380,394/125,452/52,759. The pretty and compact caps are those
     measured values. The growth comes from the strict Bool closure
     check. The map cap still covers 52,759. *)
  assert_bool "composed M8 pretty size is deployable" (pretty_size <= 380_394);
  (* S-02 raised the frozen Checkpoint-C compact budget from 50,000 to 50,400.
     The Spending ScriptInfo gate costs 690 compact bytes, taking composed M8
     from 49,473 to 50,163. The budget counts characters of textual UPLC, a
     project-internal deployability proxy rather than the on-chain flat/CBOR
     limit, and 0.33% buys purpose separation: without the gate a Minting
     ScriptContext is accepted by a Spending validator. Approved by the user
     on 2026-08-17; see the S-02 evidence dossier. *)
  assert_bool "composed M8 compact size is deployable" (compact_size <= 125_452);
  assert_bool "composed M8 map size is deployable" (map_size <= 56_000);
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
  (* First-match: ben is HEAD, so a trailing malformed element is not
     decoded. A ninth matching signer is still a member. *)
  assert_success_eval arts
    (context_data
       ~outputs:[ output ~address:"ben" ~lovelace:5 ]
       ~signatories:[ data_b "ben"; data_i 7 ] ~lower:100);
  assert_success_eval arts
    (context_data
       ~outputs:[ output ~address:"ben" ~lovelace:5 ]
       ~signatories:(List.init 9 (fun _ -> data_b "ben")) ~lower:100);
  assert_failure_eval arts
    (context_data
       ~outputs:[ output ~address:"ben" ~lovelace:5 ]
       ~signatories:[ data_i 7; data_b "ben" ] ~lower:100);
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
  assert_success_eval arts (with_range (real_interval_fields ~lower:100 ~upper:200));
  assert_failure_eval arts (with_outer_tag 1 valid);
  assert_failure_eval arts (with_txinfo_tag 1 valid);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_b "arity") ~valid_range:(data_i 7)
       ~outputs:[] ~signatories:[] ~lower:100);
  assert_failure_eval arts (with_range []);
  assert_failure_eval arts (with_range [ real_bound ~t:100 ~closed:true ]);
  assert_failure_eval arts
    (with_range
       (real_interval_fields ~lower:100 ~upper:200 @ [ data_i 300 ]))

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
  assert_success_eval arts
    (with_range (real_interval_fields ~lower:100 ~upper:200));
  assert_failure_eval arts (with_range []);
  assert_failure_eval arts (with_range [ data_i 100 ]);
  assert_failure_eval arts
    (with_range
       (real_interval_fields ~lower:100 ~upper:200 @ [ data_i 300 ]))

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
  (* The inner validity walk now reserves a4g0..a4g40 (priv 0..40; the
     one-compare change of cost-exp run 4 removes the eff join, 12 fewer
     reserved privates per walk). Odd continuation binders are inlined
     out of the compact text. The outer walk's privates come from the
     fallback path, whose first emitted binder is a4g41 (same fallback
     position as a4g53 before the change; region shape unchanged). *)
  assert_bool "fallback private binder is legal and emitted"
    (contains ~needle:"a4g41" compact)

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
  (* Lane 97: every output counts, including byte-identical ones — the
     ledger's outputs form a list, not a set. *)
  let exact_eight =
    List.init 8 (fun i -> output ~address:"ben" ~lovelace:(i + 1))
  in
  let m8, _ = assert_artifacts (paid_fragment ~minimum:5 ~max_outputs:8 ()) "m8.uplc" in
  assert_success_eval m8
    (context ~outputs:exact_eight ~signatories:[] ~lower:100);
  (* Equal amounts both count: eight identical 1-lovelace outputs sum to 8. *)
  assert_success_eval m8
    (context
       ~outputs:(List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1))
       ~signatories:[] ~lower:100);
  assert_failure_eval m8
    (context
       ~outputs:(List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1)
                @ [ output ~address:"other" ~lovelace:100 ])
       ~signatories:[] ~lower:100);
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
  (* S-02: the finalized term carries the Spending ScriptInfo gate (one
     PNullList, two PUnConstrData).  S1 ABI migration rebased the rest: the
     Address/credential decode adds PUnConstrData/PFstPair/PSndPair layers;
     the Map Value decode adds PUnMapData/PEqualsByteString/PAdd.  Lane 97
     removed the byte-identical-output dedup (wrong-verdict defect on equal
     amounts): no PEqualsData/PMkCons/PMkNilData, the recursive call drops
     the seen-list argument (three args: tail, acc, remaining), and the
     PNullList count drops by the dedup walk's null check.
     Lane 48r2 S2 (nested kind checks via the shared table) adds null-checks
     on the nested payload lists: PNullList 7 -> 12, minus the dedup one
     below. Business-logic counts and all structural assertions below are
     otherwise unchanged. *)
  assert_equal 11 (count_prim C.PNullList term);
  assert_equal 7 (count_prim C.PUnConstrData term);
  assert_equal 1 (count_prim C.PSub term);
  assert_equal 3 (count_prim C.PUnBData term);
  assert_equal 3 (count_prim C.PEqualsByteString term);
  assert_equal 3 (count_prim C.PAdd term);
  assert_equal 2 (count_prim C.PLte term);
  assert_equal 0 (count_prim C.PEqualsData term);
  assert_equal 2 (count_prim C.PUnMapData term);
  assert_equal 0 (count_prim C.PMkCons term);
  assert_equal 0 (count_prim C.PMkNilData term);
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

(* DEF-D-01: the dispatcher must reserve every name its branch bodies
   reference before minting binder names, exactly like [builder] reserves
   its downstream. The trap plants a FREE variable in a branch body whose
   name equals the first [a4g_*] binder the dispatcher generates for that
   projection site: unreserved, the generated binder silently captures the
   reference; reserved, the build fails as a duplicate name. *)
let test_dispatch_reserves_branch_body_names _ =
  let sc = scope () in
  let branch_done =
    get (F.unit_success ~scope:sc ~site:(site "reserve-inner-done" 160))
  in
  let outer_done =
    get (F.unit_success ~scope:sc ~site:(site "reserve-outer-done" 165))
  in
  let projection_site = site "reserve-projection" 161 in
  let trap =
    Printf.sprintf "a4g_%s_%s_%s_%d" (encoded_name "adabasic-a4g-s1")
      (encoded_name "reserve-projection")
      (encoded_name "redeemer_context_unconstr_k") 0
  in
  let branch =
    get
      (F.validity_starts_after_bound ~scope:sc ~context_var:"ctx"
         ~deadline_var:trap ~site:(site "reserve-branch" 162)
         ~reject:"too early" ~success:branch_done)
  in
  match
    F.dispatch_redeemer_int ~scope:sc ~context_var:"ctx" ~projection_site
      ~first_tag:0 ~first_branch_site:(site "outer-first" 172)
      ~first_branch:branch ~second_tag:1
      ~second_branch_site:(site "outer-second" 173) ~second_branch:outer_done
      ~dispatch_site:(site "outer-dispatch" 174) ~reject:"outer reject"
  with
  | Error e -> assert_equal "A4G-E-DUPLICATE-NAME" (F.error_code e)
  | Ok _ ->
      assert_failure
        "dispatcher generated a binder that captures a branch-body name"

(* DEF-D-02: ad-hoc derived binders must go through the builder's
   used/reserved tables. Both traps plant a downstream body that references
   the exact string a derived binder will use, via
   [validity_starts_after_bound ~deadline_var] (which emits that name as a
   free [TVar]); before the fix both routes compiled with the derived
   binder silently capturing the reference. *)
let test_mint_claims_derived_names _ =
  let sc = scope () in
  let done_f =
    get (F.unit_success ~scope:sc ~site:(site "mint-claim-done" 180))
  in
  let mint_site = site "mint-claim" 181 in
  let fresh role =
    Printf.sprintf "a4g_%s_%s_%s_%d" (encoded_name "adabasic-a4g-s1")
      (encoded_name "mint-claim") (encoded_name ("mint1_" ^ role)) 0
  in
  (* [project_mint] derives its step binders as <mint_k>_m<N> /
     <mint_data>_m<N> for N in 1..P.TxInfo.mint. *)
  let trap = fresh "mint_data" ^ "_m1" in
  let downstream =
    get
      (F.validity_starts_after_bound ~scope:sc ~context_var:"ctx"
         ~deadline_var:trap ~site:(site "mint-claim-deadline" 182)
         ~reject:"too early" ~success:done_f)
  in
  match
    F.minting_exactly_one_token ?max_policies:None ?ti_fields_var:None
      ~scope:sc
      ~context_var:"ctx" ~site:mint_site ~reject:"mint shape" ?fail_term:None
      ~success:downstream
  with
  | Error e -> assert_equal "A4G-E-DUPLICATE-NAME" (F.error_code e)
  | Ok _ -> assert_failure "derived mint binder captured a downstream name"

let test_datum_deadline_claims_derived_names _ =
  let sc = scope () in
  let done_f =
    get (F.unit_success ~scope:sc ~site:(site "dd-claim-done" 190))
  in
  let dd_site = site "dd-claim" 191 in
  let fresh role =
    Printf.sprintf "a4g_%s_%s_%s_%d" (encoded_name "adabasic-a4g-s1")
      (encoded_name "dd-claim") (encoded_name ("datum_deadline_" ^ role)) 0
  in
  (* [tails_to] derives its step binders as <k>_s<N> / <var>_s<N> for
     N in 1..count-1 with k/var the at7 pair. *)
  let trap = fresh "at7_k" ^ "_s1" in
  let downstream =
    get
      (F.validity_starts_after_bound ~scope:sc ~context_var:"ctx"
         ~deadline_var:trap ~site:(site "dd-claim-deadline" 192)
         ~reject:"too early" ~success:done_f)
  in
  match
    F.validity_lower_at_least_datum_deadline ~scope:sc ~context_var:"ctx"
      ~site:dd_site ~reject:"deadline shape" ~success:downstream
  with
  | Error e -> assert_equal "A4G-E-DUPLICATE-NAME" (F.error_code e)
  | Ok _ ->
      assert_failure "derived tails_to binder captured a downstream name"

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
  (* S-02: the finalized dispatcher carries the Spending ScriptInfo gate. Its
     exact contribution is PUnConstrData +2, PFstPair +1, PSndPair +2,
     PTailList +4, PHeadList +1, PNullList +1, PEq +1, and one extra pair of
     branches. Business-logic counts below are unchanged. Lane 48r2 S2
     (nested kind checks via the shared table) adds nested payload null-checks
     and gate branches: PNullList 3 -> 8, count_ifs 8 -> 15. The a/b
     determinism check above still holds, so both copies moved together. *)
  assert_equal 0 (count_prim C.PListLength (F.term a));
  assert_equal 4 (count_prim C.PUnConstrData (F.term a));
  assert_equal 3 (count_prim C.PFstPair (F.term a));
  assert_equal 4 (count_prim C.PSndPair (F.term a));
  assert_equal 24 (count_prim C.PTailList (F.term a));
  assert_equal 3 (count_prim C.PHeadList (F.term a));
  assert_equal 8 (count_prim C.PNullList (F.term a));
  assert_equal 3
    (count_prim_containing C.PTailList
       (encoded_name "shape_script_context_tail_k") (F.term a));
  assert_equal 16
    (count_prim_containing C.PTailList (encoded_name "shape_txinfo_tail_k")
       (F.term a));
  assert_equal 1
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
  assert_equal 15 (count_ifs (F.term a));
  assert_no_tselect (F.term a);
  let arts_a, locs_a = assert_artifacts a "dispatch-shape.uplc" in
  let arts_b, locs_b = assert_artifacts b "dispatch-shape.uplc" in
  assert_bool "compiled dispatcher decodes ScriptContext"
    (contains ~needle:"unConstrData" arts_a.uplc_text);
  assert_bool "compiled dispatcher compares integers"
    (contains ~needle:"equalsInteger" arts_a.uplc_text);
  (* PV11: the O3 ifThenElse->case rewrite turns the dispatcher's
     tag-comparison conditionals (Bool-known, Delay branches) into
     UPLC 1.1.0 case terms — still lazy (only the chosen branch is
     evaluated). *)
  assert_bool "compiled dispatcher has lazy conditionals"
    (contains ~needle:"(case" arts_a.uplc_text);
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
  (* Lane 97: every output counts, including byte-identical ones — eight
     identical 1-lovelace outputs to the beneficiary sum to 8 >= 5. *)
  assert_success_eval arts
    (claim_context
       ~outputs:(List.init 8 (fun i -> output ~address:"ben" ~lovelace:(i + 1)))
       ~signatories:[ "ben" ] ~lower:100);
  assert_success_eval arts
    (claim_context
       ~outputs:(List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1))
       ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (claim_context
       ~outputs:(List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1)
                @ [ output ~address:"other" ~lovelace:100 ])
       ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 0)
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:(List.init 8 (fun i -> output ~address:"ben" ~lovelace:(i + 1))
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
  (* S1 ABI migration: measured 461,088/155,112/71,018 (the dispatcher
     duplicates the claim branch's real-shape walks); caps = +10%. *)
  assert_bool "two-branch dispatcher pretty size is deployable" (pretty <= 510_000);
  assert_bool "two-branch dispatcher compact size is deployable" (compact <= 170_000);
  assert_bool "two-branch dispatcher map size is deployable" (map <= 80_000);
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
  (* S1 rebased: the codegen splices continuation bodies at every use, so
     the dispatcher's duplication of the (now larger) real-shape claim walk
     measures 81,601 pretty characters of overhead; cap = +10%. *)
  assert_bool "dispatch overhead pretty remains bounded"
    (pretty <= claim_pretty + cancel_pretty + 90_000);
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
  (match
     call
       ~authorized:(List.init 9 (fun i -> Bytes.of_string (string_of_int i)))
       ()
   with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("authorized axis of 9 keys should be accepted: " ^ F.error_message e));
  (* Zero is now legal: a 0-of-N threshold is how the canonical Karda route
     states "no condition" while still projecting tx.signatories, which is
     what lets FC00 be written in the array language at all. Over-cardinality
     is still rejected -- the bound that catches a real mistake. *)
  (match call ~threshold:0 () with
  | Ok _ -> ()
  | Error e ->
      assert_failure ("threshold 0 should be accepted: " ^ F.error_message e));
  expect "A4G-E-THRESHOLD" (call ~threshold:2 ());
  expect "A4G-E-MAX-SIGNATORIES" (call ~max_signatories:(-1) ());
  (match call ~max_signatories:9 () with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("max_signatories 9 should be accepted: " ^ F.error_message e));
  (match
     F.bounded_authorized_signer_count_at_least ~scope:sc ~context_var:"ctx"
       ~authorized:[ Bytes.of_string "alice" ] ~threshold:1
       ?max_signatories:None
       ~loop_site:(site "validation-loop" 61)
       ~membership_site:(site "validation-membership" 62)
       ~sum_site:(site "validation-sum" 63)
       ~threshold_site:(site "validation-threshold" 64)
       ~overflow_site:(site "validation-overflow" 65) ~reject:"reject"
       ~overflow_reject:"overflow" ~success:done_f
   with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("omitted max_signatories should be accepted: " ^ F.error_message e))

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
  (* S-02: +4 PTailList and +1 PNullList come from the Spending ScriptInfo
     gate on this finalized route; the business-logic counts are unchanged.
     karda-fc03-live-fused-walk-once (run 3, 2026-10-19): the signatories
     field is read during the single TxInfo validation descent instead of a
     second walk of eight fields: PTailList 34 -> 26. Lane 48r2 S2 (nested
     kind checks via the shared table) adds nested payload null-checks:
     PNullList 6 -> 11; the business-logic counts are unchanged. *)
  assert_equal ~printer:string_of_int 0 (count_prim C.PListLength term);
  assert_equal ~printer:string_of_int 26 (count_prim C.PTailList term);
  assert_equal ~printer:string_of_int 11 (count_prim C.PNullList term);
  assert_equal ~printer:string_of_int 19
    (count_prim_containing C.PTailList
       (encoded_name "shape_script_context_tail_k") term
     + count_prim_containing C.PTailList (encoded_name "shape_txinfo_tail_k")
         term);
  assert_equal ~printer:string_of_int 1
    (count_prim_containing C.PNullList
       (encoded_name "shape_script_context_null_k") term);
  assert_equal ~printer:string_of_int 1
    (count_prim_containing C.PNullList (encoded_name "shape_txinfo_null_k")
       term);
  assert_equal ~printer:string_of_int 3 (count_prim C.PUnBData term);
  assert_equal ~printer:string_of_int 2 (count_prim C.PEqualsByteString term);
  assert_equal ~printer:string_of_int 1 (count_prim C.PAdd term);
  assert_equal ~printer:string_of_int 1 (count_prim C.PSub term);
  assert_equal ~printer:string_of_int 2 (count_prim C.PLte term);
  assert_equal ~printer:string_of_int 1 (count_prim C.PMkNilData term);
  assert_equal ~printer:string_of_int 3 (count_prim C.PBData term);
  assert_equal ~printer:string_of_int 3 (count_prim C.PMkCons term);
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
    | U.TLocated (_, term) -> go term
    | U.Var _ | U.Constant _ | U.Error | U.Builtin _ -> 1
    | U.Delay t | U.Force t -> 1 + go t
    | U.Lambda (_, t) -> 1 + go t
    | U.Apply (a, b) -> 1 + go a + go b
    | U.Case (c, bs) -> 1 + go c + List.fold_left (fun n b -> n + go b) 0 bs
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
  (* S1 rebased caps; see the composed-evaluation note.
     Strict Bool closure check on the shared lower walk: measured M8
     380,394/125,452/52,754. The pretty and compact caps are those
     measured values. The growth comes from the strict Bool closure
     check. *)
  assert_bool "pretty size is bounded" (p8 <= 380_394);
  (* S-02 raised the frozen Checkpoint-C compact budget from 50,000 to 50,400.
     The Spending ScriptInfo gate costs 690 compact bytes, taking composed M8
     from 49,473 to 50,163. The budget counts characters of textual UPLC, a
     project-internal deployability proxy rather than the on-chain flat/CBOR
     limit, and 0.33% buys purpose separation: without the gate a Minting
     ScriptContext is accepted by a Spending validator. Approved by the user
     on 2026-08-17; see the S-02 evidence dossier. *)
  assert_bool "compact size is bounded" (c8 <= 125_452);
  assert_bool "map size is bounded" (m8 <= 56_000);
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
    (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
       ~decoder_use_site:(site "decoded-context" 200)
       ~stable_projection_site:projection ~reject:"malformed context"
       ~body:callback)

let decoded_bounded_signer_fragment () =
  decoded_fragment (fun context ->
      let sc = scope () in
      let unit_success =
        get
          (F.unit_success ~scope:sc
             ~site:(site "3b-bounded-signer-success" 290))
      in
      F.signer_present_in_context ~max_signatories:8
        ~overflow_site:(site "3b-bounded-signer-overflow" 291)
        ~overflow_reject:"3b too many signers" ~context
        ~pkh:(Bytes.of_string "ben")
        ~site:(site "3b-bounded-signer" 292) ~reject:"3b signer missing"
        ~success:unit_success ())

let test_decoded_context_bounded_signer _ =
  let fragment = decoded_bounded_signer_fragment () in
  let arts, _ = assert_artifacts fragment "decoded-bounded-signer.uplc" in
  let context signatories = context_data ~outputs:[] ~signatories ~lower:0 in
  assert_success_eval arts
    (context (data_b "ben" :: List.init 7 (fun _ -> data_b "other")));
  assert_success_eval arts
    (context (List.init 7 (fun _ -> data_b "other") @ [ data_b "ben" ]));
  assert_failure_eval arts
    (context (data_b "ben" :: List.init 8 (fun _ -> data_b "other")));
  assert_failure_eval arts
    (context (List.init 8 (fun _ -> data_b "other") @ [ data_b "ben" ]));
  (* Cardinality does not change first-match element decoding inside MAX. *)
  assert_success_eval arts (context [ data_b "ben"; data_i 7 ]);
  assert_failure_eval arts
    (context (List.init 8 (fun _ -> data_b "other")));
  let sc = scope () in
  let invalid_overflow_site : F.site =
    { stable_name = "aliased-context-signer";
      loc = { (loc 293 2) with line_start = 0 } }
  in
  let aliased_result =
    F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc
      ~context_var:"ctx" ~decoder_use_site:(site "aliased-decoder" 294)
      ~stable_projection_site:None ~reject:"malformed context"
      ~body:(fun context ->
        let done_f =
          get
            (F.unit_success ~scope:sc
               ~site:(site "aliased-context-finish" 295))
        in
        F.signer_present_in_context ~max_signatories:8
          ~overflow_site:invalid_overflow_site
          ~overflow_reject:"too many transaction signers" ~context
          ~pkh:(Bytes.of_string "ben")
          ~site:(site "aliased-context-signer" 293)
          ~reject:"signer missing" ~success:done_f ())
  in
  match aliased_result with
  | Error error -> assert_equal "A4G-E-SITE" (F.error_code error)
  | Ok _ ->
      assert_failure
        "an invalid aliased in-context overflow location bypassed validation"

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
             ~max_outputs:(Z.of_int 8) ~loop_site:(site "3b-paid-loop" 301)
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
        ~success:validity ())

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
             ~max_signatories:(Z.of_int 8)
             ~loop_site:(site (prefix ^ "-loop") (base + 1))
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
             ~reject:"claim signer" ~success:claim_valid ())
      in
      let cancel_done =
        get (F.unit_success ~scope:sc ~site:(site "3a-cancel-done" 205))
      in
      let cancel =
        get
          (F.signer_present_in_context ~context
             ~pkh:(Bytes.of_string "cust") ~site:(site "3a-cancel-signer" 206)
             ~reject:"cancel signer" ~success:cancel_done ())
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
      ("signer_loop", 0);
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

(* S1 ABI migration: the paid walk allocates through
   allocate_bounded_value_paid_names; these segments mirror its allocation
   order grouped by site.  Every fresh name is a use site, so the source-map
   use list is exactly this sequence; the remaining-counter segments exist
   only on the bounded (max_outputs) route, which is what the 3B pins
   exercise. *)
let paid_adapter_site_segments =
  [ ("threshold", [ "paid_outputs_list_k"; "paid_outputs_list" ]);
    ("sum", [ "paid_sum_identity" ]);
    ("threshold",
     [ "paid_threshold_k"; "paid_threshold_acc"; "paid_threshold_result";
       "paid_threshold_ok" ]);
    ("loop",
     [ "paid_loop"; "paid_loop_self"; "paid_loop_xs"; "paid_loop_acc";
       "paid_loop_null_k"; "paid_loop_is_nil" ]);
    ("loop", [ "paid_advance_k"; "paid_advance_acc" ]);
    ("loop", [ "paid_loop_remaining" ]);
    ("overflow", [ "paid_overflow_bound_k"; "paid_overflow_bound" ]);
    ("loop", [ "paid_loop_decrement_k"; "paid_loop_remaining2" ]);
    ("loop", [ "paid_loop_tail_k"; "paid_loop_tail" ]);
    ("projection",
     [ "paid_projection_head_k"; "paid_projection_head";
       "paid_projection_txout_pair_k"; "paid_projection_txout_pair";
       "paid_projection_txout_tag_k"; "paid_projection_txout_tag";
       "paid_projection_txout_tag_ok_k"; "paid_projection_txout_tag_ok";
       "paid_projection_txout_fields_k"; "paid_projection_txout_fields";
       "paid_projection_addr_data_k"; "paid_projection_addr_data";
       "paid_projection_after_addr_k"; "paid_projection_after_addr";
       "paid_projection_value_data_k"; "paid_projection_value_data" ]);
    (* S1 validation: the fail-closed tag checks add the txout/addr tag
       pairs and the cred_script (Constr 1) test after cred_tag_ok. *)
    ("projection",
     [ "paid_projection_addr_pair_k"; "paid_projection_addr_pair";
       "paid_projection_addr_tag_k"; "paid_projection_addr_tag";
       "paid_projection_addr_tag_ok_k"; "paid_projection_addr_tag_ok";
       "paid_projection_addr_fields_k"; "paid_projection_addr_fields";
       "paid_projection_cred_data_k"; "paid_projection_cred_data";
       "paid_projection_cred_pair_k"; "paid_projection_cred_pair";
       "paid_projection_cred_tag_k"; "paid_projection_cred_tag" ]);
    ("filter",
     [ "paid_cred_tag_ok_k"; "paid_cred_tag_ok";
       "paid_cred_script_k"; "paid_cred_script" ]);
    ("projection",
     [ "paid_projection_cred_fields_k"; "paid_projection_cred_fields";
       "paid_projection_pkh_data_k"; "paid_projection_pkh_data";
       "paid_projection_pkh_k"; "paid_projection_pkh" ]);
    ("filter", [ "paid_filter_equals_k"; "paid_filter_matches" ]);
    ("sum",
     [ "paid_value_outer_k"; "paid_value_outer"; "paid_value_sym_loop";
       "paid_value_sym_self"; "paid_value_sym_xs"; "paid_value_sym_acc";
       "paid_value_sym_null_k"; "paid_value_sym_nil"; "paid_value_sym_head_k";
       "paid_value_sym_head"; "paid_value_outer_tail_k";
       "paid_value_outer_tail"; "paid_value_sym_data_k"; "paid_value_sym_data";
       "paid_value_inner_map_k"; "paid_value_inner_map"; "paid_value_sym_k";
       "paid_value_sym"; "paid_value_sym_ok_k"; "paid_value_sym_ok";
       "paid_value_inner_k"; "paid_value_inner"; "paid_value_tn_loop";
       "paid_value_tn_self"; "paid_value_tn_xs"; "paid_value_tn_acc";
       "paid_value_tn_null_k"; "paid_value_tn_nil"; "paid_value_tn_head_k";
       "paid_value_tn_head"; "paid_value_inner_tail_k";
       "paid_value_inner_tail"; "paid_value_tn_data_k"; "paid_value_tn_data";
       "paid_value_qty_data_k"; "paid_value_qty_data"; "paid_value_tn_k";
       "paid_value_tn"; "paid_value_tn_ok_k"; "paid_value_tn_ok";
       "paid_value_qty_k"; "paid_value_qty"; "paid_value_inner_add_k";
       "paid_value_inner_acc2"; "paid_value_inner_resume_k";
       "paid_value_inner_total"; "paid_value_outer_add_k";
       "paid_value_outer_acc2"; "paid_value_total_k"; "paid_value_total";
       "paid_sum_add_k"; "paid_sum_acc2" ]) ]

let[@warning "-32"] paid_adapter_roles =
  List.concat_map (fun (_, roles) -> List.map (fun r -> (r, 0)) roles)
    paid_adapter_site_segments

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
  let site_name = function
    | "projection" -> projection_site
    | "sum" -> sum_site
    | "threshold" -> threshold_site
    | "loop" -> loop_site
    | "overflow" -> overflow_site
    | "filter" -> filter_site
    | _ -> assert false
  in
  List.flatten
    (List.map
       (fun (tag, roles) ->
         generated_at (site_name tag) (List.map (fun r -> (r, 0)) roles))
       paid_adapter_site_segments)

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
  let exact_two_fields = real_interval_fields ~lower:100 ~upper:200 in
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
    [ []; [ real_bound ~t:100 ~closed:true ];
      real_interval_fields ~lower:100 ~upper:200 @ [ data_i 300 ] ];
  (* Cancel does not select the validity core, so malformed validity is
     accepted; selecting Claim must decode and reject it. *)
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range:(data_i 77)
       ~outputs:[] ~signatories:[ data_b "cust" ] ~lower:100);
  (* First-match: cust is HEAD, so a ninth element and a trailing
     non-bytes payload are not decoded. *)
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range ~outputs:[]
       ~signatories:[ data_b "cust"; data_i 7 ] ~lower:100);
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range ~outputs:[]
       ~signatories:(data_b "cust" :: List.init 7 (fun _ -> data_b "x")
                     @ [ data_i 7 ]) ~lower:100);
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range ~outputs:[]
       ~signatories:(data_b "cust" :: List.init 7 (fun _ -> data_b "x")
                     @ [ data_b "ninth" ]) ~lower:100);
  assert_failure_eval arts
    (context_with_redeemer ~redeemer:(data_i 1) ~valid_range ~outputs:[]
       ~signatories:[ data_i 7; data_b "cust" ] ~lower:100);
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
    [ "txinfo_head_k"; "redeemer_head_k"; "valid_range_head_k";
      "signatories_head_k" ];
  let decoder_null = generated_name "decoded-context" "shape_txinfo_null_k" 0 in
  let prefix_ops, prefix_has_tselect =
    match prefix_prims_before_cont decoder_null (F.term fragment) with
    | Some value -> value
    | None -> assert_failure "decoder-to-callback CPS boundary is missing"
  in
  let count op = List.length (List.filter (( = ) op) prefix_ops) in
  (* Two for the shared outer decoder plus two for the S-02 purpose gate; see
     assert_shared_outer_decoder for why the gate re-unwraps. *)
  assert_equal 4 (count C.PUnConstrData);
  List.iter
    (fun op -> assert_equal 0 (count op))
    [ C.PUnIData; C.PUnListData; C.PUnBData; C.PListLength ];
  assert_bool "outer decoder prefix has no TSelect" (not prefix_has_tselect);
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
     F.with_decoded_context ~purpose:F.Guard_spending ~scope:(scope ()) ~context_var:"ctx"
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
      (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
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
      (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3a-owner-a" 221)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun context ->
           let owned =
             get
               (F.signer_present_in_context ~context ~pkh:(Bytes.of_string "x")
                  ~site:(site "3a-owned" 222) ~reject:"missing"
                  ~success:done_f ())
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
      (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3a-owner-none" 223)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun _ -> Ok done_f))
  in
  let _ = F.term none_closed in
  let same_owner_closed =
    get
      (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3a-owner-same" 224)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun context ->
           F.signer_present_in_context ~context ~pkh:(Bytes.of_string "same")
             ~site:(site "3a-owner-same-peer" 225) ~reject:"missing"
             ~success:done_f ()))
  in
  let _ = F.term same_owner_closed in
  (* A callback cannot return an owned fragment from a different context. *)
  expect_ownership
    (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
       ~decoder_use_site:(site "3a-owner-foreign-callback" 226)
       ~stable_projection_site:None ~reject:"bad"
       ~body:(fun _ -> Ok owned_a));
  (* Both dispatch entry points reject an owned peer that is not theirs. *)
  expect_ownership
    (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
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
  (* Four unwraps, not two. Two belong to the shared outer decoder
     (ScriptContext, then TxInfo). The other two belong to the S-02 purpose
     gate, which unwraps the ScriptContext again to reach ScriptInfo and then
     unwraps ScriptInfo to read its tag. That re-unwrap is the duplication
     behind the gate's fixed cost; decoding once and checking the purpose from
     the already-decoded fields would remove it, and is recorded as an
     optimisation candidate rather than done here.

     The invariant that still matters is unchanged: the prefix does no other
     kind of unwrapping and does not branch, so the decoder is shared rather
     than repeated per use. *)
  assert_equal 4 (count C.PUnConstrData);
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
  (* S1 rebased: measured 200,207/86,957/35,782; caps = +10%.
     Binder-identity hardening retains uniques in textual names. The compact
     artifact now measures 96,937 characters; its re-pinned cap is +10%.
     Strict Bool closure check on the shared lower walk: measured
     229,888/98,120/38,525. The pretty cap is that measured value. The
     growth comes from the strict Bool closure check. Compact and
     source-map caps still cover the measurement. *)
  assert_size_triple_le "3B paid decode-once" arts 229_888 106_700 45_000;
  let expected_generated = expected_decoded_3b_paid_generated () in
  assert_exact_names expected_generated locs.use_site_names;
  assert_exact_names expected_generated (List.map fst locs.use_locs);
  let expected_use_locs =
    expected_generated_use_locs
      (("3b-paid-signer", 308, decoded_signer_generated "3b-paid-signer")
      :: ("3b-paid-validity", 307,
          decoded_validity_generated_at "3b-paid-validity")
         :: List.map
              (fun (tag, roles) ->
                let site_name, line =
                  match tag with
                  | "projection" -> ("3b-paid-projection", 302)
                  | "sum" -> ("3b-paid-sum", 304)
                  | "threshold" -> ("3b-paid-threshold", 305)
                  | "loop" -> ("3b-paid-loop", 301)
                  | "overflow" -> ("3b-paid-overflow", 306)
                  | "filter" -> ("3b-paid-filter", 303)
                  | _ -> assert false
                in
                (site_name, line,
                 generated_at site_name (List.map (fun r -> (r, 0)) roles)))
              paid_adapter_site_segments
      @ [ ("decoded-context", 200, decoded_outer_generated ()) ])
  in
  assert_exact_use_locs expected_use_locs locs.use_locs;
  assert_shared_outer_decoder fragment "decoded-context";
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
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:valid_outputs
       ~signatories:(at_position_8 @ [ data_b "ben" ]) ~lower:100);
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:valid_outputs ~signatories:(data_b "ben" :: [ data_i 7 ])
       ~lower:100);
  (* Lane 97: every output counts, including byte-identical ones — the
     ledger's outputs form a list, not a set. *)
  let eight_outputs =
    List.init 8 (fun i -> output ~address:"ben" ~lovelace:(i + 1))
  in
  let eight =
    context_with_redeemer ~redeemer:(data_b "malformed")
      ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
      ~outputs:eight_outputs ~signatories:[ data_b "ben" ] ~lower:100
  in
  assert_success_eval arts eight;
  (* Equal amounts both count: eight identical outputs sum past the minimum. *)
  assert_success_eval arts
    (context_with_redeemer ~redeemer:(data_b "malformed")
       ~valid_range:(Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:100 ())
       ~outputs:(List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1))
       ~signatories:[ data_b "ben" ] ~lower:100);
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
      (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3b-owner-identical-decoder" 361)
         ~stable_projection_site:None
         ~reject:"bad" ~body:(fun context ->
           context_slot := Some context;
           let owned =
             get
               (F.bounded_value_paid_to_at_least_in_context ~context
                  ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
                  ~max_outputs:Z.zero ~loop_site:(site "3b-owner-identical-loop" 362)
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
      (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3b-owner-count-none-decoder" 385)
         ~stable_projection_site:None ~reject:"bad"
         ~body:(fun context ->
           F.bounded_authorized_signer_count_at_least_in_context ~context
             ~authorized:[ Bytes.of_string "alice" ] ~threshold:1
             ~max_signatories:(Z.of_int 8)
             ~loop_site:(site "3b-owner-count-none-loop" 386)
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
         ~max_signatories:(Z.of_int 8)
         ~loop_site:(site "3b-owner-count-owned-loop" 391)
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
          ~max_signatories:(Z.of_int 8)
          ~loop_site:(site "3b-owner-count-chain-loop" 407)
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
          ~max_outputs:Z.zero ~loop_site:(site "3b-owner-none-loop" 368)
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
          ~max_outputs:Z.zero ~loop_site:(site "3b-owner-same-loop" 374)
          ~projection_site:(site "3b-owner-same-projection" 375)
          ~filter_site:(site "3b-owner-same-filter" 376)
          ~sum_site:(site "3b-owner-same-sum" 377)
          ~threshold_site:(site "3b-owner-same-threshold" 378)
          ~overflow_site:(site "3b-owner-same-overflow" 379)
          ~reject:"reject" ~overflow_reject:"overflow" ~success:owned_a));
  expect_ownership
    (F.bounded_value_paid_to_at_least_in_context ~context:context_b
       ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
       ~max_outputs:Z.zero ~loop_site:(site "3b-owner-foreign-loop" 374)
       ~projection_site:(site "3b-owner-foreign-projection" 375)
       ~filter_site:(site "3b-owner-foreign-filter" 376)
       ~sum_site:(site "3b-owner-foreign-sum" 377)
       ~threshold_site:(site "3b-owner-foreign-threshold" 378)
       ~overflow_site:(site "3b-owner-foreign-overflow" 379)
       ~reject:"reject" ~overflow_reject:"overflow"
       ~success:owned_a);
  expect_ownership
    (F.bounded_authorized_signer_count_at_least_in_context ~context:context_b
       ~authorized:[ Bytes.of_string "alice" ] ~threshold:1
       ~max_signatories:(Z.of_int 8)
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
      (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
         ~decoder_use_site:(site "3b-validation-foreign-decoder" 391)
         ~stable_projection_site:None ~reject:"bad context"
         ~body:(fun context ->
           let foreign =
             get
               (F.bounded_value_paid_to_at_least_in_context ~context
                  ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
                  ~max_outputs:Z.zero
                  ~loop_site:(site "3b-validation-foreign-loop" 392)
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
    F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
      ~decoder_use_site:(site "3b-validation-decoder" 391)
      ~stable_projection_site:None ~reject:"bad context"
      ~body:(fun context ->
        F.bounded_value_paid_to_at_least_in_context ~context
          ~beneficiary_credential:(Bytes.of_string "ben") ~minimum
          ~max_outputs:(Z.of_int max_outputs)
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
  (match call_paid ~max_outputs:9 () with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("max_outputs 9 should be accepted: " ^ F.error_message e));
  expect "A4G-E-MESSAGE" (call_paid ~reject:"" ());
  expect "A4G-E-MESSAGE" (call_paid ~overflow_reject:"" ());
  expect "A4G-E-MINIMUM" (call_paid ~minimum:(-1) ~success:foreign ());
  expect "A4G-E-MAX-OUTPUTS" (call_paid ~max_outputs:(-1) ~success:foreign ());
  let call_count ?(reject = "reject") ?(overflow_reject = "overflow")
      ?(success = done_f) authorized threshold max_signatories =
    F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
      ~decoder_use_site:(site "3b-validation-count-decoder" 398)
      ~stable_projection_site:None ~reject:"bad context"
      ~body:(fun context ->
        F.bounded_authorized_signer_count_at_least_in_context ~context
          ~authorized ~threshold ~max_signatories:(Z.of_int max_signatories)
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
  (match
     call_count
       (List.init 9 (fun index -> Bytes.of_string ("k" ^ string_of_int index)))
       1 8
   with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("authorized axis of 9 keys should be accepted: " ^ F.error_message e));
  (* See above: zero is legal, over-cardinality is not. *)
  (match call_count [ Bytes.of_string "a" ] 0 8 with
  | Ok _ -> ()
  | Error e ->
      assert_failure ("count threshold 0 should be accepted: " ^ F.error_message e));
  expect "A4G-E-THRESHOLD" (call_count [ Bytes.of_string "a" ] 2 8);
  (match call_count [ Bytes.of_string "a" ] 1 9 with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("max_signatories 9 should be accepted: " ^ F.error_message e));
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

(** Binding: one artifact, two datums, two verdicts.

    This is the property the four family surfaces are missing. Every other leg
    in this module takes its operand as a constant, so a program that checks
    "beneficiary signed" has the beneficiary baked in and a second beneficiary
    needs a second script. Here the beneficiary and the deadline are read out
    of the datum, so the SAME compiled artifact decides differently for
    different datums — which is what makes one script serve every agreement.

    Compiling once and evaluating twice is the whole point: if the artifact
    were recompiled per case, a constant-folding frontend would pass this test
    while still baking the value in. *)
let datum_bound_vesting () =
  let sc = scope () in
  F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:0
    ~element:F.Datum_bytes ~site:(site "datum-beneficiary" 80)
    ~reject:"datum beneficiary unreadable"
    ~body:(fun beneficiary ->
      F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:1
        ~element:F.Datum_int ~site:(site "datum-deadline" 81)
        ~reject:"datum deadline unreadable"
        ~body:(fun deadline ->
          let done_f = get (F.unit_success ~scope:sc ~site:(site "finish" 82)) in
          let valid =
            get
              (F.validity_starts_at_or_after_bound ~scope:sc ~context_var:"ctx"
                 ~deadline_var:deadline ~site:(site "validity-bound" 83)
                 ~reject:"before the datum deadline" ~success:done_f)
          in
          F.signer_present_bound ~scope:sc ~context_var:"ctx"
            ~pkh_var:beneficiary ~site:(site "signer-bound" 84)
            ~reject:"datum beneficiary did not sign" ~success:valid))

let vesting_context ~beneficiary ~deadline ~signatories ~validity_lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = deadline; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = beneficiary })

(** Substring search over the emitted UPLC text. *)
let uplc_contains (arts : Backend_artifacts.t) needle =
  let hay = arts.Backend_artifacts.uplc_text in
  let nh = String.length hay and nn = String.length needle in
  let rec scan i =
    if i + nn > nh then false
    else if String.sub hay i nn = needle then true
    else scan (i + 1)
  in
  nn = 0 || scan 0

let test_datum_bound_vesting _ =
  let fragment = get (datum_bound_vesting ()) in
  let arts, _ = assert_artifacts fragment "datum_bound_vesting.uplc" in
  (* The direct statement of "nothing is baked in", adopted from the AdaBasic
     lane, which tested this better than this suite originally did: the
     beneficiary bytes must not appear in the artifact at all, and the
     comparison must be a live one. Outcome tests alone would still pass if a
     constant were embedded and merely never matched. *)
  assert_bool "the signer comparison must be live"
    (uplc_contains arts "equalsByteString");
  assert_bool "\"ben\" must not be baked into the artifact"
    (not (uplc_contains arts "62656e"));
  assert_bool "\"cust\" must not be baked into the artifact"
    (not (uplc_contains arts "63757374"));
  (* One artifact from here on; only the datum and the transaction change. *)
  assert_success_eval arts
    (vesting_context ~beneficiary:"ben" ~deadline:1000 ~signatories:[ "ben" ]
       ~validity_lower:2000);
  (* A different beneficiary in the datum, same signature: the artifact must
     now reject, which a baked-in "ben" could not do. *)
  assert_failure_eval arts
    (vesting_context ~beneficiary:"cust" ~deadline:1000 ~signatories:[ "ben" ]
       ~validity_lower:2000);
  (* ...and accept once the signature follows the datum. *)
  assert_success_eval arts
    (vesting_context ~beneficiary:"cust" ~deadline:1000 ~signatories:[ "cust" ]
       ~validity_lower:2000);
  (* The deadline is read the same way: raising it in the datum makes the same
     transaction too early. *)
  assert_failure_eval arts
    (vesting_context ~beneficiary:"ben" ~deadline:5000 ~signatories:[ "ben" ]
       ~validity_lower:2000);
  assert_success_eval arts
    (vesting_context ~beneficiary:"ben" ~deadline:5000 ~signatories:[ "ben" ]
       ~validity_lower:5000)

(** A datum-bound signer operand and an author-declared transaction bound must
    compose in one standalone fragment.  The bound is a cardinality contract,
    so an early matching signer cannot hide a ninth list element. *)
let datum_bound_signer_with_max max_signatories =
  let sc = scope () in
  F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:0
    ~element:F.Datum_bytes ~site:(site "bounded-datum-beneficiary" 85)
    ~reject:"datum beneficiary unreadable"
    ~body:(fun beneficiary ->
      let done_f =
        get
          (F.unit_success ~scope:sc
             ~site:(site "bounded-signer-finish" 86))
      in
      F.signer_present_bound_with_max ~max_signatories
        ~overflow_site:(site "bounded-signer-overflow" 87)
        ~overflow_reject:"too many transaction signers" ~scope:sc
        ~context_var:"ctx" ~pkh_var:beneficiary
        ~site:(site "bounded-datum-signer" 88)
        ~reject:"datum beneficiary did not sign" ~success:done_f)

let test_datum_bound_signer_with_max _ =
  let fragment = get (datum_bound_signer_with_max 8) in
  let arts, locs = assert_artifacts fragment "datum_bound_signer_max.uplc" in
  assert_bool "the datum signer remains a live operand"
    (uplc_contains arts "equalsByteString");
  assert_bool "the datum signer is not baked into the artifact"
    (not (uplc_contains arts "62656e"));
  assert_bool "overflow evidence is retained"
    (List.exists
       (fun (name, _) -> String.equal name "bounded-signer-overflow")
       locs.loc_map);
  let overflow_loc = loc 87 2 in
  List.iter
    (fun name -> assert_equal (Some overflow_loc) (List.assoc_opt name locs.loc_map))
    (generated_at "bounded-signer-overflow"
       [ ("signer_overflow_bound_k", 0); ("signer_overflow_bound", 0) ]);
  let second = get (datum_bound_signer_with_max 8) in
  let second_arts, second_locs =
    assert_artifacts second "datum_bound_signer_max.uplc"
  in
  assert_equal (Cps_pp.term_to_string (F.term fragment))
    (Cps_pp.term_to_string (F.term second));
  assert_equal locs.loc_map second_locs.loc_map;
  assert_equal locs.use_locs second_locs.use_locs;
  assert_equal locs.use_site_names second_locs.use_site_names;
  assert_artifacts_equal arts second_arts;
  let context signatories =
    vesting_context ~beneficiary:"ben" ~deadline:0 ~signatories
      ~validity_lower:0
  in
  assert_success_eval arts
    (context ("ben" :: List.init 7 (fun _ -> "other")));
  assert_success_eval arts
    (context (List.init 7 (fun _ -> "other") @ [ "ben" ]));
  assert_failure_eval arts
    (context ("ben" :: List.init 8 (fun _ -> "other")));
  assert_failure_eval arts
    (context (List.init 8 (fun _ -> "other") @ [ "ben" ]));
  assert_failure_eval arts (context (List.init 8 (fun _ -> "other")));
  let malformed_after_match =
    mutate_txinfo_fields
      (List.mapi (fun index field ->
           if index = P.TxInfo.signatories then
             data_list [ data_b "ben"; data_i 7 ]
           else field))
      (context [])
  in
  assert_success_eval arts malformed_after_match;
  (match datum_bound_signer_with_max (-1) with
   | Error error ->
       assert_equal "A4G-E-MAX-SIGNATORIES" (F.error_code error)
   | Ok _ -> assert_failure "a negative signer maximum was accepted");
  let sc = scope () in
  let invalid_overflow_site : F.site =
    { stable_name = "aliased-bounded-signer";
      loc = { (loc 89 2) with line_start = 0 } }
  in
  let aliased_site = site "aliased-bounded-signer" 89 in
  let aliased_result =
    F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:0
      ~element:F.Datum_bytes ~site:(site "aliased-datum" 90)
      ~reject:"datum beneficiary unreadable"
      ~body:(fun beneficiary ->
        let done_f =
          get
            (F.unit_success ~scope:sc
               ~site:(site "aliased-bounded-finish" 91))
        in
        F.signer_present_bound_with_max ~max_signatories:8
          ~overflow_site:invalid_overflow_site
          ~overflow_reject:"too many transaction signers" ~scope:sc
          ~context_var:"ctx" ~pkh_var:beneficiary ~site:aliased_site
          ~reject:"datum beneficiary did not sign" ~success:done_f)
  in
  match aliased_result with
  | Error error -> assert_equal "A4G-E-SITE" (F.error_code error)
  | Ok _ ->
      assert_failure
        "an invalid aliased overflow location bypassed site validation"

(** A literal leg and a bound leg in one program.

    The PasCard lane reported that nothing pinned this: the API plainly allows
    a constant-taking leg inside a [with_datum_field] body, but with no test
    saying so the lane could not tell intended composition from an accident of
    the types, and walled the mix out of its frontend rather than invent
    semantics. That was the right call, and this is the answer to it.

    The policy is one a real agreement wants — the beneficiary named by the
    datum releases the funds, but only with a fixed custodian co-signing, and
    only after the datum's deadline. Half of that is per-agreement and half is
    per-deployment, which is exactly why both kinds of operand have to sit in
    one program. *)
let datum_bound_with_literal_cosigner () =
  let sc = scope () in
  F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:0
    ~element:F.Datum_bytes ~site:(site "mix-beneficiary" 90)
    ~reject:"datum beneficiary unreadable"
    ~body:(fun beneficiary ->
      F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:1
        ~element:F.Datum_int ~site:(site "mix-deadline" 91)
        ~reject:"datum deadline unreadable"
        ~body:(fun deadline ->
          let done_f = get (F.unit_success ~scope:sc ~site:(site "mix-finish" 92)) in
          let valid =
            get
              (F.validity_starts_at_or_after_bound ~scope:sc ~context_var:"ctx"
                 ~deadline_var:deadline ~site:(site "mix-validity" 93)
                 ~reject:"before the datum deadline" ~success:done_f)
          in
          (* The literal leg, nested inside both bindings. *)
          let custodian =
            get
              (F.signer_present ~scope:sc ~context_var:"ctx"
                 ~pkh:(Bytes.of_string "cust") ~site:(site "mix-custodian" 94)
                 ~reject:"custodian did not co-sign" ~success:valid)
          in
          F.signer_present_bound ~scope:sc ~context_var:"ctx"
            ~pkh_var:beneficiary ~site:(site "mix-beneficiary-signer" 95)
            ~reject:"datum beneficiary did not sign" ~success:custodian))

let test_datum_bound_with_literal_cosigner _ =
  let fragment = get (datum_bound_with_literal_cosigner ()) in
  let arts, _ = assert_artifacts fragment "datum_bound_mixed.uplc" in
  (* The literal is baked in and must be there; the bound one must not. *)
  assert_bool "the literal custodian is part of the program"
    (uplc_contains arts "63757374");
  assert_bool "the datum beneficiary is still not baked in"
    (not (uplc_contains arts "62656e"));
  (* Both signatures, after the datum's deadline. *)
  assert_success_eval arts
    (vesting_context ~beneficiary:"ben" ~deadline:1000
       ~signatories:[ "ben"; "cust" ] ~validity_lower:2000);
  (* The datum's beneficiary alone is not enough: the custodian is required
     by the program regardless of what the datum says. *)
  assert_failure_eval arts
    (vesting_context ~beneficiary:"ben" ~deadline:1000 ~signatories:[ "ben" ]
       ~validity_lower:2000);
  (* ...and the custodian alone is not enough either. *)
  assert_failure_eval arts
    (vesting_context ~beneficiary:"ben" ~deadline:1000 ~signatories:[ "cust" ]
       ~validity_lower:2000);
  (* The bound half still tracks the datum: a different agreement needs a
     different beneficiary signature, with the same custodian. *)
  assert_success_eval arts
    (vesting_context ~beneficiary:"alice" ~deadline:1000
       ~signatories:[ "alice"; "cust" ] ~validity_lower:2000);
  assert_failure_eval arts
    (vesting_context ~beneficiary:"alice" ~deadline:1000
       ~signatories:[ "ben"; "cust" ] ~validity_lower:2000);
  (* The bound deadline still applies to the mixed program. *)
  assert_failure_eval arts
    (vesting_context ~beneficiary:"ben" ~deadline:5000
       ~signatories:[ "ben"; "cust" ] ~validity_lower:2000)

(** The route reads a spending datum, so it must carry the S-02 spending gate:
    a Minting context has no datum to read and must fail closed rather than
    walking whatever sits at that field index. *)
let test_datum_bound_is_purpose_gated _ =
  let fragment = get (datum_bound_vesting ()) in
  let arts, _ = assert_artifacts fragment "datum_bound_gate.uplc" in
  assert_failure_eval arts
    (Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben" ]
       ~validity_lower:2000
       (Cabol_kernel.Sc_fixture.Minting
          { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
            lovelace_need = 0 }))

(** Redeemer binding, and the asymmetry with the datum.

    The redeemer is ScriptContext field 1, present for every purpose, so
    binding it needs no S-02 gate — and that is worth pinning, because the
    datum route deliberately does carry one. A rule of "reading an argument
    implies a Spending gate" would be wrong here and would make every
    redeemer-reading minting policy unstateable.

    The policy: the redeemer names a beneficiary who must sign. Nothing about
    it is fixed at compile time, so the same artifact answers differently for
    different redeemers. *)
let redeemer_bound_signer ?(purpose = F.Guard_spending) () =
  let sc = scope () in
  F.with_redeemer_value ~purpose ~scope:sc ~context_var:"ctx"
    ~element:F.Datum_bytes
    ~site:(site "redeemer-value" 96) ~reject:"redeemer unreadable"
    ~body:(fun who ->
      let done_f = get (F.unit_success ~scope:sc ~site:(site "rd-finish" 97)) in
      F.signer_present_bound ~scope:sc ~context_var:"ctx" ~pkh_var:who
        ~site:(site "rd-signer" 98) ~reject:"the named key did not sign"
        ~success:done_f)

(** Substitute the ScriptContext redeemer (field 1) for a byte string. *)
let with_redeemer_bytes text = function
  | U.Constr (tag, fields) ->
      U.Constr
        ( tag,
          List.mapi
            (fun i f -> if i = 1 then U.B (Bytes.of_string text) else f)
            fields )
  | other -> other

let test_redeemer_bound_signer _ =
  let fragment = get (redeemer_bound_signer ()) in
  let arts, _ = assert_artifacts fragment "redeemer_bound.uplc" in
  assert_bool "no key is baked into the artifact"
    (not (uplc_contains arts "62656e"));
  let spending ~signatories =
    vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
      ~validity_lower:2000
  in
  assert_success_eval arts (with_redeemer_bytes "ben" (spending ~signatories:[ "ben" ]));
  assert_failure_eval arts (with_redeemer_bytes "ben" (spending ~signatories:[ "cust" ]));
  (* Same artifact, different redeemer: now cust is the one who must sign. *)
  assert_success_eval arts (with_redeemer_bytes "cust" (spending ~signatories:[ "cust" ]));
  assert_failure_eval arts (with_redeemer_bytes "cust" (spending ~signatories:[ "ben" ]))

(** The redeemer route takes its purpose from the caller.

    The same legs built with [Guard_minting] accept the Minting context that
    the Spending build rejects, and vice versa. That is the point of making
    the parameter mandatory: the redeemer is readable under every purpose, so
    which one this script is for is a fact about the program, not something
    the backend can work out.

    Inner legs may record guards of their own — [signer_present] records
    Spending — but the outermost explicit declaration is the one that survives
    composition, which the next test pins. *)
let test_redeemer_purpose_comes_from_the_caller _ =
  let minting =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben" ]
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  let spending =
    vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories:[ "ben" ]
      ~validity_lower:2000
  in
  (* Redeemer binding alone, accepting: the only decision is the purpose. *)
  let build purpose =
    let sc = scope () in
    get
      (F.with_redeemer_value ~purpose ~scope:sc ~context_var:"ctx"
         ~element:F.Datum_bytes ~site:(site "rp-value" 99)
         ~reject:"redeemer unreadable"
         ~body:(fun _ -> F.unit_success ~scope:sc ~site:(site "rp-finish" 100)))
  in
  let spend_arts, _ =
    assert_artifacts (build F.Guard_spending) "redeemer_purpose_spend.uplc"
  in
  assert_success_eval spend_arts (with_redeemer_bytes "ben" spending);
  assert_failure_eval spend_arts (with_redeemer_bytes "ben" minting);
  let mint_arts, _ =
    assert_artifacts (build F.Guard_minting) "redeemer_purpose_mint.uplc"
  in
  assert_success_eval mint_arts (with_redeemer_bytes "ben" minting);
  assert_failure_eval mint_arts (with_redeemer_bytes "ben" spending)

(** The outermost declared purpose is the program's purpose.

    [signer_present] records a Spending guard of its own, so the obvious worry
    is that any program containing a signature check is forced to Spending and
    a minting policy that requires a signature becomes unstateable. It is not:
    [finish] keeps the outermost explicit guard and lets inner ones be
    inherited over, so a redeemer binding declared [Guard_minting] carries the
    whole composition.

    That is the correct rule rather than a lucky one. TxInfo.signatories is
    purpose-neutral, so a signature check has no business dictating purpose;
    and a datum walk nested under a Minting declaration still fails closed on
    its own, because a Minting ScriptInfo has no datum to read. The outermost
    declaration is the one the author wrote, and it wins. *)
let test_outermost_purpose_wins _ =
  let fragment = get (redeemer_bound_signer ~purpose:F.Guard_minting ()) in
  let arts, _ = assert_artifacts fragment "outermost_purpose.uplc" in
  let minting ~signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  (* A minting policy that requires the signature its redeemer names. *)
  assert_success_eval arts
    (with_redeemer_bytes "ben" (minting ~signatories:[ "ben" ]));
  assert_failure_eval arts
    (with_redeemer_bytes "ben" (minting ~signatories:[ "cust" ]));
  (* Same artifact, and the Spending context it was not declared for. *)
  assert_failure_eval arts
    (with_redeemer_bytes "ben"
       (vesting_context ~beneficiary:"unused" ~deadline:0
          ~signatories:[ "ben" ] ~validity_lower:2000))

(** A target this backend cannot compile is refused by name.

    The target field existed before this and was never read: it had one
    variant, so V3 was enforced by being the only thing representable, and a
    frontend whose source said "plutus v2" had nowhere to put that fact. Now
    it can carry what the source declared and get one honest error, instead of
    four frontends each inventing a refusal — and instead of a V2 source
    silently compiling against V3 walks. *)
let test_non_v3_target_is_refused _ =
  let fragment = get (datum_bound_vesting ()) in
  let locs = get (F.to_source_map_locs ~output_file:"target.uplc" fragment) in
  let attempt target =
    let c = config () in
    Compile.compile_from_cps
      { c with Backend_config.target } (make_input fragment locs)
  in
  List.iter
    (fun target ->
      let out = attempt target in
      assert_bool "a non-V3 target must not produce artifacts"
        (out.Compile.artifacts = None);
      assert_bool "the refusal must name the version"
        (List.exists
           (fun (d : Diagnostic.t) -> d.code = "BE-E011")
           out.Compile.diagnostics))
    [ Backend_config.Cardano_uplc_v1; Backend_config.Cardano_uplc_v2 ];
  (* ...and V3 still compiles. *)
  let out = attempt Backend_config.Cardano_uplc_v3 in
  assert_bool "V3 must still compile" (out.Compile.artifacts <> None)

(** A purpose can be declared without reading anything else.

    Reported independently by the CardaLog and Karda lanes: the gate was
    reachable only as a side effect of a leg that wanted something else, so a
    minting policy whose every leg is a signature check could not state that
    it was a minting policy. Both frontends refused to compile one rather
    than emit a mis-gated program, which was the right call and left the
    policy unwritable. *)
let test_declare_purpose_alone _ =
  let build purpose =
    let sc = scope () in
    let done_f = get (F.unit_success ~scope:sc ~site:(site "dp-finish" 101)) in
    let signed =
      get
        (F.signer_present ~scope:sc ~context_var:"ctx"
           ~pkh:(Bytes.of_string "ben") ~site:(site "dp-signer" 102)
           ~reject:"missing signer" ~success:done_f)
    in
    get
      (F.declare_purpose ~purpose ~scope:sc ~context_var:"ctx"
         ~site:(site "dp-declare" 103) ~reject:"wrong purpose"
         ~success:signed)
  in
  let minting ~signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  let spending ~signatories =
    vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
      ~validity_lower:2000
  in
  (* A minting policy of pure signature checks, which is what could not be
     said before: signer_present records Spending, and the declaration
     overrides it. *)
  let mint_arts, _ = assert_artifacts (build F.Guard_minting) "declare_mint.uplc" in
  assert_success_eval mint_arts (minting ~signatories:[ "ben" ]);
  assert_failure_eval mint_arts (minting ~signatories:[ "cust" ]);
  assert_failure_eval mint_arts (spending ~signatories:[ "ben" ]);
  (* The same legs declared Spending gate the other way. *)
  let spend_arts, _ = assert_artifacts (build F.Guard_spending) "declare_spend.uplc" in
  assert_success_eval spend_arts (spending ~signatories:[ "ben" ]);
  assert_failure_eval spend_arts (minting ~signatories:[ "ben" ])

(** An explicit purpose guard must carry its source site into the emitted map
    even when it wraps only [unit_success].  This is the smallest route that
    exposed the gap: [declare_purpose] creates its gate binders during
    finalization, after the fragment evidence was previously frozen. *)
let test_declare_purpose_alone_source_map _ =
  let sc = scope () in
  let done_f =
    get (F.unit_success ~scope:sc ~site:(site "dp-map-finish" 101))
  in
  let declared =
    get
      (F.declare_purpose ~purpose:F.Guard_minting ~scope:sc
         ~context_var:"ctx" ~site:(site "dp-map-purpose" 103)
         ~reject:"wrong purpose" ~success:done_f)
  in
  let arts, _ = assert_artifacts declared "declare_map.uplc" in
  let map =
    match arts.Backend_artifacts.source_map_v3 with
    | Some map -> map
    | None -> assert_failure "declare_purpose map is absent"
  in
  match
    Source_map_v3_reader.validate_generated_text
      ~empty_policy:Source_map_v3_reader.Require_nonempty
      ~generated_text:arts.Backend_artifacts.uplc_text map
  with
  | Error error ->
      assert_failure
        ("declare_purpose map: "
        ^ Source_map_v3_reader.error_to_string error)
  | Ok decoded ->
      assert_bool "declare_purpose generated mapping retains its exact site"
        (List.exists
           (fun (mapping : Source_map_v3_reader.named_mapping) ->
             String.equal mapping.source source_file
             && mapping.original_line = 102
             && mapping.original_column = 2)
           decoded.named_mappings)

(** The two precedence rules agree.

    [finish] keeps the outermost explicit guard; [with_decoded_context] used
    to let a guard carried by its callback beat the [~purpose] it requires,
    so a mandatory declaration was silently ignored. Pinned from the outside:
    a Minting declaration wrapping a Spending-recording leg gates Minting,
    by either route. *)
let test_purpose_precedence_agrees _ =
  let minting =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben" ]
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  (* Route 1: declare_purpose over a Spending-recording leg. *)
  let sc1 = scope () in
  let done1 = get (F.unit_success ~scope:sc1 ~site:(site "pp-fin1" 104)) in
  let signed1 =
    get
      (F.signer_present ~scope:sc1 ~context_var:"ctx"
         ~pkh:(Bytes.of_string "ben") ~site:(site "pp-sig1" 105)
         ~reject:"missing signer" ~success:done1)
  in
  let via_declare =
    get
      (F.declare_purpose ~purpose:F.Guard_minting ~scope:sc1 ~context_var:"ctx"
         ~site:(site "pp-dec" 106) ~reject:"wrong purpose" ~success:signed1)
  in
  let a1, _ = assert_artifacts via_declare "prec_declare.uplc" in
  assert_success_eval a1 minting;
  (* Route 2: with_decoded_context declaring Minting over the same shape. *)
  let sc2 = scope () in
  let via_context =
    get
      (F.with_decoded_context ~purpose:F.Guard_minting ~scope:sc2
         ~context_var:"ctx" ~decoder_use_site:(site "pp-dec2" 107)
         ~stable_projection_site:None ~reject:"wrong purpose"
         ~body:(fun context ->
           let done2 = get (F.unit_success ~scope:sc2 ~site:(site "pp-fin2" 108)) in
           F.signer_present_in_context ~context ~pkh:(Bytes.of_string "ben")
             ~site:(site "pp-sig2" 109) ~reject:"missing signer"
             ~success:done2 ()))
  in
  let a2, _ = assert_artifacts via_context "prec_context.uplc" in
  assert_success_eval a2 minting

(** The spending TxOutRef, bound rather than compared.

    Before this it could only be checked against a constant, inside
    minting_authority_input_spent. The policy here is one that needs the value:
    the transaction id the script is spending must be the same one named in
    the redeemer, which no comparison against a compile-time constant can
    express, because neither side is known when the script is compiled. *)
let redeemer_names_the_spent_ref () =
  let sc = scope () in
  F.with_spending_ref_field ~scope:sc ~context_var:"ctx" ~index:0
    ~element:F.Datum_bytes ~site:(site "ref-txid" 110)
    ~reject:"spending ref unreadable"
    ~body:(fun txid ->
      let done_f = get (F.unit_success ~scope:sc ~site:(site "ref-fin" 111)) in
      (* Reuse the signer leg as an equality on bytes is not available, so
         assert the binding reaches a leg at all by requiring the same bytes
         to have signed. The point under test is the projection. *)
      F.signer_present_bound ~scope:sc ~context_var:"ctx" ~pkh_var:txid
        ~site:(site "ref-signer" 112) ~reject:"the spent txid did not sign"
        ~success:done_f)

let spending_context ~tx_id ~out_index ~signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~validity_lower:0
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id; out_index; redeemer_int = 0; deadline_posix_ms = 0;
         lovelace_have = 0; lovelace_need = 0; datum_beneficiary = "unused" })

let test_spending_ref_is_bound _ =
  let fragment = get (redeemer_names_the_spent_ref ()) in
  let arts, _ = assert_artifacts fragment "spending_ref.uplc" in
  assert_bool "no transaction id is baked into the artifact"
    (not (uplc_contains arts "746131"));
  (* One artifact; the value it compares against comes out of the context. *)
  assert_success_eval arts
    (spending_context ~tx_id:"ta1" ~out_index:0 ~signatories:[ "ta1" ]);
  assert_failure_eval arts
    (spending_context ~tx_id:"ta1" ~out_index:0 ~signatories:[ "tb2" ]);
  (* A different ref in the context changes which signature is required. *)
  assert_success_eval arts
    (spending_context ~tx_id:"tb2" ~out_index:0 ~signatories:[ "tb2" ])

(** The TxOutRef index is the second field and decodes as an integer. *)
let test_spending_ref_index_is_bound _ =
  let sc = scope () in
  let fragment =
    get
      (F.with_spending_ref_field ~scope:sc ~context_var:"ctx" ~index:1
         ~element:F.Datum_int ~site:(site "ref-index" 113)
         ~reject:"spending ref index unreadable"
         ~body:(fun ix ->
           let done_f = get (F.unit_success ~scope:sc ~site:(site "rix-fin" 114)) in
           F.validity_starts_at_or_after_bound ~scope:sc ~context_var:"ctx"
             ~deadline_var:ix ~site:(site "rix-valid" 115)
             ~reject:"validity below the output index" ~success:done_f))
  in
  let arts, _ = assert_artifacts fragment "spending_ref_index.uplc" in
  (* validity_lower must reach the output index carried by the context. *)
  let ctx ~out_index ~validity_lower =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
      ~validity_lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "tx"; out_index; redeemer_int = 0; deadline_posix_ms = 0;
           lovelace_have = 0; lovelace_need = 0; datum_beneficiary = "unused" })
  in
  assert_success_eval arts (ctx ~out_index:3 ~validity_lower:5);
  assert_failure_eval arts (ctx ~out_index:9 ~validity_lower:5);
  assert_success_eval arts (ctx ~out_index:9 ~validity_lower:9)

(** FC06 refunds begin strictly after the datum deadline.  This is not the
    inclusive vesting rule above: equality must reject.  Use the spending
    output index as a convenient live integer so this test also proves that
    the deadline is not compiled as a literal. *)
let test_validity_starts_after_bound_is_strict _ =
  let sc = scope () in
  let fragment =
    get
      (F.with_spending_ref_field ~scope:sc ~context_var:"ctx" ~index:1
         ~element:F.Datum_int ~site:(site "strict-ref-index" 119)
         ~reject:"spending ref unreadable"
         ~body:(fun deadline ->
           let done_f =
             get
               (F.unit_success ~scope:sc
                  ~site:(site "strict-valid-finish" 120))
           in
           F.validity_starts_after_bound ~scope:sc ~context_var:"ctx"
             ~deadline_var:deadline ~site:(site "strict-valid" 121)
             ~reject:"validity did not start after the deadline"
             ~success:done_f))
  in
  let arts, _ = assert_artifacts fragment "validity_starts_after_bound.uplc" in
  let ctx ~deadline ~validity_lower =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
      ~validity_lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "tx"; out_index = deadline; redeemer_int = 0;
           deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "unused" })
  in
  assert_success_eval arts (ctx ~deadline:3 ~validity_lower:4);
  assert_failure_eval arts (ctx ~deadline:3 ~validity_lower:3);
  assert_failure_eval arts (ctx ~deadline:3 ~validity_lower:2);
  (* The same artifact follows a different live deadline. *)
  assert_success_eval arts (ctx ~deadline:9 ~validity_lower:10);
  assert_failure_eval arts (ctx ~deadline:9 ~validity_lower:9)

(** This script's own CurrencySymbol, bound rather than compared.

    [minting_policy_is] checks it against a constant the caller supplies; this
    binds it, and the gate that comes with it is Minting rather than
    Spending. *)
let test_minting_policy_is_bound _ =
  let sc = scope () in
  let fragment =
    get
      (F.with_minting_policy ~scope:sc ~context_var:"ctx"
         ~site:(site "policy" 116) ~reject:"policy unreadable"
         ~body:(fun policy ->
           let done_f = get (F.unit_success ~scope:sc ~site:(site "pol-fin" 117)) in
           F.signer_present_bound ~scope:sc ~context_var:"ctx"
             ~pkh_var:policy ~site:(site "pol-signer" 118)
             ~reject:"the policy id did not sign" ~success:done_f))
  in
  let arts, _ = assert_artifacts fragment "minting_policy.uplc" in
  assert_bool "no policy id is baked into the artifact"
    (not (uplc_contains arts "706f6c"));
  let minting ~currency_symbol ~signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  assert_success_eval arts (minting ~currency_symbol:"pol" ~signatories:[ "pol" ]);
  assert_failure_eval arts (minting ~currency_symbol:"pol" ~signatories:[ "ben" ]);
  assert_success_eval arts (minting ~currency_symbol:"abc" ~signatories:[ "abc" ]);
  (* Minting gate: a Spending context has no CurrencySymbol to read. *)
  assert_failure_eval arts
    (spending_context ~tx_id:"tx" ~out_index:0 ~signatories:[ "pol" ])

(** The policy the projections existed for but could not express.

    "The redeemer must name the output this script is spending" is a
    bound-to-bound comparison: neither the redeemer nor the TxOutRef is known
    when the script is compiled, so no check against a constant can state it.
    Before the equality leg, the only consumer of a bound value was signer
    membership, so this had to be written as "did the transaction id sign the
    transaction?" — which type-checks and means nothing. *)
let redeemer_must_name_the_spent_output () =
  let sc = scope () in
  F.with_spending_ref_field ~scope:sc ~context_var:"ctx" ~index:0
    ~element:F.Datum_bytes ~site:(site "eq-ref" 120)
    ~reject:"spending ref unreadable"
    ~body:(fun txid ->
      F.with_redeemer_value ~purpose:F.Guard_spending ~scope:sc
        ~context_var:"ctx" ~element:F.Datum_bytes ~site:(site "eq-red" 121)
        ~reject:"redeemer unreadable"
        ~body:(fun claimed ->
          let done_f = get (F.unit_success ~scope:sc ~site:(site "eq-fin" 122)) in
          F.bound_bytes_equal ~scope:sc ~context_var:"ctx" ~left_var:claimed
            ~right:(`Bound txid) ~site:(site "eq-cmp" 123)
            ~reject:"the redeemer does not name the output being spent"
            ~success:done_f))

let test_bound_to_bound_equality _ =
  let fragment = get (redeemer_must_name_the_spent_output ()) in
  let arts, _ = assert_artifacts fragment "bound_equality.uplc" in
  (* Neither side is in the program. *)
  assert_bool "no transaction id is baked in"
    (not (uplc_contains arts "746131"));
  let ctx ~tx_id ~redeemer =
    with_redeemer_bytes redeemer
      (spending_context ~tx_id ~out_index:0 ~signatories:[])
  in
  assert_success_eval arts (ctx ~tx_id:"ta1" ~redeemer:"ta1");
  assert_failure_eval arts (ctx ~tx_id:"ta1" ~redeemer:"tb2");
  (* Same artifact, a different output: the redeemer must follow it. *)
  assert_success_eval arts (ctx ~tx_id:"tb2" ~redeemer:"tb2");
  assert_failure_eval arts (ctx ~tx_id:"tb2" ~redeemer:"ta1")

(** Equality against a literal closes the other half: "the redeemer must be
    exactly N", which was previously only expressible by abusing the
    branch-shaped [dispatch_redeemer_int]. *)
let signer_only_fragment () =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "signer-only-done" 10)) in
  get
    (F.signer_present ~scope:sc ~context_var:"ctx"
       ~pkh:(Bytes.of_string "ben") ~site:(site "signer-only" 11)
       ~reject:"missing signer" ~success:done_f)

let test_signer_present_unbounded_first_match _ =
  let fragment = signer_only_fragment () in
  let arts, locs = assert_artifacts fragment "signer-unbounded.uplc" in
  let expected_prefix =
    generated_at "signer-only"
      [ ("signer_null_k", 0); ("signer_is_nil", 0);
        ("signer_head_k", 0); ("signer_head", 0); ("signer_unb_k", 0);
        ("signer_bytes", 0); ("signer_equals_k", 0); ("signer_equal", 0);
        ("signer_tail_k", 0); ("signer_tail", 0); ("signer_self", 0);
        ("signer_xs", 0); ("signer_loop", 0); ("signer_data_k", 0);
        ("signer_data", 0); ("signer_list_k", 0); ("signer_list", 0) ]
  in
  let rec take count = function
    | _ when count <= 0 -> []
    | [] -> []
    | head :: rest -> head :: take (count - 1) rest
  in
  assert_exact_names expected_prefix
    (take (List.length expected_prefix) locs.use_site_names);
  List.iter
    (fun name ->
      assert_bool
        ("signer remaining-counter name " ^ name ^ " must not be generated")
        (not
           (List.exists
              (fun generated -> contains ~needle:(encoded_name name) generated)
              locs.use_site_names)))
    [ "signer_remaining"; "signer_found"; "signer_bound_k";
      "signer_over_bound"; "signer_next_found"; "signer_decrement_k";
      "signer_remaining2" ];
  assert_failure_eval arts (context ~outputs:[] ~signatories:[] ~lower:0);
  assert_success_eval arts (context ~outputs:[] ~signatories:[ "ben" ] ~lower:0);
  let eighth_then_ben =
    List.init 8 (fun _ -> data_b "other") @ [ data_b "ben" ]
  in
  assert_success_eval arts
    (context_data ~outputs:[] ~signatories:eighth_then_ben ~lower:0);
  assert_failure_eval arts
    (context_data ~outputs:[]
       ~signatories:(List.init 9 (fun _ -> data_b "other")) ~lower:0)

let test_paid_unbounded_and_author_max _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "paid-unbounded-done" 10)) in
  let unpaid_prefix =
    List.init 8 (fun _ -> output ~address:"other" ~lovelace:1)
  in
  let ninth_pays =
    unpaid_prefix @ [ output ~address:"ben" ~lovelace:5 ]
  in
  let unbounded =
    get
      (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
         ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:5
         ?max_outputs:None
         ~loop_site:(site "paid-unbounded-loop" 20)
         ~projection_site:(site "paid-unbounded-projection" 21)
         ~filter_site:(site "paid-unbounded-filter" 22)
         ~sum_site:(site "paid-unbounded-sum" 23)
         ~threshold_site:(site "paid-unbounded-threshold" 24)
         ~overflow_site:(site "paid-unbounded-overflow" 25)
         ~reject:"paid below minimum" ~overflow_reject:"too many outputs"
         ~success:done_f)
  in
  let unbounded_arts, _ =
    assert_artifacts unbounded "paid-unbounded.uplc"
  in
  assert_success_eval unbounded_arts
    (context ~outputs:ninth_pays ~signatories:[] ~lower:0);
  let max9 =
    get
      (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
         ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:5
         ~max_outputs:9 ~loop_site:(site "paid-max9-loop" 30)
         ~projection_site:(site "paid-max9-projection" 31)
         ~filter_site:(site "paid-max9-filter" 32)
         ~sum_site:(site "paid-max9-sum" 33)
         ~threshold_site:(site "paid-max9-threshold" 34)
         ~overflow_site:(site "paid-max9-overflow" 35)
         ~reject:"paid below minimum" ~overflow_reject:"too many outputs"
         ~success:done_f)
  in
  let max9_arts, _ = assert_artifacts max9 "paid-max9.uplc" in
  assert_success_eval max9_arts
    (context ~outputs:ninth_pays ~signatories:[] ~lower:0);
  let max2 =
    get
      (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
         ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:5
         ~max_outputs:2 ~loop_site:(site "paid-max2-loop" 40)
         ~projection_site:(site "paid-max2-projection" 41)
         ~filter_site:(site "paid-max2-filter" 42)
         ~sum_site:(site "paid-max2-sum" 43)
         ~threshold_site:(site "paid-max2-threshold" 44)
         ~overflow_site:(site "paid-max2-overflow" 45)
         ~reject:"paid below minimum" ~overflow_reject:"too many outputs"
         ~success:done_f)
  in
  let max2_arts, _ = assert_artifacts max2 "paid-max2.uplc" in
  assert_failure_eval max2_arts
    (context
       ~outputs:[ output ~address:"ben" ~lovelace:5;
                  output ~address:"other" ~lovelace:1;
                  output ~address:"other" ~lovelace:1 ]
       ~signatories:[] ~lower:0);
  assert_success_eval max2_arts
    (context
       ~outputs:[ output ~address:"ben" ~lovelace:5;
                  output ~address:"other" ~lovelace:1 ]
       ~signatories:[] ~lower:0)

let test_minting_optional_bound _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "mint-bound-done" 40)) in
  let call ?max_policies () =
    F.minting_exactly_one_token ~scope:sc ~context_var:"ctx" ?max_policies
      ?ti_fields_var:None
      ~site:(site "mint-bound" 41) ~reject:"not a one-token mint"
      ?fail_term:None ~success:done_f
  in
  let expect code result =
    match result with
    | Error e -> assert_equal code (F.error_code e)
    | Ok _ -> assert_failure (code ^ " input unexpectedly accepted")
  in
  expect "A4G-E-MINT-BOUND" (call ~max_policies:0 ());
  expect "A4G-E-MINT-BOUND" (call ~max_policies:(-1) ());
  (match call ~max_policies:9 () with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("max_policies 9 should be accepted: " ^ F.error_message e));
  (match call () with
   | Ok _ -> ()
   | Error e ->
       assert_failure
         ("omitted max_policies should be accepted: " ^ F.error_message e));
  let unbounded = get (call ()) in
  let arts, _ = assert_artifacts unbounded "mint1-unbounded.uplc" in
  let ctx entries = minting_context ~policy:"pol" ~entries in
  let prefix =
    List.init 8 (fun index -> ("p" ^ string_of_int index, [ ("t", 1) ]))
  in
  assert_success_eval arts (ctx (prefix @ [ ("pol", [ ("nft", 1) ]) ]))

let test_bound_int_equals_literal _ =
  let sc = scope () in
  let fragment =
    get
      (F.with_spending_ref_field ~scope:sc ~context_var:"ctx" ~index:1
         ~element:F.Datum_int ~site:(site "eqi-ref" 124)
         ~reject:"ref index unreadable"
         ~body:(fun ix ->
           let done_f = get (F.unit_success ~scope:sc ~site:(site "eqi-fin" 125)) in
           F.bound_int_equal ~scope:sc ~context_var:"ctx" ~left_var:ix
             ~right:(`Literal 3) ~site:(site "eqi-cmp" 126)
             ~reject:"this script only spends output 3" ~success:done_f))
  in
  let arts, _ = assert_artifacts fragment "bound_int_equality.uplc" in
  assert_success_eval arts
    (spending_context ~tx_id:"tx" ~out_index:3 ~signatories:[]);
  assert_failure_eval arts
    (spending_context ~tx_id:"tx" ~out_index:4 ~signatories:[])

let test_bound_int_inclusive_range_z _ =
  let sc = scope () in
  let build ~lower ~upper =
    F.with_spending_ref_field ~scope:sc ~context_var:"ctx" ~index:1
      ~element:F.Datum_int ~site:(site "range-ref" 127)
      ~reject:"ref index unreadable"
      ~body:(fun index_var ->
        let done_f =
          get (F.unit_success ~scope:sc ~site:(site "range-fin" 128))
        in
        F.bound_int_inclusive_range ~scope:sc ~context_var:"ctx"
          ~value_var:index_var ~lower ~upper
          ~lower_site:(site "range-lower" 129)
          ~upper_site:(site "range-upper" 130)
          ~reject:"output index is outside the declared range" ~success:done_f)
  in
  let bounded = get (build ~lower:Z.one ~upper:(Z.of_int 3)) in
  let arts, locs = assert_artifacts bounded "bound_int_range.uplc" in
  assert_success_eval arts
    (spending_context ~tx_id:"tx" ~out_index:1 ~signatories:[]);
  assert_success_eval arts
    (spending_context ~tx_id:"tx" ~out_index:3 ~signatories:[]);
  assert_failure_eval arts
    (spending_context ~tx_id:"tx" ~out_index:0 ~signatories:[]);
  assert_failure_eval arts
    (spending_context ~tx_id:"tx" ~out_index:4 ~signatories:[]);
  let assert_generated_at site_name role line =
    let name = generated_name site_name role 0 in
    match List.assoc_opt name locs.Backend_input.loc_map with
    | Some actual -> assert_equal (loc line 2) actual
    | None -> assert_failure ("missing generated source-map name " ^ name)
  in
  List.iter
    (fun role -> assert_generated_at "range-lower" role 129)
    [ "bound_int_range_lower_k"; "bound_int_range_lower" ];
  List.iter
    (fun role -> assert_generated_at "range-upper" role 130)
    [ "bound_int_range_upper_k"; "bound_int_range_upper" ];
  let singleton = get (build ~lower:(Z.of_int 3) ~upper:(Z.of_int 3)) in
  let singleton_arts, _ =
    assert_artifacts singleton "bound_int_singleton_range.uplc"
  in
  assert_success_eval singleton_arts
    (spending_context ~tx_id:"tx" ~out_index:3 ~signatories:[]);
  assert_failure_eval singleton_arts
    (spending_context ~tx_id:"tx" ~out_index:2 ~signatories:[]);
  assert_failure_eval singleton_arts
    (spending_context ~tx_id:"tx" ~out_index:4 ~signatories:[]);
  let huge = Z.of_string "10000000000000000000000000000000000000000" in
  let wide = get (build ~lower:(Z.neg huge) ~upper:huge) in
  let wide_arts, _ = assert_artifacts wide "bound_int_wide_range.uplc" in
  assert_success_eval wide_arts
    (spending_context ~tx_id:"tx" ~out_index:3 ~signatories:[]);
  assert_bool "arbitrary-precision upper bound is emitted exactly"
    (contains ~needle:(Z.to_string huge) wide_arts.uplc_text);
  assert_bool "arbitrary-precision lower bound is emitted exactly"
    (contains ~needle:(Z.to_string (Z.neg huge)) wide_arts.uplc_text);
  (match build ~lower:(Z.of_int 4) ~upper:(Z.of_int 3) with
   | Error error -> assert_equal "A4G-E-INT-RANGE" (F.error_code error)
   | Ok _ -> assert_failure "reversed inclusive range unexpectedly accepted")


(* ------------------------------------------------------------------ *)
(* S1 ABI migration: the walks decode the REAL Plutus V3 ledger shapes.
   These tests pin the accept/reject boundary of that decode directly:
   fail-closed on every malformed shape, closure-honoring interval
   semantics, Ada-only Value sums, and Set-semantics dedup agreeing with
   the host reference model.                                        *)
(* ------------------------------------------------------------------ *)

(** Helpers to build ledger-shaped TxOuts straight from the kernel
    builders (Map Value by default; script-credential twin available). *)
let s1_output ?(encoding = Cabol_kernel.Sc_fixture.Map_ada) ~pkh ~lovelace () =
  match encoding with
  | Cabol_kernel.Sc_fixture.Map_ada ->
    Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ()
  | Cabol_kernel.Sc_fixture.Teaching_constr ->
    Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace
      ~value_encoding:Cabol_kernel.Sc_fixture.Teaching_constr ()

(** A multi-asset Map Value: the Ada entry plus a native-asset policy —
    the paid walk must count exactly the lovelace entry. *)
let s1_multi_asset_output ~(pkh : string) ~(lovelace : int) ~(asset : int) () =
  let open Cabol_uplc.Uplc_ast in
  let ada_inner = Map [ (B (Bytes.of_string ""), I (Z.of_int lovelace)) ] in
  let asset_inner = Map [ (B (Bytes.of_string "tok"), I (Z.of_int asset)) ] in
  let value =
    Map
      [ (B (Bytes.of_string ""), ada_inner);
        (B (Bytes.of_string "policy"), asset_inner) ]
  in
  Constr (Z.zero,
    [ Cabol_kernel.Sc_fixture.data_ledger_address ~pkh:pkh; value;
      Constr (Z.one, []); Constr (Z.one, []) ])

(** Real Interval with explicit closure flags. Plutus Bool: False =
    Constr 0, True = Constr 1 — a closed bound carries tag 1. *)
let s1_interval ?(lower_closed = true) ?(upper_closed = false) ~lower ~upper () =
  let open Cabol_uplc.Uplc_ast in
  let finite t = Constr (Z.one, [ I (Z.of_int t) ]) in
  let closure closed = Constr ((if closed then Z.one else Z.zero), []) in
  Constr (Z.zero,
    [ Constr (Z.zero, [ finite lower; closure lower_closed ]);
      Constr (Z.zero, [ finite upper; closure upper_closed ]) ])

let s1_context ~outputs ~lower =
  context_with_redeemer ~redeemer:(data_i 0)
    ~valid_range:(s1_interval ~lower ~upper:(lower + 1_000_000) ())
    ~outputs ~signatories:[] ~lower:0

(** S1 negatives: every malformed ledger shape fails closed. *)
let test_s1_real_shapes_fail_closed _ =
  let arts, _ = assert_artifacts (paid_fragment ~minimum:5 ()) "s1-negative.uplc" in
  (* Map-less (teaching Constr 0 [I]) Value must be rejected. *)
  assert_failure_eval arts
    (s1_context ~outputs:
        [ s1_output ~pkh:"ben" ~lovelace:9
            ~encoding:Cabol_kernel.Sc_fixture.Teaching_constr () ]
       ~lower:100);
  (* Wrong Credential constructor tag (2): fails closed. *)
  assert_failure_eval arts
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ data_constr 0 [ data_constr 2 [ data_b "ben" ]; data_constr 1 [] ];
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* Garbage Address (raw bytestring, not a Constr): fails closed. *)
  assert_failure_eval arts
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ data_b "ben";
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* Garbage Address payload (Constr with no credential field). *)
  assert_failure_eval arts
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ data_constr 0 []; Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* Non-Map Value (integer in the value position). *)
  assert_failure_eval arts
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ Cabol_kernel.Sc_fixture.data_ledger_address ~pkh:"ben"; data_i 9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* S1 validation: wrong-TAG Constrs are permissively decoded by
     PUnConstrData alone, so before the tag equality checks these
     ACCEPTED (a tag-2 credential output with minimum 0 accepted; probes
     measured TxOut tag 5 and Address tag 9 accepted too). All three
     must now fail closed, matching the header claim. *)
  let min0, _ =
    assert_artifacts (paid_fragment ~minimum:0 ()) "s1-negative-tags.uplc"
  in
  (* TxOut = Constr 5 [...]: wrong tag, not a TxOut. *)
  assert_failure_eval min0
    (s1_context ~outputs:
        [ data_constr 5
            [ Cabol_kernel.Sc_fixture.data_ledger_address ~pkh:"ben";
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* Address = Constr 9 [...]: wrong tag, not an Address. *)
  assert_failure_eval min0
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ data_constr 9
                [ data_constr 0 [ data_b "ben" ]; data_constr 1 [] ];
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* Credential tag 2 with minimum 0: an unknown credential variant must
     ERROR, not silently skip and accept on the empty sum. *)
  assert_failure_eval min0
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ data_constr 0 [ data_constr 2 [ data_b "ben" ]; data_constr 1 [] ];
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* And the W6-003 walk fails closed on the same wrong-tag shapes
     (parity with the fragment walk). *)
  let expect_w6_reject ctx =
    let _, outcome =
      Residual_sc_pred.eval_value_paid_to_ge ~addr:"ben" ~need:0 ctx
    in
    assert_bool "W6-003 rejects a wrong-tag output"
      (Eval_reference.is_failure outcome)
  in
  expect_w6_reject
    (s1_context ~outputs:
        [ data_constr 5
            [ Cabol_kernel.Sc_fixture.data_ledger_address ~pkh:"ben";
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  expect_w6_reject
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ data_constr 9
                [ data_constr 0 [ data_b "ben" ]; data_constr 1 [] ];
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  expect_w6_reject
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ data_constr 0 [ data_constr 2 [ data_b "ben" ]; data_constr 1 [] ];
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100)

(** S1 positives: real-shaped contexts accept; script credentials skip;
    multi-asset Values contribute only their lovelace. *)
let test_s1_real_shapes_accept _ =
  let arts, _ = assert_artifacts (paid_fragment ~minimum:5 ()) "s1-positive.uplc" in
  (* Plain ledger TxOut (Map Value, PubKey credential). *)
  assert_success_eval arts
    (s1_context ~outputs:[ s1_output ~pkh:"ben" ~lovelace:5 () ] ~lower:100);
  (* Script-credential output never matches a PubKey beneficiary. *)
  assert_failure_eval arts
    (s1_context ~outputs:
        [ data_constr P.TxOut.constr_tag
            [ Cabol_kernel.Sc_fixture.data_ledger_script_address
                ~script_hash:"ben";
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:9;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* A script-credential output among real ones does not break the walk. *)
  assert_success_eval arts
    (s1_context ~outputs:
        [ s1_output ~pkh:"ben" ~lovelace:5 ();
          data_constr P.TxOut.constr_tag
            [ Cabol_kernel.Sc_fixture.data_ledger_script_address
                ~script_hash:"other";
              Cabol_kernel.Sc_fixture.data_map_value_ada ~lovelace:50;
              data_constr 1 []; data_constr 1 [] ] ]
       ~lower:100);
  (* Multi-asset Value: native assets do not count toward the paid sum. *)
  assert_success_eval arts
    (s1_context ~outputs:[ s1_multi_asset_output ~pkh:"ben" ~lovelace:5 ~asset:1000 () ]
       ~lower:100);
  assert_failure_eval arts
    (s1_context ~outputs:[ s1_multi_asset_output ~pkh:"ben" ~lovelace:4 ~asset:1000 () ]
       ~lower:100)

(** S1: the validity walk honors the Interval closure booleans with the
    kernel interval.ml effective-endpoint semantics (open lower t counts
    as t+1). *)
let test_s1_interval_closure_semantics _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "s1-closure-done" 90)) in
  let validity =
    get
      (F.validity_starts_at_or_after ~scope:sc ~context_var:"ctx"
         ~deadline:100 ~site:(site "s1-closure-validity" 91)
         ~reject:"s1 too early" ~success:done_f)
  in
  let arts, _ = assert_artifacts validity "s1-closure.uplc" in
  let with_range interval =
    context_with_redeemer ~redeemer:(data_i 0) ~valid_range:interval
      ~outputs:[] ~signatories:[] ~lower:0
  in
  (* closed lower 100: effective 100 >= deadline 100 -> accept *)
  assert_success_eval arts
    (with_range (s1_interval ~lower:100 ~upper:200 ~lower_closed:true ()));
  (* open lower 100: effective 101 -> still accepts deadline 100 *)
  assert_success_eval arts
    (with_range (s1_interval ~lower:100 ~upper:200 ~lower_closed:false ()));
  (* open lower 99: effective 100 -> accepts deadline 100 (t+1 honored) *)
  assert_success_eval arts
    (with_range (s1_interval ~lower:99 ~upper:200 ~lower_closed:false ()));
  (* closed lower 99: effective 99 < 100 -> reject *)
  assert_failure_eval arts
    (with_range (s1_interval ~lower:99 ~upper:200 ~lower_closed:true ()));
  (* NegInf / PosInf lower bounds are not decidable finite bounds: fail
     closed like the CABOL path. *)
  assert_failure_eval arts
    (with_range
       (data_constr P.Interval.constr_tag
          [ data_constr P.Interval.Bound.constr_tag
              [ data_constr P.Interval.Extended.neg_inf_tag [];
                data_constr 0 [] ];
            data_constr P.Interval.Bound.constr_tag
              [ data_constr P.Interval.Extended.finite_tag [ data_i 200 ];
                data_constr 1 [] ] ]));
  assert_failure_eval arts
    (with_range
       (data_constr P.Interval.constr_tag
          [ data_constr P.Interval.Bound.constr_tag
              [ data_constr P.Interval.Extended.pos_inf_tag [];
                data_constr 0 [] ];
            data_constr P.Interval.Bound.constr_tag
              [ data_constr P.Interval.Extended.finite_tag [ data_i 200 ];
                data_constr 1 [] ] ]))

(** Lane 97 e2e: every output counts — including byte-identical
    beneficiary UTxOs — and the residual agrees with the host reference
    model (Kernel.Sc_predicates.value_paid_to) on the same context. *)
let test_l97_paid_sums_every_output _ =
  let arts, _ = assert_artifacts (paid_fragment ~minimum:5 ()) "l97-paid.uplc" in
  let identical =
    s1_context
      ~outputs:
        [ s1_output ~pkh:"ben" ~lovelace:3 ();
          s1_output ~pkh:"ben" ~lovelace:3 () ]
      ~lower:100
  in
  (* Two byte-identical UTxOs of 3 total 6 against a threshold of 5:
     the per-row sum is 6 and the residual accepts. *)
  assert_success_eval arts identical;
  (* The host reference model sums every row too, so it must agree: 6. *)
  (match Cabol_kernel.Sc_predicates.value_paid_to ~sc:identical ~address:"ben" with
   | Ok 6 -> ()
   | Ok n ->
       assert_failure
         (Printf.sprintf "reference model sum disagrees: expected 6, got %d" n)
   | Error e -> assert_failure ("reference model: " ^ e));
  (* Distinct rows (3 to ben + 3 to other) sum only ben's 3 -> reject;
     distinct rows to ben (3 + 2) sum 5 -> accept. *)
  assert_failure_eval arts
    (s1_context
       ~outputs:[ s1_output ~pkh:"ben" ~lovelace:3 (); s1_output ~pkh:"other" ~lovelace:3 () ]
       ~lower:100);
  assert_success_eval arts
    (s1_context
       ~outputs:[ s1_output ~pkh:"ben" ~lovelace:3 (); s1_output ~pkh:"ben" ~lovelace:2 () ]
       ~lower:100);
  (* And the reference model agrees on the accepting context too. *)
  let accepting =
    s1_context
      ~outputs:[ s1_output ~pkh:"ben" ~lovelace:3 (); s1_output ~pkh:"ben" ~lovelace:2 () ]
      ~lower:100
  in
  (match Cabol_kernel.Sc_predicates.value_paid_to ~sc:accepting ~address:"ben" with
   | Ok 5 -> ()
   | Ok n ->
       assert_failure
         (Printf.sprintf "reference model sum disagrees: expected 5, got %d" n)
   | Error e -> assert_failure ("reference model: " ^ e))

(** Lane 97 cross-walk parity: ONE outputs context through BOTH paid walks
    — this module's fragment ([bounded_value_paid_to_at_least]) and
    [Residual_sc_pred.residual_value_paid_to_ge] (W6-003). Every output
    counts on both: byte-identical duplicates sum on both; distinct rows
    count separately on both. *)
let test_l97_paid_parity_across_walks _ =
  let arts, _ = assert_artifacts (paid_fragment ~minimum:5 ()) "l97-parity.uplc" in
  let fragment_accepts ctx =
    let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
    Eval_reference.is_unit_success outcome
  in
  let w6_003_accepts ctx =
    let _, outcome =
      Residual_sc_pred.eval_value_paid_to_ge ~addr:"ben" ~need:5 ctx
    in
    Eval_reference.is_unit_success outcome
  in
  let expect_agree label ctx ~accepts =
    let got_fragment = fragment_accepts ctx and got_w6 = w6_003_accepts ctx in
    assert_bool
      (Printf.sprintf
         "cross-walk parity %s: fragment=%b w6-003=%b expected=%b" label
         got_fragment got_w6 accepts)
      (got_fragment = accepts && got_w6 = accepts)
  in
  (* byte-identical duplicates: per-row sum 6 >= 5 — BOTH accept *)
  expect_agree "identical duplicates sum"
    (s1_context
       ~outputs:[ s1_output ~pkh:"ben" ~lovelace:3 (); s1_output ~pkh:"ben" ~lovelace:3 () ]
       ~lower:100)
    ~accepts:true;
  (* distinct rows to ben: sum 5 — BOTH accept *)
  expect_agree "distinct rows sum"
    (s1_context
       ~outputs:[ s1_output ~pkh:"ben" ~lovelace:3 (); s1_output ~pkh:"ben" ~lovelace:2 () ]
       ~lower:100)
    ~accepts:true;
  (* distinct rows, only one to ben: sum 3 < 5 — BOTH reject *)
  expect_agree "distinct rows below need"
    (s1_context
       ~outputs:[ s1_output ~pkh:"ben" ~lovelace:3 (); s1_output ~pkh:"other" ~lovelace:3 () ]
       ~lower:100)
    ~accepts:false;
  (* a duplicate of a row doubles the paid total: 3 + 2 + 2 = 7 — BOTH accept *)
  expect_agree "duplicate of a row adds to the paid total"
    (s1_context
       ~outputs:
         [ s1_output ~pkh:"ben" ~lovelace:3 ();
           s1_output ~pkh:"ben" ~lovelace:2 ();
           s1_output ~pkh:"ben" ~lovelace:2 () ]
       ~lower:100)
    ~accepts:true

(** S1 validation item 1: ONE real-Plutus-encoded interval through BOTH
    interval decoders, asserting they agree on the effective endpoint.

    - the residual fragment walk ({!F.validity_starts_at_or_after}, i.e.
      [validity_starts_core] in inclusive mode): accepts a deadline D iff
      D ≤ effective lower bound (closed t counts as t, strict as t+1);
    - the CABOL path ([src/cps/transform_v3_helpers.ml
      bound_effective_endpoint] behind FUNCTION TX-VALID-FROM / TO):
      yields the effective endpoints as integers.

    This is the regression test for the closure-polarity inversion
    (fixed in af933d2c): before it, the two decoders disagreed on which
    Closure tag was the closed bound, and only a cross-path test can see
    that — each walk in isolation was self-consistent. The kernel host
    reference (Sc_predicates.project_validity_lower_from_ctx) is asserted
    alongside as the third, independent decode of the same bytes. The
    fragment walk reads only the LOWER bound; the upper bound's
    effective endpoint is asserted where the CABOL path reads it
    (TX-VALID-TO: closed u stays u, strict u becomes u−1). *)
let interval_lookup_source fn expected =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. s1-interval-parity-%s-%d.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-V PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-E PIC S9(18) USAGE COMP-5 VALUE %d.
77 WS-OK PIC 9(1) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
   10 D.
      15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION %s() TO WS-V.
        COMPUTE WS-OK = FUNCTION EQ-INTEGER(WS-V, WS-E).
        IF WS-OK = TRUE
           ACCEPT
        ELSE
           REJECT
        END-IF.

END CONTRACT s1-interval-parity-%s-%d.
|}
    fn expected expected fn fn expected

(** Compile the CABOL-path lookup program through the real pipeline
    (parser → CPS transform → field analysis → backend) and evaluate it
    against [ctx]; true iff the looked-up endpoint equals [expected]. *)
let cabol_path_lookup_accepts ~fn ~expected ctx =
  let code = interval_lookup_source fn expected in
  let name = Printf.sprintf "s1-interval-parity-%s-%d" fn expected in
  match Cabol_parser.Parse.parse_string ~filename:(name ^ ".cabol") code with
  | Error err ->
      assert_failure ("S1 parity parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok program ->
      let cps = Cabol_cps.Transform.transform_program program in
      let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
      let input : Backend_input.t =
        { program = cps;
          source_files = [ { path = source_file; content = Some code } ];
          field_strategy = Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None }
      in
      let out = Compile.compile_from_cps (config ()) input in
      (match out.artifacts with
       | None ->
           assert_failure
             (String.concat "\n"
                (List.map Diagnostic.to_string out.diagnostics))
       | Some arts ->
           Eval_reference.is_unit_success
             (Eval_reference.evaluate_validator_with_data arts ctx))

let test_s1_interval_cross_path_parity _ =
  let f = 100 and t = 200 in
  (* ONE real interval per closure combination, embedded in ONE context
     shape that BOTH decoders consume. The ScriptInfo carries a Just
     datum: the CABOL linkage preamble decodes it, the fragment walk
     only checks the Spending tag, so the same bytes serve both. *)
  let with_range interval =
    let empty = data_list [] in
    let txinfo =
      data_constr P.TxInfo.constr_tag
        [ empty; empty; empty; data_i 0; empty; empty; empty; interval;
          empty; empty; empty; empty; empty; empty; empty; empty ]
    in
    data_constr P.ScriptContext.constr_tag
      [ txinfo; data_i 0;
        data_constr P.ScriptInfo.spending_tag
          [ data_constr 0 [ data_b "a4g-tx-id"; data_i 0 ];
            data_constr P.Maybe.just_tag [ data_constr 0 [ data_i 0 ] ] ] ]
  in
  (* Fragment walk: fresh residual per deadline (the deadline is a
     compile-time constant); accept iff deadline ≤ effective lower. *)
  let fragment_accepts ~deadline interval =
    let sc = scope () in
    let done_f =
      get (F.unit_success ~scope:sc ~site:(site "s1-parity-done" 95))
    in
    let validity =
      get
        (F.validity_starts_at_or_after ~scope:sc ~context_var:"ctx"
           ~deadline ~site:(site "s1-parity-validity" 96)
           ~reject:"S1 parity too early" ~success:done_f)
    in
    let arts, _ = assert_artifacts validity "s1-parity.uplc" in
    Eval_reference.is_unit_success
      (Eval_reference.evaluate_validator_with_data arts (with_range interval))
  in
  List.iter
    (fun (lower_closed, upper_closed) ->
      let interval =
        s1_interval ~lower:f ~upper:t ~lower_closed ~upper_closed ()
      in
      let ctx = with_range interval in
      let label =
        Printf.sprintf "S1 cross-path parity (lower %s, upper %s)"
          (if lower_closed then "closed" else "strict")
          (if upper_closed then "closed" else "strict")
      in
      (* Expected effective endpoints (kernel interval.ml arithmetic). *)
      let expected_from = if lower_closed then f else f + 1 in
      let expected_to = if upper_closed then t else t - 1 in
      (* CABOL path reports exactly the expected endpoints: accepting at
         the value and rejecting at value+1 pins it sharply. *)
      assert_bool
        (label ^ ": CABOL TX-VALID-FROM = expected effective lower")
        (cabol_path_lookup_accepts ~fn:"TX-VALID-FROM" ~expected:expected_from ctx);
      assert_bool
        (label ^ ": CABOL TX-VALID-FROM rejects expected+1")
        (not
           (cabol_path_lookup_accepts ~fn:"TX-VALID-FROM"
              ~expected:(expected_from + 1) ctx));
      assert_bool
        (label ^ ": CABOL TX-VALID-TO = expected effective upper")
        (cabol_path_lookup_accepts ~fn:"TX-VALID-TO" ~expected:expected_to ctx);
      assert_bool
        (label ^ ": CABOL TX-VALID-TO rejects expected+1")
        (not
           (cabol_path_lookup_accepts ~fn:"TX-VALID-TO"
              ~expected:(expected_to + 1) ctx));
      (* Parity: the fragment walk accepts D iff D ≤ the CABOL-reported
         TX-VALID-FROM — same effective lower endpoint, same bytes. *)
      assert_bool
        (label ^ ": fragment accepts deadline = CABOL TX-VALID-FROM")
        (fragment_accepts ~deadline:expected_from interval);
      assert_bool
        (label ^ ": fragment rejects deadline = CABOL TX-VALID-FROM + 1")
        (not (fragment_accepts ~deadline:(expected_from + 1) interval));
      (* And the kernel host reference decodes the same bytes to the
         same effective lower bound. *)
      (match Cabol_kernel.Sc_predicates.project_validity_lower_from_ctx ctx
       with
       | Ok n ->
           assert_equal ~msg:(label ^ ": kernel reference effective lower")
             ~printer:string_of_int expected_from n
       | Error e -> assert_failure (label ^ ": kernel reference: " ^ e)))
    [ (true, false); (false, false); (true, true); (false, true) ]

(* ------------------------------------------------------------------ *)
(* FC05/FC06 combined-policy substrate.                               *)
(* ------------------------------------------------------------------ *)

let fc0506_context ~redeemer ~datum ~outputs ~signatories ~lower =
  let base =
    context_with_redeemer ~redeemer
      ~valid_range:(s1_interval ~lower ~upper:(lower + 1_000_000) ())
      ~outputs ~signatories:(List.map data_b signatories) ~lower:0
  in
  with_script_info
    (data_constr P.ScriptInfo.spending_tag
       [ data_constr 0 [ data_b "fc0506-tx-id"; data_i 0 ];
         data_constr P.Maybe.just_tag [ datum ] ])
    base

let constr_dispatch_fragment () =
  let sc = scope () in
  let claim =
    get (F.unit_success ~scope:sc ~site:(site "constr-claim-done" 500))
  in
  let cancel_done =
    get (F.unit_success ~scope:sc ~site:(site "constr-cancel-done" 501))
  in
  let cancel =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx"
         ~pkh:(Bytes.of_string "cust") ~site:(site "constr-cancel-signer" 502)
         ~reject:"custodian did not sign" ~success:cancel_done)
  in
  get
    (F.dispatch_redeemer_constr ~purpose:F.Guard_spending ~scope:sc
       ~context_var:"ctx"
       ~projection_site:(site "constr-project" 503)
       ~branches:
         [ { F.constr_tag = 0; constr_arity = 1;
             constr_site = site "constr-claim" 504; constr_branch = claim };
           { F.constr_tag = 1; constr_arity = 0;
             constr_site = site "constr-cancel" 505; constr_branch = cancel } ]
       ~dispatch_site:(site "constr-dispatch" 506)
       ~reject:"unknown or malformed action")

let test_constr_dispatch_tags_and_arities _ =
  let fragment = constr_dispatch_fragment () in
  let arts, _ = assert_artifacts fragment "constr-dispatch.uplc" in
  let ctx ?(signatories = []) redeemer =
    fc0506_context ~redeemer ~datum:(data_constr 0 [ data_b "unused" ])
      ~outputs:[] ~signatories ~lower:0
  in
  assert_success_eval arts (ctx (data_constr 0 [ data_b "preimage" ]));
  assert_success_eval arts (ctx ~signatories:[ "cust" ] (data_constr 1 []));
  assert_failure_eval arts (ctx (data_constr 0 []));
  assert_failure_eval arts
    (ctx (data_constr 0 [ data_b "preimage"; data_b "extra" ]));
  assert_failure_eval arts (ctx ~signatories:[ "cust" ] (data_constr 1 [ data_i 0 ]));
  assert_failure_eval arts (ctx ~signatories:[ "cust" ] (data_constr 2 []));
  assert_failure_eval arts (ctx ~signatories:[ "other" ] (data_constr 1 []));
  assert_failure_eval arts (ctx (data_i 0))

let test_constr_dispatch_validation _ =
  let sc = scope () in
  let other = get (F.make_scope "other-constr-dispatch") in
  let done_f =
    get (F.unit_success ~scope:sc ~site:(site "constr-validation-done" 507))
  in
  let other_done =
    get
      (F.unit_success ~scope:other
         ~site:(site "constr-validation-other" 508))
  in
  let branch ?(tag = 0) ?(arity = 0) ?(body = done_f) name =
    { F.constr_tag = tag; constr_arity = arity;
      constr_site = site name 509; constr_branch = body }
  in
  let call branches =
    F.dispatch_redeemer_constr ~purpose:F.Guard_spending ~scope:sc
      ~context_var:"ctx" ~projection_site:(site "constr-validation-project" 510)
      ~branches ~dispatch_site:(site "constr-validation-dispatch" 511)
      ~reject:"invalid action"
  in
  let expect code result =
    match result with
    | Error error -> assert_equal code (F.error_code error)
    | Ok _ -> assert_failure (code ^ " input unexpectedly accepted")
  in
  expect "A4G-E-CONSTR-BRANCHES" (call []);
  expect "A4G-E-CONSTR-TAG" (call [ branch ~tag:(-1) "negative-tag" ]);
  expect "A4G-E-CONSTR-ARITY"
    (call [ branch ~arity:(-1) "negative-arity" ]);
  expect "A4G-E-EQUAL-TAGS"
    (call [ branch "duplicate-a"; branch "duplicate-b" ]);
  expect "A4G-E-SCOPE-MISMATCH"
    (call [ branch ~body:other_done "foreign-scope" ])

let test_constr_dispatch_declared_purpose _ =
  let sc = scope () in
  let done_f =
    get (F.unit_success ~scope:sc ~site:(site "constr-purpose-done" 512))
  in
  let fragment =
    get
      (F.dispatch_redeemer_constr ~purpose:F.Guard_minting ~scope:sc
         ~context_var:"ctx" ~projection_site:(site "constr-purpose-project" 513)
         ~branches:
           [ { F.constr_tag = 0; constr_arity = 0;
               constr_site = site "constr-purpose-branch" 514;
               constr_branch = done_f } ]
         ~dispatch_site:(site "constr-purpose-dispatch" 515)
         ~reject:"wrong action or purpose")
  in
  let arts, _ = assert_artifacts fragment "constr-purpose.uplc" in
  let set_redeemer data =
    mutate_context_fields (fun fields ->
        List.mapi
          (fun index field ->
            if index = P.ScriptContext.redeemer_idx then data else field)
          fields)
  in
  assert_success_eval arts
    (set_redeemer (data_constr 0 [])
       (minting_context ~policy:"policy" ~entries:[]));
  assert_failure_eval arts
    (fc0506_context ~redeemer:(data_constr 0 [])
       ~datum:(data_constr 0 []) ~outputs:[] ~signatories:[] ~lower:0)

let test_exact_spending_datum_shape _ =
  let sc = scope () in
  let done_f =
    get
      (F.unit_success ~scope:sc
         ~site:(site "exact-datum-shape-done" 516))
  in
  let fragment =
    get
      (F.guard_spending_datum_constr ~scope:sc ~context_var:"ctx"
         ~constr_tag:0 ~constr_arity:4
         ~site:(site "exact-datum-shape" 517)
         ~reject:"datum shape mismatch" ~success:done_f)
  in
  let arts, _ = assert_artifacts fragment "exact-datum-shape.uplc" in
  let ctx datum =
    fc0506_context ~redeemer:(data_constr 0 []) ~datum ~outputs:[]
      ~signatories:[] ~lower:0
  in
  assert_success_eval arts
    (ctx (data_constr 0 [ data_b "a"; data_b "b"; data_i 1; data_i 2 ]));
  assert_failure_eval arts
    (ctx (data_constr 1 [ data_b "a"; data_b "b"; data_i 1; data_i 2 ]));
  assert_failure_eval arts
    (ctx (data_constr 0 [ data_b "a"; data_b "b"; data_i 1 ]));
  assert_failure_eval arts
    (ctx
       (data_constr 0
          [ data_b "a"; data_b "b"; data_i 1; data_i 2; data_i 3 ]));
  assert_failure_eval arts (ctx (data_i 0));
  let no_datum =
    with_script_info
      (data_constr P.ScriptInfo.spending_tag
         [ data_constr 0 [ data_b "datum-shape-tx-id"; data_i 0 ];
           data_constr P.Maybe.nothing_tag [] ])
      (ctx (data_constr 0 [ data_b "a"; data_b "b"; data_i 1; data_i 2 ]))
  in
  assert_failure_eval arts no_datum

let test_exact_spending_datum_shape_validation _ =
  let sc = scope () in
  let done_f =
    get
      (F.unit_success ~scope:sc
         ~site:(site "exact-datum-validation-done" 518))
  in
  let call tag arity =
    F.guard_spending_datum_constr ~scope:sc ~context_var:"ctx"
      ~constr_tag:tag ~constr_arity:arity
      ~site:(site "exact-datum-validation" 519)
      ~reject:"datum shape mismatch" ~success:done_f
  in
  let expect code = function
    | Error error -> assert_equal code (F.error_code error)
    | Ok _ -> assert_failure (code ^ " input unexpectedly accepted")
  in
  expect "A4G-E-DATUM-TAG" (call (-1) 4);
  expect "A4G-E-DATUM-ARITY" (call 0 (-1))

let bound_paid_fragment () =
  let sc = scope () in
  F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:0
    ~element:F.Datum_bytes ~site:(site "bound-paid-beneficiary" 510)
    ~reject:"beneficiary is unreadable"
    ~body:(fun beneficiary ->
      F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:1
        ~element:F.Datum_int ~site:(site "bound-paid-minimum" 511)
        ~reject:"minimum is unreadable"
        ~body:(fun minimum ->
          let done_f =
            get
              (F.unit_success ~scope:sc
                 ~site:(site "bound-paid-done" 512))
          in
          F.bounded_value_paid_to_at_least_bound ~scope:sc ~context_var:"ctx"
            ~beneficiary_var:beneficiary ~minimum_var:minimum
            ?max_outputs:None ?ti_fields_var:None
            ~loop_site:(site "bound-paid-loop" 513)
            ~projection_site:(site "bound-paid-project" 514)
            ~filter_site:(site "bound-paid-filter" 515)
            ~sum_site:(site "bound-paid-sum" 516)
            ~threshold_site:(site "bound-paid-threshold" 517)
            ~overflow_site:(site "bound-paid-overflow" 518)
            ~reject:"datum minimum was not paid"
            ~overflow_reject:"too many outputs" ?fail_term:None ~success:done_f))

let test_bound_paid_operands_follow_datum _ =
  let arts, _ =
    assert_artifacts (get (bound_paid_fragment ())) "bound-paid.uplc"
  in
  let ctx ~beneficiary ~minimum outputs =
    fc0506_context ~redeemer:(data_constr 0 [])
      ~datum:(data_constr 0 [ data_b beneficiary; data_i minimum ])
      ~outputs ~signatories:[] ~lower:0
  in
  assert_success_eval arts
    (ctx ~beneficiary:"ben" ~minimum:5
       [ s1_output ~pkh:"ben" ~lovelace:5 () ]);
  assert_failure_eval arts
    (ctx ~beneficiary:"ben" ~minimum:6
       [ s1_output ~pkh:"ben" ~lovelace:5 () ]);
  assert_success_eval arts
    (ctx ~beneficiary:"alice" ~minimum:7
       [ s1_output ~pkh:"alice" ~lovelace:7 () ]);
  assert_failure_eval arts
    (ctx ~beneficiary:"alice" ~minimum:7
       [ s1_output ~pkh:"ben" ~lovelace:7 () ]);
  assert_failure_eval arts
    (ctx ~beneficiary:"alice" ~minimum:(-1) [])

let bound_hash_fragment () =
  let sc = scope () in
  F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:0
    ~element:F.Datum_bytes ~site:(site "bound-hash-digest" 520)
    ~reject:"hashlock is unreadable"
    ~body:(fun digest ->
      F.with_redeemer_field ~purpose:F.Guard_spending ~scope:sc
        ~context_var:"ctx" ~index:0 ~element:F.Datum_bytes
        ~site:(site "bound-hash-preimage" 521)
        ~reject:"preimage is unreadable"
        ~d2_checks:false
        ~body:(fun preimage ->
          let done_f =
            get
              (F.unit_success ~scope:sc
                 ~site:(site "bound-hash-done" 522))
          in
          F.sha2_256_bound_equals ~scope:sc ~context_var:"ctx"
            ~preimage_var:preimage ~digest_var:digest
            ~site:(site "bound-hash-compare" 523)
            ~reject:"preimage does not open the datum hashlock"
            ?fail_term:None ~success:done_f))

let test_bound_hash_follows_datum _ =
  let arts, _ =
    assert_artifacts (get (bound_hash_fragment ())) "bound-hash.uplc"
  in
  let ctx ~preimage ~digest =
    fc0506_context ~redeemer:(data_constr 0 [ U.B preimage ])
      ~datum:(data_constr 0 [ U.B digest ]) ~outputs:[] ~signatories:[]
      ~lower:0
  in
  let first = Bytes.of_string "open-sesame" in
  let second = Bytes.of_string "a different agreement" in
  assert_success_eval arts (ctx ~preimage:first ~digest:(sha256_bytes first));
  assert_failure_eval arts (ctx ~preimage:first ~digest:(sha256_bytes second));
  assert_success_eval arts (ctx ~preimage:second ~digest:(sha256_bytes second));
  assert_failure_eval arts
    (ctx ~preimage:(sha256_bytes second) ~digest:(sha256_bytes second))

(** Source-owned FC01/FC05 operands must compose inside one decoded context.

    The standalone bound helpers are semantically correct, but each one walks
    ScriptContext again.  A source-truthful branch with datum beneficiary,
    minimum, deadline, signer membership, validity, and paid-to checks then
    contains several copies of the same outer decoder.  These in-context
    adapters keep the live operands while sharing the exact V3 prefix. *)
let decoded_datum_bound_vesting () =
  let sc = scope () in
  F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc
    ~context_var:"ctx" ~decoder_use_site:(site "decoded-bound-prefix" 530)
    ~stable_projection_site:None ~reject:"vesting input is unreadable"
    ~body:(fun context ->
      F.with_spending_datum_in_context ~context ~constr_tag:0
        ~constr_arity:3 ~site:(site "decoded-bound-datum" 531)
        ~reject:"vesting datum has the wrong shape"
        ~body:(fun datum ->
          F.with_datum_field_in_decoded ~datum ~index:0
            ~element:F.Datum_bytes
            ~site:(site "decoded-bound-beneficiary" 532)
            ~reject:"beneficiary is unreadable"
            ~body:(fun beneficiary ->
              F.with_datum_field_in_decoded ~datum ~index:1
                ~element:F.Datum_int
                ~site:(site "decoded-bound-minimum" 533)
                ~reject:"minimum is unreadable"
                ~body:(fun minimum ->
                  F.with_datum_field_in_decoded ~datum ~index:2
                    ~element:F.Datum_int
                    ~site:(site "decoded-bound-deadline" 534)
                    ~reject:"deadline is unreadable"
                    ~body:(fun deadline ->
                      let done_f =
                        get
                          (F.unit_success ~scope:sc
                             ~site:(site "decoded-bound-finish" 535))
                      in
                      let paid =
                        get
                          (F.bounded_value_paid_to_at_least_bound_in_context
                             ~context ~beneficiary_var:beneficiary
                             ~minimum_var:minimum ~max_outputs:(Z.of_int 8)
                             ~loop_site:(site "decoded-bound-paid-loop" 536)
                             ~projection_site:
                               (site "decoded-bound-paid-project" 537)
                             ~filter_site:
                               (site "decoded-bound-paid-filter" 538)
                             ~sum_site:(site "decoded-bound-paid-sum" 539)
                             ~threshold_site:
                               (site "decoded-bound-paid-threshold" 540)
                             ~overflow_site:
                               (site "decoded-bound-paid-overflow" 541)
                             ~reject:"minimum was not paid"
                             ~overflow_reject:"too many outputs"
                             ~success:done_f)
                      in
                      let valid =
                        get
                          (F.validity_starts_at_or_after_bound_in_context
                             ~context ~deadline_var:deadline
                             ~site:(site "decoded-bound-validity" 542)
                             ~reject:"before datum deadline" ~success:paid)
                      in
                      F.signer_present_bound_in_context ~max_signatories:8
                        ~overflow_site:
                          (site "decoded-bound-signer-overflow" 543)
                        ~overflow_reject:"too many signatories" ~context
                        ~pkh_var:beneficiary
                        ~site:(site "decoded-bound-signer" 544)
                        ~reject:"beneficiary did not sign" ~success:valid
                        ())))))

let test_decoded_datum_scope_validation _ =
  let sc = scope () in
  let done_f =
    get
      (F.unit_success ~scope:sc
         ~site:(site "decoded-datum-validation-done" 545))
  in
  let call ~purpose ~tag ~arity ~index =
    F.with_decoded_context ~purpose ~scope:sc
      ~context_var:"ctx"
      ~decoder_use_site:(site "decoded-datum-validation-prefix" 546)
      ~stable_projection_site:None ~reject:"context is unreadable"
      ~body:(fun context ->
        F.with_spending_datum_in_context ~context ~constr_tag:tag
          ~constr_arity:arity
          ~site:(site "decoded-datum-validation-scope" 547)
          ~reject:"datum shape mismatch"
          ~body:(fun datum ->
            match index with
            | None -> Ok done_f
            | Some field_index ->
                F.with_datum_field_in_decoded ~datum ~index:field_index
                  ~element:F.Datum_int
                  ~site:(site "decoded-datum-validation-field" 548)
                  ~reject:"datum field mismatch" ~body:(fun _ -> Ok done_f)))
  in
  let expect code = function
    | Error error -> assert_equal code (F.error_code error)
    | Ok _ -> assert_failure (code ^ " input unexpectedly accepted")
  in
  expect "A4G-E-DATUM-TAG"
    (call ~purpose:F.Guard_spending ~tag:(-1) ~arity:3 ~index:None);
  expect "A4G-E-DATUM-ARITY"
    (call ~purpose:F.Guard_spending ~tag:0 ~arity:(-1) ~index:None);
  expect "A4G-E-DATUM-INDEX"
    (call ~purpose:F.Guard_spending ~tag:0 ~arity:3 ~index:(Some (-1)));
  expect "A4G-E-DATUM-INDEX"
    (call ~purpose:F.Guard_spending ~tag:0 ~arity:3 ~index:(Some 3));
  expect "A4G-E-DATUM-PURPOSE"
    (call ~purpose:F.Guard_certifying ~tag:0 ~arity:3 ~index:None);
  expect "A4G-E-DATUM-PURPOSE"
    (call ~purpose:F.Guard_proposing ~tag:0 ~arity:3 ~index:None)

let test_decoded_datum_bound_vesting _ =
  let fragment = get (decoded_datum_bound_vesting ()) in
  let arts, locs =
    assert_artifacts fragment "decoded-datum-bound-vesting.uplc"
  in
  let ctx ~beneficiary ~minimum ~deadline ~lower ~signatories outputs =
    fc0506_context ~redeemer:(data_constr 0 [])
      ~datum:
        (data_constr 0
           [ data_b beneficiary; data_i minimum; data_i deadline ])
      ~outputs ~signatories ~lower
  in
  assert_success_eval arts
    (ctx ~beneficiary:"ben" ~minimum:5 ~deadline:100 ~lower:100
       ~signatories:[ "ben" ] [ s1_output ~pkh:"ben" ~lovelace:5 () ]);
  let good =
    ctx ~beneficiary:"ben" ~minimum:5 ~deadline:100 ~lower:100
      ~signatories:[ "ben" ] [ s1_output ~pkh:"ben" ~lovelace:5 () ]
  in
  let tx_ref = data_constr 0 [ data_b "tx"; data_i 0 ] in
  let datum =
    data_constr 0 [ data_b "ben"; data_i 5; data_i 100 ]
  in
  let spending_with maybe_datum =
    with_script_info
      (data_constr P.ScriptInfo.spending_tag [ tx_ref; maybe_datum ])
      good
  in
  (* A decoded datum scope must validate the whole source-declared envelope
     once.  Merely finding the requested fields is not enough: unknown Maybe
     variants, surplus fields, and the wrong datum constructor are distinct
     values and must fail closed. *)
  assert_failure_eval arts (spending_with (data_constr 2 [ datum ]));
  assert_failure_eval arts
    (spending_with (data_constr P.Maybe.just_tag []));
  assert_failure_eval arts
    (spending_with
       (data_constr P.Maybe.just_tag [ datum; data_i 999 ]));
  assert_failure_eval arts
    (spending_with
       (data_constr P.Maybe.just_tag
          [ data_constr 7 [ data_b "ben"; data_i 5; data_i 100 ] ]));
  assert_failure_eval arts
    (spending_with
       (data_constr P.Maybe.just_tag
          [ data_constr 0 [ data_b "ben"; data_i 5 ] ]));
  assert_failure_eval arts
    (spending_with
       (data_constr P.Maybe.just_tag
          [ data_constr 0
              [ data_b "ben"; data_i 5; data_i 100; data_i 999 ] ]));
  assert_failure_eval arts
    (with_script_info
       (data_constr P.ScriptInfo.spending_tag
          [ data_constr 0 [ data_b "tx"; data_i 0 ];
            data_constr P.Maybe.nothing_tag [] ])
       good);
  assert_failure_eval arts
    (with_script_info
       (data_constr P.ScriptInfo.minting_tag [ data_b "policy" ])
       good);
  assert_failure_eval arts
    (fc0506_context ~redeemer:(data_constr 0 [])
       ~datum:(data_constr 0 [ data_b "ben"; data_b "not-an-int"; data_i 100 ])
       ~outputs:[ s1_output ~pkh:"ben" ~lovelace:5 () ]
       ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (ctx ~beneficiary:"alice" ~minimum:5 ~deadline:100 ~lower:100
       ~signatories:[ "ben" ] [ s1_output ~pkh:"ben" ~lovelace:5 () ]);
  assert_success_eval arts
    (ctx ~beneficiary:"alice" ~minimum:7 ~deadline:200 ~lower:200
       ~signatories:[ "alice" ]
       [ s1_output ~pkh:"alice" ~lovelace:7 () ]);
  assert_failure_eval arts
    (ctx ~beneficiary:"alice" ~minimum:7 ~deadline:201 ~lower:200
       ~signatories:[ "alice" ]
       [ s1_output ~pkh:"alice" ~lovelace:7 () ]);
  assert_failure_eval arts
    (ctx ~beneficiary:"alice" ~minimum:7 ~deadline:200 ~lower:200
       ~signatories:("alice" :: List.init 8 (fun index -> string_of_int index))
       [ s1_output ~pkh:"alice" ~lovelace:7 () ]);
  assert_bool "datum operands remain live"
    (uplc_contains arts "equalsByteString");
  assert_bool "beneficiary is not baked into the artifact"
    (not (uplc_contains arts "62656e"));
  assert_bool "the shared prefix is generated once"
    (List.length
       (List.filter
          (fun name ->
            String.equal name
              (generated_name "decoded-bound-prefix" "context_unconstr_k" 0))
          locs.use_site_names)
     = 1);
  let assert_generated_once site_name role index =
    let expected = generated_name site_name role index in
    assert_equal ~msg:(site_name ^ ": " ^ role) 1
      (List.length
         (List.filter (fun name -> String.equal name expected)
            locs.use_site_names))
  in
  assert_generated_once "decoded-bound-datum"
    "datum_scope_maybe_unconstr_k" 0;
  assert_generated_once "decoded-bound-datum"
    "datum_scope_datum_unconstr_k" 0;
  assert_generated_once "decoded-bound-datum" "datum_scope_datum_fields_k" 0;
  List.iter
    (fun field_site ->
      assert_bool (field_site ^ " does not decode the datum envelope")
        (not
           (List.exists
              (fun name ->
                String.equal name
                  (generated_name field_site
                     "datum_scope_datum_unconstr_k" 0))
              locs.use_site_names)))
    [ "decoded-bound-beneficiary"; "decoded-bound-minimum";
      "decoded-bound-deadline" ];
  let second = get (decoded_datum_bound_vesting ()) in
  let second_arts, second_locs =
    assert_artifacts second "decoded-datum-bound-vesting.uplc"
  in
  assert_equal (Cps_pp.term_to_string (F.term fragment))
    (Cps_pp.term_to_string (F.term second));
  assert_equal locs.loc_map second_locs.loc_map;
  assert_equal locs.use_locs second_locs.use_locs;
  assert_equal locs.use_site_names second_locs.use_site_names;
  assert_equal arts.uplc_text second_arts.uplc_text;
  assert_equal arts.build_fingerprint second_arts.build_fingerprint

(** Shared-datum wrapper regressions (cost review round 1, F2/F3).

    Both new helpers must reserve callback term names before allocating
    their temporaries ([bind_downstream_name] for the deliberately exposed
    field-list binder, [fresh] for everything else) and must retain the
    callback's evidence and generated names through [finish]. Each trio
    plants a callback leaf whose free name equals an outer temporary, a
    leaf that shadows an outer temporary (both must fail with the
    duplicate-name diagnostic), and the intended field binding (which must
    succeed with its nested field, redeemer and business-leg sites retained
    in the source map — the old dummy-downstream wiring dropped them). *)

let shared_outer_role = "datum_scope_maybe_pair"

let expect_duplicate label = function
  | Error error -> assert_equal ~msg:label "A4G-E-DUPLICATE-NAME" (F.error_code error)
  | Ok _ -> assert_failure (label ^ ": wrapper captured a callback name")

let test_shared_checked_free_leaf_collision _ =
  let sc = scope () in
  let outer = site "shared-checked-free" 700 in
  let trap = generated_name "shared-checked-free" shared_outer_role 0 in
  let leaf_site = site "shared-checked-free-leaf" 701 in
  let body _datum =
    F.leaf_term ~scope:sc ~context_var:"ctx" ~site:leaf_site
      ~term:(C.TVar trap)
  in
  expect_duplicate "checked free leaf"
    (F.with_spending_datum_checked ~scope:sc ~context_var:"ctx" ~constr_tag:0
       ~constr_arity:2 ~site:outer ~reject:"shared checked trap" ~body)

let test_shared_checked_shadowed_leaf_collision _ =
  let sc = scope () in
  let outer = site "shared-checked-shadowed" 702 in
  let trap = generated_name "shared-checked-shadowed" shared_outer_role 0 in
  let leaf_site = site "shared-checked-shadowed-leaf" 703 in
  let sp = Cps_builder.synthetic_span () in
  let body _datum =
    F.leaf_term ~scope:sc ~context_var:"ctx" ~site:leaf_site
      ~term:
        (Cps_builder.let_ sp trap (Cps_builder.unit sp)
           (Cps_builder.var sp trap))
  in
  expect_duplicate "checked shadowed leaf"
    (F.with_spending_datum_checked ~scope:sc ~context_var:"ctx" ~constr_tag:0
       ~constr_arity:2 ~site:outer ~reject:"shared checked trap" ~body)

let vesting_body sc ~field_beneficiary ~field_deadline ~redeemer_site
    ~validity_site ~equal_site ~signer_site ~done_site datum =
  let done_f = get (F.unit_success ~scope:sc ~site:done_site) in
  F.with_datum_field_in_decoded ~datum ~index:0 ~element:F.Datum_bytes
    ~site:field_beneficiary ~reject:"beneficiary is unreadable"
    ~body:(fun beneficiary ->
      F.with_datum_field_in_decoded ~datum ~index:1 ~element:F.Datum_int
        ~site:field_deadline ~reject:"deadline is unreadable"
        ~body:(fun deadline ->
          F.with_redeemer_field ~purpose:F.Guard_spending ~scope:sc
            ~context_var:"ctx" ~index:0 ~element:F.Datum_bytes
            ~site:redeemer_site ~reject:"preimage is unreadable"
            ~d2_checks:false
            ~body:(fun preimage ->
              let compared =
                get
                  (F.bound_bytes_equal ~scope:sc ~context_var:"ctx"
                     ~left_var:beneficiary ~right:(`Bound preimage)
                     ~site:equal_site
                     ~reject:"redeemer does not name beneficiary"
                     ~success:done_f)
              in
              let timed =
                get
                  (F.validity_starts_at_or_after_bound ~scope:sc
                     ~context_var:"ctx" ~deadline_var:deadline
                     ~site:validity_site ~reject:"before datum deadline"
                     ~success:compared)
              in
              F.signer_present_bound ~scope:sc ~context_var:"ctx"
                ~pkh_var:beneficiary ~site:signer_site
                ~reject:"beneficiary did not sign" ~success:timed)))

let assert_nested_sites label (locs : Backend_input.source_map_locs) names =
  List.iter
    (fun name ->
      assert_bool (label ^ " nested site survives source map: " ^ name)
        (List.mem_assoc name locs.loc_map))
    names

let index_of name names =
  let rec loop index = function
    | [] -> assert_failure ("generated name is absent: " ^ name)
    | candidate :: _ when String.equal candidate name -> index
    | _ :: rest -> loop (index + 1) rest
  in
  loop 0 names

let test_shared_checked_binding_and_evidence _ =
  let sc = scope () in
  let outer_name = "shared-checked-evidence" in
  let outer = site outer_name 710 in
  let field_beneficiary = site "shared-checked-beneficiary" 711 in
  let field_deadline = site "shared-checked-deadline" 712 in
  let redeemer_site = site "shared-checked-redeemer" 713 in
  let validity_site = site "shared-checked-validity" 714 in
  let equal_site = site "shared-checked-equal" 715 in
  let signer_site = site "shared-checked-signer" 716 in
  let done_site = site "shared-checked-done" 717 in
  let fragment =
    get
      (F.with_spending_datum_checked ~scope:sc ~context_var:"ctx"
         ~constr_tag:0 ~constr_arity:2 ~site:outer
         ~reject:"shared datum has the wrong shape"
         ~body:
           (vesting_body sc ~field_beneficiary ~field_deadline ~redeemer_site
              ~validity_site ~equal_site ~signer_site ~done_site))
  in
  let locs = assert_evidence_invariant fragment in
  assert_nested_sites "checked" locs
    [ outer_name; "shared-checked-beneficiary"; "shared-checked-deadline";
      "shared-checked-redeemer"; "shared-checked-validity";
      "shared-checked-equal"; "shared-checked-signer"; "shared-checked-done" ];
  (* Outer evidence precedes callback evidence: the shared field-list
     binder is allocated before any callback-introduced use name. *)
  let raw_fields = generated_name outer_name "datum_scope_datum_fields" 0 in
  let field_binder =
    generated_name "shared-checked-beneficiary" "datum_field_value" 0
  in
  assert_bool "outer evidence precedes callback evidence"
    (index_of raw_fields locs.use_site_names
    < index_of field_binder locs.use_site_names);
  let arts, _ = assert_artifacts fragment "shared-checked-evidence.uplc" in
  let ctx ~beneficiary ~deadline ~lower ~signatories ~redeemer =
    fc0506_context
      ~redeemer:(data_constr 0 [ data_b redeemer ])
      ~datum:(data_constr 0 [ data_b beneficiary; data_i deadline ])
      ~outputs:[] ~signatories ~lower
  in
  assert_success_eval arts
    (ctx ~beneficiary:"ben" ~deadline:100 ~lower:100 ~signatories:[ "ben" ]
       ~redeemer:"ben");
  assert_failure_eval arts
    (ctx ~beneficiary:"ben" ~deadline:100 ~lower:100 ~signatories:[]
       ~redeemer:"ben");
  assert_failure_eval arts
    (ctx ~beneficiary:"ben" ~deadline:100 ~lower:100 ~signatories:[ "ben" ]
       ~redeemer:"mallory");
  assert_failure_eval arts
    (ctx ~beneficiary:"ben" ~deadline:101 ~lower:100 ~signatories:[ "ben" ]
       ~redeemer:"ben");
  let good =
    ctx ~beneficiary:"ben" ~deadline:100 ~lower:100 ~signatories:[ "ben" ]
      ~redeemer:"ben"
  in
  let tx_ref = data_constr 0 [ data_b "tx"; data_i 0 ] in
  let spending_with maybe_datum =
    with_script_info
      (data_constr P.ScriptInfo.spending_tag [ tx_ref; maybe_datum ])
      good
  in
  assert_failure_eval arts
    (spending_with (data_constr P.Maybe.nothing_tag []));
  assert_failure_eval arts
    (spending_with
       (data_constr P.Maybe.just_tag
          [ data_constr 7 [ data_b "ben"; data_i 100 ] ]))

(** A datum handle captured from an independent envelope — same scope,
    context variable and envelope site — is rejected inside the combined
    checked/context nest with [A4G-E-OWNERSHIP]. The helper adopts only the
    envelope it built itself around the context; the unrestricted
    re-stamping is private to the backend, so a foreign projection cannot
    be laundered into the inner context. *)
let test_shared_checked_in_context_rejects_foreign_datum _ =
  let sc = scope () in
  let envelope_site = site "checked-ctx-envelope" 740 in
  let done_f =
    get (F.unit_success ~scope:sc ~site:(site "checked-ctx-foreign-done" 741))
  in
  (* Independent envelope A over the same scope/context/site; capture its
     opaque datum handle, then discard the completed fragment. *)
  let stale = ref None in
  let _completed_a =
    get
      (F.with_spending_datum_checked ~scope:sc ~context_var:"ctx"
         ~constr_tag:99 ~constr_arity:1 ~site:envelope_site
         ~reject:"A: tag 99/arity 1 required"
         ~body:(fun datum ->
           stale := Some datum;
           F.with_datum_field_in_decoded ~datum ~index:0
             ~element:F.Datum_bytes
             ~site:(site "checked-ctx-a-field" 742) ~reject:"bad field"
             ~body:(fun _ -> Ok done_f)))
  in
  let foreign =
    match !stale with
    | Some datum -> datum
    | None -> assert_failure "independent envelope never ran its callback"
  in
  (* Envelope B over the same scope/context/site, built together with its
     context by the combined helper. Projecting through A's handle must
     fail with A4G-E-OWNERSHIP. *)
  (match
     F.with_spending_datum_checked_in_context ~scope:sc ~context_var:"ctx"
       ~constr_tag:0 ~constr_arity:4 ~envelope_site
       ~envelope_reject:"B: tag 0/arity 4 required"
       ~decoder_use_site:(site "checked-ctx-decoder" 743)
       ~stable_projection_site:None ~context_reject:"bad context"
       ~body:(fun _datum _context ->
         F.with_datum_field_in_decoded ~datum:foreign ~index:0
           ~element:F.Datum_bytes
           ~site:(site "checked-ctx-foreign-field" 744)
           ~reject:"bad field" ~body:(fun _ -> Ok done_f))
   with
   | Error error -> assert_equal "A4G-E-OWNERSHIP" (F.error_code error)
   | Ok _ -> assert_failure "foreign datum handle was accepted in context")

(** The combined helper's own datum handle projects inside its context:
    the nest finalizes and compiles, accepts a well-formed datum, and
    rejects a wrong-tag datum, a wrong-kind field, and a long field list. *)
let test_shared_checked_in_context_projects _ =
  let sc = scope () in
  let fragment =
    get
      (F.with_spending_datum_checked_in_context ~scope:sc ~context_var:"ctx"
         ~constr_tag:0 ~constr_arity:1
         ~envelope_site:(site "checked-ctx-valid-envelope" 750)
         ~envelope_reject:"datum has the wrong shape"
         ~decoder_use_site:(site "checked-ctx-valid-decoder" 751)
         ~stable_projection_site:None ~context_reject:"context is unreadable"
         ~body:(fun datum _context ->
           let done_f =
             get
               (F.unit_success ~scope:sc
                  ~site:(site "checked-ctx-valid-done" 752))
           in
           F.with_datum_field_in_decoded ~datum ~index:0
             ~element:F.Datum_bytes
             ~site:(site "checked-ctx-valid-field" 753)
             ~reject:"field is unreadable" ~body:(fun _field -> Ok done_f)))
  in
  let _ = F.term fragment in
  let arts, _ = assert_artifacts fragment "checked-ctx-projects.uplc" in
  let ctx ~datum =
    fc0506_context
      ~redeemer:(data_constr 0 [ data_b "unused" ])
      ~datum ~outputs:[] ~signatories:[] ~lower:0
  in
  assert_success_eval arts (ctx ~datum:(data_constr 0 [ data_b "witness" ]));
  assert_failure_eval arts (ctx ~datum:(data_constr 7 [ data_b "witness" ]));
  assert_failure_eval arts (ctx ~datum:(data_constr 0 [ data_i 0 ]));
  assert_failure_eval arts
    (ctx ~datum:(data_constr 0 [ data_b "witness"; data_b "extra" ]))

let test_shared_unchecked_free_leaf_collision _ =
  let sc = scope () in
  let outer = site "shared-unchecked-free" 720 in
  let trap = generated_name "shared-unchecked-free" shared_outer_role 0 in
  let leaf_site = site "shared-unchecked-free-leaf" 721 in
  let body _datum =
    F.leaf_term ~scope:sc ~context_var:"ctx" ~site:leaf_site
      ~term:(C.TVar trap)
  in
  expect_duplicate "unchecked free leaf"
    (F.with_spending_datum_unchecked ~scope:sc ~context_var:"ctx" ~arity:2
       ~site:outer ~reject:"shared unchecked trap" ~body)

let test_shared_unchecked_shadowed_leaf_collision _ =
  let sc = scope () in
  let outer = site "shared-unchecked-shadowed" 722 in
  let trap = generated_name "shared-unchecked-shadowed" shared_outer_role 0 in
  let leaf_site = site "shared-unchecked-shadowed-leaf" 723 in
  let sp = Cps_builder.synthetic_span () in
  let body _datum =
    F.leaf_term ~scope:sc ~context_var:"ctx" ~site:leaf_site
      ~term:
        (Cps_builder.let_ sp trap (Cps_builder.unit sp)
           (Cps_builder.var sp trap))
  in
  expect_duplicate "unchecked shadowed leaf"
    (F.with_spending_datum_unchecked ~scope:sc ~context_var:"ctx" ~arity:2
       ~site:outer ~reject:"shared unchecked trap" ~body)

let test_shared_unchecked_binding_and_evidence _ =
  let sc = scope () in
  let outer_name = "shared-unchecked-evidence" in
  let outer = site outer_name 730 in
  let field_beneficiary = site "shared-unchecked-beneficiary" 731 in
  let field_deadline = site "shared-unchecked-deadline" 732 in
  let redeemer_site = site "shared-unchecked-redeemer" 733 in
  let validity_site = site "shared-unchecked-validity" 734 in
  let equal_site = site "shared-unchecked-equal" 735 in
  let signer_site = site "shared-unchecked-signer" 736 in
  let done_site = site "shared-unchecked-done" 737 in
  let fragment =
    get
      (F.with_spending_datum_unchecked ~scope:sc ~context_var:"ctx" ~arity:2
         ~site:outer ~reject:"shared datum is unreadable"
         ~body:
           (vesting_body sc ~field_beneficiary ~field_deadline ~redeemer_site
              ~validity_site ~equal_site ~signer_site ~done_site))
  in
  let locs = assert_evidence_invariant fragment in
  assert_nested_sites "unchecked" locs
    [ outer_name; "shared-unchecked-beneficiary"; "shared-unchecked-deadline";
      "shared-unchecked-redeemer"; "shared-unchecked-validity";
      "shared-unchecked-equal"; "shared-unchecked-signer";
      "shared-unchecked-done" ];
  let raw_fields = generated_name outer_name "datum_scope_datum_fields" 0 in
  let field_binder =
    generated_name "shared-unchecked-beneficiary" "datum_field_value" 0
  in
  assert_bool "outer evidence precedes callback evidence"
    (index_of raw_fields locs.use_site_names
    < index_of field_binder locs.use_site_names);
  let arts, _ = assert_artifacts fragment "shared-unchecked-evidence.uplc" in
  let ctx ~beneficiary ~deadline ~lower ~signatories ~redeemer =
    fc0506_context
      ~redeemer:(data_constr 0 [ data_b redeemer ])
      ~datum:(data_constr 0 [ data_b beneficiary; data_i deadline ])
      ~outputs:[] ~signatories ~lower
  in
  assert_success_eval arts
    (ctx ~beneficiary:"ben" ~deadline:100 ~lower:100 ~signatories:[ "ben" ]
       ~redeemer:"ben");
  assert_failure_eval arts
    (ctx ~beneficiary:"ben" ~deadline:100 ~lower:100 ~signatories:[ "ben" ]
       ~redeemer:"mallory");
  let good =
    ctx ~beneficiary:"ben" ~deadline:100 ~lower:100 ~signatories:[ "ben" ]
      ~redeemer:"ben"
  in
  let tx_ref = data_constr 0 [ data_b "tx"; data_i 0 ] in
  let spending_with maybe_datum =
    with_script_info
      (data_constr P.ScriptInfo.spending_tag [ tx_ref; maybe_datum ])
      good
  in
  assert_failure_eval arts
    (spending_with (data_constr P.Maybe.nothing_tag []))

let suite =
  "residual_sc_fragment"
  >::: [ "validation is total" >:: test_validation_total;
         "S1 real shapes fail closed" >:: test_s1_real_shapes_fail_closed;
         "S1 real shapes accept" >:: test_s1_real_shapes_accept;
         "S1 interval closure semantics" >::
         test_s1_interval_closure_semantics;
         "S1 interval cross-path parity" >::
         test_s1_interval_cross_path_parity;
         "paid sums every output, agrees with reference model" >::
         test_l97_paid_sums_every_output;
         "paid parity across walks" >:: test_l97_paid_parity_across_walks;
         "duplicate names are total" >:: test_duplicate_names_total;
         "composed evaluation" >:: test_composed_evaluation;
         "validity inner arity standalone" >:: test_validity_inner_arity_standalone;
         "validity inner arity composed" >:: test_validity_inner_arity_composed;
         "validity private names" >:: test_validity_private_names;
         "validity private fallback and determinism"
         >:: test_validity_private_fallback_and_determinism;
         "paid boundaries" >:: test_paid_boundaries;
         "paid shape and ordering" >:: test_paid_shape_and_order;
         "redeemer dispatch validation" >:: test_dispatch_validation;
         "dispatch reserves branch-body names" >::
         test_dispatch_reserves_branch_body_names;
         "mint claims derived names" >:: test_mint_claims_derived_names;
         "datum-deadline claims derived names" >::
         test_datum_deadline_claims_derived_names;
         "redeemer dispatch shape and determinism"
         >:: test_dispatch_shape_and_determinism;
         "redeemer dispatch live semantics and evidence"
         >:: test_dispatch_live_semantics_and_evidence;
         "signer count validation" >:: test_signer_count_validation;
         "signer count live semantics" >:: test_signer_count_live_semantics;
         "signer count shape size determinism"
         >:: test_signer_count_shape_size_and_determinism;
         "sizes attribution determinism" >:: test_sizes_attribution_and_determinism;
         "decoded context 3A" >:: test_decoded_context_3a;
         "decoded context 3A none projection collision"
         >:: test_decoded_context_3a_none_projection_collision;
         "decoded context 3A ownership" >:: test_decoded_context_3a_ownership;
         "decoded context 3A determinism" >:: test_decoded_context_3a_determinism;
         "decoded context signer maximum is cardinality"
         >:: test_decoded_context_bounded_signer;
         "decoded context 3B paid" >:: test_decoded_context_3b_paid;
         "decoded context 3B count dispatch"
         >:: test_decoded_context_3b_count_dispatch;
         "decoded context 3B owner adapters"
         >:: test_decoded_context_3b_owner_adapters;
         "decoded context 3B validation" >:: test_decoded_context_3b_validation;
         "S-02 ScriptInfo purpose boundary"
         >:: test_s02_script_info_purpose_boundary;
         "S-02 Minting purpose and policy identity"
         >:: test_s02_minting_purpose_and_policy;
         "S-02 purposes are mutually exclusive"
         >:: test_s02_purposes_are_mutually_exclusive;
         "S-02 minting sizes" >:: test_s02_minting_sizes;
         "S-02 minting exactly one token"
         >:: test_s02_minting_exactly_one_token;
         "S-02 minting bound rejects" >:: test_s02_minting_bound_rejects;
         "S-02 minting one token is purpose gated"
         >:: test_s02_minting_one_token_is_purpose_gated;
         "S-02 minting one-shot composition" >:: test_s02_minting_one_shot;
         "S-02 one-shot is purpose gated"
         >:: test_s02_one_shot_is_purpose_gated;
         "FC03 exact binding substrate-only"
         >:: test_fc03_exact_binding_substrate_only;
         "FC04 exact binding substrate-only"
         >:: test_fc04_exact_binding_substrate_only;
         "FC02 redeemer message equality" >:: test_fc02_redeemer_message;
         "FC06 hashlock preimage" >:: test_fc06_hashlock;
         "FC01 datum-projected deadline" >:: test_fc01_datum_deadline;
         "datum-bound vesting: one artifact, many datums"
         >:: test_datum_bound_vesting;
         "datum-bound signer enforces its transaction bound"
         >:: test_datum_bound_signer_with_max;
         "datum-bound route is purpose gated"
         >:: test_datum_bound_is_purpose_gated;
         "datum-bound composes with a literal leg"
         >:: test_datum_bound_with_literal_cosigner;
         "redeemer-bound signer" >:: test_redeemer_bound_signer;
         "redeemer purpose comes from the caller"
         >:: test_redeemer_purpose_comes_from_the_caller;
         "outermost declared purpose wins" >:: test_outermost_purpose_wins;
         "a non-V3 target is refused" >:: test_non_v3_target_is_refused;
         "a purpose can be declared alone" >:: test_declare_purpose_alone;
         "a declared purpose retains its source-map site"
         >:: test_declare_purpose_alone_source_map;
         "purpose precedence agrees across routes"
         >:: test_purpose_precedence_agrees;
         "spending TxOutRef txid is bound" >:: test_spending_ref_is_bound;
         "spending TxOutRef index is bound" >:: test_spending_ref_index_is_bound;
         "bound validity starts strictly after"
         >:: test_validity_starts_after_bound_is_strict;
         "minting CurrencySymbol is bound" >:: test_minting_policy_is_bound;
         "bound-to-bound equality" >:: test_bound_to_bound_equality;
         "bound integer equals a literal" >:: test_bound_int_equals_literal;
         "bound integer inclusive arbitrary-precision range"
         >:: test_bound_int_inclusive_range_z;
         "signer_present is unbounded first-match"
         >:: test_signer_present_unbounded_first_match;
         "paid-to omitted MAX is unbounded; author MAX still overflows"
         >:: test_paid_unbounded_and_author_max;
         "minting optional bound has no teaching ceiling"
         >:: test_minting_optional_bound;
         "constructor redeemer dispatch checks tags and arities"
         >:: test_constr_dispatch_tags_and_arities;
         "constructor redeemer dispatch validates its branch table"
         >:: test_constr_dispatch_validation;
         "constructor redeemer dispatch honors its declared purpose"
         >:: test_constr_dispatch_declared_purpose;
         "spending datum guard checks exact tag and arity"
         >:: test_exact_spending_datum_shape;
         "spending datum guard validates tag and arity"
         >:: test_exact_spending_datum_shape_validation;
         "paid-to operands follow the datum"
         >:: test_bound_paid_operands_follow_datum;
         "sha2-256 comparison follows the datum"
         >:: test_bound_hash_follows_datum;
         "decoded datum scope validates its declaration"
         >:: test_decoded_datum_scope_validation;
         "decoded context composes datum-bound policy operands"
         >:: test_decoded_datum_bound_vesting;
         "shared checked wrapper rejects a free callback name"
         >:: test_shared_checked_free_leaf_collision;
         "shared checked wrapper rejects a shadowed callback name"
         >:: test_shared_checked_shadowed_leaf_collision;
         "shared checked wrapper keeps bindings and evidence"
         >:: test_shared_checked_binding_and_evidence;
         "shared checked/context nest rejects a foreign datum handle"
         >:: test_shared_checked_in_context_rejects_foreign_datum;
         "shared checked/context nest projects its own datum"
         >:: test_shared_checked_in_context_projects;
         "shared unchecked wrapper rejects a free callback name"
         >:: test_shared_unchecked_free_leaf_collision;
         "shared unchecked wrapper rejects a shadowed callback name"
         >:: test_shared_unchecked_shadowed_leaf_collision;
         "shared unchecked wrapper keeps bindings and evidence"
         >:: test_shared_unchecked_binding_and_evidence ]

let () = run_test_tt_main suite
