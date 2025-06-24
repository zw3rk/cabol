(** Simple test for source map generation through full pipeline *)

open Cabol_common
open Cabol_uplc

let test_simple_full () =
  Printf.printf "\n=== Test: Simple Full Pipeline ===\n";
  
  (* Create a simple AST program directly *)
  let open Ast in
  
  (* Mock locations *)
  let prog_loc = { filename = "test.cabol"; line_start = 1; line_end = 1; col_start = 0; col_end = 25 } in
  let x_loc = { filename = "test.cabol"; line_start = 6; line_end = 6; col_start = 3; col_end = 4 } in
  let y_loc = { filename = "test.cabol"; line_start = 7; line_end = 7; col_start = 3; col_end = 4 } in
  let result_loc = { filename = "test.cabol"; line_start = 8; line_end = 8; col_start = 3; col_end = 9 } in
  let compute_loc = { filename = "test.cabol"; line_start = 10; line_end = 10; col_start = 4; col_end = 26 } in
  let goback_loc = { filename = "test.cabol"; line_start = 11; line_end = 11; col_start = 4; col_end = 28 } in
  
  (* Create working storage *)
  let ws_entries = [
    { node = DataDescription { level = Level01; name = "X"; picture = Some (Pic9 3); value = Some (VInteger 5); occurs = None; usage = None }; loc = x_loc };
    { node = DataDescription { level = Level01; name = "Y"; picture = Some (Pic9 3); value = Some (VInteger 3); occurs = None; usage = None }; loc = y_loc };
    { node = DataDescription { level = Level01; name = "RESULT"; picture = Some (Pic9 3); value = None; occurs = None; usage = None }; loc = result_loc };
  ] in
  
  (* Create statements *)
  let compute_stmt = {
    node = ComputeStmt ("RESULT", {
      node = AEBinary (
        { node = AEOperand (OpIdentifier "X"); loc = x_loc },
        Add,
        { node = AEOperand (OpIdentifier "Y"); loc = y_loc }
      );
      loc = compute_loc
    });
    loc = compute_loc
  } in
  
  let goback_stmt = {
    node = GobackStmt (Some (OpIdentifier "RESULT"));
    loc = goback_loc
  } in
  
  (* Build a minimal program *)
  let program = {
    identification = { node = { contract_id = "TestProgram"; author = None; date_written = None; version = None }; loc = prog_loc };
    environment = None;
    data = { 
      node = { 
        working_storage = ws_entries;
        linkage = None;
        datum_record = [];
        redeemer_record = [];
        script_context_record = []
      }; 
      loc = prog_loc 
    };
    procedure = {
      node = {
        using_clause = None;
        paragraphs = [{
          node = {
            name = "MAIN";
            sentences = [[compute_stmt; goback_stmt]]
          };
          loc = prog_loc
        }]
      };
      loc = prog_loc
    }
  } in
  
  (* Transform to CPS *)
  let cps_program = Cabol_cps.Transform.transform_program program in
  Printf.printf "CPS transformation complete\n";
  
  (* Build location map *)
  let loc_map = Cabol_cps.Add_locations_enhanced.build_enhanced_loc_map program in
  
  Printf.printf "\nLocation map entries: %d\n" (List.length loc_map);
  List.iter (fun (k, v) ->
    Printf.printf "  %s -> %s:%d:%d\n" k v.filename v.line_start v.col_start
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
    Printf.printf "  %d:%d -> %s:%d:%d%s\n"
      m.generated_pos.line
      m.generated_pos.column
      m.source_loc.filename
      m.source_loc.line_start
      m.source_loc.col_start
      (match m.name with Some n -> Printf.sprintf " [%s]" n | None -> "")
  ) pt_mappings

let () =
  (* Set debug environment variable for testing *)
  Unix.putenv "CABOL_DEBUG_SOURCEMAP" "1";
  
  Printf.printf "=== Testing Simple Full Pipeline Source Map ===\n";
  test_simple_full ();
  Printf.printf "\n=== Tests Complete ===\n"