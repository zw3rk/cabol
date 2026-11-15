open OUnit2
open Cabol_backend
module F = Residual_sc_fragment
module C = Cabol_cps.Cps_ast
module A = Cabol_common.Ast
module U = Cabol_uplc.Uplc_ast

let get = function Ok x -> x | Error e -> assert_failure (F.error_message e)
let file = "paid-phases.cabol"
let loc n : A.loc =
  { filename = file; line_start = n; line_end = n; col_start = n; col_end = n + 4 }
let phases = ["loop"; "projection"; "filter"; "sum"; "threshold"; "overflow"]
let phase_line p = List.assoc p (List.mapi (fun i p -> p, 10 + i) phases)
let site ?(prefix="") coords p : F.site =
  { stable_name = prefix ^ p; loc = coords p }
let distinct p = loc (phase_line p)
let collapsed _ = loc 14
let kinds = ["constant"; "bound"; "constant-context"; "bound-context"]
let scope = get (F.make_scope "paid-phases")
let build ?(prefix="") ?(max_outputs=Some 2) ?success kind coords =
  let at = site ~prefix coords in
  let success = match success with Some s -> s | None ->
    get (F.unit_success ~scope ~site:(site ~prefix (fun _ -> loc 90) "success")) in
  let apply_cap cap make = make ?max_outputs:cap ~loop_site:(at "loop")
      ~projection_site:(at "projection") ~filter_site:(at "filter")
      ~sum_site:(at "sum") ~threshold_site:(at "threshold")
      ~overflow_site:(at "overflow") ~reject:"underpaid"
      ~overflow_reject:"overflow" ~success in
  let apply make = apply_cap max_outputs make in
  let apply_z make = apply_cap (Option.map Z.of_int max_outputs) make in
  let constant make = make ~beneficiary_credential:(Bytes.of_string "beneficiary") ~minimum:7 in
  let bound make = make ~beneficiary_var:"beneficiary" ~minimum_var:"minimum" in
  get (match kind with
    | "constant" -> apply (constant (F.bounded_value_paid_to_at_least ~scope ~context_var:"ctx"))
    | "bound" -> apply (bound (F.bounded_value_paid_to_at_least_bound ?fail_term:None ?ti_fields_var:None ~scope ~context_var:"ctx"))
    | _ -> F.with_decoded_context ~purpose:F.Guard_spending ~scope ~context_var:"ctx"
        ~decoder_use_site:(site ~prefix (fun _ -> loc 80) "decoder")
        ~stable_projection_site:None ~reject:"context" ~body:(fun context ->
          if kind = "constant-context" then
            apply_z (constant (F.bounded_value_paid_to_at_least_in_context ~context))
          else apply_z (bound (F.bounded_value_paid_to_at_least_bound_in_context ~context))))

(* Read exact construction origins; never recover them from the declaration table. *)
let nodes term =
  let rec walk inherited term = match term with
    | C.TLocated (l, t) -> walk (Some l) t
    | t -> (inherited, t) :: (match t with
      | C.TLet (_, a, b) | C.TLetCont (_, _, a, b) -> walk inherited a @ walk inherited b
      | C.TApp (f, args) -> walk inherited f @ List.concat_map (walk inherited) args
      | C.TContApp (_, args) | C.TPrimApp (_, args, _) -> List.concat_map (walk inherited) args
      | C.TIf (a, b, c) -> walk inherited a @ walk inherited b @ walk inherited c
      | C.THalt t | C.TSelect (t, _) -> walk inherited t
      | _ -> [])
  in walk None term
let encode s = String.to_seq s |> List.of_seq
  |> List.map (fun c -> Printf.sprintf "x%02x" (Char.code c)) |> String.concat ""
let role r name = String.ends_with ~suffix:("_" ^ encode ("paid_" ^ r) ^ "_0") name
let origin_printer = function None -> "raw" | Some (l : A.loc) ->
  Printf.sprintf "%s:%d:%d-%d:%d" l.filename l.line_start l.col_start l.line_end l.col_end
let expect_origin msg expected actual = assert_equal ~msg ~printer:origin_printer (Some expected) actual
let operations = [
  "loop_null_k", "loop"; "loop_tail_k", "loop"; "loop_decrement_k", "loop";
  "outputs_list_k", "projection"; "projection_head_k", "projection";
  "projection_txout_pair_k", "projection"; "projection_txout_tag_ok_k", "projection";
  "projection_addr_pair_k", "projection"; "projection_addr_tag_ok_k", "projection";
  "projection_cred_tag_k", "projection"; "projection_pkh_k", "projection";
  "cred_tag_ok_k", "filter"; "cred_script_k", "filter"; "filter_equals_k", "filter";
  "value_outer_k", "sum"; "value_sym_null_k", "sum"; "value_tn_null_k", "sum";
  "value_qty_k", "sum"; "value_inner_add_k", "sum"; "value_outer_add_k", "sum";
  "sum_add_k", "sum"; "threshold_ok", "threshold"; "overflow_bound_k", "overflow" ]
let check_cps kind coords =
  let ns = nodes (F.term (build kind coords)) in
  List.iter (fun (r, phase) ->
    let hits = List.filter_map (function
      | origin, C.TPrimApp (_, args, k) when role r k -> Some (origin, args)
      | _ -> None) ns in
    assert_bool ("operation present: " ^ r) (hits <> []);
    List.iter (fun (origin, args) ->
      expect_origin r (coords phase) origin;
      List.iter (fun arg -> expect_origin (r ^ " operand") (coords phase) (C.nearest_loc arg)) args) hits)
    operations;
  List.iter (fun (r, p) ->
    let hits = List.filter_map (function
      | origin, C.TIf (condition, _, _) ->
          (match C.strip_locations condition with
           | C.TVar n when role r n -> Some (origin, C.nearest_loc condition)
           | _ -> None)
      | _ -> None) ns in
    assert_bool ("semantic condition present: " ^ r) (hits <> []);
    List.iter (fun (origin, operand) ->
      expect_origin (r ^ " decision") (coords p) origin;
      expect_origin (r ^ " condition") (coords p) operand) hits)
    ["filter_matches", "filter"; "cred_tag_ok", "filter"; "cred_script", "filter";
     "projection_txout_tag_ok", "projection"; "projection_addr_tag_ok", "projection";
     "loop_is_nil", "loop"; "value_sym_nil", "sum"; "value_tn_nil", "sum";
     "threshold_result", "threshold"; "overflow_bound", "overflow"];
  List.iter (fun r ->
    let hits = List.filter_map (function
      | origin, C.TPrimApp (_, _, k) when role r k -> Some origin | _ -> None) ns in
    if not (String.ends_with ~suffix:"context" kind) then (
      assert_bool ("wrapped output present: " ^ r) (hits <> []);
      List.iter (expect_origin r (coords "projection")) hits)) ["outputs_data_k"]

let compile ?(sources=[file]) ?(explicit=None) level term =
  let program = Cps_builder.program ~name:"paid-phases" ~params:["ctx"; "beneficiary"; "minimum"] ~body:term () in
  let input : Backend_input.t = {program;
    source_files=List.map (fun path -> {Backend_input.path; content=None}) sources;
    field_strategy=Backend_input.No_fields; language_id="test"; language_version="1";
    purpose=None; source_map_locs=explicit} in
  let config = {(Backend_config.default ()) with optimization=level;
    emit_source_map=true; pretty=true; validate_semantics=false} in
  let outcome = Compile.compile_from_cps config input in
  match outcome.artifacts with Some a -> a | None -> assert_failure
    (String.concat "\n" (List.map Diagnostic.to_string outcome.diagnostics))
let decode a = match Source_map_v3_reader.decode (Option.get a.Backend_artifacts.source_map_v3) with
  | Ok m -> m | Error e -> assert_failure (Source_map_v3_reader.error_to_string e)
let rec strip_u = function
  | U.TLocated (_, t) -> strip_u t
  | U.Lambda (n,t) -> U.Lambda (n,strip_u t)
  | U.Apply (a,b) -> U.Apply (strip_u a,strip_u b)
  | U.Delay t -> U.Delay (strip_u t) | U.Force t -> U.Force (strip_u t)
  | U.Case (c, bs) -> U.Case (strip_u c, List.map strip_u bs)
  | t -> t
let levels = Cabol_common.Optimization_level.[O0; O1; O2; O3]
let check_maps_identity kind _ =
  let a = F.term (build kind distinct) and b = F.term (build kind collapsed) in
  assert_equal ~msg:"functional metadata stripping preserves CPS" (C.strip_locations a) (C.strip_locations b);
  List.iter (fun level ->
    let actual = compile level a and control = compile level b in
    assert_equal ~msg:"actual UPLC equality" (strip_u control.uplc_program.term) (strip_u actual.uplc_program.term);
    assert_equal ~msg:"pretty byte identity" control.uplc_text actual.uplc_text;
    assert_equal ~msg:"compact byte identity" control.uplc_compact_text actual.uplc_compact_text;
    let mappings = (decode actual).named_mappings in
    List.iter (fun (r,p) ->
      let hits = List.filter (fun (m : Source_map_v3_reader.named_mapping) -> role r m.name) mappings in
      (* lane 33 beta2 (2026-10-26): single-use redex inlined at O3; intent asserted by position/count; positions and decode counts verified unchanged against CABOL_DEBUG_UPLC_DISABLE=beta2. *)
      match r, level with
      | "projection_txout_pair", Cabol_common.Optimization_level.O3 ->
          let at_site =
            List.filter
              (fun (m : Source_map_v3_reader.named_mapping) ->
                m.source = file && m.original_line = phase_line p - 1
                && m.original_column = phase_line p)
              mappings
          in
          let expected_entries =
            match kind with "constant" | "bound" -> 24 | _ -> 26
          in
          assert_equal ~msg:(r ^ " projection site still maps at O3")
            expected_entries (List.length at_site)
      | _ ->
          assert_bool ("live map witness " ^ r) (hits <> []);
          List.iter (fun (m : Source_map_v3_reader.named_mapping) ->
            assert_equal ~msg:(r ^ " mapped source") file m.source;
            assert_equal ~msg:(r ^ " mapped line") (phase_line p - 1) m.original_line;
            assert_equal ~msg:(r ^ " mapped column") (phase_line p) m.original_column) hits)
      (* Lane 97: the filter phase's only v3-mapped value binder was the
         removed dup walk's dup_xs; the remaining filter binders are
         continuation-carried (an unmapped evidence class), so the filter
         phase no longer contributes a live map witness. *)
      ["value_tn_acc", "sum"; "loop_self", "loop";
       "projection_txout_pair", "projection"];
    (* O2/O3 inline temporary condition results. The retained accumulator and
       counter occurrences still witness threshold and overflow independently
       from their loop uses; a single declaration location cannot satisfy these sets. *)
    List.iter (fun (r, expected) ->
      let hits = List.filter (fun (m : Source_map_v3_reader.named_mapping) -> role r m.name) mappings in
      List.iter (fun (m : Source_map_v3_reader.named_mapping) ->
        assert_equal file m.source;
        assert_equal (m.original_line + 1) m.original_column) hits;
      assert_equal ~msg:(r ^ " exact retained phase set") expected
        (List.sort_uniq compare (List.map
          (fun (m : Source_map_v3_reader.named_mapping) -> m.original_line + 1) hits)))
      ["loop_remaining", [10;15];
       "loop_acc", (match level with Cabol_common.Optimization_level.O0 | O1 -> [10;12;13;14]
                                    | O2 | O3 -> [10;13;14])])
    levels
let check_raw kind _ =
  let body = F.term (build kind distinct) in
  List.iter (fun level ->
    assert_equal 0 (decode (compile ~sources:[] level body)).stats.located_segment_count;
    assert_equal 0 (decode (compile level (C.strip_locations body))).stats.located_segment_count) levels
let check_occurrences kind _ =
  let body = F.term (build kind distinct) in
  let uses = List.filter_map (function
    | l, C.TVar n when role "loop_acc" n -> Some l | _ -> None) (nodes body) in
  List.iter (fun p -> assert_bool ("same accumulator used by " ^ p)
    (List.mem (Some (distinct p)) uses)) ["loop"; "filter"; "sum"; "threshold"];
  let shifted p = let l = distinct p in {l with line_start=l.line_start+100; line_end=l.line_end+100} in
  let sibling = build ~prefix:"sibling-" "bound" shifted in
  let combined = F.term (build ~success:sibling kind distinct) in
  let beneficiary_origins = List.filter_map (function
    | l, C.TVar "beneficiary" -> Some l | _ -> None) (nodes combined) in
  assert_bool "downstream beneficiary keeps its own filter origin"
    (List.mem (Some (shifted "filter")) beneficiary_origins);
  if String.starts_with ~prefix:"bound" kind then
    assert_bool "upstream same-name beneficiary keeps its distinct filter origin"
      (List.mem (Some (distinct "filter")) beneficiary_origins);
  let declaration : Backend_input.source_map_locs =
    {loc_map=["beneficiary", loc 75]; use_locs=[]; use_site_names=[]; output_file="paid.uplc"} in
  List.iter (fun level ->
    let early = C.TLocated (loc 99, C.TVar "beneficiary") in
    let with_unused = C.TLet ("unused", early, combined) in
    let maps = (decode (compile ~explicit:(Some declaration) level with_unused)).named_mappings in
    let actual = List.filter_map (fun (m : Source_map_v3_reader.named_mapping) ->
      if m.name = "beneficiary" then Some (m.original_line + 1) else None) maps in
    (* The named map also includes the public parameter's declaration. Its
       explicit location must not replace either live operand's own origin.
       O1+ removes the unused early occurrence without shifting later uses. *)
    let live = if String.starts_with ~prefix:"bound" kind then [12;75;112] else [75;112] in
    let expected = match level with Cabol_common.Optimization_level.O0 -> List.sort compare (99 :: live)
      | O1 | O2 | O3 -> live in
    assert_equal ~printer:(fun xs -> String.concat "," (List.map string_of_int xs))
      ~msg:("same-name sibling operand map occurrences stay separate " ^ Cabol_common.Optimization_level.to_string level)
      expected (List.sort compare actual)) levels

let check_unknown kind _ =
  let unknown p = { (distinct p) with filename = "unknown-paid.cabol" } in
  check_cps kind unknown;
  let body = F.term (build kind unknown) in
  List.iter (fun level ->
    let a = compile level body in
    let b = compile level (F.term (build kind distinct)) in
    assert_equal ~msg:"unknown origins do not change pretty bytes" b.uplc_text a.uplc_text;
    assert_equal ~msg:"unknown origins do not change compact bytes" b.uplc_compact_text a.uplc_compact_text;
    List.iter (fun (m : Source_map_v3_reader.named_mapping) ->
      assert_equal ~msg:"unlisted phase filename cannot enter map sources" file m.source)
      (decode a).named_mappings) levels

(* Optional immutable baseline evidence, outside the repository. Compare the
   same test binary before/after the repair, including the unbounded walk. *)
let signatures _ = match Sys.getenv_opt "PAID_PHASE_SIGNATURES" with
  | None -> ()
  | Some path ->
      let out = open_out path in
      Fun.protect ~finally:(fun () -> close_out out) (fun () ->
        let digest x = Digest.to_hex (Digest.string x) in
        List.iter (fun kind -> List.iter (fun max_outputs ->
          let term = F.term (build ?max_outputs:(Some max_outputs) kind distinct) in
          let bound = if max_outputs = None then "unbounded" else "bounded" in
          Printf.fprintf out "%s %s CPS %s\n" kind bound
            (digest (Marshal.to_string (C.strip_locations term) []));
          List.iter (fun level -> let a = compile level term in
            Printf.fprintf out "%s %s %s pretty=%s compact=%s UPLC=%s\n" kind bound
              (Cabol_common.Optimization_level.to_string level)
              (digest a.uplc_text) (digest (Option.get a.uplc_compact_text))
              (digest (Marshal.to_string (strip_u a.uplc_program.term) []))) levels)
          [Some 2; None]) kinds)

let () = run_test_tt_main ("paid phase spans" >::: (("baseline signatures" >:: signatures) :: List.concat_map (fun kind -> [
  kind ^ " distinct CPS" >:: (fun _ -> check_cps kind distinct);
  kind ^ " same-phase CPS control" >:: (fun _ -> check_cps kind collapsed);
  kind ^ " O0-O3 maps and bytes" >:: check_maps_identity kind;
  kind ^ " unknown phase sources" >:: check_unknown kind;
  kind ^ " raw and no source" >:: check_raw kind;
  kind ^ " occurrence and sibling isolation" >:: check_occurrences kind;
]) kinds))
