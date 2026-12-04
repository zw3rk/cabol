open OUnit2
open Cabol_backend
module C = Cabol_cps.Cps_ast
module A = Cabol_common.Ast

let origin : A.loc =
  {filename="snapshot.cabol"; line_start=8; line_end=8; col_start=3; col_end=9}
let body = C.TLocated (origin,
    C.TLet ("retained", C.TVar "ctx", C.THalt (C.TVar "retained")))

let compile ?(emit=true) ?(sources=["snapshot.cabol"]) ?locs term =
  let program : C.program = {name="snapshot"; params=["ctx"]; body=term; var_encodings=[]} in
  let input : Backend_input.t =
    {program; source_files=List.map (fun path -> {Backend_input.path; content=None}) sources;
     field_strategy=Backend_input.No_fields; language_id="test"; language_version="1";
     purpose=None; source_map_locs=locs} in
  let config = { (Backend_config.default ()) with
    optimization=Cabol_common.Optimization_level.O0; emit_source_map=emit } in
  match (Compile.compile_from_cps config input).artifacts with
  | Some artifacts -> artifacts
  | None -> assert_failure "snapshot compiler must produce artifacts"

let decode artifacts =
  match artifacts.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "requested source map missing"
  | Some json -> match Source_map_v3_reader.decode json with
      | Ok decoded -> decoded
      | Error err -> assert_failure (Source_map_v3_reader.error_to_string err)

let test_derived _ =
  let map = decode (compile body) in
  assert_bool "qualified located binding produces named facts"
    (List.exists (fun (m : Source_map_v3_reader.named_mapping) ->
       m.name="retained" && m.source=origin.filename &&
       m.original_line=7 && m.original_column=3) map.named_mappings)

let test_unqualified _ =
  List.iter (fun sources ->
    let map = decode (compile ~sources body) in
    assert_equal 0 map.stats.located_segment_count)
    [[]; [""]; ["different.cabol"]];
  assert_equal 0 (decode (compile (C.strip_locations body))).stats.located_segment_count;
  assert_equal None (compile ~emit:false body).source_map_v3

let test_explicit _ =
  let explicit = {origin with line_start=3; line_end=3; col_start=5; col_end=8} in
  let locs : Backend_input.source_map_locs =
    {loc_map=["retained",explicit]; use_locs=[]; use_site_names=[]; output_file="chosen.uplc"} in
  let artifacts = compile ~locs body in
  let map = decode artifacts in
  assert_bool "explicit binding location wins over derived binding"
    (List.exists (fun (m : Source_map_v3_reader.named_mapping) ->
       m.name="retained" && m.original_line=2 && m.original_column=5) map.named_mappings);
  assert_bool "output path remains authoritative"
    (let json = Option.get artifacts.source_map_v3 in
     try ignore (Str.search_forward (Str.regexp_string "chosen.uplc") json 0); true
     with Not_found -> false)

let () = run_test_tt_main ("CPS map snapshots" >::: [
  "qualified derived binding" >:: test_derived;
  "unqualified raw and disabled states" >:: test_unqualified;
  "explicit binding and output authority" >:: test_explicit;
])
