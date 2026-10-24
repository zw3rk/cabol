(* Test how MOVE with qualified array access is parsed *)

open Cabol_common.Ast
open Cabol_common.Ast_pp

(* DEF-G-15: take the file from the command line — the old hardcoded
   developer path made the driver crash everywhere but one machine. *)
let test_file =
  match Sys.argv with
  | [| _; file |] -> file
  | _ ->
      prerr_endline "usage: test_move_parse <file.cabol>";
      exit 2

let () =
  (* Read and parse file *)
  match Cabol_parser.Parse.parse_file test_file with
  | Error err ->
      Printf.printf "Parse error: %s\n" (Cabol_parser.Parse.format_error err)
  | Ok prog ->
      (* Look for MOVE statements in the procedure division *)
      let proc_div = prog.procedure.node in
      List.iter (fun para ->
        Printf.printf "\nParagraph: %s\n" para.node.name;
        List.iter (fun sentence ->
          List.iter (fun stmt ->
            match stmt.node with
            | MoveStmt (src, dest) ->
                Printf.printf "MOVE statement found:\n";
                Printf.printf "  Source: %s\n" (show_operand src.node);
                Printf.printf "  Dest: %s\n" (show_operand dest.node);
                Printf.printf "  Dest type: ";
                (match dest.node with
                 | OpIdentifier id -> Printf.printf "OpIdentifier(%s)\n" id
                 | OpQualified (f, r) -> Printf.printf "OpQualified(%s, %s)\n" f r
                 | OpQualifiedArray (f, a, idx) -> 
                     Printf.printf "OpQualifiedArray(%s, %s, [%s])\n" f a
                       (String.concat ", " (List.map show_operand idx))
                 | OpArrayAccess (a, idx) ->
                     Printf.printf "OpArrayAccess(%s, [%s])\n" a
                       (String.concat ", " (List.map show_operand idx))
                 | _ -> Printf.printf "Other\n")
            | SearchStmt search ->
                Printf.printf "SEARCH statement found\n";
                (match search with
                 | SearchBasic { when_clauses; at_end; _ } ->
                     Printf.printf "  AT END with %d statements\n" (List.length at_end);
                     List.iter (fun stmt ->
                       match stmt.node with
                       | MoveStmt (src, dest) ->
                           Printf.printf "    AT END MOVE: %s TO %s\n" 
                             (show_operand src.node) (show_operand dest.node)
                       | _ -> ()
                     ) at_end;
                     List.iter (fun (_cond, stmts) ->
                       Printf.printf "  WHEN clause with %d statements\n" (List.length stmts);
                       List.iter (fun stmt ->
                         match stmt.node with
                         | MoveStmt (src, dest) ->
                             Printf.printf "    WHEN MOVE found:\n";
                             Printf.printf "      Source: %s\n" (show_operand src.node);
                             Printf.printf "      Dest: %s\n" (show_operand dest.node);
                             Printf.printf "      Dest type: ";
                             (match dest.node with
                              | OpIdentifier id -> Printf.printf "OpIdentifier(%s)\n" id
                              | OpQualified (f, r) -> Printf.printf "OpQualified(%s, %s)\n" f r
                              | OpQualifiedArray (f, a, idx) -> 
                                  Printf.printf "OpQualifiedArray(%s, %s, [%s])\n" f a
                                    (String.concat ", " (List.map show_operand idx))
                              | OpArrayAccess (a, idx) ->
                                  Printf.printf "OpArrayAccess(%s, [%s])\n" a
                                    (String.concat ", " (List.map show_operand idx))
                              | _ -> Printf.printf "Other\n")
                         | _ -> ()
                       ) stmts
                     ) when_clauses
                 | _ -> ())
            | _ -> ()
          ) sentence
        ) para.node.sentences
      ) proc_div.paragraphs