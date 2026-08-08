open OUnit2

open Cabol_backend
open Cabol_cps

module F = Residual_sc_fragment
module C = Cps_ast
module U = Cabol_uplc.Uplc_ast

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

let compile fragment locs = Compile.compile_from_cps (config ()) (make_input fragment locs)

let data_i n = U.I (Z.of_int n)
let data_b s = U.B (Bytes.of_string s)
let data_list xs = U.DataList xs
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let contains ~needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec at i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else at (i + 1)
  in
  n = 0 || at 0

let option_map ~default ~f = function None -> default | Some x -> f x

let context ~outputs ~signatories ~lower =
  let empty = data_list [] in
  let valid = Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower () in
  let txinfo =
    data_constr 0
      [ empty; empty; data_list outputs; data_i 0; empty; empty; empty; valid;
        data_list (List.map data_b signatories); empty; empty; empty; empty;
        empty; empty; empty ]
  in
  data_constr 0 [ txinfo; data_i 0; data_constr 0 [] ]

let output ~address ~lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout ~address ~lovelace ()

let good_outputs =
  [ output ~address:"other" ~lovelace:9;
    output ~address:"ben" ~lovelace:2;
    output ~address:"ben" ~lovelace:3 ]

let assert_failure_eval arts ctx =
  let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool (Eval_reference.string_of_outcome outcome)
    (Eval_reference.is_failure outcome)

let assert_success_eval arts ctx =
  let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool (Eval_reference.string_of_outcome outcome)
    (Eval_reference.is_unit_success outcome)

let rec fold_term f acc = function
  | Cps_ast.TValue _ | TVar _ | TError _ -> acc
  | TLet (_, a, b) | TLetCont (_, _, a, b) -> fold_term f (fold_term f acc a) b
  | TApp (a, xs) -> List.fold_left (fold_term f) (fold_term f acc a) xs
  | TContApp (_, xs) -> List.fold_left (fold_term f) acc xs
  | TPrimApp (op, xs, _) -> f op (List.fold_left (fold_term f) acc xs)
  | TIf (c, a, b) -> fold_term f (fold_term f (fold_term f acc c) a) b
  | TSelect (t, _) -> fold_term f acc t
  | THalt t -> fold_term f acc t

let count_prim op term =
  fold_term (fun candidate n -> if candidate = op then n + 1 else n) 0 term

let assert_no_tselect term =
  let rec go = function
    | Cps_ast.TSelect _ -> false
    | TValue _ | TVar _ | TError _ -> true
    | TLet (_, a, b) | TLetCont (_, _, a, b) -> go a && go b
    | TApp (a, xs) -> go a && List.for_all go xs
    | TContApp (_, xs) -> List.for_all go xs
    | TPrimApp (_, xs, _) -> List.for_all go xs
    | TIf (c, a, b) -> go c && go a && go b
    | THalt t -> go t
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
    C.TLet
      ( "selected",
        C.TSelect (C.TSelect (C.TVar "ctx", "outer"), "inner"),
        C.TVar "selected" )
  in
  (match F.validate_no_fields_term nested_tselect with
  | Error e -> assert_equal "A4G-E-FIELD-SELECT" (F.error_code e)
  | Ok () -> assert_failure "nested TSelect unexpectedly accepted");
  (match F.validate_no_fields_term (F.term done_f) with
  | Ok () -> ()
  | Error e ->
      assert_failure
        ("ordinary fragment rejected: " ^ F.error_code e ^ ": "
       ^ F.error_message e));
  let common =
    (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
       ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
       ~max_outputs:8 ~loop_site:(site "l" 1) ~projection_site:(site "p" 2)
       ~filter_site:(site "f" 3) ~sum_site:(site "s" 4)
       ~threshold_site:(site "t" 5) ~overflow_site:(site "o" 6)
       ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f)
  in
  (match F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
     ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:(-1)
     ~max_outputs:8 ~loop_site:(site "l2" 1) ~projection_site:(site "p2" 2)
     ~filter_site:(site "f2" 3) ~sum_site:(site "s2" 4)
     ~threshold_site:(site "t2" 5) ~overflow_site:(site "o2" 6)
     ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f with
  | Error e -> assert_equal "A4G-E-MINIMUM" (F.error_code e)
  | Ok _ -> assert_failure "negative minimum unexpectedly accepted");
  List.iter
    (fun max_outputs ->
      match F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
        ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:0
        ~max_outputs ~loop_site:(site "l3" 1) ~projection_site:(site "p3" 2)
        ~filter_site:(site "f3" 3) ~sum_site:(site "s3" 4)
        ~threshold_site:(site "t3" 5) ~overflow_site:(site "o3" 6)
        ~reject:"reject" ~overflow_reject:"overflow" ~success:done_f with
      | Error e -> assert_equal "A4G-E-MAX-OUTPUTS" (F.error_code e)
      | Ok _ -> assert_failure "invalid max_outputs unexpectedly accepted")
    [ -1; 9; 33 ];
  assert_bool "valid bounded constructor" (match common with Ok _ -> true | Error _ -> false)

let test_duplicate_names_total _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "finish" 10)) in
  let first_collision_candidate =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx"
         ~pkh:(Bytes.of_string "ben") ~site:(site "x2d" 40)
         ~reject:"missing" ~success:done_f)
  in
  (match
     F.signer_present ~scope:sc ~context_var:"ctx"
       ~pkh:(Bytes.of_string "ben") ~site:(site "-" 41)
       ~reject:"missing" ~success:first_collision_candidate
   with
  | Ok _ -> ()
  | Error e ->
      assert_failure
        ("formerly colliding stable names rejected: " ^ F.error_code e ^ ": "
       ^ F.error_message e));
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

let test_composed_artifact_and_evaluation _ =
  let f = fragment () in
  let locs = get (F.to_source_map_locs ~output_file:"a4g-s1.uplc" f) in
  let out = compile f locs in
  let arts = match out.artifacts with Some x -> x | None ->
    assert_failure (String.concat "\n" (List.map Diagnostic.to_string out.diagnostics)) in
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  List.iter
    (fun (name, loc) ->
      assert_equal (Some loc) (List.assoc_opt name locs.loc_map))
    locs.use_locs;
  assert_no_tselect (F.term f);
  assert_bool "source map is non-empty"
    (option_map arts.source_map_v3 ~default:false
       ~f:(fun s -> String.length s > 0));
  assert_bool "map names real source"
    (option_map arts.source_map_v3 ~default:false
       ~f:(fun s -> contains ~needle:source_file s));
  assert_bool "map contains generated A4g name"
    (option_map arts.source_map_v3 ~default:false
       ~f:(fun s -> contains ~needle:"a4g_" s));
  assert_bool "map mappings are non-empty"
    (option_map arts.source_map_v3 ~default:false
       ~f:(fun s -> not (contains ~needle:"\"mappings\": \"\"" s)));
  let pretty_size = String.length arts.uplc_text in
  let compact_size =
    option_map arts.uplc_compact_text ~default:0 ~f:String.length
  in
  let map_size = option_map arts.source_map_v3 ~default:0 ~f:String.length in
  Printf.printf "A4g-S1 sizes: pretty=%d compact=%d map=%d\n%!"
    pretty_size compact_size map_size;
  assert_bool "pretty artifact stays below the A4g-S1 ceiling"
    (pretty_size < 7_000_000);
  assert_bool "compact artifact stays below the A4g-S1 ceiling"
    (compact_size < 2_500_000);
  assert_bool "source map stays below the A4g-S1 ceiling"
    (map_size < 500_000);
  assert_failure_eval arts (context ~outputs:[] ~signatories:[ "ben" ] ~lower:100);
  assert_success_eval arts
    (context ~outputs:good_outputs ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts (context ~outputs:[ output ~address:"other" ~lovelace:10 ] ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts (context ~outputs:[ output ~address:"ben" ~lovelace:4 ] ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts (context ~outputs:good_outputs ~signatories:[ "other" ] ~lower:100);
  assert_failure_eval arts (context ~outputs:good_outputs ~signatories:[ "ben" ] ~lower:99);
  assert_bool "context decode" (count_prim C.PUnConstrData (F.term f) > 0);
  assert_bool "outputs decode" (count_prim C.PUnListData (F.term f) > 0);
  assert_bool "byte equality" (count_prim C.PEqualsByteString (F.term f) > 0);
  assert_bool "conditional add" (count_prim C.PAdd (F.term f) > 0);
  assert_bool "final less-than-or-equal" (count_prim C.PLte (F.term f) > 0);
  assert_bool "signer walk" (count_prim C.PNullList (F.term f) > 1);
  let empty_f = fragment ~minimum:0 () in
  let empty_locs =
    get (F.to_source_map_locs ~output_file:"a4g-s1-empty.uplc" empty_f)
  in
  let empty_out = compile empty_f empty_locs in
  let empty_arts =
    match empty_out.artifacts with
    | Some x -> x
    | None ->
        assert_failure
          (String.concat "\n"
             (List.map Diagnostic.to_string empty_out.diagnostics))
  in
  assert_success_eval empty_arts
    (context ~outputs:[] ~signatories:[ "ben" ] ~lower:100)

let test_bounded_shape_and_overflow _ =
  let f = fragment ~max_outputs:8 () in
  let paid_only =
    let sc = scope () in
    let done_f = get (F.unit_success ~scope:sc ~site:(site "done-only" 60)) in
    get
      (F.bounded_value_paid_to_at_least ~scope:sc ~context_var:"ctx"
         ~beneficiary_credential:(Bytes.of_string "ben") ~minimum:1
         ~max_outputs:8 ~loop_site:(site "loop-only" 61)
         ~projection_site:(site "projection-only" 62)
         ~filter_site:(site "filter-only" 63) ~sum_site:(site "sum-only" 64)
         ~threshold_site:(site "threshold-only" 65)
         ~overflow_site:(site "overflow-only" 66) ~reject:"reject"
         ~overflow_reject:"overflow" ~success:done_f)
  in
  assert_equal 9 (count_prim C.PNullList (F.term paid_only));
  assert_equal 18 (count_prim C.PUnConstrData (F.term paid_only));
  let locs = get (F.to_source_map_locs ~output_file:"shape.uplc" f) in
  let out = compile f locs in
  let arts = match out.artifacts with Some x -> x | None -> assert_failure "shape compile" in
  let first_eight = List.init 8 (fun _ -> output ~address:"ben" ~lovelace:1) in
  let ninth_malformed = U.I (Z.of_int 99) in
  assert_bool "overflow sentinel is attributed to line 25"
    (List.exists
       (fun (_, loc) -> loc.Cabol_common.Ast.line_start = 25) locs.use_locs);
  List.iter
    (fun (name, loc) ->
      assert_equal (Some loc) (List.assoc_opt name locs.loc_map))
    locs.use_locs;
  assert_success_eval arts
    (context ~outputs:first_eight ~signatories:[ "ben" ] ~lower:100);
  assert_failure_eval arts
    (context ~outputs:(first_eight @ [ ninth_malformed ])
       ~signatories:[ "ben" ] ~lower:100)

let test_attribution_and_determinism _ =
  let a = fragment () and b = fragment () in
  let la = get (F.to_source_map_locs ~output_file:"same.uplc" a) in
  let lb = get (F.to_source_map_locs ~output_file:"same.uplc" b) in
  assert_equal (Cps_pp.term_to_string (F.term a)) (Cps_pp.term_to_string (F.term b));
  assert_equal la.loc_map lb.loc_map;
  assert_equal la.use_locs lb.use_locs;
  assert_equal la.use_site_names lb.use_site_names;
  assert_equal la.output_file lb.output_file;
  List.iter
    (fun name ->
      match List.assoc_opt name la.loc_map with
      | Some l -> assert_equal source_file l.filename
      | None -> assert_failure ("missing source-map name " ^ name))
    [ "finish"; "signer"; "validity"; "paid-loop"; "paid-projection";
      "paid-filter"; "paid-sum"; "paid-threshold"; "paid-overflow" ];
  let aa = compile a la and bb = compile b lb in
  match (aa.artifacts, bb.artifacts) with
  | Some x, Some y ->
      assert_equal x.uplc_text y.uplc_text;
      assert_equal x.uplc_compact_text y.uplc_compact_text;
      assert_equal x.source_map_v3 y.source_map_v3;
      assert_equal x.build_fingerprint y.build_fingerprint
  | _ -> assert_failure "identical fragments did not compile identically"

let suite =
  "residual_sc_fragment"
  >::: [ "validation is total" >:: test_validation_total;
         "duplicate names are total" >:: test_duplicate_names_total;
         "composed artifact and evaluation" >:: test_composed_artifact_and_evaluation;
         "bounded shape and overflow" >:: test_bounded_shape_and_overflow;
         "attribution and determinism" >:: test_attribution_and_determinism ]

let () = run_test_tt_main suite
