(* Test to verify source map line generation *)

let () =
  (* Create a simple UPLC AST that will span multiple lines *)
  let test_ast = 
    Cabol_uplc.Uplc_ast.(
      Apply
        ( Apply (Builtin AddInteger, Constant (Integer (Z.of_int 5))),
          Constant (Integer (Z.of_int 3)) )
    )
  in
  
  (* Create a location map with some test locations *)
  let loc_map = [
    ("addInteger", { Cabol_common.Ast.filename = "test.cabol"; line_start = 10; col_start = 5; line_end = 10; col_end = 15 });
  ] in
  
  (* Generate UPLC with location tracking *)
  let (uplc_str, mappings) = Cabol_uplc.Uplc_pp_with_locs.pp_term_with_locs ~loc_map test_ast in
  
  Printf.printf "Generated UPLC:\n%s\n\n" uplc_str;
  Printf.printf "Number of mappings: %d\n" (List.length mappings);
  
  (* Print all mappings *)
  List.iter (fun m ->
    let open Cabol_uplc.Position_tracker in
    Printf.printf "Mapping: generated line %d col %d -> source line %d col %d%s\n"
      m.generated_pos.line
      m.generated_pos.column
      m.source_loc.Cabol_common.Ast.line_start
      m.source_loc.Cabol_common.Ast.col_start
      (match m.name with Some n -> Printf.sprintf " (name: %s)" n | None -> "")
  ) mappings;
  
  (* Generate source map *)
  let source_map = Cabol_uplc.Source_map_v3.generate 
    ~input_file:"test.cabol" 
    ~output_file:"test.uplc" 
    ~mappings 
  in
  
  Printf.printf "\nGenerated source map:\n%s\n" source_map