(** Test for span-based source maps *)

open Cabol_uplc

let test_simple_expression () =
  (* Create a simple UPLC term *)
  let term = Uplc_ast.(
    Apply (
      Apply (
        Builtin AddInteger,
        Constant (Integer (Z.of_int 1))
      ),
      Constant (Integer (Z.of_int 2))
    )
  ) in
  
  (* Create location map *)
  let loc_map = [
    ("addInteger", Cabol_common.Ast.{
      filename = "test.cbl";
      line_start = 10;
      line_end = 10;
      col_start = 5;
      col_end = 15;
    });
    ("const_1", Cabol_common.Ast.{
      filename = "test.cbl";
      line_start = 10;
      line_end = 10;
      col_start = 16;
      col_end = 17;
    });
    ("const_2", Cabol_common.Ast.{
      filename = "test.cbl";
      line_start = 10;
      line_end = 10;
      col_start = 20;
      col_end = 21;
    });
  ] in
  
  (* Generate with span-based approach *)
  let code, mappings = Uplc_pp_span_based.pp_term_span_based ~loc_map term in
  
  Printf.printf "Generated UPLC:\n%s\n\n" code;
  Printf.printf "Mappings (%d total):\n" (List.length mappings);
  List.iter (fun m ->
    let open Position_tracker in
    Printf.printf "  %d:%d -> %s:%d:%d%s\n"
      m.generated_pos.line
      m.generated_pos.column
      m.source_loc.Cabol_common.Ast.filename
      m.source_loc.line_start
      m.source_loc.col_start
      (match m.name with Some n -> Printf.sprintf " [%s]" n | None -> "")
  ) mappings

let test_nested_expression () =
  (* Create a nested UPLC term: (1 + 2) * 3 *)
  let term = Uplc_ast.(
    Apply (
      Apply (
        Builtin MultiplyInteger,
        Apply (
          Apply (
            Builtin AddInteger,
            Constant (Integer (Z.of_int 1))
          ),
          Constant (Integer (Z.of_int 2))
        )
      ),
      Constant (Integer (Z.of_int 3))
    )
  ) in
  
  let loc_map = [
    ("multiplyInteger", Cabol_common.Ast.{
      filename = "test.cbl";
      line_start = 20;
      line_end = 20;
      col_start = 5;
      col_end = 25;
    });
    ("addInteger", Cabol_common.Ast.{
      filename = "test.cbl";
      line_start = 20;
      line_end = 20;
      col_start = 6;
      col_end = 11;
    });
    ("const_1", Cabol_common.Ast.{
      filename = "test.cbl";
      line_start = 20;
      line_end = 20;
      col_start = 6;
      col_end = 7;
    });
    ("const_2", Cabol_common.Ast.{
      filename = "test.cbl";
      line_start = 20;
      line_end = 20;
      col_start = 10;
      col_end = 11;
    });
    ("const_3", Cabol_common.Ast.{
      filename = "test.cbl";
      line_start = 20;
      line_end = 20;
      col_start = 16;
      col_end = 17;
    });
  ] in
  
  let code, mappings = Uplc_pp_span_based.pp_term_span_based ~loc_map term in
  
  Printf.printf "\n\nNested Expression Test:\n";
  Printf.printf "Generated UPLC:\n%s\n\n" code;
  Printf.printf "Mappings show hierarchical structure:\n";
  List.iter (fun m ->
    let open Position_tracker in
    Printf.printf "  %d:%d -> line %d%s\n"
      m.generated_pos.line
      m.generated_pos.column
      m.source_loc.line_start
      (match m.name with Some n -> Printf.sprintf " (%s)" n | None -> "")
  ) mappings

let () =
  Printf.printf "=== Testing Span-Based Source Maps ===\n\n";
  test_simple_expression ();
  test_nested_expression ();
  Printf.printf "\n=== Tests Complete ===\n"