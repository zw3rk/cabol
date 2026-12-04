(** reg_M14 — 2026-09-12 review M14.

    Original repro: [generate] ignored [input_file] entirely, an unknown
    source filename silently mapped to source index 0 (misattributing
    the mapping), and the unused [mappings_to_segments] hardcoded
    source index 0.

    + the JSON names the generated file, lists real sources, and falls
      back to the input file when no mapping carries a filename;
    − a mapping referencing an unknown source fails loudly instead of
      being misattributed to index 0;
    R the sourcemap contract pinned over the original repro shapes.
      (The dead [mappings_to_segments] is gone — build-level assertion:
      the module no longer compiles if it is referenced.) *)

open OUnit2

let loc file line col : Cabol_common.Ast.loc =
  { Cabol_common.Ast.filename = file; line_start = line; line_end = line;
    col_start = col; col_end = col + 3 }

let mapping file line col gen_col =
  { Cabol_uplc.Position_tracker.source_loc = loc file line col;
    Cabol_uplc.Position_tracker.generated_pos =
      { Cabol_uplc.Position_tracker.line = 1; Cabol_uplc.Position_tracker.column = gen_col };
    Cabol_uplc.Position_tracker.name = None }

let dummy_mapping gen_col =
  { Cabol_uplc.Position_tracker.source_loc = Cabol_common.Ast.dummy_loc;
    Cabol_uplc.Position_tracker.generated_pos =
      { Cabol_uplc.Position_tracker.line = 1; Cabol_uplc.Position_tracker.column = gen_col };
    Cabol_uplc.Position_tracker.name = None }

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let test_sources_list_real_file _ =
  let json =
    Cabol_uplc.Source_map_v3_writer.generate
      ~input_file:"contract.cabol" ~output_file:"contract.uplc"
      ~mappings:[ mapping "contract.cabol" 3 0 0; mapping "contract.cabol" 5 2 8 ]
  in
  assert_bool "sources must list the real file"
    (contains json "\"contract.cabol\"");
  assert_bool "file field names the generated file"
    (contains json "\"file\": \"contract.uplc\"")

let test_dummy_only_falls_back_to_input _ =
  let json =
    Cabol_uplc.Source_map_v3_writer.generate
      ~input_file:"origin.cabol" ~output_file:"out.uplc"
      ~mappings:[ dummy_mapping 0; dummy_mapping 4 ]
  in
  assert_bool
    "with no real source locs, the input file must still provide provenance"
    (contains json "\"origin.cabol\"")

let test_multi_source_attribution _ =
  (* The Not_found -> 0 misattribution could not fire through [generate]
     (sources derive from the mappings), so the observable contract is
     correct attribution: every referenced file is listed, and the
     defensive invalid_arg (replacing the old silent fallback) guards
     the internal invariant. *)
  let json =
    Cabol_uplc.Source_map_v3_writer.generate
      ~input_file:"contract.cabol" ~output_file:"contract.uplc"
      ~mappings:
        [ mapping "a.cabol" 3 0 0; mapping "b.cabol" 4 0 6 ]
  in
  assert_bool "first source listed" (contains json "\"a.cabol\"");
  assert_bool "second source listed" (contains json "\"b.cabol\"")

let () =
  run_test_tt_main
    ("reg-m14-sourcemap-provenance"
    >::: [
           "sources list the real file" >:: test_sources_list_real_file;
           "dummy-only mappings fall back to input file"
           >:: test_dummy_only_falls_back_to_input;
           "multi-source attribution is correct"
           >:: test_multi_source_attribution;
         ])
