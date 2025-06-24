(** Test for enhanced source map generation *)

open Cabol_uplc
open Cabol_common

let test_compute_expression () =
  (* Create UPLC term for X + Y *)
  let term = Uplc_ast.(
    Apply (
      Apply (
        Builtin AddInteger,
        Constant (Integer (Z.of_int 10))  (* X *)
      ),
      Constant (Integer (Z.of_int 20))  (* Y *)
    )
  ) in
  
  (* Create location map *)
  let loc_map = [
    (* Operator location *)
    ("addInteger", Ast.{
      filename = "test.cabol";
      line_start = 16;
      line_end = 16;
      col_start = 25;  (* Position of + *)
      col_end = 26;
    });
    (* X location *)
    ("const_10", Ast.{
      filename = "test.cabol";
      line_start = 16;
      line_end = 16;
      col_start = 23;  (* Position of X *)
      col_end = 24;
    });
    (* Y location *)
    ("const_20", Ast.{
      filename = "test.cabol";
      line_start = 16;
      line_end = 16;
      col_start = 27;  (* Position of Y *)
      col_end = 28;
    });
    (* Entire COMPUTE expression *)
    ("_compute_expr_result", Ast.{
      filename = "test.cabol";
      line_start = 16;
      line_end = 16;
      col_start = 7;   (* Start of COMPUTE *)
      col_end = 29;     (* End of expression *)
    });
  ] in
  
  (* Generate with enhanced implementation *)
  let code, mappings = Span_final_complete.generate_complete ~loc_map term in
  
  Printf.printf "\n=== Test: COMPUTE RESULT = X + Y ===\n";
  Printf.printf "Generated UPLC:\n%s\n" code;
  
  (* Convert to position tracker format *)
  let pt_mappings = Span_final_complete.enhanced_to_source_map mappings in
  
  Printf.printf "\nMappings (%d total):\n" (List.length pt_mappings);
  List.iter (fun m ->
    let open Position_tracker in
    Printf.printf "  %d:%d -> %s:%d:%d%s\n"
      m.generated_pos.line
      m.generated_pos.column
      m.source_loc.Ast.filename
      m.source_loc.line_start
      m.source_loc.col_start
      (match m.name with Some n -> Printf.sprintf " [%s]" n | None -> "")
  ) pt_mappings;
  
  (* Generate source map *)
  let source_map = Source_map_v3.generate 
    ~input_file:"test.cabol"
    ~output_file:"test.uplc"
    ~mappings:pt_mappings
  in
  
  Printf.printf "\nSource Map:\n%s\n" source_map

let () =
  (* Set debug environment variable for testing *)
  Unix.putenv "CABOL_DEBUG_SOURCEMAP" "1";
  
  Printf.printf "=== Testing Enhanced Source Map Generation ===\n";
  test_compute_expression ();
  Printf.printf "\n=== Tests Complete ===\n"