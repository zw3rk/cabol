open OUnit2
open Cabol_cardalog
module Reader = Cabol_backend.Source_map_v3_reader

let source =
  ":- plutus(v3).\n:- context(Ctx).\n\n\
   script(Ctx, spending(_Ref, just(D))),\n\
   datum(D, vesting_datum(Beneficiary, Deadline)),\n\
   tx(Ctx, Tx),\n\
   signatories(Tx, Signers), member(Beneficiary, Signers),\n\
   validity_from(Tx, From), From >= Deadline.\n:- residual_sc.\n"

let test_narrowing_occurrences _ =
  let input = Filename.temp_file "b05-origins-" ".clog" in
  Fun.protect ~finally:(fun () -> Sys.remove input) (fun () ->
    Out_channel.with_open_bin input (fun ch -> output_string ch source);
    let output = input ^ ".retained.uplc" in
    let compile () =
      match Cardalog_tooling.compile_public_structured
        ~input_file:input ~output_file:output with
      | Ok artifact -> artifact
      | Error e -> assert_failure (Cardalog_tooling.format_compile_failure e)
    in
    let artifact = compile () in
    assert_equal ~msg:"repeated compilation retains every byte" artifact (compile ());
    let json = Yojson.Safe.from_string artifact.source_map in
    assert_equal (Some (`String output))
      (match json with `Assoc fields -> List.assoc_opt "file" fields | _ -> None);
    let decoded = match Reader.validate_generated_text
      ~empty_policy:Reader.Require_nonempty ~generated_text:artifact.uplc_text
      artifact.source_map with
      | Ok decoded -> decoded
      | Error e -> assert_failure (Reader.error_to_string e)
    in
    let points = decoded.named_mappings |> List.filter_map
      (fun (m : Reader.named_mapping) -> if m.name = "Ctx" then
         Some (m.source, m.original_line, m.original_column) else None)
      |> List.sort_uniq compare in
    (* The declaration and the script use are actual Ctx tokens in the
       original source; the tx use shares the script's decode (see the note
       above origin_sequence). Datum, member and validity goals do not contain
       a Ctx occurrence. *)
    assert_equal ~msg:"declaration and script use remain distinct; tx shares the script decode"
      ~printer:(fun xs -> String.concat "; " (List.map
        (fun (f,l,c) -> Printf.sprintf "%s:%d:%d" f l c) xs))
      [input,1,11; input,3,7] points)

let test_no_map_compatibility _ =
  let outcome = Surface.compile source in
  match outcome.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "source-free narrowing must compile"
  | Some artifact -> assert_equal None artifact.source_map_v3

let test_narrowing_optimization_levels _ =
  let filename = "b05-levels.clog" in
  List.iter (fun optimization ->
    let config = { (Cabol_backend.Backend_config.default ()) with
      optimization; emit_source_map = true } in
    let outcome = Surface.compile ~name:filename ~config source in
    match outcome.Cabol_backend.Compile.artifacts with
    | None -> assert_failure "mapped narrowing must compile"
    | Some artifact ->
        assert_equal optimization artifact.effective_optimization;
        let map = match artifact.source_map_v3 with
          | Some map -> map | None -> assert_failure "explicit map request was ignored" in
        let decoded = match Reader.decode ~empty_policy:Reader.Require_nonempty map with
          | Ok d -> d | Error e -> assert_failure (Reader.error_to_string e) in
        let points = decoded.named_mappings |> List.filter_map
          (fun (m : Reader.named_mapping) -> if m.name = "Ctx" then
             Some (m.source, m.original_line, m.original_column) else None)
          |> List.sort_uniq compare in
        assert_equal ~msg:"all levels retain exactly the declaration and script Ctx tokens"
          [filename,1,11; filename,3,7] points)
    Cabol_common.Optimization_level.[O0; O1; O2; O3]

let test_fc03_signatory_origin _ =
  let plan = match Fc03_live_plan.build () with
    | Ok p -> p | Error e -> assert_failure (Fc03_live_plan.format_error e) in
  let compiled = match Fc03_live_cps.compile plan with
    | Ok c -> c | Error e -> assert_failure (Fc03_live_cps.format_error e) in
  let map = (Fc03_live_cps.artifacts compiled).source_map in
  let decoded = match Reader.decode ~empty_policy:Reader.Require_nonempty map with
    | Ok d -> d | Error e -> assert_failure (Reader.error_to_string e) in
  let span = plan.spans.signatory_goal in
  assert_bool "FC03 signatory goal owns its generated context use"
    (List.exists (fun (m : Reader.named_mapping) ->
      m.name = "ctx" && m.source = plan.filename
      && m.original_line = span.start_pos.line - 1
      && m.original_column = span.start_pos.column - 1) decoded.named_mappings)

(* R2: move one parsed occurrence without changing the program. Compare every
   emitted Ctx mapping in order, including repeated projections, so a sibling
   occurrence cannot acquire another occurrence's span unnoticed. *)
let tx_after_datum =
  ":- plutus(v3).\n:- context(Ctx).\n\n\
   script(Ctx, spending(_Ref, just(D))),\n\
   datum(D, vesting_datum(Beneficiary, Deadline)), tx(Ctx, Tx),\n\
   signatories(Tx, Signers), member(Beneficiary, Signers),\n\
   validity_from(Tx, From), From >= Deadline.\n:- residual_sc.\n"

let all_goals_one_line =
  ":- plutus(v3).\n:- context(Ctx).\n\n\
   script(Ctx, spending(_Ref, just(D))), datum(D, vesting_datum(Beneficiary, Deadline)), tx(Ctx, Tx), signatories(Tx, Signers), member(Beneficiary, Signers), validity_from(Tx, From), From >= Deadline.\n:- residual_sc.\n"

let layouts = [source, (5, 3); tx_after_datum, (4, 51);
               all_goals_one_line, (3, 89)]

(* Since cardalog-fc01-context-once (user decision 2026-10-19: update this test
   rather than add code only for the map) the vesting narrowing decodes
   ScriptContext once, inside the script goal's checked datum envelope, and the
   tx(Ctx, Tx) goal's TxInfo projection reuses that shared decode. The tx
   occurrence therefore owns no separate emitted Ctx use: the map attributes
   the shared decode to the script occurrence. The assertions below pin that
   exact attribution, so a change in either direction is noticed. *)
let origin_sequence ~filename ~output ~text ~map ~tx_point =
  let json = Yojson.Safe.from_string map in
  assert_equal (Some (`String output))
    (match json with `Assoc fields -> List.assoc_opt "file" fields | _ -> None);
  let decoded = match Reader.validate_generated_text
    ~empty_policy:Reader.Require_nonempty ~generated_text:text map with
    | Ok d -> d | Error e -> assert_failure (Reader.error_to_string e) in
  let uses = List.filter (fun (m : Reader.named_mapping) -> m.name = "Ctx")
    decoded.named_mappings in
  let roles = List.map (fun (m : Reader.named_mapping) ->
    assert_equal ~msg:"each use retains the actual input filename" filename m.source;
    let point = m.original_line, m.original_column in
    if point = (1, 11) then `Declaration
    else if point = (3, 7) then `Script
    else if point = tx_point then `Tx
    else assert_failure (Printf.sprintf "unexpected Ctx owner %d:%d"
                           m.original_line m.original_column)) uses in
  List.iter (fun role -> assert_bool "each owning occurrence owns emitted uses"
    (List.mem role roles)) [`Declaration; `Script];
  assert_bool "repeated projections retain their owner"
    (List.length (List.filter ((=) `Script) roles) >= 2);
  assert_bool "the tx occurrence shares the script decode and owns no Ctx use"
    (not (List.mem `Tx roles));
  roles

let test_same_line_public _ =
  let input = Filename.temp_file "b05-r2-public-" ".clog" in
  Fun.protect ~finally:(fun () -> Sys.remove input) (fun () ->
    let output = input ^ ".exact.uplc" in
    let results = List.map (fun (source, tx_point) ->
      Out_channel.with_open_bin input (fun ch -> output_string ch source);
      let compile () = match Cardalog_tooling.compile_public_structured
        ~input_file:input ~output_file:output with
        | Ok a -> a
        | Error e -> assert_failure (Cardalog_tooling.format_compile_failure e) in
      let a = compile () in
      assert_equal ~msg:"public repeated compilation is byte-identical" a (compile ());
      a.uplc_text, origin_sequence ~filename:input ~output ~text:a.uplc_text
        ~map:a.source_map ~tx_point) layouts in
    List.iter (assert_equal ~msg:"moving tx preserves every sibling use and UPLC"
      (List.hd results)) (List.tl results))

let test_same_line_levels _ =
  List.iter (fun optimization ->
    let config = { (Cabol_backend.Backend_config.default ()) with
      optimization; emit_source_map = true } in
    let filename = "b05-r2-exact.clog" in
    let results = List.map (fun (source, tx_point) ->
      let compile () = match (Surface.compile ~name:filename ~config source).artifacts with
        | Some a -> a | None -> assert_failure "same-line narrowing must compile" in
      let a = compile () in
      assert_equal optimization a.effective_optimization;
      assert_equal ~msg:"mapped compile has deterministic complete artifacts" a (compile ());
      let map = match a.source_map_v3 with Some m -> m
        | None -> assert_failure "mapped compilation omitted the map" in
      a.uplc_text, origin_sequence ~filename ~output:(filename ^ ".uplc")
        ~text:a.uplc_text ~map ~tx_point) layouts in
    List.iter (assert_equal ~msg:"every generated use keeps its occurrence at this level"
      (List.hd results)) (List.tl results))
    Cabol_common.Optimization_level.[O0; O1; O2; O3]

let test_same_line_raw _ =
  let results = List.map (fun (source, _) ->
    let lines = String.split_on_char '\n' source
      |> List.mapi (fun i line -> i + 1, line) in
    let p = match Residual_sc_narrowing.parse lines with
      | Ok p -> p | Error (m, _) -> assert_failure m in
    let raw = Residual_sc_narrowing.compile p in
    assert_equal ~msg:"raw parsed compile keeps the legacy source-free path"
      raw (Surface.compile source);
    match raw.artifacts with
    | Some a -> assert_equal None a.source_map_v3; a.uplc_text
    | None -> assert_failure "raw narrowing must compile") layouts in
  List.iter (assert_equal ~msg:"raw program bytes do not depend on goal layout"
    (List.hd results)) (List.tl results)

(* The backend deliberately raises unmapped residuals to O3. The frontend
   must still preserve the requested level for the force diagnostic. *)
let test_unmapped_request optimization _ =
  let module B = Cabol_backend in
  let module O = Cabol_common.Optimization_level in
  let config = { (B.Backend_config.default ()) with
    optimization; emit_source_map = false } in
  let compile () = Surface.compile ~name:"request.clog" ~config source in
  let outcome = compile () in
  let artifact = match outcome.B.Compile.artifacts with
    | Some a -> a | None -> assert_failure "unmapped request must compile" in
  assert_equal O.O3 artifact.effective_optimization;
  assert_equal None artifact.source_map_v3;
  let force = List.filter (fun (d : B.Diagnostic.t) ->
    d.code = "BE-OPT-FORCE") outcome.diagnostics in
  let expected = if optimization = O.O3 then [] else
    [B.Diagnostic.Info, B.Diagnostic.Backend,
     Printf.sprintf
       "residual artifact without source map forces optimization O3 (requested %s): constant residuals fold only at O3+, and O3 rewrites bindings a source map refers to — mapped routes are exempt"
       (O.to_string optimization)] in
  assert_equal ~msg:"force diagnostic names the actual request"
    ~printer:(fun xs -> String.concat "; " (List.map (fun (_,_,m) -> m) xs))
    expected (List.map (fun (d : B.Diagnostic.t) ->
      d.severity, d.origin, d.message) force);
  let absent = Surface.compile source in
  assert_equal ~msg:"request fidelity preserves the raw artifact"
    absent.artifacts outcome.artifacts;
  let mapped_config = { config with emit_source_map = true } in
  let mapped () = Surface.compile ~name:"request.clog" ~config:mapped_config source in
  let before = mapped () in
  (match before.artifacts with
   | None -> assert_failure "mapped control must compile"
   | Some a ->
       assert_equal optimization a.effective_optimization;
       assert_bool "mapped control retains its map" (Option.is_some a.source_map_v3));
  assert_equal ~msg:"mapped call cannot alter a later unmapped request"
    outcome (compile ());
  assert_equal ~msg:"unmapped call cannot alter a later mapped request"
    before (mapped ());
  assert_equal ~msg:"explicit config cannot leak into absent defaults"
    absent (Surface.compile source)

(* Request forwarding repairs only the Residual force diagnostic. Fixture
   mode must keep its prior O3 artifact even with an explicit no-map config. *)
let test_fixture_request_preservation optimization _ =
  let module B = Cabol_backend in
  let module O = Cabol_common.Optimization_level in
  let fixture_source = "mode(fixture_residual).\n" ^ source in
  let residual_source = source ^ "mode(residual).\n" in
  let config = { (B.Backend_config.default ()) with
    optimization; emit_source_map = false } in
  let baseline = Surface.compile fixture_source in
  (match baseline.B.Compile.artifacts with
   | None -> assert_failure "fixture baseline must compile"
   | Some artifact ->
       assert_equal O.O3 artifact.effective_optimization;
       assert_equal (Some B.Backend_artifacts.Fixture_residual) artifact.residual_mode;
       assert_equal None artifact.source_map_v3);
  let fixture () = Surface.compile ~config fixture_source in
  assert_equal ~msg:"fixture mode preserves complete baseline artifacts and diagnostics"
    baseline (fixture ());
  let implicit_residual = Surface.compile ~config source in
  let residual () = Surface.compile ~config residual_source in
  assert_equal ~msg:"explicit Residual retains default Residual request diagnostics"
    implicit_residual (residual ());
  let mapped_config = { config with emit_source_map = true } in
  let mapped () = Surface.compile ~name:"fixture-request.clog"
    ~config:mapped_config fixture_source in
  let mapped_before = mapped () in
  (match mapped_before.artifacts with
   | None -> assert_failure "mapped fixture control must compile"
   | Some artifact ->
       assert_equal optimization artifact.effective_optimization;
       assert_equal (Some B.Backend_artifacts.Fixture_residual) artifact.residual_mode;
       assert_bool "mapped fixture control retains its map"
         (Option.is_some artifact.source_map_v3));
  assert_equal ~msg:"mapped fixture and Residual calls cannot change the unmapped fixture"
    baseline (fixture ());
  assert_equal ~msg:"fixture calls cannot change explicit Residual request fidelity"
    implicit_residual (residual ());
  assert_equal ~msg:"interleaved modes cannot change the mapped fixture"
    mapped_before (mapped ());
  assert_equal ~msg:"explicit modes do not leak into absent defaults"
    baseline (Surface.compile fixture_source)

let () = run_test_tt_main ("B05 node origins" >::: [
  "fixture O0 request preservation" >:: test_fixture_request_preservation Cabol_common.Optimization_level.O0;
  "fixture O1 request preservation" >:: test_fixture_request_preservation Cabol_common.Optimization_level.O1;
  "fixture O2 request preservation" >:: test_fixture_request_preservation Cabol_common.Optimization_level.O2;
  "fixture O3 request preservation" >:: test_fixture_request_preservation Cabol_common.Optimization_level.O3;
  "unmapped O0 request" >:: test_unmapped_request Cabol_common.Optimization_level.O0;
  "unmapped O1 request" >:: test_unmapped_request Cabol_common.Optimization_level.O1;
  "unmapped O2 request" >:: test_unmapped_request Cabol_common.Optimization_level.O2;
  "unmapped O3 request" >:: test_unmapped_request Cabol_common.Optimization_level.O3;
  "R2 same-line public occurrence ownership" >:: test_same_line_public;
  "R2 same-line ownership through O0-O3" >:: test_same_line_levels;
  "R2 same-line raw compatibility" >:: test_same_line_raw;
  "parsed declaration and nested uses" >:: test_narrowing_occurrences;
  "parsed origins through O0-O3" >:: test_narrowing_optimization_levels;
  "FC03 actual signatory goal" >:: test_fc03_signatory_origin;
  "source-free no-map compatibility" >:: test_no_map_compatibility])
