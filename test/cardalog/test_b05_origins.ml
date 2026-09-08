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
    (* These are the three actual Ctx tokens in the original source. Datum,
       member and validity goals do not contain a Ctx occurrence. *)
    assert_equal ~msg:"declaration, script use, and tx use remain distinct"
      ~printer:(fun xs -> String.concat "; " (List.map
        (fun (f,l,c) -> Printf.sprintf "%s:%d:%d" f l c) xs))
      [input,1,11; input,3,7; input,5,3] points)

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
        assert_equal ~msg:"all levels retain exactly the three original Ctx tokens"
          [filename,1,11; filename,3,7; filename,5,3] points)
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

let () = run_test_tt_main ("B05 node origins" >::: [
  "parsed declaration and nested uses" >:: test_narrowing_occurrences;
  "parsed origins through O0-O3" >:: test_narrowing_optimization_levels;
  "FC03 actual signatory goal" >:: test_fc03_signatory_origin;
  "source-free no-map compatibility" >:: test_no_map_compatibility])
