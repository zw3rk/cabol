(** Test source map generation with a full CABOL program *)

open Cabol_parser
open Cabol_cps
open Cabol_uplc

let test_cabol_source = {|IDENTIFICATION DIVISION.
CONTRACT-ID. TestProgram.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9(3) VALUE 5.
01 Y PIC 9(3) VALUE 3.
01 RESULT PIC 9(3).

LINKAGE SECTION.
01 DATUM-RECORD.
01 REDEEMER-RECORD.
01 SCRIPT-CONTEXT-RECORD.

PROCEDURE DIVISION.
MAIN.
    COMPUTE RESULT = X + Y.
    GOBACK RETURNING RESULT.

END CONTRACT TestProgram.
|}

let test_full_compilation () =
  Printf.printf "\n=== Test: Full CABOL Program ===\n";
  
  (* Parse the CABOL source *)
  let lexbuf = Lexing.from_string test_cabol_source in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = "test.cabol" };
  
  let program = 
    try
      Parser.program Lexer.token lexbuf
    with
    | Parser.Error ->
        Printf.eprintf "Parse error at line %d, column %d\n"
          lexbuf.lex_curr_p.pos_lnum
          (lexbuf.lex_curr_p.pos_cnum - lexbuf.lex_curr_p.pos_bol);
        failwith "Parse error"
  in
  
  Printf.printf "Parsed successfully\n";
  
  (* Transform to CPS *)
  let cps_program = Transform.transform_program program in
  Printf.printf "CPS transformation complete\n";
  
  (* Build location map *)
  let loc_map = Add_locations_enhanced.build_enhanced_loc_map program in
  
  Printf.printf "\nLocation map entries: %d\n" (List.length loc_map);
  List.iter (fun (k, v) ->
    Printf.printf "  %s -> %s:%d:%d\n" k v.Cabol_common.Ast.filename v.line_start v.col_start
  ) loc_map;
  
  (* Generate UPLC with source mapping *)
  let uplc_term = Codegen.generate cps_program.body in
  let code, mappings = Span_final_complete.generate_complete ~loc_map uplc_term in
  
  Printf.printf "\nGenerated UPLC:\n%s\n" code;
  
  (* Convert to source map *)
  let pt_mappings = Span_final_complete.enhanced_to_source_map mappings in
  
  Printf.printf "\nMappings (%d total):\n" (List.length pt_mappings);
  List.iter (fun m ->
    let open Position_tracker in
    Printf.printf "  %d:%d -> line %d%s\n"
      m.generated_pos.line
      m.generated_pos.column
      m.source_loc.Cabol_common.Ast.line_start
      (match m.name with Some n -> Printf.sprintf " [%s]" n | None -> "")
  ) pt_mappings;
  
  (* Generate source map *)
  let source_map = Source_map_v3.generate 
    ~input_file:"test.cabol"
    ~output_file:"test.uplc"
    ~mappings:pt_mappings
  in
  
  Printf.printf "\nSource Map (first 200 chars):\n%s...\n" 
    (String.sub source_map 0 (min 200 (String.length source_map)))

let () =
  (* Set debug environment variable for testing *)
  Unix.putenv "CABOL_DEBUG_SOURCEMAP" "1";
  
  Printf.printf "=== Testing Full CABOL Source Map Generation ===\n";
  test_full_compilation ();
  Printf.printf "\n=== Tests Complete ===\n"