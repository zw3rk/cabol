(** Test to understand variable to constant mapping *)

open Cabol_common
open Cabol_uplc

let () =
  (* Create a simple location map *)
  let loc_map = [
    ("X", Ast.{ filename = "test.cabol"; line_start = 16; line_end = 16; col_start = 23; col_end = 24 });
    ("Y", Ast.{ filename = "test.cabol"; line_start = 16; line_end = 16; col_start = 27; col_end = 28 });
    ("addInteger", Ast.{ filename = "test.cabol"; line_start = 16; line_end = 16; col_start = 25; col_end = 26 });
    ("_compute_expr_result", Ast.{ filename = "test.cabol"; line_start = 16; line_end = 16; col_start = 7; col_end = 29 });
  ] in
  
  Printf.printf "Location map:\n";
  List.iter (fun (k, v) ->
    Printf.printf "  %s -> %s:%d:%d\n" k v.Ast.filename v.Ast.line_start v.Ast.col_start
  ) loc_map;
  
  (* Create UPLC term: [[addInteger 5] 3] *)
  let term = Uplc_ast.(
    Apply (
      Apply (
        Builtin AddInteger,
        Constant (Integer (Z.of_int 5))
      ),
      Constant (Integer (Z.of_int 3))
    )
  ) in
  
  (* Generate with source mapping *)
  let code, _mappings = Span_final_complete.generate_complete ~loc_map term in
  
  Printf.printf "\nGenerated UPLC:\n%s\n" code;
  
  Printf.printf "\nWhat happens when looking up constants:\n";
  Printf.printf "  Looking for 'const_5': %s\n" 
    (match List.assoc_opt "const_5" loc_map with
     | Some loc -> Printf.sprintf "Found at %s:%d:%d" loc.filename loc.line_start loc.col_start
     | None -> "Not found");
  Printf.printf "  Looking for 'X': %s\n"
    (match List.assoc_opt "X" loc_map with
     | Some loc -> Printf.sprintf "Found at %s:%d:%d" loc.filename loc.line_start loc.col_start
     | None -> "Not found");
  
  (* The issue: constants look for const_N but we have variable names in loc_map *)
  Printf.printf "\nThe problem: Constants are generated from variable resolution,\n";
  Printf.printf "but the location map has the original variable names, not const_N keys.\n"