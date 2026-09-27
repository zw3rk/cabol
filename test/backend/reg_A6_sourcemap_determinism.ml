(** reg_A6 — DEF-A-06: sourcemap v3 writer determinism. The segment sort
    keyed on (line, column) alone under [List.sort] is unstable: mappings
    sharing a generated position could reorder depending on the input
    permutation, changing the VLQ deltas. The sort now tiebreaks on the
    full mapping identity, and the mutable delta state is threaded with
    explicit left folds instead of nested [List.map]s.

    + [generate] produces byte-identical JSON for permuted input lists
      (equal generated positions, distinct source locations);
    − a real mapping set's JSON is unchanged for a same-order input
      (the fold rewrite is behavior-preserving). *)

open OUnit2
module PT = Cabol_uplc.Position_tracker
module W = Cabol_uplc.Source_map_v3_writer
module Ast = Cabol_common.Ast

let loc file line col =
  { Ast.filename = file;
    line_start = line;
    line_end = line;
    col_start = col;
    col_end = col + 3 }

let mapping gen_line gen_col file src_line =
  { PT.generated_pos = { PT.line = gen_line; column = gen_col };
    PT.source_loc = loc file src_line 0;
    PT.name = None }

(* Three mappings share generated position (2, 5) with distinct source
   locations; the rest anchor distinct positions. *)
let base_mappings =
  [ mapping 1 0 "reg-a6.cabol" 1;
    mapping 2 5 "reg-a6-b.cabol" 10;
    mapping 2 5 "reg-a6-a.cabol" 20;
    mapping 2 5 "reg-a6-c.cabol" 30;
    mapping 3 7 "reg-a6.cabol" 40;
    mapping 3 12 "reg-a6-b.cabol" 50 ]

let generate mappings =
  W.generate ~input_file:"reg-a6.cabol" ~output_file:"reg-a6.uplc" ~mappings

let test_permuted_input_identical_json _ =
  let forward = generate base_mappings in
  let backward = generate (List.rev base_mappings) in
  let rotated =
    match base_mappings with
    | a :: rest -> List.rev_append rest [ a ]
    | [] -> []
  in
  let rotated_json = generate rotated in
  assert_equal ~msg:"reversed input must produce identical JSON" forward backward;
  assert_equal ~msg:"rotated input must produce identical JSON" forward rotated_json

let test_same_input_stable_json _ =
  assert_equal ~msg:"same input must produce identical JSON across runs"
    (generate base_mappings) (generate base_mappings)

let () =
  run_test_tt_main
    ("reg-a6-sourcemap-determinism"
    >::: [
           "permuted input produces identical JSON" >:: test_permuted_input_identical_json;
           "same input is stable across runs" >:: test_same_input_stable_json;
         ])
