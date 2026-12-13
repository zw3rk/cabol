open Cabol_parser
open Cabol_common.Ast
open Cabol_cps

let parse_string str =
  let lexbuf = Lexing.from_string str in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = "test" };
  Parser.program Lexer.token lexbuf

let () =
  let program_text = {|IDENTIFICATION DIVISION.
CONTRACT-ID. test-ws-value.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
    01 X PIC 9(3) VALUE 5.
    01 Y PIC 9(3).

LINKAGE SECTION.
    01 SCRIPT-CONTEXT.
    05 FILLER PIC X(1).
    05 FILLER PIC X(1).
    05 SCRIPT-INFO.
    10 DATUM.
        15 D-VALUE PIC 9(10).

PROCEDURE DIVISION.
MAIN.
    MOVE 10 TO Y.
    ADD X TO Y.
    GOBACK RETURNING Y.

END CONTRACT test-ws-value.|} in
  
  let ast = parse_string program_text in
  Printf.printf "=== AST ===\n";
  (* Printf.printf "%s\n\n" (Ast_pp.program_to_string ast); *)
  
  let cps = match Cabol_cir.lower_cps ~source_path:ast.identification.loc.filename
          ~policy:Cabol_common.Check_policy.all_on ast with
      | Ok cps -> cps
      | Error ds -> failwith (String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string ds)) in
  Printf.printf "=== CPS ===\n";
  Printf.printf "%s\n\n" (Cps_pp.program_to_string cps);
  
  (* Let's manually trace through the CPS transformation *)
  Printf.printf "=== Detailed Analysis ===\n";
  Printf.printf "Working Storage:\n";
  List.iter (fun entry ->
    match entry.node with
    | DataDescription desc ->
        Printf.printf "  %s: PIC %s" desc.name 
          (Option.value desc.picture ~default:"<none>");
        (match desc.value with
         | Some (OpInteger n) -> Printf.printf " VALUE %d" n
         | Some (OpLiteral s) -> Printf.printf " VALUE %S" s
         | _ -> ());
        Printf.printf "\n"
    | _ -> ()
  ) ast.data.node.working_storage;
  
  Printf.printf "\nNumber of statements: %d\n" 
    (List.length (List.concat_map (fun para -> List.concat para.node.sentences) 
      ast.procedure.node.paragraphs))