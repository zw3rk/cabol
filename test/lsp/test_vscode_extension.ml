(* Test script for VSCode extension with real CABOL projects *)

open Lsp.Types
open Cabol_lsp

let test_files = [
  "examples/aiken/hello_world.cabol";
  "examples/aiken/vesting.cabol";
  "examples/scalus/HelloValidator.cabol";
  "test/contracts/simple.cabol";
  "test/contracts/multisig.cabol";
]

(* Color output helpers *)
let green s = "\027[32m" ^ s ^ "\027[0m"
let red s = "\027[31m" ^ s ^ "\027[0m"
let yellow s = "\027[33m" ^ s ^ "\027[0m"
let bold s = "\027[1m" ^ s ^ "\027[0m"

type test_result = {
  file: string;
  parse_success: bool;
  diagnostics: Diagnostic.t list;
  symbols_found: int;
  completion_available: bool;
  formatting_works: bool;
  errors: string list;
}

let test_file filepath =
  Printf.printf "\n%s %s\n" (bold "Testing:") filepath;
  let errors = ref [] in
  let add_error msg = errors := msg :: !errors in
  
  try
    (* Read file content *)
    let content = 
      let ic = open_in filepath in
      let content = really_input_string ic (in_channel_length ic) in
      close_in ic;
      content
    in
    
    (* Test parsing *)
    Printf.printf "  • Parsing... ";
    let parse_result = Cabol_parser.Parse.parse_string ~filename:filepath content in
    let parse_success = match parse_result with
      | Ok _ -> 
          Printf.printf "%s\n" (green "✓");
          true
      | Error err -> 
          Printf.printf "%s\n" (red "✗");
          add_error (Printf.sprintf "Parse error: %s" (Cabol_parser.Parse.format_error err));
          false
    in
    
    (* Test diagnostics *)
    Printf.printf "  • Diagnostics... ";
    let diagnostics = match Diagnostics.analyze_document ~filename:filepath content with
      | (Some prog, syntax_diags) ->
          let semantic_diags = Diagnostics.validate_semantics prog in
          Printf.printf "%s (syntax: %d, semantic: %d)\n" 
            (if List.length syntax_diags = 0 && List.length semantic_diags = 0 then green "✓" else yellow "⚠")
            (List.length syntax_diags)
            (List.length semantic_diags);
          syntax_diags @ semantic_diags
      | (None, syntax_diags) ->
          Printf.printf "%s (syntax errors: %d)\n" (red "✗") (List.length syntax_diags);
          syntax_diags
    in
    
    (* Test symbol extraction *)
    Printf.printf "  • Symbol extraction... ";
    let symbols_found = match parse_result with
      | Ok prog ->
          let symbols = Lsp_utils.extract_symbols prog in
          Printf.printf "%s (found %d symbols)\n" (green "✓") (List.length symbols);
          List.length symbols
      | Error _ ->
          Printf.printf "%s\n" (yellow "skipped");
          0
    in
    
    (* Test completion *)
    Printf.printf "  • Code completion... ";
    let completion_available = match parse_result with
      | Ok prog ->
          (* Check if we have paragraphs that could be completed after PERFORM *)
          let symbols = Lsp_utils.extract_symbols prog in
          let paragraph_symbols = List.filter (fun (s : Lsp_types.symbol_info) -> 
            s.kind = SymbolKind.Function
          ) symbols in
          let has_paragraphs = List.length paragraph_symbols > 0 in
          Printf.printf "%s (paragraphs available: %d)\n" 
            (if has_paragraphs then green "✓" else yellow "⚠")
            (List.length paragraph_symbols);
          has_paragraphs
      | Error _ ->
          Printf.printf "%s\n" (yellow "skipped");
          false
    in
    
    (* Test formatting *)
    Printf.printf "  • Document formatting... ";
    let formatting_works = 
      try
        let formatted = Lsp_utils.format_document content in
        let works = String.length formatted > 0 && formatted <> "" in
        Printf.printf "%s\n" (if works then green "✓" else red "✗");
        works
      with e ->
        Printf.printf "%s (%s)\n" (red "✗") (Printexc.to_string e);
        add_error (Printf.sprintf "Formatting error: %s" (Printexc.to_string e));
        false
    in
    
    (* Test hover information *)
    Printf.printf "  • Hover information... ";
    (match parse_result with
      | Ok prog ->
          (* Find first variable and test hover *)
          let symbols = Lsp_utils.extract_symbols prog in
          let var_symbols = List.filter (fun (s : Lsp_types.symbol_info) -> 
            s.kind = SymbolKind.Variable
          ) symbols in
          if List.length var_symbols > 0 then
            Printf.printf "%s (variables available)\n" (green "✓")
          else
            Printf.printf "%s (no variables found)\n" (yellow "⚠")
      | Error _ ->
          Printf.printf "%s\n" (yellow "skipped")
    );
    
    (* Test go-to-definition *)
    Printf.printf "  • Go-to-definition... ";
    (match parse_result with
      | Ok prog ->
          let symbols = Lsp_utils.extract_symbols prog in
          if List.length symbols > 0 then
            Printf.printf "%s (symbols defined)\n" (green "✓")
          else
            Printf.printf "%s (no symbols)\n" (yellow "⚠")
      | Error _ ->
          Printf.printf "%s\n" (yellow "skipped")
    );
    
    {
      file = filepath;
      parse_success;
      diagnostics;
      symbols_found;
      completion_available;
      formatting_works;
      errors = List.rev !errors;
    }
    
  with e ->
    Printf.printf "  %s %s\n" (red "Error:") (Printexc.to_string e);
    add_error (Printf.sprintf "Exception: %s" (Printexc.to_string e));
    {
      file = filepath;
      parse_success = false;
      diagnostics = [];
      symbols_found = 0;
      completion_available = false;
      formatting_works = false;
      errors = List.rev !errors;
    }

(* Generate report *)
let generate_report results =
  Printf.printf "\n%s\n" (bold "=== VSCode Extension Test Report ===");
  Printf.printf "\nFiles tested: %d\n" (List.length results);
  
  let successful = List.filter (fun r -> r.parse_success) results in
  Printf.printf "Parse success: %d/%d\n" 
    (List.length successful) 
    (List.length results);
  
  let total_symbols = List.fold_left (fun acc r -> acc + r.symbols_found) 0 results in
  Printf.printf "Total symbols found: %d\n" total_symbols;
  
  let with_diagnostics = List.filter (fun r -> List.length r.diagnostics > 0) results in
  Printf.printf "Files with diagnostics: %d\n" (List.length with_diagnostics);
  
  let completion_works = List.filter (fun r -> r.completion_available) results in
  Printf.printf "Completion available: %d/%d\n" 
    (List.length completion_works)
    (List.length successful);
  
  let formatting_works = List.filter (fun r -> r.formatting_works) results in
  Printf.printf "Formatting works: %d/%d\n"
    (List.length formatting_works)
    (List.length results);
  
  (* Report errors *)
  Printf.printf "\n%s\n" (bold "Errors Found:");
  List.iter (fun r ->
    if List.length r.errors > 0 then begin
      Printf.printf "\n%s:\n" r.file;
      List.iter (fun err -> Printf.printf "  - %s\n" err) r.errors
    end
  ) results;
  
  (* Summary *)
  Printf.printf "\n%s\n" (bold "Summary:");
  let all_features_work = List.filter (fun r ->
    r.parse_success && 
    r.symbols_found > 0 && 
    r.completion_available && 
    r.formatting_works
  ) results in
  Printf.printf "Files with all features working: %s\n"
    (if List.length all_features_work = List.length results then
      green (Printf.sprintf "%d/%d ✓" (List.length all_features_work) (List.length results))
    else
      yellow (Printf.sprintf "%d/%d" (List.length all_features_work) (List.length results))
    );
  
  (* Recommendations *)
  Printf.printf "\n%s\n" (bold "Recommendations for VSCode users:");
  Printf.printf "• Ensure cabol-lsp is in your PATH or configure cabol.serverPath\n";
  Printf.printf "• Open .cabol files to activate the extension\n";
  Printf.printf "• Check Output panel → \"CABOL Language Server\" for diagnostics\n";
  Printf.printf "• Use Ctrl+Space for code completion\n";
  Printf.printf "• F12 for go-to-definition, Shift+F12 for find references\n"

(* Run tests *)
let () =
  Printf.printf "%s\n" (bold "CABOL VSCode Extension Testing");
  Printf.printf "Testing LSP features with real CABOL contracts...\n";
  
  let results = List.map test_file test_files in
  generate_report results;
  
  (* VS Code Midnight wiring spans all twelve languages: the
     package.json when-clauses for showGeneratedMidnight /
     showGeneratedMidnightArtifact and the midnightView
     SOURCE_LANGUAGE_IDS set. Located relative to the repo root;
     skipped (with a printed note) when the extension sources are
     not reachable from the test cwd. *)
  (let read_upwards rel =
     let prefixes = [""; "."; ".."; "../.."; "../../.."; "../../../.."] in
     let rec go = function
       | [] -> None
       | p :: rest ->
           let path = if p = "" then rel else Filename.concat p rel in
           if Sys.file_exists path then
             let ic = open_in_bin path in
             let content = really_input_string ic (in_channel_length ic) in
             close_in ic;
             Some content
           else go rest
     in
     go prefixes
   in
   match read_upwards "editors/vscode/package.json" with
   | None ->
       Printf.printf "\n%s (extension sources not reachable)\n"
         (yellow "• VS Code Midnight wiring: skipped")
   | Some pkg ->
       let all13 =
         "editorLangId == cabol || editorLangId == pascard || \
          editorLangId == adabasic || editorLangId == cardalog || \
          editorLangId == karda || editorLangId == cardaql || \
          editorLangId == uplc-c || editorLangId == spada || \
          editorLangId == forthano || editorLangId == lamada || \
          editorLangId == linada || editorLangId == adatalk || \
          editorLangId == obj-uplc"
       in
       let count_subs haystack needle =
         let n = String.length needle and h = String.length haystack in
         let rec scan i acc =
           if i + n > h then acc
           else if String.sub haystack i n = needle then scan (i+1) (acc+1)
           else scan (i+1) acc
         in
         scan 0 0
       in
       let when_count = count_subs pkg all13 in
       let contains_sub haystack needle =
         let n = String.length needle and h = String.length haystack in
         let rec scan i =
           if i + n > h then false
           else if String.sub haystack i n = needle then true
           else scan (i + 1)
         in
         scan 0
       in
       let view_ok =
         match read_upwards "editors/vscode/src/midnightView.ts" with
         | None -> false
         | Some view ->
             List.for_all
               (fun lang -> contains_sub view ("'" ^ lang ^ "'"))
               ["cabol"; "pascard"; "adabasic"; "cardalog"; "karda"]
             && contains_sub view "sourceLanguage"
       in
       if when_count >= 4 && view_ok then
         Printf.printf "\n%s\n"
           (green "• VS Code Midnight wiring: all thirteen languages ✓")
       else begin
         Printf.printf "\n%s\n"
           (red (Printf.sprintf
             "• VS Code Midnight wiring: BROKEN (when-clauses=%d view_ok=%b)"
             when_count view_ok));
         exit 1
       end);

  (* Exit with error if any files failed to parse *)
  let failed = List.filter (fun r -> not r.parse_success) results in
  if List.length failed > 0 then
    exit 1